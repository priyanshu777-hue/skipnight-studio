alter table public.search_demand rename column found to hit;

create or replace function public.log_search(p_place text, p_hours integer, p_found boolean) returns void
language plpgsql security definer set search_path to 'public' as $$
declare pl text := initcap(left(regexp_replace(trim(coalesce(p_place,'')),'\s+',' ','g'),60)); t date := (now() at time zone 'Asia/Kolkata')::date; h smallint := case when p_hours in (3,6,12) then p_hours else 0 end; k int;
begin
 if length(pl)<2 or pl ~ '[@<>{}]' or pl ~ '\d{6,}' then return; end if;
 update search_demand sd set n=sd.n+1 where sd.day=t and sd.place=pl and sd.hours=h and sd.hit=coalesce(p_found,false);
 get diagnostics k = row_count;
 if k>0 then return; end if;
 if (select count(*) from search_demand sd where sd.day=t) >= 1500 then return; end if;
 insert into search_demand(day,place,hours,hit,n) values (t,pl,h,coalesce(p_found,false),1) on conflict (day,place,hours,hit) do update set n=search_demand.n+1;
end $$;

create or replace function public.admin_demand() returns jsonb
language plpgsql stable security definer set search_path to 'public' as $$
declare me uuid := _staff_or_die();
begin
 return jsonb_build_object(
  'places',(select coalesce(jsonb_agg(x),'[]') from (select jsonb_build_object('place',sd.place,'n',sum(sd.n),'missed',coalesce(sum(sd.n) filter (where not sd.hit),0),'last',max(sd.day)) x from search_demand sd where sd.day > current_date-30 group by sd.place order by sum(sd.n) desc limit 50) s),
  'waitlist',(select coalesce(jsonb_agg(jsonb_build_object('id',w.id,'email',w.email,'place',w.place,'role',w.role,'at',w.created_at,'told',w.told_at) order by w.created_at desc),'[]') from (select * from city_waitlist order by created_at desc limit 500) w),
  'stuck',(select coalesce(jsonb_agg(jsonb_build_object('id',l.id,'title',l.title,'city',l.city,'at',l.created_at,'missing',to_jsonb(_listing_missing(l)),'host',coalesce(nullif(p.preferred_name,''),p.full_name,''),'email',p.email,'id_status',p.id_status,'wants',l.publish_requested_at is not null) order by l.created_at desc),'[]')
     from listings l join profiles p on p.id=l.host_id where l.status='draft' and not l.is_sample and l.created_at < now()-interval '1 hour'),
  'newsletter',(select count(*) from newsletter),
  'emails_month',(select count(*) from notifications nn where nn.email_status='sent' and nn.created_at >= date_trunc('month',now())));
end $$;
