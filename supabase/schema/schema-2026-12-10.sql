-- SkipNight database structure (tables, rules, functions, security policies)
-- Exported 2026-12-10

create table if not exists public.addon_items (id uuid default gen_random_uuid() not null, listing_id uuid not null, name text not null, price_paise integer not null, notice_hours integer default 0 not null, active boolean default true not null, created_at timestamp with time zone default now() not null, updated_at timestamp with time zone default now() not null);

create table if not exists public.app_errors (id bigint default nextval('app_errors_id_seq'::regclass) not null, at timestamp with time zone default now() not null, source text, message text, url text, user_id uuid, alerted boolean default false not null);

create table if not exists public.audit_log (id bigint not null, staff_id uuid, action text not null, target_table text not null, target_id uuid, detail jsonb default '{}'::jsonb not null, created_at timestamp with time zone default now() not null);

create table if not exists public.backup_key (k text not null);

create table if not exists public.block_openings (id uuid default gen_random_uuid() not null, listing_id uuid not null, start_at timestamp with time zone not null, end_at timestamp with time zone not null, created_at timestamp with time zone default now() not null);

create table if not exists public.blocks (id uuid default gen_random_uuid() not null, listing_id uuid not null, start_at timestamp with time zone not null, end_at timestamp with time zone not null, reason text not null, external_uid text, created_at timestamp with time zone default now() not null, feed_id uuid);

create table if not exists public.blog_posts (slug text not null, title text not null, excerpt text default ''::text not null, cover text, body text default ''::text not null, published boolean default true not null, static boolean default false not null, created_at timestamp with time zone default now() not null, updated_at timestamp with time zone default now() not null);

create table if not exists public.booking_addons (booking_id uuid not null, addon_id uuid not null, price_paise integer not null);

create table if not exists public.bookings (id uuid default gen_random_uuid() not null, guest_id uuid not null, listing_id uuid not null, host_id uuid not null, start_at timestamp with time zone not null, end_at timestamp with time zone not null, hours integer not null, guests integer default 1 not null, status text default 'pending_payment'::text not null, slot_price_paise integer not null, addons_paise integer default 0 not null, service_fee_paise integer default 0 not null, commission_paise integer default 0 not null, total_paise integer not null, currency text default 'INR'::text not null, deposit_status text default 'none'::text not null, hold_expires_at timestamp with time zone, cancelled_at timestamp with time zone, created_at timestamp with time zone default now() not null, updated_at timestamp with time zone default now() not null, occupied_until timestamp with time zone not null, guest_name text default ''::text not null, payout_id uuid, review_asked_at timestamp with time zone, responded_at timestamp with time zone, decline_reason text, conf_code text default new_conf_code(), traveler_names text, non_refundable boolean default false not null, discount_paise integer default 0 not null, coupon_code text, credit_used_paise integer default 0 not null, upfront_paise integer default 0 not null, due_at_property_paise integer default 0 not null, host_comp_paise integer default 0 not null, guest_note text);

create table if not exists public.calendar_feeds (id uuid default gen_random_uuid() not null, listing_id uuid not null, name text not null, url text not null, last_synced_at timestamp with time zone, last_error text, events integer default 0 not null, created_at timestamp with time zone default now() not null);

create table if not exists public.coupons (code text not null, pct_off integer, flat_off_paise integer, max_off_paise integer, min_total_paise integer default 0 not null, valid_from timestamp with time zone default now(), valid_to timestamp with time zone, max_uses integer, per_user integer default 1 not null, first_booking_only boolean default false not null, active boolean default true not null, uses integer default 0 not null, note text, created_at timestamp with time zone default now() not null, hour_off boolean default false not null);

create table if not exists public.credits (id uuid default gen_random_uuid() not null, user_id uuid not null, amount_paise integer not null, reason text not null, booking_id uuid, expires_at timestamp with time zone default (now() + '1 year'::interval), created_at timestamp with time zone default now() not null);

create table if not exists public.day_prices (listing_id uuid not null, day date not null, adjust_pct integer not null);

create table if not exists public.host_profiles (user_id uuid not null, payout_ref text, pan_last4 text, kyc_status text default 'pending'::text not null, created_at timestamp with time zone default now() not null, updated_at timestamp with time zone default now() not null, account_holder text, bank_account text, bank_ifsc text, upi_id text, pan text, gstin text);

create table if not exists public.listing_arrival (listing_id uuid not null, checkin_from time without time zone default '10:00:00'::time without time zone not null, checkout_by time without time zone, checkin_method text, directions text, wifi_name text, wifi_password text, house_manual text, parking text, updated_at timestamp with time zone default now() not null);

create table if not exists public.listing_scores (listing_id uuid not null, static_score numeric default 0 not null, parts jsonb default '{}'::jsonb not null, updated_at timestamp with time zone default now() not null);

create table if not exists public.listings (id uuid default gen_random_uuid() not null, host_id uuid not null, title text not null, description text default ''::text not null, city text not null, address text, lat double precision, lng double precision, photos text[] default '{}'::text[] not null, amenities text[] default '{}'::text[] not null, tags text[] default '{}'::text[] not null, house_rules text default ''::text not null, max_guests integer default 2 not null, open_from time without time zone default '09:00:00'::time without time zone not null, open_to time without time zone default '22:00:00'::time without time zone not null, cleaning_buffer_min integer default 60 not null, cancellation_policy text default 'flexible'::text not null, ical_import_url text, status text default 'draft'::text not null, currency text default 'INR'::text not null, created_at timestamp with time zone default now() not null, updated_at timestamp with time zone default now() not null, is_sample boolean default false not null, weekday_discount_pct integer default 0 not null, long_slot_discount_pct integer default 0 not null, same_day_cutoff time without time zone default '20:00:00'::time without time zone not null, min_notice_hours integer default 2 not null, booking_window_days integer default 90 not null, country text default 'IN'::text not null, timezone text default 'Asia/Kolkata'::text not null, review_note text, rating_avg numeric(3,2), review_count integer default 0 not null, property_type text, submitted_at timestamp with time zone, place_type text default 'entire'::text not null, bedrooms integer default 1 not null, beds integer default 1 not null, bathrooms integer default 1 not null, highlights text[] default '{}'::text[] not null, booking_mode text default 'instant'::text not null, weekend_adjust_pct integer default 0 not null, new_listing_discount_pct integer default 0 not null, last_minute_discount_pct integer default 0 not null, safety jsonb default '{}'::jsonb not null, show_exact_location boolean default false not null, area_label text, ext_checkin time without time zone default '14:00:00'::time without time zone not null, ext_checkout time without time zone default '11:00:00'::time without time zone not null, ical_token text default encode(gen_random_bytes(16), 'hex'::text) not null, nonref_discount_pct integer default 0 not null, top_host boolean default false not null, nightly_price_paise integer, first_hour_offer boolean default false not null);

create table if not exists public.messages (id uuid default gen_random_uuid() not null, thread_id uuid not null, sender_id uuid, body text not null, is_bot boolean default false not null, read_at timestamp with time zone, created_at timestamp with time zone default now() not null, masked boolean default false not null);

create table if not exists public.newsletter (email text not null, source text, created_at timestamp with time zone default now() not null);

create table if not exists public.notifications (id uuid default gen_random_uuid() not null, user_id uuid not null, kind text not null, title text not null, body text default ''::text not null, link text, read_at timestamp with time zone, email_status text default 'queued'::text not null, wa_status text default 'queued'::text not null, created_at timestamp with time zone default now() not null);

create table if not exists public.payments (id uuid default gen_random_uuid() not null, booking_id uuid not null, gateway text default 'razorpay'::text not null, gateway_ref text, kind text not null, amount_paise integer not null, currency text default 'INR'::text not null, status text not null, created_at timestamp with time zone default now() not null, gateway_payment_id text, reason text, processed_at timestamp with time zone);

create table if not exists public.payouts (id uuid default gen_random_uuid() not null, host_id uuid not null, period_start date not null, period_end date not null, amount_paise integer not null, currency text default 'INR'::text not null, status text default 'scheduled'::text not null, paid_at timestamp with time zone, paid_by uuid, created_at timestamp with time zone default now() not null, updated_at timestamp with time zone default now() not null);

create table if not exists public.points (id bigint default nextval('points_id_seq'::regclass) not null, user_id uuid not null, delta integer not null, reason text not null, booking_id uuid, at timestamp with time zone default now() not null);

create table if not exists public.profiles (id uuid not null, full_name text default ''::text not null, phone text, email text, photo_url text, role text default 'member'::text not null, current_mode text default 'guest'::text not null, id_status text default 'none'::text not null, id_doc_path text, banned boolean default false not null, created_at timestamp with time zone default now() not null, updated_at timestamp with time zone default now() not null, preferred_name text default ''::text not null, address text default ''::text not null, emergency_contact text default ''::text not null, locale text default 'en-IN'::text not null, currency_pref text default 'INR'::text not null, country text, id_note text, notify_email boolean default true not null, notify_whatsapp boolean default true not null, ref_code text, referred_by uuid, signup_source text, wishlist_public boolean default false not null, email_verified boolean default false not null, id_doc_type text, id_verified_by text);

create table if not exists public.reviews (id uuid default gen_random_uuid() not null, booking_id uuid not null, author_id uuid not null, target text not null, rating integer not null, categories jsonb default '{}'::jsonb not null, body text default ''::text not null, created_at timestamp with time zone default now() not null, listing_id uuid, subject_id uuid, published_at timestamp with time zone, host_reply text, reply_at timestamp with time zone, hidden boolean default false not null);

create table if not exists public.settings (key text not null, value jsonb not null, updated_at timestamp with time zone default now() not null);

create table if not exists public.slot_prices (listing_id uuid not null, hours integer not null, price_paise integer not null);

create table if not exists public.threads (id uuid default gen_random_uuid() not null, booking_id uuid, listing_id uuid, guest_id uuid not null, host_id uuid not null, last_message_at timestamp with time zone, created_at timestamp with time zone default now() not null, guest_name text);

create table if not exists public.ticket_notes (id uuid default gen_random_uuid() not null, ticket_id uuid not null, author_id uuid, body text not null, internal boolean default true not null, created_at timestamp with time zone default now() not null);

create table if not exists public.tickets (id uuid default gen_random_uuid() not null, opened_by uuid not null, booking_id uuid, category text not null, priority text default 'normal'::text not null, status text default 'open'::text not null, assignee_id uuid, sla_due timestamp with time zone default (now() + '00:10:00'::interval) not null, created_at timestamp with time zone default now() not null, updated_at timestamp with time zone default now() not null, subject text, last_reply_at timestamp with time zone default now());

create table if not exists public.wishlists (user_id uuid not null, listing_id uuid not null, created_at timestamp with time zone default now() not null);

alter table public.profiles add constraint profiles_role_check CHECK ((role = ANY (ARRAY['member'::text, 'staff'::text, 'admin'::text])));

alter table public.profiles add constraint profiles_current_mode_check CHECK ((current_mode = ANY (ARRAY['guest'::text, 'host'::text])));

alter table public.profiles add constraint profiles_id_status_check CHECK ((id_status = ANY (ARRAY['none'::text, 'pending'::text, 'verified'::text, 'rejected'::text])));

alter table public.profiles add constraint profiles_pkey PRIMARY KEY (id);

alter table public.profiles add constraint profiles_phone_key UNIQUE (phone);

alter table public.profiles add constraint profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table public.host_profiles add constraint host_profiles_kyc_status_check CHECK ((kyc_status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text])));

alter table public.host_profiles add constraint host_profiles_pkey PRIMARY KEY (user_id);

alter table public.host_profiles add constraint host_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.listings add constraint listings_max_guests_check CHECK (((max_guests >= 1) AND (max_guests <= 50)));

alter table public.listings add constraint listings_cleaning_buffer_min_check CHECK (((cleaning_buffer_min >= 0) AND (cleaning_buffer_min <= 240)));

alter table public.listings add constraint listings_cancellation_policy_check CHECK ((cancellation_policy = ANY (ARRAY['flexible'::text, 'moderate'::text, 'strict'::text])));

alter table public.listings add constraint open_window CHECK ((open_to > open_from));

alter table public.listings add constraint listings_pkey PRIMARY KEY (id);

alter table public.listings add constraint listings_host_id_fkey FOREIGN KEY (host_id) REFERENCES profiles(id) ON DELETE RESTRICT;

alter table public.slot_prices add constraint slot_prices_hours_check CHECK ((hours = ANY (ARRAY[3, 6, 12])));

alter table public.slot_prices add constraint slot_prices_price_paise_check CHECK ((price_paise > 0));

alter table public.slot_prices add constraint slot_prices_pkey PRIMARY KEY (listing_id, hours);

alter table public.slot_prices add constraint slot_prices_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.addon_items add constraint addon_items_price_paise_check CHECK ((price_paise >= 0));

alter table public.addon_items add constraint addon_items_pkey PRIMARY KEY (id);

alter table public.addon_items add constraint addon_items_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.blocks add constraint blocks_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.booking_addons add constraint booking_addons_pkey PRIMARY KEY (booking_id, addon_id);

alter table public.booking_addons add constraint booking_addons_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE;

alter table public.bookings add constraint bookings_hours_check CHECK ((hours = ANY (ARRAY[3, 6, 12])));

alter table public.bookings add constraint bookings_guests_check CHECK ((guests > 0));

alter table public.bookings add constraint bookings_deposit_status_check CHECK ((deposit_status = ANY (ARRAY['none'::text, 'held'::text, 'released'::text, 'captured'::text])));

alter table public.bookings add constraint booking_length CHECK ((end_at > start_at));

alter table public.bookings add constraint bookings_pkey PRIMARY KEY (id);

alter table public.bookings add constraint bookings_guest_id_fkey FOREIGN KEY (guest_id) REFERENCES profiles(id) ON DELETE RESTRICT;

alter table public.bookings add constraint bookings_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE RESTRICT;

alter table public.bookings add constraint bookings_host_id_fkey FOREIGN KEY (host_id) REFERENCES profiles(id) ON DELETE RESTRICT;

alter table public.blocks add constraint block_length CHECK ((end_at > start_at));

alter table public.blocks add constraint blocks_pkey PRIMARY KEY (id);

alter table public.blocks add constraint blocks_listing_id_external_uid_key UNIQUE (listing_id, external_uid);

alter table public.booking_addons add constraint booking_addons_addon_id_fkey FOREIGN KEY (addon_id) REFERENCES addon_items(id) ON DELETE RESTRICT;

alter table public.payments add constraint payments_kind_check CHECK ((kind = ANY (ARRAY['charge'::text, 'refund'::text, 'deposit_hold'::text, 'deposit_capture'::text, 'deposit_release'::text])));

alter table public.payments add constraint payments_pkey PRIMARY KEY (id);

alter table public.payments add constraint payments_gateway_gateway_ref_kind_key UNIQUE (gateway, gateway_ref, kind);

alter table public.payments add constraint payments_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE RESTRICT;

alter table public.payouts add constraint payouts_status_check CHECK ((status = ANY (ARRAY['scheduled'::text, 'paid'::text, 'on_hold'::text])));

