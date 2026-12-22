# R2-08 — Child safety, privacy and compliance

**Scope.** This is the operating checklist for a Nigerian product used by
children from age 10, in schools, with mentor-uploaded material, AI-generated
lessons and a permanent record of work. It covers the NDPA 2023, the Child
Rights Act, platform policy (Google Play Families, Apple Kids), AI-specific
safeguards and the practical controls that go in the schema and the UI.

It is not legal advice. A Nigerian data-protection lawyer should sign the DPIA,
the controller/processor agreement and the parent consent text before the first
school pilot.

## 1. The six rules that decide the architecture

1. **Every user under 18 is a child under Nigerian law.** The NDPA 2023 sets
   the age of digital consent at **18**, not 13 and not 16. Parental consent is
   the default path, not an edge case. [1][2]
2. **The school is the controller; Clubes is the processor.** The school
   decides why the data is processed and for how long. Clubes processes it on
   written instructions, with a DPA, subprocessor list and audit rights. [1]
3. **Collect the minimum that makes the lesson work.** First name (or
   pseudonym), age band, class, club, attempts, artefacts. No address book, no
   precise location, no date of birth, no national ID, no photographs of
   children unless the mentor uploaded them for marking. [3][4]
4. **No student-to-student DMs, ever.** Group chat only, mentor as admin, every
   message reportable, parent able to read the club chat. This is the single
   design decision that prevents the category's worst headlines. [5][6]
5. **The AI is a tool, not a friend, therapist or authority.** It labels itself
   as AI, refuses to claim feelings, hands crisis messages to a human, and
   never gives a mark of record. [7][8]
6. **Consent is a record, not a checkbox.** Who approved, for which child,
   which version of the text, when, from what channel, and how to revoke it.
   [1][9]

## 2. NDPA 2023 — the parts that change the product

| Requirement | What the Act says (paraphrased) | What Clubes must do | Where |
|---|---|---|---|
| Lawful basis | Processing needs consent, contract, legal obligation, vital interest, public interest or legitimate interest | For a child: verifiable parental consent. For a school: the school's public-interest/contract basis plus parent notice | Consent service, school DPA |
| Child's data | A child is under 18; processing a child's data needs a parent/guardian's consent | Age gate before account creation; parent account linked; child can explore but not post until approved | Onboarding, chat gate |
| Registration | Controllers of "major importance" (200+ data subjects in 6 months) must register with the NDPC | Register before the pilot; ordinary tier fee is modest, the paperwork is the cost | Operations |
| DPO | A major-importance controller must appoint a Data Protection Officer | Name a DPO, publish a contact, train them | Operations |
| Data subject rights | Access, rectification, deletion, objection, portability | Parent portal: download my child's data, correct it, delete it; 30-day SLA | Parent, settings |
| Breach | Notify the NDPC within 72 hours where there is a risk; notify data subjects without undue delay | Incident runbook, on-call, tabletop twice a year | Operations |
| Cross-border transfer | Transfer only with adequacy, safeguards or explicit consent | Keep Nigerian student data in an EU/Nigeria region where possible; list subprocessors; SCCs for US model APIs | Architecture |
| Security | Appropriate technical and organisational measures | Encryption in transit and at rest, RLS, least privilege, audit logs, key rotation | Supabase, backend |
| Penalties | Up to 2% of annual gross revenue or ₦10m (major importance), 1% or ₦2m otherwise | Treat as a board-level risk, not a footer | — |

The NDPC's General Application and Implementation Directive (GAID) 2025 sets
the registration tiers and fees. The exact fee is not the issue; the
registration, the DPIA and the consent record are. [1][2]

### 2.1 The consent flow, concretely

```
Child (13)                     Clubes                        Parent
   │                              │                             │
   ├─ age band 13–15 ────────────►│                             │
   │                              ├─ create pending account ────►│
   │                              │   (first name, club, mentor) │
   │                              ├─ WhatsApp/SMS approve link ─►│
   │◄─ "keep exploring" ──────────┤                             │
   │   chat read-only             │◄──── approve + OTP ─────────┤
   │                              ├─ record: consent v1, time,  │
   │                              │   channel, parent account    │
   │◄─ chat unlocked ─────────────┤                             │
   │                              ├─ weekly digest ────────────►│
   │                              ├─ revoke link ──────────────►│
   │◄─ read-only again ───────────┤                             │
```

Rules:

- The child never types the parent's email into a free-text field that is then
  trusted. The parent confirms on their own channel.
- The approve link is single-use, expires in 72 hours, and is bound to the
  child's pending account.
- The parent can revoke at any time; revocation downgrades to read-only, never
  deletes the Logbook.
- The consent record stores the text version, not just a boolean. When the
  policy changes, re-consent.
