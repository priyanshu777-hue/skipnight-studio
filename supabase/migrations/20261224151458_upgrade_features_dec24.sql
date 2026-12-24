-- SkipNight upgrade, 24 Dec 2026. New tables and functions only; booking and payment rules are not touched.

-- A) Quick booking
create or replace function public.homes_availability(p_hours integer default 3)
returns table(listing_id uuid, next_start timestamptz, slots_week integer, soon timestamptz[])
language sql stable security definer set search_path to 'public' as $$
 select l.id, min(s.start_at), count(*)::int, (array_agg(s.start_at order by s.start_at))[1:12]
 from listings l
 cross join generate_series(0,6) d
 cross join lateral available_starts(l.id, (now() at time zone l.timezone)::date + d, p_hours) s
 where l.status='listed' and p_hours in (3,6,12)
 group by l.id $$;

create or replace function public.search_window(p_hours integer, p_from timestamptz, p_to timestamptz)
returns table(listing_id uuid, first_start timestamptz, slots integer)
language sql stable security definer set search_path to 'public' as $$
 select l.id, min(s.start_at), count(*)::int
 from listings l
 cross join lateral generate_series((p_from at time zone l.timezone)::date, (p_to at time zone l.timezone)::date, interval '1 day') d
 cross join lateral available_starts(l.id, d::date, p_hours) s
 where l.status='listed' and p_hours in (3,6,12) and p_to > p_from and p_to - p_from <= interval '4 days'
   and s.start_at >= p_from and s.start_at <= p_to
 group by l.id $$;

-- B) What guests look for, counted per place per day. No names, no emails, no devices.
create table if not exists public.search_demand(
 day date not null default (now() at time zone 'Asia/Kolkata')::date,
 place text not null, hours smallint not null default 0, found boolean not null,
 n integer not null default 0, primary key(day,place,hours,found));
alter table public.search_demand enable row level security;
revoke all on public.search_demand from anon, authenticated;
grant select on public.search_demand to authenticated;
create policy "staff read demand" on public.search_demand for select to authenticated using ((select is_staff()));

create or replace function public.log_search(p_place text, p_hours integer, p_found boolean) returns void
language plpgsql security definer set search_path to 'public' as $$
declare pl text := initcap(left(regexp_replace(trim(coalesce(p_place,'')),'\s+',' ','g'),60)); t date := (now() at time zone 'Asia/Kolkata')::date; h smallint := case when p_hours in (3,6,12) then p_hours else 0 end;
begin
 if length(pl)<2 or pl ~ '[@<>{}]' or pl ~ '\d{6,}' then return; end if;
 update search_demand set n=n+1 where day=t and place=pl and hours=h and found=coalesce(p_found,false);
 if found then return; end if;
 if (select count(*) from search_demand where day=t) >= 1500 then return; end if;
 insert into search_demand(day,place,hours,found,n) values (t,pl,h,coalesce(p_found,false),1) on conflict (day,place,hours,found) do update set n=search_demand.n+1;
end $$;

-- C) "Tell me first" list for places with no homes yet
create table if not exists public.city_waitlist(
 id uuid primary key default gen_random_uuid(), email text not null, place text not null,
 role text not null default 'guest' check (role in ('guest','host')),
 user_id uuid references auth.users(id) on delete set null, created_at timestamptz not null default now(), told_at timestamptz,
 unique(email,place,role));
create index if not exists city_waitlist_user_idx on public.city_waitlist(user_id);
create index if not exists city_waitlist_place_idx on public.city_waitlist(place);
alter table public.city_waitlist enable row level security;
revoke all on public.city_waitlist from anon, authenticated;
grant select, update, delete on public.city_waitlist to authenticated;
create policy "staff waitlist" on public.city_waitlist for all to authenticated using ((select is_staff())) with check ((select is_staff()));

