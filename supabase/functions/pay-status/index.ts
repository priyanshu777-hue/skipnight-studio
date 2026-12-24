// Staff only. Asks Cashfree about an order that doesn't exist, so nothing is charged or changed.
// The answer says if the payment keys work: "order not found" means Cashfree accepted them.
// Secrets: CASHFREE_APP_ID, CASHFREE_SECRET_KEY. CASHFREE_ENV is no longer used.
import { createClient } from "jsr:@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });
// Live keys only work on Cashfree's live service and test keys only on its test service, so the key itself decides.
const isTest = (id: string, secret: string) => /^test/i.test(id) || /^test|_test_/i.test(secret);

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const token = (req.headers.get("Authorization") || "").replace("Bearer ", "");
  const { data: { user } } = await admin.auth.getUser(token);
  if (!user) return json({ error: "Log in again" }, 401);
  const { data: me } = await admin.from("profiles").select("role").eq("id", user.id).single();
  if (!["staff", "admin"].includes(me?.role)) return json({ error: "Staff only" }, 403);

  const APP = Deno.env.get("CASHFREE_APP_ID"), SECRET = Deno.env.get("CASHFREE_SECRET_KEY");
  if (!APP || !SECRET) return json({ state: "no_keys" });
  const sandbox = isTest(APP, SECRET);
  const BASE = sandbox ? "https://sandbox.cashfree.com/pg" : "https://api.cashfree.com/pg";
  const r = await fetch(BASE + "/orders/skipnight_key_check", {
    headers: { Accept: "application/json", "x-api-version": "2023-08-01", "x-client-id": APP, "x-client-secret": SECRET },
    signal: AbortSignal.timeout(15000),
  }).catch(() => null);
  const o: any = r ? await r.json().catch(() => ({})) : {};
  const http = r?.status ?? 0;
  const state = http === 404 ? (sandbox ? "test" : "ok") : http === 401 ? "bad_keys" : http === 403 ? "not_allowed" : http === 0 || http >= 500 ? "down" : "unknown";
  const message = String(o?.message || "").replace(/\S+@\S+/g, "[email]").replace(/\d{4,}/g, "[number]").slice(0, 160) || null;
  return json({ state, http, message, sandbox });
});