alter table public.payouts add constraint payouts_pkey PRIMARY KEY (id);

alter table public.payouts add constraint payouts_host_id_period_start_key UNIQUE (host_id, period_start);

alter table public.payouts add constraint payouts_host_id_fkey FOREIGN KEY (host_id) REFERENCES profiles(id) ON DELETE RESTRICT;

alter table public.payouts add constraint payouts_paid_by_fkey FOREIGN KEY (paid_by) REFERENCES profiles(id) ON DELETE SET NULL;

alter table public.threads add constraint threads_pkey PRIMARY KEY (id);

alter table public.threads add constraint threads_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE SET NULL;

alter table public.threads add constraint threads_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE SET NULL;

alter table public.threads add constraint threads_guest_id_fkey FOREIGN KEY (guest_id) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.threads add constraint threads_host_id_fkey FOREIGN KEY (host_id) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.messages add constraint messages_body_check CHECK (((length(body) >= 1) AND (length(body) <= 4000)));

alter table public.messages add constraint messages_pkey PRIMARY KEY (id);

alter table public.block_openings add constraint block_openings_pkey PRIMARY KEY (id);

alter table public.block_openings add constraint block_openings_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.messages add constraint messages_thread_id_fkey FOREIGN KEY (thread_id) REFERENCES threads(id) ON DELETE CASCADE;

alter table public.messages add constraint messages_sender_id_fkey FOREIGN KEY (sender_id) REFERENCES profiles(id) ON DELETE SET NULL;

alter table public.reviews add constraint reviews_target_check CHECK ((target = ANY (ARRAY['listing'::text, 'guest'::text])));

alter table public.reviews add constraint reviews_rating_check CHECK (((rating >= 1) AND (rating <= 5)));

alter table public.reviews add constraint reviews_pkey PRIMARY KEY (id);

alter table public.reviews add constraint reviews_booking_id_author_id_key UNIQUE (booking_id, author_id);

alter table public.reviews add constraint reviews_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE;

alter table public.reviews add constraint reviews_author_id_fkey FOREIGN KEY (author_id) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.wishlists add constraint wishlists_pkey PRIMARY KEY (user_id, listing_id);

alter table public.wishlists add constraint wishlists_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.wishlists add constraint wishlists_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.tickets add constraint tickets_category_check CHECK ((category = ANY (ARRAY['refund'::text, 'listing_issue'::text, 'payment'::text, 'safety'::text, 'account'::text, 'other'::text])));

alter table public.tickets add constraint tickets_priority_check CHECK ((priority = ANY (ARRAY['low'::text, 'normal'::text, 'high'::text, 'urgent'::text])));

alter table public.tickets add constraint tickets_status_check CHECK ((status = ANY (ARRAY['open'::text, 'pending'::text, 'solved'::text])));

alter table public.tickets add constraint tickets_pkey PRIMARY KEY (id);

alter table public.tickets add constraint tickets_opened_by_fkey FOREIGN KEY (opened_by) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.tickets add constraint tickets_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE SET NULL;

alter table public.tickets add constraint tickets_assignee_id_fkey FOREIGN KEY (assignee_id) REFERENCES profiles(id) ON DELETE SET NULL;

alter table public.ticket_notes add constraint ticket_notes_pkey PRIMARY KEY (id);

alter table public.ticket_notes add constraint ticket_notes_ticket_id_fkey FOREIGN KEY (ticket_id) REFERENCES tickets(id) ON DELETE CASCADE;

alter table public.ticket_notes add constraint ticket_notes_author_id_fkey FOREIGN KEY (author_id) REFERENCES profiles(id) ON DELETE SET NULL;

alter table public.audit_log add constraint audit_log_pkey PRIMARY KEY (id);

alter table public.audit_log add constraint audit_log_staff_id_fkey FOREIGN KEY (staff_id) REFERENCES profiles(id) ON DELETE SET NULL;

alter table public.settings add constraint settings_pkey PRIMARY KEY (key);

alter table public.listings add constraint listings_weekday_discount_pct_check CHECK (((weekday_discount_pct >= 0) AND (weekday_discount_pct <= 50)));

alter table public.listings add constraint listings_long_slot_discount_pct_check CHECK (((long_slot_discount_pct >= 0) AND (long_slot_discount_pct <= 50)));

alter table public.listings add constraint listings_min_notice_hours_check CHECK (((min_notice_hours >= 0) AND (min_notice_hours <= 72)));

alter table public.listings add constraint listings_booking_window_days_check CHECK (((booking_window_days >= 7) AND (booking_window_days <= 365)));

alter table public.listings add constraint listings_country_check CHECK ((country ~ '^[A-Z]{2}$'::text));

alter table public.listings add constraint listings_currency_fmt CHECK ((currency ~ '^[A-Z]{3}$'::text)) NOT VALID;

alter table public.payments add constraint payments_status_check CHECK ((status = ANY (ARRAY['created'::text, 'pending'::text, 'captured'::text, 'succeeded'::text, 'failed'::text, 'mismatch'::text, 'refunded'::text])));

alter table public.bookings add constraint bookings_payout_id_fkey FOREIGN KEY (payout_id) REFERENCES payouts(id) ON DELETE SET NULL;

alter table public.notifications add constraint notifications_pkey PRIMARY KEY (id);

alter table public.notifications add constraint notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.reviews add constraint reviews_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.reviews add constraint reviews_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.listings add constraint listings_property_type_check CHECK ((property_type = ANY (ARRAY['villa'::text, 'apartment'::text, 'penthouse'::text, 'farmhouse'::text, 'studio'::text, 'bungalow'::text, 'other'::text])));

alter table public.host_profiles add constraint host_profiles_bank_ifsc_check CHECK (((bank_ifsc IS NULL) OR (bank_ifsc ~ '^[A-Z]{4}0[A-Z0-9]{6}$'::text)));

alter table public.host_profiles add constraint host_profiles_upi_id_check CHECK (((upi_id IS NULL) OR (upi_id ~ '^[a-zA-Z0-9.\-_]{2,}@[a-zA-Z]{2,}$'::text)));

alter table public.host_profiles add constraint host_profiles_pan_check CHECK (((pan IS NULL) OR (pan ~ '^[A-Z]{5}[0-9]{4}[A-Z]$'::text)));

alter table public.listings add constraint listings_place_type_check CHECK ((place_type = ANY (ARRAY['entire'::text, 'room'::text])));

alter table public.listings add constraint listings_bedrooms_check CHECK (((bedrooms >= 0) AND (bedrooms <= 50)));

alter table public.listings add constraint listings_beds_check CHECK (((beds >= 0) AND (beds <= 50)));

alter table public.listings add constraint listings_bathrooms_check CHECK (((bathrooms >= 0) AND (bathrooms <= 50)));

alter table public.listings add constraint listings_booking_mode_check CHECK ((booking_mode = ANY (ARRAY['instant'::text, 'approve_first_5'::text])));

alter table public.listings add constraint listings_weekend_adjust_pct_check CHECK (((weekend_adjust_pct >= '-20'::integer) AND (weekend_adjust_pct <= 50)));

alter table public.listings add constraint listings_new_listing_discount_pct_check CHECK ((new_listing_discount_pct = ANY (ARRAY[0, 20])));

alter table public.listings add constraint listings_last_minute_discount_pct_check CHECK (((last_minute_discount_pct >= 0) AND (last_minute_discount_pct <= 50)));

alter table public.listing_arrival add constraint listing_arrival_pkey PRIMARY KEY (listing_id);

alter table public.listing_arrival add constraint listing_arrival_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.calendar_feeds add constraint calendar_feeds_name_check CHECK (((length(name) >= 1) AND (length(name) <= 40)));

alter table public.calendar_feeds add constraint calendar_feeds_url_check CHECK (((url ~ '^https://'::text) AND (length(url) < 1000)));

alter table public.calendar_feeds add constraint calendar_feeds_pkey PRIMARY KEY (id);

alter table public.calendar_feeds add constraint calendar_feeds_listing_id_url_key UNIQUE (listing_id, url);

alter table public.calendar_feeds add constraint calendar_feeds_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.blocks add constraint blocks_feed_id_fkey FOREIGN KEY (feed_id) REFERENCES calendar_feeds(id) ON DELETE CASCADE;

alter table public.blocks add constraint blocks_reason_check CHECK ((reason = ANY (ARRAY['host'::text, 'airbnb_night'::text, 'maintenance'::text, 'synced'::text])));

alter table public.bookings add constraint bookings_conf_code_key UNIQUE (conf_code);

alter table public.listings add constraint listings_nonref_discount_pct_check CHECK (((nonref_discount_pct >= 0) AND (nonref_discount_pct <= 30)));

alter table public.profiles add constraint profiles_ref_code_key UNIQUE (ref_code);

alter table public.profiles add constraint profiles_referred_by_fkey FOREIGN KEY (referred_by) REFERENCES profiles(id) ON DELETE SET NULL;

alter table public.credits add constraint credits_pkey PRIMARY KEY (id);

alter table public.credits add constraint credits_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.credits add constraint credits_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE SET NULL;

alter table public.coupons add constraint coupons_code_check CHECK ((code ~ '^[A-Z0-9]{3,20}$'::text));

alter table public.coupons add constraint coupons_pct_off_check CHECK (((pct_off >= 1) AND (pct_off <= 100)));

alter table public.coupons add constraint coupons_flat_off_paise_check CHECK ((flat_off_paise > 0));

alter table public.coupons add constraint coupons_pkey PRIMARY KEY (code);

alter table public.bookings add constraint bookings_coupon_code_fkey FOREIGN KEY (coupon_code) REFERENCES coupons(code);

alter table public.block_openings add constraint opening_len CHECK (((end_at > start_at) AND ((end_at - start_at) <= '24:00:00'::interval)));

alter table public.bookings add constraint bookings_status_check CHECK ((status = ANY (ARRAY['requested'::text, 'pending_payment'::text, 'confirmed'::text, 'checked_in'::text, 'completed'::text, 'cancelled'::text, 'expired'::text, 'declined'::text, 'no_show'::text])));

alter table public.newsletter add constraint newsletter_email_check CHECK (((email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text) AND (length(email) < 200)));

alter table public.newsletter add constraint newsletter_pkey PRIMARY KEY (email);

alter table public.listing_scores add constraint listing_scores_pkey PRIMARY KEY (listing_id);

alter table public.listing_scores add constraint listing_scores_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.listings add constraint listings_nightly_price_paise_check CHECK (((nightly_price_paise IS NULL) OR ((nightly_price_paise >= 10000) AND (nightly_price_paise <= 100000000))));

alter table public.coupons add constraint coupons_check CHECK (((pct_off IS NOT NULL) OR (flat_off_paise IS NOT NULL) OR hour_off));

alter table public.day_prices add constraint day_prices_adjust_pct_check CHECK (((adjust_pct >= '-60'::integer) AND (adjust_pct <= 200)));

alter table public.day_prices add constraint day_prices_pkey PRIMARY KEY (listing_id, day);

alter table public.day_prices add constraint day_prices_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES listings(id) ON DELETE CASCADE;

alter table public.app_errors add constraint app_errors_pkey PRIMARY KEY (id);

alter table public.points add constraint points_pkey PRIMARY KEY (id);

alter table public.points add constraint points_user_id_fkey FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE;

alter table public.listings add constraint listings_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'in_review'::text, 'listed'::text, 'paused'::text, 'rejected'::text, 'deleted'::text])));

alter table public.blog_posts add constraint blog_posts_slug_check CHECK ((slug ~ '^[a-z0-9-]{3,80}$'::text));

alter table public.blog_posts add constraint blog_posts_pkey PRIMARY KEY (slug);

CREATE INDEX bookings_listing_id_start_at_idx ON public.bookings USING btree (listing_id, start_at);

CREATE INDEX listings_host_id_idx ON public.listings USING btree (host_id);

CREATE INDEX listings_status_city_idx ON public.listings USING btree (status, city);

CREATE UNIQUE INDEX profiles_phone_key ON public.profiles USING btree (phone);

CREATE INDEX addon_items_listing_id_idx ON public.addon_items USING btree (listing_id);

CREATE INDEX bookings_guest_id_start_at_idx ON public.bookings USING btree (guest_id, start_at);

CREATE INDEX bookings_host_id_start_at_idx ON public.bookings USING btree (host_id, start_at);

CREATE INDEX bookings_status_idx ON public.bookings USING btree (status);

CREATE UNIQUE INDEX blocks_listing_id_external_uid_key ON public.blocks USING btree (listing_id, external_uid);

CREATE INDEX blocks_listing_id_start_at_idx ON public.blocks USING btree (listing_id, start_at);

CREATE UNIQUE INDEX payments_gateway_gateway_ref_kind_key ON public.payments USING btree (gateway, gateway_ref, kind);

CREATE INDEX payments_booking_id_idx ON public.payments USING btree (booking_id);

CREATE UNIQUE INDEX payouts_host_id_period_start_key ON public.payouts USING btree (host_id, period_start);

CREATE INDEX payouts_host_id_period_start_idx ON public.payouts USING btree (host_id, period_start);

CREATE INDEX threads_guest_id_last_message_at_idx ON public.threads USING btree (guest_id, last_message_at DESC);

CREATE INDEX threads_host_id_last_message_at_idx ON public.threads USING btree (host_id, last_message_at DESC);

CREATE INDEX messages_thread_id_created_at_idx ON public.messages USING btree (thread_id, created_at);

CREATE UNIQUE INDEX reviews_booking_id_author_id_key ON public.reviews USING btree (booking_id, author_id);

CREATE INDEX reviews_booking_id_idx ON public.reviews USING btree (booking_id);

CREATE INDEX tickets_status_sla_due_idx ON public.tickets USING btree (status, sla_due);

CREATE INDEX tickets_assignee_id_idx ON public.tickets USING btree (assignee_id);

CREATE INDEX ticket_notes_ticket_id_idx ON public.ticket_notes USING btree (ticket_id);

CREATE UNIQUE INDEX payments_gateway_ref_uq ON public.payments USING btree (gateway, gateway_ref) WHERE (gateway_ref IS NOT NULL);

CREATE INDEX bookings_payout_idx ON public.bookings USING btree (payout_id);

CREATE UNIQUE INDEX threads_guest_listing_uq ON public.threads USING btree (guest_id, listing_id);

CREATE INDEX notifications_user_idx ON public.notifications USING btree (user_id, created_at DESC);

CREATE INDEX notifications_queue_idx ON public.notifications USING btree (created_at) WHERE ((email_status = 'queued'::text) OR (wa_status = 'queued'::text));

CREATE INDEX reviews_listing_idx ON public.reviews USING btree (listing_id, published_at DESC);

CREATE INDEX reviews_subject_idx ON public.reviews USING btree (subject_id);

CREATE INDEX no_double_booking ON public.bookings USING gist (listing_id, tstzrange(start_at, occupied_until)) WHERE (status = ANY (ARRAY['requested'::text, 'pending_payment'::text, 'confirmed'::text, 'checked_in'::text]));

