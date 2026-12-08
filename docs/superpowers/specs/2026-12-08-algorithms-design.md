# SkipNight algorithms — design

Date: 8 Dec 2026 · Approved by Priyanshu in chat

## Why
Compete with Dayuse and ByHours on the two things guests notice: what they see first, and whether the price feels right. Leakage after the first stay is accepted; not in scope.

## Goals
1. **Search ranking** — order homes in Explore by a 0–100 score.
2. **Smart price tips** — tell hosts where their slot prices sit versus similar homes, and suggest discounts for empty weekday slots. Suggestions only; never change prices automatically.
3. **Picked for you** — a short row on the guest home screen based on what the guest searched or saved.

## Non-goals / anti-goals
- No paid boosts (hurts guest trust at launch).
- No machine learning or external AI services (no data yet, adds cost).
- Ranking must never hide a home completely; it only orders.
- A host must never see another host's private data (only city averages).

## Approaches considered
- **Weighted score from existing data (chosen)** — cheap, explainable, tunable later.
- Paid boost — rejected (trust).
- ML ranking — rejected until thousands of bookings exist.

## Ranking score (0–100)
| Part | Weight | Signal |
|---|---|---|
| Free at searched time | 40 | Home has a free start at the searched date/time/slot (from `search_available`). With no time searched: share of free starts in the next 7 days. |
| Guest experience | 25 | Bayesian rating (avg pulled toward 4.5 with weight 3 reviews) scaled 0–1, + review count (log, caps at 20), + Top host bonus. |
| Host reliability | 15 | Response rate and (1 − cancel rate) from `host_stats_for`. New hosts get neutral 0.7. |
| Value | 10 | 6-hour price vs city median for similar guest capacity: cheaper = higher, capped. |
| Freshness | 10 | Full boost for first 30 days after listing, fading linearly to 0 at 60 days. |

Static parts (experience, reliability, value, freshness — 60 points) are computed nightly into `listing_scores` by a cron job. Availability (40) is added at search time.

## Price tips (host app)
For each home and slot length: city median price of listed homes with similar max guests (±2). Show "You're ₹X above/below similar homes". Show weekday time windows with no bookings in the last 4 weeks and suggest a 10–15% weekday discount (the existing weekday discount setting). Needs ≥3 comparable homes in the city, else show "Not enough homes nearby yet".

## Picked for you (guest app)
From the guest's saved homes and recent searches (stored in the browser): favourite city, slot length and tags. Show the top 6 by ranking score matching them, excluding homes already saved. New visitors: top 6 overall.

## Left to the builder
Exact UI wording, cron time, and the median calculation details.
