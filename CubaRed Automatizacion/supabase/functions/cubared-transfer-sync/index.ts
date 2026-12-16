import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const SOURCE_PACKAGE = "com.google.android.apps.messaging";
const MAX_BATCH = 50;
const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, x-client-info, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: CORS });
}
function isUuid(v: unknown): v is string {
  return typeof v === "string" &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);
}
function validDate(ms: unknown): ms is number {
  return typeof ms === "number" && Number.isSafeInteger(ms) && ms > 0 &&
    Number.isFinite(new Date(ms).getTime());
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405);

  const authHeader = req.headers.get("Authorization") ?? "";
  const jwt = authHeader.startsWith("Bearer ") ? authHeader.slice(7) : "";
  if (!jwt) return json({ error: "AUTH_REQUIRED" }, 401);

  const url = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const receiverAccount = (Deno.env.get("CUBARED_CUP_RECEIVER_ACCOUNT") ?? "").trim();
  if (!url || !serviceKey) return json({ error: "SERVER_CONFIGURATION_ERROR" }, 500);
  if (!/^\d{10,24}$/.test(receiverAccount)) {
    return json({ error: "RECEIVER_ACCOUNT_NOT_CONFIGURED", retryable: true }, 503);
  }

  const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data: authData, error: authError } = await admin.auth.getUser(jwt);
  const user = authData?.user;
  if (authError || !user) return json({ error: "INVALID_SESSION" }, 401);
  if (user.app_metadata?.role !== "admin") return json({ error: "ADMIN_ONLY" }, 403);

  let body: any;
  try { body = await req.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
  if (!body || !isUuid(body.deviceId) || !Array.isArray(body.events) ||
      body.events.length < 1 || body.events.length > MAX_BATCH) {
    return json({ error: "INVALID_BATCH" }, 400);
  }

  const results: Array<{ localEventKey: string; status: string }> = [];
  for (const raw of body.events) {
    if (!raw || typeof raw !== "object" ||
        typeof raw.localEventKey !== "string" || raw.localEventKey.length < 1 || raw.localEventKey.length > 256 ||
        raw.capturePackage !== SOURCE_PACKAGE ||
        raw.method !== "CUP" ||
        !Number.isSafeInteger(raw.amountMinorUnits) || raw.amountMinorUnits <= 0 ||
        !/^\d{8,15}$/.test(raw.senderPhone ?? "") ||
        !/^\d{10,24}$/.test(raw.recipientAccount ?? "") ||
        !/^[A-Z0-9]{6,32}$/.test(raw.transactionReference ?? "") ||
        typeof raw.rawDate !== "string" || raw.rawDate.trim().length < 1 || raw.rawDate.length > 80 ||
        !validDate(raw.receivedAtMillis)) {
      results.push({ localEventKey: typeof raw?.localEventKey === "string" ? raw.localEventKey : "", status: "INVALID_OR_IGNORED" });
      continue;
    }

    const reference = raw.transactionReference.toUpperCase();
    const recipientVerified = raw.recipientAccount === receiverAccount;
    const row = {
      device_id: body.deviceId,
      local_event_key: raw.localEventKey,
      capture_package: SOURCE_PACKAGE,
      amount_cup: raw.amountMinorUnits / 100,
      sender_phone: raw.senderPhone,
      recipient_account: raw.recipientAccount,
      transaction_reference: reference,
      raw_transfer_date: raw.rawDate.trim(),
      received_at: new Date(raw.receivedAtMillis).toISOString(),
      synced_by: user.id,
      recipient_verified: recipientVerified,
      match_status: recipientVerified ? "PENDING" : "RECIPIENT_MISMATCH",
    };

    const { data, error } = await admin
      .from("cubared_transfer_events")
      .insert(row)
      .select("id,match_status")
      .maybeSingle();

    if (error?.code === "23505") {
      results.push({ localEventKey: raw.localEventKey, status: "DUPLICATE" });
      continue;
    }
    if (error) {
      console.error("CUBARED_TRANSFER_INSERT_FAILED", error.code, error.message);
      results.push({ localEventKey: raw.localEventKey, status: "RETRY" });
      continue;
    }
    results.push({
      localEventKey: raw.localEventKey,
      status: !recipientVerified ? "RECIPIENT_MISMATCH" : (data?.match_status ?? "QUEUED"),
    });
  }

  return json({
    success: true,
    accepted: results.filter(x => ["PENDING", "MATCHED", "AMBIGUOUS", "QUEUED"].includes(x.status)).length,
    results,
    serverTimeUtc: new Date().toISOString(),
  });
});
