// Razorpay webhook: backup confirmation if the guest closes the app before "verify" runs.
// Set in Razorpay Dashboard -> Webhooks: URL .../functions/v1/razorpay-webhook, event payment.captured, secret = RAZORPAY_WEBHOOK_SECRET
import { createClient } from "jsr:@supabase/supabase-js@2";
async function hmac(secret: string, msg: string) {
  const k = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return [...new Uint8Array(await crypto.subtle.sign("HMAC", k, new TextEncoder().encode(msg)))].map(b => b.toString(16).padStart(2, "0")).join("");
}
Deno.serve(async (req) => {
  const secret = Deno.env.get("RAZORPAY_WEBHOOK_SECRET");
  if (!secret) return new Response("not set up", { status: 503 });
  const raw = await req.text();
  if (await hmac(secret, raw) !== req.headers.get("x-razorpay-signature")) return new Response("bad signature", { status: 400 });
  const ev = JSON.parse(raw);
  if (ev.event !== "payment.captured") return new Response("ignored");
  const p = ev.payload.payment.entity;
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data, error } = await admin.rpc("confirm_payment", { p_gateway: "razorpay", p_order: p.order_id, p_payment: p.id, p_amount: p.amount, p_currency: p.currency });
  return new Response(error ? error.message : data, { status: error ? 500 : 200 });
});
