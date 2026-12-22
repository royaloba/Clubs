# R2-12 — The Nigerian curriculum, the school and the teacher's week

**Scope.** What NERDC actually publishes, how a Nigerian secondary school
turns it into a scheme of work, who decides what a teacher teaches, how the
exam bodies weight continuous assessment, and what that means for a club that
wants to sit beside the scheme rather than compete with it.

The app already encodes the parts that matter in `lib/data/curriculum.dart`
and `test/curriculum_test.dart`. This file is the reasoning behind that code,
so the next developer does not "simplify" it back into a generic 13-week
template.

## 1. The structure

Nigeria runs **6-3-3-4**: six years of primary, three years of junior
secondary (JSS1–JSS3), three years of senior secondary (SS1–SS3), four years
of tertiary. Basic education is the nine years from Primary 1 to JSS3. The
National Policy on Education has been revised several times; the 2013 edition
is the reference most schools still use for structure, while NERDC issues the
subject curricula. [1][2]

```
Primary 1–6  ──►  JSS1–JSS3  ──►  SS1–SS3  ──►  Tertiary
                   BECE            WASSCE / NECO / NABTEB
```

- **JSS3** ends with the **BECE** (Basic Education Certificate Examination),
  run by state ministries and related bodies.
- **SS3** ends with **WASSCE** (WAEC, May/June), **NECO** (June/July) and, for
  technical students, **NABTEB**. A school may sit one or more.
- A student chooses a **stream** in SS1: Science, Humanities/Arts, Business, or
  Technical/Trade. The stream decides the elective set, but English and
  Mathematics are compulsory for everyone.

## 2. The 2025 curriculum and the subject codes

NERDC's revised Basic and Senior Secondary Education curriculum was signed by
the Executive Secretary on **8 September 2025**, effective from SS1. It is the
scheme schools are actually teaching, so Clubes maps to it rather than
inventing a parallel taxonomy. [3]

The codes below are the ones in `lib/data/curriculum.dart`. They are stable
across the six secondary years where the subject is the same, which is what
lets a school track a pupil from JSS1 to SS3 on one code.

### 2.1 Core

| Code | Subject | Note |
|---|---|---|
| `ENG` | English Language | Compulsory; the sole medium of instruction at secondary level |
| `MTH` | General Mathematics | Same code at JSS and SS; do not use `MAT` |
| `CHS` | Citizenship and Heritage Studies | The 2025 replacement for the old Civic Education strand |
| `DGT` | Digital Technologies | New; coding, data, robotics, AI literacy |

### 2.2 Science and technical

| Code | Subject | Code | Subject |
|---|---|---|---|
| `BIO` | Biology | `CHM` | Chemistry |
| `PHY` | Physics | `AGR` | Agriculture |
| `FMT` | Further Mathematics | `PED` | Physical Education |
| `HED` | Health Education | `FNT` | Foods and Nutrition |
| `GEO` | Geography | `TDR` | Technical Drawing |

### 2.3 Humanities and business

| Code | Subject | Code | Subject |
|---|---|---|---|
| `NHS` | Nigerian History | `GOV` | Government |
| `CRS` | Christian Religious Studies | `ISS` | Islamic Studies |
| `NLG` | One Nigerian Language | `FRE` | French |
| `ARB` | Arabic | `VAR` | Visual Arts |
| `MUS` | Music | `LIT` | Literature in English |
| `HMG` | Home Management | `CTC` | Catering and Craft Practice |
| `ACC` | Accounting | `COM` | Commerce |
| `MKT` | Marketing | `ECO` | Economics |

### 2.4 The six trade subjects

A student takes **one** trade. The trade decides the scheme, the equipment and
the teacher, so there is no generic `TRD` code. The six in the app are:

| Code | Trade |
|---|---|
| `TRD-SPV` | Solar Photovoltaic Installation and Maintenance |
| `TRD-FDG` | Fashion Design and Garment Making |
| `TRD-LSF` | Livestock Farming |
| `TRD-BTY` | Beauty and Cosmetology |
| `TRD-CHR` | Computer Hardware and GSM Repairs |
| `TRD-HCP` | Horticulture and Crop Production |

Why this matters for a club: a robotics club maps naturally to `DGT` and
`TRD-CHR`; a fashion club to `TRD-FDG`; a solar club to `TRD-SPV` and `PHY`.
The club can be extracurricular and still produce evidence against a real
subject code. That is the bridge between the fun part and the school record.

### 2.5 The fifth compulsory slot

