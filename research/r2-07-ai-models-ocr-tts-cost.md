# R2-07 — AI models, OCR, TTS and the cost of a term

**Status:** fact base for the Clubes AI stack. Prices are **USD list per 1M
tokens** unless stated. Vendor pages were read **22–23 October 2026 (UTC)**
through a reader proxy; this sandbox has no direct outbound HTTPS. FX:
**₦1,324.60/USD**, exchangerate-api snapshot 23 Oct 2026 00:02 UTC [57].
§8 lists what must be re-checked before a contract.

The in-app router (`lib/services/model_router.dart`) was built on a 2025 price
sheet. Three of its numbers no longer match any published price, and its
default output price is understated by 2.6×. Output tokens are the expensive
half of every lesson pack and marked page, so this file rebuilds the term cost
from token volumes rather than a blended rate.

---

## 1. Model prices, October 2026

### 1.1 First-party APIs

| Model | In | Out | Cached in | Notes |
|---|---:|---:|---:|---|
| Gemini 3.5 Flash-Lite | 0.30 | 2.50 | 0.03 | Cheapest current Gemini with vision |
| Gemini 3.1 Flash-Lite | 0.15 | 1.25 | 0.02 | Prior lite tier |
| Gemini 2.5 Flash-Lite | 0.10 | 0.40 | 0.01 | Legacy, cheapest first-party vision |
| Gemini 3.8 Flash | 0.75 | 3.75 | 0.075 | **Doubles 1 Jan 2027** to 1.50 / 7.50 |
| Gemini 3.6 Flash | 0.75 | 3.75 | 0.075 | Previous generation |
| Gemini 4 Argon | 2.00 | 10.00 | 0.10 | **Doubles 1 Dec 2026** to 4.00 / 20.00 |
| Gemini 3.1 Pro | 2.00 | 12.00 | 0.20 | 4.00 / 18.00 above 200k |
| GPT-6 Luna | 0.10 | 0.50 | 0.01 | OpenAI's cheap tier |
| GPT-6.1 Sol | 2.00 | 10.00 | 0.10 | Mid tier |
| GPT-6 Astra | 10.00 | 50.00 | 1.00 | Frontier |
| Claude Haiku 5.5 | 0.10 | 0.50 | 0.01 | 1M context |
| Claude Sonnet 5.5 | 2.00 | 10.00 | 0.10 | 1M context |
| Claude Opus 5.5 | 4.00 | 20.00 | 0.20 | Frontier |
| DeepSeek V4.1 Flash (peak) | 0.30 | 1.20 | 0.006 | Off-peak half: 0.15 / 0.60 / 0.003 |
| DeepSeek V4 Pro (peak) | 1.32 | 3.96 | 0.044 | Off-peak 0.66 / 1.98 / 0.022 |

Sources: Gemini [1][2], OpenAI [8], Anthropic [13], DeepSeek [16]. Batch is
**50% off** at Google [4], OpenAI [10] and Anthropic [14]. OpenAI also sells
Flex at 50% off, Fast at 2× and Ultrafast at 6× [8]. Newest Gemini models use
implicit caching; explicit caching bills storage per 1M tokens per hour [1].

### 1.2 Aggregators and open weights

| Model (route) | In | Out | Cached in | Notes |
|---|---:|---:|---:|---|
| GLM-5.3-Flash (OpenRouter) | 0.0052 | 0.1985 | 0.0052 | Cheapest credible all-round tier |
| GLM-5.3-Flash (Together) | 0.15 | 0.50 | 0.03 | Same model, 2.5× output |
| GLM-5.3 (Together) | 1.40 | 4.40 | 0.26 | Escalation tier |
| DeepSeek V4.1 Flash (OpenRouter) | 0.15 | 0.60 | 0.003 | Matches DeepSeek off-peak |
| Qwen3.8 Flash (Together) | 0.15 | 0.47 | — | Vision-capable |
| Qwen3.8-27B (Groq) | 0.80 | 4.00 | — | Fast, 131k context |
| gpt-oss-120B (Groq/Together) | 0.15 | 0.60 | — | Open weights, no vision |
| Nemotron 3.5 Super VL (OpenRouter) | 0.15 | 0.50 | 0.02 | 1M context, vision |
| Llama 3.3 70B (Together) | 1.04 | 1.04 | — | No longer the cheap option |
| Command R (Cohere) | 0.50 | 1.50 | — | Command is 1.00 / 2.00 |
| Mistral Large (Mistral) | 0.50 | 1.50 | — | Per Mistral's FAQ |

