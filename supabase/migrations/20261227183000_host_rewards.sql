-- Host rewards: three levels (Sapphire, Emerald, Black Diamond) that hosts reach with real bookings.
-- Switched OFF until the owner turns it on in Admin -> Rewards. While it's off, hosts and guests see nothing new.
-- What counts: finished rupee bookings, paid through SkipNight, by a guest whose ID is checked, with no money given back.
-- The total never resets and each reward is given once. SkipNight never sends the money by itself:
-- the owner approves each reward, pays it by hand and marks it paid.

-- 1. The programme (one row) and the rewards hosts have reached
create table if not exists public.reward_program (
  id boolean primary key default true check (id),
  is_on boolean not null default false,
  levels jsonb not null,
  min_rating numeric not null default 4.5,
  min_reviews int not null default 3,
  preview_key text not null default replace(gen_random_uuid()::text,'-',''),
  on_since timestamptz,
  updated_at timestamptz not null default now());
insert into public.reward_program(levels) values ('[
  {"name":"Sapphire","target_paise":20000000,"cash_paise":500000,"trip_paise":0},
  {"name":"Emerald","target_paise":100000000,"cash_paise":2500000,"trip_paise":0},
  {"name":"Black Diamond","target_paise":500000000,"cash_paise":10000000,"trip_paise":5000000}]') on conflict do nothing;
alter table public.reward_program enable row level security;
revoke all on public.reward_program from anon, authenticated;
grant select on public.reward_program to authenticated;
do $do$ begin
 if not exists(select 1 from pg_policies where schemaname='public' and tablename='reward_program' and policyname='staff read the programme') then
  create policy "staff read the programme" on public.reward_program for select to authenticated using ((select public.is_staff()));
 end if;
end $do$;

-- The numbers are copied into the row when a host gets there, so a later change never takes away what was promised.
create table if not exists public.host_rewards (
  id uuid primary key default gen_random_uuid(),
  host_id uuid not null references public.profiles(id) on delete restrict,
  level int not null check (level between 1 and 3),
  name text not null,
  target_paise bigint not null,
  cash_paise bigint not null,
  trip_paise bigint not null default 0,
  status text not null default 'reached' check (status in ('reached','approved','paid','declined')),
  ready boolean not null default false,
  reached_at timestamptz not null default now(),
  decided_at timestamptz,
  note text,
  tax_paise bigint not null default 0,
  paid_at timestamptz,
  pay_ref text,
  unique (host_id, level));
comment on column public.host_rewards.ready is 'The bookings and the rating are both good right now, so the owner can approve it.';
create index if not exists host_rewards_open_idx on public.host_rewards(status) where status in ('reached','approved');
alter table public.host_rewards enable row level security;
revoke all on public.host_rewards from anon, authenticated;
grant select on public.host_rewards to authenticated;
do $do$ begin
 if not exists(select 1 from pg_policies where schemaname='public' and tablename='host_rewards' and policyname='own rewards') then
  create policy "own rewards" on public.host_rewards for select to authenticated using (host_id=(select auth.uid()) or (select public.is_staff()));
 end if;
end $do$;

-- 2. The badge on a home. 0 = none. Only these functions can set it.
alter table public.listings add column if not exists host_level smallint not null default 0;
grant select (host_level) on public.listings to anon, authenticated;
-- What every page may know: is it on, and what are the levels called
insert into public.settings(key,value) values ('host_levels','{"on":false}') on conflict (key) do nothing;

create or replace function public.protect_listing()
returns trigger language plpgsql security definer set search_path to 'public' as $function$
begin
  if not public.is_staff() and current_setting('role',true) in ('authenticated','anon') and coalesce(current_setting('skipnight.sys_ok',true),'')<>'1' then
    if tg_op = 'INSERT' then
      new.status := 'draft'; new.is_sample := false; new.top_host := false; new.host_level := 0; new.rating_avg := null; new.review_count := 0; new.submitted_at := null; new.review_note := null;
    else
      if new.status in ('listed','in_review') and old.status not in ('listed','paused') then new.status := old.status; end if;
      if new.status not in ('listed','paused','draft') then new.status := old.status; end if;
      new.is_sample := old.is_sample; new.top_host := old.top_host; new.host_level := old.host_level; new.rating_avg := old.rating_avg; new.review_count := old.review_count;
      new.submitted_at := old.submitted_at; new.review_note := old.review_note;
    end if;
  end if;
  return new;
