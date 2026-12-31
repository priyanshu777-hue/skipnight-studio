// SkipNight daily backup: copies key tables as JSON into the private "backups" storage bucket.
// Runs daily from the database scheduler. Keeps the last 14 days. Never goes to GitHub.
import { createClient } from "jsr:@supabase/supabase-js@2";
const TABLES = ["profiles","host_profiles","listings","slot_prices","day_prices","addon_items","bookings","payments","payouts","blocks","block_openings","reviews","threads","messages","coupons","wishlists","tickets","ticket_notes","booking_addons","listing_arrival","audit_log","notifications","newsletter","settings","credits","reward_program","host_rewards","host_codes","host_guests","host_invites","host_months","partners","partner_guests","partner_bookings","partner_payouts","metros"];
Deno.serve(async (req) => {
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: k } = await db.from("backup_key").select("k").single();
  if (!k || req.headers.get("x-backup-key") !== k.k) return new Response("no", { status: 401 });
  const day = new Date().toISOString().slice(0, 10), out: Record<string, unknown> = { at: new Date().toISOString() }, errs: string[] = [];
  for (const t of TABLES) {
    const rows: unknown[] = [];
    for (let from = 0; ; from += 1000) {
      const { data, error } = await db.from(t).select("*").range(from, from + 999);
      if (error) { errs.push(t + ": " + error.message); break; }
      rows.push(...(data || [])); if (!data || data.length < 1000) break;
    }
    out[t] = rows;
  }
  const body = new Blob([JSON.stringify(out)], { type: "application/json" });
  const up = await db.storage.from("backups").upload(`${day}.json`, body, { upsert: true, contentType: "application/json" });
  const { data: list } = await db.storage.from("backups").list("", { limit: 100, sortBy: { column: "name", order: "asc" } });
  const old = (list || []).map(f => f.name).filter(n => n.endsWith(".json")).slice(0, -14);
  if (old.length) await db.storage.from("backups").remove(old);
  if (up.error) await db.from("app_errors").insert({ source: "backup", message: up.error.message });
  return new Response(JSON.stringify({ ok: !up.error, day, skipped: errs }), { headers: { "Content-Type": "application/json" } });
});