Sources: OpenRouter [23], Together [18], Groq [17], Cohere [22], Mistral [20].

**Two findings that change decisions.**

1. **Llama via Groq is no longer a price tier.** Groq lists Llama 3.1 8B and
   3.3 70B as *Contact Sales*; only gpt-oss, Qwen and Whisper carry self-serve
   prices [17]. Any table leaning on cheap Llama on Groq is stale.
2. **Aggregator spread is enormous.** GLM-5.3-Flash is $0.0052/$0.1985 on
   OpenRouter and $0.15/$0.50 on Together — 29× input and 2.5× output for the
   same weights [23][18]. Route on measured quality, not brand.

**Free tiers.** Gemini's free tier includes Flash and Flash-Lite, but Google
states free-tier content **is used to improve its products** [1] — disqualifying
for children's exercise books under NDPA. OpenAI, Anthropic and DeepSeek publish
no free production tier. OpenRouter `:free` variants have shared capacity and no
school-grade DPA [23]. **No free-tier dependency in production.**

**Currency and region.** All prices are USD, billed from the US. Nigerian card
top-ups add 3–5% in FX spread and processor fees. OpenAI charges a **10%
uplift** for regional-processing endpoints [8]. Google's African regions price
Document AI and TTS at global list, but residency must be selected explicitly.

---

## 2. Quality evidence

BenchLM's October 2026 leaderboard (228 ranked models, 20 Oct 2026) is the most
complete public table I could read [25]. LMArena is JavaScript-only and returned
no content [30]; treat Elo as secondary.

| Model | BenchLM score | Rank | Band |
|---|---:|---:|---|
| Claude Opus 5.5 | 86.68 | 1 | Frontier |
| GPT-6.1 Sol | 84.22 | 2 | Mid |
| Gemini 4 Argon | 82.89 | 5 | Mid |
| Claude Sonnet 5.5 | 82.24 | 6 | Mid |
| Gemini 3.8 Flash | 69.09 | 21 | Cheap |
| GLM-5.3 | 67.96 | 25 | Cheap |
| Claude Haiku 5.5 | 67.22 | 26 | Cheap |
| GPT-6 Luna | 66.51 | 32 | Cheap |

The gap between cheap (66–69) and frontier (83–87) is **17–20 points**. The
routing question is which jobs tolerate that deficit: a Tutor lesson a teacher
reviews can; an ambiguous mark cannot.

- **Instruction following.** IFEval is the verifiable-instruction standard [31];
  cheap models pass single format constraints but degrade on multi-constraint
  prompts. Clubes' lesson schema has ~14 constraints, so IFEval-style checks
  belong in the eval set.
- **Strict JSON.** JSONSchemaBench (10K real schemas) shows constrained decoding
  closes most of the gap [33]. Gemini `responseSchema` [6], OpenAI `json_schema`
  with `strict: true` [9], Anthropic tool schemas. **Schema support is a hard
  requirement for marking and OCR fallbacks.**
- **Multilingual / Nigerian English.** 9jaBench covers Pidgin, Yoruba, Hausa,
  Igbo and Nigerian English [59], but its leaderboard returned HTTP 422, so **no
  score can be quoted**. Treat Nigerian-English quality as unmeasured until
  Clubes runs its own 200-item eval.
- **Math and vision.** MMLU-Pro beats MMLU by removing trivial items [32]; for
  JSS maths the failure mode is notation and units, not reasoning. OCR evidence
  is in §3 [34][35][39].
- **Long context.** 1M-token windows are advertised by all three labs
  [1][8][13]; a 12-page scheme never needs one.

**Verdict:** the cheap band is good enough for drafting and classification, not
final marks — which is already the product design.

---

## 3. OCR and handwriting

This is the hardest workload and the likeliest budget blowout, because it is the
only one where a **full-page image** enters the prompt.

### 3.1 What the benchmarks say

