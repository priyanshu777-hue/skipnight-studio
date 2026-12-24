-- When an ID is approved, hosts are told what's left to do for their home. Guests keep the old message.
create or replace function public.on_profile_review()
 returns trigger
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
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
   perform notify(new.id,'id','Please upload your ID again',coalesce(new.id_note,'We could not verify it.'),
     case when exists(select 1 from listings l where l.host_id=new.id and not l.is_sample and l.status in ('draft','in_review','listed','paused')) then 'host#verify-id' else '#verify' end);
  end if;
 end if; return new; end $function$;