The code comment says "five core subjects", but the list has four. In the 2025
structure the fifth compulsory slot is **one trade subject**, not a fifth
academic core. The data model should treat "one trade" as a separate
requirement, not as a fifth row in `coreSubjects`. This is a documentation
fix, not a data change: the tests only assert the codes.

## 3. The scheme of work is a school document

NERDC publishes the curriculum and the topics. It does **not** publish a
national 13-week term template that every school follows. Each school writes
its own **scheme of work** from the NERDC topics, usually with the subject
head, and each teacher writes **lesson notes** and keeps a **record of work**
for the inspector.

That is why the app has a `TermCalendar` per school:

- `teachingWeeks` is the number of weeks the school's scheme actually runs.
  It is usually 11–13, but it is not a constant.
- `revisionWeek = teachingWeeks + 1` and `examWeek = teachingWeeks + 2` are
  **derived**. Do not hardcode "week 6 is midterm" or "week 12 is revision".
- `startDate` is the school's own term start, because a private school in Lagos
  and a public school in Kano do not start on the same Monday.
- `dateOfWeek(n)` is how the app maps a topic to a date for the "this week"
  card.

The coverage dashboard is only legible if it speaks the school's own calendar.
A teacher who sees "Week 12" when their scheme ends in Week 10 will stop
trusting the product immediately.

## 4. Continuous assessment: 30/70 is WAEC, not a national law

WAEC's SSCE assessment combines **continuous assessment (CA)** and the final
examination. The widely used split is **30% CA / 70% exam**, and the app uses
that as the WAEC default. NECO's exact weighting is not published in a stable,
citable form; the figure circulating online is inconsistent. The app therefore
stores **null** for NECO and asks the school to set its own weight. That is a
deliberate correction, not a missing feature. [4][5]

A school may also use a 40/60 internal split, or a different CA composition
(tests, projects, homework, classwork). The app's `examWeightOverride` exists
for that. Never hardcode 30%.

## 5. Grade bands

WAEC/NECO grade bands, as data:

| Grade | Range | Credit? |
|---|---|---|
| A1 | 75–100 | yes |
| B2 | 70–74 | yes |
| B3 | 65–69 | yes |
| C4 | 60–64 | yes |
| C5 | 55–59 | yes |
| C6 | 50–54 | yes |
| D7 | 45–49 | no |
| E8 | 40–44 | no |
| F9 | 0–39 | no |

Credit is **A1–C6**. A student "has credits" at C6, not at B3. The Logbook and
the parent report should say "5 credits including English and Mathematics",
because that is the phrase a Nigerian parent and a admissions officer use.

## 6. The teacher's week

A secondary teacher in a mid-market private school typically:

- teaches **5–6 periods a day**, 35–45 minutes each, across 4–6 classes;
- carries **150–250 students** across those classes;
- is responsible for lesson notes, the record of work, CA records, terminal
  results and parent meetings;
- earns **₦25,000–60,000 a month** in an entry private school, below the
  ₦70,000 national minimum wage; public school pay is higher but varies by
  state. [6]
- has a phone, often a Transsion Android at 720p, and a data budget of a few
  hundred naira a week.

The scarce resource is **not** the teacher's willingness. It is **time and
attention**. Every feature must answer: does this save the teacher a minute,
or cost one? A dashboard that requires data entry is a cost. A photo of the
exercise book that produces a draft mark is a saving.

### 6.1 The periods that matter

| Time | What happens | Clubes opportunity |
|---|---|---|
| Start of term | Scheme of work, class lists, books | Import the scheme; create clubs from classes |
| Weekly | Lesson notes, classwork, homework | AI drafts from the teacher's material; one review screen |
| Mid-term | CA test, scores | Photo marking; draft scores; teacher confirms |
| End of term | Terminal exam, results, reports | Class summary, coverage, parent reports |
| SS3 | WASSCE/NECO revision, mock exams | Revision decks, past-question practice, no new content after mock week |

## 7. Exams and the club calendar

- **WASSCE** is May/June; **NECO** is June/July. SS3 clubs should stop new
  content by the mock week and switch to revision.
- **BECE** is at the end of JSS3, usually in the third term. JSS3 clubs should
  not plan a six-week build that finishes after the exam.
- **Third term** is short and exam-heavy. A club that runs a 12-week project
  across all three terms will lose the third term to exams. Plan in six-week
  cycles, with a clear artefact at the end of each.
- **Ramadan, Eid, Christmas, Easter** move the school calendar. A per-school
  `TermCalendar` handles this; a national template does not.

## 8. Language

