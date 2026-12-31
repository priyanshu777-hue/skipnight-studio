// /sitemap.xml: every fixed page, plus the homes, open cities and blog posts that are live right now, with the day each one last changed.
import { SITE, CITIES, reply, get, liveHomes, homesNear, homePath } from "./_lib.js";
import { WORDS, hostPlans } from "./_plans.js";
const xml = s => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
const day = d => d ? new Date(d).toISOString().slice(0, 10) : "", last = (...d) => d.filter(Boolean).sort().at(-1) || "";

export async function onRequest({ request, env }) {
  if (!["GET", "HEAD"].includes(request.method)) return new Response("Method not allowed", { status: 405 });
  let fixed, homes, posts, rw;
  try {
    [fixed, homes, posts, rw] = await Promise.all([
      env.ASSETS.fetch(new URL("/sitemap-pages.txt", request.url)).then(r => r.text()).then(t => t.split("\n").map(x => x.trim().split(" ")).filter(x => x[0].startsWith("/"))), // "/page 2026-12-25"
      liveHomes(env), get(env, "blog_posts?select=slug,created_at,updated_at&published=eq.true&order=created_at.desc&limit=5000"), get(env, "rpc/rewards_public").catch(() => null)]);
  } catch (e) { return new Response("Try again in a minute", { status: 503, headers: { "Retry-After": "120" } }); } // half a list would look like deleted pages
  const urls = new Map(), newest = last(...homes.map(h => day(h.updated_at)));
  for (const [path, d] of fixed) {
    const c = CITIES.find(x => path === "/hourly-stays/" + x.slug), near = c && homesNear(homes, c);
    if (c && !near.length) continue;
    urls.set(path, { d: c ? last(d, ...near.map(h => day(h.updated_at))) : path === "/hourly-stays/" ? last(d, newest) : path === "/blog/" ? last(d, ...posts.map(p => day(p.updated_at || p.created_at))) : d });
  }
  const changed = last(WORDS, rw?.since);
  if (hostPlans(rw)) urls.set("/rewards", { d: changed, pics: [SITE + "/img/share-rewards.jpg"] }); // only while a plan for hosts is switched on
  urls.set("/rewards-terms", { d: changed });
  if (rw?.partner) urls.set("/partners", { d: changed });
  for (const h of homes) urls.set(homePath(h), { d: day(h.updated_at || h.created_at), pics: (h.photos || []).filter(p => /^https:\/\//.test(p)).slice(0, 10) });
  for (const p of posts) urls.set(`/blog/${encodeURIComponent(p.slug)}`, { d: day(p.updated_at || p.created_at) });
  const body = `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">\n${[...urls].map(([u, { d, pics = [] }]) => `  <url><loc>${xml(SITE + u)}</loc>${d ? `<lastmod>${d}</lastmod>` : ""}${pics.map(p => `<image:image><image:loc>${xml(p)}</image:loc></image:image>`).join("")}</url>`).join("\n")}\n</urlset>\n`;
  return reply(request, body, { "Content-Type": "application/xml; charset=utf-8", "Cache-Control": "public, max-age=600" });
}