CREATE INDEX audit_log_staff_idx ON public.audit_log USING btree (staff_id);

CREATE INDEX booking_addons_addon_idx ON public.booking_addons USING btree (addon_id);

CREATE INDEX messages_sender_idx ON public.messages USING btree (sender_id);

CREATE INDEX payouts_paid_by_idx ON public.payouts USING btree (paid_by);

CREATE INDEX reviews_author_idx ON public.reviews USING btree (author_id);

CREATE INDEX threads_booking_idx ON public.threads USING btree (booking_id);

CREATE INDEX threads_listing_idx ON public.threads USING btree (listing_id);

CREATE INDEX ticket_notes_author_idx ON public.ticket_notes USING btree (author_id);

CREATE INDEX tickets_booking_idx ON public.tickets USING btree (booking_id);

CREATE INDEX tickets_opened_by_idx ON public.tickets USING btree (opened_by);

CREATE INDEX wishlists_listing_idx ON public.wishlists USING btree (listing_id);

CREATE UNIQUE INDEX calendar_feeds_listing_id_url_key ON public.calendar_feeds USING btree (listing_id, url);

CREATE INDEX calendar_feeds_listing_idx ON public.calendar_feeds USING btree (listing_id);

CREATE INDEX blocks_feed_idx ON public.blocks USING btree (feed_id);

CREATE UNIQUE INDEX bookings_conf_code_key ON public.bookings USING btree (conf_code);

CREATE INDEX tickets_opened_by_status_idx ON public.tickets USING btree (opened_by, status);

CREATE UNIQUE INDEX profiles_ref_code_key ON public.profiles USING btree (ref_code);

CREATE INDEX credits_user_idx ON public.credits USING btree (user_id);

CREATE INDEX block_openings_listing_idx ON public.block_openings USING btree (listing_id, start_at);

CREATE INDEX app_errors_at ON public.app_errors USING btree (at);

CREATE INDEX points_user ON public.points USING btree (user_id);

CREATE OR REPLACE FUNCTION public.is_staff()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select exists (select 1 from profiles where id = auth.uid() and role in ('staff','admin'));
$function$
;

CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  insert into public.profiles (id, email, phone) values (new.id, new.email, new.phone)
  on conflict (id) do nothing;
  return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.touch()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$ begin new.updated_at := now(); return new; end $function$
;

CREATE OR REPLACE FUNCTION public.expire_holds()
 RETURNS integer
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  with x as (update bookings set status = 'expired' where status = 'pending_payment' and hold_expires_at < now() returning 1)
  select count(*)::int from x;
$function$
;

CREATE OR REPLACE FUNCTION public.protect_listing()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not public.is_staff() and current_setting('role',true) in ('authenticated','anon') and coalesce(current_setting('skipnight.sys_ok',true),'')<>'1' then
    if tg_op = 'INSERT' then
      new.status := 'draft'; new.is_sample := false; new.top_host := false; new.rating_avg := null; new.review_count := 0; new.submitted_at := null; new.review_note := null;
    else
      if new.status in ('listed','in_review') and old.status not in ('listed','paused') then new.status := old.status; end if;
      if new.status not in ('listed','paused','draft') then new.status := old.status; end if;
      new.is_sample := old.is_sample; new.top_host := old.top_host; new.rating_avg := old.rating_avg; new.review_count := old.review_count;
      new.submitted_at := old.submitted_at; new.review_note := old.review_note;
    end if;
  end if;
  return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.my_points()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select coalesce(sum(delta),0)::int from points where user_id=auth.uid() $function$
;