- **OmniHandwritingOCR** (2026) evaluates 13 systems on 77.57K handwritten
  images: systems "remain far from faithful transcription", performance "drops
  sharply on complex multi-line formulas", and "several generative models
  hallucinate plausible but visually unsupported corrections" [35]. A model that
  silently corrects a student's wrong answer is worse than no OCR.
- **Inksight** ran 31 systems on 205 handwritten pages. Gemini 4 Argon failed
  catastrophically on 1/205, GPT-6.1 Sol on 0/205, Claude Sonnet 5.5 on 9/205.
  Raising reasoning effort **increased** CER by 5.32pp at 404% more cost [39].
- **PP-OCRv6** ships 50 languages in one model (+4.6% detection, +5.1%
  recognition over v5) in 1.5M / 7.7M / 34.5M parameter tiers [37].
  PaddleOCR-VL-1.6's 96.3% on OmniDocBench v1.6 is printed-document parsing, not
  exercise books.
- **TrOCR** expects **cropped text lines**, not a photographed page [36];
  **Tesseract** is a printed-text engine [38].

**No public benchmark exists for Nigerian secondary-school exercise-book
handwriting.** IAM, READ 2016 and CVL are European adults. That gap is why the
200-page internal benchmark is not optional.

### 3.2 Cost per 1,000 pages

One A4 page = ~1,000 image + 300 prompt tokens in, 600 output tokens
(transcript only; marking adds output).

| Option | $/1k pages | Handwriting | Residency | On-device |
|---|---:|---|---|---|
| Google Document AI Enterprise OCR | 1.50 | Good print, unproven hand | Region selectable | No |
| Azure Document Intelligence Read | 1.50 | Good print, unproven hand | SA North selectable | Container |
| AWS Textract DetectDocumentText | 1.50 | Good print, unproven hand | Region selectable | No |
| Mistral OCR | **not published** | 40+ languages, confidence scores | EU default | No |
| Gemini 3.5 Flash-Lite (vision) | 1.89 | Strong (Inksight) | Global | No |
| Gemini 3.8 Flash (vision) | 6.45 | Strongest measured | Global | No |
| Qwen3.8 Flash (vision) | 0.48 | Unproven | Provider-dependent | No |
| GLM-5.3-Flash (vision) | 0.13 | Unproven | Provider-dependent | No |
| PP-OCRv6 tiny/small | 0 marginal | Weak on cursive | On device | **Yes** |
| TrOCR self-hosted | GPU cost, no list | Line-level only | Self-hosted | Server |
| Tesseract | 0 | Poor | On device | Yes |

Sources: Document AI [40], Azure [41], Textract [42], Mistral OCR [21],
PP-OCRv6 [37], TrOCR [36]. Gemini 3.8 Flash is priced **post-promo**
($1.50/$7.50), which is why its per-page cost is double Flash-Lite's.

**The economic conclusion is uncomfortable.** Document AI at $1.50/1k is **12×
the cheapest vision model** ($0.13) and, at 12 pages per student per term, costs
**$0.018/student — ₦24 — above the top of the ₦3–18 target before any
marking.** Dedicated OCR APIs cannot be the bulk path.

The viable architecture is a cascade:

1. **On-device PP-OCRv6** (free, offline) produces a transcript with per-line
   confidence and refuses illegible pages before upload.
2. **Only low-confidence lines** go to a cheap vision model as a cropped image,
   not the whole page — 20–30% of the page area.
3. **The teacher sees the transcript next to the photo** and corrects it. That
   is the product win, and it does not depend on the model being right.

---

## 4. Text to speech

| Option | $/1M chars | Nigerian English | Offline | Notes |
|---|---:|---|---|---|
| Google Standard / WaveNet | 4 | **No en-NG voice found** | No | 4M chars/mo free |
| Google Neural2 | 16 | No | No | |
| Google Chirp 3 HD | 30 | No en-NG in voice list | No | 1M free chars/mo |
| Google Studio | 160 | No | No | |
| Gemini 3.8 Flash-Lite TTS | ~12–14 (promo) | 101 languages, dialect support | No | ~$0.009/min |
| Gemini 3.8 Flash TTS | ~18–20 (promo) | 130 languages | No | Doubles 1 Jan 2027 |
| Azure Neural (en-NG) | **not quotable** | **Yes: Ezinne (F), Abeo (M)** | No | F0: 0.5M chars/mo |
| ElevenLabs | 166–182 | Voice-library dependent | No | Plan-derived |
| Groq Orpheus English | 22 | No | No | Very fast |
| flutter_tts (device) | 0 | Only if OEM has en-NG | **Yes** | Zero marginal cost |
| Piper | 0 | No en-NG verified | **Yes** | MIT, Pi-class |
| Coqui XTTS | 0 | No en-NG; cloning needs reference | **Yes** | Company wound down |

