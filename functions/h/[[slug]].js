// /h/<name>-<first 8 of the home's id>: the normal app, but the page head carries this home's name, photo and price.
// WhatsApp, Instagram and Google read the head, so a shared link shows the home and not a generic SkipNight card.
const SITE = "https://skipnight.com";
const SB_URL = "https://nohqxxsqeckqgegdoorb.supabase.co";
const SB_KEY = "sb_publishable_ujWXK3TI9H-oRcdvlvjVMw_0hC1FzAn"; // public key, same one the pages use

const slugOf = t => String(t || "home").toLowerCase().normalize("NFKD").replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 60) || "home";
const money = (paise, cur) => new Intl.NumberFormat(cur === "INR" ? "en-IN" : "en-GB", { style: "currency", currency: cur || "INR", maximumFractionDigits: 0 }).format(paise / 100);
const cut = (t, n) => { t = String(t || "").replace(/\s+/g, " ").trim(); return t.length <= n ? t : t.slice(0, n - 1).replace(/\s+\S*$/, "") + "…"; };

async function findHome(env, id8) {
  const q = new URLSearchParams({ select: "id,title,description,city,area_label,country,photos,max_guests,bedrooms,rating_avg,review_count,currency,slot_prices(hours,price_paise)", status: "eq.listed", is_sample: "eq.false", limit: "1" });
  q.append("id", `gte.${id8}-0000-0000-0000-000000000000`);
  q.append("id", `lte.${id8}-ffff-ffff-ffff-ffffffffffff`);
  const r = await fetch(`${env.SB_URL || SB_URL}/rest/v1/listings?${q}`, { headers: { apikey: SB_KEY }, signal: AbortSignal.timeout(4000), cf: { cacheTtl: 60, cacheEverything: true } });
  if (!r.ok) throw new Error("listings " + r.status);
  return (await r.json())[0] || null;
}

export async function onRequest({ request, env, params }) {
  if (!["GET", "HEAD"].includes(request.method)) return new Response("Method not allowed", { status: 405 });
  const url = new URL(request.url), slug = [].concat(params.slug || []).join("/");
  if (!slug) return Response.redirect(url.origin + "/", 302);

  const id8 = (slug.match(/([0-9a-f]{8})$/i) || [])[1]?.toLowerCase();
  let home = null, sure = true;
  if (id8) try { home = await findHome(env, id8); } catch (e) { sure = false; } // can't check: show the app, don't say "not found"

  const app = await env.ASSETS.fetch(new URL("/", url));
  const headers = new Headers({
    "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-cache, must-revalidate",
    "X-Content-Type-Options": "nosniff", "X-Frame-Options": "SAMEORIGIN", "Referrer-Policy": "strict-origin-when-cross-origin",
  });
  if (!home) {
    if (sure) headers.set("X-Robots-Tag", "noindex");
    return new Response(request.method === "HEAD" ? null : app.body, { status: sure ? 404 : 200, headers });
  }

  const prices = (home.slot_prices || []).filter(p => p.price_paise > 0).sort((a, b) => a.hours - b.hours);
  const where = home.city || home.area_label || "", link = `${SITE}/h/${slugOf(home.title)}-${home.id.slice(0, 8)}`;
  const from = prices[0] ? `${money(prices[0].price_paise, home.currency)} for ${prices[0].hours} hours` : "";
  const title = `${cut(home.title, 60)}${where ? ` in ${where}` : ""}, by the hour | SkipNight`;
  const facts = [from && `From ${from}`, home.max_guests && `up to ${home.max_guests} guests`, home.bedrooms && `${home.bedrooms} bedroom${home.bedrooms === 1 ? "" : "s"}`].filter(Boolean).join(", ");
  const desc = cut([facts && facts + ".", home.description || "Book the whole home for 3, 6 or 12 hours. Pay a small part online and the rest at the door."].filter(Boolean).join(" "), 200);
  const photo = (home.photos || []).find(p => /^https:\/\//.test(p)) || `${SITE}/img/share.jpg`;
  const ld = {
    "@context": "https://schema.org", "@type": "Product", name: home.title, description: desc, url: link, image: (home.photos || []).slice(0, 6),
    brand: { "@type": "Brand", name: "SkipNight" }, category: "Hourly home rental",
    ...(prices.length ? { offers: { "@type": "AggregateOffer", priceCurrency: home.currency || "INR", lowPrice: prices[0].price_paise / 100, highPrice: Math.max(...prices.map(p => p.price_paise)) / 100, offerCount: prices.length, availability: "https://schema.org/InStock", url: link } } : {}),
    ...(home.review_count > 0 ? { aggregateRating: { "@type": "AggregateRating", ratingValue: +(+home.rating_avg).toFixed(2), reviewCount: home.review_count } } : {}),
  };
  const set = v => ({ element(e) { e.setAttribute("content", v); } }), drop = { element(e) { e.remove(); } };
  const page = new HTMLRewriter()
    .on("head > title", { element(e) { e.setInnerContent(title); } })
    .on('meta[name="description"]', set(desc))
    .on('link[rel="canonical"]', { element(e) { e.setAttribute("href", link); } })
    .on('meta[property="og:title"]', set(`${cut(home.title, 60)}${from ? ` · ${from}` : ""}`))
    .on('meta[property="og:description"]', set(desc))
    .on('meta[property="og:url"]', set(link))
    .on('meta[property="og:image"]', set(photo))
    .on('meta[property="og:image:width"]', drop).on('meta[property="og:image:height"]', drop)
    .on('meta[property="og:image:alt"]', set(`Photo of ${home.title}`))
    .on('script[type="application/ld+json"]', drop)
    .on("head", { element(e) { e.append(`<script type="application/ld+json">${JSON.stringify(ld).replace(/</g, "\\u003c")}</script>`, { html: true }); } })
    .transform(new Response(app.body, { headers }));
  return request.method === "HEAD" ? new Response(null, { headers }) : page;
}