CREATE OR REPLACE FUNCTION public.cancel_booking(p_booking uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare b bookings; refund int; begin
  select * into b from bookings where id = p_booking and guest_id = auth.uid() for update;
  if b.id is null then raise exception 'Booking not found'; end if;
  if b.status not in ('requested','pending_payment','confirmed') then raise exception 'This booking can no longer be cancelled'; end if;
  refund := refund_due(b.id);
  update bookings set status='cancelled', cancelled_at=now(),
    host_comp_paise = case when b.status='confirmed' and refund=0 then round(b.upfront_paise*0.5) else 0 end where id=b.id;
  if refund > 0 then insert into payments (booking_id, gateway, kind, amount_paise, currency, status, reason) values (b.id,'razorpay','refund',refund,b.currency,'pending','Guest cancelled'); end if;
  return refund; end $function$
;

CREATE OR REPLACE FUNCTION public.fill_guest_name()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  select coalesce(nullif(preferred_name,''), nullif(full_name,''), 'Guest') into new.guest_name from profiles where id = new.guest_id;
  return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.host_set_booking_status(p_booking uuid, p_status text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare b bookings; refund int := 0;
begin
  select * into b from bookings where id = p_booking and host_id = auth.uid() for update;
  if b.id is null then raise exception 'Booking not found'; end if;
  if p_status = 'checked_in' then
    if b.status <> 'confirmed' then raise exception 'Only confirmed bookings can be checked in'; end if;
  elsif p_status = 'cancelled' then
    if b.status not in ('pending_payment','confirmed') or b.start_at <= now() then raise exception 'This booking can no longer be cancelled'; end if;
    if b.status = 'confirmed' then refund := b.upfront_paise;
      insert into payments (booking_id, gateway, kind, amount_paise, currency, status, reason) values (b.id, 'razorpay', 'refund', refund, b.currency, 'pending', 'Host cancelled'); end if;
  elsif p_status = 'no_show' then
    if b.status <> 'confirmed' or b.start_at > now() then raise exception 'You can mark a no-show only after the start time'; end if;
    update bookings set host_comp_paise = round(b.upfront_paise*0.5) where id=b.id;
  else raise exception 'Not allowed';
  end if;
  update bookings set status = p_status, cancelled_at = case when p_status='cancelled' then now() else cancelled_at end where id = b.id;
  return refund;
end $function$
;

CREATE OR REPLACE FUNCTION public.slot_price(p_listing uuid, p_start timestamp with time zone, p_hours integer)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select round(sp.price_paise
     * coalesce((select 1 + dp.adjust_pct/100.0 from day_prices dp where dp.listing_id=l.id and dp.day=(p_start at time zone l.timezone)::date),
       1 + case when extract(isodow from (p_start at time zone l.timezone)) in (5,6) then l.weekend_adjust_pct
                 when extract(isodow from (p_start at time zone l.timezone)) between 1 and 4 then -l.weekday_discount_pct else 0 end / 100.0)
     * (1 - case when p_hours = 12 then l.long_slot_discount_pct else 0 end / 100.0)
     * (1 - greatest(
          case when l.new_listing_discount_pct>0 and (select count(*) from bookings b where b.listing_id=l.id and b.status in ('confirmed','checked_in','completed'))<3 then l.new_listing_discount_pct else 0 end,
          case when p_start < now()+interval '24 hours' then l.last_minute_discount_pct else 0 end) / 100.0))::int
  from slot_prices sp join listings l on l.id = sp.listing_id
  where sp.listing_id = p_listing and sp.hours = p_hours $function$
;

CREATE OR REPLACE FUNCTION public.check_booking_rules()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare l listings; loc timestamp;
begin
  select * into l from listings where id = new.listing_id; loc := now() at time zone l.timezone;
  if new.start_at < now() + make_interval(hours => l.min_notice_hours) then raise exception 'Book at least % hours ahead', l.min_notice_hours; end if;
  if new.start_at > now() + make_interval(days => l.booking_window_days) then raise exception 'This home takes bookings up to % days ahead', l.booking_window_days; end if;
  if (new.start_at at time zone l.timezone)::date = loc::date and loc::time > l.same_day_cutoff then raise exception 'Same-day bookings close at %', to_char(l.same_day_cutoff,'HH24:MI'); end if;
  return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.create_booking(p_listing uuid, p_start timestamp with time zone, p_hours integer, p_guests integer, p_addons uuid[] DEFAULT '{}'::uuid[])
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me profiles; l listings; price int; addons int := 0; fee_pct numeric; comm_pct numeric; up_pct numeric; bid uuid; fee int; comm int;
begin
  select * into me from profiles where id = auth.uid();
  if me.id is null then raise exception 'Log in to book'; end if;
  if me.banned then raise exception 'This account cannot book'; end if;
  if not me.email_verified then raise exception 'Verify your email to book'; end if;
  select * into l from listings where id = p_listing and status = 'listed';
  if l.id is null then raise exception 'This home is not available'; end if;
  if not exists (select 1 from settings s, jsonb_array_elements_text(s.value) c where s.key='live_countries' and c = l.country)
  then raise exception 'SkipNight is not live in this country yet'; end if;
  if l.host_id = me.id then raise exception 'You cannot book your own home'; end if;
  if p_guests < 1 or p_guests > l.max_guests then raise exception 'Too many guests for this home'; end if;
  if (p_start at time zone l.timezone)::time < l.open_from
     or ((p_start + make_interval(hours => p_hours)) at time zone l.timezone)::time > l.open_to
     or (p_start at time zone l.timezone)::date <> ((p_start + make_interval(hours => p_hours)) at time zone l.timezone)::date
  then raise exception 'Outside this home''s open hours'; end if;
  if slot_blocked(l.id, p_start, p_start + make_interval(hours => p_hours))
  then raise exception 'That time is blocked'; end if;
  -- free up expired holds so they don't block this slot
  update bookings set status='expired' where listing_id=l.id and status='pending_payment' and hold_expires_at <= now();
  price := slot_price(l.id, p_start, p_hours);
  if price is null then raise exception 'This slot length is not offered'; end if;
  select coalesce(sum(price_paise),0) into addons from addon_items where id = any(p_addons) and listing_id = l.id and active;
  select (value#>>'{}')::numeric into fee_pct from settings where key = 'service_fee_pct';
  select (value#>>'{}')::numeric into comm_pct from settings where key = 'commission_pct';
  select (value#>>'{}')::numeric into up_pct from settings where key = 'upsell_commission_pct';
  fee := round(price * fee_pct / 100); comm := round(price * comm_pct / 100 + addons * up_pct / 100);
  insert into bookings (guest_id, listing_id, host_id, start_at, end_at, occupied_until, hours, guests,
                        slot_price_paise, addons_paise, service_fee_paise, commission_paise, total_paise, currency, hold_expires_at)
  values (me.id, l.id, l.host_id, p_start, p_start + make_interval(hours => p_hours),
          p_start + make_interval(hours => p_hours, mins => l.cleaning_buffer_min), p_hours, p_guests,
          price, addons, fee, comm, price + addons + fee, l.currency, now() + interval '15 minutes')
  returning id into bid;
  insert into booking_addons (booking_id, addon_id, price_paise)
    select bid, a.id, a.price_paise from addon_items a where a.id = any(p_addons) and a.listing_id = l.id and a.active;
  return bid;
exception when exclusion_violation then raise exception 'Someone just booked that time. Please pick another.';
end $function$
;

CREATE OR REPLACE FUNCTION public.valid_tz()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin perform now() at time zone new.timezone; return new;
exception when others then raise exception 'Unknown timezone %', new.timezone; end $function$
;

CREATE OR REPLACE FUNCTION public.available_starts(p_listing uuid, p_date date, p_hours integer)
 RETURNS TABLE(start_at timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  with l as (select * from listings where id = p_listing and status = 'listed'),
  c as (select generate_series((p_date + l.open_from) at time zone l.timezone,
          (p_date + l.open_to) at time zone l.timezone - make_interval(hours => p_hours), interval '1 hour') as s,
        l.cleaning_buffer_min as buf, l.id, l.min_notice_hours, l.booking_window_days, l.same_day_cutoff, l.timezone from l)
  select c.s from c
  where c.s > now() + make_interval(hours => c.min_notice_hours)
    and c.s <= now() + make_interval(days => c.booking_window_days)
    and not (p_date = (now() at time zone c.timezone)::date and (now() at time zone c.timezone)::time > c.same_day_cutoff)
    and not exists (select 1 from bookings b where b.listing_id = c.id and b.status in ('requested','pending_payment','confirmed','checked_in')
                    and (b.status not in ('requested','pending_payment') or b.hold_expires_at > now())
                    and tstzrange(b.start_at, b.occupied_until) && tstzrange(c.s, c.s + make_interval(hours => p_hours, mins => c.buf)))
    and not slot_blocked(c.id, c.s, c.s + make_interval(hours => p_hours))
  order by 1 $function$
;

CREATE OR REPLACE FUNCTION public.confirm_payment(p_gateway text, p_order text, p_payment text, p_amount integer, p_currency text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare p payments; b bookings;
begin
  select * into p from payments where gateway=p_gateway and gateway_ref=p_order for update;
  if p.id is null then return 'unknown_order'; end if;
  if p.status = 'captured' then return 'already_done'; end if;
  select * into b from bookings where id=p.booking_id for update;
  if p_amount <> b.upfront_paise or p_currency <> b.currency then
    update payments set status='mismatch', gateway_payment_id=p_payment where id=p.id; return 'amount_mismatch'; end if;
  update payments set status='captured', gateway_payment_id=p_payment where id=p.id;
  if b.status in ('pending_payment','expired') then
    begin update bookings set status='confirmed', hold_expires_at=null where id=b.id;
    exception when exclusion_violation then
      insert into payments(booking_id,gateway,kind,amount_paise,currency,status) values (b.id,p_gateway,'refund',p_amount,p_currency,'pending');
      update bookings set status='cancelled', cancelled_at=now() where id=b.id; return 'slot_lost_refund_queued'; end;
  end if;
  return 'confirmed';
end $function$
;

CREATE OR REPLACE FUNCTION public._staff_or_die()
 RETURNS uuid
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin if not is_staff() then raise exception 'Staff only'; end if; return auth.uid(); end $function$
;

CREATE OR REPLACE FUNCTION public.notify(p_user uuid, p_kind text, p_title text, p_body text, p_link text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 insert into notifications(user_id,kind,title,body,link) values (p_user,p_kind,p_title,left(p_body,300),p_link) $function$
;

CREATE OR REPLACE FUNCTION public.on_booking_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare home text; tz text; whenx text; tid uuid; begin
 if new.status is not distinct from old.status then return new; end if;
 select title, timezone into home, tz from listings where id=new.listing_id;
 whenx := to_char(new.start_at at time zone tz,'Dy DD Mon, HH24:MI')||' · '||new.hours||'h';
 if new.status='confirmed' then
   insert into threads(listing_id,guest_id,host_id,booking_id) values (new.listing_id,new.guest_id,new.host_id,new.id)
   on conflict (guest_id,listing_id) do update set booking_id=excluded.booking_id returning id into tid;
   perform notify(new.guest_id,'booking','You''re booked: '||home, whenx||'. Check-in details will follow before your slot.','#trips');
   perform notify(new.host_id,'booking','New booking: '||home, coalesce(new.guest_name,'A guest')||' · '||whenx,'host#reservations');
 elsif new.status='cancelled' then
   perform notify(new.guest_id,'cancel','Booking cancelled: '||home, whenx||'. Any refund goes back to your original payment method.','#trips');
   perform notify(new.host_id,'cancel','Booking cancelled: '||home, coalesce(new.guest_name,'Guest')||' · '||whenx||'. The time is open again.','host#calendar');
 end if;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.on_profile_review()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ begin
 if new.id_status is distinct from old.id_status then
  if new.id_status='verified' then perform notify(new.id,'id','Your ID is approved','You can now book any home on SkipNight.','#explore');
  elsif new.id_status='rejected' then perform notify(new.id,'id','Please upload your ID again',coalesce(new.id_note,'We could not verify it.'),'#verify'); end if;
 end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.on_listing_review()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ begin
 if new.status is distinct from old.status then
  if new.status='listed' and old.status in ('draft','in_review','rejected') then perform notify(new.host_id,'home','Your home is live: '||new.title,'Guests can now book it.','host#listings');
  elsif new.status='rejected' then perform notify(new.host_id,'home','Changes needed: '||new.title,coalesce(new.review_note,''),'host#listings'); end if;
 end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.on_payout_paid()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ begin
 if new.status='paid' and old.status<>'paid' then perform notify(new.host_id,'payout','Payout sent',
   to_char(new.amount_paise/100.0,'FM99,99,99,990')||' '||new.currency||' is on its way to your bank.','host#payouts'); end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public._audit(a text, t text, id uuid, d jsonb)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  insert into audit_log(staff_id,action,target_table,target_id,detail) values (auth.uid(),a,t,id,d) $function$
;

CREATE OR REPLACE FUNCTION public.admin_mark_payout_paid(p_payout uuid, p_ref text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); begin
 if coalesce(trim(p_ref),'')='' then raise exception 'Add the bank transfer reference (UTR)'; end if;
 update payouts set status='paid', paid_at=now(), paid_by=me where id=p_payout and status<>'paid';
 if not found then raise exception 'Already paid or not found'; end if;
 perform _audit('payout_paid','payouts',p_payout,jsonb_build_object('utr',p_ref));
end $function$
;

CREATE OR REPLACE FUNCTION public.admin_set_id_status(p_user uuid, p_status text, p_note text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); begin
 if p_status not in ('verified','rejected') then raise exception 'Choose verified or rejected'; end if;
 if p_status='rejected' and coalesce(trim(p_note),'')='' then raise exception 'Give the guest a reason'; end if;
 update profiles set id_status=p_status, id_note=p_note where id=p_user;
 perform _audit('id_'||p_status,'profiles',p_user,jsonb_build_object('note',p_note));
end $function$
;

CREATE OR REPLACE FUNCTION public.admin_set_listing_status(p_listing uuid, p_status text, p_note text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); begin
 if p_status not in ('listed','rejected','paused') then raise exception 'Bad status'; end if;
 if p_status='rejected' and coalesce(trim(p_note),'')='' then raise exception 'Give the host a reason'; end if;
 if p_status='listed' and (select count(*) from slot_prices where listing_id=p_listing)<3 then raise exception 'Home needs 3, 6 and 12 hour prices first'; end if;
 if p_status='listed' and not exists(select 1 from listings l join profiles p on p.id=l.host_id where l.id=p_listing and (p.id_status='verified' or l.is_sample)) then raise exception 'Verify the host''s ID first (People tab)'; end if;
 perform set_config('skipnight.staff_ok','1',true);
 update listings set status=p_status, review_note=p_note where id=p_listing;
 perform _audit('home_'||p_status,'listings',p_listing,jsonb_build_object('note',p_note));
end $function$
;

CREATE OR REPLACE FUNCTION public.admin_ban(p_user uuid, p_ban boolean, p_note text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); begin
 if p_user=me then raise exception 'You cannot ban yourself'; end if;
 if coalesce(trim(p_note),'')='' then raise exception 'Add a reason'; end if;
 update profiles set banned=p_ban where id=p_user;
 if p_ban then update listings set status='paused' where host_id=p_user and status='listed'; end if;
 perform _audit(case when p_ban then 'ban' else 'unban' end,'profiles',p_user,jsonb_build_object('note',p_note));
end $function$
;

CREATE OR REPLACE FUNCTION public.admin_set_role(p_user uuid, p_role text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
 if not exists(select 1 from profiles where id=auth.uid() and role='admin') then raise exception 'Admins only'; end if;
 if p_role not in ('member','staff','admin') then raise exception 'Bad role'; end if;
 if p_user=auth.uid() then raise exception 'You cannot change your own role'; end if;
 update profiles set role=p_role where id=p_user;
 perform _audit('role_'||p_role,'profiles',p_user,'{}');
end $function$
;

CREATE OR REPLACE FUNCTION public.admin_refund(p_booking uuid, p_amount integer, p_reason text, p_cancel boolean DEFAULT false)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); b bookings; paid int; done int; rid uuid; begin
 select * into b from bookings where id=p_booking for update;
 if b.id is null then raise exception 'Booking not found'; end if;
 if coalesce(trim(p_reason),'')='' then raise exception 'Add a reason'; end if;
 select coalesce(sum(amount_paise),0) into paid from payments where booking_id=b.id and kind='charge' and status in ('captured','succeeded');
 select coalesce(sum(amount_paise),0) into done from payments where booking_id=b.id and kind='refund' and status in ('pending','refunded','succeeded');
 if p_amount<=0 or p_amount>paid-done then raise exception 'Refund can be at most %', (paid-done)/100.0; end if;
 insert into payments(booking_id,gateway,kind,amount_paise,currency,status,reason) values (b.id,'razorpay','refund',p_amount,b.currency,'pending',p_reason) returning id into rid;
 if p_cancel then update bookings set status='cancelled',cancelled_at=now() where id=b.id; end if;
 perform _audit('refund','bookings',b.id,jsonb_build_object('amount',p_amount,'reason',p_reason,'cancel',p_cancel));
 return rid;
end $function$
;

CREATE OR REPLACE FUNCTION public.admin_build_payouts(p_from date, p_to date)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); r record; pid uuid; n int := 0; begin
 update bookings set status='completed' where status in ('confirmed','checked_in') and end_at < now() and (end_at at time zone 'Asia/Kolkata')::date between p_from and p_to;
 for r in select b.host_id, b.currency, array_agg(b.id) ids, sum(b.host_comp_paise) amt from bookings b
   where b.payout_id is null and b.host_comp_paise>0 and (coalesce(b.cancelled_at,b.end_at) at time zone 'Asia/Kolkata')::date between p_from and p_to group by 1,2
 loop
   insert into payouts(host_id,period_start,period_end,amount_paise,currency,status) values (r.host_id,p_from,p_to,r.amt,r.currency,'scheduled') returning id into pid;
   update bookings set payout_id=pid where id=any(r.ids); n:=n+1;
 end loop;
 perform _audit('payouts_built','payouts',null,jsonb_build_object('from',p_from,'to',p_to,'count',n,'kind','late-cancel/no-show compensation'));
 return n; end $function$
;

CREATE OR REPLACE FUNCTION public.open_thread(p_listing uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare l listings; tid uuid; begin
 if auth.uid() is null then raise exception 'Log in to message the host'; end if;
 select * into l from listings where id=p_listing and status='listed';
 if l.id is null then raise exception 'This home is not available'; end if;
 if l.host_id=auth.uid() then raise exception 'This is your own home'; end if;
 insert into threads(listing_id,guest_id,host_id) values (l.id,auth.uid(),l.host_id)
 on conflict (guest_id,listing_id) do update set listing_id=excluded.listing_id returning id into tid;
 return tid;
end $function$
;

CREATE OR REPLACE FUNCTION public.mark_thread_read(p_thread uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 update messages m set read_at=now() from threads t
 where m.thread_id=p_thread and t.id=m.thread_id and m.read_at is null and m.sender_id<>auth.uid() and auth.uid() in (t.guest_id,t.host_id) $function$
;

CREATE OR REPLACE FUNCTION public.message_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare t threads; booked boolean; found text[]; m text; begin
 select * into t from threads where id=new.thread_id;
 if t.id is null or new.sender_id not in (t.guest_id,t.host_id) then raise exception 'You are not part of this conversation'; end if;
 if (select banned from profiles where id=new.sender_id) then raise exception 'This account cannot send messages'; end if;
 new.body := left(trim(new.body), 2000);
 if new.body = '' then raise exception 'Message is empty'; end if;
 select exists(select 1 from bookings where guest_id=t.guest_id and listing_id=t.listing_id and status in ('confirmed','checked_in','completed')) into booked;
 if not booked then
   select array_agg(x[1]) into found from (
     select regexp_matches(new.body, '(\+?\d[\d\s\-]{8,}\d)', 'g') x
     union all select regexp_matches(new.body, '([A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,})', 'g')
     union all select regexp_matches(new.body, '((?:https?://|www\.)\S+)', 'gi')) z;
   if found is not null then raise exception 'CONTACT_BLOCKED:%', array_to_string(found, '|'); end if;
 end if;
 new.created_at := now(); new.read_at := null; new.is_bot := false;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.on_message()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare t threads; to_id uuid; who text; home text; begin
 select * into t from threads where id=new.thread_id;
 update threads set last_message_at=new.created_at where id=t.id;
 to_id := case when new.sender_id=t.guest_id then t.host_id else t.guest_id end;
 select coalesce(nullif(preferred_name,''),nullif(split_part(full_name,' ',1),''),'Someone') into who from profiles where id=new.sender_id;
 select title into home from listings where id=t.listing_id;
 -- don't spam: one alert per thread per 10 minutes if earlier ones are unread
 if not exists (select 1 from notifications where user_id=to_id and kind='message' and link like '%'||t.id||'%' and read_at is null and created_at>now()-interval '10 minutes') then
   perform notify(to_id,'message','New message from '||who, home||': '||new.body, case when to_id=t.host_id then 'host#messages?t='||t.id else '#inbox?t='||t.id end);
 end if;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.fill_thread_guest_name()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin select coalesce(nullif(preferred_name,''),nullif(split_part(full_name,' ',1),''),'Guest') into new.guest_name from profiles where id=new.guest_id; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.refresh_listing_rating(p_listing uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin perform set_config('skipnight.sys_ok','1',true);
 update listings set rating_avg=(select round(avg(rating)::numeric,2) from reviews where listing_id=p_listing and target='listing' and published_at is not null and not hidden),
   review_count=(select count(*) from reviews where listing_id=p_listing and target='listing' and published_at is not null and not hidden) where id=p_listing;
 perform set_config('skipnight.sys_ok','',true); end $function$
;

CREATE OR REPLACE FUNCTION public.log_error(p_source text, p_message text, p_url text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
 if (select count(*) from app_errors where at > now()-interval '1 hour') >= 300 then return; end if;
 if exists(select 1 from app_errors where message=left(p_message,500) and at > now()-interval '10 minutes') then return; end if;
 insert into app_errors(source,message,url,user_id) values(left(p_source,40),left(p_message,500),left(p_url,300),auth.uid());
end $function$
;

CREATE OR REPLACE FUNCTION public.review_jobs()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare b record; l uuid; begin
 for b in select bk.*, li.title from bookings bk join listings li on li.id=bk.listing_id
   where bk.status in ('confirmed','checked_in','completed') and bk.end_at < now() - interval '1 hour' and bk.end_at > now() - interval '14 days' and bk.review_asked_at is null loop
   perform notify(b.guest_id,'review','How was '||b.title||'?','Rate your stay — it takes 30 seconds and helps other guests.','#trips');
   perform notify(b.host_id,'review','Review your guest','How was '||coalesce(b.guest_name,'your guest')||'? Your review helps other hosts.','host#reservations');
   update bookings set review_asked_at=now() where id=b.id;
 end loop;
 for l in update reviews r set published_at=now() from bookings bk where r.booking_id=bk.id and r.published_at is null and bk.end_at < now() - interval '14 days' returning r.listing_id loop
   perform refresh_listing_rating(l);
 end loop;
end $function$
;

CREATE OR REPLACE FUNCTION public.reply_to_review(p_review uuid, p_reply text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare r reviews; begin
 select * into r from reviews where id=p_review;
 if r.id is null or r.target<>'listing' or r.subject_id<>auth.uid() then raise exception 'You can only reply to reviews of your homes'; end if;
 if r.published_at is null then raise exception 'You can reply once the review is public'; end if;
 if r.host_reply is not null then raise exception 'You already replied'; end if;
 p_reply:=trim(coalesce(p_reply,'')); if length(p_reply) not between 5 and 500 then raise exception 'Reply should be 5–500 characters'; end if;
 update reviews set host_reply=p_reply, reply_at=now() where id=r.id;
end $function$
;

CREATE OR REPLACE FUNCTION public.admin_hide_review(p_review uuid, p_hide boolean, p_note text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); l uuid; begin
 if coalesce(trim(p_note),'')='' then raise exception 'Add a reason'; end if;
 update reviews set hidden=p_hide where id=p_review returning listing_id into l;
 perform refresh_listing_rating(l);
 perform _audit(case when p_hide then 'review_hidden' else 'review_shown' end,'reviews',p_review,jsonb_build_object('note',p_note));
end $function$
;

CREATE OR REPLACE FUNCTION public.submit_review(p_booking uuid, p_rating integer, p_body text, p_categories jsonb DEFAULT '{}'::jsonb)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare b bookings; tgt text; subj uuid; other int; k text; begin
 select * into b from bookings where id=p_booking;
 if b.id is null then raise exception 'Booking not found'; end if;
 if auth.uid()=b.guest_id then tgt:='listing'; subj:=b.host_id;
 elsif auth.uid()=b.host_id then tgt:='guest'; subj:=b.guest_id;
 else raise exception 'Not your booking'; end if;
 if b.status not in ('confirmed','checked_in','completed') or b.end_at > now() then raise exception 'You can review after the slot ends'; end if;
 if b.end_at < now() - interval '14 days' then raise exception 'The 14-day review window has closed'; end if;
 if p_rating not between 1 and 5 then raise exception 'Pick 1 to 5 stars'; end if;
 p_body := trim(coalesce(p_body,''));
 if length(p_body) < 10 then raise exception 'Write at least a few words (10+ characters)'; end if;
 if length(p_body) > 1000 then raise exception 'Keep it under 1000 characters'; end if;
 for k in select jsonb_object_keys(coalesce(p_categories,'{}')) loop
   if k not in ('cleanliness','accuracy','checkin','communication','location','value','rules','tidiness') or (p_categories->>k)::int not between 1 and 5 then raise exception 'Bad rating category'; end if;
 end loop;
 if exists(select 1 from reviews where booking_id=b.id and author_id=auth.uid()) then raise exception 'You already reviewed this booking'; end if;
 insert into reviews(booking_id,author_id,target,rating,categories,body,listing_id,subject_id) values (b.id,auth.uid(),tgt,p_rating,coalesce(p_categories,'{}'),p_body,b.listing_id,subj);
 select count(*) into other from reviews where booking_id=b.id;
 if other=2 then
   update reviews set published_at=now() where booking_id=b.id;
   perform refresh_listing_rating(b.listing_id);
   perform notify(b.guest_id,'review','Reviews are in','You and your host reviewed each other. See what they said.','#trips');
   perform notify(b.host_id,'review','New review for your home','Both reviews are now public.','host#listings');
   return 'published';
 end if;
 perform notify(subj,'review', case when tgt='listing' then 'Your guest left a review' else 'Your host left a review' end,
   'Leave yours to see it. Reviews unlock when both are in, or after 14 days.', case when tgt='listing' then 'host#reservations' else '#trips' end);
 return 'waiting';
end $function$
;

CREATE OR REPLACE FUNCTION public.set_traveler_names(p_booking uuid, p_names text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 update bookings set traveler_names=left(trim(p_names),300) where id=p_booking and guest_id=auth.uid() $function$
;

CREATE OR REPLACE FUNCTION public.save_payout_details(p_holder text, p_account text, p_ifsc text, p_upi text, p_pan text, p_gstin text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare acc text := regexp_replace(coalesce(p_account,''),'\s','','g'); begin
 if auth.uid() is null then raise exception 'Log in first'; end if;
 if coalesce(trim(p_holder),'')='' then raise exception 'Add the account holder name'; end if;
 if acc<>'' and acc !~ '^\d{9,18}$' then raise exception 'Account number should be 9–18 digits'; end if;
 if acc='' and coalesce(p_upi,'')='' then raise exception 'Add a bank account or a UPI ID'; end if;
 if acc<>'' and coalesce(p_ifsc,'')='' then raise exception 'Add the IFSC code'; end if;
 insert into host_profiles(user_id,account_holder,bank_account,bank_ifsc,upi_id,pan,gstin,payout_ref,kyc_status,pan_last4)
 values (auth.uid(),trim(p_holder),nullif(acc,''),nullif(upper(trim(p_ifsc)),''),nullif(trim(p_upi),''),nullif(upper(trim(p_pan)),''),nullif(upper(trim(p_gstin)),''),
   case when acc<>'' then upper(left(p_ifsc,4))||' ••'||right(acc,4) else p_upi end,'pending',right(upper(trim(p_pan)),4))
 on conflict (user_id) do update set account_holder=excluded.account_holder,bank_account=excluded.bank_account,bank_ifsc=excluded.bank_ifsc,upi_id=excluded.upi_id,
   pan=excluded.pan,gstin=excluded.gstin,payout_ref=excluded.payout_ref,pan_last4=excluded.pan_last4,kyc_status='pending',updated_at=now();
end $function$
;

CREATE OR REPLACE FUNCTION public.host_card(p_listing uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select jsonb_build_object('name',coalesce(nullif(p.preferred_name,''),nullif(split_part(p.full_name,' ',1),''),'Your host'),'photo',p.photo_url,
  'since',extract(year from p.created_at)::int,'top',l.top_host,'verified',p.id_status='verified',
  'reviews',(select count(*) from reviews r join listings x on x.id=r.listing_id where x.host_id=l.host_id and r.target='listing' and r.published_at is not null and not r.hidden),
  'rating',(select round(avg(r.rating)::numeric,2) from reviews r join listings x on x.id=r.listing_id where x.host_id=l.host_id and r.target='listing' and r.published_at is not null and not r.hidden),
  'homes',(select count(*) from listings x where x.host_id=l.host_id and x.status='listed'))
 from listings l join profiles p on p.id=l.host_id where l.id=p_listing and l.status='listed' $function$
;

CREATE OR REPLACE FUNCTION public.host_guest_ids()
 RETURNS TABLE(booking_id uuid, verified boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select b.id, p.id_status='verified' from bookings b join profiles p on p.id=b.guest_id where b.host_id=auth.uid() and b.start_at > now()-interval '2 days' $function$
;

CREATE OR REPLACE FUNCTION public.on_guest_verified()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
 if new.id_status='verified' and old.id_status is distinct from 'verified' then
  insert into notifications(user_id,kind,title,body,link)
  select b.host_id,'booking','Booking confirmed: guest ID verified ✅', coalesce(nullif(new.preferred_name,''),new.full_name,'Your guest')||' is verified for '||l.title||' on '||to_char(b.start_at at time zone l.timezone,'DD Mon, HH12:MI AM')||'.','host/#reservations'
  from bookings b join listings l on l.id=b.listing_id where b.guest_id=new.id and b.status in ('confirmed','requested') and b.start_at>now();
 end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.points_on_review()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ begin
 if new.target='listing' and not exists(select 1 from points where booking_id=new.booking_id and reason='Wrote a review') then
  insert into points(user_id,delta,reason,booking_id) values(new.author_id,20,'Wrote a review',new.booking_id); end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.owner_autoadmin()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
 if exists(select 1 from auth.users u where u.id=new.id and lower(u.email)='redflagmmedia@gmail.com') then
   update profiles set role='admin' where id=new.id;
 end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.home_location(p_listing uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select case when l.host_id=auth.uid() or is_staff() or exists(select 1 from bookings b where b.listing_id=l.id and b.guest_id=auth.uid() and b.status in ('confirmed','checked_in','completed'))
   then jsonb_build_object('exact',true,'address',l.address,'lat',l.lat,'lng',l.lng)
   else jsonb_build_object('exact',false,'area',coalesce(l.area_label,l.city),'lat',round(l.lat::numeric,2),'lng',round(l.lng::numeric,2)) end
 from listings l where l.id=p_listing and (l.status='listed' or l.host_id=auth.uid() or is_staff()) $function$
;

CREATE OR REPLACE FUNCTION public.needs_approval(p_listing uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select l.booking_mode='approve_first_5' and (select count(*) from bookings b where b.listing_id=l.id and b.status in ('confirmed','checked_in','completed'))<5
 from listings l where l.id=p_listing $function$
;

CREATE OR REPLACE FUNCTION public.booking_request_mode()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
 if new.status='pending_payment' and needs_approval(new.listing_id) then
   new.status := 'requested';
   new.hold_expires_at := least(now()+interval '24 hours', new.start_at - interval '1 hour');
   if new.hold_expires_at <= now() then raise exception 'This home needs host approval — pick a slot at least 2 hours away'; end if;
 end if;
 return new; end $function$
;

CREATE OR REPLACE FUNCTION public.host_respond(p_booking uuid, p_accept boolean, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare b bookings; begin
 select * into b from bookings where id=p_booking and host_id=auth.uid() for update;
 if b.id is null then raise exception 'Request not found'; end if;
 if b.status<>'requested' then raise exception 'This request was already answered or has expired'; end if;
 if b.hold_expires_at<=now() then update bookings set status='expired' where id=b.id; raise exception 'This request has expired'; end if;
 if p_accept then
   update bookings set status='pending_payment', responded_at=now(), hold_expires_at=least(now()+interval '12 hours', b.start_at - interval '30 minutes') where id=b.id;
 else
   if coalesce(trim(p_reason),'')='' then raise exception 'Tell the guest why (they will see it)'; end if;
   update bookings set status='declined', responded_at=now(), decline_reason=trim(p_reason) where id=b.id;
 end if;
end $function$
;

CREATE OR REPLACE FUNCTION public.guest_withdraw(p_booking uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin update bookings set status='cancelled', cancelled_at=now() where id=p_booking and guest_id=auth.uid() and status in ('requested','pending_payment');
 if not found then raise exception 'Nothing to withdraw'; end if; end $function$
;

CREATE OR REPLACE FUNCTION public.on_booking_request()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare home text; tz text; whenx text; begin
 select title, timezone into home, tz from listings where id=new.listing_id;
 whenx := to_char(new.start_at at time zone tz,'Dy DD Mon, HH24:MI')||' · '||new.hours||'h';
 if tg_op='INSERT' and new.status='requested' then
   perform notify(new.host_id,'request','New booking request: '||home, coalesce(new.guest_name,'A guest')||' · '||whenx||'. Reply within 24 hours.','host#requests');
   perform notify(new.guest_id,'request','Request sent to the host', home||' · '||whenx||'. You won''t be charged unless they accept.','#trips');
 elsif tg_op='UPDATE' and old.status='requested' and new.status is distinct from old.status then
   if new.status='pending_payment' then perform notify(new.guest_id,'request','Accepted! Pay to confirm: '||home, whenx||'. Pay within 12 hours to keep it.','#trips');
   elsif new.status='declined' then perform notify(new.guest_id,'request','Request declined: '||home, coalesce(new.decline_reason,'')||' Try another time or home.','#explore');
   elsif new.status='expired' then perform notify(new.guest_id,'request','Request expired: '||home,'The host didn''t reply in time. You weren''t charged.','#explore');
     perform notify(new.host_id,'request','You missed a request: '||home,'Reply within 24 hours to keep your response rate high.','host#requests'); end if;
 end if;
 return new; end $function$
;

CREATE OR REPLACE FUNCTION public.refund_due(p_booking uuid, p_at timestamp with time zone DEFAULT now())
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select case when b.status<>'confirmed' or b.non_refundable or b.start_at - p_at < interval '24 hours' then 0 else b.upfront_paise end from bookings b where b.id=p_booking $function$
;

CREATE OR REPLACE FUNCTION public.my_ical_token(p_listing uuid)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select ical_token from listings where id=p_listing and host_id=auth.uid() $function$
;

CREATE OR REPLACE FUNCTION public.mark_email_verified()
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare ok boolean; begin
 select exists(select 1 from jsonb_array_elements(coalesce(auth.jwt()->'amr','[]'::jsonb)) a
   where a->>'method' in ('otp','magiclink','email/signup') and (a->>'timestamp')::bigint > extract(epoch from now()) - 900) into ok;
 if not ok then raise exception 'Enter the code from your email first'; end if;
 perform set_config('skipnight.email_ok','1',true);
 update profiles set email_verified=true where id=auth.uid(); return true; end $function$
;

CREATE OR REPLACE FUNCTION public.apply_feed(p_feed uuid, p_events jsonb, p_error text DEFAULT NULL::text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare f calendar_feeds; l listings; e jsonb; s timestamptz; t timestamptz; n int := 0; buf interval; begin
 select * into f from calendar_feeds where id=p_feed for update; if f.id is null then return 0; end if;
 if p_error is not null then update calendar_feeds set last_error=left(p_error,200), last_synced_at=now() where id=f.id; return 0; end if;
 select * into l from listings where id=f.listing_id; buf := make_interval(mins => l.cleaning_buffer_min);
 delete from blocks where feed_id=f.id;
 for e in select * from jsonb_array_elements(p_events) loop
   if (e->>'allday')::boolean then
     s := ((e->>'start')::date + l.ext_checkin) at time zone l.timezone - buf;
     t := ((e->>'end')::date + l.ext_checkout) at time zone l.timezone + buf;
   else s := (e->>'start')::timestamptz - buf; t := (e->>'end')::timestamptz + buf; end if;
   if t > now() and t > s and s < now() + interval '400 days' then
     insert into blocks(listing_id,start_at,end_at,reason,feed_id,external_uid) values (l.id,s,t,'synced',f.id,f.id||':'||coalesce(e->>'uid',md5(e::text))||':'||n)
     on conflict (listing_id, external_uid) do nothing;
     n := n+1;
   end if;
 end loop;
 update calendar_feeds set last_synced_at=now(), last_error=null, events=n where id=f.id;
 return n;
end $function$
;

CREATE OR REPLACE FUNCTION public.release_coupon_on_expire()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
 if new.coupon_code is not null then
   if new.status='expired' and old.status='pending_payment' then update coupons set uses=greatest(uses-1,0) where code=new.coupon_code;
   elsif old.status='expired' and new.status='confirmed' then update coupons set uses=uses+1 where code=new.coupon_code; end if;
 end if;
 return new; end $function$
;

CREATE OR REPLACE FUNCTION public.export_ical(p_listing uuid, p_token text)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare l listings; r record; out text; d date; begin
 select * into l from listings where id=p_listing and ical_token=p_token; if l.id is null then return null; end if;
 out := E'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//SkipNight//Calendar//EN\r\nCALSCALE:GREGORIAN\r\n';
 for d in
   select distinct x::date from (
     select b.start_at, coalesce(b.occupied_until,b.end_at) e from bookings b where b.listing_id=l.id and b.status in ('requested','pending_payment','confirmed','checked_in') and coalesce(b.occupied_until,b.end_at)>now()
     union all select k.start_at,k.end_at from blocks k where k.listing_id=l.id and k.reason in ('host','maintenance') and k.end_at>now()
   ) z, lateral (
     -- night of day D is touched if the stay runs past D's check-in, or starts before D's checkout (→ night D-1)
     select g::date as x from generate_series((z.start_at at time zone l.timezone)::date - 1, (z.e at time zone l.timezone)::date, interval '1 day') g
     where z.e > ((g::date + l.ext_checkin) at time zone l.timezone) and z.start_at < (((g::date+1) + l.ext_checkout) at time zone l.timezone)
   ) n
 loop
   out := out || 'BEGIN:VEVENT'||E'\r\n'||'UID:'||l.id||'-'||to_char(d,'YYYYMMDD')||'@skipnight'||E'\r\n'||'DTSTAMP:'||to_char(now() at time zone 'UTC','YYYYMMDD"T"HH24MISS"Z"')||E'\r\n'
     ||'DTSTART;VALUE=DATE:'||to_char(d,'YYYYMMDD')||E'\r\n'||'DTEND;VALUE=DATE:'||to_char(d+1,'YYYYMMDD')||E'\r\n'||'SUMMARY:Not available (SkipNight)'||E'\r\n'||'END:VEVENT'||E'\r\n';
 end loop;
 return out || 'END:VCALENDAR'||E'\r\n';
end $function$
;

CREATE OR REPLACE FUNCTION public.new_conf_code()
 RETURNS text
 LANGUAGE sql
 SET search_path TO 'public'
AS $function$
 select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 1+floor(random()*32)::int, 1), '') from generate_series(1,10) $function$
;

CREATE OR REPLACE FUNCTION public.admin_overview()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); begin
 return jsonb_build_object(
  'ids_pending',(select count(*) from profiles where id_status='pending'),
  'homes_pending',(select count(*) from listings where status='in_review' and not is_sample),
  'refunds_pending',(select count(*) from payments where kind='refund' and status='pending'),
  'tickets_open',(select count(*) from tickets where status='open'),
  'tickets_late',(select count(*) from tickets where status='open' and sla_due<now()),
  'bookings_today',(select count(*) from bookings where status in ('confirmed','checked_in','completed') and (start_at at time zone 'Asia/Kolkata')::date=(now() at time zone 'Asia/Kolkata')::date),
  'gmv_30d',(select coalesce(sum(total_paise),0) from bookings where status in ('confirmed','checked_in','completed') and created_at>now()-interval '30 days'),
  'revenue_30d',(select coalesce(sum(service_fee_paise+commission_paise-discount_paise-credit_used_paise),0) from bookings where status in ('confirmed','checked_in','completed') and created_at>now()-interval '30 days'),
  'payouts_due',(select coalesce(sum(amount_paise),0) from payouts where status<>'paid'),
  'users',(select count(*) from profiles), 'homes_live',(select count(*) from listings where status='listed' and not is_sample));
end $function$
;

CREATE OR REPLACE FUNCTION public.open_ticket(p_category text, p_subject text, p_body text, p_booking uuid DEFAULT NULL::uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare tid uuid; pr text; due interval; b bookings; begin
 if auth.uid() is null then raise exception 'Log in first'; end if;
 if p_category not in ('refund','listing_issue','payment','safety','account','other') then raise exception 'Choose a topic'; end if;
 if length(trim(coalesce(p_body,''))) < 10 then raise exception 'Tell us a bit more (10+ characters)'; end if;
 if (select count(*) from tickets where opened_by=auth.uid() and created_at > now()-interval '1 hour') >= 5 then raise exception 'Too many requests — we are already on it'; end if;
 if p_booking is not null then select * into b from bookings where id=p_booking and (guest_id=auth.uid() or host_id=auth.uid()); if b.id is null then raise exception 'Booking not found'; end if; end if;
 pr := case when p_category='safety' then 'urgent'
            when b.id is not null and b.start_at < now()+interval '24 hours' and b.end_at > now()-interval '2 hours' then 'high'
            when p_category in ('refund','payment') then 'normal' else 'normal' end;
 due := case pr when 'urgent' then interval '15 minutes' when 'high' then interval '1 hour' else interval '24 hours' end;
 insert into tickets(opened_by,booking_id,category,priority,status,sla_due,subject) values (auth.uid(),b.id,p_category,pr,'open',now()+due,left(coalesce(nullif(trim(p_subject),''),initcap(replace(p_category,'_',' '))),80)) returning id into tid;
 insert into ticket_notes(ticket_id,author_id,body,internal) values (tid,auth.uid(),left(trim(p_body),3000),false);
 insert into notifications(user_id,kind,title,body,link) select id,'staff',case when pr='urgent' then 'URGENT safety request' else 'New support request' end, left(trim(p_body),120),'admin#support' from profiles where role in ('staff','admin');
 return tid;
end $function$
;

CREATE OR REPLACE FUNCTION public.admin_ticket_status(p_ticket uuid, p_status text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); begin
 if p_status not in ('open','pending','solved') then raise exception 'Bad status'; end if;
 update tickets set status=p_status, updated_at=now(), assignee_id=coalesce(assignee_id,me) where id=p_ticket;
 perform _audit('ticket_'||p_status,'tickets',p_ticket,'{}');
end $function$
;

CREATE OR REPLACE FUNCTION public.ticket_reply(p_ticket uuid, p_body text, p_internal boolean DEFAULT false)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare t tickets; staff boolean := is_staff(); begin
 select * into t from tickets where id=p_ticket for update;
 if t.id is null or (t.opened_by<>auth.uid() and not staff) then raise exception 'Request not found'; end if;
 if length(trim(coalesce(p_body,''))) < 2 then raise exception 'Write a reply'; end if;
 insert into ticket_notes(ticket_id,author_id,body,internal) values (t.id,auth.uid(),left(trim(p_body),3000),staff and p_internal);
 if staff and not p_internal then
   update tickets set status='pending', last_reply_at=now(), assignee_id=coalesce(assignee_id,auth.uid()), updated_at=now() where id=t.id;
   perform notify(t.opened_by,'support','SkipNight support replied',left(trim(p_body),200),'#help');
 elsif not staff then
   update tickets set status='open', last_reply_at=now(), updated_at=now(), sla_due=greatest(sla_due, now()+interval '4 hours') where id=t.id;
 end if;
end $function$
;

CREATE OR REPLACE FUNCTION public.set_ref_code()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$ begin
 if new.ref_code is null then new.ref_code := upper(substr(md5(new.id::text||clock_timestamp()::text),1,7)); end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.claim_referral(p_code text, p_source text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me profiles; r uuid; begin
 select * into me from profiles where id=auth.uid(); if me.id is null then return 'login'; end if;
 if me.signup_source is null and coalesce(trim(p_source),'')<>'' then update profiles set signup_source=left(lower(trim(p_source)),60) where id=me.id; end if;
 if me.referred_by is not null or coalesce(trim(p_code),'')='' then return 'skip'; end if;
 if me.created_at < now()-interval '7 days' or exists(select 1 from bookings where guest_id=me.id) then return 'too_late'; end if;
 select id into r from profiles where ref_code=upper(trim(p_code)) and id<>me.id; if r is null then return 'invalid'; end if;
 perform set_config('skipnight.sys_ok','1',true);
 update profiles set referred_by=r where id=me.id;
 perform set_config('skipnight.sys_ok','',true);
 return 'ok';
end $function$
;

CREATE OR REPLACE FUNCTION public.credit_balance(p_user uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select coalesce(sum(amount_paise) filter (where amount_paise<0 or expires_at is null or expires_at>now()),0)::int from credits where user_id=p_user $function$
;

CREATE OR REPLACE FUNCTION public.my_credit()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select greatest(credit_balance(auth.uid()),0) $function$
;

CREATE OR REPLACE FUNCTION public.credit_return()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ begin
 if new.status in ('expired','cancelled','declined') and old.status in ('pending_payment','requested') and new.credit_used_paise>0 then
   insert into credits(user_id,amount_paise,reason,booking_id) values (new.guest_id,new.credit_used_paise,'Returned — booking not completed',new.id);
 end if;
 if new.status='confirmed' and old.status is distinct from 'confirmed' then
   insert into points(user_id,delta,reason,booking_id)
   select p.referred_by,100,'Friend''s first booking',new.id from profiles p where p.id=new.guest_id and p.referred_by is not null
     and not exists(select 1 from points x where x.reason='Friend''s first booking' and x.booking_id in (select id from bookings where guest_id=new.guest_id));
   if found then perform notify((select referred_by from profiles where id=new.guest_id),'credit','You earned 100 SkipNight points','A friend you invited just made their first booking.','#account'); end if;
 end if;
 return new; end $function$
;

CREATE OR REPLACE FUNCTION public.delete_listing(p_listing uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
 if not exists(select 1 from listings where id=p_listing and host_id=auth.uid()) then raise exception 'Not your listing'; end if;
 if exists(select 1 from bookings where listing_id=p_listing and status in ('confirmed','checked_in','pending','held') and start_at>now()-interval '1 day') then raise exception 'This home has upcoming bookings. Cancel them first.'; end if;
 perform set_config('skipnight.sys_ok','1',true);
 if exists(select 1 from bookings where listing_id=p_listing) then
  update listings set status='deleted' where id=p_listing; return 'archived';
 end if;
 delete from listings where id=p_listing; return 'deleted';
end $function$
;

CREATE OR REPLACE FUNCTION public.admin_growth()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := _staff_or_die(); begin
 return jsonb_build_object(
  'sources',(select coalesce(jsonb_agg(x order by x->>'signups' desc),'[]') from (select jsonb_build_object('source',coalesce(signup_source,'direct'),'signups',count(*),
     'hosts',count(*) filter (where exists(select 1 from listings l where l.host_id=p.id and not l.is_sample)),
     'bookers',count(*) filter (where exists(select 1 from bookings b where b.guest_id=p.id and b.status in ('confirmed','checked_in','completed')))) x
     from profiles p group by coalesce(signup_source,'direct')) s),
  'referrers',(select coalesce(jsonb_agg(x),'[]') from (select jsonb_build_object('name',coalesce(r.full_name,r.email),'invited',count(p.id)) x from profiles p join profiles r on r.id=p.referred_by group by r.id order by count(p.id) desc limit 20) s),
  'coupons',(select coalesce(jsonb_agg(to_jsonb(c) order by c.created_at desc),'[]') from coupons c));
end $function$
;

CREATE OR REPLACE FUNCTION public.slot_blocked(p_listing uuid, p_start timestamp with time zone, p_end timestamp with time zone)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select exists(select 1 from blocks k where k.listing_id=p_listing and tstzrange(k.start_at,k.end_at) && tstzrange(p_start,p_end)
   and not (k.reason='synced' and exists(select 1 from block_openings o where o.listing_id=p_listing and o.start_at<=p_start and o.end_at>=p_end))) $function$
;

CREATE OR REPLACE FUNCTION public.booking_host_pay(p_booking uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select jsonb_build_object('upi',h.upi_id,'name',coalesce(nullif(h.account_holder,''),nullif(p.preferred_name,''),p.full_name),'due',b.due_at_property_paise,'currency',b.currency,
  'phone',case when b.start_at <= now()+interval '24 hours' then p.phone end,'phone_from',b.start_at - interval '24 hours')
 from bookings b join profiles p on p.id=b.host_id left join host_profiles h on h.user_id=b.host_id
 where b.id=p_booking and (b.guest_id=auth.uid() or is_staff()) and b.status in ('confirmed','checked_in') $function$
;

CREATE OR REPLACE FUNCTION public.loyalty_on_complete()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
 if new.status='completed' and old.status is distinct from 'completed' and not exists(select 1 from points where booking_id=new.id and reason='Completed stay') then
  insert into points(user_id,delta,reason,booking_id) values(new.guest_id,50,'Completed stay',new.id);
 end if;
 if new.status in ('expired','cancelled','declined') and old.status in ('pending_payment','requested','confirmed') then
  insert into points(user_id,delta,reason,booking_id) select user_id,-delta,'Points returned',booking_id from points where booking_id=new.id and reason='Used for a free hour'
   and not exists(select 1 from points where booking_id=new.id and reason='Points returned');
 end if;
 return new; end $function$
;

CREATE OR REPLACE FUNCTION public.public_wishlist(p_code text)
 RETURNS TABLE(listing_id uuid, owner_name text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select w.listing_id, coalesce(nullif(p.preferred_name,''),nullif(split_part(p.full_name,' ',1),''),'A friend')
 from profiles p join wishlists w on w.user_id=p.id join listings l on l.id=w.listing_id and l.status='listed'
 where p.ref_code=upper(trim(p_code)) and p.wishlist_public $function$
;

CREATE OR REPLACE FUNCTION public.host_stats_for(p_host uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select jsonb_build_object(
  'stays',(select count(*) from bookings where host_id=p_host and (status='completed' or (status in ('confirmed','checked_in') and end_at<now()))),
  'rating',(select round(avg(r.rating)::numeric,2) from reviews r join listings l on l.id=r.listing_id where l.host_id=p_host and r.target='listing' and r.published_at is not null and not r.hidden),
  'reviews',(select count(*) from reviews r join listings l on l.id=r.listing_id where l.host_id=p_host and r.target='listing' and r.published_at is not null and not r.hidden),
  'cancel_rate',(select coalesce(round(100.0*count(*) filter (where hc)/nullif(count(*),0),1),0) from (select exists(select 1 from payments p where p.booking_id=b.id and p.reason='Host cancelled') hc from bookings b where b.host_id=p_host and b.status in ('confirmed','checked_in','completed','cancelled') and b.created_at>now()-interval '365 days') x),
  'response_rate',(select coalesce(round(100.0*count(*) filter (where responded)/nullif(count(*),0)),100) from (
      select exists(select 1 from messages m2 where m2.thread_id=t.id and m2.sender_id=t.host_id and m2.created_at>m.created_at and m2.created_at<m.created_at+interval '24 hours') responded
      from threads t join lateral (select created_at from messages m where m.thread_id=t.id and m.sender_id=t.guest_id order by created_at limit 1) m on true
      where t.host_id=p_host and m.created_at>now()-interval '90 days' and m.created_at<now()-interval '24 hours') y),
  'reply_minutes',(select round(avg(extract(epoch from (r.created_at-g.created_at))/60)) from threads t
      join lateral (select created_at from messages m where m.thread_id=t.id and m.sender_id=t.guest_id order by created_at limit 1) g on true
      join lateral (select created_at from messages m where m.thread_id=t.id and m.sender_id=t.host_id and m.created_at>g.created_at order by created_at limit 1) r on true
      where t.host_id=p_host and g.created_at>now()-interval '90 days'),
  'earnings',(select coalesce(jsonb_agg(jsonb_build_object('month',m,'amount',a) order by m),'[]') from (select to_char(date_trunc('month',end_at at time zone 'Asia/Kolkata'),'YYYY-MM') m, sum(slot_price_paise+addons_paise-commission_paise) a from bookings where host_id=p_host and status in ('confirmed','checked_in','completed') and end_at>now()-interval '12 months' group by 1) e)
 ) $function$
;

CREATE OR REPLACE FUNCTION public.my_host_stats()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select host_stats_for(auth.uid()) $function$
;

CREATE OR REPLACE FUNCTION public.search_available(p_date date, p_hours integer, p_time text DEFAULT NULL::text)
 RETURNS TABLE(listing_id uuid, first_start timestamp with time zone, slots integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select l.id, min(s.start_at), count(*)::int
 from listings l cross join lateral available_starts(l.id,p_date,p_hours) s
 where l.status='listed' and p_hours in (3,6,12)
   and (p_time is null or to_char(s.start_at at time zone coalesce(l.timezone,'Asia/Kolkata'),'HH24:MI')=p_time)
 group by l.id $function$
;

CREATE OR REPLACE FUNCTION public.my_listing_private(p_ids uuid[])
 RETURNS TABLE(id uuid, address text, lat double precision, lng double precision, ical_import_url text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select l.id,l.address,l.lat,l.lng,l.ical_import_url from listings l where l.id=any(p_ids) and (l.host_id=auth.uid() or is_staff()) $function$
;

CREATE OR REPLACE FUNCTION public.approx_location(p_listing uuid)
 RETURNS TABLE(lat double precision, lng double precision)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select round(l.lat::numeric,2)::float8+0.003, round(l.lng::numeric,2)::float8-0.003 from listings l where l.id=p_listing and l.status='listed' and l.lat is not null $function$
;

CREATE OR REPLACE FUNCTION public.create_booking_v2(p_listing uuid, p_start timestamp with time zone, p_hours integer, p_guests integer, p_addons uuid[] DEFAULT '{}'::uuid[], p_nonref boolean DEFAULT false, p_names text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare bid uuid; pct int; b bookings; fee_pct numeric; comm_pct numeric; up_pct numeric; slot int; begin
 bid := create_booking(p_listing,p_start,p_hours,p_guests,p_addons);
 select nonref_discount_pct into pct from listings where id=p_listing;
 if p_nonref and pct>0 then
   select * into b from bookings where id=bid;
   select (value#>>'{}')::numeric into fee_pct from settings where key='service_fee_pct';
   select (value#>>'{}')::numeric into comm_pct from settings where key='commission_pct';
   select (value#>>'{}')::numeric into up_pct from settings where key='upsell_commission_pct';
   slot := round(b.slot_price_paise*(1-pct/100.0));
   update bookings set non_refundable=true, slot_price_paise=slot, service_fee_paise=round(slot*fee_pct/100),
     commission_paise=round(slot*comm_pct/100 + b.addons_paise*up_pct/100), total_paise=slot+b.addons_paise+round(slot*fee_pct/100) where id=bid;
 end if;
 if p_names is not null then update bookings set traveler_names=left(trim(p_names),300) where id=bid; end if;
 return bid;
end $function$
;

CREATE OR REPLACE FUNCTION public.bookings_money()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
 new.due_at_property_paise := new.slot_price_paise + new.addons_paise - new.commission_paise;
 new.upfront_paise := greatest(new.total_paise - new.due_at_property_paise, 0);
 return new; end $function$
;

CREATE OR REPLACE FUNCTION public.refresh_listing_scores()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare n int; begin
 with base as (
  select l.id, l.city, l.max_guests, l.top_host, coalesce(l.rating_avg,0)::numeric ra, l.review_count rc, coalesce(l.submitted_at,l.created_at) born, l.host_id,
   (select price_paise from slot_prices sp where sp.listing_id=l.id and sp.hours=6)::numeric p6
  from listings l where l.status='listed'),
 med as (select b.id, (select percentile_cont(0.5) within group (order by c.p6) from base c where c.city=b.city and c.p6 is not null and abs(c.max_guests-b.max_guests)<=2)::numeric m,
   (select count(*) from base c where c.city=b.city and c.p6 is not null and abs(c.max_guests-b.max_guests)<=2) cnt from base b),
 hs as (select distinct host_id, host_stats_for(host_id) s from base),
 sc as (select b.id,
   round((15*greatest(0,least(1,((b.ra*b.rc+4.5*3)/(b.rc+3)-3.5)/1.5)) + 7*least(1,ln(1+b.rc)/ln(21)) + case when b.top_host then 3 else 0 end)::numeric,2) exp,
   round((15*case when coalesce((h.s->>'stays')::int,0)=0 and coalesce((h.s->>'reviews')::int,0)=0 then 0.7 else 0.5*coalesce((h.s->>'response_rate')::numeric,100)/100+0.5*(1-least(1,coalesce((h.s->>'cancel_rate')::numeric,0)/10)) end)::numeric,2) rel,
   round((10*case when m.cnt<3 or b.p6 is null or m.m is null or m.m=0 then 0.5 else greatest(0,least(1,0.5+(m.m-b.p6)/m.m)) end)::numeric,2) val,
   round((10*case when now()-b.born<=interval '30 days' then 1 when now()-b.born>=interval '60 days' then 0 else 1-extract(epoch from (now()-b.born-interval '30 days'))/extract(epoch from interval '30 days') end)::numeric,2) fre
  from base b join med m on m.id=b.id left join hs h on h.host_id=b.host_id)
 insert into listing_scores(listing_id,static_score,parts,updated_at)
  select id, exp+rel+val+fre, jsonb_build_object('experience',exp,'reliability',rel,'value',val,'freshness',fre), now() from sc
 on conflict (listing_id) do update set static_score=excluded.static_score, parts=excluded.parts, updated_at=now();
 get diagnostics n=row_count;
 delete from listing_scores s where not exists(select 1 from listings l where l.id=s.listing_id and l.status='listed');
 return n; end $function$
;

CREATE OR REPLACE FUNCTION public.check_coupon(p_code text, p_total integer, p_hour_price integer DEFAULT NULL::integer)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select coupon_discount(p_code, auth.uid(), p_total, p_hour_price) $function$
;

CREATE OR REPLACE FUNCTION public.booking_guest_contact(p_booking uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select jsonb_build_object('name',coalesce(nullif(p.preferred_name,''),p.full_name),'phone',case when b.start_at <= now()+interval '24 hours' then p.phone end,'phone_from',b.start_at - interval '24 hours')
 from bookings b join profiles p on p.id=b.guest_id
 where b.id=p_booking and (b.host_id=auth.uid() or is_staff()) and b.status in ('confirmed','checked_in') $function$
;

CREATE OR REPLACE FUNCTION public.check_coupon2(p_code text, p_total integer, p_hour_price integer, p_listing uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare c coupons; need int; fho boolean;
begin
 select coalesce(first_hour_offer,false) into fho from listings where id=p_listing;
 if upper(trim(p_code))='POINTS' then
  select (value#>>'{}')::int into need from settings where key='points_free_hour';
  if (select coalesce(sum(delta),0) from points where user_id=auth.uid()) < need then return jsonb_build_object('amount',0,'error','You need '||need||' points for a free hour.'); end if;
  if fho then return jsonb_build_object('amount',0,'error','Your first hour is already free here. Save your points for another home.'); end if;
  return jsonb_build_object('amount',least(p_hour_price,50000),'hour',true,'platform',true);
 end if;
 select * into c from coupons where code=upper(trim(p_code));
 if c.code is null then return null; end if;
 if c.hour_off and fho then return jsonb_build_object('amount',0,'hour',true,'error','Your first hour is already free at this home, so this code isn''t needed. Keep it for another home.'); end if;
 return jsonb_build_object('amount',coupon_discount(p_code, auth.uid(), p_total, p_hour_price),'hour',coalesce(c.hour_off,false),'platform',true);
end $function$
;

CREATE OR REPLACE FUNCTION public.refresh_top_hosts()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare h uuid; s jsonb; ok boolean; begin perform set_config('skipnight.sys_ok','1',true);
 for h in select distinct host_id from listings where status='listed' and not is_sample loop
   s := host_stats_for(h);
   ok := (s->>'stays')::int>=5 and coalesce((s->>'rating')::numeric,0)>=4.8 and (s->>'response_rate')::numeric>=90 and (s->>'cancel_rate')::numeric<1;
   update listings set top_host=ok where host_id=h and top_host is distinct from ok;
 end loop; end $function$
;

CREATE OR REPLACE FUNCTION public.protect_host_profile()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not public.is_staff() and current_setting('role',true) in ('authenticated','anon') then
    if tg_op='INSERT' then new.kyc_status := 'pending';
    elsif new.kyc_status is distinct from old.kyc_status and new.kyc_status <> 'pending' then new.kyc_status := old.kyc_status; end if;
  end if;
  return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.protect_profile()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not public.is_staff() and current_setting('role',true) in ('authenticated','anon') then
    new.role := old.role;
    new.id_status := case when new.id_status = 'pending' and old.id_status in ('none','rejected') then 'pending' else old.id_status end;
    new.banned := old.banned;
    new.ref_code := old.ref_code;
    new.id_verified_by := old.id_verified_by;
    -- once an ID is verified, the legal name comes from the document
    if old.id_status='verified' then new.full_name := old.full_name; end if;
    if coalesce(current_setting('skipnight.email_ok',true),'') <> '1' then new.email_verified := old.email_verified; end if;
    if coalesce(current_setting('skipnight.sys_ok',true),'') <> '1' then new.referred_by := old.referred_by; end if;
  end if;
  new.updated_at := now();
  return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.submit_listing(p_listing uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare l listings; miss text[] := '{}'; idok boolean; begin perform set_config('skipnight.sys_ok','1',true);
 select * into l from listings where id=p_listing and host_id=auth.uid();
 if l.id is null then raise exception 'Home not found'; end if;
 if l.status not in ('draft','rejected') then raise exception 'This home is already submitted'; end if;
 if length(coalesce(l.title,''))<8 then miss:=array_append(miss,'a title (8+ characters)'::text); end if;
 if length(coalesce(l.description,''))<50 then miss:=array_append(miss,'a description (50+ characters)'::text); end if;
 if coalesce(l.address,'')='' then miss:=array_append(miss,'the full address'::text); end if;
 if l.lat is null then miss:=array_append(miss,'the map pin'::text); end if;
 if coalesce(array_length(l.photos,1),0)<5 then miss:=array_append(miss,'at least 5 photos'::text); end if;
 if (select count(*) from slot_prices where listing_id=l.id)<3 then miss:=array_append(miss,'prices for 3, 6 and 12 hours'::text); end if;
 if l.safety = '{}'::jsonb then miss:=array_append(miss,'safety details'::text); end if;
 if not exists(select 1 from profiles where id=auth.uid() and id_status in ('pending','verified')) then miss:=array_append(miss,'your ID verification (Profile → Verify your ID)'::text); end if;
 if array_length(miss,1)>0 then raise exception 'Still needed: %', array_to_string(miss,', '); end if;
 select id_status='verified' into idok from profiles where id=auth.uid();
 -- verified hosts go live at once; otherwise the home goes live the moment their ID is verified
 update listings set status=case when idok then 'listed' else 'in_review' end, submitted_at=now(), review_note=null where id=l.id;
 insert into notifications(user_id,kind,title,body,link) select id,'staff',case when idok then 'New home is live' else 'New home waiting on host ID' end,l.title||' · '||l.city,'admin#homes' from profiles where role in ('staff','admin');
end $function$
;

CREATE OR REPLACE FUNCTION public.list_homes_when_id_verified()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
 if new.id_status='verified' and old.id_status is distinct from 'verified' then
   perform set_config('skipnight.sys_ok','1',true);
   update listings set status='listed' where host_id=new.id and status='in_review';
 end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.price_quote(p_listing uuid, p_date date)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select jsonb_object_agg(h, slot_price(l.id, ((p_date + time '12:00') at time zone l.timezone), h))
 from listings l, unnest(array[3,6,12]) h where l.id=p_listing and l.status='listed' $function$
;

CREATE OR REPLACE FUNCTION public.alert_jobs()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare ne int; top text; nf int;
begin
 select count(*), max(message) into ne, top from app_errors where not alerted;
 select count(*) into nf from payments where status in ('failed','error') and created_at > now()-interval '10 minutes';
 if ne>0 then
  insert into notifications(user_id,kind,title,body,link) select id,'staff','⚠️ '||ne||' new error(s) on SkipNight',coalesce(top,''),'admin#' from profiles where role in ('staff','admin');
  update app_errors set alerted=true where not alerted;
 end if;
 if nf>0 then
  insert into notifications(user_id,kind,title,body,link) select id,'staff','⚠️ '||nf||' failed payment(s) in the last 10 minutes','Check Cashfree dashboard and the bookings list.','admin#' from profiles where role in ('staff','admin');
 end if;
 delete from app_errors where at < now()-interval '30 days';
end $function$
;

CREATE OR REPLACE FUNCTION public.public_locations()
 RETURNS TABLE(id uuid, lat numeric, lng numeric)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 select l.id, round(l.lat::numeric,2), round(l.lng::numeric,2) from listings l where l.status='listed' and l.lat is not null $function$
;

CREATE OR REPLACE FUNCTION public.set_booking_note(p_booking uuid, p_note text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 update bookings set guest_note=left(nullif(trim(p_note),''),500) where id=p_booking and guest_id=auth.uid() $function$
;

CREATE OR REPLACE FUNCTION public.public_discounts()
 RETURNS TABLE(listing_id uuid, pct integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select d.listing_id, min(d.adjust_pct)::int from day_prices d join listings l on l.id=d.listing_id where l.status='listed' and d.day between current_date and current_date+6 and d.adjust_pct<0 group by d.listing_id $function$
;

CREATE OR REPLACE FUNCTION public.set_guest_name()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin if coalesce(new.guest_name,'')='' then select split_part(coalesce(nullif(p.preferred_name,''),nullif(p.full_name,''),'Guest'),' ',1) into new.guest_name from profiles p where p.id=new.guest_id; end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.claim_notifications(p_limit integer DEFAULT 40)
 RETURNS TABLE(id uuid, title text, body text, link text, email text, phone text, want_email boolean, want_whatsapp boolean)
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
 with c as (
   select n.id from notifications n
   where (n.email_status='queued' or n.wa_status='queued') and n.created_at > now() - interval '1 day'
   order by n.created_at limit p_limit for update skip locked)
 update notifications n set email_status='sending', wa_status='sending' from c, profiles p
 where n.id=c.id and p.id=n.user_id
 returning n.id, n.title, n.body, n.link, p.email, p.phone,
   (n.kind='booking' and (n.title like 'You''re booked:%' or n.title like 'New booking:%')) as want_email,
   false as want_whatsapp $function$
;

CREATE OR REPLACE FUNCTION public.sync_email_confirmed()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin if new.email_confirmed_at is not null and old.email_confirmed_at is null then perform set_config('skipnight.email_ok','1',true); update public.profiles set email_verified=true where id=new.id; end if; return new; end $function$
;

CREATE OR REPLACE FUNCTION public.my_payout()
 RETURNS TABLE(holder text, ref text, ifsc text, upi text, pan_last4 text, status text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select account_holder, payout_ref, bank_ifsc, upi_id, pan_last4, kyc_status from host_profiles where user_id=auth.uid() $function$
;

CREATE OR REPLACE FUNCTION public.create_booking_v3(p_listing uuid, p_start timestamp with time zone, p_hours integer, p_guests integer, p_addons uuid[] DEFAULT '{}'::uuid[], p_nonref boolean DEFAULT false, p_coupon text DEFAULT NULL::text, p_use_credit boolean DEFAULT false)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare bid uuid; b bookings; d int := 0; dh int := 0; cr int := 0; me profiles; welcome int; hr boolean; fho boolean; hp int; v_code text := upper(trim(coalesce(p_coupon,'')));
begin
 select * into me from profiles where id=auth.uid() for update;
 if v_code<>'' then perform 1 from coupons c0 where c0.code=v_code for update; end if;
 bid := create_booking_v2(p_listing,p_start,p_hours,p_guests,p_addons,p_nonref,null);
 select * into b from bookings where id=bid;
 select coalesce(first_hour_offer,false) into fho from listings where id=p_listing;
 hp := least(round(b.slot_price_paise::numeric/b.hours)::int, 50000);
 if fho then
  -- host gives the first hour free automatically; no code can stack on it
  dh := least(hp, b.due_at_property_paise);
  if v_code in ('POINTS') or exists(select 1 from coupons c1 where c1.code=v_code and c1.hour_off) then v_code := ''; end if;
 end if;
 if v_code='POINTS' then
  if (select coalesce(sum(delta),0) from points where user_id=me.id) < (select (value#>>'{}')::int from settings where key='points_free_hour') then raise exception 'Not enough points'; end if;
  d := least(hp, b.upfront_paise-100); dh := dh + least(hp-d, b.due_at_property_paise-dh);
  insert into points(user_id,delta,reason,booking_id) select me.id, -(value#>>'{}')::int, 'Used for a free hour', bid from settings where key='points_free_hour';
 elsif v_code<>'' then
  select coalesce(hour_off,false) into hr from coupons c2 where c2.code=v_code;
  if hr then
   d := least(coupon_discount(v_code, me.id, b.total_paise, hp), b.upfront_paise-100);
   dh := dh + least(greatest(coupon_discount(v_code, me.id, b.total_paise, hp)-d,0), b.due_at_property_paise-dh);
  else
   d := least(coupon_discount(v_code, me.id, b.total_paise, hp), b.upfront_paise-100);
  end if;
  update bookings set coupon_code=v_code where id=bid;
  update coupons set uses=uses+1 where coupons.code=v_code;
 elsif me.referred_by is not null and not exists(select 1 from bookings where guest_id=me.id and id<>bid and status in ('confirmed','checked_in','completed')) then
  select (value#>>'{}')::int into welcome from settings where key='referee_discount_paise';
  d := least(coalesce(welcome,0), b.upfront_paise-100);
 end if;
 d := greatest(d,0); dh := greatest(dh,0);
 if p_use_credit then cr := least(greatest(credit_balance(me.id),0), b.upfront_paise-d-100); end if;
 if d>0 or cr>0 or dh>0 then
  update bookings set discount_paise=d+dh, credit_used_paise=cr, total_paise=total_paise-d-cr-dh, due_at_property_paise=due_at_property_paise-dh where id=bid;
  if cr>0 then insert into credits(user_id,amount_paise,reason,booking_id,expires_at) values (me.id,-cr,'Used on booking',bid,null); end if;
 end if;
 return bid;
end $function$
;

CREATE OR REPLACE FUNCTION public.coupon_discount(p_code text, p_user uuid, p_total integer, p_hour_price integer DEFAULT NULL::integer)
 RETURNS integer
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare c coupons; used int; d int; begin
 select * into c from coupons where code=upper(trim(p_code)) and active;
 if c.code is null then raise exception 'That code doesn''t exist'; end if;
 if c.valid_from>now() or (c.valid_to is not null and c.valid_to<now()) then raise exception 'That code has expired'; end if;
 if c.max_uses is not null and c.uses>=c.max_uses then raise exception 'That code has been fully used'; end if;
 select count(*) into used from bookings where guest_id=p_user and coupon_code=c.code and status in ('pending_payment','requested','confirmed','checked_in','completed','no_show');
 if used>=c.per_user then raise exception 'You''ve already used this code'; end if;
 if c.first_booking_only and exists(select 1 from bookings where guest_id=p_user and status in ('confirmed','checked_in','completed')) then raise exception 'This code is for your first booking'; end if;
 if p_total < c.min_total_paise then raise exception 'Spend at least ₹% to use this code', c.min_total_paise/100; end if;
 if c.hour_off then d := least(coalesce(p_hour_price, c.max_off_paise, 0), 50000);
 else d := coalesce(c.flat_off_paise, round(p_total*c.pct_off/100.0)::int); end if;
 if c.max_off_paise is not null then d := least(d,c.max_off_paise); end if;
 return greatest(least(d, p_total-100),0);
end $function$
;

alter table public.listings enable row level security; create policy "host edits homes" on public.listings for UPDATE using (((host_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)));

alter table public.listings enable row level security; create policy "host manages homes" on public.listings for INSERT with check ((host_id = ( SELECT auth.uid() AS uid)));

alter table public.listings enable row level security; create policy "public listed homes" on public.listings for SELECT using (((status = 'listed'::text) OR (host_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)));

alter table public.listing_arrival enable row level security; create policy "arrival read" on public.listing_arrival for SELECT using (((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = listing_arrival.listing_id) AND ((l.host_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff))))) OR (EXISTS ( SELECT 1
   FROM bookings b
  WHERE ((b.listing_id = listing_arrival.listing_id) AND (b.guest_id = ( SELECT auth.uid() AS uid)) AND (b.status = ANY (ARRAY['confirmed'::text, 'checked_in'::text])) AND (b.start_at < (now() + '24:00:00'::interval)) AND (b.end_at > (now() - '02:00:00'::interval)))))));

alter table public.listing_arrival enable row level security; create policy "arrival write" on public.listing_arrival for ALL using ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = listing_arrival.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = listing_arrival.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid))))));

alter table public.calendar_feeds enable row level security; create policy "host feeds" on public.calendar_feeds for ALL using ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = calendar_feeds.listing_id) AND ((l.host_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)))))) with check ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = calendar_feeds.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid))))));

alter table public.newsletter enable row level security; create policy "nl_insert" on public.newsletter for INSERT with check (true);

alter table public.newsletter enable row level security; create policy "nl_staff" on public.newsletter for SELECT using (( SELECT is_staff() AS is_staff));

alter table public.points enable row level security; create policy "pts_own" on public.points for SELECT using (((user_id = auth.uid()) OR is_staff()));

alter table public.listing_scores enable row level security; create policy "ls_read" on public.listing_scores for SELECT using (true);

alter table public.credits enable row level security; create policy "own credits" on public.credits for SELECT using (((user_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)));

alter table public.day_prices enable row level security; create policy "dp_host" on public.day_prices for ALL using ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = day_prices.listing_id) AND (l.host_id = auth.uid()))))) with check ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = day_prices.listing_id) AND (l.host_id = auth.uid())))));

alter table public.day_prices enable row level security; create policy "dp_read" on public.day_prices for SELECT using (true);

alter table public.coupons enable row level security; create policy "staff coupons" on public.coupons for ALL using (( SELECT is_staff() AS is_staff)) with check (( SELECT is_staff() AS is_staff));

alter table public.block_openings enable row level security; create policy "openings_host_all" on public.block_openings for ALL using (((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = block_openings.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT is_staff() AS is_staff))) with check (((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = block_openings.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT is_staff() AS is_staff)));

alter table public.profiles enable row level security; create policy "edit own profile" on public.profiles for UPDATE using ((id = ( SELECT auth.uid() AS uid)));

alter table public.profiles enable row level security; create policy "own profile" on public.profiles for SELECT using (((id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)));

alter table public.blocks enable row level security; create policy "host blocks delete" on public.blocks for DELETE using (((reason = ANY (ARRAY['host'::text, 'maintenance'::text])) AND (feed_id IS NULL) AND (EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = blocks.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid)))))));

alter table public.blocks enable row level security; create policy "host blocks insert" on public.blocks for INSERT with check (((reason = ANY (ARRAY['host'::text, 'maintenance'::text])) AND (feed_id IS NULL) AND (EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = blocks.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid)))))));

alter table public.blocks enable row level security; create policy "see blocks" on public.blocks for SELECT using (true);

alter table public.slot_prices enable row level security; create policy "host prices" on public.slot_prices for ALL using ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = slot_prices.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = slot_prices.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid))))));