create or replace function public.join_waitlist(p_email text, p_place text, p_role text default 'guest') returns boolean
language plpgsql security definer set search_path to 'public' as $$
declare e text := lower(trim(coalesce(p_email,''))); pl text := initcap(left(regexp_replace(trim(coalesce(p_place,'')),'\s+',' ','g'),60));
begin
 if e !~ '^[^\s@]+@[^\s@]+\.[^\s@]{2,}$' or length(e)>120 then raise exception 'Enter a valid email'; end if;
 if length(pl)<2 or pl ~ '[<>{}]' then raise exception 'Tell us which city'; end if;
 if (select count(*) from city_waitlist where created_at > now()-interval '1 hour') >= 300 then raise exception 'Too many sign-ups right now. Try again in a while.'; end if;
 insert into city_waitlist(email,place,role,user_id) values (e,pl,case when p_role='host' then 'host' else 'guest' end,auth.uid()) on conflict (email,place,role) do nothing;
 return true;
end $$;

-- D) Publish in one tap
alter table public.listings add column if not exists publish_requested_at timestamptz;

create or replace function public._listing_missing(l public.listings) returns text[]
language sql stable security definer set search_path to 'public' as $$
 select array_remove(array[
  case when length(coalesce(l.title,''))<8 or l.title='New home' then 'title' end,
  case when length(coalesce(l.description,''))<50 then 'desc' end,
  case when coalesce(l.address,'')='' then 'address' end,
  case when l.lat is null then 'pin' end,
  case when coalesce(array_length(l.photos,1),0)<5 then 'photos' end,
  case when (select count(*) from slot_prices sp where sp.listing_id=l.id)<3 then 'price' end,
  case when l.safety='{}'::jsonb then 'safety' end], null) $$;

create or replace function public.publish_listing(p_listing uuid) returns jsonb
language plpgsql security definer set search_path to 'public' as $$
declare l listings; miss text[]; ids text; st text;
begin
 select * into l from listings where id=p_listing and host_id=auth.uid() for update;
 if l.id is null then raise exception 'Home not found'; end if;
 if l.status in ('listed','paused') then return jsonb_build_object('status','listed'); end if;
 if l.status='in_review' then return jsonb_build_object('status','in_review'); end if;
 if l.status not in ('draft','rejected') then raise exception 'This home can''t be published'; end if;
 miss := _listing_missing(l);
 if cardinality(miss)>0 then return jsonb_build_object('status','incomplete','missing',to_jsonb(miss)); end if;
 select id_status into ids from profiles where id=auth.uid();
 perform set_config('skipnight.sys_ok','1',true);
 if ids is null or ids not in ('pending','verified') then
  update listings set publish_requested_at=now() where id=l.id;
  return jsonb_build_object('status','needs_id');
 end if;
 st := case when ids='verified' then 'listed' else 'in_review' end;
 update listings set status=st, submitted_at=now(), review_note=null, publish_requested_at=now() where id=l.id;
 insert into notifications(user_id,kind,title,body,link) select id,'staff',case when st='listed' then 'New home is live' else 'New home waiting on host ID' end,l.title||' · '||l.city,case when st='listed' then 'admin#homes' else 'admin#ids' end from profiles where role in ('staff','admin');
 return jsonb_build_object('status',st);
end $$;

create or replace function public.my_drafts() returns table(id uuid, missing text[], wants boolean)
language sql stable security definer set search_path to 'public' as $$
 select l.id, _listing_missing(l), l.publish_requested_at is not null from listings l where l.host_id=auth.uid() and l.status in ('draft','rejected') $$;

-- When a host who already pressed Publish adds their ID, the home carries on by itself
create or replace function public.auto_publish_on_id() returns trigger
language plpgsql security definer set search_path to 'public' as $$
declare l listings; st text;
begin
 st := case when new.id_status='verified' then 'listed' else 'in_review' end;
 for l in select * from listings where host_id=new.id and status='draft' and publish_requested_at is not null loop
  if cardinality(_listing_missing(l))=0 then
   perform set_config('skipnight.sys_ok','1',true);
   update listings set status=st, submitted_at=now(), review_note=null where id=l.id;
   insert into notifications(user_id,kind,title,body,link) select id,'staff',case when st='listed' then 'New home is live' else 'New home waiting on host ID' end,l.title||' · '||l.city,case when st='listed' then 'admin#homes' else 'admin#ids' end from profiles where role in ('staff','admin');
  end if;
 end loop;
 return new;
end $$;
create trigger profiles_auto_publish after update of id_status on public.profiles for each row
 when (new.id_status is distinct from old.id_status and new.id_status in ('pending','verified')) execute function public.auto_publish_on_id();

