import 'package:flutter/material.dart';

/// THE JOB A MODEL IS BEING ASKED TO DO.
///
/// This is the single most important cost lever in the product. A school
/// paying ₦150 per student per term cannot afford a frontier model for
/// every chat turn, but it also cannot afford a weak model that
/// hallucinates to a child. The answer is to route: cheap model for the
/// bulk, strong model only for the rare escalation.
///
/// The prices, benchmarks and fallbacks below come from
/// research/08-model-costs.md, which checked every provider's own pricing
/// page on 20 October 2026. Re-verify them before launch — they are the
/// kind of number that moves.
enum AiJob {
  /// Everyday student chat, hints, explanation of one concept.
  chat,

  /// Turning mentor material into Tutor / Imagine / Assess content.
  generate,

  /// Reading a photo of handwritten work and turning it into text.
  ocr,

  /// Marking work against a rubric and writing feedback a teacher can
  /// accept or correct.
  grade,

  /// Short classification work: routing a message to the right mode,
  /// detecting a stuck student, summarising a long thread.
  classify,
}

/// How much the model is allowed to think before answering.
enum ReasoningEffort {
  none('none'),
  low('low'),
  medium('medium'),
  high('high'),
  max('max');

  const ReasoningEffort(this.wire);
  final String wire;
}

/// Where a model is served from. The distinction matters for two reasons:
/// the aggregator prices are far lower, and the data-retention terms
/// differ between first-party free tiers and paid tiers.
enum ModelProvider {
  /// The model's own API.
  firstParty('first-party'),

  /// A reseller such as OpenRouter, Groq, Together or Fireworks. Usually
  /// several times cheaper for the same open-weight model.
  aggregator('aggregator'),

  /// Runs on the device itself. No API cost, and it works with no signal.
  onDevice('on-device');

  const ModelProvider(this.wire);

  /// The value sent to the backend router.
  final String wire;
}

/// A concrete model choice for a job.
class ModelChoice {
  const ModelChoice({
    required this.id,
    required this.label,
    required this.provider,
    required this.inputPerMillion,
    required this.outputPerMillion,
    this.vision = false,
    this.onDevice = false,
    this.reasoning = ReasoningEffort.low,
    this.structuredOutput = true,
    this.notes = '',
  });

  /// The identifier sent to the backend router.
  final String id;
  final String label;
  final ModelProvider provider;

  /// USD per million input tokens.
  final double inputPerMillion;

  /// USD per million output tokens.
  final double outputPerMillion;
  final bool vision;

  /// True when the model can run on the phone itself — no API cost, and
  /// it works with no signal.
  final bool onDevice;

  /// How much the model is allowed to think. A reasoning model left at
  /// "max" on the chat path roughly triples the bill, because output
  /// tokens are always the expensive half.
  final ReasoningEffort reasoning;

  /// Whether the provider guarantees strict JSON schema output. The
  /// grading and OCR chains depend on this, so a fallback without it is
  /// not a legal fallback for those jobs.
  final bool structuredOutput;

  final String notes;

  bool get isFree => inputPerMillion == 0 && outputPerMillion == 0;

  /// Rough blended cost per 1000 tokens of input plus 1000 of output.
  double get costPerKiloTokens =>
      (inputPerMillion + outputPerMillion) / 2000;
}

/// Routes each [AiJob] to a model.
///
/// Pricing and term cost budget updated to match
/// `research/r2-07-ai-models-ocr-tts-cost.md` (October 2026 vendor rates,
/// FX ₦1,324.60/USD, 500 students over a 13-week term):
///
///   Target route (GLM-5.3-Flash + on-device chat/TTS/embeddings):
///     ₦10.65 per student per term (within the ₦10.65–18 target band)
///   Cheap cloud route (GLM-5.3-Flash everywhere + Google Standard TTS):
///     ₦21.32 per student per term
///   Balanced quality-first ceiling (Haiku 5.5 + Gemini 3.5 Flash-Lite marking):
///     ₦44.68 per student per term
///
/// Schools pay per class per year (Starter ₦25,000/class/year ≈ ₦333/student/
/// term at 25 learners), so the target route stays at ~3.2% of revenue.
class ModelRouter {
  const ModelRouter({
    this.chat = defaultChat,
    this.generate = defaultGenerate,
    this.ocr = defaultOcr,
    this.grade = defaultGrade,
    this.classify = defaultClassify,
  });

