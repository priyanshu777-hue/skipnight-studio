-- Three additions to the growth plans:
--   1. the joining bonus: a host sees it on their page the day their first home goes live, and can withdraw it after enough finished bookings
--   2. withdrawing: a host asks for the money that is ready. Only then the owner has to check and pay it.
--   3. the limit: every plan closes by itself once SkipNight has 10,000 hosts with a live home (the owner's rule)
-- The safety rule stays the same: rewards and partner shares together are never more than half of what SkipNight earned.

alter table public.reward_program add column if not exists join_on boolean not null default false;
alter table public.reward_program add column if not exists join_cash bigint not null default 100000;     -- ₹1,000
alter table public.reward_program add column if not exists join_target bigint not null default 5000000;  -- after ₹50,000 of bookings
alter table public.reward_program add column if not exists host_limit int not null default 10000 check (host_limit between 1 and 10000000);
alter table public.host_rewards drop constraint if exists host_rewards_kind_check;
alter table public.host_rewards add constraint host_rewards_kind_check check (kind in ('level','starter','invite','join'));
alter table public.host_rewards add column if not exists asked_at timestamptz;                -- when the host tapped Withdraw
alter table public.host_rewards add column if not exists told smallint not null default 0;    -- 1: knows about it, 2: knows it's ready

create or replace function public._live_hosts()
returns integer language sql stable security definer set search_path to 'public' as $function$ select count(distinct host_id)::int from listings where status='listed' and not is_sample $function$;

-- Counting. New: the joining bonus, and one message when a reward is reached and one when it can be withdrawn
create or replace function public.refresh_host_rewards(p_host uuid default null)
returns integer language plpgsql security definer set search_path to 'public' as $function$
declare pr reward_program; h record; lv jsonb; i int; rid uuid; good boolean; top int; made int := 0; room bigint; by_ uuid; nw record; prize text;
begin
 select * into pr from reward_program;
 if pr.id is null then return 0; end if;
 perform set_config('skipnight.sys_ok','1',true);
 for h in
  select s.hid, coalesce(c.total,0)::bigint total, coalesce(c.earned,0)::bigint earned, coalesce(c.shared,0)::bigint shared, rt.rating, rt.n from
   (select r.host_id hid from host_rewards r where r.kind<>'invite' and (p_host is null or r.host_id=p_host)
    union select r.about from host_rewards r where r.kind='invite' and (p_host is null or r.about=p_host)
    union select l.host_id from listings l where l.host_level<>0 and (p_host is null or l.host_id=p_host)
    union select l.host_id from listings l where pr.join_on and l.status='listed' and not l.is_sample and (p_host is null or l.host_id=p_host)
    union select b.host_id from bookings b where b.end_at<now() and b.status in ('confirmed','checked_in','completed') and (p_host is null or b.host_id=p_host)) s
   left join (select x.host_id, sum(x.counted) total, sum(x.earned) earned, sum(x.partner_fee) shared from _reward_bookings(p_host) x where x.done group by 1) c on c.host_id=s.hid
   left join lateral (select round(avg(r.rating)::numeric,2) rating, count(*) n from reviews r join listings l on l.id=r.listing_id
     where l.host_id=s.hid and r.target='listing' and r.published_at is not null and not r.hidden) rt on true
 loop
  good := coalesce(h.rating,0)>=pr.min_rating and h.n>=pr.min_reviews;
  if pr.join_on and exists(select 1 from listings l where l.host_id=h.hid and l.status='listed' and not l.is_sample) then
   insert into host_rewards(host_id,kind,name,target_paise,cash_paise) values (h.hid,'join','Joining bonus',pr.join_target,pr.join_cash) on conflict do nothing returning id into rid;
   if rid is not null then made := made+1; end if;
  end if;
  if pr.is_on then
   for i in 1..jsonb_array_length(pr.levels) loop
    lv := pr.levels->(i-1);
    continue when h.total<(lv->>'target_paise')::bigint;
    insert into host_rewards(host_id,kind,level,name,target_paise,cash_paise,trip_paise)
     values (h.hid,'level',i,lv->>'name',(lv->>'target_paise')::bigint,(lv->>'cash_paise')::bigint,(lv->>'trip_paise')::bigint) on conflict do nothing returning id into rid;
    if rid is not null then made := made+1; end if;
   end loop;
  end if;
  if pr.starter_on and h.total>=(pr.starter->>'target_paise')::bigint then
   insert into host_rewards(host_id,kind,name,target_paise,cash_paise)
    values (h.hid,'starter',pr.starter->>'name',(pr.starter->>'target_paise')::bigint,(pr.starter->>'cash_paise')::bigint) on conflict do nothing returning id into rid;
   if rid is not null then made := made+1; end if;
  end if;
  if pr.invite_on and h.earned>=pr.invite_earn then
   select by_host into by_ from host_invites where new_host=h.hid and created_at>now()-interval '12 months';
   if by_ is not null then
    insert into host_rewards(host_id,kind,about,name,target_paise,cash_paise) values (by_,'invite',h.hid,'New host',pr.invite_earn,pr.invite_cash) on conflict do nothing returning id into rid;
    if rid is not null then made := made+1; end if;
   end if;
  end if;
  -- the safety limit: what's left of SkipNight's earnings from this host for rewards. Partner shares come first.
  select floor(h.earned*pr.pay_max)::bigint-h.shared-coalesce(sum(r.cash_paise+r.trip_paise),0) into room from host_rewards r
   where r.status in ('approved','paid') and ((r.kind<>'invite' and r.host_id=h.hid) or (r.kind='invite' and r.about=h.hid));
  update host_rewards r set wait=w.why, ready=(w.why is null) from (
    select q.id, case when case when q.kind='invite' then h.earned else h.total end<q.target_paise then 'total'
      when (q.kind='level' and not good) or (q.kind in ('starter','join') and h.n>0 and h.rating<pr.min_rating) then 'rating'
      when q.cash_paise+q.trip_paise>room then 'earned' end why
    from host_rewards q where q.status='reached' and ((q.kind<>'invite' and q.host_id=h.hid) or (q.kind='invite' and q.about=h.hid))) w
   where r.id=w.id and (r.wait is distinct from w.why or r.ready is distinct from (w.why is null));
  -- tell the host once when they get there, and once when the money can be withdrawn
  for nw in select r.*, (select coalesce(nullif(split_part(p.full_name,' ',1),''),'The host you invited') from profiles p where p.id=r.about) who from host_rewards r
    where r.status='reached' and (r.told=0 or (r.told=1 and r.ready)) and ((r.kind<>'invite' and r.host_id=h.hid) or (r.kind='invite' and r.about=h.hid)) order by r.target_paise loop
   prize := concat_ws(' and ',case when nw.cash_paise>0 then _inr(nw.cash_paise) end,case when nw.trip_paise>0 then 'a trip worth '||_inr(nw.trip_paise) end);
   perform notify(nw.host_id,'reward',
    case when nw.told=1 then prize||' is ready to withdraw' when nw.kind='join' then 'Your '||prize||' joining bonus is here' when nw.kind='starter' then 'You earned your first reward' when nw.kind='invite' then nw.who||' is doing well on SkipNight' else 'You reached '||nw.name end,
    case when nw.told=1 then 'Open your Rewards page and tap Withdraw.' when nw.ready then prize||' is ready. Open your Rewards page and tap Withdraw.'
     when nw.wait='rating' then prize||' is waiting for you. It opens when your rating is '||trim_scale(pr.min_rating)||' or higher'||case when nw.kind='level' then ' from at least '||pr.min_reviews||' reviews.' else '.' end
     when nw.wait='total' then 'You can withdraw it once you have '||_inr(nw.target_paise)||' in finished bookings.'
     else prize||' opens after a few more bookings.' end,'host#rewards');
   update host_rewards set told=case when nw.ready then 2 else 1 end where id=nw.id;
  end loop;
  select coalesce(max(r.level),0) into top from host_rewards r where r.host_id=h.hid and r.kind='level' and (r.status in ('approved','paid') or (r.status='reached' and coalesce(r.wait,'earned')='earned'));
  if not (pr.is_on and good) then top := 0; end if;
  update listings l set host_level=top where l.host_id=h.hid and l.host_level<>top;
 end loop;
 return made;
end $function$;
-- What a host sees. Also when every plan is closed: a reward that still waits has to say what it waits for
create or replace function public.my_host_level()
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := auth.uid(); pr reward_program; total bigint; coming bigint; ncount int; own_n int; own_saved bigint; rating numeric; nrev int; mstart timestamptz; mrank int; mof int; mine jsonb; code text; out_ jsonb; begin
 if me is null then raise exception 'Log in first'; end if;
 select * into pr from reward_program;
 if pr.id is null or not (pr.is_on or pr.starter_on or pr.own_on or pr.invite_on or pr.month_on or pr.join_on or exists(select 1 from host_rewards where host_id=me)) then return jsonb_build_object('on',false); end if;
 perform refresh_host_rewards(me);
 select coalesce(jsonb_agg(jsonb_build_object('kind',r.kind,'level',r.level,'name',r.name,'who',case when r.kind='invite' then (select coalesce(nullif(split_part(p.full_name,' ',1),''),'A new host') from profiles p where p.id=r.about) end,
   'target',r.target_paise,'cash',r.cash_paise,'trip',r.trip_paise,'status',r.status,'ready',r.ready,'wait',r.wait,
   'reached_at',r.reached_at,'asked_at',r.asked_at,'decided_at',r.decided_at,'paid_at',r.paid_at,'ref',r.pay_ref,'tax',r.tax_paise,'note',case when r.status='declined' then r.note end) order by r.level,r.reached_at),'[]') into mine
  from host_rewards r where r.host_id=me;
 out_ := jsonb_build_object('on',pr.is_on,'any',pr.is_on or pr.starter_on or pr.own_on or pr.invite_on or pr.month_on or pr.join_on,'rewards',mine,
  'payout',exists(select 1 from host_profiles where user_id=me and (bank_account is not null or upi_id is not null)),'pan',exists(select 1 from host_profiles where user_id=me and pan is not null));
 select coalesce(sum(x.counted) filter (where x.done),0), coalesce(sum(x.counted) filter (where not x.done),0), count(*) filter (where x.done and x.counted>0),
   count(*) filter (where x.link is not null and x.why is null), coalesce(sum(round(x.price*(_pct('commission_pct')-x.link)/100)) filter (where x.link is not null and x.why is null),0)
  into total, coming, ncount, own_n, own_saved from _reward_bookings(me) x;
 select round(avg(r.rating)::numeric,2), count(*) into rating, nrev from reviews r join listings l on l.id=r.listing_id where l.host_id=me and r.target='listing' and r.published_at is not null and not r.hidden;
 if pr.own_on or pr.invite_on then code := _host_code(me); end if;
 mstart := date_trunc('month',now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata';
 out_ := out_||jsonb_build_object('levels',case when pr.is_on then pr.levels else '[]'::jsonb end,'starter',case when pr.starter_on then pr.starter end,'join',case when pr.join_on then jsonb_build_object('cash_paise',pr.join_cash,'target_paise',pr.join_target) end,'until',pr.host_limit,'min_rating',pr.min_rating,'min_reviews',pr.min_reviews,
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
-- The host asks for everything that is ready. Bank or UPI details have to be there first.
create or replace function public.withdraw_rewards()
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := auth.uid(); n int; amt bigint; begin
 if me is null then raise exception 'Log in first'; end if;
 perform refresh_host_rewards(me);
 perform refresh_host_rewards(r.about) from host_rewards r where r.host_id=me and r.kind='invite' and r.status='reached';
 if not exists(select 1 from host_rewards where host_id=me and status='reached' and ready and asked_at is null) then raise exception 'Nothing is ready to withdraw yet'; end if;
 if not exists(select 1 from host_profiles where user_id=me and (bank_account is not null or upi_id is not null)) then raise exception 'Add your bank or UPI details first'; end if;
 with u as (update host_rewards set asked_at=now() where host_id=me and status='reached' and ready and asked_at is null returning cash_paise) select count(*), sum(cash_paise) into n, amt from u;
 if n=0 then raise exception 'Nothing is ready to withdraw yet'; end if; -- two taps at the same moment
 return jsonb_build_object('count',n,'cash',amt);
end $function$;

-- What anyone may see: only the plans that are on. The owner's private preview link shows them all.
create or replace function public.rewards_public(p_key text default null)
returns jsonb language sql stable security definer set search_path to 'public' as $function$
 select jsonb_build_object('on',p.is_on)||case when p.is_on or k then jsonb_build_object('levels',p.levels,'min_rating',p.min_rating,'min_reviews',p.min_reviews) else '{}' end
  ||case when p.join_on or k then jsonb_build_object('join',jsonb_build_object('cash_paise',p.join_cash,'target_paise',p.join_target)) else '{}' end
  ||case when p.starter_on or k then jsonb_build_object('starter',p.starter) else '{}' end
  ||case when p.own_on or k then jsonb_build_object('own',jsonb_build_object('pct',p.own_pct,'normal',_pct('commission_pct'))) else '{}' end
  ||case when p.invite_on or k then jsonb_build_object('invite',jsonb_build_object('cash',p.invite_cash,'earn',p.invite_earn)) else '{}' end
  ||case when p.month_on or k then '{"champ":true}'::jsonb else '{}' end
  ||case when p.partner_on or k then jsonb_build_object('partner',jsonb_build_object('pct',p.partner_pct)) else '{}' end
  ||case when p.is_on or p.join_on or p.starter_on or p.own_on or p.invite_on or p.month_on or p.partner_on or k then jsonb_build_object('until',p.host_limit,'since',(p.updated_at at time zone 'Asia/Kolkata')::date,'rating',p.min_rating,'reviews',p.min_reviews) else '{}' end
 from (select *, coalesce(preview_key=p_key,false) k from reward_program) p $function$;

-- What the pages may know, without asking the database each time. "pay" is what the home page shows: name, bookings needed, cash, trip.
create or replace function public._plans_public()
returns void language sql security definer set search_path to 'public' as $function$
 insert into settings(key,value,updated_at) select 'host_levels', jsonb_strip_nulls(jsonb_build_object('on',p.is_on,'names',case when p.is_on then (select jsonb_agg(e->>'name') from jsonb_array_elements(p.levels) e) end,
   'own',nullif(p.own_on,false),'champ',nullif(p.month_on,false),'invite',nullif(p.invite_on,false),'partner',case when p.partner_on then p.partner_pct end,
   'join',case when p.join_on then jsonb_build_array(p.join_cash,p.join_target) end,'ownpct',case when p.own_on then p.own_pct end,'bring',case when p.invite_on then p.invite_cash end,
   'until',case when p.is_on or p.join_on or p.starter_on or p.own_on or p.invite_on or p.month_on or p.partner_on then p.host_limit end,
   'pay',(select jsonb_agg(x order by n) from (select 0 n, jsonb_build_array(p.starter->>'name',p.starter->'target_paise',p.starter->'cash_paise',0) x where p.starter_on
     union all select i::int, jsonb_build_array(e->>'name',e->'target_paise',e->'cash_paise',coalesce(e->'trip_paise','0')) from jsonb_array_elements(p.levels) with ordinality t(e,i) where p.is_on) z))), now() from reward_program p
  on conflict (key) do update set value=excluded.value, updated_at=now() $function$;

-- The plans may never cost more than the safety limit, even if every guest came through a host's own link
create or replace function public._plans_check(p reward_program)
returns void language plpgsql stable security definer set search_path to 'public' as $function$
declare svc numeric := _pct('service_fee_pct'); com numeric := _pct('commission_pct'); low numeric := svc+case when p.own_on then p.own_pct else com end; lv record; cost bigint := 0; prev bigint := 0; lim bigint; begin
 if p.own_on and (p.own_pct is null or p.own_pct<0 or p.own_pct>=com) then raise exception 'The fee on a host''s own link has to be lower than the normal %', trim_scale(com)||'%'; end if;
 for lv in select * from (select 0 n, p.starter->>'name' nm, (p.starter->>'target_paise')::bigint tg where p.starter_on
   union all select n::int, e->>'name', (e->>'target_paise')::bigint from jsonb_array_elements(p.levels) with ordinality x(e,n) where p.is_on) z order by n loop
  if lv.tg<=prev then raise exception '% has to need more bookings than the step before it', lv.nm; end if;
  prev := lv.tg;
 end loop;
 -- everything a host can have by each step, the joining bonus included, against what SkipNight has earned by then
 for lv in select * from (select p.starter->>'name' nm, (p.starter->>'target_paise')::bigint tg, (p.starter->>'cash_paise')::bigint c where p.starter_on
   union all select 'Joining bonus', p.join_target, p.join_cash where p.join_on
   union all select e->>'name', (e->>'target_paise')::bigint, (e->>'cash_paise')::bigint+coalesce((e->>'trip_paise')::bigint,0) from jsonb_array_elements(p.levels) e where p.is_on) z order by tg loop
  cost := cost+lv.c; lim := floor(lv.tg*low/100*p.pay_max);
  if cost>lim then raise exception '%: by then the rewards cost %, but they can''t be more than half of what SkipNight earns, which is %. Raise the booking amount or lower the reward.', lv.nm, _inr(cost), _inr(lim); end if;
 end loop;
 if p.invite_on and (p.invite_cash<10000 or p.invite_cash>floor(p.invite_earn*p.pay_max)) then raise exception 'The reward for bringing a host can''t be more than half of what SkipNight has earned by then, which is %', _inr(floor(p.invite_earn*p.pay_max)::bigint); end if;
 if p.partner_on and (p.partner_pct is null or p.partner_pct<=0 or p.partner_pct>(svc+com)*p.pay_max) then raise exception 'A partner''s share has to be between 0 and %', trim_scale((svc+com)*p.pay_max)||'%'; end if;
end $function$;
-- Change one of the plans: its numbers, its switch, or both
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
  elsif p_plan='join' then n.join_on := coalesce(p_on,n.join_on); n.join_cash := coalesce((p->>'cash_paise')::bigint,n.join_cash); n.join_target := coalesce((p->>'target_paise')::bigint,n.join_target);
  elsif p_plan='month' then n.month_on := coalesce(p_on,n.month_on);
  elsif p_plan='partner' then n.partner_on := coalesce(p_on,n.partner_on); n.partner_pct := coalesce((p->>'pct')::numeric,n.partner_pct);
  else raise exception 'Unknown plan'; end if;
 exception when invalid_text_representation or numeric_value_out_of_range then raise exception 'Check the amounts'; end;
 if p_plan='starter' and (length(nm) not between 2 and 16 or nm ~ '[<>&"\\]' or nm ~ '[[:cntrl:]]') then raise exception 'The first reward needs a name with 2 to 16 letters'; end if;
 if (n.starter->>'target_paise')::bigint%100<>0 or (n.starter->>'cash_paise')::bigint%100<>0 or (n.starter->>'target_paise')::bigint<100000 or (n.starter->>'cash_paise')::bigint<=0 or n.invite_cash%100<>0 or n.invite_earn%100<>0 or n.invite_cash<=0 or n.invite_earn>10000000000 or n.join_cash%100<>0 or n.join_target%100<>0 or n.join_cash<10000 or n.join_target<100000 or n.join_target>100000000000 then raise exception 'Check the amounts'; end if;
 t := n; if p_plan='own' then t.own_on := true; elsif p_plan='starter' then t.starter_on := true; elsif p_plan='invite' then t.invite_on := true; elsif p_plan='partner' then t.partner_on := true; elsif p_plan='join' then t.join_on := true; end if;
 perform _plans_check(t);
 -- the first winner is picked for the month the plan was switched on in, not for the month before
 if n.month_on and not was.month_on then n.month_done := (date_trunc('month',now() at time zone 'Asia/Kolkata')-interval '1 month')::date; end if;
 update reward_program set own_on=n.own_on, own_pct=n.own_pct, starter_on=n.starter_on, starter=n.starter, invite_on=n.invite_on, invite_cash=n.invite_cash, invite_earn=n.invite_earn,
  month_on=n.month_on, month_done=n.month_done, join_on=n.join_on, join_cash=n.join_cash, join_target=n.join_target, partner_on=n.partner_on, partner_pct=n.partner_pct, updated_at=now();
 perform _plans_public();
 perform _audit('plan_'||p_plan||case when p_on then '_on' when p_on is false then '_off' else '_numbers' end,'reward_program',null,p);
 if p_plan='month' and not n.month_on then perform pick_month_hosts(); perform refresh_listing_scores(); end if;
 if p_plan in ('starter','invite','join') then perform refresh_host_rewards(); end if;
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
  perform notify(r.host_id,'reward',case when r.kind='invite' then 'Your reward for bringing a host is approved' when r.kind='join' then 'Your joining bonus is approved' else 'Your '||r.name||' reward is approved' end,
   _inr(r.cash_paise)||case when r.trip_paise>0 then ' and a trip worth '||_inr(r.trip_paise) else '' end||case when exists(select 1 from host_profiles where user_id=r.host_id and (bank_account is not null or upi_id is not null)) then ' is on the way.' else ' is ready. Add your bank or UPI details so we can send it.' end,
   case when exists(select 1 from host_profiles where user_id=r.host_id and (bank_account is not null or upi_id is not null)) then 'host#rewards' else 'host#payoutinfo' end);
  perform _audit('reward_approved','host_rewards',p_id,jsonb_build_object('level',r.name,'cash',_inr(r.cash_paise),'trip',case when r.trip_paise>0 then _inr(r.trip_paise) end));
 else
  if coalesce(trim(p_note),'')='' then raise exception 'Say why. The host sees it.'; end if;
  update host_rewards set status='declined', ready=false, decided_at=now(), note=left(trim(p_note),300) where id=p_id;
  perform notify(r.host_id,'reward',case when r.kind='invite' then 'About your reward for bringing a host' when r.kind='join' then 'About your joining bonus' else 'About your '||r.name||' reward' end,left(trim(p_note),300),'host#rewards');
  perform _audit('reward_declined','host_rewards',p_id,jsonb_build_object('level',r.name,'why',left(trim(p_note),300)));
 end if;
 perform refresh_host_rewards(coalesce(r.about,r.host_id));
end $function$;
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
 perform notify(r.host_id,'reward',_inr(r.cash_paise-tax)||case when r.kind='invite' then ' sent for bringing a host' when r.kind='join' then ' sent, your joining bonus' else ' sent for reaching '||r.name end,
  case when tax>0 then _inr(tax)||' was held back as tax and is paid in your name. ' else '' end||'Transfer reference: '||left(trim(p_ref),80)||'.'||case when r.trip_paise>0 then ' We''ll contact you to plan your trip.' else '' end,'host#rewards');
 perform _audit('reward_paid','host_rewards',p_id,jsonb_build_object('level',r.name,'sent',_inr(r.cash_paise-tax),'tax',_inr(tax),'utr',left(trim(p_ref),80)));
 return jsonb_build_object('sent',r.cash_paise-tax,'tax',tax);
end $function$;
-- The limit
create or replace function public.admin_save_limit(p_limit int)
returns integer language plpgsql security definer set search_path to 'public' as $function$
declare me uuid := _admin_or_die(); was int; begin
 select host_limit into was from reward_program for update;
 if p_limit is null or p_limit<1 or p_limit>10000000 then raise exception 'Enter a number of hosts from 1 to 1 crore'; end if;
 if p_limit<=_live_hosts() then raise exception 'You already have % hosts, so the plans would close straight away. Use the switches to close them.', _live_hosts(); end if;
 update reward_program set host_limit=p_limit, updated_at=now();
 perform _plans_public();
 if p_limit<>was then perform _audit('rewards_limit','reward_program',null,jsonb_build_object('before',was,'now',p_limit)); end if;
 return p_limit;
end $function$;

-- Runs once an hour: at the limit every plan closes and the owner is told. Rewards and joining bonuses that hosts already have stay theirs.
create or replace function public.close_plans_at_limit()
returns boolean language plpgsql security definer set search_path to 'public' as $function$
declare p reward_program; n int := _live_hosts(); begin
 select * into p from reward_program for update;
 if p.id is null or n<p.host_limit or not (p.is_on or p.join_on or p.starter_on or p.own_on or p.invite_on or p.month_on or p.partner_on) then return false; end if;
 perform refresh_host_rewards(); -- count one last time, so nobody misses a reward they reached today
 update reward_program set is_on=false, join_on=false, starter_on=false, own_on=false, invite_on=false, month_on=false, partner_on=false, on_since=null, updated_at=now();
 perform _plans_public(); perform refresh_host_rewards(); perform pick_month_hosts(); perform refresh_top_hosts(); perform refresh_listing_scores();
 insert into notifications(user_id,kind,title,body,link) select id,'staff','The reward plans have closed','SkipNight has '||n||' hosts now, so every reward plan closed by itself. Rewards that hosts already have still wait for you.','admin#rewards' from profiles where role in ('staff','admin');
 return true;
end $function$;

-- Admin: the owner only has to look at rewards that a host asked for
do $do$
declare src text := pg_get_functiondef('public.admin_rewards()'::regprocedure); out text; begin
 if position('live_hosts' in src)>0 then return; end if;
 out := replace(src,$q$'pay_max',pr.pay_max,$q$,$q$'pay_max',pr.pay_max,'limit',pr.host_limit,'live_hosts',_live_hosts(),$q$);
 out := replace(out,$q$'plans',jsonb_build_object('starter',$q$,$q$'plans',jsonb_build_object('join',jsonb_build_object('on',pr.join_on,'cash_paise',pr.join_cash,'target_paise',pr.join_target),'starter',$q$);
 out := replace(out,$q$'reached_at',r.reached_at,$q$,$q$'reached_at',r.reached_at,'asked',r.asked_at,$q$);
 out := replace(out,'case when w.ready then 0 else 2 end','case when w.ready and w.asked_at is not null then 0 else 2 end');
 -- every new host has a locked joining bonus, so those are one number instead of a list
 out := replace(out,'from host_rewards w order by ord limit 300','from host_rewards w where not (w.kind=''join'' and w.status=''reached'' and not w.ready) order by ord limit 300');
 out := replace(out,$q$'tax_held',$q$,$q$'joins',(select jsonb_build_object('n',count(*),'cash',coalesce(sum(cash_paise),0)) from host_rewards where kind='join' and status='reached' and not ready),'tax_held',$q$);
 if position('live_hosts' in out)=0 or position('join_target' in out)=0 or position('''asked'',r.asked_at' in out)=0 or position('asked_at is not null then 0' in out)=0 or position('''joins''' in out)=0 or position('and not w.ready) order by' in out)=0 then raise exception 'admin_rewards has changed, check it by hand'; end if;
 execute out;
end $do$;
do $do$
declare src text := pg_get_functiondef('public.admin_overview()'::regprocedure); out text; begin
 if position('asked_at' in src)>0 then return; end if;
 out := replace(src,$q$(status='reached' and ready)$q$,$q$(status='reached' and ready and asked_at is not null)$q$);
 if out=src then raise exception 'admin_overview has changed, check it by hand'; end if;
 execute out;
end $do$;
do $do$
declare src text := pg_get_functiondef('public.owner_alerts()'::regprocedure); out text; begin
 if position('asked_at' in src)>0 then return; end if;
 out := replace(src,$q$where w.status='reached' and w.ready$q$,$q$where w.status='reached' and w.ready and w.asked_at is not null$q$);
 out := replace(out,$q$then ' brought a new host' else ' reached '||r.name end$q$,$q$then ' brought a new host' when r.kind='join' then ' wants to withdraw the joining bonus' else ' reached '||r.name end$q$);
 if position('asked_at' in out)=0 or position('joining bonus' in out)=0 then raise exception 'owner_alerts has changed, check it by hand'; end if;
 execute out;
end $do$;

revoke all on function public._live_hosts(), public._plans_public(), public._plans_check(reward_program), public.refresh_host_rewards(uuid), public.close_plans_at_limit() from public, anon, authenticated;
revoke all on function public.admin_save_limit(int), public.withdraw_rewards() from public, anon;
grant execute on function public.admin_save_limit(int), public.withdraw_rewards() to authenticated;
select public._plans_public();
select cron.schedule('skipnight-reward-limit','12 * * * *','select public.close_plans_at_limit()');
