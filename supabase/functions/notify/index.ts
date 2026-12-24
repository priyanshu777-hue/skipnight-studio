// SkipNight notify: sends queued alerts by email (Resend) and WhatsApp (Meta Cloud API).
// Runs every minute from the database scheduler. Safe to call anytime: it only sends rows still queued, and claims them first.
// Secrets (Supabase -> Edge Functions -> Secrets), all optional:
//   RESEND_API_KEY, MAIL_FROM (e.g. "SkipNight <hello@skipnight.com>")
//   WA_TOKEN, WA_PHONE_ID, WA_TEMPLATE (approved template with 2 body variables, default "skipnight_alert")
//   APP_URL (e.g. https://skipnight.com)
import { createClient } from "jsr:@supabase/supabase-js@2";
const esc = (s: string) => s.replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]!));
// "host#listings" has to open /host/#listings: without the slash it opens the "Become a host" page
const path = (l: string) => l.replace(/^\//, "").replace(/^(host|admin)#/, "$1/#");
Deno.serve(async () => {
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const RESEND = Deno.env.get("RESEND_API_KEY"), FROM = Deno.env.get("MAIL_FROM") || "SkipNight <onboarding@resend.dev>";
  const WA = Deno.env.get("WA_TOKEN"), WAID = Deno.env.get("WA_PHONE_ID"), TPL = Deno.env.get("WA_TEMPLATE") || "skipnight_alert";
  const APP = Deno.env.get("APP_URL") || "";
  const { data: rows } = await db.rpc("claim_notifications", { p_limit: 40 });
  let sent = 0;
  for (const n of rows || []) {
    const link = n.link ? APP + "/" + path(n.link) : APP;
    let em = "skipped", wa = "skipped";
    if (n.want_email && n.email && RESEND) {
      const r = await fetch("https://api.resend.com/emails", { method: "POST", headers: { Authorization: "Bearer " + RESEND, "Content-Type": "application/json" },
        body: JSON.stringify({ from: FROM, to: n.email, subject: n.title,
          html: `<div style="font-family:Inter,Arial,sans-serif;max-width:520px"><p style="color:#C73D1C;font-weight:800;font-size:20px">skipnight</p><h2>${esc(n.title)}</h2><p>${esc(n.body)}</p>${link ? `<p><a href="${esc(link)}" style="background:#C73D1C;color:#fff;padding:10px 18px;border-radius:10px;text-decoration:none">Open SkipNight</a></p>` : ""}<p style="color:#666;font-size:12px">Turn these off in Profile → Notifications.</p></div>` }) });
      em = r.ok ? "sent" : "failed";
    }
    if (n.want_whatsapp && n.phone && WA && WAID) {
      const to = n.phone.replace(/[^\d]/g, "");
      const r = await fetch(`https://graph.facebook.com/v21.0/${WAID}/messages`, { method: "POST", headers: { Authorization: "Bearer " + WA, "Content-Type": "application/json" },
        body: JSON.stringify({ messaging_product: "whatsapp", to, type: "template", template: { name: TPL, language: { code: "en" },
          components: [{ type: "body", parameters: [{ type: "text", text: n.title.slice(0, 60) }, { type: "text", text: n.body.slice(0, 200) }] }] } }) });
      wa = r.ok ? "sent" : "failed";
    }
    await db.from("notifications").update({ email_status: em, wa_status: wa }).eq("id", n.id);
    if (em === "sent" || wa === "sent") sent++;
  }
  return new Response(JSON.stringify({ processed: (rows || []).length, sent }), { headers: { "Content-Type": "application/json" } });
});

