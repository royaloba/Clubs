// Clubes Edge Function: guardian-consent
// NDPA 2023 verifiable parental consent flow for learners under 18:
//   * action = "request": generates a 6-digit single-use 72h OTP, hashes it
//     with SHA-256 + server salt, persists to public.guardian_consents, and
//     optionally dispatches via WhatsApp/Termii SMS webhook.
//   * action = "verify": validates OTP hash & expiry, marks consent approved,
//     flips profiles.guardian_approved = true via service_role, writes audit_log.
//   * action = "revoke": guardian revokes chat consent -> guardian_approved = false.

import { errorResponse, handleCors, jsonResponse } from "../_shared/cors.ts";
import { createAdminClient, requireUser, sha256Hex } from "../_shared/supabase.ts";

const OTP_SALT = Deno.env.get("GUARDIAN_OTP_SALT") ?? "clubes-ndpa-consent-v1";

function generateSixDigitOtp(): string {
  const buf = new Uint32Array(1);
  crypto.getRandomValues(buf);
  return String(100000 + (buf[0] % 900000));
}

async function dispatchGuardianNotice(phone: string, otp: string, childName: string) {
  const webhookUrl = Deno.env.get("WHATSAPP_WEBHOOK_URL") ?? "";
  if (!webhookUrl) return;
  try {
    await fetch(webhookUrl, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        to: phone,
        message:
          `Clubes Parent Approval: Use code ${otp} within 72 hours to approve ` +
          `${childName}'s guided school club chat. Never share this code with anyone.`,
      }),
    });
  } catch {
    // Non-fatal in dev/staging; consent record is still saved.
  }
}

Deno.serve(async (req) => {
  const cors = handleCors(req);
  if (cors) return cors;
  if (req.method !== "POST") return errorResponse("Method not allowed", 405);

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return errorResponse("Invalid JSON body", 400);
  }

  const action = String(body.action ?? "").trim();
  const childId = String(body.child_id ?? "").trim();
  if (!childId) return errorResponse("child_id is required", 400);

  const adminClient = createAdminClient();
  const auth = await requireUser(req);

  const { data: childProfile } = await adminClient
    .from("profiles")
    .select("id, display_name, guardian_id")
    .eq("id", childId)
    .maybeSingle();
  if (!childProfile) return errorResponse("Child profile not found", 404);

  // --- ACTION 1: Request 72-hour single-use OTP ---
  if (action === "request") {
    if (!auth) return errorResponse("Unauthorized", 401);
    if (auth.userId !== childId && childProfile.guardian_id !== auth.userId) {
      return errorResponse("Only the learner or linked guardian may request consent", 403);
    }

    const guardianPhone = String(body.guardian_phone ?? "").trim();
    const guardianEmail = body.guardian_email ? String(body.guardian_email).trim() : null;
    if (guardianPhone.length < 7) {
      return errorResponse("A valid guardian_phone is required", 400);
    }

    const otp = generateSixDigitOtp();
    const otpHash = await sha256Hex(`${OTP_SALT}:${childId}:${otp}`);
    const expiresAt = new Date(Date.now() + 72 * 60 * 60 * 1000).toISOString();

    // Expire any older pending consent requests for this child.
    await adminClient
      .from("guardian_consents")
      .update({ status: "expired" })
      .eq("child_id", childId)
      .eq("status", "pending");

    const { data: consent, error } = await adminClient
      .from("guardian_consents")
      .insert({
        child_id: childId,
        guardian_id: childProfile.guardian_id ?? (auth.userId !== childId ? auth.userId : null),
        guardian_phone: guardianPhone,
        guardian_email: guardianEmail,
        otp_hash: otpHash,
        policy_version: String(body.policy_version ?? "2026-11"),
        status: "pending",
        expires_at: expiresAt,
      })
      .select("id, expires_at")
      .single();

    if (error) return errorResponse("Could not create consent request", 500);

    await dispatchGuardianNotice(guardianPhone, otp, childProfile.display_name);

    await adminClient.from("audit_log").insert({
      actor_id: auth.userId,
      action: "guardian_consent_requested",
      target_type: "profile",
      target_id: childId,
      metadata: { consent_id: consent.id, expires_at: expiresAt },
    });

    return jsonResponse({
      ok: true,
      consent_id: consent.id,
      expires_at: consent.expires_at,
    });
  }

  // --- ACTION 2: Verify single-use OTP & approve ---
  if (action === "verify") {
    const otp = String(body.otp ?? "").trim();
    const policyVersion = String(body.policy_version ?? "2026-11");
    if (otp.length < 4) return errorResponse("Invalid OTP", 400);

    const otpHash = await sha256Hex(`${OTP_SALT}:${childId}:${otp}`);
    const nowIso = new Date().toISOString();

    const { data: consent } = await adminClient
      .from("guardian_consents")
      .select("id, guardian_id, expires_at")
      .eq("child_id", childId)
      .eq("otp_hash", otpHash)
      .eq("status", "pending")
      .gt("expires_at", nowIso)
      .order("created_at", { ascending: false })
      .limit(1)
      .maybeSingle();

    if (!consent) {
      return errorResponse("Consent code is invalid or expired", 400);
    }

    const guardianId =
      consent.guardian_id ??
      (auth && auth.userId !== childId ? auth.userId : childProfile.guardian_id);

    await adminClient
      .from("guardian_consents")
      .update({
        status: "approved",
        policy_version: policyVersion,
        guardian_id: guardianId,
        approved_at: nowIso,
      })
      .eq("id", consent.id);

    await adminClient
      .from("profiles")
      .update({
        guardian_approved: true,
        ...(guardianId ? { guardian_id: guardianId } : {}),
      })
      .eq("id", childId);

    await adminClient.from("audit_log").insert({
      actor_id: guardianId ?? auth?.userId ?? null,
      action: "guardian_consent_approved",
      target_type: "profile",
      target_id: childId,
      metadata: { consent_id: consent.id, policy_version: policyVersion },
    });

    return jsonResponse({ ok: true, approved: true, consent_id: consent.id });
  }

  // --- ACTION 3: Revoke consent ---
  if (action === "revoke") {
    if (!auth) return errorResponse("Unauthorized", 401);
    if (childProfile.guardian_id !== auth.userId) {
      return errorResponse("Only the linked guardian can revoke consent", 403);
    }

    const nowIso = new Date().toISOString();
    await adminClient
      .from("guardian_consents")
      .update({ status: "revoked", revoked_at: nowIso })
      .eq("child_id", childId)
      .eq("status", "approved");

    await adminClient
      .from("profiles")
      .update({ guardian_approved: false })
      .eq("id", childId);

    await adminClient.from("audit_log").insert({
      actor_id: auth.userId,
      action: "guardian_consent_revoked",
      target_type: "profile",
      target_id: childId,
      metadata: { revoked_at: nowIso },
    });

    return jsonResponse({ ok: true, approved: false });
  }

  return errorResponse("Unsupported action; use request, verify, or revoke", 400);
});
