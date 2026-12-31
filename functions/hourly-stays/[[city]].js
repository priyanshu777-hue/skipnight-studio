// /hourly-stays and /hourly-stays/<city>: the fixed text comes from tools/site/build.py, the homes are put in here.
// A city without a single open home shows the "tell me first" form and isn't offered to Google: a page that promises homes we don't have helps nobody.
import { SITE, HTML, CITIES, reply, get, liveHomes, homesNear, homePath, esc, money, list, priceText, about, costs, extraCosts, offers } from "../_lib.js";
import { panel } from "../_plans.js";

const card = h => { const p = h.prices[0], pic = (h.photos || []).find(x => /^https:\/\//.test(x)); return `<a class="home" href="${homePath(h)}"><div class="ph">${pic ? `<img src="${esc(pic)}" alt="${esc(h.title)}, ${esc(h.city)}" loading="lazy">` : ""}</div><h3 style="margin-top:10px">${esc(h.title)}</h3><p class="mut" style="margin:4px 0">${esc(h.city)}${p ? ` · ${money(p.price_paise, h.currency)} for ${p.hours} hours` : ""}${h.review_count ? ` · ★ ${(+h.rating_avg).toFixed(1)}` : ""}</p>${h.month_host ? '<p style="margin:0;font-weight:600;font-size:15px">Host of the month</p>' : ""}</a>`; };
const facts = h => `<p>${esc(about(h)).replace(esc(h.title), `<b><a href="${homePath(h)}">${esc(h.title)}</a></b>`)}</p><p>${esc(costs(h))}</p>`;
// answers that change with the homes, so nobody has to keep them up to date by hand
const cheapest = homes => homes.filter(h => h.prices.length).sort((a, b) => a.prices[0].price_paise - b.prices[0].price_paise)[0];
const faq = (name, homes) => {
  const low = cheapest(homes), big = [...homes].sort((a, b) => (b.max_guests || 0) - (a.max_guests || 0))[0], pools = homes.filter(h => (h.amenities || []).includes("pool"));
  return [[`Can I rent a private home in ${name} for just a few hours?`, `Yes. ${homes.length === 1 ? `One home is open right now: ${homes[0].title}.` : `${homes.length} homes are open right now, including ${list(homes.slice(0, 3).map(h => h.title))}.`} You can book for 3, 6 or 12 hours and you choose the start time.`],
    low && [`How much does a private home by the hour cost in ${name}?`, `Prices start at ${priceText(low)} at ${low.title}. ${extraCosts(low)}`],
    big?.max_guests && [`How many people can come?`, `Every home has its own limit. ${big.title} takes up to ${big.max_guests} guests.`],
    pools.length && [`Is there a place with a pool in ${name} that I can book by the hour?`, `Yes: ${list(pools.slice(0, 5).map(h => h.title))}.`]].filter(Boolean);
};

export async function onRequest({ request, env, params }) {
  const url = new URL(request.url), slug = [].concat(params.city || []).join("/"), c = CITIES.find(x => x.slug === slug);
  if (!["GET", "HEAD"].includes(request.method) || slug && !c) return env.ASSETS.fetch(request); // /lucknow.html goes to /lucknow, an unknown city is a normal 404
  const file = await env.ASSETS.fetch(new URL("/hourly-stays/" + slug, url));
  let homes, posts, rw; try { [homes, posts, rw] = await Promise.all([liveHomes(env), get(env, "blog_posts?select=slug&published=eq.true&limit=500"), get(env, "rpc/rewards_public").catch(() => null)]); } catch (e) { return reply(request, file.body, HTML); } // can't check: the page links to the full list
  const page = new HTMLRewriter(), headers = { ...HTML }, own = panel(rw, c ? `Have a home in ${c.name}?` : "Have a home in one of these cities?");
  if (own) page.on("#hostp", { element(e) { e.replace(own, { html: true }); } }); // what hosts get, with the numbers of today

  if (!c) page.on("[data-city]", { element(e) { const n = homesNear(homes, CITIES.find(x => x.slug === e.getAttribute("data-city"))).length; e.setInnerContent(n ? `${n} home${n === 1 ? "" : "s"} open now` : "Not open yet. Be the first to know"); } });
  else {
    page.on('a[href^="/blog/"]', { element(e) { const s = e.getAttribute("href").slice(6); if (s && !posts.some(p => p.slug === s)) e.remove(); } }); // hidden in Admin
    const here = homesNear(homes, c), at = `${SITE}/hourly-stays/${slug}`, low = cheapest(here), Q = here.length ? faq(c.name, here) : [];
    if (here.length) page.on("#wl", { element(e) { e.remove(); } }).on('meta[name="description"],meta[property="og:description"]', { element(e) { e.setAttribute("content", `${here.length === 1 ? "A private home" : `${here.length} private homes`} in ${c.name} to rent for 3, 6 or 12 hours${low ? `, from ${money(low.prices[0].price_paise, low.currency)}` : ""}. Good for ${c.uses}. No deposit, and you pay the host at the door.`); } })
      .on("#homes", { element(e) { e.setInnerContent(here.slice(0, 24).map(card).join(""), { html: true }); } })
      .on("#facts", { element(e) { e.setInnerContent(here.slice(0, 6).map(facts).join(""), { html: true }); e.removeAttribute("hidden"); } })
      .on("#faq", { element(e) { e.prepend(Q.map(([q, a]) => `<details><summary>${esc(q)}</summary><p class="mut">${esc(a)}</p></details>`).join(""), { html: true }); } });
    else { headers["X-Robots-Tag"] = "noindex, follow"; page.on("#homes", { element(e) { e.remove(); } }).on("#wl", { element(e) { e.removeAttribute("hidden"); } }); }
    // the page already carries its fixed questions as data for search engines: add the homes and the answers above to it
    let ld = "";
    if (here.length) page.on('script[type="application/ld+json"]', { text(t) {
      ld += t.text; if (!t.lastInTextNode) return t.remove();
      const o = JSON.parse(ld), F = o["@graph"].find(x => x["@type"] === "FAQPage"); F.mainEntity.unshift(...Q.map(([name, text]) => ({ "@type": "Question", name, acceptedAnswer: { "@type": "Answer", text } })));
      o["@graph"].push({ "@type": "ItemList", name: `Private homes by the hour in ${c.name}`, url: at, numberOfItems: here.length, itemListElement: here.slice(0, 24).map((h, i) => ({ "@type": "ListItem", position: i + 1, url: SITE + homePath(h), item: { "@type": "Product", name: h.title, description: about(h), url: SITE + homePath(h), image: (h.photos || []).filter(x => /^https:/.test(x)).slice(0, 3), offers: offers(h, SITE + homePath(h)) } })) });
      t.replace(JSON.stringify(o).replace(/</g, "\\u003c"), { html: true });
    } });
  }
  return reply(request, page.transform(new Response(file.body, { headers })).body, headers);
}
