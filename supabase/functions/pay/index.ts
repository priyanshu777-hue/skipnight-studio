// SkipNight payments with Cashfree (UPI, cards, net banking, wallets).
// POST {action:"order", booking_id}              -> creates a Cashfree order for the guest's held booking (upfront part only)
// POST {action:"verify", booking_id, order_id?}  -> asks Cashfree if it was paid, then confirms the booking. Without order_id: every unfinished order of the booking
// POST {action:"refund", payment_id}             -> staff only: sends a queued refund to Cashfree
// Secrets (Supabase -> Edge Functions -> Secrets): CASHFREE_APP_ID, CASHFREE_SECRET_KEY. CASHFREE_ENV is no longer used.
import { createClient } from "jsr:@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });
// Live keys only work on Cashfree's live service and test keys only on its test service, so the key itself decides.
const isTest = (id: string, secret: string) => /^test/i.test(id) || /^test|_test_/i.test(secret);

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const APP = Deno.env.get("CASHFREE_APP_ID"), SECRET = Deno.env.get("CASHFREE_SECRET_KEY");
  if (!APP || !SECRET) return json({ error: "Payments are not set up yet" }, 503);
  const MODE = isTest(APP, SECRET) ? "sandbox" : "production";
  const BASE = MODE === "sandbox" ? "https://sandbox.cashfree.com/pg" : "https://api.cashfree.com/pg";
  const SITE = Deno.env.get("APP_URL") || "https://skipnight.com";
  const cf = (path: string, init: RequestInit = {}) => fetch(BASE + path, { ...init, signal: AbortSignal.timeout(20000),
    headers: { "Content-Type": "application/json", Accept: "application/json", "x-api-version": "2023-08-01", "x-client-id": APP, "x-client-secret": SECRET } })
    .then(async (r) => ({ ok: r.ok, body: await r.json().catch(() => null) })).catch(() => ({ ok: false, body: null as any }));

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const token = (req.headers.get("Authorization") || "").replace("Bearer ", "");
  const { data: { user } } = await admin.auth.getUser(token);
  if (!user) return json({ error: "Log in again" }, 401);
  const body = await req.json().catch(() => ({}));

  if (body.action === "refund") {
    const { data: me } = await admin.from("profiles").select("role").eq("id", user.id).single();
    if (!me || !["staff", "admin"].includes(me.role)) return json({ error: "Staff only" }, 403);
    const { data: rf } = await admin.from("payments").select("*").eq("id", body.payment_id).eq("kind", "refund").eq("status", "pending").single();
    if (!rf) return json({ error: "No pending refund" }, 404);
    const { data: paid } = await admin.from("payments").select("id,gateway_ref").eq("booking_id", rf.booking_id).eq("kind", "charge").eq("gateway", "cashfree").in("status", ["captured", "succeeded"]).order("created_at");
    const { data: extra } = await admin.from("payments").select("refund_of").eq("booking_id", rf.booking_id).eq("kind", "refund").not("refund_of", "is", null);
    // a guest who paid twice gets exactly the extra payment back; any other refund comes from the payment that holds the booking
    const ch = rf.refund_of ? paid?.find((p) => p.id === rf.refund_of) : paid?.find((p) => !extra?.some((x) => x.refund_of === p.id));
    if (!ch?.gateway_ref) { await admin.from("payments").update({ status: "failed", processed_at: new Date().toISOString() }).eq("id", rf.id); return json({ error: "Guest never paid online — nothing to refund" }, 409); }
    const refundId = "rf_" + rf.id.replace(/-/g, "").slice(0, 30);
    const r = await cf(`/orders/${encodeURIComponent(ch.gateway_ref)}/refunds`, { method: "POST",
      body: JSON.stringify({ refund_amount: rf.amount_paise / 100, refund_id: refundId, refund_note: (rf.reason || "SkipNight refund").slice(0, 100) }) });
    if (!r.ok) return json({ error: r.body?.message || "Refund failed" }, 502);
    await admin.from("payments").update({ status: "refunded", gateway_payment_id: r.body?.cf_refund_id ? String(r.body.cf_refund_id) : refundId, processed_at: new Date().toISOString() }).eq("id", rf.id);
    await admin.from("audit_log").insert({ staff_id: user.id, action: "refund_sent", target_table: "payments", target_id: rf.id, detail: { cashfree_refund: refundId } });
    return json({ result: "refunded", refund_id: refundId });
  }

  const { data: b } = await admin.from("bookings").select("id,guest_id,status,upfront_paise,currency,hold_expires_at").eq("id", body.booking_id).single();
  if (!b || b.guest_id !== user.id) return json({ error: "Booking not found" }, 404);

  // asks Cashfree about one order and confirms the booking if it was paid
  const settle = async (order: string): Promise<{ result?: string; error?: string }> => {
    const r = await cf(`/orders/${encodeURIComponent(order)}/payments`);
    if (!r.ok) return { error: "Could not check the payment yet" };
    const tries = Array.isArray(r.body) ? r.body : [], ok = tries.find((x: any) => x.payment_status === "SUCCESS");
    if (!ok) return { result: tries.some((x: any) => x.payment_status === "PENDING") ? "pending" : "not_paid" };
    const { data, error } = await admin.rpc("confirm_payment", { p_gateway: "cashfree", p_order: order, p_payment: String(ok.cf_payment_id),
      p_amount: Math.round(Number(ok.order_amount ?? ok.payment_amount) * 100), p_currency: ok.payment_currency || b.currency });
    return error ? { error: error.message } : { result: data };
  };
  const booked = ["confirmed", "checked_in", "completed"].includes(b.status), unpaid = (r?: string) => r === "not_paid" || r === "pending";
  const { data: orders } = await admin.from("payments").select("gateway_ref,status").eq("booking_id", b.id).eq("gateway", "cashfree").eq("kind", "charge").order("created_at");
  const settleOpen = async (only?: string) => {
    let seen: { result?: string; error?: string } = { result: "not_paid" };
    for (const p of orders || []) {
      if (only && p.gateway_ref !== only) continue;
      if (booked && ["captured", "succeeded"].includes(p.status)) return { result: "already_done" };
      if (p.status !== "created") continue;
      const s = await settle(p.gateway_ref);
      if (s.result && !unpaid(s.result)) return s;
      if (s.error || s.result === "pending") seen = s;
    }
    return seen;
  };

  if (body.action === "order") {
    // never take money twice: an earlier try may have gone through while the page was closed
    if (booked) return json({ result: "already_done" });
    const s = await settleOpen();
    if (s.result && !unpaid(s.result)) return json({ result: s.result });
    if (b.status !== "pending_payment" || new Date(b.hold_expires_at) < new Date()) return json({ error: "This hold has expired. Please pick the time again." }, 409);
    const { data: p } = await admin.from("profiles").select("full_name,preferred_name,phone,email").eq("id", user.id).single();
    const phone = String(p?.phone || "").replace(/\D/g, "").slice(-10);
    if (phone.length !== 10) return json({ error: "Add your 10-digit mobile number in Profile, then pay from Trips. The payment page needs it." }, 400);
    const name = [p?.preferred_name, p?.full_name, "Guest"].map((n) => String(n || "").trim()).find((n) => n.length >= 3)!; // Cashfree refuses names under 3 letters
    const orderId = `sn_${b.id.replace(/-/g, "")}_${Date.now().toString(36)}`;
    const r = await cf("/orders", { method: "POST", body: JSON.stringify({
      order_id: orderId, order_amount: b.upfront_paise / 100, order_currency: b.currency,
      order_expiry_time: new Date(Date.now() + 20 * 60000).toISOString().slice(0, 19) + "Z",
      customer_details: { customer_id: user.id.replace(/-/g, "").slice(0, 40), customer_phone: phone, customer_email: p?.email || user.email || undefined, customer_name: name.slice(0, 60) },
      order_meta: { return_url: `${SITE}/#trips`, notify_url: `${Deno.env.get("SUPABASE_URL")}/functions/v1/cashfree-webhook` },
      order_note: "SkipNight booking", order_tags: { booking_id: b.id } }) });
    if (!r.ok || !r.body?.payment_session_id) return json({ error: r.body?.message || "Payment could not start" }, 502);
    const { error } = await admin.from("payments").insert({ booking_id: b.id, gateway: "cashfree", gateway_ref: orderId, kind: "charge", amount_paise: b.upfront_paise, currency: b.currency, status: "created" });
    if (error) return json({ error: "Payment could not start. Try again." }, 500); // without this row a payment could never be matched to the booking
    return json({ mode: MODE, order_id: orderId, session: r.body.payment_session_id });
  }

  if (body.action === "verify") {
    if (body.order_id && !orders?.some((p) => p.gateway_ref === body.order_id)) return json({ error: "Payment does not match this booking" }, 400);
    const s = await settleOpen(body.order_id);
    return s.error ? json({ error: s.error }, 502) : json({ result: s.result });
  }
  return json({ error: "Unknown action" }, 400);
});