end $function$;

-- 3. Small helpers
create or replace function public._inr(p bigint)
returns text language sql immutable set search_path to 'public' as $function$ select '₹'||to_char(p/100,'FM99,99,99,99,990') $function$;

create or replace function public._levels_text(l jsonb)
returns text language sql immutable set search_path to 'public' as $function$
 select string_agg((e->>'name')||' '||_inr((e->>'target_paise')::bigint)||' for '||_inr((e->>'cash_paise')::bigint)||case when (e->>'trip_paise')::bigint>0 then ' + trip '||_inr((e->>'trip_paise')::bigint) else '' end,', ' order by n)
 from jsonb_array_elements(l) with ordinality x(e,n) $function$;

create or replace function public._admin_or_die()
returns uuid language plpgsql stable security definer set search_path to 'public' as $function$
begin
 if not exists(select 1 from profiles where id=auth.uid() and role='admin') then raise exception 'Only an admin can do this'; end if;
 return auth.uid();
end $function$;

-- 4. What counts. One row per booking; "why" says why one doesn't count.
-- price = the home and the extras after the host's own discount. earned = what SkipNight kept from it.
create or replace function public._reward_bookings(p_host uuid default null, p_from timestamptz default null)
returns table(booking_id uuid, host_id uuid, guest_id uuid, home text, start_at timestamptz, end_at timestamptz, done boolean, price bigint, counted bigint, earned bigint, why text)
language sql stable security definer set search_path to 'public' as $function$
 select x.id, x.hid, x.gid, x.title, x.s, x.e, x.done, x.price, case when x.why is null then x.price else 0 end, case when x.why is null then x.earned else 0 end, x.why
 from (
  select b.id, b.host_id hid, b.guest_id gid, l.title, b.start_at s, b.end_at e, (b.status='no_show' or b.end_at<now()) done,
   greatest(b.slot_price_paise::bigint+b.addons_paise-coalesce(b.host_discount_paise,0),0) price,
   b.service_fee_paise::bigint+b.commission_paise-(b.discount_paise-coalesce(b.host_discount_paise,0))-b.credit_used_paise earned,
   case when b.status='no_show' then 'no_show'
        when b.guest_id=b.host_id then 'own'
        when b.currency<>'INR' then 'currency'
        when coalesce(m.paid,0)<=0 then 'unpaid'
        when m.paid-m.back<b.upfront_paise then 'refund'
        when g.id_status is distinct from 'verified' then 'guest_id' end why
  from bookings b join listings l on l.id=b.listing_id join profiles g on g.id=b.guest_id
  left join lateral (select sum(p.amount_paise) filter (where p.kind='charge' and p.status in ('captured','succeeded')) paid,
     coalesce(sum(p.amount_paise) filter (where p.kind='refund' and p.status in ('pending','refunded','succeeded')),0) back
    from payments p where p.booking_id=b.id) m on true
  where (p_host is null or b.host_id=p_host) and (p_from is null or b.end_at>=p_from) and not l.is_sample
    and b.status in ('confirmed','checked_in','completed','no_show')) x $function$;

-- Tax: 10% of everything a host got in the tax year (April to March), once it passes ₹20,000. It comes out of the cash.
create or replace function public._reward_tax(p_id uuid)
returns bigint language plpgsql stable security definer set search_path to 'public' as $function$
declare r host_rewards; d date := (now() at time zone 'Asia/Kolkata')::date; fy timestamptz; given bigint; held bigint; total bigint; begin
 select * into r from host_rewards where id=p_id;
 if r.id is null then return 0; end if;
 fy := make_date(extract(year from d)::int-case when extract(month from d)<4 then 1 else 0 end,4,1)::timestamp at time zone 'Asia/Kolkata';
 select coalesce(sum(cash_paise+trip_paise),0), coalesce(sum(tax_paise),0) into given, held from host_rewards
  where host_id=r.host_id and id<>r.id and status='paid' and paid_at>=fy;
 total := given+r.cash_paise+r.trip_paise;
 if total<=2000000 then return 0; end if;
 return least(greatest(round(total*0.10/100)::bigint*100-held,0),r.cash_paise);
