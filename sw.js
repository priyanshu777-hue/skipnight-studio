// SkipNight service worker. Pages always come from the network, so updates show at once.
// Only fonts, libraries and pictures are kept on the phone. If there's no internet, a small offline page shows.
const V = "sn-1", KEEP = ["/offline", "/fonts/inter.woff2", "/fonts/inter-tight.woff2", "/fonts/inter-in.woff2", "/fonts/inter-tight-in.woff2", "/vendor/supabase-2.45.4.js", "/favicon.svg"];
self.addEventListener("install", e => e.waitUntil(caches.open(V).then(c => c.addAll(KEEP)).then(() => self.skipWaiting())));
self.addEventListener("activate", e => e.waitUntil((async () => {
  for (const k of await caches.keys()) if (k !== V) await caches.delete(k);
  if (self.registration.navigationPreload) await self.registration.navigationPreload.enable();
  await self.clients.claim();
})()));
self.addEventListener("fetch", e => {
  const r = e.request, u = new URL(r.url);
  if (r.method !== "GET" || u.origin !== location.origin) return;
  if (r.mode === "navigate") {
    e.respondWith((async () => {
      try { return (await e.preloadResponse) || await fetch(r); } catch (x) { return (await caches.match("/offline")) || Response.error(); }
    })());
    return;
  }
  if (!/^\/(fonts|vendor|img)\//.test(u.pathname)) return;
  e.respondWith((async () => {
    const c = await caches.open(V), hit = await c.match(r);
    const net = fetch(r).then(n => { if (n.ok && n.status === 200) c.put(r, n.clone()); return n; });
    if (hit) { if (u.pathname.startsWith("/img/")) e.waitUntil(net.catch(() => {})); else net.catch(() => {}); return hit; }
    return net;
  })());
});
