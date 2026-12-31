// /partners: photographers, decorators and planners get a share when their customer books a home. The frame comes from tools/site/build.py (partners.html).
// While the partner plan is off this page doesn't exist (404), except with the owner's private preview link from Admin.
import { esc, list, liveHomes } from "./_lib.js";
import { CSS as BASE, banner, pc, planPage, rs } from "./_plans.js";

const CSS = BASE + `<style>
.ph1 h1{text-wrap:balance}.pcf .out{display:grid;gap:4px}.pcf .big{font-size:46px;line-height:1.05}.pcf>div+div{margin-top:16px}.pcf .sl output{font-weight:700}
.pwho{list-style:none;margin:26px 0 0;padding:0;border-top:1px solid var(--line)}.pwho li{display:grid;grid-template-columns:minmax(0,260px) minmax(0,1fr);gap:6px 28px;padding:18px 0;border-bottom:1px solid var(--line);align-items:baseline}.pwho b{font:700 23px/1.15 "Inter Tight",Inter,sans-serif;letter-spacing:-.025em}.pwho span{color:var(--mut);line-height:1.5}
@media(max-width:700px){.pwho li{grid-template-columns:minmax(0,1fr)}}
</style>`;

const WHO = [["Photographers", "A bright home for a shoot, for three hours instead of a whole day."], ["Decorators", "Your customer has the idea but no place. Send them one you can decorate."], ["Event planners", "Birthdays, small parties and get-togethers in a private home, without paying for the night."],
  ["Caterers and cake makers", "They already ordered the food. Now they need a table to put it on."], ["Make-up artists", "Getting ready together, before the wedding or the shoot."]];

const make = env => async (P, preview) => {
  if (!P.partner) return null;
  const pct = +P.partner.pct, x = p => rs(p * pct / 100);
  const cities = [...new Set((await liveHomes(env).catch(() => [])).map(h => h.metro?.name || h.city).filter(Boolean))].sort();
  const Q = [
    ["Does my customer pay more?", "No. The price is the same with or without your link."],
    ["When do I get my money?", "Your share counts when the visit is over and the guest's ID has been checked. Once ₹500 or more is due, we send it to your bank or UPI."],
    [`Is it always ${pc(pct)}?`, `Almost. Your share is never more than half of what SkipNight earns from a booking, so it can be a little smaller when your customer uses a discount code.`],
    ["Is tax taken out?", "If you get more than ₹20,000 in one tax year (April to March), 2% is held back as tax and paid in your name. We need your PAN for that."],
    ["What do I see about my customers?", "The day and the price of each booking. Not their name, and not which home it was."],
    ["Can I be a host too?", "Yes, with the same account. Bookings at your own homes don't count for your partner link."],
    ["What isn't allowed?", "Spam, ads or pages that pretend to be SkipNight, and booking through your own link. We pause links that do that and tell you why."],
    ["Can the share change?", "Yes, SkipNight can change or end it. Bookings that are already made keep the share they were made with."],
  ];
  const html = `${CSS}${banner(preview)}
<div class="w hero ph1"><div><h1>Get ${pc(pct)} when your customer books a home.</h1>
<p class="lead">You take the photos, plan the party or bring the cake. When your customer needs a place for it, send them your SkipNight link. They book, you earn.</p>
<p class="rhC"><a class="btn pri" href="/#partner">Get your link, it's free</a><a class="btn" href="#counts">What counts</a></p></div>
<form class="card pcf" id="pc" aria-labelledby="pt" onsubmit="return false"><h2 id="pt" style="font-size:24px">What could you earn?</h2>
<div style="margin-top:14px"><label for="pp">Price of a booking</label><div class="pr"><span aria-hidden="true">₹</span><input id="pp" type="number" inputmode="numeric" min="100" step="100" value="4000" style="background:#fff"></div></div>
<div><label class="sl" for="pn"><span>Customers who book, each month</span><output id="po" for="pn">6</output></label><input id="pn" type="range" min="1" max="40" value="6"></div>
<div class="out" aria-live="polite"><span class="mut">About per month</span><b class="big" id="pm">${x(4e5 * 6)}</b><span class="mut"><span id="pe">${x(4e5)}</span> for each booking</span></div></form></div>
<section><div class="w"><h2>Made for people who bring people together</h2><ul class="pwho">${WHO.map(([a, b]) => `<li><b>${esc(a)}</b><span>${esc(b)}</span></li>`).join("")}</ul>
${cities.length ? `<p class="mut" style="margin:20px 0 0">Homes are open in ${esc(list(cities))} right now. New cities open one at a time. <a href="/hourly-stays/">See the cities</a></p>` : ""}</div></section>
<section><div class="w"><h2>How it works</h2><ol class="rsp"><li><h3>Get your link</h3><p>Join with your business name. It takes a minute and costs nothing.</p></li><li><h3>Send it to your customers</h3><p>On WhatsApp, in your bio, or as a QR code on your card.</p></li><li><h3>Get paid</h3><p>You see every booking on your Partner page. From ₹500, we send the money to your bank or UPI.</p></li></ol></div></section>
<section id="counts"><div class="w"><h2>What counts</h2><div class="two"><div class="card"><h3>You get your share for</h3><ul><li>Customers who open your link before their first SkipNight booking</li><li>Every booking they make in the next 12 months, once the visit is over</li><li>The price of the home and the extras</li></ul></div>
<div class="card no"><h3>You don't for</h3><ul><li>Cancelled bookings, no-shows and refunds</li><li>Your own bookings, and bookings at your own home</li><li>Homes your customer reached through that host's own link</li></ul></div></div></div></section>
<section><div class="w"><h2>Questions partners ask</h2><div style="margin-top:16px">${Q.map(([q, a]) => `<details><summary>${esc(q)}</summary><p class="mut">${esc(a)}</p></details>`).join("")}</div></div></section>
<section class="rh" style="padding:56px 0"><div class="w solo"><div><h2 style="color:#fff">Your next customer needs a place.</h2><p class="lead">Have your link ready before they ask.</p><a class="btn pri" href="/#partner">Get your link, it's free</a></div></div></section>`;
  const js = `<script>(()=>{const $=i=>document.getElementById(i),R=n=>"₹"+Math.round(n).toLocaleString("en-IN");function run(){const e=Math.min(1e6,Math.max(0,+$("pp").value||0))*${pct}/100,n=+$("pn").value;$("po").textContent=n;$("pe").textContent=R(e);$("pm").textContent=R(e*n)}$("pc").addEventListener("input",run);run()})()</script>`;
  return { html, js, Q, title: `Partners: get ${pc(pct)} when your customer books | SkipNight`, desc: `For photographers, decorators and event planners in India: share your SkipNight link and get ${pc(pct)} when your customer books a private home by the hour.` };
};

export const onRequest = ctx => planPage(ctx, "partners", make(ctx.env));
