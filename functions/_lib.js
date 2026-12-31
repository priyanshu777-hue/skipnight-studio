// Shared by the pages that are put together on the server: homes, cities, blog posts, the sitemap and llms.txt.
// Google and AI apps read the page as it leaves the server, so the facts have to be in the page itself.
export const SITE = "https://skipnight.com";
const SB_URL = "https://nohqxxsqeckqgegdoorb.supabase.co";
const SB_KEY = "sb_publishable_ujWXK3TI9H-oRcdvlvjVMw_0hC1FzAn"; // public key, same one the pages use

// the cities with a page of their own: centre, and how far around it a home still counts, in km. tools/site/build.py reads the same file
import CITIES from "./_cities.json";
export { CITIES };
const AMEN = { pool: "Pool", garden: "Garden", terrace: "Terrace", jacuzzi: "Hot tub", bbq: "BBQ grill", music: "Music system", projector: "Projector", tv: "TV", parking: "Free parking", ac: "Air conditioning", wifi: "Wi-Fi", kitchen: "Kitchen", fridge: "Fridge", power: "Power backup", lift: "Lift", workspace: "Work desk", gym: "Gym", washer: "Washer", geyser: "Hot water", essentials: "Towels & toiletries", first_aid: "First aid kit", fire_ext: "Fire extinguisher", smoke: "Smoke alarm" };

export const HTML = { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-cache, must-revalidate", "X-Content-Type-Options": "nosniff", "X-Frame-Options": "SAMEORIGIN", "Referrer-Policy": "strict-origin-when-cross-origin" };
export const reply = (request, body, headers, status = 200) => new Response(request.method === "HEAD" ? null : body, { status, headers });
export const esc = s => String(s ?? "").replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);
export const slugOf = t => String(t || "home").toLowerCase().normalize("NFKD").replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 60) || "home";
export const homePath = h => `/h/${slugOf(h.title)}-${h.id.slice(0, 8)}`;
export const money = (paise, cur) => new Intl.NumberFormat(cur === "INR" || !cur ? "en-IN" : "en-GB", { style: "currency", currency: cur || "INR", maximumFractionDigits: 0 }).format(paise / 100);
export const cut = (t, n) => { t = String(t || "").replace(/\s+/g, " ").trim(); return t.length <= n ? t : t.slice(0, n - 1).replace(/\s+\S*$/, "") + "…"; };
export const list = a => a.length < 2 ? a.join("") : a.slice(0, -1).join(", ") + " and " + a.at(-1);
export const ldTag = o => `<script type="application/ld+json">${JSON.stringify(o).replace(/</g, "\\u003c")}</script>`;
export const get = (env, q) => fetch(`${env.SB_URL || SB_URL}/rest/v1/${q}`, { headers: { apikey: SB_KEY }, signal: AbortSignal.timeout(4000), cf: { cacheTtl: 60, cacheEverything: true } })
  .then(r => { if (!r.ok) throw new Error(q.split("?")[0] + " " + r.status); return r.json(); });

