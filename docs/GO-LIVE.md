# SkipNight — Go-live checklist (updated Day 29)

## Day 29 launch check
- All 17 click-through tests (guest, host, admin; phone + desktop): 0 errors.
- Real booking through the database as a verified guest: price correct (₹2,999 + ₹240 fee), cancel + refund OK.
- Attack tests: admin pages, refunds, exact address, calendar-sync links — all blocked for normal users.
- Security fixes today: 2 old booking functions switched off (only the newest, safest one works); 6 login-only functions no longer callable by strangers; 2 internal price/refund functions made private; 1 function hardened.
- Remaining Supabase warnings are expected: those functions check who is calling inside them (tested).

## Extra to-dos added today
12. Supabase → Authentication → Providers → Email → turn ON "Leaked password protection" (needs Pro plan; skip if free — you use email codes, not passwords).
13. Keep-alive: cron-job.org free job hitting https://nohqxxsqeckqgegdoorb.supabase.co/rest/v1/settings?select=key every 3 days with header apikey = publishable key (stops the free plan pausing).
14. After deploy, open a home on your phone and check the map shows streets (it can't load inside the Claude preview).
15. Test-book one home with Razorpay test mode, cancel it, check the refund appears in Razorpay.


## Day 19 tests
- 10-step real-user journey, run as real logged-in users through the database security rules:
  sign up → ID upload → admin approves ID → host lists home → submits → admin approves →
  guest books (₹2,700) → payment confirmed → chat both ways → reviews both ways (★5.00) → weekly payout ₹2,175 marked paid. ALL PASSED.
- Security attack tests (as a stranger and as a guest): read others' bookings, bank details, profiles, exact address;
  edit someone's home or prices; fake bookings, fake reviews, fake alerts; self-confirm a booking; make yourself admin;
  mark a payment paid; call the payment-confirm function. ALL BLOCKED.
- Every screen of guest, host, admin apps and the website at phone + desktop size: 0 errors.
- No secret keys anywhere in the app files.

## Fixed today
- Owner/admin could not be set from the Supabase SQL editor (the safety rule blocked even you). Now only app users are restricted.
- Database speed: 25 security rules rewritten to run once per request instead of once per row; 11 missing indexes added; 1 duplicate removed.

## YOU must do before the first real guest
1. Supabase → Authentication → Email Templates → Magic Link: add `{{ .Token }}` so emails show the 6-digit code.
2. Supabase → Authentication → SMTP: connect your own email sender (Resend free works). The built-in sender allows only a few emails per hour.
3. Sign up on the guest app with your email, then tell Claude → you become admin.
4. Razorpay (test mode first): add RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET, RAZORPAY_WEBHOOK_SECRET in Supabase → Edge Functions → Secrets; add the webhook URL
   https://nohqxxsqeckqgegdoorb.supabase.co/functions/v1/razorpay-webhook (event: payment.captured). Do one ₹1 test booking end to end. Then switch to live keys.
5. Alerts (optional at launch): RESEND_API_KEY + MAIL_FROM; WhatsApp WA_TOKEN + WA_PHONE_ID + approved template `skipnight_alert`; APP_URL = your domain.
6. Legal pages are built (Day 20, global-ready). Fill support email, WhatsApp and Grievance Officer in website/legal.py; lawyer review.
7. Real support WhatsApp number (replace +91 00000 00000 in the guest app).
8. Hosting: Cloudflare Pages (free) → connect GitHub repo skipnightapp → no build command, output folder `/`. When you buy a domain: change SITE in docs/build.py, rebuild, add the domain in Cloudflare.
   Then Supabase → Authentication → URL Configuration: Site URL = your address; add it to Redirect URLs.
9. Google Search Console: add the domain, submit sitemap.xml.
10. Remove the 8 sample homes when your first real homes are live: ask Claude, or run `delete from listings where is_sample;`
11. Ask your CA: GST on the 8% fee and 13% commission, TDS on host payouts, how to record guest money held before payout.

## Free-plan limits to know (honest)
- Supabase free projects PAUSE after about 7 days without visits, and have no automatic backups. Before real money flows, either keep the site active or move to Supabase Pro (about $25/month) for daily backups and no pausing.
- Free plan: 500 MB database, 1 GB file storage (≈ 2,000–3,000 home photos), 50,000 monthly users — fine for launch.
- The map in "List your home" uses free OpenStreetMap; fine for low volume.

## Not built yet (planned)
- Razorpay Route automatic payouts (needs Razorpay approval/turnover)
- Support tickets inbox, Airbnb calendar import job, Hindi language, phone app versions
