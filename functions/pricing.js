// /pricing: the fixed text comes from tools/site/legal.py, the homes and their prices right now are put in here
import { HTML, reply, liveHomes, homePath, esc, money, placeOf } from "./_lib.js";

export async function onRequest({ request, env }) {
  const file = await env.ASSETS.fetch(new URL("/pricing", request.url));
  let homes; try { homes = (await liveHomes(env)).filter(h => h.prices.length).slice(0, 50); } catch (e) { homes = []; }
  if (!file.ok || !homes.length) return reply(request, file.body, HTML, file.status);
  const cell = (h, n) => { const p = h.prices.find(x => x.hours === n); return `<td>${p ? money(p.price_paise, h.currency) : "–"}</td>`; };
  const table = `<table><thead><tr><th>Home</th><th>3 hours</th><th>6 hours</th><th>12 hours</th></tr></thead><tbody>${homes.map(h => `<tr><th><a href="${homePath(h)}">${esc(h.title)}</a><br><span class="mut" style="font-weight:400">${esc(placeOf(h))}${h.weekend_adjust_pct > 0 ? `. ${h.weekend_adjust_pct}% more on Fridays and Saturdays` : ""}</span></th>${[3, 6, 12].map(n => cell(h, n)).join("")}</tr>`).join("")}</tbody></table><p>These are the hosts' prices in Indian rupees. SkipNight's 8% service fee is added before you pay.</p>`;
  return reply(request, new HTMLRewriter().on("#live", { element(e) { e.setInnerContent(table, { html: true }); } }).transform(new Response(file.body, { headers: HTML })).body, HTML);
}
