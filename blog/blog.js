// Loads blog posts from the database so posts added, edited or removed in the admin panel show up.
(() => {
  const URL_ = "https://nohqxxsqeckqgegdoorb.supabase.co/rest/v1/blog_posts";
  const KEY = "sb_publishable_ujWXK3TI9H-oRcdvlvjVMw_0hC1FzAn";
  const get = q => fetch(`${URL_}?${q}`, { headers: { apikey: KEY, Authorization: "Bearer " + KEY } }).then(r => r.ok ? r.json() : Promise.reject(r.status));
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const inl = t => esc(t).replace(/\*\*(.+?)\*\*/g, "<b>$1</b>").replace(/\[(.+?)\]\(((?:https?:\/\/|\/)[^)\s]*)\)/g, '<a href="$2">$1</a>');
  const render = body => {
    const out = [], lst = [];
    const flush = () => { if (lst.length) { out.push("<ul>" + lst.map(x => `<li>${inl(x)}</li>`).join("") + "</ul>"); lst.length = 0; } };
    for (const block of String(body || "").trim().split(/\n\s*\n/)) {
      for (const line of block.split("\n")) {
        if (line.startsWith("- ")) { lst.push(line.slice(2)); continue; }
        flush();
        if (line.startsWith("## ")) out.push(`<h2>${inl(line.slice(3))}</h2>`);
        else if (/^!\[.*\]\(https?:\/\/\S+\)$/.test(line.trim())) { const m = line.trim().match(/^!\[(.*)\]\((\S+)\)$/); out.push(`<img src="${esc(m[2])}" alt="${esc(m[1])}" loading="lazy" style="width:100%;border-radius:16px;margin:12px 0">`); }
        else if (line.trim()) out.push(`<p>${inl(line)}</p>`);
      }
      flush();
    }
    return out.join("");
  };
  const fd = d => new Date(d).toLocaleDateString("en-GB", { day: "numeric", month: "short", year: "numeric" });
  const mins = b => Math.max(1, Math.round(String(b || "").split(/\s+/).length / 200));
  const href = p => p.static ? `/blog/${p.slug}.html` : `/blog/post.html?s=${encodeURIComponent(p.slug)}`;
  const cov = c => /^https?:\/\//.test(c || "") ? `<img src="${esc(c)}" alt="" style="width:100%;height:100%;object-fit:cover;border-radius:14px">` : esc(c || "📝");
  const card = p => `<a class="bcard" href="${href(p)}"><span class="bcov">${cov(p.cover)}</span><span class="mut">${fd(p.created_at)} · ${mins(p.body)} min read</span><h3>${esc(p.title)}</h3><p class="mut">${esc(p.excerpt)}</p></a>`;
  const mode = document.currentScript.dataset.mode, slug = document.currentScript.dataset.slug;

  if (mode === "index") {
    get("select=slug,title,excerpt,cover,body,static,created_at&published=eq.true&order=created_at.desc").then(L => {
      const g = document.querySelector(".bgrid"); if (g) g.innerHTML = L.length ? L.map(card).join("") : '<p class="mut">New posts are on the way.</p>';
    }).catch(() => {});
  } else if (mode === "static") {
    get(`select=slug,static,published&slug=eq.${encodeURIComponent(slug)}`).then(L => {
      const p = L[0]; if (!p) location.replace("/blog/"); else if (!p.static) location.replace(href(p));
    }).catch(() => {});
  } else if (mode === "post") {
    const s = new URLSearchParams(location.search).get("s") || "", a = document.querySelector("article.post");
    get(`select=*&slug=eq.${encodeURIComponent(s)}`).then(L => {
      const p = L[0]; if (!p) { a.innerHTML = '<p class="mut"><a href="/blog/">← All posts</a></p><h1>Post not found</h1><p class="mut">It may have been removed.</p>'; return; }
      document.title = p.title + " · SkipNight";
      const m = document.querySelector('meta[name="description"]'); if (m) m.content = p.excerpt;
      a.innerHTML = `<p class="mut"><a href="/blog/">← All posts</a></p><span class="bcov" aria-hidden="true">${cov(p.cover)}</span><h1 style="font-size:clamp(30px,5vw,46px);margin-top:20px">${esc(p.title)}</h1><p class="mut">${fd(p.created_at)} · ${mins(p.body)} min read</p>${render(p.body)}`;
    }).catch(() => { a.innerHTML = '<p class="mut">Could not load this post. Please refresh.</p>'; });
  }
})();