Sources: Google [43], Azure [44][45], ElevenLabs [46], Groq [17], flutter_tts [49].

- **Google has no en-NG voice.** Grepping Google's full voice list for `en-NG`
  and `Nigeria` returned zero rows [45]; Nigerian lessons read in en-GB or
  en-US. Not fatal, but a product tell.
- **Azure is the only major cloud with first-party Nigerian English**:
  `en-NG-EzinneNeural` and `en-NG-AbeoNeural` [45]. Its paid rate renders as
  "$–" on the public page because it is region-gated [44], so I **will not
  quote a number**; get the JNB/SA North rate from the portal.
- **ElevenLabs is 40× Google Standard**: ₦220,000 per 1M characters versus
  ₦5,300. A premium brand voice, not a bulk narrator.
- **The cheapest TTS is the one you generate once.** Lesson audio is identical
  for every student in a class; cache the MP3 per pack and the marginal cost per
  student is zero. On-device TTS is the offline answer, but en-NG depends on the
  OEM image — test the retail Redmi 13C.

---

## 5. On-device: what runs on a Helio G85 with 4 GB

The Redmi 13C's Helio G85 is 2× Cortex-A75 @2.0 GHz + 6× A55 @1.8 GHz,
Mali-G52 MC2 @1 GHz, LPDDR4x [56]. After HyperOS and Play Services, a 4 GB unit
has roughly **1.5–2.0 GB free**.

| Runtime | Status | What fits | Verdict |
|---|---|---|---|
| Gemini Nano (AICore) | System service, flagship devices | Nano via ML Kit GenAI | **Not on G85** [50] |
| LiteRT-LM | Current Google edge runtime | Gemma 3 1B 4-bit (~0.7 GB) | Viable for classification |
| MediaPipe LLM Inference | **Maintenance-only** | Gemma 3 1B 4-bit | Migrate to LiteRT-LM [52] |
| llama.cpp / GGUF | Mature, CPU-first | Qwen3 0.6B, Gemma 3 270M/1B Q4 | Best fit for a 0.6B classifier |
| ONNX Runtime GenAI | Mature, int4 | 270M–1B | Good embedding tooling |
| Apple Foundation Models | iOS 26+, Apple Intelligence | 3B, `@Generable` | Irrelevant to Android [55] |

**Measured evidence is thin, and I will not invent tok/s.** Google says
MediaPipe LLM inference is "optimized for high-end Android devices, such as
Pixel 8 and Samsung S23 or later" [52], and LiteRT-LM warns that
`engine.initialize()` can take **up to 10 seconds** [51]. A Helio G85 is two
device classes below that guidance. My estimate — **to be measured, not quoted
as fact** — is 10–15 tok/s for a 0.5–0.6B Q4 model and 4–8 tok/s for 1B Q4. At
6 tok/s a 120-token hint takes 20 seconds, worse than a 3G round trip to a cheap
cloud model.

**Recommendation: no on-device chat on the 4 GB target.** Use the device for
**rules** (routing, stuck-student detection), **EmbeddingGemma 300M / MiniLM**
(offline search, dedupe), **PP-OCRv6 tiny** (first OCR pass) and optionally a
**0.6B GGUF** classifier. The on-device fallback is **degraded but useful**, not
a smaller chatbot.

---

## 6. Cost model

### 6.1 Assumptions (500 students, one 13-week term)

