// Talks to Didit (ID photo + live selfie) and writes the answer to the person's profile.
// id-verify and id-result both use it. The file is the same in both folders.
const API = "https://verification.didit.me/v3", LABEL = "SkipNight ID check";
export const hasKey = () => !!Deno.env.get("DIDIT_API_KEY");
export async function didit(path: string, body?: unknown): Promise<{ http: number; o: any }> {
  const r = await fetch(API + path, { method: body ? "POST" : "GET", headers: { "x-api-key": Deno.env.get("DIDIT_API_KEY") || "", "Content-Type": "application/json", Accept: "application/json" },
    body: body ? JSON.stringify(body) : undefined, signal: AbortSignal.timeout(15000) }).catch(() => null);
  return { http: r?.status ?? 0, o: r ? await r.json().catch(() => ({})) : {} };
}

// The check itself (ID photo, live selfie, do they match) is made in the owner's Didit account the first time, so the key is all we need.
let made = "";
export async function workflow(): Promise<{ id?: string; http: number }> {
  if (made) return { id: made, http: 200 };
  const l = await didit("/workflows/");
  if (l.http !== 200) return { http: l.http };
  const mine = (Array.isArray(l.o) ? l.o : l.o?.results || []).find((w: any) => w.workflow_label === LABEL && !w.is_archived && w.status !== "draft");
  if (mine) return { id: (made = mine.uuid || mine.workflow_id), http: 200 };
  const c = await didit("/workflows/", { workflow_label: LABEL, features: [{ feature: "OCR" }, { feature: "LIVENESS", config: { face_liveness_method: "PASSIVE" } }, { feature: "FACE_MATCH" }] });
  if (!(c.o?.uuid || c.o?.workflow_id)) return { http: c.http };
  // ask Didit to tell us when a check is done. If this fails, our timer still finds the result.
  await didit("/webhook/destinations/", { label: "SkipNight", url: `${Deno.env.get("SUPABASE_URL")}/functions/v1/id-result`, webhook_version: "v3", subscribed_events: ["status.updated"] });
  return { id: (made = c.o.uuid || c.o.workflow_id), http: 200 };
}

const tidy = (n: string) => n.replace(/[^\p{L}\s.'-]/gu, " ").replace(/\s+/g, " ").trim().toLowerCase().replace(/(^|[\s.'-])\p{L}/gu, (c) => c.toUpperCase()).slice(0, 80);
const kind = (t: string) => /passport/i.test(t) ? "PASSPORT" : /driv/i.test(t) ? "DRIVING_LICENCE" : /residence/i.test(t) ? "RESIDENCE_PERMIT" : "ID_CARD";
const YOUNG = "You need to be 18 or older to use SkipNight.";
function why(risks: string) {
  return /EXPIRED/.test(risks) ? "That document has expired. Please use one that's still valid."
    : /UNDERAGE|MINIMUM_AGE|AGE_BELOW/.test(risks) ? YOUNG
    : /SCREEN|PHOTOCOPY|PRINTED|TAMPER|MANIPULAT|FAKE|FRAUD|FORGE/.test(risks) ? "Please use the real card, not a copy or a photo of a screen."
    : /FACE_MATCH|FACE_SIMILARITY/.test(risks) ? "Your selfie didn't match the photo on the document. Take off glasses, a cap or a mask and try again."
    : /LIVENESS|FACE_/.test(risks) ? "The selfie didn't work. Look straight at the camera in good light and try again."
    : /BLUR|GLARE|NOT_DETECTED|NOT_FULLY|QUALITY|UNREADABLE|NOT_RECOGNI/.test(risks) ? "The photo of your document wasn't clear. Try again in good light, with the whole card in view."
    : "We couldn't confirm your ID. Please try again, or send a photo to our team.";
}

export type Answer = { result: "verified" | "rejected" | "review" | "open" | "expired" | "wait"; reason?: string; name?: string };
// Asks Didit where one check stands and saves the answer. Safe to call any number of times.
export async function settle(db: any, s: { session_id: string; user_id: string }): Promise<Answer> {
  const { http, o } = await didit(`/session/${s.session_id}/decision/`);
  if (http !== 200 && http !== 404) return { result: "wait" };
  const status = http === 404 ? "Expired" : String(o.status || ""), items = [...(o.id_verifications || []), ...(o.liveness_checks || []), ...(o.face_matches || [])];
  const save = (done: boolean, reason?: string) => db.from("id_checks").update({ status, reason: reason || null, ...(done ? { done_at: new Date().toISOString(), url: null } : {}) }).eq("session_id", s.session_id);
  const { data: p } = await db.from("profiles").select("id_status,id_doc_path").eq("id", s.user_id).single();
  const risks = [...new Set(items.flatMap((x: any) => x?.warnings || []).map((w: any) => String(w?.risk || "").toUpperCase()).filter(Boolean))].slice(0, 12);
  const log = () => db.from("audit_log").insert({ staff_id: null, action: "id_auto_check", target_table: "profiles", target_id: s.user_id, detail: { by: "didit", status, risks } });
  const reject = async (reason: string): Promise<Answer> => {
    // a photo that is already waiting for our team keeps its place
    if (p && p.id_status !== "verified" && !(p.id_status === "pending" && p.id_doc_path)) await db.from("profiles").update({ id_status: "rejected", id_note: reason }).eq("id", s.user_id);
    await save(true, reason); await log();
    return { result: "rejected", reason };
  };
  if (status === "Declined") return reject(why(risks.join(" ")));
  if (status === "Approved" || status === "In Review") {
    const d = (o.id_verifications || [])[0] || {}, name = tidy(String(d.full_name || [d.first_name, d.last_name].filter(Boolean).join(" ")));
    const age = Number(d.age) || (d.date_of_birth ? Math.floor((Date.now() - +new Date(d.date_of_birth)) / 31557600000) : null);
    if (age !== null && age < 18) return reject(YOUNG);
    if (status === "Approved" && name.length >= 3) {
      const { error } = await db.from("profiles").update({ id_status: "verified", full_name: name, id_doc_type: kind(String(d.document_type || "")), id_doc_country: String(d.issuing_state_name || d.issuing_state || "").slice(0, 60) || null, id_verified_by: "auto:didit", id_note: null }).eq("id", s.user_id);
      if (error) return { result: "wait" };
      await save(true); await log();
      return { result: "verified", name };
    }
    // Didit wants a person to look at it
    if (p && !["verified", "pending"].includes(p.id_status)) { await db.from("profiles").update({ id_status: "pending", id_note: null }).eq("id", s.user_id); await log(); }
    await save(false);
    return { result: "review" };
  }
  if (["Expired", "Abandoned", "Kyc Expired"].includes(status)) { await save(true); return { result: "expired" }; }
  await save(false);
  return { result: "open" };
}
