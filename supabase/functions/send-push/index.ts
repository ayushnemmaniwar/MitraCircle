import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { JWT } from "npm:google-auth-library@10";

interface NotificationRecord {
  id: string;
  user_id: string;
  type: "connection_request" | "request_accepted" | "new_message";
  title: string;
  body: string;
  data?: Record<string, unknown>;
}

interface WebhookPayload {
  type: "INSERT";
  table: string;
  schema: string;
  record: NotificationRecord;
}

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

function constantTimeEqual(a: string, b: string): boolean {
  const enc = new TextEncoder();
  const ab = enc.encode(a);
  const bb = enc.encode(b);
  if (ab.length !== bb.length) return false;
  let diff = 0;
  for (let i = 0; i < ab.length; i++) {
    diff |= ab[i] ^ bb[i];
  }
  return diff === 0;
}

function getAccessToken(sa: ServiceAccount): Promise<string> {
  return new Promise((resolve, reject) => {
    const client = new JWT({
      email: sa.client_email,
      key: sa.private_key,
      scopes: ["https://www.googleapis.com/auth/firebase.messaging"],
    });
    client.authorize((err, tokens) => {
      if (err || !tokens?.access_token) {
        reject(err ?? new Error("Missing FCM access token"));
        return;
      }
      resolve(tokens.access_token);
    });
  });
}

function stringifyData(data?: Record<string, unknown>): Record<string, string> {
  const out: Record<string, string> = {};
  if (!data) return out;
  for (const [k, v] of Object.entries(data)) {
    if (v !== null && v !== undefined) {
      out[k] = String(v);
    }
  }
  return out;
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response("Method not allowed", { status: 405 });
  }

  const webhookSecret = Deno.env.get("PUSH_WEBHOOK_SECRET");
  if (!webhookSecret) {
    return Response.json(
      { error: "PUSH_WEBHOOK_SECRET not configured" },
      { status: 500 },
    );
  }

  const provided =
    req.headers.get("x-webhook-secret") ??
    req.headers.get("authorization")?.replace(/^Bearer\s+/i, "") ??
    "";
  if (!constantTimeEqual(provided, webhookSecret)) {
    return Response.json({ error: "Unauthorized" }, { status: 401 });
  }

  const saRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!saRaw) {
    return Response.json(
      { error: "FIREBASE_SERVICE_ACCOUNT not configured" },
      { status: 500 },
    );
  }

  let serviceAccount: ServiceAccount;
  try {
    serviceAccount = JSON.parse(saRaw) as ServiceAccount;
  } catch {
    return Response.json(
      { error: "Invalid FIREBASE_SERVICE_ACCOUNT JSON" },
      { status: 500 },
    );
  }

  const payload = (await req.json()) as WebhookPayload;
  const record = payload?.record;
  if (!record?.user_id || !record?.title || !record?.body) {
    return Response.json({ error: "Invalid webhook payload" }, { status: 400 });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const admin = createClient(supabaseUrl, serviceKey);

  const { data: tokens, error } = await admin
    .from("device_tokens")
    .select("token")
    .eq("user_id", record.user_id);

  if (error) {
    return Response.json({ error: error.message }, { status: 500 });
  }
  if (!tokens || tokens.length === 0) {
    return Response.json({ sent: 0, removed: 0, reason: "no_tokens" });
  }

  const accessToken = await getAccessToken(serviceAccount);
  const fcmUrl =
    `https://fcm.googleapis.com/v1/projects/${serviceAccount.project_id}/messages:send`;
  const dataPayload = stringifyData({
    ...(record.data ?? {}),
    notification_id: record.id,
    type: record.type,
  });

  let sent = 0;
  const staleTokens: string[] = [];

  for (const row of tokens) {
    const token = row.token as string;
    const res = await fetch(fcmUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${accessToken}`,
      },
      body: JSON.stringify({
        message: {
          token,
          notification: {
            title: record.title,
            body: record.body,
          },
          data: dataPayload,
          android: {
            priority: "high",
            notification: {
              channel_id: "mitracircle_default",
            },
          },
        },
      }),
    });

    if (res.ok) {
      sent += 1;
      continue;
    }

    const errText = await res.text();
    if (res.status === 404 || errText.includes("UNREGISTERED")) {
      staleTokens.push(token);
    }
  }

  if (staleTokens.length > 0) {
    await admin.from("device_tokens").delete().in("token", staleTokens);
  }

  return Response.json({ sent, removed: staleTokens.length });
});
