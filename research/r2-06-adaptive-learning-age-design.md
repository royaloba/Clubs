# Adaptive difficulty and age adaptation

**r2-06 · 22 October 2026 · Spec for build**

Clubes has three dials that look separate and are not: **how hard** the next item is, **how old** the reader is, and **how long** since they last saw it. Build three systems and they disagree. Build one mastery model, one item bank, and one band config, and the dials become projections of the same state.

Recommendation: **BKT-lite per concept** for mastery, **Elo per item** for selection, **offline IRT** for bank quality, **FSRS** for review. Target **75–85% success**, not 90%. Adapt **text and interaction**, not just item difficulty. Keep `mastery.level 0–3` as a derived UI value. Do not run DKT.

## 1. Mastery models

| Model | Estimates | Data | Runs | Verdict |
|---|---|---|---|---|
| Streak/accuracy | recent performance | 1 row | Postgres | UI gate only |
| **BKT** | P(concept learned) | 30–100 events/concept | Postgres | **primary** |
| **Elo** | student θ, item b | 20+ events/item | Postgres | **selection** |
| IRT 2PL/3PL | θ, a, b, c | 200–500/item | offline | calibration/QA |
| DKT | P(correct next) | 100k+ sequences | GPU | not v1 |
| [TrueSkill](https://papers.nips.cc/paper/3079-trueskilltm-a-bayesian-skill-rating-system) | team skill | teams | library | team sims |

### 1.1 Bayesian Knowledge Tracing

Corbett and Anderson's four parameters — prior `L0`, learn rate `T`, guess `G`, slip `S` — remain the best cost/benefit in Postgres ([Corbett & Anderson 1994](https://link.springer.com/article/10.1007/BF01099821)). After each observation:

```
correct:   L|obs = L(1-S) / (L(1-S) + (1-L)G)
incorrect: L|obs = L·S   / (L·S   + (1-L)(1-G))
learn:     L'    = L|obs + (1-L|obs)·T
```

Priors by band; `G` is set by item type (`0.25` for 3-option MCQ, `0.05` for constructed response):

| Band | L0 | T | G | S |
|---|---|---|---|---|
| 10–12 | 0.10 | 0.18 | 0.25 | 0.10 |
| 13–15 | 0.15 | 0.22 | 0.25 | 0.08 |
| 16–18 | 0.20 | 0.25 | 0.25 | 0.07 |
| adult | 0.25 | 0.28 | 0.25 | 0.06 |

Update in one `plpgsql` function on `attempts` insert. **Do not decay `p_mastery` by the clock**: a mastered concept stays mastered until a review failure updates it. FSRS decides when to ask; BKT decides what the answer means.

- `p ≥ 0.85`, 4 correct, ≥2 item types, no bottom-out hint → `mastered`.
- `0.70–0.85` → `independent`; `0.40–0.70` → `guided`; `<0.40` after 3 attempts → re-teach.

### 1.2 Elo for item selection

Elo is a 1PL model with a fixed slope, ideal for a cold-start bank ([Pelánek 2016](https://doi.org/10.1016/j.compedu.2016.03.017)). Start `θ=1000`; map teacher difficulty 1/2/3 to `b=900/1000/1100`.

```
p  = 1 / (1 + 10^((b-θ)/400))
θ' = θ + K_s·(x-p)     K_s = 32 (<10 attempts), 16 (<30), 8 after
b' = b - K_i·(x-p)     K_i = 16 / sqrt(1 + exposure/50)
```

Select the unseen item closest to the band target (§2), excluding items seen in 14 days. Elo orders items; it is not a score to report. TrueSkill generalises Elo to teams and multiplayer outcomes; single-student items do not need it.

### 1.3 IRT, offline

`2PL: p = 1/(1+exp(-a(θ-b)))`; 3PL adds `c`. Fit when an item has **≥200** responses — 100 is marginal, 500 stable ([Linacre 1994](https://www.rasch.org/rmt/rmt74m.htm)). Store `a∈[0.5,2.5]`, `b∈[-3,3]`, `c∈[0,0.35]`, `n_calib`. Retire `a<0.5`; flag `c>0.35`. Never fit IRT per club: 20 students cannot support it.

### 1.4 DKT and streaks

DKT ([Piech et al. 2015](https://arxiv.org/abs/1506.05908)) needs long sequences, a GPU, retraining, and gives no explanation a teacher can act on; gains over a tuned BKT are modest and dataset-dependent ([Abdelrahman et al. 2023](https://arxiv.org/abs/2205.00392)). Revisit at >100k attempts.

The "3 in a row" rule is a good promise, bad estimator: it ignores item difficulty and prior knowledge. Keep it as a **gate** (`streak ≥3` and `p≥0.80`), display it, never let it alone set mastery.

### 1.5 The mastery state machine

```
unseen ──first exposure──► introduced
introduced ──2 guided correct──► guided
guided ──3 correct, 2 types, p≥0.80──► independent
independent ──p≥0.85, 4 correct, no hint──► mastered
mastered ──FSRS due──► review ──pass──► mastered
review ──fail──► lapsed ──2 correct──► independent
```

Escalate on 2 wrong in 10 minutes, 3 in 48 hours, `p<0.35` after 8 attempts, or 7 days of avoidance.

## 2. Zone of Proximal Development and desirable difficulty

Vygotsky's ZPD is the gap between what a learner can do alone and with help ([Vygotsky 1978](https://archive.org/details/mindinsociety00vygo)). Operationalise it as **rolling success rate** and scaffold at the edge.

| Situation | Target | Why |
|---|---|---|
| First 3 items of a concept | 0.85 | build the schema without floundering |
| Guided practice | 0.80 | retrieval with support available |
| Independent practice | 0.75 | desirable difficulty |
| Transfer / new context | 0.70 | effortful but resolvable |
| Whole session | 0.75–0.85 | best learning per minute |

The 85% rule comes from a gradient-descent analysis: with noise, the optimal error rate is ~15% ([Wilson et al. 2019](https://www.nature.com/articles/s41467-019-12552-4)). For high element interactivity, aim lower — 70–80% — because errors consume the working memory the task needs ([Sweller et al. 2019](https://link.springer.com/article/10.1007/s10648-019-09465-5)). Bjork's desirable difficulty is not "harder is better": it is difficulty that forces retrieval and discrimination but remains solvable ([Bjork & Bjork 2011](https://bjorklab.psych.ucla.edu/wp-content/uploads/sites/13/2016/04/EBjork_RBjork_2011.pdf)).

**Advance a rung** on 3 correct (4 for 10–12), ≥2 item types, `p≥0.80`, no bottom-out hint, and the last item not a guess. **Hold** at 0.60–0.90 rolling accuracy. **Step down** on 2 consecutive wrong: same concept, one rung easier, worked example visible. **Re-teach** on 3 wrong in a session: switch representation (diagram → table → story). **Escalate** per §1.5; the mentor card says what to do.

Items per concept per session: **3–5** (10–12), **5–7** (13–15), **6–10** (16–18), **8–12** (adult). Two or three exposures per concept per week; weak concepts get a fourth.

### The difficulty ladder

Complexity increases by adding **one element at a time** — a new context, representation, step, constraint, or a removed scaffold — not by adding words.

| Rung | Task | Item types | Scaffold | Target |
|---|---|---|---|---|
| 0 Recognise | pick the example of X | MCQ-3, matching | glossary open | 0.85 |
| 1 Recall | state/define X | cloze, short | word bank | 0.80 |
| 2 Apply | use X in a familiar case | numeric, order | worked example | 0.75 |
| 3 Transfer | use X in a new context | numeric, spot bug | no example | 0.70 |
| 4 Diagnose | find and fix an error | spot bug + explain | hint ladder | 0.65 |
| 5 Design | build/explain a solution | project, rubric | mentor rubric | 0.60 |

Age sets the **entry rung** and **ceiling**, not the sequence: 10–12 start at 0–1 and rarely pass 3; 16–18 start at 2 and can reach 5; adults can start at 3.

### What the evidence promises

Bloom's 2-sigma claim — 1:1 tutoring plus mastery learning moves the average student ~2 SD above the classroom ([Bloom 1984](https://journals.sagepub.com/doi/10.3102/0013189X013006004)) — is the ceiling, not a product target. Human tutoring is ~0.8 SD, intelligent tutoring ~0.7–0.8 ([VanLehn 2011](https://www.tandfonline.com/doi/abs/10.1080/00461520.2011.611369); [Ma et al. 2014](https://doi.org/10.1037/a0037123)), and at-scale deployments are smaller ([Pane et al. 2014](https://journals.sagepub.com/doi/10.3102/0162373713507480)). Plan for **0.2–0.4**.

- **Worked examples first for novices, then fade.** Worked examples beat problem solving for algebra novices ([Sweller & Cooper 1985](https://www.tandfonline.com/doi/abs/10.1207/s1532690xci0201_3)); the effect reverses with expertise ([Kalyuga et al. 2003](https://www.tandfonline.com/doi/abs/10.1207/S15326985EP3801_4)). Use worked → completion → independent ([Renkl & Atkinson 2003](https://www.tandfonline.com/doi/abs/10.1207/S15326985EP3801_3)).
- **Hints must not erase retrieval.** Koedinger and Aleven's assistance dilemma: help that removes thinking removes learning ([Koedinger & Aleven 2007](https://link.springer.com/article/10.1007/s10648-007-9049-0)). Ladder hints conceptually → procedurally → bottom-out; log bottom-outs and don't count that item toward mastery.

## 3. Spaced repetition: FSRS, term-aware, child-light

SM-2 is the default most apps copy: `EF' = EF + (0.1 - (5-q)(0.08+(5-q)0.02))`, floor 1.3; intervals 1, 6, then `I·EF` ([SM-2](https://super-memory.com/english/ol/sm2.htm)). It has no forgetting curve, no target retention, and ease drifts. FSRS models **difficulty, stability, retrievability** and schedules to a chosen retention ([FSRS](https://github.com/open-spaced-repetition/fsrs4anki); [algorithm](https://github.com/open-spaced-repetition/fsrs4anki/wiki/The-Algorithm)). The 4.5/5 power curve:

```
R(t,S) = (1 + (19/81)·t/S)^(-0.5)
I(r)   = S·(81/19)·(r^(-2) - 1)      // at r=0.90, I ≈ S
```

FSRS-6 adds parameters; defaults are fine. Train per-user weights only after **1,000+ reviews**. The benchmark against SM-2 is public ([fsrs-benchmark](https://github.com/open-spaced-repetition/fsrs-benchmark)); the scheduling optimisation is published at KDD ([Ye et al. 2024](https://dl.acm.org/doi/10.1145/3637528.3671826)).

**Term-aware.** Terms vary by school (typically 10–14 weeks); an interval landing in the holiday is wasted. `horizon = days_to_term_end + 14`; cap `I` at horizon. Last 10 days: no new cards. Seven days before an assessment: review only. Holiday: 2 reviews/week. After a >21-day gap: keep `S`, pull `D` toward the mean, re-check with one easy item.

**Light for a 10-year-old.** 3–5 cards/day, ≤4 minutes, one fact per card, three buttons — *Again / Almost / Got it* → FSRS 1/2/3. Never show intervals or "overdue"; say "memory walk". A failed card does not break the streak.

| Band | Cards/day | Cap | Target R | Max interval | New/week |
|---|---|---|---|---|---|
| 10–12 | 3–5 | 4 min | 0.85 | 30 days | 6–8 |
| 13–15 | 5–8 | 8 min | 0.88 | 45 days | 10–12 |
| 16–18 | 8–12 | 12 min | 0.90 | 60 days | 12–18 |
| adult | 10–20 | 20 min | 0.90 | 90 days | self-set |

Spacing is robust ([Cepeda et al. 2006](https://pubmed.ncbi.nlm.nih.gov/16719566/)); retrieval beats restudy, including in classrooms ([Roediger & Karpicke 2006](https://journals.sagepub.com/doi/10.1111/j.1467-9280.2006.01693.x); [Agarwal et al. 2021](https://link.springer.com/article/10.1007/s10648-021-09595-9)). Interleave only after first success ([Rohrer & Taylor 2007](https://onlinelibrary.wiley.com/doi/10.1002/acp.1277)).

## 4. Reading level and language

Set a **band contract** and lint every generated text against it.

| Band | CEFR | Lexile | Max sentence | Clauses | New words/100 | Paragraph |
|---|---|---|---|---|---|---|
| 10–12 | A2 | 400–700L | 12 words | 1 | 3 | ≤3 sentences |
| 13–15 | B1 | 700–1000L | 18 words | 2 | 5 | ≤4 |
| 16–18 | B2 | 900–1100L | 22 words | 2–3 | 6 | ≤5 |
| adult | B2/C1 | 1000–1200L | 25 words | 3 | 8 | ≤6 |

CEFR descriptors are the reference for what a learner "can do" ([Council of Europe](https://www.coe.int/en/web/common-european-framework-reference-languages/table-1-cefr-3.3-common-reference-levels-global-scale)); Lexile is a US norm and should guide, not gate ([Lexile](https://lexile.com/educators/measuring-growth-with-lexile/lexile-measures-grade-equivalents/)). Vocabulary coverage matters more than grade: 95% of running words must be known for supported reading, 98% for unassisted ([Nation 2006](https://www.utpjournals.press/doi/10.3138/cmlr.63.1.59)). For 10–12: one idea per paragraph, one instruction per screen, active voice, concrete nouns, Nigerian contexts (market, football, cooking), naira not dollars. Define jargon in the same sentence: "**density** — how heavy something is for its size". One analogy per concept, mapped part by part. Read-aloud on by default, text and audio in sync. British spelling; no American idioms; no Pidgin as the instruction medium (federal policy keeps English; Nigerian Language is a subject).

Flesch–Kincaid is a screen, not a judge: `FK = 0.39·(words/sentences) + 11.8·(syllables/words) − 15.59` ([Flesch 1948](https://doi.org/10.1037/h0057532)). It misreads Nigerian names; the real gate is a linter plus teacher review.

**For:** dual coding — one labelled, spatially contiguous diagram beats text alone ([Mayer & Moreno 2003](https://www.tandfonline.com/doi/abs/10.1207/S15326985EP3801_6); [Paivio 1991](https://doi.org/10.1037/h0084295)); worked examples (§2); pretesting, where an unsuccessful attempt improves later recall ([Kornell et al. 2009](https://doi.org/10.1037/a0015729)).

**Against:** learning-styles matching — no credible support ([Pashler et al. 2008](https://journals.sagepub.com/doi/10.1111/j.1539-6053.2009.01038.x)); decorative images and seductive details that raise interest but lower learning ([Harp & Mayer 1998](https://doi.org/10.1037/0022-0663.90.3.414)); reading a slide aloud word-for-word while showing it.

```json
{"band":"10-12","cefr":"A2","fk_grade":4.6,"lexile_est":520,
 "max_sentence_words":11,"new_words_per_100":2.4,"images":1,
 "read_aloud":true,"lint":"pass"}
```

## 5. Age bands

Age is a **prior**, not a gate. A 10-year-old reading at B1 gets B1 text; a struggling 15-year-old is not shown "baby" content. Store `age_band` on the profile, let the mentor override per club, never show a child "behind for your age".

| | 10–12 | 13–15 | 16–18 | adult |
|---|---|---|---|---|
| **Cognitive** | concrete operations; examples before rules; ~4–5 working-memory chunks | formal operations emerging; hypothesis with support | abstract, hypothetical; systems | self-directed, experience-rich |
| **Social** | adult approval; fairness | peer status; autonomy; identity | exams; future stakes | work/family constraints |
| **Session** | 8–15 min | 15–25 min | 25–40 min | 20–45 min |
| **Concepts** | 1 | 1–2 | 2–3 | 1–3 |
| **Items/concept** | 3–5 | 5–7 | 6–10 | 8–12 |
| **Success target** | 0.85 | 0.80 | 0.75 | 0.70 |
| **Feedback** | immediate, warm | immediate, brief | end of set | on request |
| **Text** | A2, read-aloud | B1 | B2 | B2/C1 |
| **UI** | 56dp, 18–20sp, one action | 48dp, 16–18sp, choice | 48dp, 16sp, dashboard | 44–48dp, 15–16sp |
| **Motivation** | streaks, stickers, mentor praise | private streak, "you vs yesterday" | predicted grade, plan | time saved |
| **Mentor view** | guardian + mentor; no ranking, no DMs | mentor; private to class | mentor; own data | self only |

**10–12.** Piaget's concrete-operational stage: reason about objects and stories, not formal propositions. Rules after examples, one variable at a time, "show me" on every screen. Working memory is smaller than an adult's ([Cowan 2001](https://doi.org/10.1017/S0140525X01003922)); one new element per step. Feedback names the action: *"Almost — you counted the first square twice. Try again."* No public leaderboard. Escalation copy is reassuring: *"Your mentor will help with this one."*

**13–15.** Reward sensitivity rises faster than self-regulation, and peers shift risk-taking ([Steinberg 2008](https://doi.org/10.1016/j.dr.2007.08.002)); social cognition is still developing ([Blakemore & Choudhury 2006](https://acamh.onlinelibrary.wiley.com/doi/10.1111/j.1469-7610.2006.01611.x)). Give choice (topic order, avatar, difficulty), keep mastery private, allow an appeal. Copy: *"Not quite. Check the order of operations in step 2."*

**16–18.** Abstract reasoning and future orientation are online; exams are the context. Show predicted grade bands, time-to-exam, a weekly plan. They tolerate 0.65–0.75 success and delayed feedback. Copy: *"Incorrect. The error is in the rearrangement: you divided by x before checking x ≠ 0."*

**Adult.** Self-directed, relevance-driven, quick to abandon anything school-like. Placement optional, skip allowed, no mascots, no streak guilt. Copy: *"Incorrect — division by x assumes x ≠ 0. Constraint missed."*

The four pillars — **active, engaged, meaningful, socially interactive** ([Hirsh-Pasek et al. 2015](https://journals.sagepub.com/doi/10.1177/1529100615569721)) — apply to all bands; for a 10-year-old, "socially interactive" means the mentor and club, not a global feed. Children are not small adults; design with them ([Druin 2002](https://www.tandfonline.com/doi/abs/10.1080/01449290110108659)).

## 6. Imagine: simulations on a Mali-G52

Interactive simulations improve conceptual understanding when they make the invisible visible and are used **in addition to** instruction, not as a replacement ([Wieman et al. 2008](https://www.science.org/doi/10.1126/science.1161948); [PhET research](https://phet.colorado.edu/en/research); [Rutten et al. 2012](https://doi.org/10.1016/j.compedu.2011.07.017)). The effect is small-to-moderate. The active ingredient is **predict–observe–explain**: commit to a prediction, see the result, explain the gap ([Kearney 2004](https://doi.org/10.1007/s11165-004-8795-y)).

Manipulatives help, but **concreteness fading** beats staying concrete: physical analogy → diagram → symbol ([Carbonneau et al. 2013](https://doi.org/10.1037/a0031084); [Fyfe et al. 2014](https://www.tandfonline.com/doi/abs/10.1080/00461520.2014.904234)). 3D is not automatically better; it adds depth cues and load, and effects are mixed ([Merchant et al. 2014](https://doi.org/10.1016/j.compedu.2013.07.033)). For 720p on a Mali-G52, **2D canvas is the default**; 3D only when the concept is inherently spatial (molecules, vectors, fields), then low-poly, no shadows, no post-processing, 30fps cap.

| Widget | Job | Cost |
|---|---|---|
| `SimFrame` | layout, readout, controls | low |
| `SimSlider` | one variable, detents, unit, haptic | low |
| `SimToggle` / `SimStepper` | discrete switches | low |
| `SimDrag` | 1D/2D drag with snap and bounds | low |
| `SimTimeline` | play/pause/scrub, 0.25–2× | low |
| `SimGraph` | line/bar/scatter, ≤200 points | low–med |
| `SimCanvas` | host for `CustomPainter`, `RepaintBoundary` | med |
| `SimPredict` | lock a choice before reveal | low |
| `SimExplain` | 2–3 sentence rubric | low |
| `SimReadout` | label + value + unit | low |

Budget: 16.6ms frame, ≤2ms build, ≤4ms paint, ≤200 widgets, no `saveLayer`, blur, shader, or `BackdropFilter`; images at display size (`cacheWidth`); `RepaintBoundary` around the canvas; `shouldRepaint` only on changed state. If it cannot hold 30fps on the Redmi 13C, cut particles before cutting the concept.

```json
{"kind":"sim","concept":"PHY-SS2-T2-W5",
 "vars":[{"id":"v","label":"Voltage","unit":"V","min":0,"max":12,"step":0.5,"value":6}],
 "scene":{"type":"circuit","nodes":[{"id":"b","x":0.2,"y":0.5}],"edges":[{"from":"b","to":"r"}]},
 "readouts":[{"id":"i","expr":"v/r","unit":"A"}],
 "poe":{"predict":{"prompt":"What happens to the current?","options":["doubles","halves","stays"]},
        "observe":{"duration_ms":4000},
        "explain":{"rubric":["uses Ohm's law","names the variable changed"]}}}
```

## 7. Assessment design

| Type | Measures | Scoring | Rung |
|---|---|---|---|
| MCQ-3 | recognition | 0/1 | 0–1 |
| Numeric | application | ±1% or ±0.01, unit required | 2–3 |
| Order steps | procedure | LCS / n | 2 |
| Spot the bug | diagnosis | 1 location + 1 reason | 4 |
| Short answer | explanation | rubric 0–3, AI draft + teacher | 3–5 |
| Project | synthesis | rubric 0–4, teacher only | 5 |

Three options, not four: three-option items perform as well and cut reading load ([Rodriguez 2005](https://www.tandfonline.com/doi/abs/10.1207/s15324818ame1803_4)); follow the item-writing guidelines ([Haladyna et al. 2002](https://www.tandfonline.com/doi/abs/10.1207/S15324818AME1503_5)).

**Distractors must be misconceptions, not noise.** Each wrong option carries a `misconception` id (unit confusion, adds instead of multiplies, reverses order, ignores a constraint). Rules: one defensible answer; same length and grammar; no "all/none"; plausible magnitude; no cue from the stem. Generate with the model, require teacher review, and track pick rates: an unused distractor is dead weight; a universally picked one is a teaching opportunity.

**Confidence and anti-guessing.** Ask 3-point confidence (*not sure / think so / sure*) before submitting; use it for feedback, not the grade. High-confidence errors get immediate correction ([Butterfield & Metcalfe 2001](https://doi.org/10.1037/0278-7393.27.6.1491)). Flag responses faster than 3s on a 20s item; don't count "guess" toward mastery. Offer "I don't know" — better data than a random pick. In graded mode withhold right/wrong until the set ends; in practice, show immediately.

**Partial credit.** Numeric: full within tolerance, half within 5%. Order: `LCS(submitted, correct)/n`. Spot the bug: 1 line + 1 reason. Short answer: analytic rubric 0–3, AI draft visible to the teacher, never final. Use Masters' partial credit model only when the bank is large enough ([Masters 1982](https://link.springer.com/article/10.1007/BF02296247)).

```json
{"id":"itm_01H…","concept":"MTH-JSS2-T1-W4","rung":2,"type":"numeric",
 "prompt":"A bag of rice costs ₦8,500. What does 3 bags cost?",
 "answer":{"value":25500,"tolerance":0.01,"unit":"naira"},
 "distractors":[{"value":17000,"misconception":"halves_instead_of_triples"}],
 "confidence":true,"time_expected_s":45,
 "source":{"material_id":"mat_…","page":3}}
```

Short-answer agreement uses quadratic weighted kappa (`κ_w = 1 − ΣwO/ΣwE`, `w=(i−j)²/(k−1)²`) ([Cohen 1968](https://doi.org/10.1037/h0026256)). **<0.60** not usable; **0.60–0.70** draft only; **0.70–0.80** usable with review; **>0.80** strong ([Landis & Koch 1977](https://doi.org/10.2307/2529310)).

## 8. Measuring learning in 12 weeks

A 12-week pilot detects a **large** effect, not a small one. With 6 clubs × 20 students and ICC 0.15, the minimum detectable effect is ~0.70 SD; 12 clubs ~0.50; 20 clubs ~0.39; individual randomisation of 120 ~0.36. Plan for 0.2–0.4; a 6-club pilot only detects ~0.7.

Design: pre/post on **parallel forms** (not the same items — pretesting changes learning), delayed post at 4 weeks, and a transfer set. Report Hedges' g with a CI, plus raw mastery gain. The club's own scheme is the primary outcome; the external exam is too distal and noisy. Benchmarks: 0.05 small, 0.10 medium, 0.20 large for education interventions ([Kraft 2020](https://journals.sagepub.com/doi/10.3102/0013189X20902110)).

Instrument `attempts` (response, latency, confidence, hint level), `mastery` snapshots, `review_log`, `escalations`, `ai_uses`, and a 20% double-marked sample for QWK. Pre-register the primary outcome, analyse intent-to-treat, report attrition. A pilot with +0.3 on a proximal test and 80% completion is good; one claiming +1.5 is measuring novelty.

## What Clubes should build

The through-line: **one state, three projections**. Difficulty is a rung; age is a band config; time is FSRS. If a feature cannot be expressed as an update to `p_mastery`, an Elo `b`, or a review `due_at`, it is decoration.

1. **Mastery v2 (BKT).** Add `state`, `p_mastery`, `bkt_l0/t/g/s`, `last_item_types`, `review_due_at` to `mastery`; keep `level 0–3` as a generated column. One `plpgsql` function updates from `attempts`.
2. **`attempts` event log.** `id, student_id, club_id, item_id, concept, correct, latency_ms, confidence, hint_level, assist_level, created_at`. Append-only; everything else is a view over it.
3. **`item_bank` + `item_stats`.** Split items out of `learning_objects.body`; store `type`, `rung`, `answer`, `distractors[]` with misconception ids, `elo_b`, `irt_a/b/c`, `exposure`, `p_value`. Elo on every response; IRT nightly at n≥200.
4. **`review_cards` + `review_log` (FSRS).** `student_id, concept, difficulty, stability, due_at, last_review, reps, lapses, state`; log every rating. Cap intervals at term horizon; no new cards in the last 10 days.
5. **`band_config` + `content_variants`.** One row per band with session cap, items/concept, success target, text level, UI flags; variants keyed by `reading_band`, so ages get different words for the same concept.
6. **Text linter.** `learning_objects.reading jsonb` with FK grade, max sentence, new-word rate, image count, lint pass/fail. Block publish on fail; show the teacher the diff.
7. **`sim_kit` + `simulation_spec`.** Ship the ten widgets in §6; store the spec as `jsonb`; add a perf test that fails below 30fps on a G52 profile.
8. **Item types and rubrics.** Add `numeric`, `order`, `spot_bug`, `short`, `project`; `rubric jsonb`; partial-credit scoring; teacher confirmation for every short answer and project.
9. **Escalation rules as code.** `check_escalation(student, concept)` implementing §1.5 (2-in-10-min, 3-in-48h, `p<0.35` after 8, 7-day avoidance, 3 answer-requests in Assess). One mentor card per student per day, with evidence.
10. **Pilot instrumentation.** `experiments`, `experiment_assignments`, `pre_post_scores`; views for mastery gain, items-to-mastery, review adherence, escalation rate, and QWK. CSV export for the school report. Pre-register before the first club starts.