alter table public.slot_prices enable row level security; create policy "read prices" on public.slot_prices for SELECT using (true);

alter table public.addon_items enable row level security; create policy "host addons" on public.addon_items for ALL using ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = addon_items.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM listings l
  WHERE ((l.id = addon_items.listing_id) AND (l.host_id = ( SELECT auth.uid() AS uid))))));

alter table public.addon_items enable row level security; create policy "read addons" on public.addon_items for SELECT using (true);

alter table public.host_profiles enable row level security; create policy "own host profile" on public.host_profiles for ALL using (((user_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)));

alter table public.blog_posts enable row level security; create policy "read published" on public.blog_posts for SELECT using ((published OR ( SELECT is_staff() AS is_staff)));

alter table public.blog_posts enable row level security; create policy "staff write" on public.blog_posts for ALL using (( SELECT is_staff() AS is_staff)) with check (( SELECT is_staff() AS is_staff));

alter table public.app_errors enable row level security; create policy "ae_staff" on public.app_errors for SELECT using (is_staff());

alter table public.bookings enable row level security; create policy "see own bookings" on public.bookings for SELECT using (((guest_id = ( SELECT auth.uid() AS uid)) OR (host_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)));

alter table public.booking_addons enable row level security; create policy "see own booking addons" on public.booking_addons for SELECT using ((EXISTS ( SELECT 1
   FROM bookings b
  WHERE ((b.id = booking_addons.booking_id) AND ((b.guest_id = ( SELECT auth.uid() AS uid)) OR (b.host_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff))))));

