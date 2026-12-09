// SkipNight payments with Cashfree (UPI, cards, net banking, wallets).
// POST {action:"order", booking_id}            -> creates a Cashfree order for the guest's held booking (upfront part only)
// POST {action:"verify", booking_id, order_id} -> asks Cashfree if the order is paid, then confirms the booking
// POST {action:"refund", payment_id}           -> staff only: sends a queued refund to Cashfree
// Secrets (Supabase -> Edge Functions -> Secrets): CASHFREE_APP_ID, CASHFREE_SECRET_KEY, CASHFREE_ENV ("production" or "sandbox")
import { createClient } from "jsr:@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const APP = Deno.env.get("CASHFREE_APP_ID"), SECRET = Deno.env.get("CASHFREE_SECRET_KEY");
  if (!APP || !SECRET) return json({ error: "Payments are not set up yet" }, 503);
  const MODE = Deno.env.get("CASHFREE_ENV") === "sandbox" ? "sandbox" : "production";
  const BASE = MODE === "sandbox" ? "https://sandbox.cashfree.com/pg" : "https://api.cashfree.com/pg";
  const SITE = Deno.env.get("APP_URL") || "https://skipnight.com";
  const cf = (path: string, init: RequestInit = {}) => fetch(BASE + path, { ...init,
    headers: { "Content-Type": "application/json", Accept: "application/json", "x-api-version": "2023-08-01", "x-client-id": APP, "x-client-secret": SECRET } });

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
    const { data: ch } = await admin.from("payments").select("gateway_ref").eq("booking_id", rf.booking_id).eq("kind", "charge").eq("gateway", "cashfree").in("status", ["captured", "succeeded"]).limit(1).maybeSingle();
    if (!ch?.gateway_ref) { await admin.from("payments").update({ status: "failed", processed_at: new Date().toISOString() }).eq("id", rf.id); return json({ error: "Guest never paid online — nothing to refund" }, 409); }
    const refundId = "rf_" + rf.id.replace(/-/g, "").slice(0, 30);
    const r = await cf(`/orders/${encodeURIComponent(ch.gateway_ref)}/refunds`, { method: "POST",
      body: JSON.stringify({ refund_amount: rf.amount_paise / 100, refund_id: refundId, refund_note: (rf.reason || "SkipNight refund").slice(0, 100) }) });
    const o = await r.json();
    if (!r.ok) return json({ error: o?.message || "Refund failed" }, 502);
    await admin.from("payments").update({ status: "refunded", gateway_payment_id: o.cf_refund_id ? String(o.cf_refund_id) : refundId, processed_at: new Date().toISOString() }).eq("id", rf.id);
    await admin.from("audit_log").insert({ staff_id: user.id, action: "refund_sent", target_table: "payments", target_id: rf.id, detail: { cashfree_refund: refundId } });
    return json({ result: "refunded", refund_id: refundId });
  }

  const { data: b } = await admin.from("bookings").select("id,guest_id,status,upfront_paise,currency,hold_expires_at").eq("id", body.booking_id).single();
  if (!b || b.guest_id !== user.id) return json({ error: "Booking not found" }, 404);

  if (body.action === "order") {
    if (b.status !== "pending_payment" || new Date(b.hold_expires_at) < new Date()) return json({ error: "This hold has expired. Please pick the time again." }, 409);
    const { data: p } = await admin.from("profiles").select("full_name,preferred_name,phone,email").eq("id", user.id).single();
    const phone = String(p?.phone || "").replace(/\D/g, "").slice(-10);
    if (phone.length !== 10) return json({ error: "Add your 10-digit mobile number in Profile, then pay from Trips. The payment page needs it." }, 400);
    const orderId = `sn_${b.id.replace(/-/g, "")}_${Date.now().toString(36)}`;
    const r = await cf("/orders", { method: "POST", body: JSON.stringify({
      order_id: orderId, order_amount: b.upfront_paise / 100, order_currency: b.currency,
      customer_details: { customer_id: user.id.replace(/-/g, "").slice(0, 40), customer_phone: phone, customer_email: p?.email || user.email || undefined, customer_name: (p?.preferred_name || p?.full_name || "Guest").slice(0, 60) },
      order_meta: { return_url: `${SITE}/#trips` },
      order_note: "SkipNight booking", order_tags: { booking_id: b.id } }) });
    const o = await r.json();
    if (!r.ok) return json({ error: o?.message || "Payment could not start" }, 502);
    await admin.from("payments").insert({ booking_id: b.id, gateway: "cashfree", gateway_ref: orderId, kind: "charge", amount_paise: b.upfront_paise, currency: b.currency, status: "created" });
    return json({ mode: MODE, order_id: orderId, session: o.payment_session_id });
  }

  if (body.action === "verify") {
    const { data: pay } = await admin.from("payments").select("booking_id").eq("gateway", "cashfree").eq("gateway_ref", body.order_id).single();
    if (!pay || pay.booking_id !== b.id) return json({ error: "Payment does not match this booking" }, 400);
    const r = await cf(`/orders/${encodeURIComponent(body.order_id)}/payments`);
    const list = await r.json();
    if (!r.ok) return json({ error: "Could not check the payment yet" }, 502);
    const ok = (Array.isArray(list) ? list : []).find((x: any) => x.payment_status === "SUCCESS");
    if (!ok) return json({ result: "not_paid" });
    const { data, error } = await admin.rpc("confirm_payment", { p_gateway: "cashfree", p_order: body.order_id, p_payment: String(ok.cf_payment_id),
      p_amount: Math.round(Number(ok.payment_amount) * 100), p_currency: ok.payment_currency || b.currency });
    if (error) return json({ error: error.message }, 500);
    return json({ result: data });
  }
  return json({ error: "Unknown action" }, 400);
});
