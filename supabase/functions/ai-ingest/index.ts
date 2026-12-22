// Clubes Edge Function: ai-ingest
// Turns mentor-uploaded material into grounded DRAFT learning_objects
// (Tutor steps, Imagine analogy/sandbox, Assess 3-level questions) for
// teacher review and publication.

import { errorResponse, handleCors, jsonResponse } from "../_shared/cors.ts";
import { callLlm, logAiEvent, requireUser } from "../_shared/supabase.ts";

function buildPromptForMode(
  mode: string,
  clubTitle: string,
  clubFocus: string,
  materialText: string,
  studentLevel: number,
): string {
  const base =
    `You are Lucy, the Clubes AI tutor for Nigerian students aged ${studentLevel} ` +
    `in "${clubTitle}" (${clubFocus}). Use ONLY the mentor source material below. ` +
    "Output STRICT JSON only with no markdown fences.\n\n" +
    `Source material:\n---\n${materialText.slice(0, 12000)}\n---\n\n`;

  if (mode === "imagine") {
    return (
      base +
      `Return JSON: {"title":"max 7 words","concepts":["2-5 concepts"],"difficulty":1,"body":{"analogy":{"title":"one line","mapping":[{"from":"everyday Nigerian thing","to":"concept"}],"body":"short explanation"},"what_if":{"prompt":"question","options":["A","B","C","D"],"correct_index":0,"explain":"why"}}}`
    );
  }
  if (mode === "assess") {
    return (
      base +
      `Return JSON: {"title":"max 7 words","concepts":["2-5 concepts"],"difficulty":1,"body":{"questions":[{"level":1,"kind":"Concept check","prompt":"...","options":["A","B","C","D"],"correct_index":0,"explain":"..."},{"level":2,"kind":"Change one thing","prompt":"...","options":["A","B","C","D"],"correct_index":1,"explain":"..."},{"level":3,"kind":"Put it together","prompt":"...","options":["A","B","C","D"],"correct_index":2,"explain":"..."}]}}`
    );
  }
  return (
    base +
    `Return JSON: {"title":"max 7 words","concepts":["2-5 concepts"],"difficulty":1,"body":{"steps":[{"heading":"max 6 words","body":"2-3 short sentences","check":"friendly check question"}]}}`
  );
}

