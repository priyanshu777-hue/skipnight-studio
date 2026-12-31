// Shared by /rewards, /rewards-terms and /partners: which plans are on, money in words, the styles, and putting the text into the frame from tools/site/build.py
import { SITE, HTML, reply, get, money, ldTag } from "./_lib.js";
import "../vendor/gems-1.js"; // sets GEM, the same drawing the host page uses
import "../vendor/stage-1.js"; // sets STAGE: the big gem with the road below it, and the gift envelope

export const GEMS = globalThis.GEM, STAGE = globalThis.STAGE;
export const rs = p => money(p, "INR");
export const short = STAGE.short; // ₹2 lakh
export const prize = (l, f = short) => [l.cash_paise && `${f(l.cash_paise)} cash`, l.trip_paise && `a trip worth ${f(l.trip_paise)}`].filter(Boolean).join(" and ");
export const pc = v => +(+v).toFixed(2) + "%";
export const num = n => (+n || 0).toLocaleString("en-IN");
export const hostPlans = P => !!(P && (P.on || P.starter || P.own || P.invite || P.champ || P.join)); // is there anything to show on /rewards?
// the rewards on the road, from the first one up. g is the gem
export const stops = P => [...(P.starter ? [{ g: 0, name: P.starter.name, target: P.starter.target_paise, cash: P.starter.cash_paise, trip: 0 }] : []), ...(P.levels || []).map((l, i) => ({ g: i + 1, name: l.name, target: l.target_paise, cash: l.cash_paise, trip: l.trip_paise || 0 }))];

// What everyone may see, and what the owner's private preview link from Admin shows on top of it
export async function plans(env, url) {
  const key = (url.searchParams.get("preview") || "").slice(0, 64), q = "rpc/rewards_public";
  const [now, all] = await Promise.all([get(env, q), key ? get(env, q + "?p_key=" + encodeURIComponent(key)) : null]);
  return { P: all || now || {}, preview: !!all && JSON.stringify(all) !== JSON.stringify(now) };
}

export const CSS = `<style>
.rh{background:#0b0f1a;color:#fff;border:0;padding:56px 0}.rh h1,.rh h2{color:#fff}.rh h1{font-size:clamp(38px,5.4vw,66px);text-wrap:balance}.rh .lead{color:rgba(255,255,255,.88);max-width:40ch;text-wrap:pretty}.rh .btn:not(.pri){background:rgba(255,255,255,.14);border-color:transparent;color:#fff!important}.rh :focus-visible{outline-color:#fff!important}.rhC{display:flex;gap:10px;flex-wrap:wrap}.fine{font-size:15px;line-height:1.5;color:var(--mut)}.rh .fine{color:rgba(255,255,255,.86);margin:16px 0 0}.fine a{white-space:nowrap;color:inherit;font-weight:600;text-underline-offset:3px}
.pr{position:relative}.pr span{position:absolute;left:14px;top:50%;transform:translateY(-50%);color:var(--mut)}.pr input{padding-left:30px}.rcf input[type=range],.pcf input[type=range]{min-height:48px;padding:0;border:0;background:none;box-shadow:none}.rcf .sl,.pcf .sl{display:flex;justify-content:space-between;gap:12px}
.two{display:grid;grid-template-columns:1fr 1fr;gap:16px;margin-top:24px}.two ul{list-style:none;margin:14px 0 0;padding:0;display:grid;gap:12px;line-height:1.45}.two li{display:grid;grid-template-columns:24px 1fr;gap:12px}.two li::before{content:"✓";display:grid;place-items:center;width:24px;height:24px;border-radius:50%;background:#1a7f4b;color:#fff;font:700 13px/1 Inter,sans-serif}.two .no li::before{content:"✕";background:#c9ced8;color:#1b2232}
.rsp{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:28px;margin:26px 0 0;padding:0;list-style:none;counter-reset:s}.rsp li{counter-increment:s;border-top:2px solid var(--ink);padding-top:16px}.rsp li::before{content:counter(s);display:block;font:700 34px/1 "Inter Tight",Inter,sans-serif;letter-spacing:-.03em;margin-bottom:12px}.rsp p{margin:6px 0 0;color:var(--mut)}
main details summary{display:flex;justify-content:space-between;gap:18px;list-style:none;line-height:1.4}main summary::-webkit-details-marker{display:none}main summary::after{content:"+";flex:none;font:500 24px/1 Inter,sans-serif}main details[open] summary::after{content:"−"}main details p{margin:10px 0 2px;max-width:70ch}
.rpv{background:#fff6ec;color:#5b3d10;text-align:center;padding:12px 20px;font-size:15px;line-height:1.45}
@media(max-width:860px){.rh{padding:40px 0}.rsp,.two{grid-template-columns:minmax(0,1fr)}.rsp{gap:22px}}@media(max-width:560px){.rhC .btn{flex:1 1 100%}}
</style>`;
// the panel about the rewards for the city pages and the blog. It's complete without scripts and comes alive with them
export const panel = (rw, title) => { const N = rw && STAGE.plan(rw); return !STAGE.any(N) ? "" : `<style>${GEMS.css}${STAGE.css}${STAGE.promoCss}</style><div id="prw">${STAGE.promo(N, { title })}</div><script src="/vendor/gems-1.js" defer></script><script src="/vendor/stage-1.js" defer></script><script>addEventListener("DOMContentLoaded",()=>window.STAGE&&STAGE.promoMount(document.querySelector("#prw .pro"),${JSON.stringify(N).replace(/</g, "\\u003c")}))</script>`; };
export const WORDS = "2026-12-31"; // the day the words on /rewards, /rewards-terms and /partners last changed, for the sitemap. The numbers have their own day (rewards_public().since)
export const banner = preview => preview ? '<div class="rpv" role="status"><b>Preview.</b> Only people with this link can see this page. It shows every plan, also the ones that are switched off.</div>' : "";

