# SkipNight — Build Log

| Screen | Date | Status | Missing | Harder than expected |
|---|---|---|---|---|
| Shell (host) | 2026-12-02 | done | guest/admin shells come later | — |
| S20 Host Today | 2026-12-02 | done | live data (fake data layer for now) | grouping today/upcoming/needs-reply states |
| S22 Calendar | 2026-12-02 | partial | day & month views, drag-select, price override, real Airbnb iCal import | cleaning-gap + Airbnb-night layering per hour |
| S23 Listings | 2026-12-02 | done | real "Add a home" flow (S25), editor (S24) | — |

Data layer: fake `db` object with the same function names planned in architecture.md, so Supabase swaps in without screen changes.
States built per screen: loading (skeleton), filled, empty, error + retry, long names, 390px and 1440px.
| S26 Host messages | 2026-12-02 | done | real-time delivery (Supabase Realtime), guest-side inbox (S09) | response-time maths: only the first guest message of each waiting stretch counts; rate = first messages answered within 24 h |
| S24 Listing editor | 2026-12-02 | done | photo upload to storage, reorder photos, map pin | validation that a 3-hour slot fits open hours |

Note (Day 6): Bella removed from the core app by owner's decision — it is a paid add-on and will plug in later as an optional integration.
| S27 Earnings | 2026-12-03 | done | real payout data from DB | keeping guest fee vs host fee separate in every total |
| S28 Payouts | 2026-12-03 | done | PDF/CSV export (copy statement for now), Razorpay Route | grouping stays into Monday payout weeks |
| S21 Reservations | 2026-12-03 | done | export, date range filter | host-cancel confirm + refund wording |
| S06 Trips | 2026-12-03 | done | real data | — |
| S07 Trip detail | 2026-12-03 | done | review form (S10), real refund via Razorpay | refund amount must show before the guest confirms |
| S08 Wishlists | 2026-12-03 | done | named lists | — |
| S09 Guest messages | 2026-12-03 | done | real-time | — |

Owner decisions (Day 8): host fee 15% → 13% (slot and extras); no security deposit at launch — removed from guest UI, company file and fee tables; deposit tables kept in schema for later.
| S13 Login / sign-up | 2026-12-03 | done (front end) | real OTP sending (Supabase Auth) | Indian mobile + email validation, wrong-code state |
| S12 ID verification | 2026-12-03 | done (front end) | DigiLocker API, real upload to private storage, staff approval | gating booking until verified without losing the guest's place |
| S36 Profile menu | 2026-12-03 | done | — | phone header needed a Profile link (avatar hidden on small screens) |
| S50 Account settings | 2026-12-03 | done | Login & security, Privacy, Taxes pages | — |
| S51 Personal info | 2026-12-03 | done | — | — |
| S53 Notifications | 2026-12-03 | done | real notifications feed | — |
| S54 Payments & payouts | 2026-12-03 | done | invoices, credits | — |
| Backend connect (guest) | 2026-12-03 | partial | host app + admin still on sample data; Razorpay payment; phone OTP | browsers here can't reach Supabase, so live paths were tested in the database directly; app falls back to samples in previews |
| Backend connect (host) | 2026-12-03 | done | Airbnb iCal import job, photo upload to storage | hosts can't read guest profiles — added guest_name snapshot on bookings |
| S32 Month calendar | 2026-12-03 | done | per-date price overrides | full-day close vs Airbnb nights |
| S33–S35 Listing settings | 2026-12-03 | done | smart pricing | discounts had to move into DB pricing (slot_price) so guests can't bypass them |

DB rules added: hosts can't self-approve listings (new homes start as draft, staff lists them); min notice, booking window and same-day cut-off enforced on every booking.
| Day 11 Payments (Razorpay) | 2026-12-03 | done (needs keys) | Stripe for non-India markets; pay-again button on held trips | payments status check had to be widened (refunds were silently using 'pending') |
| Day 11 Global-ready | 2026-12-03 | done | Hindi/other languages (text still English-only), Stripe | every home now has country, timezone, currency; all time maths uses the home's timezone, not IST |

