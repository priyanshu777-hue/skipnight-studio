-- A guest with a confirmed booking keeps the address even if the host pauses the home.
create or replace function public.home_location(p_listing uuid)
 returns jsonb
 language sql
 stable security definer
 set search_path to 'public'
as $function$
 select case when l.host_id=auth.uid() or is_staff() or bk.ok
   then jsonb_build_object('exact',true,'address',l.address,'lat',l.lat,'lng',l.lng)
   else jsonb_build_object('exact',false,'area',coalesce(l.area_label,l.city),'lat',round(l.lat::numeric,2),'lng',round(l.lng::numeric,2)) end
 from listings l
 cross join lateral (select exists(select 1 from bookings b where b.listing_id=l.id and b.guest_id=auth.uid() and b.status in ('confirmed','checked_in','completed')) ok) bk
 where l.id=p_listing and (l.status='listed' or l.host_id=auth.uid() or is_staff() or bk.ok) $function$;
