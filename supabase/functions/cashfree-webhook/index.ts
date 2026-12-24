// Confirms bookings when the payment page was closed before SkipNight heard back. Two callers:
//  - Cashfree, when someone pays. Every order carries this address, so nothing has to be set in the Cashfree dashboard.
//  - our database timer (x-backup-key), every minute while an order is unfinished.
// A message alone never confirms anything: we always ask Cashfree about the order first.
// POST {"try":true} with the timer key makes a 1 rupee order that nobody pays, to see if Cashfree lets SkipNight take payments.
import { createClient } from "jsr:@supabase/supabase-js@2";
const reply = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { "Content-Type": "application/json" } });
// Live keys only work on Cashfree's live service and test keys only on its test service, so the key itself decides.
const isTest = (id: string, secret: string) => /^test/i.test(id) || /^test|_test_/i.test(secret);

Deno.serve(async (req) => {
  const APP = Deno.env.get("CASHFREE_APP_ID"), SECRET = Deno.env.get("CASHFREE_SECRET_KEY");
  if (!APP || !SECRET) return reply("not set up", 503);
  const test = isTest(APP, SECRET), BASE = test ? "https://sandbox.cashfree.com/pg" : "https://api.cashfree.com/pg";
  const cf = (path: string, init: RequestInit = {}) => fetch(BASE + path, { ...init, signal: AbortSignal.timeout(12000),
    headers: { "Content-Type": "application/json", Accept: "application/json", "x-api-version": "2023-08-01", "x-client-id": APP, "x-client-secret": SECRET } })
    .then(async (r) => ({ http: r.status, body: await r.json().catch(() => null) })).catch(() => ({ http: 0, body: null as any }));
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const settle = async (order: string): Promise<string> => {
    const r = await cf(`/orders/${encodeURIComponent(order)}/payments`);
    if (!Array.isArray(r.body)) return "no_answer";
    const ok = r.body.find((x: any) => x.payment_status === "SUCCESS");
    if (!ok) return "not_paid";
    const { data, error } = await db.rpc("confirm_payment", { p_gateway: "cashfree", p_order: order, p_payment: String(ok.cf_payment_id),
      p_amount: Math.round(Number(ok.order_amount ?? ok.payment_amount) * 100), p_currency: ok.payment_currency || "INR" });
    return error ? "failed" : String(data);
  };
  const body = await req.json().catch(() => ({}));

  const key = req.headers.get("x-backup-key");
  if (key) {
    const { data: k } = await db.from("backup_key").select("k").single();
    if (!k?.k || k.k !== key) return reply("no", 401);
    if (body?.try === true) {
      const id = "sntry_" + Date.now().toString(36);
      const r = await cf("/orders", { method: "POST", body: JSON.stringify({ order_id: id, order_amount: 1, order_currency: "INR", order_expiry_time: new Date(Date.now() + 20 * 60000).toISOString().slice(0, 19) + "Z",
        customer_details: { customer_id: "skipnighttest", customer_phone: "9999999999", customer_name: "SkipNight test" },
        order_meta: { return_url: "https://skipnight.com/#trips", notify_url: `${Deno.env.get("SUPABASE_URL")}/functions/v1/cashfree-webhook` }, order_note: "SkipNight test, not paid" }) });
      return reply({ http: r.http, mode: test ? "sandbox" : "production", message: String(r.body?.message || "").slice(0, 160) || null, session: r.body?.payment_session_id || null });
    }
    // fresh orders every minute, older ones every 15 minutes for a day
    const fresh = Date.now() - 45 * 60000, all = new Date().getMinutes() % 15 === 0, seen: Record<string, number> = {};
    const { data } = await db.from("payments").select("gateway_ref,created_at").eq("gateway", "cashfree").eq("kind", "charge").eq("status", "created")
      .gte("created_at", new Date(Date.now() - 864e5).toISOString()).order("created_at", { ascending: false }).limit(40);
    for (const p of data || []) if (all || +new Date(p.created_at) > fresh) { const s = await settle(p.gateway_ref); seen[s] = (seen[s] || 0) + 1; }
    return reply(seen);
  }

  const order = String(body?.data?.order?.order_id || "");
  if (!order) return reply("ignored");
  const { data: p } = await db.from("payments").select("status").eq("gateway", "cashfree").eq("kind", "charge").eq("gateway_ref", order).maybeSingle();
  if (p?.status !== "created") return reply("ignored");
  const s = await settle(order);
  return reply(s, ["no_answer", "failed"].includes(s) ? 500 : 200); // anything but 200 makes Cashfree try again later
});
