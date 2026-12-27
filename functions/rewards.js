// /rewards: what hosts can earn. The frame comes from tools/site/build.py (rewards.html). Everything inside is made here from the numbers in Admin > Host rewards.
// While rewards are switched off this page doesn't exist (404), except with the owner's private preview link from Admin.
import { SITE, HTML, reply, get, esc, money, list, ldTag } from "./_lib.js";
import "../vendor/gems-1.js"; // sets GEM, the same drawing the host page uses

const rs = p => money(p, "INR");
const short = p => { const n = p / 100, t = (v, w) => `₹${+v.toFixed(2)} ${w}`; return n >= 1e7 && n % 1e5 === 0 ? t(n / 1e7, "crore") : n >= 1e5 && n % 1e3 === 0 ? t(n / 1e5, "lakh") : rs(p); };
const prize = (l, f = short) => [l.cash_paise && `${f(l.cash_paise)} cash`, l.trip_paise && `a trip worth ${f(l.trip_paise)}`].filter(Boolean).join(" and ");
const GLOW = { 1: "60,108,255", 2: "38,190,130", 3: "150,164,200" };

const CSS = `<style>
.rh{background:#0d1322;color:#fff;border:0;padding:64px 0 60px;overflow:hidden}.rh .w{display:grid;grid-template-columns:minmax(0,1.02fr) minmax(0,.98fr);gap:44px;align-items:center}.rh h1{color:#fff;font-size:clamp(38px,5.4vw,66px);text-wrap:balance}.rh .lead{text-wrap:pretty}.rh .lead{color:#c8d0e0;max-width:40ch}.rh .rhB{background:rgba(255,255,255,.12);border-color:transparent;color:#fff!important}.rhC{display:flex;gap:10px;flex-wrap:wrap}.rh :focus-visible{outline-color:#fff!important}
.rhG{list-style:none;margin:0;padding:0;display:grid;grid-template-columns:repeat(3,minmax(0,1fr));grid-template-rows:auto auto auto;gap:3px 18px;text-align:center}.rhG li{position:relative;display:grid;grid-row:span 3;grid-template-rows:subgrid;justify-items:center}.rhG li::before{content:"";position:absolute;inset:-70% -60% -30%;background:radial-gradient(closest-side,rgba(var(--g),.34),rgba(var(--g),.12) 46%,transparent)}.rhG li:nth-child(3)::before{opacity:.62}.rhG span{position:relative;display:block;width:100%;margin-bottom:14px;align-self:end}.rhG li:nth-child(1) span{width:78%}.rhG li:nth-child(2) span{width:92%}.rhG b{position:relative;font:700 21px/1.15 "Inter Tight",Inter,sans-serif;letter-spacing:-.02em}.rhG small{position:relative;color:#c8d0e0;font-size:15px;line-height:1.35}
.rcf{display:grid;grid-template-columns:minmax(0,240px) minmax(0,1fr);gap:26px;align-items:start;margin:26px 0 20px;max-width:760px}.rcf output{font-weight:700}.rcf .pr{position:relative}.rcf .pr span{position:absolute;left:14px;top:50%;transform:translateY(-50%);color:var(--mut)}.rcf .pr input{padding-left:30px}.rcf input[type=range]{min-height:48px;padding:0;border:0;background:none;box-shadow:none}.rcf label{display:flex;justify-content:space-between;gap:12px}
.rcg{list-style:none;margin:0;padding:0;display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:16px}.rcg li{border-radius:26px;padding:26px 24px;background:var(--t);color:#1b2232}.rcg .g{display:block;width:min(170px,70%);margin:0 auto 18px}.rcg h3{font-size:24px}.rcg p{margin:6px 0 0;line-height:1.45}.rcg .at{color:#4b556a;font-size:15px}.rcg .st{margin-top:14px;font-weight:600}.rcs{margin:18px 0 0;font-size:19px;line-height:1.5}
.two{display:grid;grid-template-columns:1fr 1fr;gap:16px;margin-top:24px}.two ul{list-style:none;margin:14px 0 0;padding:0;display:grid;gap:12px;line-height:1.45}.two li{display:grid;grid-template-columns:24px 1fr;gap:12px}.two li::before{content:"✓";display:grid;place-items:center;width:24px;height:24px;border-radius:50%;background:#1a7f4b;color:#fff;font:700 13px/1 Inter,sans-serif}.two .no li::before{content:"✕";background:#c9ced8;color:#1b2232}
.rsp{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:28px;margin:26px 0 0;padding:0;list-style:none;counter-reset:s}.rsp li{counter-increment:s;border-top:2px solid var(--ink);padding-top:16px}.rsp li::before{content:counter(s);display:block;font:700 34px/1 "Inter Tight",Inter,sans-serif;letter-spacing:-.03em;margin-bottom:12px}.rsp p{margin:6px 0 0;color:var(--mut)}
.rbd{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:40px;align-items:center}.rbd figure{margin:0;position:relative;border-radius:26px;overflow:hidden}.rbd img.ph{display:block;width:100%;height:auto;aspect-ratio:4/3;object-fit:cover}.rbd .bd{position:absolute;left:16px;bottom:16px;right:16px;display:flex;flex-wrap:wrap;gap:8px}.rbd .bd span{display:inline-flex;align-items:center;gap:8px;background:#fff;color:#1b2232;border-radius:99px;padding:8px 15px 8px 10px;font-weight:600;font-size:15px;box-shadow:0 6px 18px rgba(20,26,40,.2)}.rbd .bd img{width:22px;height:22px}
.rpv{background:#fff6ec;color:#5b3d10;text-align:center;padding:12px 20px;font-size:15px;line-height:1.45}
@media(max-width:860px){.rh{padding:34px 0 44px}.rh .w{grid-template-columns:minmax(0,1fr);gap:30px}.rhG{order:-1;max-width:460px;margin:0 auto;column-gap:10px}.rhG b{font-size:17px}.rhG small{font-size:13px}.rhG span{margin-bottom:10px}.rcg,.rsp,.two,.rbd{grid-template-columns:minmax(0,1fr)}.rcg li{display:grid;grid-template-columns:92px minmax(0,1fr);gap:0 18px;padding:20px;align-items:center}.rcg .g{width:92px;margin:0}.rcf{grid-template-columns:minmax(0,1fr);gap:18px}.rsp{gap:22px}.rbd{gap:22px}}@media(max-width:480px){.rhG b{font-size:15.5px}}
</style>`;

