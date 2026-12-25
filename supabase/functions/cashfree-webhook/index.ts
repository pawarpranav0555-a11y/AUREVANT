import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const out = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

function b64(value: Uint8Array) {
  let binary = "";
  for (const byte of value) binary += String.fromCharCode(byte);
  return btoa(binary);
}

async function sign(secret: string, message: string) {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  return b64(
    new Uint8Array(
      await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(message)),
    ),
  );
}

async function digest(value: string) {
  const bytes = new Uint8Array(
    await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value)),
  );
  return [...bytes].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

function constantTimeEqual(a: string, b: string) {
  if (a.length !== b.length) return false;
  let mismatch = 0;
  for (let i = 0; i < a.length; i++) {
    mismatch |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return mismatch === 0;
}

async function markNeedsReview(
  db: ReturnType<typeof createClient>,
  eventId: string,
  error: { code?: string; message?: string },
) {
  const { error: updateError } = await db
    .from("payment_webhook_events")
    .update({
      processing_status: "needs_review",
      error_code: error.code ?? "PROCESSING_FAILED",
      error_message: String(error.message ?? "").slice(0, 500),
    })
    .eq("provider_event_id", eventId);
  return updateError;
}

async function markProcessed(db: ReturnType<typeof createClient>, eventId: string) {
  const { error } = await db
    .from("payment_webhook_events")
    .update({
      processing_status: "processed",
      processed_at: new Date().toISOString(),
      error_code: null,
      error_message: null,
    })
    .eq("provider_event_id", eventId);
  return error;
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return out(405, { error: "Method not allowed" });

  const url = Deno.env.get("SUPABASE_URL");
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const secrets = [
    Deno.env.get("CASHFREE_WEBHOOK_SECRET"),
    Deno.env.get("CASHFREE_CLIENT_SECRET_LIVE"),
    Deno.env.get("CASHFREE_CLIENT_SECRET_SANDBOX"),
    Deno.env.get("CASHFREE_CLIENT_SECRET"),
  ].filter((value): value is string => !!value);

  if (!url || !service || secrets.length === 0) {
    return out(503, { error: "Webhook not configured." });
  }

  const raw = await req.text();
  const signature = req.headers.get("x-webhook-signature") ?? "";
  const timestamp = req.headers.get("x-webhook-timestamp") ?? "";

  if (!signature || !timestamp || !/^[0-9]+$/.test(timestamp)) {
    return out(400, { error: "Missing signature headers." });
  }

  let verified = false;
  for (const secret of secrets) {
    const expected = await sign(secret, timestamp + raw);
    if (constantTimeEqual(signature, expected)) {
      verified = true;
      break;
    }
  }

  if (!verified) {
    console.warn(
      "Cashfree webhook signature mismatch",
      JSON.stringify({
        configured_secret_candidates: secrets.length,
        body_length: raw.length,
        has_signature: !!signature,
        has_timestamp: !!timestamp,
      }),
    );
    return out(401, { error: "Invalid signature." });
  }

  let event: any;
  try {
    event = JSON.parse(raw);
  } catch {
    return out(400, { error: "Invalid JSON." });
  }

  const orderId = event?.data?.order?.order_id ?? event?.data?.order_id;
  const payment = event?.data?.payment;
  const status = String(payment?.payment_status ?? "").toUpperCase();
  const paymentId = String(payment?.cf_payment_id ?? "");
  const amount = Number(payment?.payment_amount);
  const currency = String(payment?.payment_currency ?? "").toUpperCase();

  if (!orderId || !paymentId || !Number.isFinite(amount) || amount <= 0) {
    return out(400, { error: "Missing payment fields." });
  }

  const db = createClient(url, service, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const payloadHash = await digest(raw);
  const eventId = `${orderId}:${paymentId}:${status}`;

  const { error: insertError } = await db
    .from("payment_webhook_events")
    .insert({
      provider: "cashfree",
      provider_event_id: eventId,
      provider_order_id: orderId,
      provider_payment_id: paymentId,
      event_type: status,
      signature_verified: true,
      processing_status: "received",
      payload_sha256: payloadHash,
    });

  if (insertError?.code === "23505") {
    const { data: existing, error: lookupError } = await db
      .from("payment_webhook_events")
      .select("processing_status,received_at")
      .eq("provider_event_id", eventId)
      .maybeSingle();

    if (lookupError || !existing) {
      return out(500, { error: "Could not inspect duplicate webhook event." });
    }

    if (existing.processing_status === "processed" ||
        existing.processing_status === "ignored") {
      return out(200, { received: true, duplicate: true });
    }

    const retryable = ["failed", "needs_review"].includes(
      existing.processing_status,
    );
    const staleReceived = existing.processing_status === "received" &&
      Date.parse(existing.received_at) < Date.now() - 10 * 60 * 1000;

    if (!retryable && !staleReceived) {
      return out(409, { received: true, in_progress: true });
    }

    let claimQuery = db
      .from("payment_webhook_events")
      .update({
        processing_status: "received",
        received_at: new Date().toISOString(),
        processed_at: null,
        error_code: null,
        error_message: null,
      })
      .eq("provider_event_id", eventId)
      .eq("processing_status", existing.processing_status);

    if (staleReceived) {
      claimQuery = claimQuery.lt(
        "received_at",
        new Date(Date.now() - 10 * 60 * 1000).toISOString(),
      );
    }

    const { data: claimed, error: claimError } = await claimQuery
      .select("id")
      .maybeSingle();

    if (claimError) {
      return out(500, { error: "Could not claim webhook retry." });
    }
    if (!claimed) {
      return out(409, { received: true, in_progress: true });
    }
  } else if (insertError) {
    return out(500, { error: "Webhook event could not be recorded." });
  }

  const amountPaise = Math.round(amount * 100);

  if (status === "SUCCESS") {
    // A previous attempt may have committed the payment but failed to mark
    // the webhook event processed. Confirm the committed row before retrying
    // the payment RPC, so the retry cannot create duplicate side effects.
    const { data: existingPayment, error: paymentLookupError } = await db
      .from("payments")
      .select(
        "payment_status,provider_payment_id,charged_amount_minor,charged_currency",
      )
      .eq("provider", "cashfree")
      .eq("provider_order_id", orderId)
      .maybeSingle();

    if (paymentLookupError) {
      await markNeedsReview(db, eventId, paymentLookupError);
      return out(409, { error: "Payment needs reconciliation." });
    }

    if (existingPayment?.payment_status === "succeeded") {
      const matches = existingPayment.provider_payment_id === paymentId &&
        Number(existingPayment.charged_amount_minor) === amountPaise &&
        String(existingPayment.charged_currency).toUpperCase() === currency &&
        currency === "INR";

      if (!matches) {
        const reviewError = await markNeedsReview(db, eventId, {
          code: "SUCCEEDED_PAYMENT_MISMATCH",
          message: "A successful payment exists with different provider details.",
        });
        if (reviewError) {
          return out(500, { error: "Could not record payment mismatch." });
        }
        return out(409, { error: "Payment needs reconciliation." });
      }

      const processedError = await markProcessed(db, eventId);
      if (processedError) {
        return out(500, { error: "Payment verified; webhook event update failed." });
      }
      return out(200, { received: true, duplicate: true, verified: true });
    }

    const { data, error } = await db.rpc(
      "confirm_cashfree_winner_payment",
      {
        p_provider_order_id: orderId,
        p_provider_payment_id: paymentId,
        p_amount_minor: amountPaise,
        p_currency: currency,
        p_event_payload_sha256: payloadHash,
      },
    );

    if (error) {
      const reviewError = await markNeedsReview(db, eventId, error);
      if (reviewError) {
        return out(500, { error: "Payment failed and review status could not be saved." });
      }
      return out(409, { error: "Payment needs reconciliation." });
    }

    const processedError = await markProcessed(db, eventId);
    if (processedError) {
      return out(500, { error: "Payment verified; webhook event update failed." });
    }
    return out(200, { received: true, result: data });
  }

  if (["FAILED", "USER_DROPPED"].includes(status)) {
    const { error } = await db
      .from("payments")
      .update({
        payment_status: "failed",
        updated_at: new Date().toISOString(),
      })
      .eq("provider", "cashfree")
      .eq("provider_order_id", orderId)
      .in("payment_status", ["created", "pending"]);

    if (error) {
      const reviewError = await markNeedsReview(db, eventId, error);
      if (reviewError) {
        return out(500, { error: "Failed payment event could not be recorded." });
      }
      return out(409, { error: "Payment needs reconciliation." });
    }
  } else if (["PENDING", "NOT_ATTEMPTED"].includes(status)) {
    const { error } = await db
      .from("payments")
      .update({
        payment_status: "pending",
        updated_at: new Date().toISOString(),
      })
      .eq("provider", "cashfree")
      .eq("provider_order_id", orderId)
      .in("payment_status", ["created", "pending"]);

    if (error) {
      const reviewError = await markNeedsReview(db, eventId, error);
      if (reviewError) {
        return out(500, { error: "Pending payment event could not be recorded." });
      }
      return out(409, { error: "Payment needs reconciliation." });
    }
  }

  const processedError = await markProcessed(db, eventId);
  if (processedError) {
    return out(500, { error: "Webhook event update failed." });
  }
  return out(200, { received: true, status });
});
