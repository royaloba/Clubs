// Clubes Edge Function: ai-illustrate
// Two cost-governed illustration paths (base plan.txt Part 6.2 Tier 3):
//   1. kind = "cover": Generates club cover art ONCE per club server-side,
//      stores in public bucket `club-art/<club_id>/cover.png` (or WebP),
//      and updates `clubs.cover_url`.
//   2. kind = "diagram": Generates a lightweight, sanitized SVG or JSON Canvas
//      diagram (< 3 KB) for lesson cards and chat explanations.

import { errorResponse, handleCors, jsonResponse } from "../_shared/cors.ts";
import {
  callLlm,
  logAiEvent,
  requireUser,
  sanitizeSvg,
  sha256Hex,
} from "../_shared/supabase.ts";

const TONE_HEX: Record<string, string> = {
  blue: "#3B3BF5",
  pink: "#FF6FA5",
  sun: "#FFCF33",
  mint: "#5FDDB0",
};

function fallbackSvgDiagram(title: string, tone: string): string {
  const accent = TONE_HEX[tone] ?? "#3B3BF5";
  const safeTitle = title.replace(/[<>&"']/g, "").slice(0, 36) || "Concept Map";
  return `<svg viewBox="0 0 320 180" xmlns="http://www.w3.org/2000/svg">
  <rect x="4" y="4" width="312" height="172" rx="18" fill="#171934" stroke="${accent}" stroke-width="2"/>
  <circle cx="72" cy="94" r="30" fill="${accent}" fill-opacity="0.22" stroke="${accent}" stroke-width="2.5"/>
  <circle cx="160" cy="94" r="30" fill="#5FDDB0" fill-opacity="0.20" stroke="#5FDDB0" stroke-width="2.5"/>
  <circle cx="248" cy="94" r="30" fill="#FFCF33" fill-opacity="0.20" stroke="#FFCF33" stroke-width="2.5"/>
  <line x1="102" y1="94" x2="130" y2="94" stroke="#EEF0FF" stroke-width="2"/>
  <line x1="190" y1="94" x2="218" y2="94" stroke="#EEF0FF" stroke-width="2"/>
  <text x="160" y="34" text-anchor="middle" fill="#EEF0FF" font-family="sans-serif" font-size="14" font-weight="700">${safeTitle}</text>
  <text x="72" y="98" text-anchor="middle" fill="#EEF0FF" font-family="sans-serif" font-size="11">Input</text>
  <text x="160" y="98" text-anchor="middle" fill="#EEF0FF" font-family="sans-serif" font-size="11">Process</text>
  <text x="248" y="98" text-anchor="middle" fill="#EEF0FF" font-family="sans-serif" font-size="11">Result</text>
</svg>`;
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

  const kind = String(body.kind ?? "diagram");
  const clubId = String(body.club_id ?? "").trim();
  const prompt = String(body.prompt ?? "").trim();
  const tone = String(body.tone ?? "blue");
  const materialId = body.material_id ? String(body.material_id) : null;

  if (!clubId || !prompt) {
    return errorResponse("club_id and prompt are required", 400);
  }

  const { data: club } = await adminClient
    .from("clubs")
    .select("id, mentor_id, title, tone, cover_url")
    .eq("id", clubId)
    .maybeSingle();
  if (!club) return errorResponse("Club not found", 404);

  const isMentor = club.mentor_id === userId;
  const promptHash = (await sha256Hex(`${kind}:${clubId}:${prompt}`)).slice(0, 16);

  // --- PATH 1: Server-side Club Cover Art (mentor only, cached once per club) ---
  if (kind === "cover") {
    if (!isMentor) {
      return errorResponse("Only the club mentor can generate club cover art", 403);
    }

    const geminiKey = Deno.env.get("GEMINI_API_KEY") ?? "";
    const imageModel = Deno.env.get("GEMINI_IMAGE_MODEL") ?? "gemini-2.5-flash-image";
    const accent = TONE_HEX[tone || club.tone] ?? "#3B3BF5";
    const artPrompt =
      `Warm flat-editorial geometric illustration for a Nigerian secondary school learning club titled "${club.title}". ` +
      `Subject: ${prompt}. Palette anchored on ${accent} with crisp shapes from #3B3BF5, #FF6FA5, #FFCF33, #5FDDB0 on deep ink #15152E. ` +
      "Clean educational objects, instruments, notebooks, circuits or models. NO photorealistic people, NO children faces, NO text overlays.";

    let publicUrl: string | null = null;
    const started = Date.now();

    if (geminiKey) {
      const res = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${imageModel}:generateContent?key=${geminiKey}`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            contents: [{ role: "user", parts: [{ text: artPrompt }] }],
            generationConfig: { responseModalities: ["IMAGE"] },
          }),
        },
      );

      if (res.ok) {
        const json = await res.json();
        const parts = json?.candidates?.[0]?.content?.parts ?? [];
        const imgPart = parts.find(
          (p: { inlineData?: { data?: string; mimeType?: string } }) =>
            p.inlineData?.data,
        );

        if (imgPart?.inlineData?.data) {
          const mime = String(imgPart.inlineData.mimeType ?? "image/webp");
          const ext = mime.includes("webp") ? "webp" : "png";
          const raw = Uint8Array.from(
            atob(imgPart.inlineData.data),
            (c) => c.charCodeAt(0),
          );
          const storagePath = `${clubId}/cover-${promptHash}.${ext}`;
          const { error: uploadErr } = await adminClient.storage
            .from("club-art")
            .upload(storagePath, raw, { contentType: mime, upsert: true });

          if (!uploadErr) {
            const { data: pub } = adminClient.storage
              .from("club-art")
              .getPublicUrl(storagePath);
            publicUrl = pub.publicUrl;

            await adminClient
              .from("clubs")
              .update({ cover_url: publicUrl })
              .eq("id", clubId);

            await adminClient.from("club_illustrations").insert({
              club_id: clubId,
              kind: "cover",
              title: club.title,
              storage_path: storagePath,
              public_url: publicUrl,
              prompt_hash: promptHash,
              created_by: userId,
            });
          }
        }

        await logAiEvent(adminClient, {
          userId,
          clubId,
          job: "illustrate",
          modelId: imageModel,
          inputTokens: 120,
          outputTokens: 0,
          costNaira: 35,
          latencyMs: Date.now() - started,
        });
      }
    }

    // Fallback to clean SVG cover if Imagen key is not configured.
    if (!publicUrl) {
      const svg = fallbackSvgDiagram(club.title, tone || club.tone);
      const storagePath = `${clubId}/cover-${promptHash}.svg`;
      await adminClient.storage
        .from("club-art")
        .upload(storagePath, new TextEncoder().encode(svg), {
          contentType: "image/svg+xml",
          upsert: true,
        });
      const { data: pub } = adminClient.storage
        .from("club-art")
        .getPublicUrl(storagePath);
      publicUrl = pub.publicUrl;
      await adminClient.from("clubs").update({ cover_url: publicUrl }).eq("id", clubId);
    }

    return jsonResponse({
      ok: true,
      kind: "cover",
      cover_url: publicUrl,
    });
  }

  // --- PATH 2: Lightweight Code-Driven SVG Diagram (< 3 KB, works on 2G) ---
  const llm = await callLlm({
    system:
      "Return ONLY a clean, self-contained educational SVG (<svg viewBox=\"0 0 320 180\" xmlns=\"http://www.w3.org/2000/svg\">...</svg>) " +
      "using Clubes colours (#3B3BF5, #FF6FA5, #FFCF33, #5FDDB0, #171934, #EEF0FF). " +
      "No <script>, no event handlers, no external links, clear short labels.",
    prompt: `Draw a clear instructional diagram for "${club.title}": ${prompt}`,
    maxTokens: 650,
    temperature: 0.2,
  });

  let svg = fallbackSvgDiagram(prompt, tone || club.tone);
  if (llm?.text && llm.text.includes("<svg")) {
    const start = llm.text.indexOf("<svg");
    const end = llm.text.lastIndexOf("</svg>");
    if (end > start) {
      svg = sanitizeSvg(llm.text.slice(start, end + 6));
    }
    await logAiEvent(adminClient, {
      userId,
      clubId,
      job: "illustrate",
      modelId: llm.modelId,
      inputTokens: llm.inputTokens,
      outputTokens: llm.outputTokens,
      costNaira: llm.costNaira,
      latencyMs: llm.latencyMs,
    });
  }

  await adminClient.from("club_illustrations").insert({
    club_id: clubId,
    material_id: materialId,
    kind: "diagram_svg",
    title: prompt.slice(0, 80),
    svg_markup: svg,
    prompt_hash: promptHash,
    created_by: userId,
  });

  return jsonResponse({
    ok: true,
    kind: "diagram_svg",
    svg,
  });
});
