// Clubes Edge Function: assess-submit
// Server-side BKT-lite mastery engine:
//   * Computes updated mastery (level 0..3, accuracy, streak, attempts)
//   * Updates public.mastery & public.club_level_progress
//   * Inserts a verified public.log_entries row when a concept reaches mastery
//   * Auto-raises public.escalations when a student misses the same concept twice
//   * Returns { mastered, next_level, needs_help, streak } matching AssessOutcome

import { errorResponse, handleCors, jsonResponse } from "../_shared/cors.ts";
import { requireUser } from "../_shared/supabase.ts";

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

  const clubId = String(body.club_id ?? "").trim();
  const concept = String(body.concept ?? "").trim();
  const level = Math.max(1, Math.min(3, Number(body.level ?? 1)));
  const correct = Boolean(body.correct);
  const attempt = Math.max(1, Number(body.attempt ?? 1));

  if (!clubId || !concept) {
    return errorResponse("club_id and concept are required", 400);
  }

  // Ensure student is a member (or mentor testing) of this club.
  const { data: club } = await adminClient
    .from("clubs")
    .select("id, mentor_id, title")
    .eq("id", clubId)
    .maybeSingle();
  if (!club) return errorResponse("Club not found", 404);

  if (club.mentor_id !== userId) {
    const { data: member } = await adminClient
      .from("memberships")
      .select("id")
      .eq("club_id", clubId)
      .eq("user_id", userId)
      .is("left_at", null)
      .maybeSingle();
    if (!member) return errorResponse("Not a member of this club", 403);
  }

  // Load existing mastery row for (student, club, concept).
  const { data: existing } = await adminClient
    .from("mastery")
    .select("id, level, accuracy, streak, attempts")
    .eq("student_id", userId)
    .eq("club_id", clubId)
    .eq("concept", concept)
    .maybeSingle();

  const prevAttempts = Number(existing?.attempts ?? 0);
  const prevAccuracy = Number(existing?.accuracy ?? 0);
  const prevStreak = Number(existing?.streak ?? 0);
  const prevLevel = Number(existing?.level ?? 0);

  const nextAttempts = prevAttempts + 1;
  const prevCorrectCount = Math.round(prevAccuracy * prevAttempts);
  const nextCorrectCount = prevCorrectCount + (correct ? 1 : 0);
  const nextAccuracy = Number((nextCorrectCount / nextAttempts).toFixed(3));
  const nextStreak = correct ? prevStreak + 1 : 0;

  // BKT-lite mastery progression: 0=new, 1=learning, 2=practising, 3=mastered.
  let masteryLevel = prevLevel;
  if (correct) {
    if (nextStreak >= 2 && (level >= 2 || nextAccuracy >= 0.75)) {
      masteryLevel = 3;
    } else if (nextStreak >= 1) {
      masteryLevel = Math.max(prevLevel, Math.min(2, level));
    }
  } else {
    masteryLevel = Math.max(1, prevLevel);
  }

  const mastered = masteryLevel >= 3;
  const nextQuestionLevel = correct ? Math.min(3, level + 1) : Math.max(1, level - 1);
  const needsHelp = !correct && attempt >= 2;

  await adminClient.from("mastery").upsert(
    {
      student_id: userId,
      club_id: clubId,
      concept,
      level: masteryLevel,
      accuracy: nextAccuracy,
      streak: nextStreak,
      attempts: nextAttempts,
      last_seen_at: new Date().toISOString(),
    },
    { onConflict: "student_id,club_id,concept" },
  );

  // Award XP & update per-club level progress (levels are always per-club).
  const earnedPoints = correct ? (mastered && prevLevel < 3 ? 40 : 15) : 5;
  const { data: clubProg } = await adminClient
    .from("club_level_progress")
    .select("level, points, modules_done, modules_total")
    .eq("club_id", clubId)
    .eq("learner_id", userId)
    .maybeSingle();

  const updatedPoints = Number(clubProg?.points ?? 0) + earnedPoints;
  const updatedModulesDone =
    Number(clubProg?.modules_done ?? 0) + (mastered && prevLevel < 3 ? 1 : 0);
  const updatedLevel = Math.max(1, Math.floor(updatedPoints / 120) + 1);

  await adminClient.from("club_level_progress").upsert(
    {
      club_id: clubId,
      learner_id: userId,
      level: updatedLevel,
      points: updatedPoints,
      modules_done: updatedModulesDone,
      modules_total: Math.max(Number(clubProg?.modules_total ?? 4), updatedModulesDone),
      updated_at: new Date().toISOString(),
    },
    { onConflict: "club_id,learner_id" },
  );

  // Write verified Logbook entry when a student newly masters a concept.
  if (mastered && prevLevel < 3) {
    await adminClient.from("log_entries").insert({
      student_id: userId,
      club_id: clubId,
      title: `Mastered: ${concept}`,
      mode: "assess",
      note: `Completed adaptive assessment (${Math.round(nextAccuracy * 100)}% accuracy).`,
      evidence: {
        concept,
        level,
        accuracy: nextAccuracy,
        streak: nextStreak,
      },
      points: 40,
      verified_by: club.mentor_id,
      verified_at: new Date().toISOString(),
      completed_at: new Date().toISOString(),
    });
  }

  // Auto-escalate to the club mentor when a student gets stuck twice.
  if (needsHelp) {
    const { data: openEsc } = await adminClient
      .from("escalations")
      .select("id")
      .eq("club_id", clubId)
      .eq("student_id", userId)
      .eq("concept", concept)
      .eq("status", "open")
      .maybeSingle();

    if (!openEsc) {
      await adminClient.from("escalations").insert({
        club_id: clubId,
        student_id: userId,
        concept,
        reason: `Missed "${concept}" twice in Assess (level ${level}). Needs mentor nudge.`,
        status: "open",
      });
    }
  }

  return jsonResponse({
    ok: true,
    mastered,
    mastery_level: masteryLevel,
    next_level: nextQuestionLevel,
    needs_help: needsHelp,
    streak: nextStreak,
    points_awarded: earnedPoints,
  });
});
