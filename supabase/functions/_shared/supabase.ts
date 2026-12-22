import { createClient, SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

export function createAdminClient(): SupabaseClient {
  return createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export function createUserClient(req: Request): SupabaseClient {
  const authHeader = req.headers.get("Authorization") ?? "";
  return createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export async function requireUser(req: Request): Promise<{
  userId: string;
  email: string | null;
  userClient: SupabaseClient;
  adminClient: SupabaseClient;
} | null> {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) return null;
  const userClient = createUserClient(req);
  const { data, error } = await userClient.auth.getUser();
  if (error || !data?.user) return null;
  return {
    userId: data.user.id,
    email: data.user.email ?? null,
    userClient,
    adminClient: createAdminClient(),
  };
}

export interface LlmCallResult {
  text: string;
  modelId: string;
  inputTokens: number;
  outputTokens: number;
  costNaira: number;
  latencyMs: number;
}

const NGN_PER_USD = Number(Deno.env.get("CLUBES_NGN_PER_USD") ?? "1550");

/**
 * Calls the configured paid zero-training LLM tier (OpenRouter preferred per
 * research/08-model-costs.md, falling back to Gemini paid API if configured).
 * Returns null if no provider key is set so callers can use deterministic fallbacks.
 */
export async function callLlm(options: {
  system: string;
  prompt: string;
  model?: string;
  maxTokens?: number;
  temperature?: number;
  jsonMode?: boolean;
  imageUrl?: string;
}): Promise<LlmCallResult | null> {
  const started = Date.now();
  const openRouterKey = Deno.env.get("OPENROUTER_API_KEY") ?? "";
  const geminiKey = Deno.env.get("GEMINI_API_KEY") ?? "";

  if (openRouterKey) {
    const model = options.model ??
      Deno.env.get("CLUBES_CHAT_MODEL") ??
      "z-ai/glm-5.3-flash";
    const userContent = options.imageUrl
      ? [
          { type: "text", text: options.prompt },
          { type: "image_url", image_url: { url: options.imageUrl } },
        ]
      : options.prompt;

    const res = await fetch("https://openrouter.ai/api/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${openRouterKey}`,
        "Content-Type": "application/json",
        "HTTP-Referer": "https://clubes.app",
        "X-Title": "Clubes AI Tutor",
      },
      body: JSON.stringify({
        model,
        temperature: options.temperature ?? 0.3,
        max_tokens: options.maxTokens ?? 700,
        ...(options.jsonMode ? { response_format: { type: "json_object" } } : {}),
        messages: [
          { role: "system", content: options.system },
          { role: "user", content: userContent },
        ],
      }),
    });

    if (res.ok) {
      const json = await res.json();
      const text = json?.choices?.[0]?.message?.content?.trim() ?? "";
      const inputTokens = Number(json?.usage?.prompt_tokens ?? 0);
      const outputTokens = Number(json?.usage?.completion_tokens ?? 0);
      // GLM-5.3-Flash blended cost (~$0.0353/M in, $0.0773/M out)
      const costUsd = (inputTokens * 0.0353 + outputTokens * 0.0773) / 1_000_000;
      return {
        text,
        modelId: model,
        inputTokens,
        outputTokens,
        costNaira: Number((costUsd * NGN_PER_USD).toFixed(4)),
        latencyMs: Date.now() - started,
      };
    }
  }

  if (geminiKey) {
    const model = Deno.env.get("GEMINI_TEXT_MODEL") ?? "gemini-2.5-flash";
    const url =
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${geminiKey}`;
    const res = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: options.system }] },
        contents: [{ role: "user", parts: [{ text: options.prompt }] }],
        generationConfig: {
          temperature: options.temperature ?? 0.3,
          maxOutputTokens: options.maxTokens ?? 700,
          ...(options.jsonMode ? { responseMimeType: "application/json" } : {}),
        },
      }),
    });

    if (res.ok) {
      const json = await res.json();
      const text =
        json?.candidates?.[0]?.content?.parts
          ?.map((p: { text?: string }) => p.text ?? "")
          .join("")
          .trim() ?? "";
      const inputTokens = Number(json?.usageMetadata?.promptTokenCount ?? 0);
      const outputTokens = Number(json?.usageMetadata?.candidatesTokenCount ?? 0);
      const costUsd = (inputTokens * 0.15 + outputTokens * 0.60) / 1_000_000;
      return {
        text,
        modelId: model,
        inputTokens,
        outputTokens,
        costNaira: Number((costUsd * NGN_PER_USD).toFixed(4)),
        latencyMs: Date.now() - started,
      };
    }
  }

  return null;
}

export async function logAiEvent(
  adminClient: SupabaseClient,
  event: {
    userId?: string | null;
    clubId?: string | null;
    schoolId?: string | null;
    job: "chat" | "ingest" | "ocr" | "grade" | "illustrate" | "classify" | "validate";
    modelId: string;
    inputTokens: number;
    outputTokens: number;
    costNaira: number;
    guardrailRetry?: number;
    fellBack?: boolean;
    latencyMs: number;
  },
): Promise<void> {
  try {
    await adminClient.from("ai_events").insert({
      user_id: event.userId ?? null,
      club_id: event.clubId ?? null,
      school_id: event.schoolId ?? null,
      job: event.job,
      model_id: event.modelId,
      input_tokens: event.inputTokens,
      output_tokens: event.outputTokens,
      cost_naira: event.costNaira,
      guardrail_retry: event.guardrailRetry ?? 0,
      fell_back: event.fellBack ?? false,
      latency_ms: event.latencyMs,
    });
  } catch {
    // Telemetry must never break a student turn.
  }
}

export async function sha256Hex(input: string): Promise<string> {
  const data = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export function sanitizeSvg(svg: string): string {
  return svg
    .replace(/<script[\s\S]*?>[\s\S]*?<\/script>/gi, "")
    .replace(/<foreignObject[\s\S]*?>[\s\S]*?<\/foreignObject>/gi, "")
    .replace(/\son[a-z]+\s*=\s*("[^"]*"|'[^']*'|[^\s>]+)/gi, "")
    .replace(/javascript:/gi, "")
    .replace(/href\s*=\s*["']https?:\/\/[^"']*["']/gi, "")
    .trim();
}
