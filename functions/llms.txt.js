// /llms.txt: the facts about SkipNight in plain text for AI assistants, with the homes that are open right now.
import { SITE, reply, get, liveHomes, homePath, about, costs, hoursText, money } from "./_lib.js";
import { hostPlans, num, pc, prize, rs } from "./_plans.js";

export async function onRequest({ request, env }) {
  if (!["GET", "HEAD"].includes(request.method)) return new Response("Method not allowed", { status: 405 });
  const [homes, posts, rw] = await Promise.all([liveHomes(env).catch(() => null), get(env, "blog_posts?select=slug,title,excerpt&published=eq.true&order=created_at.desc&limit=50").catch(() => []), get(env, "rpc/rewards_public").catch(() => null)]);
  const cities = [...new Map((homes || []).filter(h => h.metro).map(h => [h.metro.slug, h.metro.name]))];
  const body = `# SkipNight

> SkipNight (skipnight.com) is a booking site from India for private homes by the hour. Guests book a whole farmhouse, villa or apartment for 3, 6 or 12 hours instead of a full night, choose the start time, pay a small part online and pay the host the rest at the door.

## Key facts

- What you book: a whole private home for your group, not a hotel room. No shared lobby or front desk.
- Slots: 3, 6 or 12 hours, starting at any free time inside the home's opening hours.
- Good for: pool days, birthdays and small celebrations, photo and video shoots, family get-togethers, quiet work days and long layovers.
- What guests pay: the host's price plus an 8% service fee. No deposit. About 20% is paid online to confirm (UPI or card) and the rest to the host on arrival, by cash or UPI.
- Cancelling: free up to 24 hours before the start. After that, and for no-shows, there is no refund.
- Safety: every host's ID is checked before their home goes live, and every guest verifies a government ID before check-in. IDs from any country work. Guests must be 18 or older.
- Couples: welcome, married or not. Nobody asks for a marriage certificate.
- Hosts: listing is free. SkipNight keeps 12% of each booking.${rw?.own ? ` On guests a host brings through their own link, the host pays ${pc(rw.own.pct)}.` : ""}
${hostPlans(rw) ? `- Host rewards: ${[...(rw.join ? [`${rs(rw.join.cash_paise)} joining bonus the day the first home goes live, which can be withdrawn after ${rs(rw.join.target_paise)} in finished bookings`] : []), ...(rw.starter ? [`${prize(rw.starter, rs)} at ${rs(rw.starter.target_paise)} in finished bookings`] : []), ...(rw.on ? rw.levels.map(l => `${l.name} at ${rs(l.target_paise)} (${prize(l, rs)})`) : []), ...(rw.invite ? [`${rs(rw.invite.cash)} for bringing a new host, once their bookings have paid ${rs(rw.invite.earn)} in fees`] : []), ...(rw.champ ? ["first place in search for a month for the best host in each city"] : [])].join(", ") || "a lower fee on guests a host brings"}. Open until SkipNight has ${num(rw.until)} hosts. Details: ${SITE}/rewards. Rules: ${SITE}/rewards-terms\n` : ""}${rw?.partner ? `- Partners: photographers, decorators and event planners get ${pc(rw.partner.pct)} of the bookings their customers make in the first 12 months. Details: ${SITE}/partners\n` : ""}- Company: Red Flag Homes Network Private Limited, New Delhi, India. Support: support@skipnight.com, +91 88813 06632. Address and company number: ${SITE}/terms#company
- SkipNight is new and opens city by city. The list below is live: a home or city that isn't on it can't be booked yet.

## Homes you can book now

${homes === null ? `See ${SITE}/ for the homes that are open.` : homes.length ? homes.slice(0, 100).map(h => `- [${h.title}](${SITE}${homePath(h)}): ${about(h)} ${costs(h)}${hoursText(h) ? ` ${hoursText(h)}.` : ""}`).join("\n") : "No homes are open right now."}
${cities.length ? `\n## Cities\n\n${cities.map(([s, n]) => `- [Private homes by the hour in ${n}](${SITE}/hourly-stays/${s}): homes, prices and answers for ${n}`).join("\n")}\n` : ""}
## Pages

- [About SkipNight](${SITE}/about): who runs it, how it works and the facts in one place
- [How it works](${SITE}/how-it-works): booking a home step by step
- [Prices and fees](${SITE}/pricing): what guests and hosts pay, with the homes and prices right now
- [Become a host](${SITE}/host): what owners earn and pay, and how to list a home
${hostPlans(rw) ? `- [Host rewards](${SITE}/rewards): the cash rewards for hosts, and how long each one takes\n` : ""}- [Reward terms](${SITE}/rewards-terms): the rules for host rewards
- [Cancellation and refunds](${SITE}/refunds): the full rules
- [Terms](${SITE}/terms): the rules, with the [first hour free offer](${SITE}/terms#first-hour)
- [Privacy](${SITE}/privacy): what we store and how to delete it
- [Contact](${SITE}/contact): how to reach the team
- [Cities](${SITE}/hourly-stays/): where homes are open
${posts.length ? `\n## Guides\n\n${posts.map(p => `- [${p.title}](${SITE}/blog/${encodeURIComponent(p.slug)}): ${String(p.excerpt || "").replace(/\s+/g, " ")}`).join("\n")}\n` : ""}`;
  return reply(request, body, { "Content-Type": "text/plain; charset=utf-8", "Cache-Control": "public, max-age=600", "X-Robots-Tag": "noindex" });
}
