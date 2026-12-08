# SkipNight Algorithms Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rank homes in search, give hosts price tips, and show guests "Picked for you".

**Architecture:** Postgres functions in Supabase compute a nightly static score per listing into `listing_scores`; the guest app adds the 40-point availability part at search time and sorts. Price tips come from one security-definer RPC that returns only city medians. "Picked for you" runs in the browser from saved homes plus recent searches in localStorage.

**Tech Stack:** Supabase Postgres (SQL, pg_cron), single-file HTML/JS apps (`index.html`, `host/index.html`), Playwright for UI tests.

**Spec:** `docs/superpowers/specs/2026-12-08-algorithms-design.md`

## Global Constraints
- Weights: availability 40, experience 25, reliability 15, value 10, freshness 10.
- Bayesian rating: prior 4.5, weight 3 reviews; review-count part caps at 20 reviews (log scale).
- New hosts with no stats: reliability 0.7.
- Freshness: 1.0 for days 0–30 after listing, linear to 0 at day 60.
- Price tips: comparable = same city, listed, max_guests within ±2; need ≥3 comparables, else "Not enough homes nearby yet".
- Weekday discount suggestion: 10–15%, only for weekday windows with no bookings in the last 4 weeks.
- Picked for you: 6 homes, excluding already-saved ones.
- No paid boosts, no ML, never hide a home, never expose another host's data.

## Review Focus
- City with 1–2 homes: value part must be neutral (0.5), not divide by zero.
- Home with no 6-hour price: value part neutral, no crash.
- Search with no date: availability uses the next-7-days share, not 0 for everyone.
- Preview mode (Supabase unreachable): ranking falls back to rating order without errors.
- Guest with no history: "Picked for you" shows the top 6 overall.

---

### Task 1: Static score table + nightly job
**Files:** SQL migration `skipnight_listing_scores`.
**Interfaces:** Produces table `listing_scores(listing_id uuid pk, static_score numeric, parts jsonb, updated_at)` and `refresh_listing_scores() returns int`, plus `listing_scores` readable by anon and authenticated.
- [ ] Test (SQL do-block, rolled back): insert 3 Delhi homes with known ratings, prices and created_at; run refresh; assert the newest home has freshness 10, a 1-home city gets value 5, and static_score ≤ 60.
- [ ] Run → fails (function missing).
- [ ] Implement per Global Constraints; schedule cron `skipnight-scores` at `30 3 * * *`.
- [ ] Run → passes. Commit.

### Task 2: Guest search ordering
**Files:** `index.html` (listing load, `list()`, search submit).
**Interfaces:** Consumes `listing_scores`. Produces `rankScore(h): number` = static + 40 × availability.
- [ ] Test `t29.py`: preview mode shows homes ordered by rating; with live data, a home free at the searched time ranks above an otherwise equal home that isn't.
- [ ] Implement: load scores with listings; availability from `st.free` (searched) or the next-7-days share when no time is searched; sort in `list()`.
- [ ] Run t29 + t20/t22/t27 → `errors []`. Commit.

### Task 3: Host price tips
**Files:** SQL `price_tips(p_listing uuid) returns jsonb`; `host/index.html` Pricing tab.
**Interfaces:** Returns `{slots:{3:{yours,median,n},6:…,12:…}, quiet:[{dow,from,to}], enough:boolean}`, callable only by the listing's host or staff.
- [ ] SQL test: 4 comparable homes → median correct; another host calling → error; 2 comparables → `enough=false`.
- [ ] UI test in t10: Pricing tab shows "similar homes" line in preview.
- [ ] Implement; commit.

### Task 4: Picked for you
**Files:** `index.html` (home screen, search submit stores `sn_hist`).
**Interfaces:** Consumes `rankScore`. Stores `localStorage.sn_hist = [{city,slot,tags}]`, last 10 entries.
- [ ] Test t29: new visitor sees 6 cards; after a Goa search the row prefers Goa homes; saved homes are excluded.
- [ ] Implement; run all tests; commit; push to `skipnight-studio`.
