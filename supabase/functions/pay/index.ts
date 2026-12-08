// SkipNight payments (Razorpay first; Stripe later for other countries).
// POST {action:"order", booking_id} -> creates a gateway order for the guest's held booking
// POST {action:"verify", booking_id, razorpay_order_id, razorpay_payment_id, razorpay_signature} -> confirms instantly
import { createClient } from "jsr:@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });
async function hmac(secret: string, msg: string) {
  const k = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return [...new Uint8Array(await crypto.subtle.sign("HMAC", k, new TextEncoder().encode(msg)))].map(b => b.toString(16).padStart(2, "0")).join("");
}
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const KEY = Deno.env.get("RAZORPAY_KEY_ID"), SECRET = Deno.env.get("RAZORPAY_KEY_SECRET");
  if (!KEY || !SECRET) return json({ error: "Payments are not set up yet" }, 503);
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const token = (req.headers.get("Authorization") || "").replace("Bearer ", "");
  const { data: { user } } = await admin.auth.getUser(token);
  if (!user) return json({ error: "Log in again" }, 401);
  const body = await req.json().catch(() => ({}));
  if (body.action === "refund") { // staff only: send a queued refund to Razorpay
    const { data: me } = await admin.from("profiles").select("role").eq("id", user.id).single();
    if (!me || !["staff", "admin"].includes(me.role)) return json({ error: "Staff only" }, 403);
    const { data: rf } = await admin.from("payments").select("*").eq("id", body.payment_id).eq("kind", "refund").eq("status", "pending").single();
    if (!rf) return json({ error: "No pending refund" }, 404);
    const { data: ch } = await admin.from("payments").select("gateway_payment_id").eq("booking_id", rf.booking_id).eq("kind", "charge").in("status", ["captured", "succeeded"]).limit(1).maybeSingle();
    if (!ch?.gateway_payment_id) { await admin.from("payments").update({ status: "failed", processed_at: new Date().toISOString() }).eq("id", rf.id); return json({ error: "Guest never paid online — nothing to refund" }, 409); }
    const r = await fetch(`https://api.razorpay.com/v1/payments/${ch.gateway_payment_id}/refund`, { method: "POST",
      headers: { "Content-Type": "application/json", Authorization: "Basic " + btoa(KEY + ":" + SECRET) }, body: JSON.stringify({ amount: rf.amount_paise, notes: { reason: rf.reason || "" } }) });
    const o = await r.json();
    if (!r.ok) return json({ error: o?.error?.description || "Refund failed" }, 502);
    await admin.from("payments").update({ status: "refunded", gateway_ref: o.id, processed_at: new Date().toISOString() }).eq("id", rf.id);
    await admin.from("audit_log").insert({ staff_id: user.id, action: "refund_sent", target_table: "payments", target_id: rf.id, detail: { razorpay_refund: o.id } });
    return json({ result: "refunded", refund_id: o.id });
  }
  const { data: b } = await admin.from("bookings").select("id,guest_id,status,total_paise,upfront_paise,currency,hold_expires_at").eq("id", body.booking_id).single();
  if (!b || b.guest_id !== user.id) return json({ error: "Booking not found" }, 404);

  if (body.action === "order") {
    if (b.status !== "pending_payment" || new Date(b.hold_expires_at) < new Date()) return json({ error: "This hold has expired. Please pick the time again." }, 409);
    const r = await fetch("https://api.razorpay.com/v1/orders", { method: "POST",
      headers: { "Content-Type": "application/json", Authorization: "Basic " + btoa(KEY + ":" + SECRET) },
      body: JSON.stringify({ amount: b.upfront_paise, currency: b.currency, receipt: b.id.slice(0, 40), notes: { booking_id: b.id } }) });
    const o = await r.json();
    if (!r.ok) return json({ error: o?.error?.description || "Payment could not start" }, 502);
    await admin.from("payments").insert({ booking_id: b.id, gateway: "razorpay", gateway_ref: o.id, kind: "charge", amount_paise: b.upfront_paise, currency: b.currency, status: "created" });
    return json({ key: KEY, order_id: o.id, amount: b.upfront_paise, currency: b.currency });
  }
  if (body.action === "verify") {
    const sig = await hmac(SECRET, body.razorpay_order_id + "|" + body.razorpay_payment_id);
    if (sig !== body.razorpay_signature) return json({ error: "Payment could not be verified" }, 400);
    const { data: pay } = await admin.from("payments").select("booking_id").eq("gateway", "razorpay").eq("gateway_ref", body.razorpay_order_id).single();
    if (!pay || pay.booking_id !== b.id) return json({ error: "Payment does not match this booking" }, 400);
    const { data, error } = await admin.rpc("confirm_payment", { p_gateway: "razorpay", p_order: body.razorpay_order_id, p_payment: body.razorpay_payment_id, p_amount: b.upfront_paise, p_currency: b.currency });
    if (error) return json({ error: error.message }, 500);
    return json({ result: data });
  }
  return json({ error: "Unknown action" }, 400);
});
