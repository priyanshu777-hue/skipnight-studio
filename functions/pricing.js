// /pricing: the fixed text comes from tools/site/legal.py, the homes and their prices right now are put in here
import { HTML, reply, get, liveHomes, homePath, esc, money, placeOf } from "./_lib.js";
import { pc } from "./_plans.js";

export async function onRequest({ request, env }) {
  const file = await env.ASSETS.fetch(new URL("/pricing", request.url));
  const [all, rw] = await Promise.all([liveHomes(env).catch(() => []), get(env, "rpc/rewards_public").catch(() => null)]), homes = all.filter(h => h.prices.length).slice(0, 50), own = rw?.own;
  if (!file.ok || !homes.length && !own) return reply(request, file.body, HTML, file.status);
  const cell = (h, n) => { const p = h.prices.find(x => x.hours === n); return `<td>${p ? money(p.price_paise, h.currency) : "–"}</td>`; };
  const table = `<table><thead><tr><th>Home</th><th>3 hours</th><th>6 hours</th><th>12 hours</th></tr></thead><tbody>${homes.map(h => `<tr><th><a href="${homePath(h)}">${esc(h.title)}</a><br><span class="mut" style="font-weight:400">${esc(placeOf(h))}${h.weekend_adjust_pct > 0 ? `. ${h.weekend_adjust_pct}% more on Fridays and Saturdays` : ""}</span></th>${[3, 6, 12].map(n => cell(h, n)).join("")}</tr>`).join("")}</tbody></table><p>These are the hosts' prices in Indian rupees. SkipNight's 8% service fee is added before you pay.</p>`;
  const page = new HTMLRewriter();
  if (homes.length) page.on("#live", { element(e) { e.setInnerContent(table, { html: true }); } });
  if (own) page.on("#own", { element(e) { e.setInnerContent(`On guests a host brings through their own link, the host pays ${pc(own.pct)} instead of ${pc(own.normal)}, and the guest pays only the service fee online.`); } });
  return reply(request, page.transform(new Response(file.body, { headers: HTML })).body, HTML);
}