end $function$;

-- 5. The counting. Runs every half hour, and whenever a host opens their rewards.
create or replace function public.refresh_host_rewards(p_host uuid default null)
returns integer language plpgsql security definer set search_path to 'public' as $function$
declare pr reward_program; h record; lv jsonb; i int; rid uuid; good boolean; top int; made int := 0; prize text;
begin
 select * into pr from reward_program;
 if pr.id is null then return 0; end if;
 perform set_config('skipnight.sys_ok','1',true);
 for h in
  select s.hid, coalesce(c.total,0)::bigint total, rt.rating, rt.n from
   (select r.host_id hid from host_rewards r where p_host is null or r.host_id=p_host
    union select l.host_id from listings l where l.host_level<>0 and (p_host is null or l.host_id=p_host)
    union select b.host_id from bookings b where b.end_at<now() and b.status in ('confirmed','checked_in','completed') and (p_host is null or b.host_id=p_host)) s
   left join (select x.host_id, sum(x.counted) total from _reward_bookings(p_host) x where x.done group by 1) c on c.host_id=s.hid
   left join lateral (select round(avg(r.rating)::numeric,2) rating, count(*) n from reviews r join listings l on l.id=r.listing_id
     where l.host_id=s.hid and r.target='listing' and r.published_at is not null and not r.hidden) rt on true
 loop
  good := coalesce(h.rating,0)>=pr.min_rating and h.n>=pr.min_reviews;
  if pr.is_on then
   for i in 1..jsonb_array_length(pr.levels) loop
    lv := pr.levels->(i-1);
    continue when h.total<(lv->>'target_paise')::bigint;
    insert into host_rewards(host_id,level,name,target_paise,cash_paise,trip_paise,ready)
     values (h.hid,i,lv->>'name',(lv->>'target_paise')::bigint,(lv->>'cash_paise')::bigint,(lv->>'trip_paise')::bigint,good)
     on conflict (host_id,level) do nothing returning id into rid;
    if rid is not null then
     made := made+1;
     prize := _inr((lv->>'cash_paise')::bigint)||case when (lv->>'trip_paise')::bigint>0 then ' and a trip worth '||_inr((lv->>'trip_paise')::bigint) else '' end;
     perform notify(h.hid,'reward','You reached '||(lv->>'name'),
      case when good then prize||' is yours as soon as we''ve checked your bookings.'
       else prize||' is waiting for you. It opens when your rating is '||trim_scale(pr.min_rating)||' or higher from at least '||pr.min_reviews||' reviews.' end,'host#rewards');
    end if;
   end loop;
  end if;
  update host_rewards r set ready=(h.total>=r.target_paise and good) where r.host_id=h.hid and r.status='reached' and r.ready is distinct from (h.total>=r.target_paise and good);
  select coalesce(max(r.level),0) into top from host_rewards r where r.host_id=h.hid and (r.status in ('approved','paid') or (r.status='reached' and r.ready));
  if not (pr.is_on and good) then top := 0; end if;
  update listings l set host_level=top where l.host_id=h.hid and l.host_level<>top;
 end loop;
 return made;
end $function$;