The Federal Government's policy is that **English is the medium of
instruction** at secondary level; the Nigerian language is studied as a
subject (`NLG`). Pidgin is a lingua franca, not an instruction medium. Do not
build a "Pidgin tutor mode" and call it policy-compliant. You can use warm
Nigerian English in the interface, and code-switch for a hint if the mentor
allows it, but the lesson text and the exam preparation stay in English. [1]

Reading level still matters: many students are reading two to three years
below their class level in English. The adaptive engine's reading contract
(CEFR A2–B2, 95–98% vocabulary coverage, short sentences) is what makes the
Tutor usable without watering down the subject.

## 9. Procurement: who actually says yes

| School type | Who decides | What they need | Sales cycle |
|---|---|---|---|
| Private (single campus) | Proprietor / principal | A term pilot, a parent-facing artefact, a price per class | 2–6 weeks |
| Private group | Group academic director | Consistency across campuses, reporting, a DPA | 1–2 terms |
| Public (state) | State Ministry of Education / SUBEB | Alignment to the state scheme, teacher training, procurement | 3–12 months |
| Federal | Federal Ministry of Education / UBEC | National alignment, safeguarding, data residency | 6–18 months |
| Faith-based | Education secretary / board | Safeguarding, values fit, parent consent | 1–2 terms |

The first pilot should be a **single private school with 1–2 classes**, not a
state. The decision-maker is in the room, the scheme is on paper, and the
parent body is reachable on WhatsApp. The public sector is a later, slower
channel; it is not the wedge.

Pricing follows from this: **per class per year**, invoiced to the school,
never per student per term. At ₦25,000 per class per year and 40 students, the
per-student cost is ₦625 a year — about 0.2% of a mid-market school's fees.
That is a number a proprietor can approve without a board meeting. [6]

## 10. What to verify with each school before the pilot

- [ ] Which exam board(s): WAEC, NECO, NABTEB, internal?
- [ ] The school's term dates and the actual number of teaching weeks.
- [ ] The CA weighting and the components (tests, projects, homework).
- [ ] The scheme of work for the pilot subject and class, week by week.
- [ ] The class list, with first names and age bands only.
- [ ] Who is the safeguarding lead, and what is the crisis number?
- [ ] Who signs the DPA, and who is the data-protection contact?
- [ ] Is the school a controller or has it joined a group policy?
- [ ] What device do the students actually have, and is there a shared-phone
      policy?
- [ ] Which teacher is the club mentor, and what is their TRCN number?

## 11. The implications for Clubes

1. **Map to the code, not the topic name.** `MTH` is the same code at JSS and
   SS; stitch the records. `TRD-*` is six trades, not one.
2. **The term calendar is per school.** Derive revision and exam weeks; never
   hardcode a 13-week template.
3. **The CA weight is per school.** WAEC 30/70 is a default, NECO is null,
   internal is school-set.
4. **The scheme is the teacher's document.** Import it; do not replace it.
5. **The artefact is the unit.** A six-week cycle with one named artefact fits
   the term, the exam calendar and the parent's attention.
6. **The teacher's time is the budget.** Every screen must save a minute or
   earn one.
7. **The school is the buyer; the parent is the veto.** Price per class per
   year; invoice the school; give the parent a free view of the Logbook.
8. **English is the medium; Nigerian English is the voice.** No Pidgin tutor
   mode; warm, plain English in the UI.
9. **SS3 is a revision year.** Stop new content at the mock week; switch to
   past questions and spaced review.
10. **Pilot private, then public.** One school, two classes, one term, one
    signed artefact per student.

## Sources

1. Federal Ministry of Education, National Policy on Education (2013) —
   https://education.gov.ng/
2. NERDC — https://nerdc.gov.ng/
3. NERDC, revised Basic and Senior Secondary Education curriculum (notice
   signed 8 September 2025) — https://nerdc.gov.ng/
4. WAEC Nigeria — https://www.waecnigeria.org/
5. NECO — https://www.neco.gov.ng/
6. Nigeria market fact base, R2-03 — `research/r2-03-nigeria-market-2026.md`
   (teacher pay, school fees, device and data costs, with primary links)
7. TRCN — https://trcn.gov.ng/
8. UBEC — https://ubec.gov.ng/
9. UNICEF Nigeria, education — https://www.unicef.org/nigeria/education
10. World Bank, Nigeria education — https://www.worldbank.org/en/country/nigeria
11. NABTEB — https://nabteb.gov.ng/
12. NBS, Nigeria education statistics — https://www.nigerianstat.gov.ng/

## The one-line brief

**Teach the week the teacher is teaching, in the code the school already uses,
on the calendar the school actually runs — and put the finished work in a
record the parent can hold.**