alter table public.payouts enable row level security; create policy "own payouts" on public.payouts for SELECT using (((host_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)));

alter table public.reviews enable row level security; create policy "read reviews" on public.reviews for SELECT using (((author_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff) OR ((published_at IS NOT NULL) AND (NOT hidden) AND ((target = 'listing'::text) OR (EXISTS ( SELECT 1
   FROM listings l
  WHERE (l.host_id = ( SELECT auth.uid() AS uid))))))));

alter table public.wishlists enable row level security; create policy "own wishlist" on public.wishlists for ALL using ((user_id = ( SELECT auth.uid() AS uid))) with check ((user_id = ( SELECT auth.uid() AS uid)));

alter table public.ticket_notes enable row level security; create policy "own ticket replies" on public.ticket_notes for SELECT using (((NOT internal) AND (EXISTS ( SELECT 1
   FROM tickets t
  WHERE ((t.id = ticket_notes.ticket_id) AND (t.opened_by = ( SELECT auth.uid() AS uid)))))));

alter table public.ticket_notes enable row level security; create policy "staff notes" on public.ticket_notes for ALL using (( SELECT is_staff() AS is_staff));

alter table public.audit_log enable row level security; create policy "staff audit" on public.audit_log for SELECT using (( SELECT is_staff() AS is_staff));