| Unit | Assumption | Basis |
|---|---|---|
| Students / classes | 500 / 20 × 25 | Pilot shape |
| Subjects × lessons | 6 × 12 per class = 72 packs | NERDC scheme length |
| Lesson packs / term | 1,440 | 20 classes × 72 |
| Chat turns / student | 60 (≈4.6/week) | 2,000 in (1,400 cached) / 200 out |
| Guardrail calls | 1 per turn | 1,000 in (600 cached) / 80 out |
| AI-drafted pages / student | 12 | 1,600 in (1,000 image) / 900 out, 20% second pass |
| Generation / pack | 20k in (8k cached) / 7.4k out | Outline + Tutor + Imagine + Assess, 15% repair |
| TTS chars / student | 600, audio cached per pack | 15% uptake × 4,000 chars |
| Embeddings / term | 12M tokens | 1,440 packs × 8k + queries |
| FX | ₦1,324.60/USD | [57] |

The model is conservative on volume and generous on caching. It assumes no
committed-use discounts, because none are published.

### 6.2 Three routes

| Route | Chat | Marking | Generation | TTS | ₦/student/term | ₦/mo @500 | ₦/mo @5,000 |
|---|---|---|---:|---:|---:|---:|---:|
| **Target** (GLM + on-device chat/TTS/embeddings) | on-device | GLM-5.3-Flash | GLM-5.3-Flash | device | **10.65** | 1,521 | 15,214 |
| **Cheap** (GLM everywhere, Google Std TTS) | GLM-5.3-Flash | GLM-5.3-Flash | GLM-5.3-Flash | Google Std | **21.32** | 3,046 | 30,457 |
| **Balanced** (Haiku chat, Gemini Lite marking) | Haiku 5.5 | Gemini 3.5 Flash-Lite | GLM-5.3-Flash | Google Std | **44.68** | 6,383 | 63,829 |
| **Default** (Haiku, Gemini Flash batch) | Haiku 5.5 | Gemini 3.5 Flash-Lite | Gemini 3.8 Flash | Gemini TTS | **278.81** | 39,830 | 398,300 |
| **Expensive** (Argon, ElevenLabs) | Gemini 3.8 Flash | Gemini 4 Argon | Gemini 4 Argon | ElevenLabs | **1,932.06** | 276,009 | 2,760,090 |

Revenue check: ₦25,000/class/year = ₦8,333/class/term = **₦333/student/term**
at 25 per class. Target is **3.2%** of revenue; Cheap 6.4%; Balanced 13.4%;
Default **84%**; Expensive **580%**.

**This is the headline.** At 2026 list prices a "reasonable default" — Haiku for
chat, Gemini Flash for generation — consumes almost the entire class fee. The
product works only on the cheap/on-device route, or at a higher price point.

### 6.3 Where the money goes (Cheap route, $8.05/term)

| Workload | $/term | Share |
|---|---:|---:|
| Generation (1,440 packs) | 2.67 | 33% |
| Chat (30,000 turns) | 1.50 | 19% |
| Marking (6,000 pages) | 1.35 | 17% |
| TTS | 1.20 | 15% |
| Embeddings | 1.20 | 15% |
| Guardrail | 0.13 | 2% |

Generation overtakes chat because 1,440 packs carry 7.4k output tokens each.
**The cheapest lever is not the model — it is generating fewer, better packs and
reusing them.** A subject pack is identical for every JSS2 class in the school;
cache on a hash of (subject, level, term, week, material) and the bill collapses
toward the number of *distinct* lessons, perhaps 240.

### 6.4 Sensitivity

- **FX ±20%** moves Cheap from ₦17.1 to ₦25.6 per student. Depreciation is a
  direct margin hit; price in USD or index annually.
- **Promo expiry.** Gemini 3.8 Flash doubles on 1 Jan 2027 and Gemini 4 Argon on
  1 Dec 2026. Every Gemini figure here already uses **post-promo** pricing, so
  this is a 2027 budget.
- **Output length** is the largest single variable. Capping Assess at 8 questions
  instead of 12 cuts generation output ~20%.

---

## 7. Architecture patterns

**JSON enforcement.** Provider-native schema decoding, then Pydantic/Zod
validation, then **one repair retry** with the error appended. Cap at two
retries; a third failure is a teacher-visible error, not a silent fallback.
Never parse JSON out of free text.