-- 6. What a host sees
create or replace function public.my_host_level()
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := auth.uid(); pr reward_program; total bigint; coming bigint; ncount int; rating numeric; nrev int; mstart timestamptz; mrank int; mof int; mine jsonb; begin
 if me is null then raise exception 'Log in first'; end if;
 select * into pr from reward_program;
 if pr.id is null or (not pr.is_on and not exists(select 1 from host_rewards where host_id=me)) then return jsonb_build_object('on',false); end if;
 perform refresh_host_rewards(me);
 select coalesce(jsonb_agg(jsonb_build_object('level',r.level,'name',r.name,'target',r.target_paise,'cash',r.cash_paise,'trip',r.trip_paise,'status',r.status,'ready',r.ready,
   'reached_at',r.reached_at,'decided_at',r.decided_at,'paid_at',r.paid_at,'ref',r.pay_ref,'tax',r.tax_paise,'note',case when r.status='declined' then r.note end) order by r.level),'[]') into mine
  from host_rewards r where r.host_id=me;
 if not pr.is_on then return jsonb_build_object('on',false,'rewards',mine); end if;
 select coalesce(sum(x.counted) filter (where x.done),0), coalesce(sum(x.counted) filter (where not x.done),0), count(*) filter (where x.done and x.counted>0) into total, coming, ncount from _reward_bookings(me) x;
 select round(avg(r.rating)::numeric,2), count(*) into rating, nrev from reviews r join listings l on l.id=r.listing_id where l.host_id=me and r.target='listing' and r.published_at is not null and not r.hidden;
 mstart := date_trunc('month',now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata';
 select count(*), max(z.rk) filter (where z.hid=me) into mof, mrank from (select x.host_id hid, rank() over (order by sum(x.counted) desc) rk from _reward_bookings(null,mstart) x where x.done and x.counted>0 group by 1) z;
 return jsonb_build_object('on',true,'levels',pr.levels,'min_rating',pr.min_rating,'min_reviews',pr.min_reviews,
  'total',total,'coming',coming,'count',ncount,'rating',rating,'reviews',nrev,'rating_ok',coalesce(rating,0)>=pr.min_rating and nrev>=pr.min_reviews,
  'level',(select coalesce(max(host_level),0) from listings where host_id=me),'rewards',mine,
  'month',case when mof>=5 then jsonb_build_object('rank',mrank,'of',mof) end,
  'payout',exists(select 1 from host_profiles where user_id=me and (bank_account is not null or upi_id is not null)),'pan',exists(select 1 from host_profiles where user_id=me and pan is not null),
  'bookings',(select coalesce(jsonb_agg(jsonb_build_object('id',y.booking_id,'home',y.home,'at',y.start_at,'price',y.price,'counted',y.counted,'why',y.why,'done',y.done) order by y.start_at desc),'[]')
    from (select * from _reward_bookings(me) x where x.done or x.counted>0 order by x.start_at desc limit 60) y));
end $function$;

-- What anyone may see: the levels when it's on, or with the owner's private preview link
create or replace function public.rewards_public(p_key text default null)
returns jsonb language sql stable security definer set search_path to 'public' as $function$
 select case when p.is_on or p.preview_key=p_key then jsonb_build_object('on',p.is_on,'levels',p.levels,'min_rating',p.min_rating,'min_reviews',p.min_reviews) else jsonb_build_object('on',false) end from reward_program p $function$;

-- 7. Admin -> Rewards
create or replace function public._reward_fee_pct()
returns numeric language sql stable security definer set search_path to 'public' as $function$
 select coalesce((select (value#>>'{}')::numeric from settings where key='service_fee_pct'),0)+coalesce((select (value#>>'{}')::numeric from settings where key='commission_pct'),0) $function$;

create or replace function public.admin_rewards()
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _staff_or_die(); pr reward_program; boss boolean; begin
 perform refresh_host_rewards();
 select * into pr from reward_program;
 select role='admin' into boss from profiles where id=me;
 return (with
  b as materialized (select * from _reward_bookings() x where x.counted>0),
  t as (select b.host_id, sum(b.counted) filter (where b.done) total, sum(b.counted) filter (where not b.done) coming, sum(b.earned) filter (where b.done) earned, count(*) filter (where b.done) n, count(distinct b.guest_id) filter (where b.done) guests from b group by 1),
  -- the newest 300 is plenty: what waits for the owner always comes first
  r as materialized (select w.*, row_number() over (order by case w.status when 'approved' then 1 when 'reached' then case when w.ready then 0 else 2 end when 'paid' then 3 else 4 end, coalesce(w.paid_at,w.reached_at) desc, w.level) ord from host_rewards w order by ord limit 300),
  g as (select b.host_id, b.guest_id, count(*) n, sum(b.counted) total, row_number() over (partition by b.host_id order by count(*) desc, sum(b.counted) desc) rk from b where b.done and b.host_id in (select r.host_id from r where r.status in ('reached','approved')) group by 1,2),
  m as (select g.host_id, jsonb_agg(jsonb_build_object('name',coalesce(nullif(q.full_name,''),q.email,'Guest'),'n',g.n,'total',g.total) order by g.rk) most from g join profiles q on q.id=g.guest_id where g.rk<=5 group by 1)
  select jsonb_build_object('on',pr.is_on,'levels',pr.levels,'min_rating',pr.min_rating,'min_reviews',pr.min_reviews,'key',pr.preview_key,'since',pr.on_since,'fee_pct',_reward_fee_pct(),'can_edit',boss,
   'rewards',(select coalesce(jsonb_agg(jsonb_build_object('id',r.id,'host_id',r.host_id,'host',coalesce(nullif(p.full_name,''),p.email,'Host'),'email',p.email,'phone',p.phone,
      'level',r.level,'name',r.name,'target',r.target_paise,'cash',r.cash_paise,'trip',r.trip_paise,'status',r.status,'ready',r.ready,'reached_at',r.reached_at,'decided_at',r.decided_at,'paid_at',r.paid_at,'ref',r.pay_ref,'note',r.note,
      'tax',case when r.status='paid' then r.tax_paise else _reward_tax(r.id) end,
      'total',coalesce(t.total,0),'earned',coalesce(t.earned,0),'count',coalesce(t.n,0),'guests',coalesce(t.guests,0),
      'spent',(select coalesce(sum(o.cash_paise+o.trip_paise),0) from host_rewards o where o.host_id=r.host_id and o.id<>r.id and o.status in ('approved','paid')),
      'rating',rt.rating,'reviews',rt.n,'most',case when r.status in ('reached','approved') then m.most end,
      'pay',case when h.user_id is null then null else jsonb_build_object('holder',h.account_holder,'account',h.bank_account,'ifsc',h.bank_ifsc,'upi',h.upi_id,'pan',h.pan) end) order by r.ord),'[]')
     from r join profiles p on p.id=r.host_id left join host_profiles h on h.user_id=r.host_id left join t on t.host_id=r.host_id left join m on m.host_id=r.host_id
     left join lateral (select round(avg(v.rating)::numeric,2) rating, count(*) n from reviews v join listings l on l.id=v.listing_id where l.host_id=r.host_id and v.target='listing' and v.published_at is not null and not v.hidden) rt on true),
   'hosts',(select coalesce(jsonb_agg(to_jsonb(q) order by q.total desc nulls last),'[]') from (select coalesce(nullif(p.full_name,''),p.email,'Host') host, t.total, t.coming, t.n,
      (select coalesce(max(l.host_level),0) from listings l where l.host_id=t.host_id) level from t join profiles p on p.id=t.host_id order by t.total desc nulls last limit 50) q),
   'sum',(select jsonb_build_object('counted',coalesce(sum(t.total),0),'earned',coalesce(sum(t.earned),0),'hosts',count(*) filter (where t.n>0)) from t),
   'given',(select coalesce(sum(cash_paise+trip_paise),0) from host_rewards where status='paid'),
   'owed',(select coalesce(sum(cash_paise+trip_paise),0) from host_rewards where status='approved' or (status='reached' and ready)),
   'tax_held',(select coalesce(sum(tax_paise),0) from host_rewards where status='paid')));
end $function$;

-- Change the numbers or the switch. It refuses numbers that would cost more than SkipNight earns.
create or replace function public.admin_save_rewards(p_on boolean, p_levels jsonb)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _admin_or_die(); was reward_program; fee numeric := _reward_fee_pct(); i int; lv jsonb; nm text; tg bigint; ca bigint; tr bigint; prev bigint := 0; cost bigint := 0; earn bigint; clean jsonb := '[]'; names text[] := '{}'; begin
 select * into was from reward_program for update;
 if p_levels is null or jsonb_typeof(p_levels)<>'array' or jsonb_array_length(p_levels)<>3 then raise exception 'There have to be three levels'; end if;
 for i in 1..3 loop
  lv := p_levels->(i-1); nm := regexp_replace(trim(coalesce(lv->>'name','')),'\s+',' ','g');
  if length(nm) not between 2 and 16 or nm ~ '[<>&"\\]' or nm ~ '[[:cntrl:]]' then raise exception 'Level % needs a name with 2 to 16 letters', i; end if;
  if lower(nm)=any(names) then raise exception 'Two levels are both called %', nm; end if;
  names := names||lower(nm);
  begin tg := (lv->>'target_paise')::bigint; ca := (lv->>'cash_paise')::bigint; tr := coalesce((lv->>'trip_paise')::bigint,0);
  exception when others then raise exception '%: check the amounts', nm; end;
  if tg is null or ca is null or tg%100<>0 or ca%100<>0 or tr%100<>0 or tg<100000 or tg>100000000000 or ca<0 or tr<0 then raise exception '%: check the amounts', nm; end if;
  if ca+tr<=0 then raise exception '%: add a reward', nm; end if;
  if tg<=prev then raise exception '% has to need more bookings than the level before it', nm; end if;
  cost := cost+ca+tr; earn := round(tg*fee/100)::bigint; prev := tg;
  if cost>=earn then raise exception '%: by then the rewards cost % but SkipNight has only earned %. Raise the booking amount or lower the reward.', nm, _inr(cost), _inr(earn); end if;
  if cost>2000000 and round(cost*0.10)>ca then raise exception '%: the cash has to cover the 10%% tax on the trip. Make the cash bigger or the trip smaller.', nm; end if;
  clean := clean||jsonb_build_object('name',nm,'target_paise',tg,'cash_paise',ca,'trip_paise',tr);
 end loop;
 update reward_program set levels=clean, is_on=coalesce(p_on,is_on), on_since=case when p_on and not was.is_on then now() when p_on is false then null else on_since end, updated_at=now();
 insert into settings(key,value,updated_at) values ('host_levels',case when coalesce(p_on,was.is_on) then jsonb_build_object('on',true,'names',(select jsonb_agg(e->>'name') from jsonb_array_elements(clean) e)) else '{"on":false}'::jsonb end,now())
  on conflict (key) do update set value=excluded.value, updated_at=now();
 if coalesce(p_on,was.is_on)<>was.is_on then perform _audit(case when p_on then 'rewards_on' else 'rewards_off' end,'reward_program',null,'{}'); end if;
 if clean<>was.levels then perform _audit('rewards_numbers','reward_program',null,jsonb_build_object('before',_levels_text(was.levels),'now',_levels_text(clean))); end if;
 perform refresh_host_rewards(); perform refresh_top_hosts();
 return jsonb_build_object('on',coalesce(p_on,was.is_on),'levels',clean);
end $function$;

create or replace function public.admin_reward_decide(p_id uuid, p_ok boolean, p_note text default null)
returns void language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _admin_or_die(); r host_rewards; begin
 select * into r from host_rewards where id=p_id;
 if r.id is null then raise exception 'Reward not found'; end if;
 perform refresh_host_rewards(r.host_id);
 select * into r from host_rewards where id=p_id for update;
 if r.status in ('approved','paid') and p_ok then raise exception 'Already approved'; end if;
 if r.status='paid' then raise exception 'This one is already paid'; end if;
 if p_ok then
  if r.status='declined' then
   update host_rewards set status='reached', note=null where id=p_id; perform refresh_host_rewards(r.host_id);
   select * into r from host_rewards where id=p_id;
  end if;
  if not r.ready then raise exception 'Not yet: the booking total or the rating is too low right now'; end if;
  update host_rewards set status='approved', decided_at=now(), note=null where id=p_id;
  perform notify(r.host_id,'reward','Your '||r.name||' reward is approved',
   _inr(r.cash_paise)||case when r.trip_paise>0 then ' and a trip worth '||_inr(r.trip_paise) else '' end||case when exists(select 1 from host_profiles where user_id=r.host_id and (bank_account is not null or upi_id is not null)) then ' is on the way.' else ' is ready. Add your bank or UPI details so we can send it.' end,
   case when exists(select 1 from host_profiles where user_id=r.host_id and (bank_account is not null or upi_id is not null)) then 'host#rewards' else 'host#payoutinfo' end);
  perform _audit('reward_approved','host_rewards',p_id,jsonb_build_object('level',r.name,'cash',_inr(r.cash_paise),'trip',case when r.trip_paise>0 then _inr(r.trip_paise) end));
 else
  if coalesce(trim(p_note),'')='' then raise exception 'Say why. The host sees it.'; end if;
  update host_rewards set status='declined', ready=false, decided_at=now(), note=left(trim(p_note),300) where id=p_id;
  perform notify(r.host_id,'reward','About your '||r.name||' reward',left(trim(p_note),300),'host#rewards');
  perform _audit('reward_declined','host_rewards',p_id,jsonb_build_object('level',r.name,'why',left(trim(p_note),300)));
 end if;
 perform refresh_host_rewards(r.host_id);
end $function$;

-- Only after the money has left the bank. The tax is fixed here, for the tax year it was paid in.
create or replace function public.admin_reward_paid(p_id uuid, p_ref text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _admin_or_die(); r host_rewards; tax bigint; begin
 if coalesce(trim(p_ref),'')='' then raise exception 'Add the bank transfer reference (UTR)'; end if;
 select * into r from host_rewards where id=p_id;
 if r.id is null then raise exception 'Reward not found'; end if;
 perform 1 from host_rewards where host_id=r.host_id order by id for update; -- one at a time per host, so the tax adds up
 select * into r from host_rewards where id=p_id;
 if r.status='paid' then raise exception 'Already marked paid'; end if;
 if r.status<>'approved' then raise exception 'Approve it first'; end if;
 tax := _reward_tax(p_id);
 if tax>0 and not exists(select 1 from host_profiles where user_id=r.host_id and pan is not null) then raise exception 'This host has to add a PAN first, because tax is held back on this reward'; end if;
 update host_rewards set status='paid', paid_at=now(), pay_ref=left(trim(p_ref),80), tax_paise=tax where id=p_id;
 perform notify(r.host_id,'reward',_inr(r.cash_paise-tax)||' sent for reaching '||r.name,
  case when tax>0 then _inr(tax)||' was held back as tax and is paid in your name. ' else '' end||'Transfer reference: '||left(trim(p_ref),80)||'.'||case when r.trip_paise>0 then ' We''ll contact you to plan your trip.' else '' end,'host#rewards');
 perform _audit('reward_paid','host_rewards',p_id,jsonb_build_object('level',r.name,'sent',_inr(r.cash_paise-tax),'tax',_inr(tax),'utr',left(trim(p_ref),80)));
 return jsonb_build_object('sent',r.cash_paise-tax,'tax',tax);
end $function$;

-- 8. Existing parts that need to know about the levels
-- The level badge takes the place of "Top host" while the rewards are on
create or replace function public.refresh_top_hosts()
returns void language plpgsql security definer set search_path to 'public' as $function$
declare h uuid; s jsonb; ok boolean; levels_on boolean := coalesce((select is_on from reward_program),false); begin perform set_config('skipnight.sys_ok','1',true);
 for h in select distinct host_id from listings where status='listed' and not is_sample loop
   s := host_stats_for(h);
   ok := not levels_on and (s->>'stays')::int>=5 and coalesce((s->>'rating')::numeric,0)>=4.8 and (s->>'response_rate')::numeric>=90 and (s->>'cancel_rate')::numeric<1;
   update listings set top_host=ok where host_id=h and top_host is distinct from ok;
 end loop; end $function$;

create or replace function public.host_card(p_listing uuid)
returns jsonb language sql stable security definer set search_path to 'public' as $function$
 select jsonb_build_object('name',coalesce(nullif(p.preferred_name,''),nullif(split_part(p.full_name,' ',1),''),'Your host'),'photo',p.photo_url,
  'since',extract(year from p.created_at)::int,'top',l.top_host,'level',l.host_level,'verified',p.id_status='verified',
  'reviews',(select count(*) from reviews r join listings x on x.id=r.listing_id where x.host_id=l.host_id and r.target='listing' and r.published_at is not null and not r.hidden),
  'rating',(select round(avg(r.rating)::numeric,2) from reviews r join listings x on x.id=r.listing_id where x.host_id=l.host_id and r.target='listing' and r.published_at is not null and not r.hidden),
  'homes',(select count(*) from listings x where x.host_id=l.host_id and x.status='listed'))
 from listings l join profiles p on p.id=l.host_id where l.id=p_listing and l.status='listed' $function$;

-- Search order: 1 to 3 points by level, where Top host gave 3
do $do$
declare src text := pg_get_functiondef('public.refresh_listing_scores()'::regprocedure); out text; begin
 if position('b.host_level' in src)>0 then return; end if;
 out := replace(replace(src,'case when b.top_host then 3 else 0 end','greatest(case when b.top_host then 3 else 0 end,b.host_level)'),'l.max_guests, l.top_host,','l.max_guests, l.top_host, l.host_level,');
 if position('b.host_level' in out)=0 or position('l.host_level,' in out)=0 then raise exception 'refresh_listing_scores has changed, check it by hand'; end if;
 execute out;
end $do$;

-- Reward messages can go out by email, under the same switch as ID and home results
do $do$
declare src text := pg_get_functiondef('public.claim_notifications(integer)'::regprocedure); out text; begin
 out := replace(src,$q$n.kind in ('id','home')$q$,$q$n.kind in ('id','home','reward')$q$);
 if position('''reward''' in out)=0 then raise exception 'claim_notifications has changed, check it by hand'; end if;
 execute out;
end $do$;

-- The number on the Rewards tab in Admin
do $do$
declare src text := pg_get_functiondef('public.admin_overview()'::regprocedure); out text; begin
 out := replace(src,$q$'tickets_open',$q$,$q$'rewards_pending',(select count(*) from host_rewards where status='approved' or (status='reached' and ready)),
  'tickets_open',$q$);
 if position('rewards_pending' in src)>0 then return; end if;
 if out=src then raise exception 'admin_overview has changed, check it by hand'; end if;
 execute out;
end $do$;

-- Tell the owner when a reward waits for them
do $do$
declare src text := pg_get_functiondef('public.owner_alerts()'::regprocedure); out text; begin
 if position('host_rewards' in src)>0 then return; end if;
 out := replace(src,$q$ return n;
end $q$,$q$ -- a host reached a level and everything checks out
 for r in select w.id, w.name, coalesce(nullif(p.full_name,''),'A host') nm, _inr(w.cash_paise)||case when w.trip_paise>0 then ' and a trip worth '||_inr(w.trip_paise) else '' end prize
          from host_rewards w join profiles p on p.id=w.host_id where w.status='reached' and w.ready
            and not exists(select 1 from staff_alerted a where a.kind='reward' and a.ref=w.id::text) limit 20 loop
  insert into staff_alerted(kind,ref) values ('reward',r.id::text) on conflict do nothing;
  insert into notifications(user_id,kind,title,body,link)
   select id,'staff','Reward to approve: '||r.name,r.nm||' reached '||r.name||'. The reward is '||r.prize||'. Check their bookings and approve it.','admin#rewards' from profiles where role in ('staff','admin');
  n := n+1;
 end loop;
 return n;
end $q$);
 if out=src then raise exception 'owner_alerts has changed, check it by hand'; end if;
 execute out;
end $do$;

-- 9. Who may call what
revoke all on function public._inr(bigint), public._levels_text(jsonb), public._admin_or_die(), public._reward_bookings(uuid,timestamptz), public._reward_tax(uuid), public._reward_fee_pct(), public.refresh_host_rewards(uuid) from public, anon, authenticated;
revoke all on function public.my_host_level(), public.admin_rewards(), public.admin_save_rewards(boolean,jsonb), public.admin_reward_decide(uuid,boolean,text), public.admin_reward_paid(uuid,text) from public, anon;
grant execute on function public.my_host_level(), public.admin_rewards(), public.admin_save_rewards(boolean,jsonb), public.admin_reward_decide(uuid,boolean,text), public.admin_reward_paid(uuid,text) to authenticated;
revoke all on function public.rewards_public(text) from public;
grant execute on function public.rewards_public(text) to anon, authenticated;

select cron.schedule('skipnight-host-rewards','7,37 * * * *','select public.refresh_host_rewards()');
