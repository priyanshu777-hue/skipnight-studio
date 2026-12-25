// SkipNight ID check, for documents from any country. The automatic check runs at Didit: a photo of the ID and a live selfie, checked for fakes and compared.
// POST {state:true}  -> {auto, result, reason?, name?}: where things stand for this person
// POST {start:true}  -> {url} of the check, or {auto:false} when it can't run, so the page offers the photo upload instead
// POST {doc_type, doc_country} -> after a photo upload: a person in the admin panel checks it
// POST {check:true}  -> staff only: does the automatic check work?
// POST {photos:id}   -> staff only: links to the ID photos someone sent us, good for 5 minutes
// POST {forget:id}   -> staff only: deletes those photos for good, when the person asks. They stay verified
// Secret: DIDIT_API_KEY (business.didit.me). Nothing else to set.
import { createClient } from "jsr:@supabase/supabase-js@2";
import { didit, hasKey, settle, workflow } from "./didit.ts";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });
const TYPES = ["AADHAAR", "PASSPORT", "DRIVING_LICENCE", "VOTER_ID", "PAN", "ID_CARD", "RESIDENCE_PERMIT"];

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const token = (req.headers.get("Authorization") || "").replace("Bearer ", "");
  const { data: { user } } = await admin.auth.getUser(token);
  if (!user) return json({ error: "Log in again" }, 401);
  const body = await req.json().catch(() => ({})), auto = hasKey();
  const { data: p } = await admin.from("profiles").select("role,full_name,id_status,id_note,id_doc_path").eq("id", user.id).single();
  if (!p) return json({ error: "Log in again" }, 401);

  if (body.check === true) {
    if (!["staff", "admin"].includes(p.role)) return json({ error: "Staff only" }, 403);
    if (!auto) return json({ state: "no_keys" });
    const w = await workflow();
    return json({ state: w.id ? "ok" : [401, 403].includes(w.http) ? "bad_keys" : w.http === 0 || w.http >= 500 ? "down" : "unknown", http: w.http });
  }

  if (body.photos || body.forget) {
    if (!["staff", "admin"].includes(p.role)) return json({ error: "Staff only" }, 403);
    const who = String(body.photos || body.forget);
    if (!/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/.test(who)) return json({ error: "Unknown person" }, 400);
    const { data: them } = await admin.from("profiles").select("id_status").eq("id", who).maybeSingle();
    if (!them) return json({ error: "Unknown person" }, 404);
    const box = admin.storage.from("id-docs"), { data: list, error } = await box.list(who, { limit: 100 });
    if (error) return json({ error: "Couldn't reach the photos. Try again." }, 502);
    const paths = (list || []).filter((x: any) => x.id).map((x: any) => `${who}/${x.name}`);
    const log = (action: string) => admin.from("audit_log").insert({ staff_id: user.id, action, target_table: "profiles", target_id: who, detail: { photos: paths.length } });
    if (body.photos) {
      if (!paths.length) return json({ urls: [] });
      const { data: links, error: e } = await box.createSignedUrls(paths, 300);
      if (e) return json({ error: "Couldn't open the photos. Try again." }, 502);
      await log("id_photo_opened");
      return json({ urls: (links || []).map((x: any) => x.signedUrl).filter(Boolean) });
    }
    if (them.id_status === "pending") return json({ error: "This ID still waits in ID checks. Approve or reject it first." }, 409);
    if (paths.length) {
      const { error: e } = await box.remove(paths);
      if (e) return json({ error: "Couldn't delete the photo. Try again." }, 502);
      await log("id_photo_deleted");
    }
    await admin.from("profiles").update({ id_doc_path: null }).eq("id", who);
    return json({ deleted: paths.length });
  }

  const { data: last } = await admin.from("id_checks").select("session_id,user_id,url,status,created_at,done_at").eq("user_id", user.id).order("created_at", { ascending: false }).limit(1).maybeSingle();

  if (body.state === true) {
    if (p.id_status === "verified") return json({ auto, result: "verified", name: p.full_name });
    if (auto && last && !last.done_at) {
      const a = await settle(admin, last);
      if (a.result !== "expired") return json({ auto, ...a });
    }
    return json({ auto, result: p.id_status === "pending" ? "review" : p.id_status === "rejected" ? "rejected" : "none", reason: p.id_note || undefined, photo: p.id_status === "pending" && !!p.id_doc_path });
  }

  if (body.start === true) {
    if (p.id_status === "verified") return json({ auto, result: "verified", name: p.full_name });
    if (!auto) return json({ auto: false });
    if (last?.url && !last.done_at && Date.now() - +new Date(last.created_at) < 6 * 864e5) { // carry on where they stopped
      const a = await settle(admin, last);
      if (a.result === "open") return json({ url: last.url });
      if (a.result === "verified") return json({ auto, ...a });
    }
    const { count } = await admin.from("id_checks").select("session_id", { count: "exact", head: true }).eq("user_id", user.id).gte("created_at", new Date(Date.now() - 864e5).toISOString());
    if ((count || 0) >= 5) return json({ auto, result: "limit", reason: "That's enough tries for today. Come back tomorrow, or send a photo to our team." });
    const w = await workflow();
    const r = w.id ? await didit("/session/", { workflow_id: w.id, vendor_data: user.id, callback: `${Deno.env.get("APP_URL") || "https://skipnight.com"}/id-done` }) : { http: w.http, o: {} as any };
    if (!r.o?.session_id || !/^https:\/\/([a-z0-9-]+\.)*didit\.me\//.test(r.o.url || "")) {
      // the owner hears about it, and the person can still send a photo
      await admin.rpc("log_error", { p_source: "id check", p_message: `The automatic ID check couldn't start (Didit answered ${r.http})`, p_url: "" });
      return json({ auto: false });
    }
    const { error } = await admin.from("id_checks").insert({ session_id: r.o.session_id, user_id: user.id, url: r.o.url, status: "Not Started" });
    return error ? json({ auto: false }) : json({ url: r.o.url });
  }

  // a photo was uploaded: a person checks it
  if (!p.id_doc_path || !p.id_doc_path.startsWith(user.id + "/")) return json({ error: "Upload your ID first" }, 400);
  if (p.id_status === "verified") return json({ result: "verified" });
  const reason = "Our team will check your document shortly.";
  await admin.from("profiles").update({ id_doc_type: TYPES.includes(body.doc_type) ? body.doc_type : null, id_doc_country: /^[A-Z]{2}$/.test(String(body.doc_country)) ? body.doc_country : null, id_note: null }).eq("id", user.id);
  return json({ result: "pending", reason });
});