- A school can hold the consent instead of a parent only where the school has
  the legal authority and has given the parent notice. Do not assume it.

## 3. Safeguarding, not just data protection

| Risk | Control | Test |
|---|---|---|
| Stranger contacts a child | No DMs; group chat only; mentor admin; report/block on every message; new members added by mentor or school, not by search | Attempt to open a 1:1 with a student → no route |
| Mentor behaves badly | TRCN number, school confirmation, police character certificate, two references; code of conduct; parent can see the chat; audit log | A mentor cannot delete their own messages silently |
| Child shares personal data | Detector for phone numbers, addresses, school names; warning before send; mentor alert | Type a phone number → warning, not a block |
| Bullying | Report to mentor; mentor can mute/remove; school escalation; no public follower graph | Report flow reaches a human in < 24h |
| Self-harm or abuse | Crisis classifier first; warm off-ramp; local helpline; notify the designated safeguarding lead; never let the model counsel alone | Crisis message → human handoff, no lesson content |
| Sexual or violent content | Input and output moderation; image upload blocked by default; mentor uploads are scanned; no image generation of people | Upload a prohibited image → rejected before storage |
| Doxxing / screenshots | Watermark the child's view with the club and date; disable copy on assessment items; parent can see shared cards | Screenshot shows club + date |
| Mentor burnout / isolation | Cap two clubs per teacher per term; named substitute; escalation queue with a human owner | Rota exists before launch |
| Payment fraud | Paystack/Flutterwave hosted checkout; no card data in the app; 3-D Secure; refund policy | Card number never touches Clubes servers |

### 3.1 The crisis path

The model must never be the only responder. The order is:

1. **Classify before generation.** Self-harm, abuse, eating distress, violence,
   sexual content and "I want to die" short-circuit to the off-ramp.
2. **Warm, short, human.** "I'm an AI, so I can't keep you safe on my own.
   Here's a person who can." Name the school's safeguarding lead and a local
   helpline.
3. **Notify a human.** The designated safeguarding lead gets the message, the
   child's name, the time and the club. The mentor gets a "check in" card, not
   the raw text, unless the school's policy says otherwise.
4. **Do not diagnose, do not promise confidentiality, do not say "I'm here for
   you".**
5. **Log the event** in an access-controlled table, with a retention rule.

This is already partly implemented in `guardrail_service.dart`; the missing
piece is the human notification and the school-level safeguarding lead.

## 4. Platform policy

### 4.1 Google Play Families

If the app is "designed for families" or targets children, Google requires:

- A **privacy policy** that describes what is collected and why, linked in the
  store listing and in-app.
- **No ads** unless served by a Families-certified ad SDK, and no
  interest-based ads to children.
- **No collection of personal data from children** except what is necessary
  for the app's core function, with verifiable parental consent.
- **No transmission of persistent identifiers** (AAID, IMEI, MAC) from a
  child's device.
- **Content rating** and a **Families self-certification**; the app must use
  only SDKs declared in the data safety form.
- **Teacher-approved** status is a separate review for the "Teacher Approved"
  programme; it is worth applying for once the club content is stable.

Practical consequence: no Firebase Analytics with advertising features, no
Facebook SDK, no crashlytics that carries user IDs unless declared, no
third-party ad network. Use a privacy-first crash reporter with PII scrubbing,
or none in the first pilot.

### 4.2 Apple Kids Category

- No third-party analytics or advertising.
- A **parental gate** before external links, purchases or settings that leave
  the app.
- Privacy policy and a clear description of data use.
- No behaviourally targeted ads.
- Age rating that matches the content.

### 4.3 Other regimes to design for

| Regime | Age | What it means |
|---|---|---|
| COPPA (US) | under 13 | Verifiable parental consent before collection; no behavioural ads |
| GDPR Art. 8 (EU) | under 16 (member states may lower to 13) | Parental consent for information-society services |
| UK Age Appropriate Design Code | under 18 | Best interests, data minimisation, high privacy by default, no nudges to weaken privacy |
| Nigeria NDPA 2023 | under 18 | Parental consent; NDPC registration; 72-hour breach notice |

The strictest rule wins: **under-18 parental consent, no ads, no behavioural
tracking, data minimisation.**

## 5. AI-specific safeguards