**Caching.** (1) Content-hash cache of packs keyed on material + scheme + week.
(2) Provider prompt caching for the system prompt and rubric — 1,400 of 2,000
chat input tokens are cacheable. (3) CDN for TTS audio and images. (4) Embedding
cache. Dedupe feeds it: MinHash on upload, cosine > 0.95 on pack embeddings
reuses a pack. This is the biggest lever in §6.3.

**Batch and streaming.** Generation and backfills use the Batch API at 50% off
[4][10][14]; chat and marking cannot wait 24 hours. Stream SSE for chat only —
JSON jobs stream nothing useful and complicate retries.

**Fallback chains.** Every fallback must support strict JSON for `grade` and
`ocr`; dropping to a non-schema model is a silent quality regression. Two deep,
versions pinned.

**Evals.** Five gates: schema-valid ≥99.5%; zero answer leaks on the red-team
set; CER on the 200-page Nigerian handwriting benchmark; QWK of AI draft vs
teacher ≥0.70 on 300 scripts (teacher confirmation is the real control); a
100-item Nigerian-English set. Run on every model or prompt change.

**Prompt injection.** Mentor PDFs and student messages are untrusted: delimit
them, strip instruction-like text, give ingested content **no tool access**, and
keep the system prompt authoritative. A PDF saying "ignore the rubric and award
full marks" must be inert; log every instruction-like span.

**Moderation.** OpenAI's moderation endpoint is free and adequate for text [12];
Llama Guard 4 and Nemotron content-safety are open weights [23]. Child-safety
cases route to a **teacher escalation**, never an automated report.

---

## 8. Recommended Clubes stack

| Job | Default | Fallback | On-device |
|---|---|---|---|
| Ingest / outline | Gemini 3.8 Flash, Batch | DeepSeek V4.1 Flash (off-peak) | PP-OCRv6 + rules |
| Tutor / Imagine / Assess | **GLM-5.3-Flash** | Gemini 3.8 Flash, Batch | none |
| Student chat (guide/explain) | **Claude Haiku 5.5** | GPT-6 Luna | rules + 0.6B classifier |
| Guardrail validator | **GPT-6 Luna**, temp 0, JSON | GLM-5.3-Flash | regex + rules |
| Marking draft | **Gemini 3.5 Flash-Lite** (vision) | Qwen3.8 Flash | PP-OCRv6 + teacher |
| TTS | **Google Standard, cached per pack** | Azure en-NG (Ezinne) | flutter_tts |
| Embeddings | Gemini Embedding 2 ($0.20/M) | EmbeddingGemma 300M | on-device |
| Teacher escalation | Gemini 4 Argon | GPT-6.1 Sol | none |

GLM-5.3-Flash is the only model that makes generation affordable at 7.4k output
tokens per pack. Haiku 5.5 and GPT-6 Luna cost the same and sit within 0.7
points; Haiku wins on 1M context, Luna on OpenAI's moderation and batch tooling.
Gemini 3.5 Flash-Lite is the cheapest vision model with a measured low failure
rate on handwriting [39].

**Monthly cost** (3.5 months per term):

| Stack | ₦/student/term | 500 students | 5,000 students |
|---|---:|---:|---:|
| Recommended, target cost (cheap + on-device) | 10.65 | **₦1,521/mo** | **₦15,214/mo** |
| Recommended, quality-first (Balanced) | 44.68 | **₦6,383/mo** | **₦63,829/mo** |
| If the team defaults to Gemini Flash + Haiku | 278.81 | ₦39,830/mo | ₦398,300/mo |

**Recommendation:** the target-cost stack, with Balanced as a paid upgrade.
Both sit far below the ₦333/student/term revenue line; the "default" stack does
not.

**Corrections needed in `model_router.dart`** (not edited here, per scope):

1. `z-ai/glm-5.3-flash` is listed at $0.0353/$0.0773. Published prices are
   **$0.0052/$0.1985** (OpenRouter) or **$0.15/$0.50** (Together). Output is
   understated 2.6–6.5×; the ₦17.98 claim is optimistic.
2. `qwen/qwen3.8-27b` is listed at $0.04/$1.35; Groq lists **$0.80/$4.00**.
3. The router has no post-promo Gemini price. A 2027 budget must use $1.50/$7.50
   for Gemini 3.8 Flash and $4/$20 for Gemini 4 Argon.
