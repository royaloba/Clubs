# Clubes — project guide

**Read `CLUBES_APP_PLAN.md` first.** It is the plan of record: every screen,
table, API, phase and acceptance test. `CLUBES_PLAN.txt` is the research
synthesis and the current build state. `research/` holds the source research
(9 files, ~400 KB, every claim URL-cited).

## What this is

A school-first AI learning app for Nigerian secondary schools. A teacher
drops in material; the AI drafts a **Tutor** lesson, an **Imagine**
simulation and an **Assess** quiz; the teacher reviews and publishes to the
club; students work through it in a WhatsApp-style group chat; finished work
lands in a verified **Logbook**. The teacher photographs the exercise book
and the AI drafts the mark — the teacher confirms it, always.

## Hard constraints — do not break these

| Constraint | Why | Where enforced |
|---|---|---|
| The AI must **teach, not answer**. A student can request an answer; it is recorded and visible to the teacher. | Banning it just moves students to another app | `model_router.dart` → `AssistLevel`, `guardrail_service.dart` |
| The teacher **never types a mark** and never writes a lesson from scratch. | The teacher's time is the scarce resource and the adoption hook | `mark_work_screen.dart`, `mentor_ingest_screen.dart` |
| Only the **teacher's mark** is the mark of record. The AI's is a visible draft. | Automation bias: a rubber-stamping teacher is not reviewing | `supabase/school_schema.sql` → `submissions.teacher_score` |
| The AI is **grounded in the mentor's material** only. | A general model hallucinates about a Nigerian syllabus | `ai_service.dart` → prompt rule 1 |
| Must run on a **Redmi 13C** (4 GB RAM, Mali-4xx GPU) on a **bad connection**. | That is the device Nigerian students actually carry | `performance_profile.dart`, `connectivity_service.dart` |
| AI cost must stay under ~₦3–18 per student per term. | The whole pricing model depends on it | `model_router.dart` + `research/08-model-costs.md` |
| Map to the **NERDC 2025 curriculum** verbatim — real subject codes, per-school term calendar. | A school will not adopt a tool that disagrees with the scheme on the teacher's desk | `data/curriculum.dart` |
| Group spaces only, **no student DMs**. Parent approval under 18. | Child safety, and the failure mode that killed the category | `supabase/schema.sql` RLS |
| Price **per class per year**, never per student per term. | A per-pupil levy is visible on the school fee bill and turns the school into the collector | `school_pricing_screen.dart` |
| The AI's grade is a **DRAFT**. Never finalise it. | QWK 0.72 vs 0.91 for two teachers; the confirm screen is the product | `mark_work_screen.dart`, `supabase/school_schema.sql` |

## Corrections made by the research — do not revert these

These were wrong in the first draft and were fixed after the audits in
`research/09-nigeria-curriculum-schools.md`. Each has a test.

- **Subject codes**: `MTH` not `MAT` (same code at JSS and SS), `CHS`,
  `DGT`, `CHM`, `FMT`, `PED`, `HED`, `FNT`, `TDR`, `NHS`, `ISS`, `NLG`,
  `ARB`, `VAR`, `HMG`, `CTC`. There is no generic `TRD` — there are six
  trade subjects, and the trade decides the scheme and the teacher.
- **There is no national 13-week term template.** `TermCalendar` is a
  per-school setting and the revision/exam weeks are DERIVED from the
  school's own scheme length. Do not hardcode week 6 = midterm.
- **The CA weight is per school**, because WAEC uses 30/70 and NECO does
  not. NECO's weight is deliberately null, not guessed.
- **Pidgin is not an instruction medium.** Federal policy makes English
  the sole medium of instruction; Nigerian Language survives as a
  subject. Do not build a Pidgin tutor mode.
- **A system prompt is not a guardrail.** Use the four-layer stack.
- **Do not build on AI detectors.** They systematically misclassify
  non-native English writing as AI-generated, which is most Nigerian
  students. Use the behavioural log instead.

## Stack

Flutter 3.47 / Dart 3.13 · Android-first (minSdk 24, per-ABI APKs via
`flutter build apk --split-per-abi`) · Supabase (Postgres + Auth + Realtime +
RLS) · `provider` for state (no codegen) · model routing across cheap
near-frontier tiers with an on-device fallback tier.

Build notes that were paid for in blood:
- `android/gradle.properties` caps the heap at 3 GB. The Flutter template's
  default is 8 GB, which is more than a lot of laptops have in total, and
  the Gradle daemon dies with a JVM crash rather than a build error.
- `android/build.gradle.kts` forces every plugin subproject to compileSdk
  36. `flutter_plugin_android_lifecycle` requires it, and the failure
  message does not name the plugin that caused it.
- There is no `splits { abi { } }` block: the Flutter Gradle plugin already
  sets `ndk.abiFilters`, and a splits block that disagrees with it fails
  configuration. Use the `--split-per-abi` flag instead.
- On the 8 GB Windows build machine, a plain `flutter build apk` has crashed
  the JVM and gen_snapshot under memory pressure. Use
  `tool/build_apk_arm64.ps1`: it builds the AOT bundle with `flutter assemble`
  first, then packages it with Gradle and `-x compileFlutterBuildRelease`.
  The resulting APK is arm64-only and debug-signed; see Round 3 in
  `CLUBES_APP_PLAN.md`.

## Rules of the codebase

- **No `BackdropFilter`.** It is the most expensive thing you can put in a
  Flutter list on a Mali-4xx GPU and there is no design need for it here.
- **No `InkSparkle`.** `InkRipple` only.
- **No spinners.** Skeletons and real animation.
- Images decoded at display size (`cacheWidth`), never source size.
- Every screen has a light and a dark variant. Both must stay legible.
- The brand is in `core/theme/clubes_theme.dart`: the asymmetric "leaf"
  radius (`C.leaf`), the four tones, the `cubic-bezier(.2,.8,.2,1)` easing.
  Do not invent new colours or radii.
- Fonts are **bundled** in `assets/fonts` (Bricolage Grotesque + Figtree).
  Do not fetch them at runtime — the app must render correctly offline.

## Before you claim something works

```
flutter analyze     # must be "No issues found!"
flutter test        # must be all passing
```

Then on a real device, not a simulator. The target is a Redmi 13C.

## Where to look for the research

| Question | File |
|---|---|
| What do the competitors do, what to steal | `research/01-competitors.md` |
| What do users complain about, and the fix | `research/02-user-pain-points.md` |
| Nigerian devices, data prices, payment rails, NDPA | `research/03-nigeria-market.md` |
| How schools elsewhere adopt AI; what failed | `research/05-school-ai-adoption.md` |
| Photo marking, handwriting OCR, AI grading evidence | `research/06-teacher-workflow-marking.md` |
| The learning-vs-cheating evidence and the AssistLevel spec | `research/07-learning-not-cheating.md` |
| Model prices, benchmarks, the cost model | `research/08-model-costs.md` |
| NERDC facts, teacher workload, school procurement | `research/09-nigeria-curriculum-schools.md` |

Every factual claim in those files carries a source URL. If you need a fact
that is not there, research it and cite it — do not guess a price, a
percentage or a regulation.