Global rules: live_countries setting (now ["IN"]) gates bookings; guests see prices in their chosen currency but pay in the home's currency; fx_per_inr is display-only and editable in settings.
Payment rules: confirm_payment only callable by the server; checks amount + currency; safe if the webhook arrives twice; refunds automatically if the slot was lost.
| Day 12 Admin panel | 2026-12-03 | done | support tickets inbox, CSV export, host KYC review screen | two hidden DB bugs found and fixed: refunds couldn't be saved (gateway_ref was required) and payout status name mismatch |

Admin rules: every admin action goes through a server function that checks staff role and writes to audit_log. Reasons are required for rejecting IDs/homes, refunds and bans. Payouts can't be created twice for the same booking. Only admins change fees, countries and roles.
| Day 13 Live chat + alerts | 2026-12-03 | done (email/WhatsApp need keys) | push notifications on phone, photo sharing in chat | numbers/emails hidden until booked; one alert per chat per 10 min; sender runs every minute and never double-sends |
| Day 14 Reviews & ratings | 2026-12-03 | done | review photos, "guest favourite" badge | double-blind like Airbnb; guest ratings visible only to hosts; one public host reply; staff can hide rule-breaking reviews with a logged reason |
| Day 15 List your home | 2026-12-03 | done | address map pin, photo reordering, Aadhaar/ownership proof upload | photos now really upload to storage (before they were only previews); admin queue now shows submitted homes, not half-finished drafts |
| Day 16 Owner page + city SEO pages | 2026-12-03 | done | Hindi pages, blog, Google Search Console setup | 12 static pages with FAQ/breadcrumb schema, sitemap, robots; city pages load live homes |
| Day 17 Full listing flow + arrival guide | 2026-12-03 | done (approval-request flow pending) | "approve first 5" saves the choice but bookings are still instant; map needs the live site | exact address/pin now hidden from the public at the database level; guests see area until booked |
| Day 18 Booking requests | 2026-12-03 | done | response-rate badge on listings, auto-switch to Instant Book after 5 stays | requests hold the slot 24h, no charge until accepted; accepted guests get 12h to pay; host cancellations now queue real refunds (bug fix) |
| Day 19 Launch check | 2026-12-03 | done | legal pages (Day 20) | full 10-step journey + 14 attack tests passed; fixed admin bootstrap; 25 policies + 11 indexes tuned |
| Day 20 Legal pages | 2026-12-03 | done (needs lawyer review + placeholders) | Hindi versions | found guest cancellations ignored each home's policy and saved refunds invisibly — fixed so the database follows the published policy |
| Day 21 Calendar sync (any site) | 2026-12-03 | done | per-site check-in times (one setting per home for now) | two-way iCal with Airbnb/Booking/VRBO/MMT/Agoda; synced dates locked until disconnected; daytime between night stays stays sellable; legal pages made global-ready, CIN/GSTIN moved to invoices |
| Day 22 Reservation details | 2026-12-03 | done | translated PDFs (only English for now) | confirmation codes, cancellation timeline, receipt + visa PDF (print to PDF), traveller names, non-refundable rate, contact details now refused with a popup instead of masked |
| Day 23 Help centre + support | 2026-12-03 | done | live chat with support agents | searchable FAQ, support requests with priority + reply deadlines (safety 15 min), staff inbox with internal notes |
| Day 24 Invites, coupons, campaign links | 2026-12-03 | done | host-invites-host reward | hero copy "Pause anywhere."; ?ref= and ?src= links tracked; ₹200/₹200 referral credit; coupons paid by SkipNight (host share unchanged); admin Growth page |
- Day 25: share links, shareable wishlists (?wl=CODE), Top host badge + daily refresh, host Performance page
- Day 26: search by date + start time + slot across all homes (search_available RPC)
- Day 27: Explore tab; full-page listing layout; host_card RPC; iCal import URL hidden from public
- Day 28: OpenStreetMap area map (approx_location), searched time preselected, loading skeletons, offline banner
- Day 29: launch check — all tests pass, security tightened (old booking functions off, login-only functions locked), GO-LIVE updated
