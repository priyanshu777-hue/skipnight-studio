-- SkipNight's growth plans: ways to grow that cost nothing up front, because money only goes out after SkipNight has earned it.
--   levels   Sapphire, Emerald and Black Diamond: cash rewards a host reaches with real bookings
--   starter  a small first reward (Pearl), so a new host gets a win early
--   own      the host's own link: on guests they bring, the host pays 0% instead of the normal commission
--   invite   a host brings another host
--   month    the best host in each city gets the first place in search for a month
--   partner  photographers, decorators and planners get a share of the bookings their customers make
-- Every plan has its own switch in Admin and starts OFF. While a plan is off, nobody sees anything of it.
-- What counts: finished rupee bookings, paid through SkipNight, by a guest whose ID is checked, with no money given back.
-- Safety: rewards and partner shares together never get more than half of what SkipNight has really earned from a host.
-- SkipNight never sends money by itself: the owner approves each reward, pays it by hand and marks it paid.

-- 1. The plans (one row) and the rewards hosts have reached
create table if not exists public.reward_program (
  id boolean primary key default true check (id),
  is_on boolean not null default false,                -- the three levels
  levels jsonb not null,
  min_rating numeric not null default 4.5,
  min_reviews int not null default 3,
  starter_on boolean not null default false,
  starter jsonb not null default '{"name":"Pearl","target_paise":1500000,"cash_paise":50000}',
  own_on boolean not null default false,
  own_pct numeric not null default 0,                  -- what the host pays on guests they bring
  invite_on boolean not null default false,
  invite_cash bigint not null default 100000,
  invite_earn bigint not null default 500000,          -- once SkipNight has earned this from the new host
  month_on boolean not null default false,
  month_done date,                                     -- the last month a winner was picked for
  partner_on boolean not null default false,
  partner_pct numeric not null default 5,
  pay_max numeric not null default 0.5,                -- the safety limit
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
  kind text not null default 'level' check (kind in ('level','starter','invite')),
  level int not null default 0 check (level between 0 and 3),        -- 1 to 3 for a level
  about uuid references public.profiles(id) on delete restrict,      -- the new host this one brought
  name text not null,
  target_paise bigint not null,
  cash_paise bigint not null,
  trip_paise bigint not null default 0,
  status text not null default 'reached' check (status in ('reached','approved','paid','declined')),
  ready boolean not null default false,
  wait text,
  reached_at timestamptz not null default now(),
  decided_at timestamptz,
  note text,
  tax_paise bigint not null default 0,
  paid_at timestamptz,
  pay_ref text,
  check ((kind='level')=(level>0)), check ((kind='invite')=(about is not null)));
comment on column public.host_rewards.wait is 'Why the owner can''t approve it yet: total (too few bookings), rating, or earned (the safety limit).';
create unique index if not exists host_rewards_once on public.host_rewards(host_id,kind,level) where kind<>'invite';
create unique index if not exists host_rewards_invite on public.host_rewards(about) where kind='invite';
create index if not exists host_rewards_open_idx on public.host_rewards(status) where status in ('reached','approved');
alter table public.host_rewards enable row level security;
revoke all on public.host_rewards from anon, authenticated;
grant select on public.host_rewards to authenticated;
do $do$ begin
 if not exists(select 1 from pg_policies where schemaname='public' and tablename='host_rewards' and policyname='own rewards') then
  create policy "own rewards" on public.host_rewards for select to authenticated using (host_id=(select auth.uid()) or (select public.is_staff()));
 end if;
end $do$;

-- 2. Who brought whom
create table if not exists public.host_codes (      -- the code in a host's links
  host_id uuid primary key references public.profiles(id) on delete cascade,
  code text not null unique,
  created_at timestamptz not null default now());
create table if not exists public.host_guests (     -- a guest belongs to whoever brought them first, and that never changes
  host_id uuid not null references public.profiles(id) on delete cascade,
  guest_id uuid not null references public.profiles(id) on delete cascade,
  via text not null check (via in ('link','skipnight')),
  created_at timestamptz not null default now(),
  primary key (host_id, guest_id));
create index if not exists host_guests_guest_idx on public.host_guests(guest_id);
create table if not exists public.host_invites (
  new_host uuid primary key references public.profiles(id) on delete cascade,
  by_host uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  check (new_host<>by_host));
create index if not exists host_invites_by_idx on public.host_invites(by_host);
create table if not exists public.host_months (     -- the winners
  month date not null, city text not null,
  host_id uuid not null references public.profiles(id) on delete cascade,
  amount_paise bigint not null, bookings int not null,
  primary key (month, city));
create index if not exists host_months_host_idx on public.host_months(host_id);
create table if not exists public.partners (
  user_id uuid primary key references public.profiles(id) on delete restrict,
  code text not null unique,
  name text not null,
  kind text not null check (kind in ('photographer','decorator','planner','caterer','makeup','other')),
  city text, link text,
  paused boolean not null default false, note text,
  created_at timestamptz not null default now());
create table if not exists public.partner_guests (
  guest_id uuid primary key references public.profiles(id) on delete cascade,
  partner_id uuid not null references public.partners(user_id) on delete cascade,
  created_at timestamptz not null default now());
create index if not exists partner_guests_partner_idx on public.partner_guests(partner_id);
create table if not exists public.partner_bookings ( -- kept apart from the booking, so the host and the guest don't see it
  booking_id uuid primary key references public.bookings(id) on delete cascade,
  partner_id uuid not null references public.partners(user_id) on delete restrict,
  pct numeric not null);
create index if not exists partner_bookings_partner_idx on public.partner_bookings(partner_id);
create table if not exists public.partner_payouts (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners(user_id) on delete restrict,
  amount_paise bigint not null check (amount_paise>0),
  tax_paise bigint not null default 0,
  pay_ref text not null,
  paid_at timestamptz not null default now());
create index if not exists partner_payouts_partner_idx on public.partner_payouts(partner_id);
-- The city a home counts for. The same list as functions/_cities.json, without the airports.
create table if not exists public.metros (name text primary key, lat double precision not null, lng double precision not null, km int not null);
insert into public.metros values ('Lucknow',26.85,80.95,45),('Delhi',28.61,77.21,45),('Gurugram',28.46,77.03,25),('Noida',28.54,77.39,25),('Mumbai',19.08,72.88,45),
 ('Bengaluru',12.97,77.59,45),('Pune',18.52,73.86,45),('Hyderabad',17.39,78.49,45),('Jaipur',26.91,75.79,45),('Goa',15.49,73.83,60) on conflict (name) do nothing;
-- Only the functions below touch these tables
do $do$ declare t text; begin
 foreach t in array array['host_codes','host_guests','host_invites','host_months','partners','partner_guests','partner_bookings','partner_payouts','metros'] loop
  execute format('alter table public.%I enable row level security',t); execute format('revoke all on public.%I from anon, authenticated',t);
 end loop;
end $do$;

-- 3. The badges on a home. Only these functions can set them.
alter table public.listings add column if not exists host_level smallint not null default 0;
alter table public.listings add column if not exists month_host boolean not null default false;
grant select (host_level, month_host) on public.listings to anon, authenticated;
-- On a booking: the host's fee in %, when the guest came through the host's own link. Empty = the normal fee.
alter table public.bookings add column if not exists link_pct numeric;
-- What every page may know: which plans are on, and what the levels are called
insert into public.settings(key,value) values ('host_levels','{"on":false}') on conflict (key) do nothing;

create or replace function public.protect_listing()
returns trigger language plpgsql security definer set search_path to 'public' as $function$
begin
  if not public.is_staff() and current_setting('role',true) in ('authenticated','anon') and coalesce(current_setting('skipnight.sys_ok',true),'')<>'1' then
    if tg_op = 'INSERT' then
      new.status := 'draft'; new.is_sample := false; new.top_host := false; new.host_level := 0; new.month_host := false; new.rating_avg := null; new.review_count := 0; new.submitted_at := null; new.review_note := null;
    else
      if new.status in ('listed','in_review') and old.status not in ('listed','paused') then new.status := old.status; end if;
      if new.status not in ('listed','paused','draft') then new.status := old.status; end if;
      new.is_sample := old.is_sample; new.top_host := old.top_host; new.host_level := old.host_level; new.month_host := old.month_host; new.rating_avg := old.rating_avg; new.review_count := old.review_count;
      new.submitted_at := old.submitted_at; new.review_note := old.review_note;
    end if;
  end if;
  return new;
end $function$;