alter table public.settings enable row level security; create policy "admin settings" on public.settings for UPDATE using ((EXISTS ( SELECT 1
   FROM profiles
  WHERE ((profiles.id = ( SELECT auth.uid() AS uid)) AND (profiles.role = 'admin'::text)))));

alter table public.settings enable row level security; create policy "read settings" on public.settings for SELECT using (true);

alter table public.threads enable row level security; create policy "thread members" on public.threads for SELECT using (((guest_id = ( SELECT auth.uid() AS uid)) OR (host_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)));

alter table public.tickets enable row level security; create policy "own tickets" on public.tickets for SELECT using (((opened_by = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff)));

alter table public.tickets enable row level security; create policy "staff tickets" on public.tickets for UPDATE using (( SELECT is_staff() AS is_staff));

alter table public.payments enable row level security; create policy "staff payments" on public.payments for SELECT using ((( SELECT is_staff() AS is_staff) OR (EXISTS ( SELECT 1
   FROM bookings b
  WHERE ((b.id = payments.booking_id) AND (b.guest_id = ( SELECT auth.uid() AS uid)))))));

alter table public.messages enable row level security; create policy "send message" on public.messages for INSERT with check (((sender_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM threads t
  WHERE ((t.id = messages.thread_id) AND ((t.guest_id = ( SELECT auth.uid() AS uid)) OR (t.host_id = ( SELECT auth.uid() AS uid))))))));