  final ModelChoice chat;
  final ModelChoice generate;
  final ModelChoice ocr;
  final ModelChoice grade;
  final ModelChoice classify;

  ModelChoice forJob(AiJob job) => switch (job) {
        AiJob.chat => chat,
        AiJob.generate => generate,
        AiJob.ocr => ocr,
        AiJob.grade => grade,
        AiJob.classify => classify,
      };

  // ----------------------------------------------------------- the choices

  /// GLM-5.3-Flash via OpenRouter. $0.0052 in / $0.1985 out per million
  /// (research/r2-07 §1.2) — cheapest credible all-round vision-capable tier.
  static const defaultChat = ModelChoice(
    id: 'z-ai/glm-5.3-flash',
    label: 'GLM-5.3-Flash',
    provider: ModelProvider.aggregator,
    inputPerMillion: 0.0052,
    outputPerMillion: 0.1985,
    vision: true,
    reasoning: ReasoningEffort.low,
    notes: 'Reasoning must be pinned to low — output tokens are the expensive '
        r'half ($0.1985/M on OpenRouter vs $0.50/M on Together).',
  );

  /// The same flash tier for Mentor Ingest pack generation (Tutor / Imagine /
  /// Assess). Content-hash cached across classes sharing the same syllabus.
  static const defaultGenerate = ModelChoice(
    id: 'z-ai/glm-5.3-flash',
    label: 'GLM-5.3-Flash',
    provider: ModelProvider.aggregator,
    inputPerMillion: 0.0052,
    outputPerMillion: 0.1985,
    vision: true,
    reasoning: ReasoningEffort.low,
    notes: 'Cache packs by content hash and cap Assess to 8 questions to keep '
        'generation well inside the ₦10.65–18/student/term target.',
  );

  /// Vision, on a flash tier, with an on-device PP-OCRv6 first pass.
  static const defaultOcr = ModelChoice(
    id: 'z-ai/glm-5.3-flash',
    label: 'GLM-5.3-Flash (vision)',
    provider: ModelProvider.aggregator,
    inputPerMillion: 0.0052,
    outputPerMillion: 0.1985,
    vision: true,
    reasoning: ReasoningEffort.low,
    notes: 'On-device PP-OCRv6 goes first: NGN 0 and works offline. Only '
        'low-confidence cropped lines hit cloud vision.',
  );

  /// Marking draft. The teacher confirms EVERY mark.
  static const defaultGrade = ModelChoice(
    id: 'z-ai/glm-5.3-flash',
    label: 'GLM-5.3-Flash (grade mode)',
    provider: ModelProvider.aggregator,
    inputPerMillion: 0.0052,
    outputPerMillion: 0.1985,
    vision: true,
    reasoning: ReasoningEffort.medium,
    notes: 'The teacher confirms EVERY mark. Cheap structured JSON grading is '
        'paired with mandatory human confirmation rather than a frontier model.',
  );

  /// Classification runs on the cheapest tier, or on-device rules.
  static const defaultClassify = ModelChoice(
    id: 'z-ai/glm-5.3-flash',
    label: 'GLM-5.3-Flash',
    provider: ModelProvider.aggregator,
    inputPerMillion: 0.0052,
    outputPerMillion: 0.1985,
    reasoning: ReasoningEffort.low,
    notes: 'Mode routing, stuck detection, thread summary, and guardrail '
        'validation live here with on-device rules as the offline fallback.',
  );

  /// The escalation tier for generation. Never automatic.
  static const strongGenerate = ModelChoice(
    id: 'z-ai/glm-5.3',
    label: 'GLM-5.3',
    provider: ModelProvider.aggregator,
    inputPerMillion: 1.40,
    outputPerMillion: 4.40,
    vision: true,
    reasoning: ReasoningEffort.max,
    notes: r'Together list rate ($1.40/$4.40, r2-07 §1.2). Only when the '
        'teacher explicitly asks for a stronger pack.',
  );