function body(P) {
  const L = P.levels, top = L.at(-1), all = L.reduce((a, l) => a + l.cash_paise + l.trip_paise, 0), rate = +P.min_rating, tint = ["#eef3ff", "#eaf8f1", "#eff1f5"];
  const Q = [
    ["Do I have to sign up for the rewards?", "No. If your home is on SkipNight, you're in. Your first finished booking starts lighting up the first gem."],
    ["Does my total ever go back to zero?", "No. It keeps adding up for as long as you host. There's no monthly target and no deadline."],
    ["Do I get every reward?", `Yes, each one once: ${list(L.map(l => prize(l)))}. That's ${short(all)} in all.`],
    ["What if my rating is low?", `The reward waits for you. It opens when your rating is ${rate} or higher, from at least ${P.min_reviews} reviews.`],
    ["Is tax taken out?", "If your rewards pass ₹20,000 in one tax year (April to March), 10% is held back as tax and paid in your name. We need your PAN for that."],
    ["Can the rewards change?", "Yes, SkipNight can change or end them. A level you've already reached is safe: you get what was promised that day."],
    ["Does it cost me anything?", "No. Listing is free, and SkipNight keeps its usual 12% of each booking. The rewards come out of that."],
  ];
  const html = `${CSS}${P.on ? "" : '<div class="rpv" role="status"><b>Preview.</b> Only people with this link can see this page. It opens for everyone when you switch rewards on.</div>'}
<section class="rh"><div class="w"><div><h1>Up to ${esc(short(top.cash_paise))} cash${top.trip_paise ? " and a trip" : ""}, for hosting well.</h1>
<p class="lead">Every finished booking lights up your next gem. When it's full, we send you cash. Your total never resets.</p>
<p class="rhC"><a class="btn pri" href="/host/#new">List your home, it's free</a><a class="btn rhB" href="#counts">What counts</a></p></div>
<ul class="rhG">${L.map((l, i) => `<li style="--g:${GLOW[i + 1]}"><span>${GEM.svg(i + 1, { p: 1 })}</span><b>${esc(l.name)}</b><small>${esc(short(l.cash_paise))}${l.trip_paise ? " and a trip" : ""}</small></li>`).join("")}</ul></div></section>
<section style="border:0"><div class="w"><h2>What would you reach?</h2>
<form class="rcf" id="rc" onsubmit="return false"><div><label for="rp">Your usual price for a booking</label><div class="pr"><span aria-hidden="true">₹</span><input id="rp" type="number" inputmode="numeric" min="100" step="100" value="4000"></div></div><div><label for="rn"><span>Bookings a month</span><output id="ro" for="rn">12</output></label><input id="rn" type="range" min="1" max="60" value="12"></div></form>
<ul class="rcg">${L.map((l, i) => `<li style="--t:${tint[i]}"><span class="g" id="rg${i}">${GEM.svg(i + 1, { p: 1, still: 1 })}</span><div><h3>${esc(l.name)}</h3><p><b>${esc(prize(l))}</b></p><p class="at">at ${esc(short(l.target_paise))} in bookings</p><p class="st" id="rt${i}"></p></div></li>`).join("")}</ul>
<p class="rcs" id="rs" aria-live="polite"></p></div></section>
<section id="counts"><div class="w"><h2>What counts</h2><div class="two"><div class="card"><h3>Adds to your total</h3><ul><li>Every finished stay that was booked and paid through SkipNight</li><li>The full price of the home and the extras, after your own discounts</li><li>All your homes together, on weekdays and weekends</li></ul></div>
<div class="card no"><h3>Doesn't add</h3><ul><li>Cancelled bookings and guests who didn't come</li><li>Bookings where the guest got money back</li><li>Guests whose ID wasn't checked, and bookings made only to get a reward</li></ul></div></div></div></section>
<section><div class="w"><h2>From full gem to your bank</h2><ol class="rsp"><li><h3>You reach a level</h3><p>You see it in your host page the moment your last booking ends, with a badge for your homes.</p></li><li><h3>We check your bookings</h3><p>A real person looks at every reward. Your rating has to be ${rate} or higher, from at least ${P.min_reviews} reviews.</p></li><li><h3>The money is sent</h3><p>Straight to your bank or UPI. You get a message with the amount and the transfer reference.</p></li></ol></div></section>
<section><div class="w rbd"><div><h2>Guests see it too</h2><p class="lead">Your level shows on every home you list, and it helps your homes show higher in search.</p></div><figure><img class="ph" src="/img/host-room.webp" alt="A bright bedroom with an open balcony door" loading="lazy" width="1600" height="1067"><div class="bd">${L.map((l, i) => `<span><img src="/img/level-${i + 1}.svg" alt="" width="22" height="22">${esc(l.name)} host</span>`).join("")}</div></figure></div></section>
<section><div class="w"><h2>Questions hosts ask</h2><div style="margin-top:16px">${Q.map(([q, a]) => `<details><summary>${esc(q)}</summary><p class="mut">${esc(a)}</p></details>`).join("")}</div>
<p class="mut" style="margin-top:22px;max-width:70ch">Rewards are for homes in India with prices in rupees. SkipNight can say no to a reward when bookings aren't real, and tells you why.</p></div></section>
<section class="rh" style="padding:56px 0"><div class="w" style="grid-template-columns:minmax(0,1fr)"><div><h2 style="color:#fff">Your first booking lights it up.</h2><p class="lead">Already on Airbnb? Paste your link and your home is ready in a few minutes.</p><a class="btn pri" href="/host/#new">List your home, it's free</a></div></div></section>`;
  // the same numbers in the browser, so the gems fill up as you drag
  const js = `<script src="/vendor/gems-1.js"></script><script>(()=>{const L=${JSON.stringify(L.map(l => [l.name, l.target_paise / 100, l.cash_paise / 100, l.trip_paise / 100])).replace(/</g, "\\u003c")},$=i=>document.getElementById(i),R=n=>"₹"+Math.round(n).toLocaleString("en-IN");document.head.insertAdjacentHTML("beforeend","<style>"+GEM.css+"</style>");
function run(){const p=Math.min(1e6,Math.max(0,+$("rp").value||0)),n=+$("rn").value,y=p*n*12;$("ro").textContent=n;let c=0,t=0;L.forEach(([k,T,C,X],i)=>{const m=p*n?Math.ceil(T/(p*n)):0,on=m&&m<=12;$("rg"+i).innerHTML=GEM.svg(i+1,{p:Math.min(1,y/T),still:1});$("rt"+i).textContent=on?"Yours in month "+m:Math.floor(y/T*100)+"% lit after a year";if(on){c+=C;t+=X}});
$("rs").textContent="In your first year: "+R(y)+" in bookings"+(c||t?" and "+[c&&R(c)+" cash",t&&"a trip worth "+R(t)].filter(Boolean).join(" and ")+" on top.":".")}
$("rc").addEventListener("input",run);run()})()</script>`;
  return { html, js, Q, title: `Host rewards: up to ${short(top.cash_paise)} cash${top.trip_paise ? " and a trip" : ""} | SkipNight`, desc: `Host on SkipNight and get ${list(L.map(l => prize(l)))}. Real cash for finished bookings, and your total never resets.` };
}

