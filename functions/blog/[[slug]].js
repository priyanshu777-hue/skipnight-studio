// /blog and /blog/<name>: every post lives in the database (Admin > Blog) and gets a real page here, so Google and AI apps can read it.
// The frame around the text comes from tools/site/build.py: blog/index.html and blog/post.html
import { SITE, HTML, reply, get, render, esc, cut, ldTag } from "../_lib.js";
import { panel } from "../_plans.js";
const MOVED = { "pool-day-ideas-delhi": "pool-day-ideas-lucknow" };
const day = d => new Date(d).toLocaleDateString("en-GB", { day: "numeric", month: "short", year: "numeric", timeZone: "Asia/Kolkata" });
const mins = b => Math.max(1, Math.round(String(b || "").split(/\s+/).length / 200)), picOf = p => /^https:\/\//.test(p.cover || "") ? p.cover : "";
const cover = p => picOf(p) ? `<img src="${esc(p.cover)}" alt="" style="width:100%;height:100%;object-fit:cover;border-radius:14px">` : esc(p.cover || "📝");
const card = (p, full) => `<a class="bcard" href="/blog/${esc(p.slug)}">${full ? `<span class="bcov">${cover(p)}</span>` : ""}<span class="mut">${day(p.created_at)} · ${mins(p.body)} min read</span><h3>${esc(p.title)}</h3>${full ? `<p class="mut">${esc(p.excerpt)}</p>` : ""}</a>`;

export async function onRequest({ request, env, params }) {
  const url = new URL(request.url), slug = [].concat(params.slug || []).join("/"), file = p => env.ASSETS.fetch(new URL(p, url));
  if (!["GET", "HEAD"].includes(request.method)) return new Response("Method not allowed", { status: 405 });
  if (slug === "post") return Response.redirect(`${url.origin}/blog/${encodeURIComponent(url.searchParams.get("s") || "")}`, 301); // the old kind of link
  if (MOVED[slug]) return Response.redirect(`${url.origin}/blog/${MOVED[slug]}`, 301);
  if (slug.endsWith(".html")) return Response.redirect(`${url.origin}/blog/${slug.slice(0, -5)}`, 301);
  let posts, own; try { const [a, rw] = await Promise.all([get(env, "blog_posts?select=slug,title,excerpt,cover,body,created_at,updated_at&published=eq.true&order=created_at.desc,slug.asc&limit=500"), get(env, "rpc/rewards_public").catch(() => null)]); posts = a; own = panel(rw); }
  catch (e) { return reply(request, "The blog can't be reached right now. Please try again in a minute.", { "Content-Type": "text/plain; charset=utf-8", "Retry-After": "120" }, 503); }

  if (!slug) {
    const page = new HTMLRewriter().on(".bgrid", { element(e) { e.setInnerContent(posts.length ? posts.map(p => card(p, true)).join("") : '<p class="mut">New posts are on the way.</p>', { html: true }); if (own) e.after(`<div style="margin-top:44px">${own}</div>`, { html: true }); } })
      .transform(new Response((await file("/blog/")).body, { headers: HTML }));
    return reply(request, page.body, HTML);
  }
  const p = posts.find(x => x.slug === slug);
  if (!p) return reply(request, (await file("/404")).body, { ...HTML, "X-Robots-Tag": "noindex" }, 404);
  const at = `${SITE}/blog/${p.slug}`, desc = cut(p.excerpt || p.body.replace(/[#*|\[\]]/g, " "), 200), pic = picOf(p), set = v => ({ element(e) { e.setAttribute("content", v); } }), drop = { element(e) { e.remove(); } };
  const ld = { "@context": "https://schema.org", "@graph": [
    { "@type": "BlogPosting", headline: p.title, description: desc, datePublished: p.created_at, dateModified: p.updated_at || p.created_at, image: pic || `${SITE}/img/share.jpg`, mainEntityOfPage: at, inLanguage: "en-IN",
      author: { "@type": "Organization", name: "SkipNight", url: SITE + "/about" }, publisher: { "@type": "Organization", name: "SkipNight", url: SITE + "/", logo: { "@type": "ImageObject", url: SITE + "/img/icon-512.png" } } },
    { "@type": "BreadcrumbList", itemListElement: [["Home", SITE + "/"], ["Blog", SITE + "/blog/"], [p.title, at]].map(([name, item], i) => ({ "@type": "ListItem", position: i + 1, name, item })) }] };
  const more = posts.filter(x => x !== p).slice(0, 6);
  const page = new HTMLRewriter()
    .on("head > title", { element(e) { e.setInnerContent(`${p.title} | SkipNight`); } })
    .on('meta[name="description"]', set(desc)).on('meta[property="og:description"]', set(desc))
    .on('meta[property="og:title"]', set(p.title)).on('meta[property="og:url"]', set(at)).on('meta[property="og:type"]', set("article"))
    .on('link[rel="canonical"]', { element(e) { e.setAttribute("href", at); } })
    .on('meta[property="og:image"]', { element(e) { if (pic) e.setAttribute("content", pic); } }).on('meta[property^="og:image:"]', { element(e) { if (pic) e.remove(); } })
    .on('script[type="application/ld+json"]', drop).on("head", { element(e) { e.append(ldTag(ld), { html: true }); } })
    .on("article.post", { element(e) {
      e.setInnerContent(`<p class="mut"><a href="/blog/">← All posts</a></p><span class="bcov" aria-hidden="true">${cover(p)}</span><h1 style="font-size:clamp(30px,5vw,46px);margin-top:20px">${esc(p.title)}</h1><p class="mut">${day(p.created_at)} · ${mins(p.body)} min read</p>${render(p.body, posts.map(x => x.slug))}`, { html: true });
      if (more.length || own) e.after(`<div class="w" style="padding:0 20px 48px">${own}${more.length ? `<h2${own ? ' style="margin-top:48px"' : ""}>More from the blog</h2><div class="bgrid">${more.map(x => card(x)).join("")}</div>` : ""}</div>`, { html: true });
    } })
    .transform(new Response((await file("/blog/post")).body, { headers: HTML }));
  return reply(request, page.body, HTML);
}
