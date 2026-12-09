// Cashfree webhook: backup confirmation if the guest closes the page before "verify" runs.
// Cashfree Dashboard -> Developers -> Webhooks: URL .../functions/v1/cashfree-webhook, event "Payment Success" (version 2023-08-01).
// Signature = base64(HMAC-SHA256(x-webhook-timestamp + raw body, CASHFREE_SECRET_KEY)).
import { createClient } from "jsr:@supabase/supabase-js@2";
async function sign(secret: string, msg: string) {
  const k = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return btoa(String.fromCharCode(...new Uint8Array(await crypto.subtle.sign("HMAC", k, new TextEncoder().encode(msg)))));
}
function same(a: string, b: string) { // constant-time compare
  if (a.length !== b.length) return false; let d = 0; for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i); return d === 0;
}
Deno.serve(async (req) => {
  const secret = Deno.env.get("CASHFREE_SECRET_KEY");
  if (!secret) return new Response("not set up", { status: 503 });
  const raw = await req.text();
  const ts = req.headers.get("x-webhook-timestamp") || "", sig = req.headers.get("x-webhook-signature") || "";
  if (!ts || !sig || !same(await sign(secret, ts + raw), sig)) return new Response("bad signature", { status: 401 });
  if (Math.abs(Date.now() - Number(ts)) > 10 * 60 * 1000) return new Response("too old", { status: 401 });
  const ev = JSON.parse(raw);
  if (ev.type !== "PAYMENT_SUCCESS_WEBHOOK" || ev.data?.payment?.payment_status !== "SUCCESS") return new Response("ignored");
  const o = ev.data.order, p = ev.data.payment;
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data, error } = await admin.rpc("confirm_payment", { p_gateway: "cashfree", p_order: o.order_id, p_payment: String(p.cf_payment_id),
    p_amount: Math.round(Number(p.payment_amount) * 100), p_currency: p.payment_currency || o.order_currency });
  return new Response(error ? error.message : data, { status: error ? 500 : 200 });
});