export async function onRequest({ request, env }) {
  if (!["GET", "HEAD"].includes(request.method)) return new Response("Method not allowed", { status: 405 });
  const url = new URL(request.url), key = (url.searchParams.get("preview") || "").slice(0, 64), file = p => env.ASSETS.fetch(new URL(p, url));
  let P; try { P = await get(env, "rpc/rewards_public" + (key ? "?p_key=" + encodeURIComponent(key) : "")); }
  catch (e) { return reply(request, "This page can't be reached right now. Please try again in a minute.", { "Content-Type": "text/plain; charset=utf-8", "Retry-After": "120", "X-Robots-Tag": "noindex" }, 503); }
  if (!P?.levels?.length) return reply(request, (await file("/404")).body, { ...HTML, "X-Robots-Tag": "noindex" }, 404);
  const { html, js, Q, title, desc } = body(P), set = v => ({ element(e) { e.setAttribute("content", v); } }), at = SITE + "/rewards";
  const ld = { "@context": "https://schema.org", "@graph": [{ "@type": "WebPage", name: title, description: desc, url: at, inLanguage: "en-IN" }, { "@type": "FAQPage", mainEntity: Q.map(([name, text]) => ({ "@type": "Question", name, acceptedAnswer: { "@type": "Answer", text } })) }] };
  const page = new HTMLRewriter().on("head > title", { element(e) { e.setInnerContent(title); } }).on('meta[name="description"],meta[property="og:description"]', set(desc)).on('meta[property="og:title"]', set(title))
    .on('script[type="application/ld+json"]', { element(e) { e.remove(); } }).on("head", { element(e) { e.append(`<style>${GEM.css}</style>${ldTag(ld)}`, { html: true }); } })
    .on("main", { element(e) { e.setInnerContent(html, { html: true }); e.after(js, { html: true }); } }).transform(new Response((await file("/rewards")).body, { headers: HTML }));
  return reply(request, page.body, P.on ? HTML : { ...HTML, "X-Robots-Tag": "noindex", "Cache-Control": "no-store", "Referrer-Policy": "no-referrer" });
}
