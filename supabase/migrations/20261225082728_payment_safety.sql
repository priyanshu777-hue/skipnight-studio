-- Ready for real money.
-- 1. A second payment for the same booking, or one that lands after the booking was cancelled, queues a refund for that exact payment.
-- 2. A timer finds paid orders when the guest closed the page before SkipNight heard back.
-- 3. The owner is told when a refund waits to be sent, or when a payment doesn't match its booking.

alter table public.payments add column if not exists refund_of uuid references public.payments(id);
comment on column public.payments.refund_of is 'Set when a refund belongs to one exact payment (paid twice or too late). Empty: it comes from the payment that holds the booking.';

create or replace function public.confirm_payment(p_gateway text, p_order text, p_payment text, p_amount integer, p_currency text)
returns text language plpgsql security definer set search_path to 'public' as $function$
declare p payments; b bookings; twice boolean;
begin
  select * into p from payments where gateway=p_gateway and gateway_ref=p_order and kind='charge' for update;
  if p.id is null then return 'unknown_order'; end if;
  if p.status in ('captured','succeeded') then return 'already_done'; end if;
  select * into b from bookings where id=p.booking_id for update;
  if p_amount <> b.upfront_paise or p_currency <> b.currency then
    update payments set status='mismatch', gateway_payment_id=p_payment where id=p.id; return 'amount_mismatch'; end if;
  update payments set status='captured', gateway_payment_id=p_payment where id=p.id;
  if b.status in ('pending_payment','expired') then
    begin update bookings set status='confirmed', hold_expires_at=null where id=b.id;
    exception when exclusion_violation then
      insert into payments(booking_id,gateway,kind,amount_paise,currency,status,reason,refund_of)
      values (b.id,p_gateway,'refund',p_amount,p_currency,'pending','Someone else booked this time first',p.id);
      update bookings set status='cancelled', cancelled_at=now() where id=b.id; return 'slot_lost_refund_queued'; end;
    return 'confirmed';
  end if;
  select exists(select 1 from payments where booking_id=b.id and kind='charge' and status in ('captured','succeeded') and id<>p.id) into twice;
  if twice or b.status not in ('confirmed','checked_in','completed') then
    insert into payments(booking_id,gateway,kind,amount_paise,currency,status,reason,refund_of)
    values (b.id,p_gateway,'refund',p_amount,p_currency,'pending',case when twice then 'Paid twice' else 'Paid after the booking was cancelled' end,p.id);
    perform notify(b.guest_id,'cancel',case when twice then 'You paid twice. One payment is coming back' else 'Your payment is coming back' end,
      case when twice then 'Your booking is safe. We''re returning the second payment to the way you paid.' else 'It arrived after the booking was cancelled. We''re returning it to the way you paid.' end,'#trips');
    return case when twice then 'paid_twice_refund_queued' else 'late_payment_refund_queued' end;
  end if;
  return 'confirmed';
end $function$;
revoke all on function public.confirm_payment(text,text,text,integer,text) from public, anon, authenticated;
grant execute on function public.confirm_payment(text,text,text,integer,text) to service_role;

create or replace function public.owner_alerts()
returns integer language plpgsql security definer set search_path to 'public' as $function$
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
 -- money that waits for the owner
 for r in select p.id, p.kind, coalesce(p.reason,'') why, coalesce(l.title,'a home') home,
            case p.currency when 'INR' then '₹' else p.currency||' ' end || case when p.amount_paise%100=0 then (p.amount_paise/100)::text else to_char(p.amount_paise/100.0,'FM9999999990.00') end amt
          from payments p left join bookings b on b.id=p.booking_id left join listings l on l.id=b.listing_id
          where ((p.kind='refund' and p.status='pending') or (p.kind='charge' and p.status='mismatch')) and p.created_at < now()-interval '10 minutes'
            and not exists(select 1 from staff_alerted a where a.kind='money' and a.ref=p.id::text) limit 20 loop
  insert into staff_alerted(kind,ref) values ('money',r.id::text) on conflict do nothing;
  insert into notifications(user_id,kind,title,body,link)
   select id,'staff',case when r.kind='refund' then 'Refund to send: ' else 'Check this payment: ' end||r.amt,
    r.home||'. '||case when r.kind='refund' then coalesce(nullif(r.why,'')||'. ','')||'Open Refunds and press Send.' else 'The amount paid doesn''t match the booking, so it isn''t confirmed. Look it up in Cashfree.' end,
    case when r.kind='refund' then 'admin#refunds' else 'admin#bookings' end from profiles where role in ('staff','admin');
  n := n+1;
 end loop;
 return n;
end $function$;

select cron.schedule('skipnight-payments','* * * * *',$cron$
 select net.http_post(url:='https://nohqxxsqeckqgegdoorb.supabase.co/functions/v1/cashfree-webhook', body:='{}'::jsonb,
  headers:=jsonb_build_object('Content-Type','application/json','x-backup-key',(select k from public.backup_key limit 1)), timeout_milliseconds:=50000)
 where exists (select 1 from public.payments where kind='charge' and gateway='cashfree' and status='created'
  and (created_at > now()-interval '45 minutes' or (created_at > now()-interval '24 hours' and extract(minute from now())::int % 15 = 0)))
$cron$);
