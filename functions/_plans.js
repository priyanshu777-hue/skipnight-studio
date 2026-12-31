// Shared by /rewards and /partners: which plans are on, money in words, the styles, and putting the text into the frame from tools/site/build.py
import { SITE, HTML, reply, get, money, ldTag } from "./_lib.js";
import "../vendor/gems-1.js"; // sets GEM, the same drawing the host page uses

export const GEMS = globalThis.GEM;
export const rs = p => money(p, "INR");
export const short = p => { const n = p / 100, t = (v, w) => `₹${+v.toFixed(2)} ${w}`; return n >= 1e7 && n % 1e5 === 0 ? t(n / 1e7, "crore") : n >= 1e5 && n % 1e3 === 0 ? t(n / 1e5, "lakh") : rs(p); };
export const prize = (l, f = short) => [l.cash_paise && `${f(l.cash_paise)} cash`, l.trip_paise && `a trip worth ${f(l.trip_paise)}`].filter(Boolean).join(" and ");
export const pc = v => +(+v).toFixed(2) + "%";
export const hostPlans = P => !!(P && (P.on || P.starter || P.own || P.invite || P.champ)); // is there anything to show on /rewards?

// What everyone may see, and what the owner's private preview link from Admin shows on top of it
export async function plans(env, url) {
  const key = (url.searchParams.get("preview") || "").slice(0, 64), q = "rpc/rewards_public";
  const [now, all] = await Promise.all([get(env, q), key ? get(env, q + "?p_key=" + encodeURIComponent(key)) : null]);
  return { P: all || now || {}, preview: !!all && JSON.stringify(all) !== JSON.stringify(now) };
}

export const CSS = `<style>
.rh{background:#0d1322;color:#fff;border:0;padding:64px 0 60px;overflow:hidden}.rh .w{display:grid;grid-template-columns:minmax(0,1.02fr) minmax(0,.98fr);gap:44px;align-items:center}.rh h1{color:#fff;font-size:clamp(38px,5.4vw,66px);text-wrap:balance}.rh .lead{text-wrap:pretty}.rh .lead{color:#c8d0e0;max-width:40ch}.rh .rhB{background:rgba(255,255,255,.12);border-color:transparent;color:#fff!important}.rhC{display:flex;gap:10px;flex-wrap:wrap}.rh :focus-visible{outline-color:#fff!important}.rh .w.solo{grid-template-columns:minmax(0,1fr)}
.rcf{display:grid;grid-template-columns:minmax(0,240px) minmax(0,1fr);gap:26px;align-items:start;margin:26px 0 20px;max-width:760px}.rcf output{font-weight:700}.pr{position:relative}.pr span{position:absolute;left:14px;top:50%;transform:translateY(-50%);color:var(--mut)}.pr input{padding-left:30px}.rcf input[type=range],.pcf input[type=range]{min-height:48px;padding:0;border:0;background:none;box-shadow:none}.rcf label,.pcf .sl{display:flex;justify-content:space-between;gap:12px}
.two{display:grid;grid-template-columns:1fr 1fr;gap:16px;margin-top:24px}.two ul{list-style:none;margin:14px 0 0;padding:0;display:grid;gap:12px;line-height:1.45}.two li{display:grid;grid-template-columns:24px 1fr;gap:12px}.two li::before{content:"✓";display:grid;place-items:center;width:24px;height:24px;border-radius:50%;background:#1a7f4b;color:#fff;font:700 13px/1 Inter,sans-serif}.two .no li::before{content:"✕";background:#c9ced8;color:#1b2232}
.rsp{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:28px;margin:26px 0 0;padding:0;list-style:none;counter-reset:s}.rsp li{counter-increment:s;border-top:2px solid var(--ink);padding-top:16px}.rsp li::before{content:counter(s);display:block;font:700 34px/1 "Inter Tight",Inter,sans-serif;letter-spacing:-.03em;margin-bottom:12px}.rsp p{margin:6px 0 0;color:var(--mut)}
.rpv{background:#fff6ec;color:#5b3d10;text-align:center;padding:12px 20px;font-size:15px;line-height:1.45}
@media(max-width:860px){.rh{padding:34px 0 44px}.rh .w{grid-template-columns:minmax(0,1fr);gap:30px}.rsp,.two{grid-template-columns:minmax(0,1fr)}.rcf{grid-template-columns:minmax(0,1fr);gap:18px}.rsp{gap:22px}}
</style>`;
export const banner = preview => preview ? '<div class="rpv" role="status"><b>Preview.</b> Only people with this link can see this page. It shows every plan, also the ones that are switched off.</div>' : "";

// Opens /rewards or /partners: 404 while there's nothing to show, never kept or indexed when it's a preview
export async function planPage({ request, env }, name, make) {
  if (!["GET", "HEAD"].includes(request.method)) return new Response("Method not allowed", { status: 405 });
  const url = new URL(request.url), file = p => env.ASSETS.fetch(new URL(p, url));
  let p; try { p = await plans(env, url); }
  catch (e) { return reply(request, "This page can't be reached right now. Please try again in a minute.", { "Content-Type": "text/plain; charset=utf-8", "Retry-After": "120", "X-Robots-Tag": "noindex" }, 503); }
  const page = await make(p.P, p.preview);
  if (!page) return reply(request, (await file("/404")).body, { ...HTML, "X-Robots-Tag": "noindex" }, 404);
  const { html, js, Q, title, desc } = page, set = v => ({ element(e) { e.setAttribute("content", v); } }), at = SITE + "/" + name;
  const ld = { "@context": "https://schema.org", "@graph": [{ "@type": "WebPage", name: title, description: desc, url: at, inLanguage: "en-IN" }, { "@type": "FAQPage", mainEntity: Q.map(([q, text]) => ({ "@type": "Question", name: q, acceptedAnswer: { "@type": "Answer", text } })) }] };
  const out = new HTMLRewriter().on("head > title", { element(e) { e.setInnerContent(title); } }).on('meta[name="description"],meta[property="og:description"]', set(desc)).on('meta[property="og:title"]', set(title))
    .on('script[type="application/ld+json"]', { element(e) { e.remove(); } }).on("head", { element(e) { e.append(`<style>${GEMS.css}</style>${ldTag(ld)}`, { html: true }); } })
    .on("main", { element(e) { e.setInnerContent(html, { html: true }); e.after(js, { html: true }); } }).transform(new Response((await file("/" + name)).body, { headers: HTML }));
  return reply(request, out.body, p.preview ? { ...HTML, "X-Robots-Tag": "noindex", "Cache-Control": "no-store", "Referrer-Policy": "no-referrer" } : HTML);
}
