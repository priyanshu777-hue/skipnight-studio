-- Same emails as today (booking confirmations) unless the owner turns a switch on in Admin -> Emails.
-- Extra emails stop by themselves once the month's cap is reached, so booking emails always have room in the 3,000 free ones.
create or replace function public.claim_notifications(p_limit integer default 40)
returns table(id uuid, title text, body text, link text, email text, phone text, want_email boolean, want_whatsapp boolean)
language sql security definer set search_path to 'public' as $$
 with cfg as (
   select coalesce((s.value->>'owner')::boolean,false) o, coalesce((s.value->>'requests')::boolean,false) r, coalesce((s.value->>'results')::boolean,false) i,
     (select count(*) from notifications x where x.email_status='sent' and x.created_at >= date_trunc('month',now())) < coalesce((s.value->>'monthly_cap')::int,1500) room
   from (select 1) one left join settings s on s.key='email_alerts'),
 c as (
   select n.id from notifications n
   where (n.email_status='queued' or n.wa_status='queued') and n.created_at > now() - interval '1 day'
   order by n.created_at limit p_limit for update skip locked)
 update notifications n set email_status='sending', wa_status='sending' from c, profiles p, cfg
 where n.id=c.id and p.id=n.user_id
 returning n.id, n.title, n.body, n.link, p.email, p.phone,
   ((n.kind='booking' and (n.title like 'You''re booked:%' or n.title like 'New booking:%'))
    or (cfg.room and cfg.r and n.kind in ('request','cancel') and p.notify_email is not false)
    or (cfg.room and cfg.i and n.kind in ('id','home') and p.notify_email is not false)
    or (cfg.room and cfg.o and n.kind='staff' and n.title not like '%new error%')) as want_email,
   false as want_whatsapp $$;

select cron.schedule('skipnight-owner-alerts','*/10 * * * *','select public.owner_alerts()');
