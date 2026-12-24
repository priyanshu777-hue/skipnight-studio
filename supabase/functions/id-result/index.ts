// Results of the automatic ID check. Two callers:
//  - Didit, when a check is finished
//  - our database timer (x-backup-key), while a check is still open
// A message alone never approves anyone: we always ask Didit for the result with our own key.
import { createClient } from "jsr:@supabase/supabase-js@2";
import { hasKey, settle } from "./didit.ts";
const reply = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (!hasKey()) return reply("off");
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const key = req.headers.get("x-backup-key");
  if (key) {
    const { data: k } = await db.from("backup_key").select("k").single();
    if (!k?.k || k.k !== key) return reply("no", 401);
    const { data } = await db.from("id_checks").select("session_id,user_id").is("done_at", null).gte("created_at", new Date(Date.now() - 30 * 864e5).toISOString()).order("created_at", { ascending: false }).limit(25);
    const seen: Record<string, number> = {};
    for (const s of data || []) { const a = await settle(db, s); seen[a.result] = (seen[a.result] || 0) + 1; }
    return reply(seen);
  }
  const id = String((await req.json().catch(() => ({})))?.session_id || "");
  if (!/^[0-9a-f-]{36}$/i.test(id)) return reply("ignored");
  const { data: s } = await db.from("id_checks").select("session_id,user_id,status").eq("session_id", id).maybeSingle();
  if (!s || s.status === "Approved") return reply("ignored");
  const a = await settle(db, s); // a check you change from Declined to Approved in Didit's own console lands here too
  return reply(a.result, a.result === "wait" ? 500 : 200);
});