-- E) Tell the team when an ID needs a person (once per document)
create table if not exists public.staff_alerted(kind text not null, ref text not null, at timestamptz not null default now(), primary key(kind,ref));
alter table public.staff_alerted enable row level security;
revoke all on public.staff_alerted from anon, authenticated;

create or replace function public.owner_alerts() returns integer
language plpgsql security definer set search_path to 'public' as $$
declare r record; n int := 0;
begin
 for r in select p.id, coalesce(nullif(p.full_name,''),'Someone') nm, coalesce(p.id_doc_path,p.id::text) ref,
            (select count(*) from listings l where l.host_id=p.id and l.status in ('draft','in_review') and not l.is_sample) homes
          from profiles p where p.id_status='pending' and p.updated_at < now()-interval '5 minutes'
            and not exists(select 1 from staff_alerted a where a.kind='id' and a.ref=coalesce(p.id_doc_path,p.id::text)) limit 20 loop
  insert into staff_alerted(kind,ref) values ('id',r.ref) on conflict do nothing;
  insert into notifications(user_id,kind,title,body,link)
   select id,'staff','ID waiting for you to check',r.nm||case when r.homes>0 then ' wants to host. Their home can''t go live until you check the ID.' else ' sent an ID.' end,'admin#ids' from profiles where role in ('staff','admin');
  n := n+1;
 end loop;
 return n;
end $$;

-- F) Email switches (all OFF until the owner turns them on in Admin)
insert into public.settings(key,value) values ('email_alerts','{"owner":false,"requests":false,"results":false,"monthly_cap":1500}'::jsonb) on conflict (key) do nothing;

-- G) Names and photos for past trips, even when the home is paused or removed
create or replace function public.my_trip_homes() returns table(id uuid, title text, city text, area text, photo text, listed boolean)
language sql stable security definer set search_path to 'public' as $$
 select distinct l.id, l.title, l.city, l.area_label, l.photos[1], l.status='listed' from listings l join bookings b on b.listing_id=l.id where b.guest_id=auth.uid() $$;

-- H) Admin: demand, waitlist, hosts who are stuck, emails used
create or replace function public.admin_demand() returns jsonb
language plpgsql stable security definer set search_path to 'public' as $$
declare me uuid := _staff_or_die();
begin
 return jsonb_build_object(
  'places',(select coalesce(jsonb_agg(x),'[]') from (select jsonb_build_object('place',place,'n',sum(n),'missed',sum(n) filter (where not found),'last',max(day)) x from search_demand where day > current_date-30 group by place order by sum(n) desc limit 50) s),
  'waitlist',(select coalesce(jsonb_agg(jsonb_build_object('id',id,'email',email,'place',place,'role',role,'at',created_at,'told',told_at) order by created_at desc),'[]') from (select * from city_waitlist order by created_at desc limit 500) w),
  'stuck',(select coalesce(jsonb_agg(jsonb_build_object('id',l.id,'title',l.title,'city',l.city,'at',l.created_at,'missing',to_jsonb(_listing_missing(l)),'host',coalesce(nullif(p.preferred_name,''),p.full_name,''),'email',p.email,'id_status',p.id_status,'wants',l.publish_requested_at is not null) order by l.created_at desc),'[]')
     from listings l join profiles p on p.id=l.host_id where l.status='draft' and not l.is_sample and l.created_at < now()-interval '1 hour'),
  'newsletter',(select count(*) from newsletter),
  'emails_month',(select count(*) from notifications where email_status='sent' and created_at >= date_trunc('month',now())));
end $$;

-- I) Who may call what
revoke all on function public._listing_missing(public.listings), public.auto_publish_on_id(), public.owner_alerts(), public.publish_listing(uuid), public.my_drafts(), public.my_trip_homes(), public.admin_demand(), public.homes_availability(integer), public.search_window(integer,timestamptz,timestamptz), public.log_search(text,integer,boolean), public.join_waitlist(text,text,text) from public, anon, authenticated;
grant execute on function public.publish_listing(uuid), public.my_drafts(), public.my_trip_homes(), public.admin_demand() to authenticated;
grant execute on function public.homes_availability(integer), public.search_window(integer,timestamptz,timestamptz), public.log_search(text,integer,boolean), public.join_waitlist(text,text,text) to anon, authenticated;