alter table public.messages enable row level security; create policy "thread messages" on public.messages for SELECT using ((EXISTS ( SELECT 1
   FROM threads t
  WHERE ((t.id = messages.thread_id) AND ((t.guest_id = ( SELECT auth.uid() AS uid)) OR (t.host_id = ( SELECT auth.uid() AS uid)) OR ( SELECT is_staff() AS is_staff))))));

alter table public.notifications enable row level security; create policy "own notifications" on public.notifications for SELECT using ((user_id = ( SELECT auth.uid() AS uid)));

alter table public.notifications enable row level security; create policy "read own notifications" on public.notifications for UPDATE using ((user_id = ( SELECT auth.uid() AS uid))) with check ((user_id = ( SELECT auth.uid() AS uid)));

CREATE TRIGGER profiles_protect BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION protect_profile();

CREATE TRIGGER listings_touch BEFORE UPDATE ON public.listings FOR EACH ROW EXECUTE FUNCTION touch();

CREATE TRIGGER bookings_touch BEFORE UPDATE ON public.bookings FOR EACH ROW EXECUTE FUNCTION touch();

CREATE TRIGGER tickets_touch BEFORE UPDATE ON public.tickets FOR EACH ROW EXECUTE FUNCTION touch();

CREATE TRIGGER payouts_touch BEFORE UPDATE ON public.payouts FOR EACH ROW EXECUTE FUNCTION touch();

CREATE TRIGGER bookings_guest_name BEFORE INSERT ON public.bookings FOR EACH ROW EXECUTE FUNCTION fill_guest_name();

CREATE TRIGGER bookings_rules BEFORE INSERT ON public.bookings FOR EACH ROW EXECUTE FUNCTION check_booking_rules();

CREATE TRIGGER listings_protect BEFORE INSERT OR UPDATE ON public.listings FOR EACH ROW EXECUTE FUNCTION protect_listing();

CREATE TRIGGER listings_valid_tz BEFORE INSERT OR UPDATE OF timezone ON public.listings FOR EACH ROW EXECUTE FUNCTION valid_tz();

CREATE TRIGGER messages_guard BEFORE INSERT ON public.messages FOR EACH ROW EXECUTE FUNCTION message_guard();

CREATE TRIGGER messages_notify AFTER INSERT ON public.messages FOR EACH ROW EXECUTE FUNCTION on_message();

CREATE TRIGGER bookings_notify AFTER UPDATE OF status ON public.bookings FOR EACH ROW EXECUTE FUNCTION on_booking_change();

CREATE TRIGGER profiles_notify AFTER UPDATE OF id_status ON public.profiles FOR EACH ROW EXECUTE FUNCTION on_profile_review();

CREATE TRIGGER listings_notify AFTER UPDATE OF status ON public.listings FOR EACH ROW EXECUTE FUNCTION on_listing_review();

CREATE TRIGGER payouts_notify AFTER UPDATE OF status ON public.payouts FOR EACH ROW EXECUTE FUNCTION on_payout_paid();

CREATE TRIGGER threads_guest_name BEFORE INSERT ON public.threads FOR EACH ROW EXECUTE FUNCTION fill_thread_guest_name();

CREATE TRIGGER bookings_request_mode BEFORE INSERT ON public.bookings FOR EACH ROW EXECUTE FUNCTION booking_request_mode();

CREATE TRIGGER bookings_request_notify AFTER INSERT OR UPDATE OF status ON public.bookings FOR EACH ROW EXECUTE FUNCTION on_booking_request();

CREATE TRIGGER profiles_ref_code BEFORE INSERT ON public.profiles FOR EACH ROW EXECUTE FUNCTION set_ref_code();

CREATE TRIGGER bookings_credit AFTER UPDATE OF status ON public.bookings FOR EACH ROW EXECUTE FUNCTION credit_return();

CREATE TRIGGER zz_owner_autoadmin AFTER INSERT ON public.profiles FOR EACH ROW EXECUTE FUNCTION owner_autoadmin();

CREATE TRIGGER a_bookings_money BEFORE INSERT OR UPDATE OF slot_price_paise, addons_paise, commission_paise, service_fee_paise, total_paise ON public.bookings FOR EACH ROW EXECUTE FUNCTION bookings_money();

CREATE TRIGGER host_profiles_protect BEFORE INSERT OR UPDATE ON public.host_profiles FOR EACH ROW EXECUTE FUNCTION protect_host_profile();

CREATE TRIGGER bookings_coupon_release AFTER UPDATE OF status ON public.bookings FOR EACH ROW EXECUTE FUNCTION release_coupon_on_expire();

CREATE TRIGGER profiles_list_on_verify AFTER UPDATE OF id_status ON public.profiles FOR EACH ROW EXECUTE FUNCTION list_homes_when_id_verified();

CREATE TRIGGER on_guest_verified AFTER UPDATE OF id_status ON public.profiles FOR EACH ROW EXECUTE FUNCTION on_guest_verified();

CREATE TRIGGER points_on_review AFTER INSERT ON public.reviews FOR EACH ROW EXECUTE FUNCTION points_on_review();

CREATE TRIGGER loyalty_on_complete AFTER UPDATE OF status ON public.bookings FOR EACH ROW EXECUTE FUNCTION loyalty_on_complete();

CREATE TRIGGER set_guest_name BEFORE INSERT ON public.bookings FOR EACH ROW EXECUTE FUNCTION set_guest_name();