// Automatic ID check with Cashfree Smart OCR.
// POST {doc_type: "AADHAAR"|"PASSPORT"|"DRIVING_LICENCE"|"VOTER_ID"|"PAN"} after the user uploaded to id-docs/<uid>/...
// Reads the user's latest uploaded document (profiles.id_doc_path), sends it to Cashfree, and:
//  - clean, readable, not forged and a name found -> id_status "verified", full_name = name on the document
//  - anything doubtful -> stays "pending" for a person in the admin panel to check
// POST {check: true} (staff only) asks Cashfree without any document, so nothing is read or billed. The answer says if our keys work.
// Secrets: CASHFREE_VRS_ID / CASHFREE_VRS_SECRET (Secure ID keys; falls back to CASHFREE_APP_ID / CASHFREE_SECRET_KEY), CASHFREE_ENV
import { createClient } from "jsr:@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });
const TYPES = ["AADHAAR", "PASSPORT", "DRIVING_LICENCE", "VOTER_ID", "PAN"];

function nameFrom(t: string, f: Record<string, any>): string {
  if (!f) return "";
  if (t.startsWith("PASSPORT")) return [f.given_name, f.surname].filter(Boolean).join(" ");
  if (t.startsWith("DRIVING_LICENCE")) return f.full_name || f.name || "";
  return f.name || f.full_name || "";
}
const tidy = (n: string) => n.replace(/[^\p{L}\s.'-]/gu, " ").replace(/\s+/g, " ").trim().toLowerCase().replace(/\b\p{L}/gu, c => c.toUpperCase()).slice(0, 80);
// Cashfree's own error text, with anything that could be a number or an email taken out
const safe = (v: unknown) => String(v ?? "").replace(/\S+@\S+/g, "[email]").replace(/\d{4,}/g, "[number]").slice(0, 160) || null;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const token = (req.headers.get("Authorization") || "").replace("Bearer ", "");
  const { data: { user } } = await admin.auth.getUser(token);
  if (!user) return json({ error: "Log in again" }, 401);
  const body = await req.json().catch(() => ({}));

  const ID = Deno.env.get("CASHFREE_VRS_ID") || Deno.env.get("CASHFREE_APP_ID"), SEC = Deno.env.get("CASHFREE_VRS_SECRET") || Deno.env.get("CASHFREE_SECRET_KEY");
  const sandbox = Deno.env.get("CASHFREE_ENV") === "sandbox";
  const BASE = sandbox ? "https://sandbox.cashfree.com" : "https://api.cashfree.com";
  const ask = async (fd: FormData) => {
    const r = await fetch(BASE + "/verification/bharat-ocr", { method: "POST", headers: { "x-client-id": ID!, "x-client-secret": SEC!, "x-api-version": "2024-12-01" }, body: fd, signal: AbortSignal.timeout(25000) }).catch(() => null);
    const o: any = r ? await r.json().catch(() => ({})) : { code: "no_answer", message: "Cashfree did not answer" };
    return { http: r?.status ?? 0, ok: !!r?.ok, o };
  };

  if (body.check === true) {
    const { data: me } = await admin.from("profiles").select("role").eq("id", user.id).single();
    if (!["staff", "admin"].includes(me?.role)) return json({ error: "Staff only" }, 403);
    if (!ID || !SEC) return json({ state: "no_keys" });
    const fd = new FormData();
    fd.append("verification_id", "check_" + Date.now().toString(36));
    fd.append("document_type", "PAN");
    const { http, o } = await ask(fd);
    const code = String(o?.code || "");
    const state = code === "file_and_file_url_missing" ? "ok"
      : code.startsWith("x-client-secret") || code.startsWith("x-client-id") ? "wrong_mode"
      : code === "ip_validation_failed" ? "ip"
      : http === 401 ? "bad_keys"
      : http === 403 ? "not_allowed"
      : code === "insufficient_balance" ? "balance"
      : http === 0 || http >= 500 ? "down" : "unknown";
    return json({ state, http, code: safe(code), message: safe(o?.message), sandbox });
  }

  const type = TYPES.includes(body.doc_type) ? body.doc_type : "AADHAAR";
  const { data: p } = await admin.from("profiles").select("id,id_status,id_doc_path").eq("id", user.id).single();
  if (!p?.id_doc_path || !p.id_doc_path.startsWith(user.id + "/")) return json({ error: "Upload your ID first" }, 400);
  if (p.id_status === "verified") return json({ result: "verified" });

  // simple abuse limit: 5 automatic tries a day
  const { count } = await admin.from("audit_log").select("id", { count: "exact", head: true }).eq("target_id", user.id).eq("action", "id_auto_check").gte("created_at", new Date(Date.now() - 864e5).toISOString());
  if ((count || 0) >= 5) return json({ result: "pending", reason: "Too many tries today. Our team will check it." });

  await admin.from("profiles").update({ id_doc_type: type }).eq("id", user.id);
  if (!ID || !SEC) return json({ result: "pending", reason: "Our team will check your document shortly." });

  const { data: file, error: dErr } = await admin.storage.from("id-docs").download(p.id_doc_path);
  if (dErr || !file) return json({ result: "pending", reason: "Our team will check your document shortly." });
  const fd = new FormData();
  fd.append("verification_id", ("id_" + user.id.replace(/-/g, "").slice(0, 20) + "_" + Date.now().toString(36)).slice(0, 50));
  fd.append("document_type", type);
  fd.append("file", file, p.id_doc_path.split("/").pop());
  const { http, ok: answered, o } = await ask(fd);

  const fraud = o?.fraud_checks || {}, q = o?.quality_checks || {};
  const flags = Object.entries(fraud).filter(([, v]) => v === true).map(([k]) => k);
  const poor = ["blur", "glare", "partially_present", "obscured"].filter(k => q[k] === true);
  const got = String(o?.document_type || type);
  const back = got.endsWith("_BACK");
  const name = back ? "" : tidy(nameFrom(got, o?.document_fields || {}));
  const ok = answered && o?.status === "VALID" && flags.length === 0 && poor.length === 0 && name.length >= 3;

  await admin.from("audit_log").insert({ staff_id: null, action: "id_auto_check", target_table: "profiles", target_id: user.id,
    detail: { type, http, status: o?.status, fraud: flags, quality: poor, name_found: !!name, verified: ok, back,
      code: answered ? null : safe(o?.code), message: answered ? null : safe(o?.message), kb: Math.round(file.size / 1024) } });

  if (ok) {
    await admin.from("profiles").update({ id_status: "verified", full_name: name, id_verified_by: "auto:cashfree", id_note: null }).eq("id", user.id);
    return json({ result: "verified", name });
  }
  const retry = answered && flags.length === 0 && (back || poor.length > 0);
  const reason = flags.length ? "We couldn't confirm this document. Our team will check it."
    : back ? "That's the back of the card. Take a photo of the front, the side with your name."
    : poor.length ? "The photo is blurry or cut off. Try again with the whole card in good light, or wait for our team to check it."
    : "Our team will check your document shortly.";
  await admin.from("profiles").update({ id_note: reason }).eq("id", user.id);
  return json({ result: "pending", reason, retry });
});