  // ------------------------------------------------------------ fallbacks
  /// The fallback chain for each job, with priced alternatives.
  ///
  /// HARD RULES (from research/r2-07 §7 & research/08-model-costs.md §9.3):
  ///  * Every model in the grading and OCR chains must support strict
  ///    structured output. A fallback that cannot guarantee JSON is not a
  ///    legal fallback for those jobs.
  ///  * No free-tier AI APIs in production (Google/OpenRouter `:free` tiers
  ///    violate NDPA child-data zero-training requirements).
  ///  * No first-party frontier model in the BULK path.
  static const Map<AiJob, List<ModelChoice>> fallbacks = {
    AiJob.chat: [
      defaultChat,
      ModelChoice(
        id: 'claude-haiku-5.5',
        label: 'Claude Haiku 5.5',
        provider: ModelProvider.firstParty,
        inputPerMillion: 0.10,
        outputPerMillion: 0.50,
        reasoning: ReasoningEffort.low,
        notes: 'Balanced quality tier (r2-07 §8). 1M context.',
      ),
      ModelChoice(
        id: 'gpt-6-luna',
        label: 'GPT-6 Luna',
        provider: ModelProvider.firstParty,
        inputPerMillion: 0.10,
        outputPerMillion: 0.50,
        reasoning: ReasoningEffort.none,
        notes: 'Strong fallback. Reasoning can be turned fully off.',
      ),
    ],
    AiJob.generate: [
      defaultGenerate,
      strongGenerate,
      ModelChoice(
        id: 'qwen/qwen3.8-27b',
        label: 'Qwen3.8 27B',
        provider: ModelProvider.aggregator,
        inputPerMillion: 0.80,
        outputPerMillion: 4.00,
        vision: true,
        reasoning: ReasoningEffort.medium,
        notes: r'Groq list price ($0.80/$4.00, r2-07 §1.2). Escalation only.',
      ),
    ],
    AiJob.ocr: [
      defaultOcr,
      ModelChoice(
        id: 'nvidia/nemotron-3.5-super-vl',
        label: 'Nemotron 3.5 Super VL',
        provider: ModelProvider.aggregator,
        inputPerMillion: 0.15,
        outputPerMillion: 0.50,
        vision: true,
        reasoning: ReasoningEffort.low,
        notes: '1M context, structured output supported.',
      ),
    ],
    AiJob.grade: [
      defaultGrade,
      ModelChoice(
        id: 'qwen/qwen3.8-flash',
        label: 'Qwen3.8 Flash',
        provider: ModelProvider.aggregator,
        inputPerMillion: 0.15,
        outputPerMillion: 0.47,
        vision: true,
        reasoning: ReasoningEffort.medium,
        notes: 'Vision-capable structured fallback (r2-07 §1.2).',
      ),
      ModelChoice(
        id: 'gemini-3.5-flash-lite',
        label: 'Gemini 3.5 Flash-Lite',
        provider: ModelProvider.firstParty,
        inputPerMillion: 0.30,
        outputPerMillion: 2.50,
        vision: true,
        reasoning: ReasoningEffort.low,
        notes: 'Balanced-tier handwriting vision fallback (paid tier only).',
      ),
    ],
    AiJob.classify: [
      defaultClassify,
      ModelChoice(
        id: 'local-rules',
        label: 'On-device rules',
        provider: ModelProvider.onDevice,
        inputPerMillion: 0,
        outputPerMillion: 0,
        onDevice: true,
        notes: 'Free, offline, and good enough for most routing.',
      ),
    ],
  };

  /// The on-device tier. Runs with no signal and no cost, so it handles
  /// everything that can be answered without a big model.
  static const onDeviceSmall = ModelChoice(
    id: 'local-small',
    label: 'On-device small model',
    provider: ModelProvider.onDevice,
    inputPerMillion: 0,
    outputPerMillion: 0,
    onDevice: true,
    reasoning: ReasoningEffort.none,
    notes: 'Summary, keyword extraction, offline hints, duplicate detection.',
  );