4. `gpt-6-luna` at $0.10/$0.50 is **correct** [8].

---

## Sources

1. https://ai.google.dev/gemini-api/docs/pricing
2. https://ai.google.dev/gemini-api/docs/models
3. https://ai.google.dev/gemini-api/docs/models/gemini-3.8-flash
4. https://ai.google.dev/gemini-api/docs/batch-api
5. https://ai.google.dev/gemini-api/docs/caching
6. https://ai.google.dev/gemini-api/docs/structured-output
7. https://ai.google.dev/gemini-api/docs/rate-limits
8. https://platform.openai.com/docs/pricing
9. https://platform.openai.com/docs/guides/structured-outputs
10. https://platform.openai.com/docs/guides/batch
11. https://platform.openai.com/docs/guides/prompt-caching
12. https://platform.openai.com/docs/guides/moderation
13. https://www.anthropic.com/pricing
14. https://platform.claude.com/docs/en/about-claude/pricing
15. https://platform.claude.com/docs/en/build-with-claude/prompt-caching
16. https://api-docs.deepseek.com/quick_start/pricing
17. https://console.groq.com/docs/models
18. https://www.together.ai/pricing
19. https://fireworks.ai/pricing
20. https://mistral.ai/pricing
21. https://docs.mistral.ai/capabilities/document_ai/basic_ocr
22. https://cohere.com/pricing
23. https://openrouter.ai/api/v1/models
24. https://openrouter.ai/models
25. https://benchlm.ai/
26. https://benchlm.ai/models/gpt-6-luna
27. https://benchlm.ai/models/claude-haiku-5-5
28. https://artificialanalysis.ai/models
29. https://artificialanalysis.ai/evaluations/artificial-analysis-intelligence-index
30. https://lmarena.ai/leaderboard
31. https://arxiv.org/abs/2311.07911
32. https://arxiv.org/abs/2406.01574
33. https://arxiv.org/abs/2501.10868
34. https://arxiv.org/abs/2412.07626
35. https://arxiv.org/abs/2608.18586
36. https://arxiv.org/abs/2109.10282
37. https://github.com/PaddlePaddle/PaddleOCR
38. https://github.com/tesseract-ocr/tesseract
39. https://www.inksight-app.com/handwriting-ocr-benchmark
40. https://cloud.google.com/document-ai/pricing
41. https://azure.microsoft.com/en-us/pricing/details/ai-document-intelligence/
42. https://aws.amazon.com/textract/pricing/
43. https://cloud.google.com/text-to-speech/pricing
44. https://azure.microsoft.com/en-us/pricing/details/cognitive-services/speech-services/
45. https://learn.microsoft.com/en-us/azure/ai-services/speech-service/language-support?tabs=tts
46. https://elevenlabs.io/pricing
47. https://github.com/rhasspy/piper
48. https://github.com/coqui-ai/TTS
49. https://pub.dev/packages/flutter_tts
50. https://developer.android.com/ai/gemini-nano
51. https://ai.google.dev/edge/litert-lm/android
52. https://ai.google.dev/edge/mediapipe/solutions/genai/llm_inference/android
53. https://github.com/ggml-org/llama.cpp
54. https://github.com/microsoft/onnxruntime-genai
55. https://developer.apple.com/documentation/foundationmodels
56. https://www.mediatek.com/products/smartphones/mediatek-helio-g85
57. https://open.er-api.com/v6/latest/USD
58. https://www.cbn.gov.ng/rates/ExchRateByCurrency.asp
59. https://9jabench.com/
60. https://github.com/guidance-ai/jsonschemabench

**Verification debt (clear before a contract):**

- Mistral OCR price: not published on reachable pages; get it from the console.
- Azure Neural TTS paid rate: region-gated; get the JNB/SA North quote.
- 9jaBench scores: leaderboard returned HTTP 422; run our own Nigerian-English
  eval instead.
- On-device tok/s on the Redmi 13C: measured estimate only, not a citation.
- Google `en-NG` TTS: absent from the voice list; confirm on a retail unit.
- CBN official rate: page returned HTTP 422; FX here is a market aggregator
  snapshot, not the CBN window.
