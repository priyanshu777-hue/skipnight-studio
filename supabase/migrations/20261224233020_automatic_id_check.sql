-- Automatic ID checks with Didit: one row per check a person started.
create table if not exists public.id_checks(
  session_id uuid primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  url text,                                   -- private link of an unfinished check, removed when it's done
  status text not null default 'Not Started',
  reason text,
  created_at timestamptz not null default now(),
  done_at timestamptz);
create index if not exists id_checks_user_idx on public.id_checks(user_id, created_at desc);
create index if not exists id_checks_open_idx on public.id_checks(created_at desc) where done_at is null;
alter table public.id_checks enable row level security;
revoke all on public.id_checks from anon, authenticated;
grant all on public.id_checks to service_role;
-- staff may see how checks went, never the private link
grant select (session_id, user_id, status, reason, created_at, done_at) on public.id_checks to authenticated;
drop policy if exists "staff see id checks" on public.id_checks;
create policy "staff see id checks" on public.id_checks for select to authenticated using ((select public.is_staff()));

-- finds results when someone closed the page early: every 5 minutes for 2 days, then hourly for checks a person has to look at
select cron.schedule('skipnight-id-checks','*/5 * * * *',$cron$
 select net.http_post(url:='https://nohqxxsqeckqgegdoorb.supabase.co/functions/v1/id-result', body:='{}'::jsonb,
  headers:=jsonb_build_object('Content-Type','application/json','x-backup-key',(select k from public.backup_key limit 1)), timeout_milliseconds:=50000)
 where exists (select 1 from public.id_checks where done_at is null
  and (created_at > now()-interval '2 days' or (created_at > now()-interval '30 days' and extract(minute from now()) < 5)))
$cron$);

-- the message after a refused ID now fits both ways of checking
create or replace function public.on_profile_review()
returns trigger language plpgsql security definer set search_path to 'public' as $function$
declare d record; t text;
begin
 if new.id_status is distinct from old.id_status then
  if new.id_status='verified' then
   select l.title, l.status, cardinality(_listing_missing(l)) left_to_do into d
     from listings l where l.host_id=new.id and not l.is_sample and l.status in ('draft','listed')
     order by (l.status='draft') desc, cardinality(_listing_missing(l)), l.created_at desc limit 1;
   t := coalesce(nullif(d.title,''),'your home');
   if d.status='draft' and d.left_to_do=0 then
    perform notify(new.id,'id','Your ID is approved','One tap left: open your listings and publish '||t||' so guests can book it.','host#listings');
   elsif d.status='draft' then
    perform notify(new.id,'id','Your ID is approved','Finish '||t||' in your listings, then publish it.','host#listings');
   elsif d.status='listed' then
    perform notify(new.id,'id','Your ID is approved','Guests can book '||t||' now.','host#listings');
   else
    perform notify(new.id,'id','Your ID is approved','You can now book any home on SkipNight.','#explore');
   end if;
  elsif new.id_status='rejected' then
   perform notify(new.id,'id','Your ID needs another try',coalesce(new.id_note,'We could not verify it.'),
     case when exists(select 1 from listings l where l.host_id=new.id and not l.is_sample and l.status in ('draft','in_review','listed','paused')) then 'host#verify-id' else '#verify' end);
  end if;
 end if; return new; end $function$;
