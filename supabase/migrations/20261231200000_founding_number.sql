-- Founding hosts: a host gets the next number the day their first home goes live, and keeps it for good.
-- It's stored with the joining bonus, because every host gets that exactly once. A number is never given out twice, also not when a host leaves.

create sequence if not exists public.host_no_seq as integer;
alter table public.host_rewards add column if not exists no integer;
create unique index if not exists host_rewards_no on public.host_rewards(no) where no is not null;

-- After the row is really there: "on conflict do nothing" runs every hour, and would use up numbers in a before-trigger or a default
create or replace function public._host_no()
returns trigger language plpgsql security definer set search_path to 'public' as $function$ begin
 update host_rewards set no=nextval('public.host_no_seq') where id=new.id and no is null;
 return null;
end $function$;
create or replace trigger host_no after insert on public.host_rewards for each row when (new.kind='join') execute function public._host_no();

-- hosts who already have the bonus, first come first served
do $do$
declare r record; begin
 for r in select id from host_rewards where kind='join' and no is null order by reached_at, id loop
  update host_rewards set no=nextval('public.host_no_seq') where id=r.id;
 end loop;
end $do$;

-- the host page shows it
do $do$
declare src text := pg_get_functiondef('public.my_host_level()'::regprocedure); out text; begin
 if position('''no'',r.no' in src)>0 then return; end if;
 out := replace(src,$q$'asked_at',r.asked_at,$q$,$q$'asked_at',r.asked_at,'no',r.no,$q$);
 if position('''no'',r.no' in out)=0 then raise exception 'my_host_level has changed, check it by hand'; end if;
 execute out;
end $do$;

revoke all on function public._host_no() from public, anon, authenticated;
revoke all on sequence public.host_no_seq from public, anon, authenticated;
