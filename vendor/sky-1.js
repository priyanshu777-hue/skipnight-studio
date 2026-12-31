/* SkipNight's small weather card: the real sky over a home, now and for the hours you book.
   Used by the guest page, the trip page and the host page. The forecast comes through /api/weather (MET Norway).
   A changed file needs a new name (sky-2.js), because phones keep files in /vendor for a month. */
window.SKY = (() => {
  const DAY = 864e5, HR = 36e5, rad = Math.PI / 180, box = new Map();

  /* ---- time at the home ---- */
  const off = (ms, tz) => { const p = Object.fromEntries(new Intl.DateTimeFormat("en-US", { timeZone: tz, hourCycle: "h23", year: "numeric", month: "numeric", day: "numeric", hour: "numeric", minute: "numeric", second: "numeric" }).formatToParts(ms).map(x => [x.type, +x.value])); return Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute, p.second) - Math.floor(ms / 1e3) * 1e3; };
  const midnight = (ms, tz) => { const o = off(ms, tz); return Math.floor((ms + o) / DAY) * DAY - o; };
  const hour = (ms, tz) => Math.floor(((ms + off(ms, tz)) % DAY) / HR);
  const clock = (ms, tz) => { const d = new Date(Math.round(ms / 6e4) * 6e4 + off(ms, tz)), h = d.getUTCHours(), m = d.getUTCMinutes(); return `${h % 12 || 12}${m ? ":" + String(m).padStart(2, "0") : ""} ${h < 12 ? "am" : "pm"}`; };

  /* ---- where the sun is: its height in degrees, and when it rises and sets (right to about two minutes) ---- */
  function high(lat, lng, ms) {
    const n = ms / DAY + 2440587.5 - 2451545, g = (357.528 + .9856003 * n) * rad, l = (280.46 + .9856474 * n + 1.915 * Math.sin(g) + .02 * Math.sin(2 * g)) * rad, e = 23.439 * rad;
    const dec = Math.asin(Math.sin(e) * Math.sin(l)), ra = Math.atan2(Math.cos(e) * Math.sin(l), Math.cos(l)), H = ((18.697374558 + 24.06570982441908 * n) * 15 + lng) * rad - ra;
    return Math.asin(Math.sin(lat * rad) * Math.sin(dec) + Math.cos(lat * rad) * Math.cos(dec) * Math.cos(H)) / rad;
  }
  function sun(lat, lng, from) {
    let rise = null, set = null, p = high(lat, lng, from) + .833;
    for (let t = from + 6e5; t <= from + DAY; t += 6e5) { const h = high(lat, lng, t) + .833; if (p < 0 && h >= 0) rise = t - 6e5 * h / (h - p); if (p >= 0 && h < 0) set = t - 6e5 * h / (h - p); p = h; }
    return { rise, set };
  }

  /* ---- the forecast. Two decimals is about a kilometre: enough for weather, and it keeps the exact address out of the request ---- */
  const load = (lat, lng) => {
    const k = (+lat).toFixed(2) + "," + (+lng).toFixed(2), c = box.get(k);
    if (c && Date.now() - c.t < 6e5) return c.p;
    const p = fetch(`/api/weather?lat=${(+lat).toFixed(2)}&lon=${(+lng).toFixed(2)}`).then(r => r.ok ? r.json() : null).then(j => j && j.hours && j.hours.length ? j : null).catch(() => null);
    box.set(k, { t: Date.now(), p }); p.then(j => { if (!j) box.delete(k); }); return p;
  };
  const at = (w, ms) => w.hours.find(x => x.h * 1e3 <= ms && ms < (x.h + x.n * 3600) * 1e3) || null;
  const wet = x => /rain|sleet|snow|thunder/.test(x.s) || x.r >= .3;
  const word = s => { const k = s.replace(/_.*/, ""), n = /_night/.test(s);
    return /thunder/.test(k) ? "thunder" : /snow/.test(k) ? "snow" : /sleet/.test(k) ? "sleet" : /heavyrain/.test(k) ? "heavy rain" : /lightrain/.test(k) ? "light rain" : /showers/.test(k) ? "showers" : /rain/.test(k) ? "rain"
      : { clearsky: n ? "clear" : "sunny", fair: n ? "mostly clear" : "mostly sunny", partlycloudy: "some cloud", cloudy: "cloudy", fog: "foggy" }[k] || "dry"; };

  /* ---- icons ---- */
  const CL = "M7.2 19h9.9a4 4 0 0 0 .7-7.94 6 6 0 0 0-11.5-1.3A4.7 4.7 0 0 0 7.2 19z", CU = "M7.2 15h9.9a4 4 0 0 0 .7-7.94A6 6 0 0 0 6.3 5.76 4.7 4.7 0 0 0 7.2 15z";
  const SUN = (x, y, r) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#ffc56b"/><g stroke="#ffc56b" stroke-width="1.9" stroke-linecap="round">${[0, 45, 90, 135, 180, 225, 270, 315].map(a => `<path d="M${(x + Math.cos(a * rad) * (r + 2.4)).toFixed(1)} ${(y + Math.sin(a * rad) * (r + 2.4)).toFixed(1)}L${(x + Math.cos(a * rad) * (r + 4.3)).toFixed(1)} ${(y + Math.sin(a * rad) * (r + 4.3)).toFixed(1)}"/>`).join("")}</g>`;
  const MOON = t => `<path transform="${t}" d="M19.5 14.2A8.2 8.2 0 0 1 9.8 4.5a8.2 8.2 0 1 0 9.7 9.7z" fill="#ffe3ad"/>`;
  const drops = (xs, c = "#9fd8ff") => `<g stroke="${c}" stroke-width="2" stroke-linecap="round">${xs.map(x => `<path d="M${x} 18.2l-1.3 3"/>`).join("")}</g>`;
  function icon(s, cls = "sk-i") {
    const k = s.replace(/_.*/, ""), n = /_night/.test(s), cloud = d => `<path d="${d}" fill="currentColor"/>`;
    const b = /thunder/.test(k) ? cloud(CU) + '<path d="M12.8 13.6l-3 4.6h2.6l-1 4 4-5.4h-2.7l1.4-3.2z" fill="#ffc56b" stroke="none"/>' : /snow|sleet/.test(k) ? cloud(CU) + '<g fill="#dff1ff"><circle cx="8.2" cy="19" r="1.3"/><circle cx="12.2" cy="21" r="1.3"/><circle cx="16.2" cy="19" r="1.3"/></g>'
      : /rain/.test(k) ? cloud(CU) + drops(/light/.test(k) ? [10.2, 14.8] : [8.4, 12.6, 16.8]) : k === "fog" ? '<g stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M5 8h12M8 12h12M4 16h12M9 20h8"/></g>'
      : k === "cloudy" ? cloud(CL) : k === "partlycloudy" ? (n ? MOON("translate(7.5 .5) scale(.62)") : SUN(16.4, 7, 3.2)) + `<g transform="translate(-1.6 1.4)">${cloud(CL)}</g>` : n ? MOON("") : SUN(12, 12, 4.8);
    return `<svg class="${cls}" viewBox="0 0 24 24" aria-hidden="true">${b}</svg>`;
  }

  /* ---- the background is the sky as it is right now: the light sits where the sun or the moon stands ---- */
  function paint(lat, lng, ms, tz, x) {
    const a = high(lat, lng, ms), m = midnight(ms, tz), { rise, set } = sun(lat, lng, m), w = x && wet(x), cl = x && /cloudy|fog/.test(x.s) && !/partly/.test(x.s), up = a > -.8;
    const f = up ? (rise && set ? (ms - rise) / (set - rise) : .5) : set && ms > set ? (ms - set) / 432e5 : rise ? 1 - (rise - ms) / 432e5 : .5, X = 12 + 76 * Math.min(1, Math.max(0, f)), Y = 92 - 78 * Math.sin(Math.PI * Math.min(1, Math.max(0, f)));
    const c = a < -7 ? ["#0c1428", "#1a2547", "#33396a"] : a < 7 ? ["#27305f", "#8c3f63", "#c9583f"] : w ? ["#1f3646", "#35566a", "#4a6d80"] : cl ? ["#33505f", "#4b6b7b", "#5a7a89"] : ["#0b5a78", "#0f7488", "#17858c"];
    const g = a < -7 ? "rgba(255,236,196,.34)" : a < 7 ? "rgba(255,196,120,.55)" : cl || w ? "rgba(255,255,255,.2)" : "rgba(255,226,150,.6)";
    const st = a < -7 && !cl && !w ? "radial-gradient(1.2px 1.2px at 22% 18%,#fff,#fff0),radial-gradient(1px 1px at 68% 12%,#fffc,#fff0),radial-gradient(1.3px 1.3px at 84% 38%,#fff,#fff0),radial-gradient(1px 1px at 46% 30%,#fffb,#fff0),radial-gradient(1px 1px at 14% 58%,#fff9,#fff0)," : "";
    const cd = cl || w ? "radial-gradient(70% 34% at 88% 8%,rgba(255,255,255,.2),#fff0),radial-gradient(60% 30% at 8% 4%,rgba(255,255,255,.14),#fff0)," : x && /partly|fair/.test(x.s) ? "radial-gradient(56% 24% at 92% 14%,rgba(255,255,255,.2),#fff0)," : "";
    const rn = w ? "repeating-linear-gradient(108deg,rgba(255,255,255,.07) 0 1px,#fff0 1px 11px)," : "";
    return `${st}${rn}${cd}radial-gradient(circle at ${X.toFixed(0)}% ${Y.toFixed(0)}%,${g},#fff0 ${a < -7 ? 34 : 46}%),linear-gradient(165deg,${c[0]},${c[1]} 58%,${c[2]})`;
  }

  /* ---- the sentence ---- */
  const E = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]), B = s => `<b>${E(s)}</b>`, plain = h => h.replace(/<svg.*?<\/svg>/g, "").replace(/<[^>]+>/g, "").replace(/&amp;/g, "&").replace(/\s+/g, " ").trim();
  function change(w, ms, tz) { // what happens next: "rain from 5 pm", "dry from 7 pm" or "no rain today"
    const m = midnight(ms, tz), eve = hour(ms, tz) >= 17, end = m + (eve ? DAY + 6 * HR : DAY), L = w.hours.filter(x => (x.h + x.n * 3600) * 1e3 > ms && x.h * 1e3 < end), now = L[0];
    if (!now) return ""; const o = L.find(x => wet(x) !== wet(now));
    if (o) return wet(now) ? `dry from ${B(clock(o.h * 1e3, tz))}` : B(`${word(o.s) === "light rain" ? "light rain" : wet(o) && /rain|showers/.test(word(o.s)) ? "rain" : word(o.s)} from ${clock(o.h * 1e3, tz)}`);
    return wet(now) ? (eve ? "all night" : "all day") : eve ? "no rain tonight" : "no rain today";
  }
  const sky = s => { const [a, ...r] = word(s).split(" "); return `<span class="sk-n">${icon(s)}${B(a)}</span>${r.length ? " " + B(r.join(" ")) : ""}`; };
  const nowText = (w, city, tz, ms) => { const x = at(w, ms); if (!x) return ""; const c = change(w, ms, tz); return `${B(x.t + "°")} in ${B(city)}${Math.abs(x.f - x.t) >= 3 ? `, feels ${B(x.f + "°")}` : ""}, ${sky(x.s)}${c ? (/^all/.test(c) ? " " : ", ") + c : ""}`; };
  // for a booking: the weather when you arrive, and rain if any is coming during your hours
  const slotText = (w, from, to, tz) => { const x = at(w, from); if (!x) return ""; const r = w.hours.find(y => (y.h + y.n * 3600) * 1e3 > from && y.h * 1e3 < to && wet(y)); return `${B(x.t + "°")} when you arrive, ${sky(x.s)}, ${r ? (wet(x) ? "take an umbrella" : r.n > 1 ? "it may rain" : B(`rain from ${clock(Math.max(r.h * 1e3, from), tz)}`)) : "no rain"}`; };

  /* ---- the nicest three hours of daylight: dry, and closest to 24 degrees ---- */
  function nicest(w, lat, lng, tz, ms, len = 3) {
    for (const d of [0, 1]) {
      const m = midnight(midnight(ms, tz) + d * DAY + 12 * HR, tz), { rise, set } = sun(lat, lng, m); if (!rise || !set) continue; let best = null;
      for (let s = m; s + len * HR <= set + 18e5; s += HR) { // whole hours at the home
        if (s < rise || s < ms + 18e5) continue; const P = Array.from({ length: len }, (_, i) => at(w, s + i * HR + 18e5)); if (P.some(x => !x || x.n > 1)) continue;
        const pt = P.reduce((q, x) => q - Math.abs(x.f - 24) - (wet(x) ? 25 : 0) - x.r * 4 + (/clearsky|fair/.test(x.s) ? 1.5 : 0), 0); if (!best || pt > best.pt + .01) best = { pt, from: s, to: s + len * HR, day: d, dry: !P.some(wet) };
      }
      if (best && best.dry) return best;
    }
    return null;
  }

  /* ---- the next day, hour by hour ---- */
  function sheet(w, { city, lat, lng, tz, ms = Date.now(), pick }) {
    const m = midnight(ms, tz), { rise, set } = sun(lat, lng, m), L = [ms, ...Array.from({ length: 23 }, (_, i) => m + (hour(ms, tz) + 1 + i) * HR)].map(t => [t, at(w, t)]).filter(x => x[1] && x[1].n === 1), n = nicest(w, lat, lng, tz, ms), f = rise && set ? (ms - rise) / (set - rise) : null, on = f != null && f >= 0 && f <= 1, A = Math.PI * (1 - (on ? f : 0)), px = 160 + 132 * Math.cos(A), py = 104 - 84 * Math.sin(A);
    return `<h2>${E(city)}, hour by hour</h2><div class="sk-day" style="background:${paint(lat, lng, ms, tz, at(w, ms))}">${rise && set ? `<svg viewBox="0 0 320 128" role="img" aria-label="Sunrise ${clock(rise, tz)}, sunset ${clock(set, tz)}"><path d="M28 104A132 84 0 0 1 292 104" fill="none" stroke="#fff" stroke-opacity=".45" stroke-width="2.4" stroke-dasharray="1 7" stroke-linecap="round"/>${on ? `<path d="M28 104A132 84 0 0 1 ${px.toFixed(1)} ${py.toFixed(1)}" fill="none" stroke="#ff8a4c" stroke-width="4" stroke-linecap="round"/><circle cx="${px.toFixed(1)}" cy="${py.toFixed(1)}" r="14" fill="#fff" opacity=".28"/><circle cx="${px.toFixed(1)}" cy="${py.toFixed(1)}" r="7" fill="#fff"/>` : ""}<g fill="#fff" font-family="Inter,sans-serif" font-size="12.5" font-weight="600"><text x="28" y="123" text-anchor="middle" dx="8">${clock(rise, tz)}</text><text x="292" y="123" text-anchor="middle" dx="-8">${clock(set, tz)}</text><text x="160" y="92" text-anchor="middle" font-size="14">${on ? `Sun sets in ${span(set - ms)}` : ms < rise ? `Sun rises in ${span(rise - ms)}` : "The sun has set"}</text></g></svg>` : ""}
      <ol class="sk-hrs" tabindex="0" aria-label="The next hours">${L.map(([t, x], i) => `<li><span>${i ? clock(t, tz) : "Now"}</span>${icon(x.s)}<b>${x.t}°</b><small>${x.r >= .1 ? x.r.toFixed(1) + " mm" : ""}</small></li>`).join("")}</ol></div>
      ${n ? `<div class="sk-best"><div><b>Nicest 3 hours ${n.day ? "tomorrow" : "today"}</b><span>${clock(n.from, tz)} to ${clock(n.to, tz)}, dry and close to ${at(w, n.from + HR).t}°</span></div>${pick ? `<button type="button" class="btn pri" data-nice="${n.from}">${E(pick)}</button>` : ""}</div>` : ""}
      <p class="sk-cr">Weather data from <a href="https://www.met.no/en" target="_blank" rel="noopener">MET Norway</a>, <a href="https://creativecommons.org/licenses/by/4.0/" target="_blank" rel="noopener">CC BY 4.0</a></p>`;
  }
  const span = ms => { const m = Math.max(1, Math.round(ms / 6e4)), h = Math.floor(m / 60), d = Math.floor(h / 24); return d >= 2 ? `${d} days` : h >= 24 ? `${h} h` : h ? `${h} h${m % 60 ? ` ${m % 60} min` : ""}` : `${m} min`; };

  /* ---- the two cards ---- */
  const css = `.skyw{display:grid;grid-template-columns:1fr 1fr;gap:12px;width:100%;max-width:392px}.skyc{position:relative;display:block;width:100%;aspect-ratio:1/.92;padding:0;border:0;border-radius:30px;overflow:hidden;isolation:isolate;text-align:left;text-decoration:none!important;color:#fff;font-family:"Inter Tight",Inter,sans-serif;cursor:pointer;transition:transform .16s cubic-bezier(.2,.7,.2,1)}@supports(corner-shape:squircle){.skyc{border-radius:48px;corner-shape:squircle}}.skyc:active{transform:scale(.97)}.skyc:focus-visible{outline:3px solid #f2542d;outline-offset:3px}
.skyc-t{position:absolute;inset:16px 12px 14px 17px;font-size:28px;line-height:1.14;font-weight:600;letter-spacing:-.026em;color:rgba(255,255,255,.72);text-wrap:wrap}.skyc-t b{font-weight:600;color:#fff}.sk-n{white-space:nowrap}.sk-i{display:inline-block;width:1.16em;height:1.16em;vertical-align:-.24em;margin-right:.14em;color:#fff;flex:none}
.skyc-u{background:#fff;color:#141414}.skyc-in{position:absolute;inset:16px 14px 15px 17px;display:flex;flex-direction:column}.skyc-k{display:flex;align-items:center;gap:7px;font:600 13px/1.25 Inter,sans-serif;color:#5a6375}.skyc-k i{flex:none;width:8px;height:8px;border-radius:50%;background:#16a34a;box-shadow:0 0 0 0 rgba(22,163,74,.5);animation:skyp 2.4s infinite}.skyc-v{margin-top:8px;font-size:31px;line-height:1.02;font-weight:700;letter-spacing:-.035em}.skyc-s{margin-top:auto;font:500 13px/1.32 Inter,sans-serif;color:#5a6375;display:-webkit-box;-webkit-line-clamp:3;-webkit-box-orient:vertical;overflow:hidden}
@keyframes skyp{70%{box-shadow:0 0 0 8px rgba(22,163,74,0)}100%{box-shadow:0 0 0 0 rgba(22,163,74,0)}}
.sk-day{border-radius:22px;color:#fff;padding:14px 0 6px;overflow:hidden}.sk-day>svg{display:block;width:min(100%,360px);margin:0 auto;padding:0 10px}.sk-hrs{list-style:none;margin:4px 0 0;padding:6px 14px 10px;display:flex;gap:4px;overflow-x:auto;scrollbar-width:none}.sk-hrs::-webkit-scrollbar{display:none}.sk-hrs li{flex:0 0 58px;display:flex;flex-direction:column;align-items:center;gap:7px;font:600 13px/1 Inter,sans-serif}.sk-hrs li>span{color:rgba(255,255,255,.86)}.sk-hrs .sk-i{width:26px;height:26px;margin:0}.sk-hrs b{font:700 17px/1 "Inter Tight",Inter,sans-serif}.sk-hrs small{min-height:12px;font-size:11.5px;color:#bfe6ff}
.sk-best{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;margin:14px 0 0}.sk-best b,.sk-best span{display:block}.sk-best span{color:#5a6375;font-size:14.5px;margin-top:2px}.sk-cr{margin:14px 0 0;font-size:12.5px;color:#5a6375}.sk-cr a{color:inherit}
@media(prefers-reduced-motion:reduce){.skyc,.skyc-k i{transition:none;animation:none}}`;
  const st = document.createElement("style"); st.textContent = css; document.head.append(st);
  // long names and big words: make the text smaller until it fits, and again when the card changes size
  const size = el => { const t = el.querySelector(".skyc-t") || el.querySelector(".skyc-v"); if (!t) return; t.style.fontSize = ""; let s = parseFloat(getComputedStyle(t).fontSize); const bad = () => t.scrollWidth > t.clientWidth + 1 || (t.classList.contains("skyc-t") ? t.scrollHeight > t.clientHeight + 1 : t.parentElement.scrollHeight > t.parentElement.clientHeight + 1); while (bad() && s > 13) t.style.fontSize = --s + "px"; };
  const fit = el => { size(el); if (window.ResizeObserver && !el.ro) { el.ro = new ResizeObserver(() => size(el)); el.ro.observe(el); } if (document.fonts && document.fonts.status !== "loaded") document.fonts.ready.then(() => size(el)); };
  const card = (html, bg, label) => `<button type="button" class="skyc skyc-w" style="background:${bg}" aria-label="${E(label)}"><span class="skyc-t" aria-hidden="true">${html}</span></button>`;
  const update = ({ k, v, s }) => `<button type="button" class="skyc skyc-u"><span class="skyc-in"><span class="skyc-k"><i></i>${E(k)}</span><span class="skyc-v">${E(v)}</span><span class="skyc-s">${E(s || "")}</span></span></button>`;
  const now = (w, { city, lat, lng, tz, ms = Date.now() }) => { const t = nowText(w, city, tz, ms); return t ? card(t, paint(lat, lng, ms, tz, at(w, ms)), plain(t) + ". Open the next hours.") : ""; };
  const slot = (w, { lat, lng, tz, from, to }) => { const t = slotText(w, from, to, tz); return t ? card(t, paint(lat, lng, from, tz, at(w, from)), plain(t) + ". Open the next hours.") : ""; };
  return { load, at, word, icon, sun, high, paint, now, slot, update, sheet, fit, span, clock, midnight, nicest, plain, wet };
})();