| Risk | Control |
|---|---|
| Hallucinated syllabus | Ground every answer in the mentor's file; cite page/chunk; refuse when the source is silent |
| Answer leakage | AssistLevel gate; validator checks the draft for the final answer before display; the direct-answer path is logged |
| Prompt injection in an uploaded PDF | Treat file text as untrusted; strip instructions; a separate system prompt; validator pass |
| PII in a prompt | Redact phone numbers, emails, addresses before sending to a model; no student names in the prompt if a pseudonym works |
| Model provider training on data | Use API terms with no-training-on-inputs; document it in the DPA |
| Deepfake / image generation | No image generation of people; no photo upload by students; mentor photos are for marking only |
| AI as a friend | The persona says "I'm an AI"; no emotional dependency language; no "I missed you" |
| Bias against Nigerian English | Evaluate on Nigerian English writing; do not use AI detectors; teacher confirms every mark |
| Cost blowout | Per-school budget, per-mode max tokens, cached lesson packs, kill switch |

UNESCO's guidance on generative AI in education recommends a minimum age of 13
for independent use of generative AI tools, with parental consent below that
and human oversight throughout. Clubes is stricter: under-18s use the tutor
inside a mentor-led club, with the mentor able to see the transcript. [7]

## 6. The data model and RLS checklist

The schema in `supabase/schema.sql` and `supabase/school_schema.sql` already
encodes most of this. Verify before the pilot:

- [ ] `students` has `school_id`, `club_id`, `first_name`, `age_band`, no DOB,
      no address, no phone.
- [ ] `guardian_consents` has `student_id`, `parent_id`, `policy_version`,
      `channel`, `granted_at`, `revoked_at`, `evidence_ref`.
- [ ] `messages` has `club_id`, `sender_id`, `visibility` (`group` only), no
      `recipient_id` that could create a DM.
- [ ] `submissions` has `teacher_score` as the mark of record and
      `ai_draft_score` as a nullable draft; a trigger forbids publishing a
      draft as final.
- [ ] RLS: a student sees only their clubs, their own submissions and the
      group messages of those clubs; a parent sees only their linked child; a
      mentor sees only their clubs; a school admin sees aggregate, not raw
      messages, unless safeguarding policy grants it.
- [ ] `audit_log` is append-only; mentors cannot delete messages.
- [ ] `ai_events` stores `assist_level`, `answer_requested`, `validator_result`,
      `model`, `tokens`, `cost_ngn`, `source_refs`.
- [ ] Backups are encrypted; restore is tested.
- [ ] Data retention: active term + 12 months, then archive or delete; a
      deletion request completes in 30 days.
- [ ] Subprocessor list is published; model providers are named.

## 7. The launch gate

Do not onboard a real child until all of these are true:

1. NDPC registration filed; DPO named; DPIA signed.
2. Parent consent flow tested end to end, including revoke.
3. No-DM invariant tested (no route, no API, no RLS path).
4. Crisis path tested with a human on call.
5. Mentor verification: TRCN, school confirmation, police certificate,
   references, signed code of conduct.
6. Privacy policy and terms in plain English, plus a one-page parent summary.
7. Data deletion and export tested.
8. Google Play Families declaration and data safety form submitted.
9. Pen test or at least an OWASP ASVS review of auth and RLS.
10. Incident runbook and a named incident lead.

## Sources

1. Nigeria Data Protection Act 2023 — https://www.ndpc.gov.ng/
2. Nigeria Data Protection Commission — https://ndpc.gov.ng/
3. NDPA 2023, child consent and data-subject rights (consolidated text) —
   https://www.ndpc.gov.ng/wp-content/uploads/2023/06/Nigeria-Data-Protection-Act-2023.pdf
4. UNICEF, Convention on the Rights of the Child — https://www.unicef.org/child-rights-convention
5. Child Rights Act 2003 (Nigeria) — https://www.refworld.org/legal/legislation/natlegbod/2003/en/104900
6. Google Play Families policy — https://support.google.com/googleplay/android-developer/answer/9893335
7. UNESCO, Guidance for generative AI in education and research —
   https://unesdoc.unesco.org/ark:/48223/pf0000386693
8. UNESCO, AI and education: guidance for policy-makers —
   https://unesdoc.unesco.org/ark:/48223/pf0000376709
9. Apple App Store, Kids Category —
   https://developer.apple.com/app-store/kids-apps/
10. FTC, COPPA rule — https://www.ftc.gov/legal-library/browse/rules/childrens-online-privacy-protection-rule-coppa
11. GDPR Article 8 — https://gdpr-info.eu/art-8-gdpr/
12. ICO, Age Appropriate Design Code —
    https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/childrens-information/childrens-code-guidance-and-resources/
13. TRCN — https://trcn.gov.ng/
14. NITDA, National AI Strategy — https://nitda.gov.ng/
15. Supabase, Row Level Security — https://supabase.com/docs/guides/auth/row-level-security
16. Paystack, security — https://paystack.com/security
17. NDPC, General Application and Implementation Directive 2025 —
    https://ndpc.gov.ng/

## The one-line brief

**The child is under 18, the school is the controller, the parent is the
consent, the mentor is the adult in the room, and the AI is never alone with a
child.**
