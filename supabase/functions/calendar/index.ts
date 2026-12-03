// SkipNight calendar sync (iCal) — works with Airbnb, Booking.com, VRBO, MMT-Goibibo, Agoda and any site that gives a .ics link.
// GET  /calendar?l=<listing>&t=<token>  -> SkipNight's own .ics export (paste into other sites)
// POST /calendar {feed_id}              -> refresh one connected calendar now
// POST /calendar {}                     -> refresh all calendars older than 25 minutes (runs every 30 min)
import { createClient } from "jsr:@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });
function parse(ics: string) {
  const lines = ics.replace(/\r?\n[ \t]/g, "").split(/\r?\n/);
  const ev: { uid?: string; start?: string; end?: string; allday?: boolean }[] = []; let cur: any = null;
  const val = (l: string) => l.slice(l.indexOf(":") + 1).trim();
  const toIso = (v: string) => `${v.slice(0, 4)}-${v.slice(4, 6)}-${v.slice(6, 8)}` + (v.length > 8 ? `T${v.slice(9, 11)}:${v.slice(11, 13)}:${v.slice(13, 15) || "00"}Z` : "");
  for (const l of lines) {
    if (l.startsWith("BEGIN:VEVENT")) cur = {};
    else if (l.startsWith("END:VEVENT")) { if (cur?.start) { if (!cur.end) cur.end = cur.start; ev.push(cur); } cur = null; }
    else if (cur) {
      const k = l.split(/[;:]/)[0];
      if (k === "UID") cur.uid = val(l);
      if (k === "DTSTART" || k === "DTEND") {
        const v = val(l).replace(/[^0-9TZ]/g, "");
        const allday = l.includes("VALUE=DATE") && !l.includes("VALUE=DATE-TIME") || v.length === 8 || !v.endsWith("Z");
        cur.allday = cur.allday || allday;
        cur[k === "DTSTART" ? "start" : "end"] = allday ? toIso(v.slice(0, 8)) : toIso(v);
      }
    }
  }
  for (const e of ev) if (e.allday) { e.start = e.start!.slice(0, 10); e.end = e.end!.slice(0, 10); if (e.end <= e.start) { const d = new Date(e.start + "T00:00:00Z"); d.setUTCDate(d.getUTCDate() + 1); e.end = d.toISOString().slice(0, 10); } }
  return ev;
}
async function syncFeed(db: any, f: { id: string; url: string }) {
  try {
    const ctl = new AbortController(); const tm = setTimeout(() => ctl.abort(), 12000);
    const r = await fetch(f.url, { signal: ctl.signal, headers: { "User-Agent": "SkipNight-Calendar/1.0" } }); clearTimeout(tm);
    if (!r.ok) throw new Error("The site answered " + r.status);
    const txt = (await r.text()).slice(0, 3_000_000);
    if (!txt.includes("BEGIN:VCALENDAR")) throw new Error("This link is not a calendar (.ics) file");
    const { data } = await db.rpc("apply_feed", { p_feed: f.id, p_events: parse(txt) });
    return { id: f.id, events: data };
  } catch (e) {
    await db.rpc("apply_feed", { p_feed: f.id, p_events: [], p_error: String((e as Error).message || e) });
    return { id: f.id, error: String((e as Error).message || e) };
  }
}
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const u = new URL(req.url);
  if (req.method === "GET") {
    const l = u.searchParams.get("l"), t = u.searchParams.get("t");
    if (!l || !t) return new Response("Missing link details", { status: 400 });
    const { data } = await db.rpc("export_ical", { p_listing: l, p_token: t });
    if (!data) return new Response("Calendar not found", { status: 404 });
    return new Response(data, { headers: { "Content-Type": "text/calendar; charset=utf-8", "Cache-Control": "max-age=300" } });
  }
  const body = await req.json().catch(() => ({}));
  if (body.feed_id) {
    const { data: f } = await db.from("calendar_feeds").select("id,url,last_synced_at").eq("id", body.feed_id).single();
    if (!f) return json({ error: "Calendar not found" }, 404);
    if (f.last_synced_at && Date.now() - new Date(f.last_synced_at).getTime() < 30000) return json({ result: "recently synced" });
    return json(await syncFeed(db, f));
  }
  const cutoff = new Date(Date.now() - 25 * 60000).toISOString();
  const { data: feeds } = await db.from("calendar_feeds").select("id,url").or(`last_synced_at.is.null,last_synced_at.lt.${cutoff}`).limit(100);
  const out = []; for (const f of feeds || []) out.push(await syncFeed(db, f));
  return json({ synced: out.length, out });
});