const km = (a, b, c, d) => { const r = Math.PI / 180, x = (d - b) * r * Math.cos((a + c) / 2 * r), y = (c - a) * r; return Math.hypot(x, y) * 6371; };
const COLS = "id,title,description,city,area_label,country,photos,max_guests,bedrooms,beds,bathrooms,amenities,house_rules,open_from,open_to,first_hour_offer,month_host,weekend_adjust_pct,rating_avg,review_count,currency,created_at,updated_at,slot_prices(hours,price_paise)";
// every home that is live, with its prices sorted and the big city it belongs to. The public pin is only roughly right, on purpose
export async function liveHomes(env, filter = "") {
  const [homes, pins] = await Promise.all([get(env, `listings?select=${COLS}&status=eq.listed&is_sample=eq.false&order=created_at.desc&limit=1000${filter}`), get(env, "rpc/public_locations").catch(() => [])]);
  return homes.map(h => {
    const p = pins.find(x => x.id === h.id), pin = p && p.lat != null ? [+p.lat, +p.lng] : null;
    const metro = pin && CITIES.filter(c => !c.slug.endsWith("-airport")).map(c => ({ slug: c.slug, name: c.name, d: km(...pin, c.lat, c.lng), max: c.km })).filter(x => x.d <= x.max).sort((a, b) => a.d - b.d)[0];
    return { ...h, pin, metro: metro || null, prices: (h.slot_prices || []).filter(x => x.price_paise > 0).sort((a, b) => a.hours - b.hours) };
  });
}
export const homesNear = (homes, c) => homes.map(h => ({ h, d: h.pin ? km(...h.pin, c.lat, c.lng) : String(h.city || "").toLowerCase() === c.name.toLowerCase() ? 0 : 1e9 })).filter(x => x.d <= c.km).sort((a, b) => (b.h.month_host === true) - (a.h.month_host === true) || a.d - b.d).map(x => x.h); // the host of the month comes first
export const placeOf = h => [h.city || h.area_label, h.metro && h.metro.name !== h.city ? h.metro.name : ""].filter(Boolean).join(", ");
export const amenities = h => Object.keys(AMEN).filter(k => (h.amenities || []).includes(k)).map(k => AMEN[k]);
export const priceText = h => list(h.prices.map(p => `${money(p.price_paise, h.currency)} for ${p.hours} hours`));
const clock = t => { const [H, M] = String(t || "").split(":").map(Number), h = H % 24; return h === 0 && !M ? "midnight" : h === 12 && !M ? "noon" : `${h % 12 || 12}${M ? ":" + String(M).padStart(2, "0") : ""} ${h < 12 ? "am" : "pm"}`; };
export const hoursText = h => h.open_from && h.open_to ? /^00/.test(h.open_from) && /^(24|23:59)/.test(h.open_to) ? "Open day and night" : `Open from ${clock(h.open_from)} to ${clock(h.open_to)}` : "";
// one honest paragraph about a home, made only from what its host filled in
export function about(h) {
  const n = (v, w) => v ? `${v} ${w}${v === 1 ? "" : "s"}` : "", rooms = list([n(h.bedrooms, "bedroom"), n(h.bathrooms, "bathroom")].filter(Boolean)), a = amenities(h).slice(0, 9).map(x => /^(TV|BBQ|Wi-Fi)/.test(x) ? x : x[0].toLowerCase() + x.slice(1));
  return [`${h.title} is a private home in ${placeOf(h)}${h.metro && h.metro.d >= 5 ? `, about ${Math.round(h.metro.d)} km from the city centre` : ""}. You rent the whole place by the hour, just for your group.`,
    h.max_guests ? `It takes up to ${h.max_guests} guests${rooms ? ` and has ${rooms}` : ""}.` : rooms ? `It has ${rooms}.` : "", a.length ? `Amenities: ${list(a)}.` : ""].filter(Boolean).join(" ");
}
export const costs = h => h.prices.length ? `Prices are ${priceText(h)}. ${extraCosts(h)}` : "";
export const extraCosts = h => [h.weekend_adjust_pct > 0 ? `Fridays and Saturdays cost ${h.weekend_adjust_pct}% more.` : "", "SkipNight's 8% service fee is added before you pay.", h.first_hour_offer ? "The first hour is free, T&C apply." : "", "There's no deposit."].filter(Boolean).join(" ");
export const offers = (h, url) => h.prices.length ? { "@type": "AggregateOffer", priceCurrency: h.currency || "INR", lowPrice: h.prices[0].price_paise / 100, highPrice: Math.max(...h.prices.map(p => p.price_paise)) / 100, offerCount: h.prices.length, availability: "https://schema.org/InStock", url,
  offers: h.prices.map(p => ({ "@type": "Offer", name: `${p.hours} hours`, price: p.price_paise / 100, priceCurrency: h.currency || "INR", availability: "https://schema.org/InStock", url, eligibleDuration: { "@type": "QuantitativeValue", value: p.hours, unitCode: "HUR" } })) } : undefined;

// blog text: blank line = new paragraph, "## " heading, "- " list, "| a | b |" table, **bold**, [text](link), ![photo](https://…)
const inl = t => esc(t).replace(/\*\*(.+?)\*\*/g, "<b>$1</b>").replace(/\[([^\]]+)\]\(((?:https?:\/\/|\/)[^)\s]*)\)/g, (_, a, u) => `<a href="${u}"${/^http/.test(u) ? ' rel="noopener"' : ""}>${a}</a>`);
export function render(body, live) { // live: the posts that are on the site. A link to any other post becomes plain text
  if (live) body = String(body || "").replace(/\[([^\]]+)\]\(\/blog\/([a-z0-9-]+)\)/g, (all, a, slug) => live.includes(slug) ? all : a);
  const out = []; let li = [], tr = [];
  const flush = () => {
    if (li.length) { out.push("<ul>" + li.map(x => `<li>${inl(x)}</li>`).join("") + "</ul>"); li = []; }
    if (tr.length) { const row = (r, t) => "<tr>" + r.split("|").slice(1, -1).map(c => `<${t}>${inl(c.trim())}</${t}>`).join("") + "</tr>", R = tr.filter(r => !/^\|[\s|:-]+\|$/.test(r)); out.push(`<div class="tw"><table><thead>${row(R[0], "th")}</thead><tbody>${R.slice(1).map(r => row(r, "td")).join("")}</tbody></table></div>`); tr = []; }
  };
  for (const block of String(body || "").trim().split(/\n\s*\n/)) {
    for (const raw of block.split("\n")) {
      const line = raw.trim();
      if (line.startsWith("- ")) { if (tr.length) flush(); li.push(line.slice(2)); continue; }
      if (/^\|.+\|$/.test(line)) { if (li.length) flush(); tr.push(line); continue; }
      flush();
      const pic = line.match(/^!\[(.*)\]\((https?:\/\/\S+)\)$/);
      if (line.startsWith("## ")) out.push(`<h2>${inl(line.slice(3))}</h2>`);
      else if (pic) out.push(`<img src="${esc(pic[2])}" alt="${esc(pic[1])}" loading="lazy" style="width:100%;border-radius:16px;margin:12px 0">`);
      else if (line) out.push(`<p>${inl(line)}</p>`);
    }
    flush();
  }
  return out.join("");
}