// Opens /rewards, /rewards-terms or /partners. While there's nothing to show, /rewards leads to /host and /partners is a 404. A preview is never kept or indexed.
// make() gives { html, js, Q (questions), title, desc, crumbs, image }
export async function planPage({ request, env }, name, make) {
  if (!["GET", "HEAD"].includes(request.method)) return new Response("Method not allowed", { status: 405 });
  const url = new URL(request.url), file = p => env.ASSETS.fetch(new URL(p, url));
  let p; try { p = await plans(env, url); }
  catch (e) { return reply(request, "This page can't be reached right now. Please try again in a minute.", { "Content-Type": "text/plain; charset=utf-8", "Retry-After": "120", "X-Robots-Tag": "noindex" }, 503); }
  const page = await make(p.P, p.preview);
  if (!page && name === "rewards") return new Response(null, { status: 302, headers: { Location: "/host", "Cache-Control": "no-store", "X-Robots-Tag": "noindex" } }); // closed: old links still lead somewhere useful
  if (!page) return reply(request, (await file("/404")).body, { ...HTML, "X-Robots-Tag": "noindex" }, 404);
  const { html, js = "", Q = [], title, desc, crumbs = [], image } = page, set = v => ({ element(e) { e.setAttribute("content", v); } }), at = SITE + "/" + name;
  const ld = { "@context": "https://schema.org", "@graph": [{ "@type": "WebPage", name: title, description: desc, url: at, inLanguage: "en-IN", ...(p.P.since ? { dateModified: p.P.since } : {}), ...(image ? { primaryImageOfPage: { "@type": "ImageObject", url: SITE + image, width: 1200, height: 630 } } : {}) },
    ...(Q.length ? [{ "@type": "FAQPage", mainEntity: Q.map(([q, text]) => ({ "@type": "Question", name: q, acceptedAnswer: { "@type": "Answer", text } })) }] : []),
    { "@type": "BreadcrumbList", itemListElement: [["SkipNight", "/"], ...crumbs].map(([n, u], i) => ({ "@type": "ListItem", position: i + 1, name: n, item: SITE + u })) }] };
  const out = new HTMLRewriter().on("head > title", { element(e) { e.setInnerContent(title); } }).on('meta[name="description"],meta[property="og:description"]', set(desc)).on('meta[property="og:title"]', set(title))
    .on('script[type="application/ld+json"]', { element(e) { e.remove(); } }).on("head", { element(e) { e.append(ldTag(ld), { html: true }); } })
    .on("main", { element(e) { e.setInnerContent(html, { html: true }); e.after(js, { html: true }); } });
  if (image) out.on('meta[property="og:image"]', set(SITE + image));
  const res = out.transform(new Response((await file("/" + name)).body, { headers: HTML }));
  return reply(request, res.body, p.preview ? { ...HTML, "X-Robots-Tag": "noindex", "Cache-Control": "no-store", "Referrer-Policy": "no-referrer" } : HTML);
}
