// /h/<name>-<first 8 of the home's id>: the normal app, but the page already carries this home's name, photo, price and facts.
// WhatsApp and Instagram read the head. Google and AI apps read the text too, and people see the home before the app has loaded.
import { SITE, HTML, reply, liveHomes, homePath, esc, money, cut, placeOf, amenities, about, extraCosts, hoursText, offers, ldTag } from "../_lib.js";

const CSS = `<style>#ssr{background:#fff;color:#1b2232;padding:24px 0 48px}#ssr .in{max-width:760px;margin:0 auto;padding:0 20px}#ssr h1{font:700 clamp(28px,6vw,44px)/1.08 "Inter Tight",Inter,sans-serif;letter-spacing:-.035em;margin:10px 0 6px}#ssr h2{font:700 21px/1.2 "Inter Tight",Inter,sans-serif;letter-spacing:-.02em;margin:26px 0 8px}#ssr p{margin:0 0 10px;line-height:1.55}#ssr .m{color:#5a6375}#ssr img{display:block;width:100%;aspect-ratio:3/2;object-fit:cover;border-radius:20px;margin:16px 0;background:#f2f4f8}#ssr ul{margin:0;padding-left:20px;line-height:1.7}#ssr a{color:inherit}</style>`;
const section = (h, pics) => {
  const p = placeOf(h), am = amenities(h), t = hoursText(h);
  return `<section id="ssr">${CSS}<div class="in"><p class="m"><a href="/">SkipNight</a>${h.metro ? ` › <a href="/hourly-stays/${h.metro.slug}">Hourly stays in ${esc(h.metro.name)}</a>` : ""}</p>
<h1>${esc(h.title)}</h1><p class="m">Private home by the hour in ${esc(p)}</p>
${pics[0] ? `<img src="${esc(pics[0])}" alt="${esc(h.title)} in ${esc(p)}" width="1200" height="800" fetchpriority="high">` : ""}
<p>${esc(about(h))}</p>${h.description ? `<p>${esc(cut(h.description, 1500))}</p>` : ""}
${h.prices.length ? `<h2>Prices</h2><ul>${h.prices.map(x => `<li>${x.hours} hours: ${money(x.price_paise, h.currency)}</li>`).join("")}</ul><p style="margin-top:8px">${esc(extraCosts(h)).replace("T&#38;C apply", '<a href="/terms#first-hour">T&#38;C apply</a>')} You pay a small part online to confirm and the rest to the host at the door, by cash or UPI.</p>` : ""}
${am.length ? `<h2>What this place offers</h2><ul>${am.map(x => `<li>${esc(x)}</li>`).join("")}</ul>` : ""}
<h2>Good to know</h2><ul>${[t, h.max_guests && `Up to ${h.max_guests} guests`, "Free cancellation up to 24 hours before", "Couples are welcome, married or not", "The host's ID is checked. Guests show theirs before check-in", h.house_rules && `House rules: ${h.house_rules}`].filter(Boolean).map(x => `<li>${esc(x)}</li>`).join("")}</ul></div></section>`;
};

export async function onRequest({ request, env, params }) {
  if (!["GET", "HEAD"].includes(request.method)) return new Response("Method not allowed", { status: 405 });
  const url = new URL(request.url), slug = [].concat(params.slug || []).join("/");
  if (!slug) return Response.redirect(url.origin + "/", 302);

  const id8 = (slug.match(/([0-9a-f]{8})$/i) || [])[1]?.toLowerCase();
  let home = null, sure = true;
  if (id8) try { home = (await liveHomes(env, `&id=gte.${id8}-0000-0000-0000-000000000000&id=lte.${id8}-ffff-ffff-ffff-ffffffffffff`))[0] || null; } catch (e) { sure = false; } // can't check: show the app, don't say "not found"

  const app = await env.ASSETS.fetch(new URL("/", url));
  if (!home) return reply(request, app.body, sure ? { ...HTML, "X-Robots-Tag": "noindex" } : HTML, sure ? 404 : 200);

  const where = placeOf(home), link = SITE + homePath(home), pics = (home.photos || []).filter(p => /^https:\/\//.test(p));
  const from = home.prices[0] ? `${money(home.prices[0].price_paise, home.currency)} for ${home.prices[0].hours} hours` : "";
  const title = `${cut(home.title, 60)}${where ? ` in ${where}` : ""}, by the hour | SkipNight`;
  const facts = [from && `From ${from}`, home.max_guests && `up to ${home.max_guests} guests`, home.bedrooms && `${home.bedrooms} bedroom${home.bedrooms === 1 ? "" : "s"}`, ...amenities(home).slice(0, 3).map(x => x.toLowerCase())].filter(Boolean).join(", ");
  const desc = cut([facts && facts + ".", home.description || "Book the whole home for 3, 6 or 12 hours. Pay a small part online and the rest at the door."].filter(Boolean).join(" "), 200);
  const crumbs = [["Home", SITE + "/"], ...(home.metro ? [[`Hourly stays in ${home.metro.name}`, `${SITE}/hourly-stays/${home.metro.slug}`]] : []), [home.title, link]];
  const ld = { "@context": "https://schema.org", "@graph": [
    { "@type": "Product", "@id": link + "#home", name: home.title, description: about(home), url: link, image: pics.slice(0, 8), brand: { "@type": "Brand", name: "SkipNight" }, category: "Private home by the hour", offers: offers(home, link),
      ...(home.review_count > 0 ? { aggregateRating: { "@type": "AggregateRating", ratingValue: +(+home.rating_avg).toFixed(2), reviewCount: home.review_count } } : {}) },
    { "@type": "Accommodation", name: home.title, url: link, image: pics.slice(0, 8), address: { "@type": "PostalAddress", addressLocality: where, addressCountry: home.country || "IN" },
      ...(home.max_guests ? { occupancy: { "@type": "QuantitativeValue", maxValue: home.max_guests, unitText: "guests" } } : {}), ...(home.bedrooms ? { numberOfBedrooms: home.bedrooms } : {}), ...(home.bathrooms ? { numberOfBathroomsTotal: home.bathrooms } : {}),
      amenityFeature: amenities(home).map(name => ({ "@type": "LocationFeatureSpecification", name, value: true })) },
    { "@type": "BreadcrumbList", itemListElement: crumbs.map(([name, item], i) => ({ "@type": "ListItem", position: i + 1, name, item })) },
  ] };
  const set = v => ({ element(e) { e.setAttribute("content", v); } }), drop = { element(e) { e.remove(); } };
  const page = new HTMLRewriter()
    .on("head > title", { element(e) { e.setInnerContent(title); } })
    .on('meta[name="description"]', set(desc))
    .on('link[rel="canonical"]', { element(e) { e.setAttribute("href", link); } })
    .on('meta[property="og:title"]', set(`${cut(home.title, 60)}${from ? ` · ${from}` : ""}`))
    .on('meta[property="og:description"]', set(desc))
    .on('meta[property="og:url"]', set(link))
    .on('meta[property="og:image"]', set(pics[0] || `${SITE}/img/share.jpg`))
    .on('meta[property="og:image:width"]', drop).on('meta[property="og:image:height"]', drop)
    .on('meta[property="og:image:alt"]', set(`Photo of ${home.title}`))
    .on('script[type="application/ld+json"]', drop)
    .on("head", { element(e) { e.append(ldTag(ld), { html: true }); } })
    .on("main#guest", { element(e) { e.prepend(section(home, pics), { html: true }); } }) // the app takes it away when the home opens
    .transform(new Response(app.body, { headers: HTML }));
  return reply(request, page.body, HTML);
}
