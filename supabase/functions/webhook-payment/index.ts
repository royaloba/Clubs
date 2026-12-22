// Clubes Edge Function: webhook-payment
// Verifies Paystack HMAC-SHA512 webhook signatures, idempotently records
// public.payments (service_role only), and activates either:
//   * a paid club membership (`memberships.payment_state = 'paid'`), OR
//   * a per-class-per-year school subscription (`schools.status = 'active'`).

import { errorResponse, handleCors, jsonResponse } from "../_shared/cors.ts";
import { createAdminClient } from "../_shared/supabase.ts";

async function verifyPaystackSignature(
  rawBody: string,
  signature: string,
  secret: string,
): Promise<boolean> {
  if (!signature || !secret) return false;
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    enc.encode(secret),
    { name: "HMAC", hash: "SHA-512" },
    false,
    ["sign"],
  );
  const sigBuf = await crypto.subtle.sign("HMAC", key, enc.encode(rawBody));
  const expected = Array.from(new Uint8Array(sigBuf))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");

  if (expected.length !== signature.length) return false;
  let diff = 0;
  for (let i = 0; i < expected.length; i++) {
    diff |= expected.charCodeAt(i) ^ signature.charCodeAt(i);
  }
  return diff === 0;
}

Deno.serve(async (req) => {
  const cors = handleCors(req);
  if (cors) return cors;
  if (req.method !== "POST") return errorResponse("Method not allowed", 405);

  const secret = Deno.env.get("PAYSTACK_SECRET_KEY") ?? "";
  const signature = req.headers.get("x-paystack-signature") ?? "";
  const rawBody = await req.text();

  const valid = await verifyPaystackSignature(rawBody, signature, secret);
  if (!valid) {
    return errorResponse("Invalid webhook signature", 401);
  }

  let payload: Record<string, unknown>;
  try {
    payload = JSON.parse(rawBody);
  } catch {
    return errorResponse("Invalid JSON payload", 400);
  }

  const event = String(payload.event ?? "");
  if (event !== "charge.success") {
    return jsonResponse({ ok: true, ignored: event });
  }

  const data = (payload.data ?? {}) as Record<string, unknown>;
  const metadata = (data.metadata ?? {}) as Record<string, unknown>;
  const reference = String(data.reference ?? "").trim();
  const amountKobo = Number(data.amount ?? 0);
  const amountNaira = Math.round(amountKobo / 100);
  const channel = String(data.channel ?? "card");
  const paidAt = String(data.paid_at ?? new Date().toISOString());

  if (!reference || amountNaira <= 0) {
    return errorResponse("Missing payment reference or amount", 400);
  }

  const adminClient = createAdminClient();
  const clubId = metadata.club_id ? String(metadata.club_id) : null;
  const studentId = metadata.student_id ? String(metadata.student_id) : null;
  const payerId = metadata.payer_id ? String(metadata.payer_id) : studentId;
  const schoolId = metadata.school_id ? String(metadata.school_id) : null;
  const paidByParent = Boolean(metadata.paid_by_parent ?? false);

  const method = channel === "bank" || channel === "dedicated_nuban"
    ? "bank_transfer"
    : channel === "ussd"
    ? "ussd"
    : "card";

  // 20% platform fee, 80% mentor share (per base plan.txt §7.3).
  const platformFee = Math.round(amountNaira * 0.20);

  // --- Path A: Paid Club Membership Entitlement ---
  if (clubId && studentId) {
    await adminClient.from("payments").upsert(
      {
        club_id: clubId,
        payer_id: payerId,
        amount_naira: amountNaira,
        platform_fee: platformFee,
        currency: "NGN",
        provider: "paystack",
        provider_ref: reference,
        method,
        status: "success",
        paid_by_parent: paidByParent,
        paid_at: paidAt,
      },
      { onConflict: "provider_ref" },
    );

    await adminClient.from("memberships").upsert(
      {
        club_id: clubId,
        user_id: studentId,
        role: "member",
        payment_state: "paid",
        left_at: null,
      },
      { onConflict: "club_id,user_id" },
    );

    await adminClient.from("audit_log").insert({
      actor_id: payerId,
      action: "club_payment_confirmed",
      target_type: "club",
      target_id: clubId,
      metadata: {
        provider: "paystack",
        provider_ref: reference,
        student_id: studentId,
        amount_naira: amountNaira,
      },
    });

    return jsonResponse({ ok: true, activated: "membership", reference });
  }

  // --- Path B: Per-Class-Per-Year School Subscription Entitlement ---
  if (schoolId) {
    const plan = String(metadata.plan ?? "school");
    const classCount = Math.max(1, Number(metadata.class_count ?? 1));
    const pricePerClass = Math.max(
      0,
      Number(metadata.price_per_class_naira ?? Math.round(amountNaira / classCount)),
    );

    await adminClient
      .from("schools")
      .update({
        plan: ["starter", "school", "network", "custom"].includes(plan)
          ? plan
          : "school",
        class_count: classCount,
        price_per_class_naira: pricePerClass,
        status: "active",
      })
      .eq("id", schoolId);

    await adminClient.from("audit_log").insert({
      actor_id: payerId,
      action: "school_subscription_confirmed",
      target_type: "school",
      target_id: schoolId,
      metadata: {
        provider: "paystack",
        provider_ref: reference,
        plan,
        class_count: classCount,
        amount_naira: amountNaira,
      },
    });

    return jsonResponse({ ok: true, activated: "school", reference });
  }

  return jsonResponse({ ok: true, note: "Verified webhook without club_id or school_id metadata" });
});
