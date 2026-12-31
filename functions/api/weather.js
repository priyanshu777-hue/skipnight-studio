// Weather for the small card on the guest and host pages: /api/weather?lat=26.85&lon=80.95
// The forecast is MET Norway's (free, CC BY 4.0, credited on the card). Their rules: say who you are, keep an answer
// until it expires, and after that ask "has it changed?" instead of asking for everything again.
const MET = "https://api.met.no/weatherapi/locationforecast/2.0/compact", UA = "SkipNight/1.0 https://skipnight.com support@skipnight.com";
const say = (body, status = 200, more = {}) => new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json", "Cache-Control": status === 200 ? "public, max-age=600" : "no-store", "X-Content-Type-Options": "nosniff", ...more } });

// what the air feels like: wind makes cold colder, damp makes heat hotter (US National Weather Service formulas)
export function feels(t, rh, wind) {
  const kmh = wind * 3.6;
  if (t <= 10 && kmh > 4.8) return 13.12 + 0.6215 * t - 11.37 * kmh ** 0.16 + 0.3965 * t * kmh ** 0.16;
  if (t < 27 || rh < 40) return t;
  const f = t * 1.8 + 32;
  const hi = -42.379 + 2.04901523 * f + 10.14333127 * rh - 0.22475541 * f * rh - 6.83783e-3 * f * f - 5.481717e-2 * rh * rh + 1.22874e-3 * f * f * rh + 8.5282e-4 * f * rh * rh - 1.99e-6 * f * f * rh * rh;
  return Math.max(t, (hi - 32) / 1.8);
}
// only what the card needs. h: start (seconds), n: how many hours it covers, t: °C, f: feels like, r: mm of rain, s: the sky
export function small(j) {
  const hours = [];
  for (const x of j.properties.timeseries) {
    const d = x.data.instant.details, one = x.data.next_1_hours, box = one || x.data.next_6_hours;
    if (!box) continue;
    const h = Date.parse(x.time) / 1000, last = hours.at(-1), n = one ? 1 : 6;
    if (last && last.h + last.n * 3600 > h) continue; // the 6-hour steps at the end can overlap
    hours.push({ h, n, t: Math.round(d.air_temperature), f: Math.round(feels(d.air_temperature, d.relative_humidity ?? 0, d.wind_speed ?? 0)), r: box.details?.precipitation_amount ?? 0, s: box.summary.symbol_code });
  }
  return { at: j.properties.meta.updated_at, hours };
}

export async function onRequestGet({ request, env, waitUntil }) {
  const q = new URL(request.url).searchParams, num = k => /^-?\d{1,3}(\.\d{1,8})?$/.test(q.get(k) || "") ? Math.round(+q.get(k) * 100) / 100 : NaN, lat = num("lat"), lon = num("lon");
  if (!(Math.abs(lat) <= 90 && Math.abs(lon) <= 180)) return say({ error: "lat and lon are needed" }, 400);
  if (request.headers.get("Sec-Fetch-Site") === "cross-site") return say({ error: "Only for SkipNight's own pages" }, 403);
  const key = new Request(`https://skipnight.com/api/weather?lat=${lat}&lon=${lon}`), box = caches.default, old = await box.match(key).catch(() => null), now = Date.now();
  if (old && +old.headers.get("X-Until") > now) return say(await old.json());
  const keep = (body, until, last) => waitUntil(box.put(key, say(body, 200, { "Cache-Control": "public, max-age=43200", "X-Until": String(until), "X-Last": last || "" })).catch(() => {}));
  try {
    const last = old?.headers.get("X-Last"), r = await fetch(`${env.MET_URL || MET}?lat=${lat}&lon=${lon}`, { headers: { "User-Agent": UA, Accept: "application/json", ...(last ? { "If-Modified-Since": last } : {}) }, signal: AbortSignal.timeout(6000) });
    const until = Math.max(Date.parse(r.headers.get("Expires")) || 0, now + 6e5);
    if (r.status === 304 && old) { const b = await old.json(); keep(b, until, last); return say(b); }
    if (!r.ok) throw new Error("MET " + r.status);
    const b = small(await r.json());
    if (!b.hours.length) throw new Error("MET sent no hours");
    keep(b, until, r.headers.get("Last-Modified"));
    return say(b);
  } catch (e) {
    console.log("weather:", e && e.message);
    if (old) { const b = await old.json(); keep(b, now + 3e5, old.headers.get("X-Last")); return say(b); } // a slightly older forecast is better than none
    return say({ error: "No weather right now" }, 503);
  }
}
