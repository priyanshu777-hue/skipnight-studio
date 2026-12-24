// /sitemap.xml: every fixed page plus the homes and blog posts that are live right now.
const SITE = "https://skipnight.com";
const SB_URL = "https://nohqxxsqeckqgegdoorb.supabase.co";
const SB_KEY = "sb_publishable_ujWXK3TI9H-oRcdvlvjVMw_0hC1FzAn"; // public key, same one the pages use
const slugOf = t => String(t || "home").toLowerCase().normalize("NFKD").replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 60) || "home";
const xml = s => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

export async function onRequest({ request, env }) {
  if (!["GET", "HEAD"].includes(request.method)) return new Response("Method not allowed", { status: 405 });
  const get = q => fetch(`${env.SB_URL || SB_URL}/rest/v1/${q}`, { headers: { apikey: SB_KEY }, signal: AbortSignal.timeout(5000) }).then(r => r.ok ? r.json() : []).catch(() => []);
  const [fixed, homes, posts] = await Promise.all([
    env.ASSETS.fetch(new URL("/sitemap-pages.txt", request.url)).then(r => r.ok ? r.text() : "/").then(t => t.split("\n").map(x => x.trim()).filter(x => x.startsWith("/"))),
    get("listings?select=id,title&status=eq.listed&is_sample=eq.false&order=created_at.desc&limit=5000"),
    get("blog_posts?select=slug,static&published=eq.true&order=created_at.desc&limit=2000"),
  ]);
  const urls = [...new Set([...fixed, ...homes.map(h => `/h/${slugOf(h.title)}-${h.id.slice(0, 8)}`), ...posts.map(p => p.static ? `/blog/${p.slug}` : `/blog/post?s=${encodeURIComponent(p.slug)}`)])];
  const body = `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls.map(u => `  <url><loc>${xml(SITE + u)}</loc></url>`).join("\n")}\n</urlset>\n`;
  return new Response(request.method === "HEAD" ? null : body, { headers: { "Content-Type": "application/xml; charset=utf-8", "Cache-Control": "public, max-age=3600" } });
}
