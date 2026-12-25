/* Automatic ID check, shared by the guest and host apps. The check itself runs on Didit's page (ID photo + selfie);
   our server (id-verify) asks Didit for the answer. If it isn't switched on, the page shows the photo upload instead. */
(() => {
  const esc = s => String(s ?? "").replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  const wait = ms => new Promise(r => setTimeout(r, ms));
  const ask = (sb, body, ms = 20000) => Promise.race([sb.functions.invoke("id-verify", { body }).then(r => r.data || {}), wait(ms).then(() => ({}))]).catch(() => ({}));
  // remembers where the person was before they left for Didit's page
  const mark = {
    get() { try { const m = JSON.parse(localStorage.getItem("sn_idc") || "null"); return m && Date.now() - m.at < 864e5 ? m : null } catch (e) { return null } },
    set(m) { try { m ? localStorage.setItem("sn_idc", JSON.stringify(m)) : localStorage.removeItem("sn_idc") } catch (e) {} }
  };
  const CARD = '<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="14" rx="3"/><circle cx="8.5" cy="11" r="2"/><path d="M5.8 15.6c.5-1.3 1.5-2 2.7-2s2.2.7 2.7 2M14 10h4M14 14h3"/></svg>';
  const FACE = '<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2"/><path d="M9 10v.01M15 10v.01M9 14.5c.8.8 1.8 1.2 3 1.2s2.2-.4 3-1.2"/></svg>';
  const CSS = `.idc{border:1px solid #e4e4ea;border-radius:20px;padding:22px 20px;background:#fff;text-align:left}.idc h2{font-size:21px;line-height:1.25;margin:0 0 6px}.idc p{margin:0 0 16px;line-height:1.5}
.idc ol{list-style:none;margin:16px 0 20px;padding:0;display:grid;gap:14px}.idc li{display:flex;gap:14px;align-items:center}.idc li i{width:48px;height:48px;border-radius:14px;flex:none;display:grid;place-items:center;background:#fff1ea;color:#c73d1c}.idc li b{display:block}.idc li small{display:block;font-size:14.5px;line-height:1.4;color:#5b6072}
.idc .btn.btn{width:100%;min-height:52px;justify-content:center;text-align:center}.idc a{color:inherit;font-weight:600}.idc .fine{font-size:13.5px;color:#5b6072;margin:12px 0 0}.idc-alt{display:block;margin:14px auto 0;min-height:44px;background:none;border:0;padding:0 8px;font:inherit;font-weight:600;color:inherit;text-decoration:underline;text-underline-offset:3px;cursor:pointer}
.idc-why{background:#fff4ee;border-radius:14px;padding:12px 14px;margin:0 0 16px;font-weight:600;color:#8f2a10}.idc-sp{width:34px;height:34px;border-radius:50%;border:3px solid #f3d5c8;border-top-color:#c73d1c;animation:idcs .9s linear infinite;margin:0 0 14px}@keyframes idcs{to{transform:rotate(1turn)}}@media(prefers-reduced-motion:reduce){.idc-sp{animation-duration:3s}}`;

  /* o: sb, to ("guest"|"host"), keep (saved for the way back), manual(el), done(state), changed(state), waitText */
  async function mount(el, o) {
    if (!document.getElementById("idcS")) { const s = document.createElement("style"); s.id = "idcS"; s.textContent = CSS; document.head.append(s) }
    const on = () => el.isConnected, box = h => { if (on()) el.innerHTML = `<div class="idc" role="status">${h}</div>` };
    const spin = (t, p) => box(`<div class="idc-sp" aria-hidden="true"></div><h2>${t}</h2><p>${p}</p>`);
    const alt = '<button type="button" class="idc-alt" data-idm>Send a photo to our team instead</button>';
    const bind = () => {
      const go = el.querySelector("[data-idgo]"), m = el.querySelector("[data-idm]"), again = el.querySelector("[data-idre]");
      if (m) m.onclick = () => o.manual(el);
      if (again) again.onclick = () => mount(el, o);
      if (go) go.onclick = async () => {
        const was = go.textContent; go.disabled = true; go.textContent = "Opening…";
        const r = await ask(o.sb, { start: true }); if (!on()) return;
        if (r.url) { mark.set({ to: o.to, at: Date.now(), ...(o.keep || {}) }); location.href = r.url; setTimeout(() => { go.disabled = false; go.textContent = was }, 8000); return }
        if (r.result === "verified") { mark.set(null); return o.done(r) }
        if (r.auto === false) return o.manual(el, "The quick check isn't available right now. Send a photo instead and our team will check it.");
        if (r.reason) { box(`<h2>Not right now</h2><p>${esc(r.reason)}</p>${alt}`); return bind() }
        go.disabled = false; go.textContent = was; say("That didn't open. Check your internet and try again.");
      };
    };
    const say = t => { let x = el.querySelector(".idc-why"); if (!x) { x = document.createElement("p"); x.className = "idc-why"; el.querySelector(".idc").prepend(x) } x.textContent = t };
    const start = (why, label = "Start the check") => { box(`${why ? `<p class="idc-why">${esc(why)}</p>` : ""}<h2>${why ? "Let's try once more" : "Get verified in about a minute"}</h2>
      <ol><li><i>${CARD}</i><span><b>Photo of your ID</b><small>Passport, ID card or driving licence, from any country</small></span></li><li><i>${FACE}</i><span><b>Quick selfie</b><small>So we know it's really you</small></span></li></ol>
      <button type="button" class="btn pri" data-idgo>${label}</button><p class="fine">Our partner Didit checks both and tells us the result. SkipNight keeps your name and the result, not the photos. <a href="/privacy">How we use your data</a></p>${alt}`); bind() };

    const back = mark.get(), returned = !!(back && back.back && back.to === o.to);
    if (returned) spin("Checking your ID…", "This usually takes a few seconds."); else el.innerHTML = '<p role="status" style="opacity:.7">One moment…</p>';
    let s = await ask(o.sb, { state: true });
    // just back from Didit: the answer is normally there within seconds
    for (let i = 0; returned && i < 14 && on() && ["open", "wait", undefined].includes(s.result) && s.auto !== false; i++) { await wait(i < 5 ? 2000 : 3000); s = await ask(o.sb, { state: true }) }
    if (!on()) return;
    if (returned) mark.set(null);
    if (s.result === "verified") return o.done({ ...s, fresh: returned, keep: back || {} });
    if (s.result !== undefined && o.changed) o.changed(s);
    if (s.result === undefined || s.auto === false) return o.manual(el);
    if (s.result === "review") { box(`<h2>Our team is taking a look</h2><p>Usually done within a few hours. We'll email you. ${esc(o.waitText || "")}</p>${s.photo ? '<button type="button" class="btn pri" data-idgo>Get the answer now</button><p class="fine">A photo of your ID and a quick selfie. It takes about a minute.</p>' : ""}`); return bind() }
    if (s.result === "wait") { box("<h2>We can't see the result yet</h2><p>Look again in a minute. We'll also email you when it's there.</p><button type=\"button\" class=\"btn pri\" data-idre>Look again</button>"); return bind() }
    if (s.result === "open") { box(`<h2>Your check isn't finished</h2><p>Carry on where you stopped. It takes about a minute.</p><button type="button" class="btn pri" data-idgo>Carry on</button>${alt}`); return bind() }
    start(s.result === "rejected" ? s.reason || "We couldn't confirm your ID." : "", s.result === "rejected" ? "Try again" : undefined);
  }
  // Safari keeps the old page when you press Back on Didit's page: bring the button back to life
  addEventListener("pageshow", e => { if (e.persisted) document.querySelectorAll("[data-idgo]").forEach(b => { b.disabled = false; if (b.textContent === "Opening…") b.textContent = "Start the check" }) });
  window.IDC = { mount, mark };
})();
