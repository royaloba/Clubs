// Clubes Edge Function: ai-transcribe-grade
// Two-step teacher photo marking pipeline (AGENTS.md + research/06):
//   Step 1 (DEFAULT): Transcribe handwritten exercise book with confidence score.
//   Step 2 (OPT-IN):  Draft rubric marks & feedback against assignments.rubric.
//
// HARD CONSTRAINT: This function NEVER writes teacher_score, marked_by, or
// marked_at. The AI's grade is strictly a DRAFT until a human teacher confirms it.

import { errorResponse, handleCors, jsonResponse } from "../_shared/cors.ts";
import { callLlm, logAiEvent, requireUser } from "../_shared/supabase.ts";

Deno.serve(async (req) => {
  const cors = handleCors(req);
  if (cors) return cors;
  if (req.method !== "POST") return errorResponse("Method not allowed", 405);

  const auth = await requireUser(req);
  if (!auth) return errorResponse("Unauthorized", 401);

  const { userId, adminClient } = auth;
  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return errorResponse("Invalid JSON body", 400);
  }

  const submissionId = String(body.submission_id ?? "").trim();
  const photoPath = body.photo_path ? String(body.photo_path).trim() : null;
  const includeRubricDraft = Boolean(body.include_rubric_draft ?? false);

  if (!submissionId) return errorResponse("submission_id is required", 400);

  // Load submission + parent assignment and verify caller is teacher/mentor/staff.
  const { data: submission } = await adminClient
    .from("submissions")
    .select("id, assignment_id, student_id, photo_path, transcript")
    .eq("id", submissionId)
    .maybeSingle();
  if (!submission) return errorResponse("Submission not found", 404);

  const { data: assignment } = await adminClient
    .from("assignments")
    .select("id, club_id, school_id, created_by, title, rubric, max_score")
    .eq("id", submission.assignment_id)
    .maybeSingle();
  if (!assignment) return errorResponse("Assignment not found", 404);

  let authorized = assignment.created_by === userId;
  if (!authorized && assignment.club_id) {
    const { data: club } = await adminClient
      .from("clubs")
      .select("mentor_id")
      .eq("id", assignment.club_id)
      .maybeSingle();
    if (club?.mentor_id === userId) authorized = true;
  }
  if (!authorized && assignment.school_id) {
    const { data: staff } = await adminClient
      .from("school_staff")
      .select("role")
      .eq("school_id", assignment.school_id)
      .eq("user_id", userId)
      .in("role", ["head", "admin", "teacher", "bursar"])
      .maybeSingle();
    if (staff) authorized = true;
  }
  if (!authorized) {
    return errorResponse("Only the assigned teacher or mentor can run marking", 403);
  }

  const effectivePath = photoPath ?? submission.photo_path;
  let signedUrl: string | undefined;
  if (effectivePath) {
    const clean = effectivePath.replace(/^submissions-photos\//, "");
    const { data: signed } = await adminClient.storage
      .from("submissions-photos")
      .createSignedUrl(clean, 300);
    signedUrl = signed?.signedUrl;
  }

  // --- STEP 1 (DEFAULT): Handwriting transcription ---
  let transcript = submission.transcript ?? "";
  let ocrConfidence = 0.0;

  if (signedUrl) {
    const ocrRes = await callLlm({
      system:
        "You transcribe Nigerian secondary school handwritten exercise books faithfully. " +
        "Do NOT correct student mistakes. Return STRICT JSON: " +
        "{\"transcript\":\"exact text\",\"confidence\":0.0-1.0,\"unclear_lines\":[...]}.",
      prompt: `Transcribe this handwritten script for assignment "${assignment.title}".`,
      imageUrl: signedUrl,
      maxTokens: 900,
      temperature: 0.1,
      jsonMode: true,
    });

    if (ocrRes?.text) {
      try {
        const cleaned = ocrRes.text
          .replace(/^```[a-zA-Z]*\s*/, "")
          .replace(/\s*```$/, "");
        const parsed = JSON.parse(cleaned);
        transcript = String(parsed.transcript ?? "").trim();
        ocrConfidence = Math.max(0, Math.min(1, Number(parsed.confidence ?? 0.75)));
      } catch {
        transcript = ocrRes.text.trim();
        ocrConfidence = 0.6;
      }
      await logAiEvent(adminClient, {
        userId,
        clubId: assignment.club_id,
        schoolId: assignment.school_id,
        job: "ocr",
        modelId: ocrRes.modelId,
        inputTokens: ocrRes.inputTokens,
        outputTokens: ocrRes.outputTokens,
        costNaira: ocrRes.costNaira,
        latencyMs: ocrRes.latencyMs,
      });
    }
  }

  // --- STEP 2 (OPT-IN): Draft rubric assessment (NEVER finalizes teacher_score) ---
  let aiScore: number | null = null;
  let aiFeedback: string | null = null;
  let aiRubricState: Record<string, unknown> = {};

  if (includeRubricDraft && transcript.length > 0) {
    const rubricJson = JSON.stringify(assignment.rubric ?? []);
    const gradeRes = await callLlm({
      system:
        "You draft rubric feedback for a Nigerian secondary-school teacher to review. " +
        "Your mark is ALWAYS a draft — be concise and evidence-based. Return STRICT JSON: " +
        "{\"draft_score\":int,\"feedback\":\"2 short sentences\",\"criteria\":[{\"criterion\":\"...\",\"met\":true|false,\"points\":int,\"note\":\"...\"}]}.",
      prompt:
        `Assignment: ${assignment.title} (max_score=${assignment.max_score})\n` +
        `Rubric: ${rubricJson}\n\n` +
        `Student transcript:\n"""${transcript}"""`,
      maxTokens: 600,
      temperature: 0.1,
      jsonMode: true,
    });

    if (gradeRes?.text) {
      try {
        const cleaned = gradeRes.text
          .replace(/^```[a-zA-Z]*\s*/, "")
          .replace(/\s*```$/, "");
        const parsed = JSON.parse(cleaned);
        aiScore = Math.max(
          0,
          Math.min(Number(assignment.max_score ?? 100), Number(parsed.draft_score ?? 0)),
        );
        aiFeedback = String(parsed.feedback ?? "").trim();
        aiRubricState = {
          draft: true,
          criteria: Array.isArray(parsed.criteria) ? parsed.criteria : [],
        };
      } catch {
        aiFeedback = "Draft could not be parsed; please mark directly from the transcript.";
      }

      await logAiEvent(adminClient, {
        userId,
        clubId: assignment.club_id,
        schoolId: assignment.school_id,
        job: "grade",
        modelId: gradeRes.modelId,
        inputTokens: gradeRes.inputTokens,
        outputTokens: gradeRes.outputTokens,
        costNaira: gradeRes.costNaira,
        latencyMs: gradeRes.latencyMs,
      });
    }
  }

  // Write ONLY draft/transcription fields. NEVER touch teacher_score/marked_by/marked_at.
  const updatePayload: Record<string, unknown> = {
    photo_path: effectivePath,
    transcript,
    ocr_confidence: Number(ocrConfidence.toFixed(3)),
    status: "reading",
  };
  if (includeRubricDraft) {
    updatePayload.ai_score = aiScore;
    updatePayload.ai_feedback = aiFeedback;
    updatePayload.ai_rubric_state = aiRubricState;
  }

  await adminClient
    .from("submissions")
    .update(updatePayload)
    .eq("id", submissionId);

  return jsonResponse({
    ok: true,
    submission_id: submissionId,
    is_draft: true,
    transcript,
    ocr_confidence: Number(ocrConfidence.toFixed(3)),
    needs_transcript_review: ocrConfidence < 0.85,
    ai_score: aiScore,
    ai_feedback: aiFeedback,
    ai_rubric_state: aiRubricState,
  });
});
