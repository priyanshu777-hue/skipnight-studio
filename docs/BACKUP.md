# Keeping the SkipNight backend safe before launch

## 1. Pausing is NOT deleting
Supabase pauses a free project after ~7 days with no activity. Your tables, data, functions and settings stay.
Restore: supabase.com/dashboard -> project "skipnight" -> "Restore project" (one click, a few minutes).
You can restore for at least 90 days after a pause. After that you can still download the backup from the project page.

## 2. Stop it from pausing (free, 5 minutes)  <- recommended
1. Go to cron-job.org (free) and make an account.
2. Create a cron job:
   URL:    https://nohqxxsqeckqgegdoorb.supabase.co/rest/v1/settings?select=key&limit=1
   Header: apikey = sb_publishable_ujWXK3TI9H-oRcdvlvjVMw_0hC1FzAn   (public key, safe to use)
   Every:  1 day
3. Done. A real request every day keeps the project active.

## 3. Take a full backup copy (free, needs a computer)
Supabase -> Project Settings -> Database -> Connection string (URI). Then on your laptop:
   npx supabase db dump --db-url "<connection string>" -f skipnight_schema.sql
   npx supabase db dump --db-url "<connection string>" -f skipnight_roles.sql --role-only
   npx supabase db dump --db-url "<connection string>" -f skipnight_data.sql --data-only
Keep the 3 files in Google Drive. Edge function code is in the zip (apps/*.ts).
Never share the connection string - it contains your database password.

## 4. Moving to a NEW project later (only if ever needed)
New Supabase project -> SQL editor: run roles, schema, then data files -> redeploy the 4 edge functions
(pay, razorpay-webhook, notify, calendar) -> re-add secrets -> update SB_URL / SB_KEY in the 3 apps and website/build.py.
Ask Claude to do this for you: it takes one session.

## 5. When real money starts
Upgrade to Supabase Pro (about $25/month): never pauses, daily automatic backups.