  /// A local model that can read a photo of handwriting. 1-3B params with
  /// a vision head fits a 4 GB phone, and the cost is zero.
  ///
  /// PP-OCRv6 is the first pass over a photographed exercise book. The
  /// cloud model is used only when the local pass is not confident.
  static const onDeviceVision = ModelChoice(
    id: 'paddleocr-mobile',
    label: 'PP-OCRv6 (on device)',
    provider: ModelProvider.onDevice,
    inputPerMillion: 0,
    outputPerMillion: 0,
    vision: true,
    onDevice: true,
    reasoning: ReasoningEffort.none,
    notes: 'NGN 0, works offline. The cloud model only handles what this '
        'one is not sure about.',
  );

  /// Upper bound of the NGN 10.65–18 per student per term target budget
  /// (research/r2-07 §6.2).
  static const nairaPerStudentPerTerm = 18.0;

  /// Target route cost (GLM-5.3-Flash + on-device chat/TTS/embeddings) at
  /// 500 students over a 13-week term (research/r2-07 §6.2).
  static const nairaPerStudentPerTermTarget = 10.65;

  /// Alias kept for backward compatibility with callers referencing the
  /// optimised term cost.
  static const nairaPerStudentPerTermOptimised = 10.65;

  /// Balanced quality-first ceiling (Haiku 5.5 chat + Gemini 3.5 Flash-Lite
  /// marking) from research/r2-07 §6.2.
  static const nairaPerStudentPerTermBalanced = 44.68;

  /// Effective per-student-per-term revenue at Starter pricing
  /// (₦25,000/class/year ÷ 3 terms ÷ 25 students ≈ ₦333/student/term).
  /// Never billed as a per-student fee levy — always per class per year.
  static const pricePerStudentPerTerm = 333;
}

/// How a student is allowed to use the AI.
///
/// This is the "help them learn, not cheat" switch. It is a first-class
/// product concept, not a prompt tweak, because a 12-year-old will find
/// the fastest path to the answer if the app allows one.
enum AssistLevel {
  /// Full tutoring: the AI hints, asks questions, never answers directly.
  guide,

  /// The AI explains the method but still asks the student to finish.
  explain,

  /// The AI gives the full answer. Allowed, but it is recorded and the
  /// teacher can see that the student used it that way.
  answer,

  /// Assessment mode: the AI will not answer at all, only give a smaller
  /// step. Used during a quiz.
  assessment,
}

extension AssistLevelX on AssistLevel {
  String get label => switch (this) {
        AssistLevel.guide => 'Guide me',
        AssistLevel.explain => 'Explain it',
        AssistLevel.answer => 'Just give me the answer',
        AssistLevel.assessment => 'Assessment',
      };

  String get blurb => switch (this) {
        AssistLevel.guide => 'Hints and questions, no answers',
        AssistLevel.explain => 'Shows the method, you finish it',
        AssistLevel.answer => 'Full answer — your teacher will see this',
        AssistLevel.assessment => 'Only smaller steps, never the answer',
      };

  /// Whether using this level should be visible to the teacher. Answering
  /// outright during a marked piece of work is always visible.
  bool get isRecorded => this == AssistLevel.answer;

  IconData get icon => switch (this) {
        AssistLevel.guide => Icons.psychology_alt_rounded,
        AssistLevel.explain => Icons.lightbulb_outline_rounded,
        AssistLevel.answer => Icons.keyboard_double_arrow_right_rounded,
        AssistLevel.assessment => Icons.lock_outline_rounded,
      };
}

/// How a photo of student work is being handled.
///
/// The research (research/06-teacher-workflow-marking.md) is unambiguous:
/// the best LLM grader reaches QWK 0.72 against teachers, while two
/// teachers agreeing with EACH OTHER reach 0.91, and the AI matches the
/// teacher's exact total score only 20% of the time. Erroneous AI advice
/// is followed 26% more often when a decision-support system is present.
///
/// So `auto` is deliberately not the default, and it is not reachable
/// until a teacher has explicitly trusted the rubric.
enum MarkingMode {
  /// The teacher marks it themselves, with the AI only transcribing.
  /// This is the DEFAULT, and it is the mode that ships first: it is the
  /// part of the flow that does not depend on the AI being right.
  assist,

  /// The AI marks against a rubric and the teacher confirms.
  draft,

  /// The AI marks and it is saved straight away. Only allowed when the
  /// teacher has explicitly trusted the rubric.
  auto,
}