-- 4. Small helpers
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

-- a setting that holds a percentage
create or replace function public._pct(p_key text)
returns numeric language sql stable security definer set search_path to 'public' as $function$ select coalesce((select (value#>>'{}')::numeric from settings where key=p_key),0) $function$;

create or replace function public._metro(p_lat double precision, p_lng double precision, p_city text)
returns text language sql stable security definer set search_path to 'public' as $function$
 select coalesce((select m.name from (select name, km, 6371*2*asin(sqrt(least(1,power(sin(radians(p_lat-lat)/2),2)+cos(radians(lat))*cos(radians(p_lat))*power(sin(radians(p_lng-lng)/2),2)))) d from metros) m
   where p_lat is not null and p_lng is not null and m.d<=m.km order by m.d limit 1), nullif(trim(p_city),''), 'India') $function$;

create or replace function public._new_code()
returns text language sql volatile set search_path to 'public' as $function$
 select string_agg(substr('abcdefghjkmnpqrstuvwxyz23456789',1+floor(random()*31)::int,1),'') from generate_series(1,7) $function$;

create or replace function public._host_code(p_host uuid)
returns text language plpgsql security definer set search_path to 'public' as $function$
declare c text; begin
 select code into c from host_codes where host_id=p_host;
 while c is null loop
  insert into host_codes(host_id,code) values (p_host,_new_code()) on conflict do nothing;
  select code into c from host_codes where host_id=p_host;
 end loop;
 return c;
end $function$;

-- 5. Whose guest is it? The first answer stays. Someone who has booked, saved or written to this host's homes before was found on SkipNight.
create or replace function public._whose_guest(p_host uuid, p_guest uuid, p_link boolean)
returns text language plpgsql security definer set search_path to 'public' as $function$
declare v text; begin
 select via into v from host_guests where host_id=p_host and guest_id=p_guest;
 if v is not null then return v; end if;
 insert into host_guests(host_id,guest_id,via) values (p_host,p_guest,
  case when p_link and not exists(select 1 from bookings where host_id=p_host and guest_id=p_guest) and not exists(select 1 from threads where host_id=p_host and guest_id=p_guest)
    and not exists(select 1 from wishlists w join listings l on l.id=w.listing_id where w.user_id=p_guest and l.host_id=p_host) then 'link' else 'skipnight' end) on conflict do nothing;
 select via into v from host_guests where host_id=p_host and guest_id=p_guest;
 return v;
end $function$;

-- Someone opens a host's link. Works before they have an account; the site then keeps the code for 30 days.
create or replace function public.open_host_link(p_code text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare pr reward_program; h uuid; me uuid := auth.uid(); begin
 select * into pr from reward_program;
 if pr.id is null or not pr.own_on then return '{"on":false}'; end if;
 select host_id into h from host_codes where code=lower(trim(coalesce(p_code,'')));
 if h is null or h=me then return '{"on":true,"ok":false}'; end if;
 return jsonb_build_object('on',true,'ok',me is null or _whose_guest(h,me,true)='link','pct',pr.own_pct,
  'homes',(select coalesce(jsonb_agg(id),'[]') from listings where host_id=h and status='listed'));
end $function$;

-- After logging in: remember who brought this person. Also tells the site which homes have the host's own rate for them.
create or replace function public.claim_guest_links(p_codes text[] default '{}', p_partner text default null)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := auth.uid(); pr reward_program; c text; h uuid; begin
 if me is null then return '{"own":[]}'; end if;
 select * into pr from reward_program;
 if pr.id is null then return '{"own":[]}'; end if;
 if pr.own_on then
  foreach c in array (coalesce(p_codes,'{}'))[1:20] loop
   select host_id into h from host_codes where code=lower(trim(c));
   if h is not null and h<>me then perform _whose_guest(h,me,true); end if;
  end loop;
 end if;
 if pr.partner_on and coalesce(trim(p_partner),'')<>'' and not exists(select 1 from bookings where guest_id=me and status in ('confirmed','checked_in','completed','no_show')) then
  insert into partner_guests(guest_id,partner_id) select me, p.user_id from partners p where p.code=lower(trim(p_partner)) and not p.paused and p.user_id<>me on conflict do nothing;
 end if;
 return jsonb_build_object('pct',pr.own_pct,'own',case when pr.own_on then (select coalesce(jsonb_agg(l.id),'[]') from host_guests g join listings l on l.host_id=g.host_id and l.status='listed' where g.guest_id=me and g.via='link') else '[]'::jsonb end);
end $function$;

-- A new host says who brought them. Only before their first home is live, and only once.
create or replace function public.claim_host_invite(p_code text)
returns text language plpgsql security definer set search_path to 'public' as $function$
declare me profiles; h uuid; begin
 select * into me from profiles where id=auth.uid();
 if me.id is null then return 'login'; end if;
 if not coalesce((select invite_on from reward_program),false) then return 'off'; end if;
 if exists(select 1 from host_invites where new_host=me.id) then return 'already'; end if;
 select c.host_id into h from host_codes c join profiles p on p.id=c.host_id and not p.banned where c.code=lower(trim(coalesce(p_code,'')));
 if h is null then return 'invalid'; end if;
 if h=me.id then return 'self'; end if;
 if exists(select 1 from listings where host_id=me.id and status<>'draft') then return 'not_new'; end if;
 insert into host_invites(new_host,by_host) values (me.id,h) on conflict do nothing;
 perform notify(h,'reward',coalesce(nullif(split_part(me.full_name,' ',1),''),'A new host')||' joined through your link',
  'You get '||_inr((select invite_cash from reward_program))||' once their bookings have paid '||_inr((select invite_earn from reward_program))||' in SkipNight fees.','host#rewards');
 return 'ok';
end $function$;

-- 6. A new booking: which fee does the host pay, and did a partner bring the guest?
create or replace function public.booking_source()
returns trigger language plpgsql security definer set search_path to 'public' as $function$
declare pr reward_program; begin
 if tg_op='INSERT' then
  select * into pr from reward_program;
  new.link_pct := null;
  if pr.own_on and new.guest_id<>new.host_id and _whose_guest(new.host_id,new.guest_id,false)='link' then new.link_pct := pr.own_pct; end if;
 end if;
 if new.link_pct is not null then new.commission_paise := round((new.slot_price_paise+new.addons_paise)*new.link_pct/100); end if;
 return new;
end $function$;
-- the name puts it before a_bookings_money, which works out the two payments from the fee
create or replace trigger a_booking_source before insert or update of slot_price_paise, addons_paise, commission_paise, link_pct on public.bookings for each row execute function public.booking_source();

-- What a partner gets from one booking: their share, but never more than the safety limit allows
create or replace function public._partner_fee(p_price bigint, p_earned bigint, p_pct numeric)
returns bigint language sql stable security definer set search_path to 'public' as $function$
 select greatest(least(round(p_price*p_pct/100)::bigint, floor(p_earned*(select pay_max from reward_program))::bigint),0) $function$;

create or replace function public.partner_booking()
returns trigger language plpgsql security definer set search_path to 'public' as $function$
declare b partner_bookings; begin
 if tg_op='INSERT' then
  if new.link_pct is null then
   insert into partner_bookings(booking_id,partner_id,pct)
    select new.id, g.partner_id, r.partner_pct from partner_guests g join partners p on p.user_id=g.partner_id and not p.paused cross join reward_program r
    where r.partner_on and g.guest_id=new.guest_id and g.partner_id not in (new.guest_id,new.host_id) and g.created_at>now()-interval '12 months';
  end if;
 elsif new.status='confirmed' and old.status is distinct from 'confirmed' then
  select * into b from partner_bookings where booking_id=new.id;
  if b.booking_id is not null then
   perform notify(b.partner_id,'reward','Your customer booked a home','You get '||_inr(_partner_fee(new.slot_price_paise::bigint+new.addons_paise-coalesce(new.host_discount_paise,0),
     new.service_fee_paise::bigint+new.commission_paise-(new.discount_paise-coalesce(new.host_discount_paise,0))-new.credit_used_paise,b.pct))||' once their visit is over.','#partner');
  end if;
 end if;
 return null;
end $function$;
create or replace trigger partner_booking after insert or update of status on public.bookings for each row execute function public.partner_booking();

-- Codes, points and credit come out of SkipNight's part. On a host's own link that part is small, so they stay for another home.
do $do$
declare src text := pg_get_functiondef('public.create_booking_v3(uuid,timestamptz,integer,integer,uuid[],boolean,text,boolean)'::regprocedure); out text; begin
 if position('b.link_pct' in src)>0 then return; end if;
 out := replace(src,$q$ select * into b from bookings where id=bid;
$q$,$q$ select * into b from bookings where id=bid;
 if b.link_pct is not null then
  if v_code<>'' then raise exception 'Codes don''t work on a booking through the host''s own link. Keep yours for another home.'; end if;
  p_use_credit := false;
 end if;
$q$);
 out := replace(out,'elsif me.referred_by is not null and not exists','elsif b.link_pct is null and me.referred_by is not null and not exists');
 if position('p_use_credit := false' in out)=0 or position('b.link_pct is null and me.referred_by' in out)=0 then raise exception 'create_booking_v3 has changed, check it by hand'; end if;
 execute out;
end $do$;

-- 7. What counts. One row per booking; "why" says why one doesn't count.
-- price = the home and the extras after the host's own discount. earned = what SkipNight kept from it. partner_fee = what a partner gets out of that.
create or replace function public._reward_bookings(p_host uuid default null, p_from timestamptz default null, p_partner uuid default null)
returns table(booking_id uuid, host_id uuid, guest_id uuid, listing_id uuid, home text, start_at timestamptz, end_at timestamptz, done boolean, price bigint, counted bigint, earned bigint, why text, link numeric, partner_fee bigint)
language sql stable security definer set search_path to 'public' as $function$
 select x.id, x.hid, x.gid, x.lid, x.title, x.s, x.e, x.done, x.price, case when x.why is null then x.price else 0 end, case when x.why is null then x.earned else 0 end, x.why, x.link_pct,
  case when x.why is null and x.pct is not null then greatest(least(round(x.price*x.pct/100)::bigint, floor(x.earned*x.pay_max)::bigint),0) else 0 end
 from (
  select b.id, b.host_id hid, b.guest_id gid, b.listing_id lid, l.title, b.start_at s, b.end_at e, (b.status='no_show' or b.end_at<now()) done, b.link_pct, pb.pct, pr.pay_max,
   greatest(b.slot_price_paise::bigint+b.addons_paise-coalesce(b.host_discount_paise,0),0) price,
   b.service_fee_paise::bigint+b.commission_paise-(b.discount_paise-coalesce(b.host_discount_paise,0))-b.credit_used_paise earned,
   case when b.status='no_show' then 'no_show'
        when b.guest_id=b.host_id then 'own'
        when b.currency<>'INR' then 'currency'
        when coalesce(m.paid,0)<=0 then 'unpaid'
        when m.paid-m.back<b.upfront_paise then 'refund'
        when g.id_status is distinct from 'verified' then 'guest_id' end why
  from bookings b join listings l on l.id=b.listing_id join profiles g on g.id=b.guest_id cross join reward_program pr
  left join partner_bookings pb on pb.booking_id=b.id
  left join lateral (select sum(p.amount_paise) filter (where p.kind='charge' and p.status in ('captured','succeeded')) paid,
     coalesce(sum(p.amount_paise) filter (where p.kind='refund' and p.status in ('pending','refunded','succeeded')),0) back
    from payments p where p.booking_id=b.id) m on true
  where (p_host is null or b.host_id=p_host) and (p_from is null or b.end_at>=p_from) and (p_partner is null or pb.partner_id=p_partner) and not l.is_sample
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
-- Tax on a partner's share: 2% of everything they got in the tax year, once it passes ₹20,000
create or replace function public._partner_tax(p_partner uuid, p_amount bigint)
returns bigint language plpgsql stable security definer set search_path to 'public' as $function$
declare d date := (now() at time zone 'Asia/Kolkata')::date; fy timestamptz; given bigint; held bigint; begin
 fy := make_date(extract(year from d)::int-case when extract(month from d)<4 then 1 else 0 end,4,1)::timestamp at time zone 'Asia/Kolkata';
 select coalesce(sum(amount_paise),0), coalesce(sum(tax_paise),0) into given, held from partner_payouts where partner_id=p_partner and paid_at>=fy;
 if given+p_amount<=2000000 then return 0; end if;
 return least(greatest(round((given+p_amount)*0.02/100)::bigint*100-held,0),p_amount);
end $function$;

-- 8. The counting. Runs every half hour, and whenever a host opens their rewards.
create or replace function public.refresh_host_rewards(p_host uuid default null)
returns integer language plpgsql security definer set search_path to 'public' as $function$
declare pr reward_program; h record; lv jsonb; i int; rid uuid; good boolean; top int; made int := 0; room bigint; by_ uuid;
begin
 select * into pr from reward_program;
 if pr.id is null then return 0; end if;
 perform set_config('skipnight.sys_ok','1',true);
 for h in
  select s.hid, coalesce(c.total,0)::bigint total, coalesce(c.earned,0)::bigint earned, coalesce(c.shared,0)::bigint shared, rt.rating, rt.n from
   (select r.host_id hid from host_rewards r where r.kind<>'invite' and (p_host is null or r.host_id=p_host)
    union select r.about from host_rewards r where r.kind='invite' and (p_host is null or r.about=p_host)
    union select l.host_id from listings l where l.host_level<>0 and (p_host is null or l.host_id=p_host)
    union select b.host_id from bookings b where b.end_at<now() and b.status in ('confirmed','checked_in','completed') and (p_host is null or b.host_id=p_host)) s
   left join (select x.host_id, sum(x.counted) total, sum(x.earned) earned, sum(x.partner_fee) shared from _reward_bookings(p_host) x where x.done group by 1) c on c.host_id=s.hid
   left join lateral (select round(avg(r.rating)::numeric,2) rating, count(*) n from reviews r join listings l on l.id=r.listing_id
     where l.host_id=s.hid and r.target='listing' and r.published_at is not null and not r.hidden) rt on true
 loop
  good := coalesce(h.rating,0)>=pr.min_rating and h.n>=pr.min_reviews;
  if pr.is_on then
   for i in 1..jsonb_array_length(pr.levels) loop
    lv := pr.levels->(i-1);
    continue when h.total<(lv->>'target_paise')::bigint;
    insert into host_rewards(host_id,kind,level,name,target_paise,cash_paise,trip_paise)
     values (h.hid,'level',i,lv->>'name',(lv->>'target_paise')::bigint,(lv->>'cash_paise')::bigint,(lv->>'trip_paise')::bigint) on conflict do nothing returning id into rid;
    if rid is not null then
     made := made+1;
     perform notify(h.hid,'reward','You reached '||(lv->>'name'),
      _inr((lv->>'cash_paise')::bigint)||case when (lv->>'trip_paise')::bigint>0 then ' and a trip worth '||_inr((lv->>'trip_paise')::bigint) else '' end
      ||case when good then ' is yours as soon as we''ve checked your bookings.'
       else ' is waiting for you. It opens when your rating is '||trim_scale(pr.min_rating)||' or higher from at least '||pr.min_reviews||' reviews.' end,'host#rewards');
    end if;
   end loop;
  end if;
  if pr.starter_on and h.total>=(pr.starter->>'target_paise')::bigint then
   insert into host_rewards(host_id,kind,name,target_paise,cash_paise)
    values (h.hid,'starter',pr.starter->>'name',(pr.starter->>'target_paise')::bigint,(pr.starter->>'cash_paise')::bigint) on conflict do nothing returning id into rid;
   if rid is not null then
    made := made+1;
    perform notify(h.hid,'reward','You earned your first reward',_inr((pr.starter->>'cash_paise')::bigint)||' is yours as soon as we''ve checked your bookings.','host#rewards');
   end if;
  end if;
  if pr.invite_on and h.earned>=pr.invite_earn then
   select by_host into by_ from host_invites where new_host=h.hid and created_at>now()-interval '12 months';
   if by_ is not null then
    insert into host_rewards(host_id,kind,about,name,target_paise,cash_paise) values (by_,'invite',h.hid,'New host',pr.invite_earn,pr.invite_cash) on conflict do nothing returning id into rid;
    if rid is not null then
     made := made+1;
     perform notify(by_,'reward',(select coalesce(nullif(split_part(full_name,' ',1),''),'The host you invited') from profiles where id=h.hid)||' is doing well on SkipNight',
      'You get '||_inr(pr.invite_cash)||' for bringing them, as soon as we''ve checked their bookings.','host#rewards');
    end if;
   end if;
  end if;
  -- the safety limit: what's left of SkipNight's earnings from this host for rewards. Partner shares come first.
  select floor(h.earned*pr.pay_max)::bigint-h.shared-coalesce(sum(r.cash_paise+r.trip_paise),0) into room from host_rewards r
   where r.status in ('approved','paid') and ((r.kind<>'invite' and r.host_id=h.hid) or (r.kind='invite' and r.about=h.hid));
  update host_rewards r set wait=w.why, ready=(w.why is null) from (
    select q.id, case when case when q.kind='invite' then h.earned else h.total end<q.target_paise then 'total'
      when (q.kind='level' and not good) or (q.kind='starter' and h.n>0 and h.rating<pr.min_rating) then 'rating'
      when q.cash_paise+q.trip_paise>room then 'earned' end why
    from host_rewards q where q.status='reached' and ((q.kind<>'invite' and q.host_id=h.hid) or (q.kind='invite' and q.about=h.hid))) w
   where r.id=w.id and (r.wait is distinct from w.why or r.ready is distinct from (w.why is null));
  select coalesce(max(r.level),0) into top from host_rewards r where r.host_id=h.hid and r.kind='level' and (r.status in ('approved','paid') or (r.status='reached' and coalesce(r.wait,'earned')='earned'));
  if not (pr.is_on and good) then top := 0; end if;
  update listings l set host_level=top where l.host_id=h.hid and l.host_level<>top;
 end loop;
 return made;
end $function$;

-- 9. Host of the month. On the 2nd, once last month's stays and ID checks are in, the best host of each city moves up until the next pick.
create or replace function public.pick_month_hosts(p_now timestamptz default now())
returns integer language plpgsql security definer set search_path to 'public' as $function$
declare pr reward_program; d date := (p_now at time zone 'Asia/Kolkata')::date; m date; a timestamptz; z timestamptz; w record; n int := 0; begin
 m := (date_trunc('month',d)-interval '1 month')::date;
 select * into pr from reward_program for update;
 perform set_config('skipnight.sys_ok','1',true);
 if not coalesce(pr.month_on,false) then update listings set month_host=false where month_host; return 0; end if;
 if pr.month_done>=m or extract(day from d)<2 then return 0; end if;
 a := m::timestamp at time zone 'Asia/Kolkata'; z := (m+interval '1 month') at time zone 'Asia/Kolkata';
 for w in
  with t as (select _metro(l.lat,l.lng,l.city) city, b.host_id, sum(b.counted)::bigint amount, count(*)::int n from _reward_bookings(null,a) b join listings l on l.id=b.listing_id where b.done and b.counted>0 and b.end_at<z group by 1,2),
  f as (select t.*, count(*) over (partition by t.city) hosts from t),
  g as (select f.*, row_number() over (partition by f.city order by f.amount desc, f.n desc, f.host_id) rk from f
    cross join lateral (select avg(r.rating) rating, count(*) rn from reviews r join listings l on l.id=r.listing_id where l.host_id=f.host_id and r.target='listing' and r.published_at is not null and not r.hidden) rt
    where f.hosts>=2 and f.n>=3 and rt.rating>=pr.min_rating and rt.rn>=pr.min_reviews)
  select * from g where rk=1
 loop
  insert into host_months(month,city,host_id,amount_paise,bookings) values (m,w.city,w.host_id,w.amount,w.n) on conflict do nothing;
  perform notify(w.host_id,'reward','You''re host of the month in '||w.city,'You had the most bookings in '||to_char(m,'FMMonth')||'. Your homes there come first in search until the next winner is picked.','host#rewards');
  n := n+1;
 end loop;
 update listings l set month_host=not l.month_host where l.month_host is distinct from exists(select 1 from host_months hm where hm.month=m and hm.host_id=l.host_id and hm.city=_metro(l.lat,l.lng,l.city));
 update reward_program set month_done=m;
 perform refresh_listing_scores();
 return n;
end $function$;

-- 10. What a host sees
create or replace function public.my_host_level()
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := auth.uid(); pr reward_program; total bigint; coming bigint; ncount int; own_n int; own_saved bigint; rating numeric; nrev int; mstart timestamptz; mrank int; mof int; mine jsonb; code text; out_ jsonb; begin
 if me is null then raise exception 'Log in first'; end if;
 select * into pr from reward_program;
 if pr.id is null or not (pr.is_on or pr.starter_on or pr.own_on or pr.invite_on or pr.month_on or exists(select 1 from host_rewards where host_id=me)) then return jsonb_build_object('on',false); end if;
 perform refresh_host_rewards(me);
 select coalesce(jsonb_agg(jsonb_build_object('kind',r.kind,'level',r.level,'name',r.name,'who',case when r.kind='invite' then (select coalesce(nullif(split_part(p.full_name,' ',1),''),'A new host') from profiles p where p.id=r.about) end,
   'target',r.target_paise,'cash',r.cash_paise,'trip',r.trip_paise,'status',r.status,'ready',r.ready,'wait',r.wait,
   'reached_at',r.reached_at,'decided_at',r.decided_at,'paid_at',r.paid_at,'ref',r.pay_ref,'tax',r.tax_paise,'note',case when r.status='declined' then r.note end) order by r.level,r.reached_at),'[]') into mine
  from host_rewards r where r.host_id=me;
 out_ := jsonb_build_object('on',pr.is_on,'any',pr.is_on or pr.starter_on or pr.own_on or pr.invite_on or pr.month_on,'rewards',mine,
  'payout',exists(select 1 from host_profiles where user_id=me and (bank_account is not null or upi_id is not null)),'pan',exists(select 1 from host_profiles where user_id=me and pan is not null));
 if not (out_->>'any')::boolean then return out_; end if;
 select coalesce(sum(x.counted) filter (where x.done),0), coalesce(sum(x.counted) filter (where not x.done),0), count(*) filter (where x.done and x.counted>0),
   count(*) filter (where x.link is not null and x.why is null), coalesce(sum(round(x.price*(_pct('commission_pct')-x.link)/100)) filter (where x.link is not null and x.why is null),0)
  into total, coming, ncount, own_n, own_saved from _reward_bookings(me) x;
 select round(avg(r.rating)::numeric,2), count(*) into rating, nrev from reviews r join listings l on l.id=r.listing_id where l.host_id=me and r.target='listing' and r.published_at is not null and not r.hidden;
 if pr.own_on or pr.invite_on then code := _host_code(me); end if;
 mstart := date_trunc('month',now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata';
 out_ := out_||jsonb_build_object('levels',case when pr.is_on then pr.levels else '[]'::jsonb end,'starter',case when pr.starter_on then pr.starter end,'min_rating',pr.min_rating,'min_reviews',pr.min_reviews,
  'total',total,'coming',coming,'count',ncount,'rating',rating,'reviews',nrev,'rating_ok',coalesce(rating,0)>=pr.min_rating and nrev>=pr.min_reviews,
  'level',(select coalesce(max(host_level),0) from listings where host_id=me),
  'own',case when pr.own_on then jsonb_build_object('pct',pr.own_pct,'normal',_pct('commission_pct'),'code',code,'guests',(select count(*) from host_guests where host_id=me and via='link'),'bookings',own_n,'saved',own_saved) end,
  'invite',case when pr.invite_on then jsonb_build_object('cash',pr.invite_cash,'earn',pr.invite_earn,'code',code,'list',(select coalesce(jsonb_agg(jsonb_build_object('who',coalesce(nullif(split_part(p.full_name,' ',1),''),'New host'),'at',i.created_at,
     'step',case when exists(select 1 from host_rewards r where r.kind='invite' and r.about=i.new_host) then 'done' when exists(select 1 from bookings b where b.host_id=i.new_host and b.status in ('confirmed','checked_in','completed') and b.end_at<now()) then 'earning'
       when exists(select 1 from listings l where l.host_id=i.new_host and l.status='listed') then 'live' else 'joined' end) order by i.created_at desc),'[]') from (select * from host_invites where by_host=me order by created_at desc limit 50) i join profiles p on p.id=i.new_host)) end,
  'bookings',(select coalesce(jsonb_agg(jsonb_build_object('id',y.booking_id,'home',y.home,'at',y.start_at,'price',y.price,'counted',y.counted,'why',y.why,'done',y.done,'own',y.link is not null) order by y.start_at desc),'[]')
    from (select * from _reward_bookings(me) x where x.done or x.counted>0 order by x.start_at desc limit 60) y));
 if pr.is_on or pr.starter_on then
  select count(*), max(z.rk) filter (where z.hid=me) into mof, mrank from (select x.host_id hid, rank() over (order by sum(x.counted) desc) rk from _reward_bookings(null,mstart) x where x.done and x.counted>0 group by 1) z;
  if mof>=5 then out_ := out_||jsonb_build_object('month',jsonb_build_object('rank',mrank,'of',mof)); end if;
 end if;
 if pr.month_on then
  out_ := out_||jsonb_build_object('champ',(with c as (select _metro(l.lat,l.lng,l.city) city, x.host_id, sum(x.counted) amount from _reward_bookings(null,mstart) x join listings l on l.id=x.listing_id where x.done and x.counted>0 group by 1,2),
     r as (select city, host_id, rank() over (partition by city order by amount desc) rk, count(*) over (partition by city) n from c),
     h as (select _metro(l.lat,l.lng,l.city) city from listings l where l.host_id=me and l.status='listed' group by 1 order by count(*) desc limit 1)
    select jsonb_build_object('city',coalesce((select city from r where host_id=me order by rk limit 1),(select city from h)),'rank',(select rk from r where host_id=me order by rk limit 1),
      'of',(select max(n) from r where r.city=coalesce((select city from r q where q.host_id=me order by rk limit 1),(select city from h))),
      'now',(select jsonb_agg(hm.city) from host_months hm where hm.host_id=me and hm.month=pr.month_done),
      'won',(select count(*) from host_months hm where hm.host_id=me))));
 end if;
 return out_;
end $function$;

-- What anyone may see: only the plans that are on. The owner's private preview link shows them all.
create or replace function public.rewards_public(p_key text default null)
returns jsonb language sql stable security definer set search_path to 'public' as $function$
 select jsonb_build_object('on',p.is_on)||case when p.is_on or k then jsonb_build_object('levels',p.levels,'min_rating',p.min_rating,'min_reviews',p.min_reviews) else '{}' end
  ||case when p.starter_on or k then jsonb_build_object('starter',p.starter) else '{}' end
  ||case when p.own_on or k then jsonb_build_object('own',jsonb_build_object('pct',p.own_pct,'normal',_pct('commission_pct'))) else '{}' end
  ||case when p.invite_on or k then jsonb_build_object('invite',jsonb_build_object('cash',p.invite_cash,'earn',p.invite_earn)) else '{}' end
  ||case when p.month_on or k then '{"champ":true}'::jsonb else '{}' end
  ||case when p.partner_on or k then jsonb_build_object('partner',jsonb_build_object('pct',p.partner_pct)) else '{}' end
 from (select *, coalesce(preview_key=p_key,false) k from reward_program) p $function$;

-- 11. Partners
create or replace function public._partner_money(p_partner uuid)
returns table(guests int, stays int, coming bigint, earned bigint, paid bigint, due bigint)
language sql stable security definer set search_path to 'public' as $function$
 select (select count(*)::int from partner_guests where partner_id=p_partner), x.n, x.coming, x.earned, y.paid, x.earned-y.paid
 from (select count(*) filter (where b.done and b.partner_fee>0)::int n, coalesce(sum(b.partner_fee) filter (where not b.done),0)::bigint coming, coalesce(sum(b.partner_fee) filter (where b.done),0)::bigint earned from _reward_bookings(null,null,p_partner) b) x,
  (select coalesce(sum(amount_paise),0)::bigint paid from partner_payouts where partner_id=p_partner) y $function$;

create or replace function public.partner_join(p_name text, p_kind text, p_city text default null, p_link text default null)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me profiles; nm text := regexp_replace(trim(coalesce(p_name,'')),'\s+',' ','g'); ct text := nullif(regexp_replace(trim(coalesce(p_city,'')),'\s+',' ','g'),''); ln text := nullif(trim(coalesce(p_link,'')),''); begin
 select * into me from profiles where id=auth.uid();
 if me.id is null then raise exception 'Log in first'; end if;
 if me.banned then raise exception 'This account can''t join'; end if;
 if not coalesce((select partner_on from reward_program),false) and not exists(select 1 from partners where user_id=me.id) then raise exception 'The partner plan isn''t open right now'; end if;
 if not me.email_verified then raise exception 'Verify your email first'; end if;
 if length(nm) not between 2 and 60 or nm ~ '[<>[:cntrl:]]' then raise exception 'Enter your business name'; end if;
 if coalesce(p_kind,'') not in ('photographer','decorator','planner','caterer','makeup','other') then raise exception 'Pick what you do'; end if;
 if length(ct)>60 or length(ln)>160 or coalesce(ct,'')||coalesce(ln,'') ~ '[<>[:cntrl:]]' then raise exception 'Check the city and the link'; end if;
 update partners set name=nm, kind=p_kind, city=ct, link=ln where user_id=me.id;
 while not exists(select 1 from partners where user_id=me.id) loop
  insert into partners(user_id,code,name,kind,city,link) values (me.id,_new_code(),nm,p_kind,ct,ln) on conflict do nothing;
 end loop;
 return my_partner();
end $function$;

create or replace function public.my_partner()
returns jsonb language plpgsql stable security definer set search_path to 'public' as $function$
declare me uuid := auth.uid(); pr reward_program; p partners; m record; begin
 select * into pr from reward_program;
 select * into p from partners where user_id=me;
 if p.user_id is null then return jsonb_build_object('on',coalesce(pr.partner_on,false),'pct',case when pr.partner_on then pr.partner_pct end); end if;
 select * into m from _partner_money(me);
 return jsonb_build_object('on',coalesce(pr.partner_on,false),'pct',pr.partner_pct,'me',jsonb_build_object('name',p.name,'kind',p.kind,'city',p.city,'link',p.link,'code',p.code,'paused',p.paused,'note',case when p.paused then p.note end),
  'guests',m.guests,'stays',m.stays,'coming',m.coming,'earned',m.earned,'paid',m.paid,'due',greatest(m.due,0),'min',50000,
  'payout',(select jsonb_build_object('holder',h.account_holder,'upi',h.upi_id,'account',case when h.bank_account is not null then '••'||right(h.bank_account,4) end,'pan',h.pan is not null) from host_profiles h where h.user_id=me and (h.upi_id is not null or h.bank_account is not null)),
  'list',(select coalesce(jsonb_agg(jsonb_build_object('at',b.start_at,'price',b.price,'fee',b.partner_fee,'done',b.done,'why',b.why) order by b.start_at desc),'[]') from (select * from _reward_bookings(null,null,me) x order by x.start_at desc limit 60) b),
  'payouts',(select coalesce(jsonb_agg(jsonb_build_object('at',o.paid_at,'amount',o.amount_paise,'tax',o.tax_paise,'ref',o.pay_ref) order by o.paid_at desc),'[]') from (select * from partner_payouts where partner_id=me order by paid_at desc limit 24) o));
end $function$;

-- 12. Admin
create or replace function public.admin_rewards()
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _staff_or_die(); pr reward_program; boss boolean; begin
 perform refresh_host_rewards();
 select * into pr from reward_program;
 select role='admin' into boss from profiles where id=me;
 return (with
  b as materialized (select * from _reward_bookings() x where x.counted>0),
  t as (select b.host_id, sum(b.counted) filter (where b.done) total, sum(b.counted) filter (where not b.done) coming, sum(b.earned) filter (where b.done) earned, sum(b.partner_fee) filter (where b.done) shared, count(*) filter (where b.done) n, count(distinct b.guest_id) filter (where b.done) guests, count(*) filter (where b.done and b.link is not null) own from b group by 1),
  -- the newest 300 is plenty: what waits for the owner always comes first. "fund" is the host whose bookings pay for the reward.
  r as materialized (select w.*, case when w.kind='invite' then w.about else w.host_id end fund, row_number() over (order by case w.status when 'approved' then 1 when 'reached' then case when w.ready then 0 else 2 end when 'paid' then 3 else 4 end, coalesce(w.paid_at,w.reached_at) desc, w.level) ord from host_rewards w order by ord limit 300),
  g as (select b.host_id, b.guest_id, count(*) n, sum(b.counted) total, row_number() over (partition by b.host_id order by count(*) desc, sum(b.counted) desc) rk from b where b.done and b.host_id in (select r.fund from r where r.status in ('reached','approved')) group by 1,2),
  m as (select g.host_id, jsonb_agg(jsonb_build_object('name',coalesce(nullif(q.full_name,''),q.email,'Guest'),'n',g.n,'total',g.total) order by g.rk) most from g join profiles q on q.id=g.guest_id where g.rk<=5 group by 1),
  pm as (select p.*, z.* from partners p cross join lateral _partner_money(p.user_id) z)
  select jsonb_build_object('on',pr.is_on,'levels',pr.levels,'min_rating',pr.min_rating,'min_reviews',pr.min_reviews,'key',pr.preview_key,'since',pr.on_since,'can_edit',boss,
   'fee_pct',_pct('service_fee_pct')+_pct('commission_pct'),'guest_pct',_pct('service_fee_pct'),'host_pct',_pct('commission_pct'),'pay_max',pr.pay_max,
   'plans',jsonb_build_object('starter',jsonb_build_object('on',pr.starter_on)||pr.starter,'own',jsonb_build_object('on',pr.own_on,'pct',pr.own_pct),'invite',jsonb_build_object('on',pr.invite_on,'cash',pr.invite_cash,'earn',pr.invite_earn),
     'month',jsonb_build_object('on',pr.month_on),'partner',jsonb_build_object('on',pr.partner_on,'pct',pr.partner_pct)),
   'rewards',(select coalesce(jsonb_agg(jsonb_build_object('id',r.id,'kind',r.kind,'host_id',r.host_id,'host',coalesce(nullif(p.full_name,''),p.email,'Host'),'email',p.email,'phone',p.phone,
      'about',(select coalesce(nullif(a.full_name,''),a.email) from profiles a where a.id=r.about),
      'level',r.level,'name',r.name,'target',r.target_paise,'cash',r.cash_paise,'trip',r.trip_paise,'status',r.status,'ready',r.ready,'wait',r.wait,'reached_at',r.reached_at,'decided_at',r.decided_at,'paid_at',r.paid_at,'ref',r.pay_ref,'note',r.note,
      'tax',case when r.status='paid' then r.tax_paise else _reward_tax(r.id) end,
      'total',coalesce(t.total,0),'earned',coalesce(t.earned,0),'shared',coalesce(t.shared,0),'own',coalesce(t.own,0),'count',coalesce(t.n,0),'guests',coalesce(t.guests,0),
      'spent',(select coalesce(sum(o.cash_paise+o.trip_paise),0) from host_rewards o where o.id<>r.id and o.status in ('approved','paid') and ((o.kind<>'invite' and o.host_id=r.fund) or (o.kind='invite' and o.about=r.fund))),
      'rating',rt.rating,'reviews',rt.n,'most',case when r.status in ('reached','approved') then m.most end,
      'pay',case when h.user_id is null then null else jsonb_build_object('holder',h.account_holder,'account',h.bank_account,'ifsc',h.bank_ifsc,'upi',h.upi_id,'pan',h.pan) end) order by r.ord),'[]')
     from r join profiles p on p.id=r.host_id left join host_profiles h on h.user_id=r.host_id left join t on t.host_id=r.fund left join m on m.host_id=r.fund
     left join lateral (select round(avg(v.rating)::numeric,2) rating, count(*) n from reviews v join listings l on l.id=v.listing_id where l.host_id=r.fund and v.target='listing' and v.published_at is not null and not v.hidden) rt on true),
   'hosts',(select coalesce(jsonb_agg(to_jsonb(q) order by q.total desc nulls last),'[]') from (select coalesce(nullif(p.full_name,''),p.email,'Host') host, t.total, t.coming, t.n, t.own,
      (select coalesce(max(l.host_level),0) from listings l where l.host_id=t.host_id) level from t join profiles p on p.id=t.host_id order by t.total desc nulls last limit 50) q),
   'partners',(select coalesce(jsonb_agg(jsonb_build_object('id',pm.user_id,'name',pm.name,'person',p.full_name,'kind',pm.kind,'city',pm.city,'link',pm.link,'email',p.email,'phone',p.phone,'code',pm.code,'paused',pm.paused,'note',pm.note,'at',pm.created_at,
      'guests',pm.guests,'stays',pm.stays,'coming',pm.coming,'earned',pm.earned,'paid',pm.paid,'due',greatest(pm.due,0),'tax',case when pm.due>0 then _partner_tax(pm.user_id,pm.due) else 0 end,
      'pay',case when h.user_id is null then null else jsonb_build_object('holder',h.account_holder,'account',h.bank_account,'ifsc',h.bank_ifsc,'upi',h.upi_id,'pan',h.pan) end) order by pm.due desc, pm.created_at desc),'[]') from pm join profiles p on p.id=pm.user_id left join host_profiles h on h.user_id=pm.user_id),
   'invites',(select coalesce(jsonb_agg(jsonb_build_object('new',coalesce(nullif(n.full_name,''),n.email),'by',coalesce(nullif(b2.full_name,''),b2.email),'at',i.created_at,'earned',coalesce(t.earned,0)) order by i.created_at desc),'[]') from (select * from host_invites order by created_at desc limit 50) i join profiles n on n.id=i.new_host join profiles b2 on b2.id=i.by_host left join t on t.host_id=i.new_host),
   'winners',(select coalesce(jsonb_agg(jsonb_build_object('month',hm.month,'city',hm.city,'host',coalesce(nullif(p.full_name,''),p.email),'amount',hm.amount_paise,'n',hm.bookings) order by hm.month desc, hm.city),'[]') from (select * from host_months order by month desc limit 40) hm join profiles p on p.id=hm.host_id),
   'sum',(select jsonb_build_object('counted',coalesce(sum(t.total),0),'earned',coalesce(sum(t.earned),0),'hosts',count(*) filter (where t.n>0),'own',coalesce(sum(t.own),0),'linked',(select count(*) from host_guests where via='link')) from t),
   'given',(select coalesce(sum(cash_paise+trip_paise),0) from host_rewards where status='paid')+(select coalesce(sum(amount_paise),0) from partner_payouts),
   'owed',(select coalesce(sum(cash_paise+trip_paise),0) from host_rewards where status='approved' or (status='reached' and ready))+(select coalesce(sum(greatest(pm.due,0)),0) from pm),
   'tax_held',(select coalesce(sum(tax_paise),0) from host_rewards where status='paid')+(select coalesce(sum(tax_paise),0) from partner_payouts)));
end $function$;

-- The plans may never cost more than the safety limit, even if every guest came through a host's own link
create or replace function public._plans_check(p reward_program)
returns void language plpgsql stable security definer set search_path to 'public' as $function$
declare svc numeric := _pct('service_fee_pct'); com numeric := _pct('commission_pct'); low numeric := svc+case when p.own_on then p.own_pct else com end; lv record; cost bigint := 0; prev bigint := 0; lim bigint; begin
 if p.own_on and (p.own_pct is null or p.own_pct<0 or p.own_pct>=com) then raise exception 'The fee on a host''s own link has to be lower than the normal %', trim_scale(com)||'%'; end if;
 for lv in select * from (select 0 n, p.starter->>'name' nm, (p.starter->>'target_paise')::bigint tg, (p.starter->>'cash_paise')::bigint c where p.starter_on
   union all select n::int, e->>'name', (e->>'target_paise')::bigint, (e->>'cash_paise')::bigint+coalesce((e->>'trip_paise')::bigint,0) from jsonb_array_elements(p.levels) with ordinality x(e,n) where p.is_on) z order by n loop
  if lv.tg<=prev then raise exception '% has to need more bookings than the step before it', lv.nm; end if;
  prev := lv.tg; cost := cost+lv.c; lim := floor(lv.tg*low/100*p.pay_max);
  if cost>lim then raise exception '%: by then the rewards cost %, but they can''t be more than half of what SkipNight earns, which is %. Raise the booking amount or lower the reward.', lv.nm, _inr(cost), _inr(lim); end if;
 end loop;
 if p.invite_on and (p.invite_cash<10000 or p.invite_cash>floor(p.invite_earn*p.pay_max)) then raise exception 'The reward for bringing a host can''t be more than half of what SkipNight has earned by then, which is %', _inr(floor(p.invite_earn*p.pay_max)::bigint); end if;
 if p.partner_on and (p.partner_pct is null or p.partner_pct<=0 or p.partner_pct>(svc+com)*p.pay_max) then raise exception 'A partner''s share has to be between 0 and %', trim_scale((svc+com)*p.pay_max)||'%'; end if;
end $function$;

-- What the pages may know, without asking the database each time
create or replace function public._plans_public()
returns void language sql security definer set search_path to 'public' as $function$
 insert into settings(key,value,updated_at) select 'host_levels', jsonb_strip_nulls(jsonb_build_object('on',p.is_on,'names',case when p.is_on then (select jsonb_agg(e->>'name') from jsonb_array_elements(p.levels) e) end,
   'own',nullif(p.own_on,false),'champ',nullif(p.month_on,false),'invite',nullif(p.invite_on,false),'partner',case when p.partner_on then p.partner_pct end)), now() from reward_program p
  on conflict (key) do update set value=excluded.value, updated_at=now() $function$;

-- Change the levels or their switch
create or replace function public.admin_save_rewards(p_on boolean, p_levels jsonb)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _admin_or_die(); was reward_program; try reward_program; i int; lv jsonb; nm text; tg bigint; ca bigint; tr bigint; cost bigint := 0; clean jsonb := '[]'; names text[] := '{}'; begin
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
  cost := cost+ca+tr;
  if cost>2000000 and round(cost*0.10)>ca then raise exception '%: the cash has to cover the 10%% tax on the trip. Make the cash bigger or the trip smaller.', nm; end if;
  clean := clean||jsonb_build_object('name',nm,'target_paise',tg,'cash_paise',ca,'trip_paise',tr);
 end loop;
 try := was; try.levels := clean; try.is_on := true; perform _plans_check(try);
 update reward_program set levels=clean, is_on=coalesce(p_on,is_on), on_since=case when p_on and not was.is_on then now() when p_on is false then null else on_since end, updated_at=now();
 perform _plans_public();
 if coalesce(p_on,was.is_on)<>was.is_on then perform _audit(case when p_on then 'rewards_on' else 'rewards_off' end,'reward_program',null,'{}'); end if;
 if clean<>was.levels then perform _audit('rewards_numbers','reward_program',null,jsonb_build_object('before',_levels_text(was.levels),'now',_levels_text(clean))); end if;
 perform refresh_host_rewards(); perform refresh_top_hosts();
 return jsonb_build_object('on',coalesce(p_on,was.is_on),'levels',clean);
end $function$;

-- Change one of the other plans: its numbers, its switch, or both
create or replace function public.admin_save_plan(p_plan text, p_on boolean, p jsonb default '{}')
returns void language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _admin_or_die(); was reward_program; n reward_program; t reward_program; nm text; begin
 select * into was from reward_program for update; n := was;
 begin
  if p_plan='own' then n.own_on := coalesce(p_on,n.own_on); n.own_pct := coalesce((p->>'pct')::numeric,n.own_pct);
  elsif p_plan='starter' then n.starter_on := coalesce(p_on,n.starter_on);
   nm := regexp_replace(trim(coalesce(p->>'name',n.starter->>'name')),'\s+',' ','g');
   n.starter := jsonb_build_object('name',nm,'target_paise',coalesce((p->>'target_paise')::bigint,(n.starter->>'target_paise')::bigint),'cash_paise',coalesce((p->>'cash_paise')::bigint,(n.starter->>'cash_paise')::bigint));
  elsif p_plan='invite' then n.invite_on := coalesce(p_on,n.invite_on); n.invite_cash := coalesce((p->>'cash')::bigint,n.invite_cash); n.invite_earn := coalesce((p->>'earn')::bigint,n.invite_earn);
  elsif p_plan='month' then n.month_on := coalesce(p_on,n.month_on);
  elsif p_plan='partner' then n.partner_on := coalesce(p_on,n.partner_on); n.partner_pct := coalesce((p->>'pct')::numeric,n.partner_pct);
  else raise exception 'Unknown plan'; end if;
 exception when invalid_text_representation or numeric_value_out_of_range then raise exception 'Check the amounts'; end;
 if p_plan='starter' and (length(nm) not between 2 and 16 or nm ~ '[<>&"\\]' or nm ~ '[[:cntrl:]]') then raise exception 'The first reward needs a name with 2 to 16 letters'; end if;
 if (n.starter->>'target_paise')::bigint%100<>0 or (n.starter->>'cash_paise')::bigint%100<>0 or (n.starter->>'target_paise')::bigint<100000 or (n.starter->>'cash_paise')::bigint<=0 or n.invite_cash%100<>0 or n.invite_earn%100<>0 or n.invite_cash<=0 or n.invite_earn>10000000000 then raise exception 'Check the amounts'; end if;
 t := n; if p_plan='own' then t.own_on := true; elsif p_plan='starter' then t.starter_on := true; elsif p_plan='invite' then t.invite_on := true; elsif p_plan='partner' then t.partner_on := true; end if;
 perform _plans_check(t);
 -- the first winner is picked for the month the plan was switched on in, not for the month before
 if n.month_on and not was.month_on then n.month_done := (date_trunc('month',now() at time zone 'Asia/Kolkata')-interval '1 month')::date; end if;
 update reward_program set own_on=n.own_on, own_pct=n.own_pct, starter_on=n.starter_on, starter=n.starter, invite_on=n.invite_on, invite_cash=n.invite_cash, invite_earn=n.invite_earn,
  month_on=n.month_on, month_done=n.month_done, partner_on=n.partner_on, partner_pct=n.partner_pct, updated_at=now();
 perform _plans_public();
 perform _audit('plan_'||p_plan||case when p_on then '_on' when p_on is false then '_off' else '_numbers' end,'reward_program',null,p);
 if p_plan='month' and not n.month_on then perform pick_month_hosts(); perform refresh_listing_scores(); end if;
 if p_plan in ('starter','invite') then perform refresh_host_rewards(); end if;
end $function$;

create or replace function public.admin_reward_decide(p_id uuid, p_ok boolean, p_note text default null)
returns void language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _admin_or_die(); r host_rewards; begin
 select * into r from host_rewards where id=p_id;
 if r.id is null then raise exception 'Reward not found'; end if;
 perform refresh_host_rewards(coalesce(r.about,r.host_id));
 select * into r from host_rewards where id=p_id for update;
 if r.status in ('approved','paid') and p_ok then raise exception 'Already approved'; end if;
 if r.status='paid' then raise exception 'This one is already paid'; end if;
 if p_ok then
  if r.status='declined' then
   update host_rewards set status='reached', note=null where id=p_id; perform refresh_host_rewards(coalesce(r.about,r.host_id));
   select * into r from host_rewards where id=p_id;
  end if;
  if not r.ready then raise exception '%', case r.wait when 'earned' then 'Not yet: rewards can''t be more than half of what SkipNight has earned from these bookings' else 'Not yet: the booking total or the rating is too low right now' end; end if;
  update host_rewards set status='approved', decided_at=now(), note=null where id=p_id;
  perform notify(r.host_id,'reward',case when r.kind='invite' then 'Your reward for bringing a host is approved' else 'Your '||r.name||' reward is approved' end,
   _inr(r.cash_paise)||case when r.trip_paise>0 then ' and a trip worth '||_inr(r.trip_paise) else '' end||case when exists(select 1 from host_profiles where user_id=r.host_id and (bank_account is not null or upi_id is not null)) then ' is on the way.' else ' is ready. Add your bank or UPI details so we can send it.' end,
   case when exists(select 1 from host_profiles where user_id=r.host_id and (bank_account is not null or upi_id is not null)) then 'host#rewards' else 'host#payoutinfo' end);
  perform _audit('reward_approved','host_rewards',p_id,jsonb_build_object('level',r.name,'cash',_inr(r.cash_paise),'trip',case when r.trip_paise>0 then _inr(r.trip_paise) end));
 else
  if coalesce(trim(p_note),'')='' then raise exception 'Say why. The host sees it.'; end if;
  update host_rewards set status='declined', ready=false, decided_at=now(), note=left(trim(p_note),300) where id=p_id;
  perform notify(r.host_id,'reward',case when r.kind='invite' then 'About your reward for bringing a host' else 'About your '||r.name||' reward' end,left(trim(p_note),300),'host#rewards');
  perform _audit('reward_declined','host_rewards',p_id,jsonb_build_object('level',r.name,'why',left(trim(p_note),300)));
 end if;
 perform refresh_host_rewards(coalesce(r.about,r.host_id));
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
 perform notify(r.host_id,'reward',_inr(r.cash_paise-tax)||case when r.kind='invite' then ' sent for bringing a host' else ' sent for reaching '||r.name end,
  case when tax>0 then _inr(tax)||' was held back as tax and is paid in your name. ' else '' end||'Transfer reference: '||left(trim(p_ref),80)||'.'||case when r.trip_paise>0 then ' We''ll contact you to plan your trip.' else '' end,'host#rewards');
 perform _audit('reward_paid','host_rewards',p_id,jsonb_build_object('level',r.name,'sent',_inr(r.cash_paise-tax),'tax',_inr(tax),'utr',left(trim(p_ref),80)));
 return jsonb_build_object('sent',r.cash_paise-tax,'tax',tax);
end $function$;
-- Pay a partner everything that's due, after the money has left the bank
create or replace function public.admin_partner_paid(p_partner uuid, p_amount bigint, p_ref text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _admin_or_die(); p partners; due bigint; tax bigint; begin
 if coalesce(trim(p_ref),'')='' then raise exception 'Add the bank transfer reference (UTR)'; end if;
 select * into p from partners where user_id=p_partner for update;
 if p.user_id is null then raise exception 'Partner not found'; end if;
 select m.due into due from _partner_money(p_partner) m;
 if due<=0 then raise exception 'Nothing is due to this partner'; end if;
 if p_amount is distinct from due then raise exception 'The amount has changed to %. Check it and try again.', _inr(due); end if;
 tax := _partner_tax(p_partner,due);
 if tax>0 and not exists(select 1 from host_profiles where user_id=p_partner and pan is not null) then raise exception 'This partner has to add a PAN first, because tax is held back on this payment'; end if;
 insert into partner_payouts(partner_id,amount_paise,tax_paise,pay_ref) values (p_partner,due,tax,left(trim(p_ref),80));
 perform notify(p_partner,'reward',_inr(due-tax)||' sent to you',case when tax>0 then _inr(tax)||' was held back as tax and is paid in your name. ' else '' end||'Transfer reference: '||left(trim(p_ref),80)||'.','#partner');
 perform _audit('partner_paid','partners',p_partner,jsonb_build_object('partner',p.name,'sent',_inr(due-tax),'tax',_inr(tax),'utr',left(trim(p_ref),80)));
 return jsonb_build_object('sent',due-tax,'tax',tax);
end $function$;

create or replace function public.admin_partner_pause(p_partner uuid, p_paused boolean, p_note text default null)
returns void language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _admin_or_die(); p partners; begin
 select * into p from partners where user_id=p_partner for update;
 if p.user_id is null then raise exception 'Partner not found'; end if;
 if p_paused and coalesce(trim(p_note),'')='' then raise exception 'Say why. The partner sees it.'; end if;
 update partners set paused=p_paused, note=case when p_paused then left(trim(p_note),300) end where user_id=p_partner;
 perform notify(p_partner,'reward',case when p_paused then 'Your partner link is paused' else 'Your partner link works again' end,coalesce(left(trim(p_note),300),'New customers who use your link count again.'),'#partner');
 perform _audit(case when p_paused then 'partner_paused' else 'partner_resumed' end,'partners',p_partner,jsonb_build_object('partner',p.name,'why',left(trim(p_note),300)));
end $function$;

-- 13. Existing parts that need to know about the plans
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
  'since',extract(year from p.created_at)::int,'top',l.top_host,'level',l.host_level,'champ',l.month_host,'verified',p.id_status='verified',
  'reviews',(select count(*) from reviews r join listings x on x.id=r.listing_id where x.host_id=l.host_id and r.target='listing' and r.published_at is not null and not r.hidden),
  'rating',(select round(avg(r.rating)::numeric,2) from reviews r join listings x on x.id=r.listing_id where x.host_id=l.host_id and r.target='listing' and r.published_at is not null and not r.hidden),
  'homes',(select count(*) from listings x where x.host_id=l.host_id and x.status='listed'))
 from listings l join profiles p on p.id=l.host_id where l.id=p_listing and l.status='listed' $function$;

-- Search order: 1 to 3 points by level, where Top host gave 3. The host of the month comes first.
do $do$
declare src text := pg_get_functiondef('public.refresh_listing_scores()'::regprocedure); out text; begin
 if position('b.host_level' in src)>0 then return; end if;
 out := replace(replace(src,'case when b.top_host then 3 else 0 end','greatest(case when b.top_host then 3 else 0 end,b.host_level)+case when b.month_host then 100 else 0 end'),'l.max_guests, l.top_host,','l.max_guests, l.top_host, l.host_level, l.month_host,');
 if position('b.host_level' in out)=0 or position('l.month_host,' in out)=0 then raise exception 'refresh_listing_scores has changed, check it by hand'; end if;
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
 out := replace(src,$q$'tickets_open',$q$,$q$'rewards_pending',(select count(*) from host_rewards where status='approved' or (status='reached' and ready))+(select count(*) from partners p cross join lateral _partner_money(p.user_id) m where m.due>=50000),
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
end $q$,$q$ -- a reward is ready to approve
 for r in select w.id, w.name, w.kind, coalesce(nullif(p.full_name,''),'A host') nm, _inr(w.cash_paise)||case when w.trip_paise>0 then ' and a trip worth '||_inr(w.trip_paise) else '' end prize
          from host_rewards w join profiles p on p.id=w.host_id where w.status='reached' and w.ready
            and not exists(select 1 from staff_alerted a where a.kind='reward' and a.ref=w.id::text) limit 20 loop
  insert into staff_alerted(kind,ref) values ('reward',r.id::text) on conflict do nothing;
  insert into notifications(user_id,kind,title,body,link)
   select id,'staff','Reward to approve: '||case when r.kind='invite' then 'brought a host' else r.name end,r.nm||case when r.kind='invite' then ' brought a new host' else ' reached '||r.name end||'. The reward is '||r.prize||'. Check the bookings and approve it.','admin#rewards' from profiles where role in ('staff','admin');
  n := n+1;
 end loop;
 -- a partner has ₹500 or more coming: once a month
 for r in select p.user_id id, p.name, m.due from partners p cross join lateral _partner_money(p.user_id) m where m.due>=50000
            and not exists(select 1 from staff_alerted a where a.kind='partner' and a.ref=p.user_id::text||to_char(now() at time zone 'Asia/Kolkata','YYYY-MM')) limit 20 loop
  insert into staff_alerted(kind,ref) values ('partner',r.id::text||to_char(now() at time zone 'Asia/Kolkata','YYYY-MM')) on conflict do nothing;
  insert into notifications(user_id,kind,title,body,link) select id,'staff','Pay a partner: '||r.name,_inr(r.due)||' is due for the customers they brought.','admin#rewards' from profiles where role in ('staff','admin');
  n := n+1;
 end loop;
 return n;
end $q$);
 if out=src then raise exception 'owner_alerts has changed, check it by hand'; end if;
 execute out;
end $do$;

-- 14. Who may call what
revoke all on function public._inr(bigint), public._levels_text(jsonb), public._admin_or_die(), public._pct(text), public._metro(double precision,double precision,text), public._new_code(), public._host_code(uuid), public._whose_guest(uuid,uuid,boolean),
 public.booking_source(), public._partner_fee(bigint,bigint,numeric), public.partner_booking(), public._reward_bookings(uuid,timestamptz,uuid), public._reward_tax(uuid), public._partner_tax(uuid,bigint), public.refresh_host_rewards(uuid),
 public.pick_month_hosts(timestamptz), public._partner_money(uuid), public._plans_check(reward_program), public._plans_public() from public, anon, authenticated;
revoke all on function public.my_host_level(), public.claim_guest_links(text[],text), public.claim_host_invite(text), public.partner_join(text,text,text,text), public.my_partner(), public.admin_rewards(), public.admin_save_rewards(boolean,jsonb), public.admin_save_plan(text,boolean,jsonb),
 public.admin_reward_decide(uuid,boolean,text), public.admin_reward_paid(uuid,text), public.admin_partner_paid(uuid,bigint,text), public.admin_partner_pause(uuid,boolean,text) from public, anon;
grant execute on function public.my_host_level(), public.claim_guest_links(text[],text), public.claim_host_invite(text), public.partner_join(text,text,text,text), public.my_partner(), public.admin_rewards(), public.admin_save_rewards(boolean,jsonb), public.admin_save_plan(text,boolean,jsonb),
 public.admin_reward_decide(uuid,boolean,text), public.admin_reward_paid(uuid,text), public.admin_partner_paid(uuid,bigint,text), public.admin_partner_pause(uuid,boolean,text) to authenticated;
revoke all on function public.rewards_public(text), public.open_host_link(text) from public;
grant execute on function public.rewards_public(text), public.open_host_link(text) to anon, authenticated;

select cron.schedule('skipnight-host-rewards','7,37 * * * *','select public.refresh_host_rewards()');
select cron.schedule('skipnight-host-month','25 19 * * *','select public.pick_month_hosts()');