function deterministicFallback(mode: string, title: string, materialText: string) {
  const lines = materialText
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter((l) => l.length > 4)
    .slice(0, 4);
  const concepts = lines.length > 0 ? lines : [title || "Core Concept"];

  if (mode === "imagine") {
    return {
      title: `Explore ${title}`,
      concepts,
      difficulty: 1,
      body: {
        analogy: {
          title: `Seeing ${concepts[0]} in everyday life`,
          mapping: [{ from: "Daily school setup", to: concepts[0] }],
          body: `Think of ${concepts[0]} like planning your route to school — changing one part changes the outcome.`,
        },
        what_if: {
          prompt: `What changes first if you double the main input in ${concepts[0]}?`,
          options: [
            "The output responds proportionally",
            "Nothing ever changes",
            "The system disappears",
            "Units no longer matter",
          ],
          correct_index: 0,
          explain: "Review the mentor's notes on how the variables connect.",
        },
      },
    };
  }

  if (mode === "assess") {
    return {
      title: `Check: ${title}`,
      concepts,
      difficulty: 1,
      body: {
        questions: [
          {
            level: 1,
            kind: "Concept check",
            prompt: `Which key idea sits at the centre of "${concepts[0]}"?`,
            options: [
              concepts[0],
              "Unrelated topic",
              "Guessing without reading",
              "None of the notes",
            ],
            correct_index: 0,
            explain: `This comes directly from your mentor's material on ${title}.`,
          },
        ],
      },
    };
  }

  return {
    title: title || "Guided Lesson",
    concepts,
    difficulty: 1,
    body: {
      steps: concepts.map((c, idx) => ({
        heading: `Step ${idx + 1}: ${c.slice(0, 42)}`,
        body: `Read this key point from your mentor's notes: ${c}.`,
        check: `In your own words, why does "${c.slice(0, 32)}" matter?`,
      })),
    },
  };
}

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

  const materialId = String(body.material_id ?? "").trim();
  const mode = body.mode ? String(body.mode) : null;
  const studentLevel = Number(body.student_level ?? 14);
  const rawTextOverride = body.extracted_text ? String(body.extracted_text) : null;

  if (!materialId) return errorResponse("material_id is required", 400);

  const { data: material } = await adminClient
    .from("materials")
    .select("id, club_id, title, extracted_text, ai_outline")
    .eq("id", materialId)
    .maybeSingle();
  if (!material) return errorResponse("Material not found", 404);

  const { data: club } = await adminClient
    .from("clubs")
    .select("id, mentor_id, title, focus")
    .eq("id", material.club_id)
    .maybeSingle();
  if (!club) return errorResponse("Club not found", 404);

  // Only the club mentor may ingest/generate drafts; members can read published drafts.
  const isMentor = club.mentor_id === userId;
  if (!isMentor && !mode) {
    return errorResponse("Only the club mentor can ingest club material", 403);
  }

  const sourceText =
    rawTextOverride ||
    material.extracted_text ||
    (Array.isArray(material.ai_outline) ? material.ai_outline.join("\n") : "") ||
    material.title;

  const modesToGenerate = mode && ["tutor", "imagine", "assess"].includes(mode)
    ? [mode]
    : ["tutor", "imagine", "assess"];

  const results: Record<string, unknown> = {};
  const outlineConcepts = new Set<string>();

  for (let i = 0; i < modesToGenerate.length; i++) {
    const m = modesToGenerate[i];
    const prompt = buildPromptForMode(
      m,
      club.title,
      club.focus,
      sourceText,
      studentLevel,
    );

    const llm = await callLlm({
      system: "You are a Nigerian secondary-school curriculum assistant. Return valid JSON only.",
      prompt,
      maxTokens: 1100,
      jsonMode: true,
    });

    let parsed = deterministicFallback(m, material.title, sourceText);
    if (llm?.text) {
      try {
        const cleaned = llm.text
          .replace(/^```[a-zA-Z]*\s*/, "")
          .replace(/\s*```$/, "");
        const candidate = JSON.parse(cleaned);
        if (candidate && typeof candidate === "object" && candidate.body) {
          parsed = candidate;
        }
      } catch {
        // Keep deterministic fallback.
      }
      await logAiEvent(adminClient, {
        userId,
        clubId: club.id,
        job: "ingest",
        modelId: llm.modelId,
        inputTokens: llm.inputTokens,
        outputTokens: llm.outputTokens,
        costNaira: llm.costNaira,
        latencyMs: llm.latencyMs,
      });
    }

    if (Array.isArray(parsed.concepts)) {
      for (const c of parsed.concepts) outlineConcepts.add(String(c));
    }

    // Store as DRAFT so the teacher always reviews before publishing.
    if (isMentor) {
      await adminClient.from("learning_objects").insert({
        club_id: club.id,
        material_id: material.id,
        mode: m,
        title: String(parsed.title ?? material.title),
        body: parsed.body ?? {},
        difficulty: Number(parsed.difficulty ?? 1),
        sequence: i,
        status: "draft",
        created_by: userId,
      });
    }
    results[m] = parsed;
  }

  if (isMentor) {
    await adminClient
      .from("materials")
      .update({
        status: "ready",
        extracted_text: sourceText,
        ai_outline: Array.from(outlineConcepts),
      })
      .eq("id", material.id);
  }

  return jsonResponse({
    ok: true,
    material_id: material.id,
    content: mode ? results[mode] : results,
    drafts: results,
    outline: Array.from(outlineConcepts),
  });
});
