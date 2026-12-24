-- Approved by the owner on 25 Dec 2026.
--  1. "First hour free" given by a host comes out of the host's share, not SkipNight's fees.
--  2. Codes, points and credit only come out of SkipNight's own share: the host always gets the full amount and the online part never drops to 0.
--  3. A slot that ends exactly at closing time can be booked.
--  4. Admin income no longer counts host-given hours as SkipNight's cost. New refund rows say "cashfree".
--  5. settings.booking_rules = 2 tells the website the new rules are on.
alter table public.bookings add column if not exists host_discount_paise integer not null default 0;

create or replace function public.bookings_money() returns trigger language plpgsql set search_path to 'public' as $fn$
begin
 new.due_at_property_paise := greatest(new.slot_price_paise + new.addons_paise - new.commission_paise - coalesce(new.host_discount_paise,0), 0);
 new.upfront_paise := greatest(new.total_paise - new.due_at_property_paise, 0);
 return new;
end $fn$;

create or replace trigger a_bookings_money before insert or update of slot_price_paise, addons_paise, commission_paise, service_fee_paise, total_paise, host_discount_paise
 on public.bookings for each row execute function public.bookings_money();

create or replace function public.create_booking_v3(p_listing uuid, p_start timestamptz, p_hours integer, p_guests integer, p_addons uuid[] default '{}'::uuid[], p_nonref boolean default false, p_coupon text default null, p_use_credit boolean default false)
returns uuid language plpgsql security definer set search_path to 'public' as $fn$
declare bid uuid; b bookings; d int := 0; dh int := 0; cr int := 0; me profiles; welcome int; fho boolean; hp int; share int; cap int; pts int;
 v_code text := upper(trim(coalesce(p_coupon,'')));
begin
 select * into me from profiles where id=auth.uid() for update;
 if v_code<>'' then perform 1 from coupons c0 where c0.code=v_code for update; end if;
 bid := create_booking_v2(p_listing,p_start,p_hours,p_guests,p_addons,p_nonref,null);
 select * into b from bookings where id=bid;
 select coalesce(first_hour_offer,false) into fho from listings where id=p_listing;
 cap := coalesce((select (value#>>'{}')::int from settings where key='first_hour_free_cap_paise'),50000);
 hp := least(round(b.slot_price_paise::numeric/b.hours)::int, cap);
 share := b.upfront_paise;
 if fho then
  dh := greatest(least(hp, b.due_at_property_paise),0);
  if v_code='POINTS' or exists(select 1 from coupons c1 where c1.code=v_code and c1.hour_off) then v_code := ''; end if;
 end if;
 if v_code='POINTS' then
  select (value#>>'{}')::int into pts from settings where key='points_free_hour';
  if (select coalesce(sum(delta),0) from points where user_id=me.id) < pts then raise exception 'Not enough points'; end if;
  d := least(hp, share-100);
  insert into points(user_id,delta,reason,booking_id) values (me.id,-pts,'Used for a free hour',bid);
 elsif v_code<>'' then
  d := least(coupon_discount(v_code, me.id, b.total_paise, hp), share-100);
  update bookings set coupon_code=v_code where id=bid;
  update coupons set uses=uses+1 where coupons.code=v_code;
 elsif me.referred_by is not null and not exists(select 1 from bookings where guest_id=me.id and id<>bid and status in ('confirmed','checked_in','completed')) then
  select (value#>>'{}')::int into welcome from settings where key='referee_discount_paise';
  d := least(coalesce(welcome,0), share-100);
 end if;
 d := greatest(d,0);
 if p_use_credit then cr := greatest(least(greatest(credit_balance(me.id),0), share-d-100),0); end if;
 if d>0 or cr>0 or dh>0 then
  update bookings set host_discount_paise=dh, discount_paise=d+dh, credit_used_paise=cr, total_paise=total_paise-d-cr-dh where id=bid;
  if cr>0 then insert into credits(user_id,amount_paise,reason,booking_id,expires_at) values (me.id,-cr,'Used on booking',bid,null); end if;
 end if;
 return bid;
end $fn$;

do $do$ declare f text; o text; n text; begin
 f := pg_get_functiondef('public.create_booking'::regproc);
 o := $x$     or ((p_start + make_interval(hours => p_hours)) at time zone l.timezone)::time > l.open_to
     or (p_start at time zone l.timezone)::date <> ((p_start + make_interval(hours => p_hours)) at time zone l.timezone)::date$x$;
 n := $x$     or ((p_start + make_interval(hours => p_hours)) at time zone l.timezone) > ((p_start at time zone l.timezone)::date + l.open_to)$x$;
 if position(o in f)=0 then raise exception 'open-hours check not found'; end if;
 execute replace(f,o,n);
end $do$;

do $do$ declare f text; fn text; begin
 f := pg_get_functiondef('public.admin_overview'::regproc);
 if position('service_fee_paise+commission_paise-discount_paise-credit_used_paise' in f)=0 then raise exception 'revenue not found'; end if;
 execute replace(f,'service_fee_paise+commission_paise-discount_paise-credit_used_paise','service_fee_paise+commission_paise-(discount_paise-host_discount_paise)-credit_used_paise');
 foreach fn in array array['cancel_booking','host_set_booking_status','admin_refund'] loop
  f := pg_get_functiondef(('public.'||fn)::regproc);
  execute replace(f,'''razorpay''','''cashfree''');
 end loop;
end $do$;

insert into public.settings(key,value) values ('booking_rules','2'::jsonb) on conflict (key) do update set value=excluded.value;
