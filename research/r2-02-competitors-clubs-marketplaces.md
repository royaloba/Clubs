# R2-02 — Clubs, cohorts and marketplaces: what the world built, what it costs, and what broke

**Status:** research complete · **Prices checked:** 22 October 2026 · **FX:** ~₦1,550/USD (October 2026, per [Smartious](https://smartioushomeschool.com/online-school/nigeria))

**Method.** Prices were read off vendor pricing or help pages on that date, except where a third party is named in the row. Where a company discloses no number (take rate, churn, fill rate) I say so and cite the closest credible estimate. Reddit and Skool threads evidence *what users experience*, never a statistic.

---

## 1. The global map

Two different businesses get called "mentor platforms," and conflating them is the category's most common mistake.

**Type A — discovery marketplaces.** The platform owns demand: it buys ads, ranks mentors, handles payment, absorbs refunds and trust-and-safety cost, and charges 25–33%. Outschool, Wyzant, Preply, Superprof.

**Type B — audience monetisers.** The mentor already has the audience; the platform is plumbing — a booking page, a checkout, a video link. It charges 0–16% because it did no acquisition. Topmate, Nas.io, Circle, Mighty, Skool, Kajabi. MentorCruise sits between them: it does discovery, but prices by marking *up* the mentor's rate rather than cutting into it.

### Table 1 — 1:1 and small-group mentor marketplaces

| Platform | Model | Take rate / fee | Discovery owned by | Payout rail |
|---|---|---|---|---|
| **Outschool** | Parent pays per class or membership | 30% teacher fee ([source](https://support.outschool.com/en/articles/2382129-teacher-earnings-and-payments-policy)) | Platform | PayPal only |
| **Preply** | Per-hour, trial lesson first | 100% of trial; then 33% falling to 18% by hours taught ([source](https://help.preply.com/en/articles/4171383-preply-commission-model)) | Platform | Preply Balance |
| **Wyzant** | Per-hour, tutor sets rate | Flat 25% ([source](https://support.wyzant.com/tutors/tutor-payments/tutor-payment-policies)) | Platform | ACH / check |
| **Superprof** | Per-hour, paid off-platform | $49/mo "Student Pass" charged to the *student*, not a commission ([source](https://www.superprof.com/blog/charges-payments-superprof/)) | Platform (SEO) | Off-platform |
| **MentorCruise** | Monthly subscription | 16.6% global average, applied as ~20% markup; $20 minimum fee makes a $50 plan effectively 28% ([source](https://help.mentorcruise.com/article/61-what-fees-does-mentorcruise-take)) | Platform | Stripe → Borderless |
| **ADPList** | Free 1:1; some paid | Free to start; paid sessions optional ([source](https://adplist.org/ai)) | Platform + community | Varies |
| **Topmate** | Booking page | 10% via own link; 20% for marketplace-sourced buyers ([source](https://topmate.io/pricing)) | Mentor | Razorpay/Stripe |

### Table 2 — Community and cohort infrastructure

| Platform | Entry price (Oct 2026) | Transaction fee |
|---|---|---|
| **Nas.io** | Pro $20.75/mo annual; Platinum $66.58/mo ([source](https://nas.io/pricing)) | 0% |
| **Circle** | Professional $89/mo; Business $199/mo ([source](https://circle.so/pricing)) | 0% |
| **Mighty Networks** | Launch $79/mo; Scale $179; Growth $354 ([source](https://www.mightynetworks.com/pricing)) | 2% / 1% / 0.5% |
| **Skool** | Hobby $9/mo; Pro $99/mo ([source](https://www.skool.com/pricing)) | 10% + $0.30 (Hobby); 2.9–3.9% + $0.30 (Pro) ([source](https://help.skool.com/article/86-subscriptions-faq)) |
| **Discord** | Free; Server Subscriptions $2.99–$199.99 ([source](https://discord.com/blog/server-and-creator-subscriptions)) | 10% |
| **Teachable** | Starter $39/mo ([source](https://teachable.com/pricing)) | 7.5% Starter, 0% above |
| **Thinkific** | Start $109/mo; Grow $219; Expand $499 ($82/$164/$374 annual) ([source](https://www.thinkific.com/pricing/)) | 0% with TCommerce; 2.9% processing |
| **Podia** | Mover $42/mo annual ([source](https://www.podia.com/pricing)) | 5% on Mover |
| **Kajabi** | Basic $179/mo; Growth $249/mo ([source](https://app.kajabi.com/own-your-future)) | 0% |
| **ClassDojo** | Free for teachers; Plus ~$7.99/mo, Scholar $99.99/yr ([source](https://www.classdojo.com/plus/)) | n/a |

The community-software layer is cheap and commoditised: Circle, Skool, Mighty and Discord sell the same primitive — feed, chat, paywall — for $9 to $354 a month. Nobody has a moat there. The moat is either demand (Outschool) or the mentor's own reputation (Topmate, Nas.io).

Every one of these products treats the *group chat* as the product. None treats the *scheduled, staffed, small-group session* as the product with the chat as its residue. That distinction is where §3 gets brutal.

---

## 2. Unit economics: what the take rate actually buys

### Take rates cluster at 25–33% for discovery, 0–16% for plumbing

Digital marketplaces with real two-sided acquisition land near 30%; physical/ops-heavy ones at 15–20% ([TechCrunch, 2021](https://techcrunch.com/2021/11/17/4-strategies-for-setting-marketplace-take-rates)). Outschool's 30%, Wyzant's 25% and Preply's opening 33% sit inside that band.

Preply's slide from 33% to 18% is a liquidity subsidy, not generosity. A new tutor costs money to acquire and to fill; once a tutor has repeat students, Preply's marginal cost collapses and it hands the rate back. **The tutor who is just starting pays the most.** That is backwards for a supply-constrained market and the most copyable mistake in the category.

MentorCruise is smarter than it looks: quoting $120 and paying the mentor $100 means the mentor never experiences a "cut." But the $20 minimum fee makes a $50 plan 28% — the small mentor subsidises the large one. Scale: 2,000+ mentors, 50,000+ mentees, ~$10M paid, fewer than 5% of applicants accepted ([mentor page](https://mentorcruise.com/mentor/)).

### Liquidity is the only number that matters, and almost nobody publishes it

- **Outschool:** 1.5M+ learners, 140,000+ classes, $488M+ paid to teachers, average class size 4:1 ([about](https://outschool.com/about)). That 4:1 is the tell — the modal class is not a cohort, it is four bookings.
- **ADPList:** 32K+ mentors, 300K+ members, 140+ countries ([about](https://adplist.org/about-us)); sessions completed in 160+ countries in the last 12 months ([facts](https://adplist.org/ai)). Free, ~$2.3M raised ([CB Insights](https://www.cbinsights.com/company/adplist/financials)). Strong evidence that *free mentorship supply is abundant*, weak evidence that it is a business.
- **Preply, Wyzant, Superprof, Skool, Circle, Nas.io:** publish no tutor counts, fill rates or member churn.

**"We have 32,000 mentors" is not liquidity.** Liquidity is the probability a given slot fills. None of these companies disclose it.

### Fill rates and cohort size

The best cohort-size evidence comes from a course platform, not a marketplace: scheduled courses with **11–25 students average 65.2% completion**, versus 51.5% for groups of 1–10 and 51.3% for groups over 100 ([Ruzuku, 2026](https://www.ruzuku.com/learn/articles/course-completion-rates)). The vendor has an interest in the finding, but the shape matches the peer-effects literature. For contrast, MOOC completion has a median of 12.6% across 129 courses ([Reich & Ruipérez-Valiente, 2019](https://files.eric.ed.gov/fulltext/EJ1067937.pdf)) — the number parents compare you to after they have already abandoned one.

### Churn

Paid community benchmarks run **4–9% monthly churn**, with curated communities above $200/month at 2–3% ([The Skool Files, Sept 2026](https://www.skoolfiles.com/blog/average-skool-churn-rate)). At 7%/month the average member stays 14 months. Skool publishes no benchmark, and any single Skool-wide figure is a guess ([Skoolgrades](https://www.skoolgrades.com/published/skool-churn-rate)).

### Refunds and no-shows: Outschool wrote the best liability regime in the sector

Outschool's rules encode years of operational scar tissue ([cancellation policy](https://support.outschool.com/en/articles/4626920-class-cancellation-policy-and-refund-eligibility-guidelines)):

- Teacher cancels before first meeting → full refund.
- Teacher misses a one-time class → full refund or reschedule.
- Teacher shortens a section → prorated refund.
- **Learner misses a class → no refund.**
- **Learner misses 3 consecutive meetings without communicating → forfeits the fee and may be withdrawn.**
- Learner absent 10 minutes after start → teacher may cancel; still a missed meeting, still no refund.
- Parents requesting "an excessive number of refunds" may be disqualified from future refunds.

This is the correct shape: the risk sits with the party who failed to show, and the platform reserves the right to fire a bad customer.

### Trust and safety is a fixed cost, not a variable one

Outschool requires **annual background checks**, identity verification, and mandatory-reporter status for every educator ([teacher policies](https://outschool.com/policy/teachers)) and runs a standing Trust & Safety function ([outschool.com/trust](https://outschool.com/trust)). That is what the 30% buys, and it is a cost Clubes cannot and should not replicate. A school-licensed product inherits the school's existing safeguarding apparatus instead — the largest structural cost advantage available to Clubes, and it should be stated in the pitch.

---

## 3. The club mechanic: why small groups retain, and the four ways they die

### Why they work

- Peer instruction: **g = +0.92** across 43 experimental studies, largest in science and among secondary students ([Pedagogies, 2024](https://www.tandfonline.com/doi/full/10.1080/1554480X.2023.2246447)).
- Tracked tutorial groups: low- and medium-ability students gained **0.19 SD** and dropout fell **12 points** ([Booij, Leuven & Oosterbeek, *RES*, 2017](https://docs.iza.org/dp8769.pdf)).
- Pairing students matched individual treatment — **peer effects doubled the benefit per unit of equipment** — and weak students paired with strong ones gained most ([Fafchamps & Mo, *Experimental Economics*, 2018](https://www.cambridge.org/core/journals/experimental-economics/article/abs/peer-effects-in-computer-assisted-learning-evidence-from-a-randomized-experiment/A941DD955FA4F93A9DC7E854AA54A0F5)).
- One-to-one tutoring pools at **0.37 SD** ([ERIC](https://files.eric.ed.gov/fulltext/ED671405.pdf)) — less than the peer effect, a corrective to the assumption that the mentor is the active ingredient.

**The group is not a cost-reduction trick.** A well-composed group of 11–25 is *pedagogically superior* to 1:1 for the median student, and cheaper. That is the whole commercial case for a club over a tutor.

### Where they break

**1. Scheduling and no-shows.** Outschool's refund policy exists because rescheduling is the dominant failure mode — teacher moves a date, parent cannot attend, refund. Its "3 consecutive misses = forfeit" rule is the minimum viable policy, and in February 2023 Outschool stopped *automatically* enforcing it ([r/Outschool](https://www.reddit.com/r/Outschool/comments/14pq1y5/ghost_student)), retreating to discretion because automation was too blunt.

**2. Mentor burnout and saturation.** The 30% cut is the most-cited teacher complaint, alongside saturation: "the platform has become much more saturated with teachers in the last couple of years" ([FinMasters](https://finmasters.com/teaching-music-on-outschool)). MentorCruise's own data suggests a sustainable load of **2–3 mentees at ~30 minutes each per week** ([mentor page](https://mentorcruise.com/mentor/)). A club of 20 is 10× that. Design around this number, do not wish it away.

**3. Dead group chats.** The 90-9-1 rule — 90% lurk, 9% contribute a little, 1% do most of the work ([NN/g](https://www.nngroup.com/articles/participation-inequality/)) — is confirmed in paid communities: across 20 Skool communities and 6,493 members in July 2026, the **median community had 27.4% of members participate at all over 90 days**, middle half 15.3%–34.4% ([Skoolgrades](https://www.skoolgrades.com/published/skool-community-benchmarks)).

Read that again. In a *paid* community, where everyone chose to be there and pays monthly, **roughly three in four members say nothing for three months.** A free school club will do worse. Any product whose retention depends on students posting is built on a behaviour that does not occur. The design instruction follows: **do not measure or reward posting; measure attendance and artefact completion.**

**4. The cohort-platform critique.** Veletsianos and Houlden found the model's claims outrun its evidence, particularly around completion and the labour hidden inside "community" ([ERIC EJ1433501](https://eric.ed.gov/?id=EJ1433501)). That labour is the mentor's, it is unpaid, and it is what burns out first.

---

## 4. Nigeria and Africa: what is actually being paid, in naira

### Table 3 — Nigerian and African price points, October 2026

| Product | Price | Unit | Source |
|---|---|---|---|
| **uLesson** | ₦12,000 / ₦25,000 / ₦40,000 / ₦50,000 | 3 mo / 12 mo / 2 yr / 3 yr | [ulesson.com](https://ulesson.com/subscription) |
| **AltSchool** nano-diploma / full diploma | ₦45,000 (~$30) / ~$290 | 4–8 weeks / 6–12 months | [BusinessDay](https://businessday.ng/bd-weekender/article/altschool-africa-launches-nano-diploma-to-expand-flexible-learning/) |
| **Utiva** Data Analytics / Data Science | $150 / $250 | 3 mo / 6 mo | [utiva.io](https://utiva.io) |
| **Zuri Team** Tech PM / Job Insider | ₦25,500 / ₦42,500 | course | [products.zuri.team](https://products.zuri.team/courses) |
| **Miva Open University** | $635–$845 | session | [miva.edu.ng](http://miva.edu.ng/) |
| **Klas** | Free plan + 5% booking fee | booking | [tryklas.com](https://www.tryklas.com/pricing) |
| **Domestika Plus** | $164.50 first year, renews $329; $33.90 monthly | year / month | [domestika.org](https://www.domestika.org/en/plus) |
| **Private tutor (Lagos)** | ₦2,000–₦5,000/hr typical; ₦10,000+ specialists | hour | [UpSkillsTutor](https://upskillstutor.com.ng/tutors/lagos/) |
| **Home-tutoring agency floor** | "usually above ₦30,000 per month" | month | [Educere](https://educere.com.ng/private-tutor) |
| **TeachConnect** | Tutor keeps 100%; 15% service fee added on top | lesson | [teachconnect.ng](https://teachconnect.ng/for-parents) |
| **School extracurricular** | ₦15,000/term (₦20,000–₦100,000 range) | term | [Life Veneration](https://lvhs.ng/fees), [SchoolRegistry](https://schoolregistry.ng/blog/school-fees-nigeria-2026-hidden-costs) |
| **School extra lessons / music** | ₦30,000 / ₦25,000 per term | term | [Life Veneration](https://lvhs.ng/fees) |
| **School software (edunile)** | ₦29,000/mo · ₦100,000/term · ₦255,000/yr for ≤150 students | school | [edunile.ng](https://edunile.ng/pricing) |
| **School software (Skunect)** | ₦300,000/yr for ≤300 students | school | [skunect.com](https://skunect.com/) |
| **School software (EduCue)** | ₦59,900–₦199,900/term | school | [educue.ng](https://educue.ng/) |
| **Online international school** | from $423/mo (~₦656,000) | month | [Smartious](https://smartioushomeschool.com/online-school/nigeria) |
| **STEMulus** 1:1 coding | ₦115,000/mo | month | [stemuluskidstech.com](https://stemuluskidstech.com/coding-classes-for-kids-nigeria) |

### What this table actually says

**Parents already pay for clubs — at ₦15,000–₦30,000 a term.** The extracurricular line and the "extra lessons" line are the two budget lines Clubes competes against, and they are small. ₦30,000 a term × 3 = ₦90,000 a year per subject. A parent already paying that will not pay another ₦25,000 for a chat.

**The tutor market is cheaper than the agency market.** Tutors advertise ₦2,000–₦5,000/hr, but Educere will not place below ₦30,000/month; the gap is coordination cost. TeachConnect's model — tutor keeps 100%, parent pays 15% on top — is worth copying directly: it removes the mentor's perception of being taxed.

**School software is priced per school, per term, and it is not cheap.** edunile charges ₦100,000 a term for 150 students; Skunect ₦300,000 a year for 300. Against that, Clubes at ₦25,000 per class per year is roughly **one-quarter of one term** of a school management system. That should be a deliberate wedge, and the deck should say so: Clubes is priced below the software the bursar already resents, because the buyer is the proprietor and the value is the club, not the admin.

**uLesson is the cheapest credible benchmark** at ₦25,000/year for a whole curriculum. A parent comparing the two will find Clubes dearer per subject. The counter is not price — it is the logbook and the teacher's mark, which uLesson structurally cannot produce.

**Edukoya is the cautionary tale.** It shut down in February 2025 despite a $3.5M pre-seed ([BusinessDay](https://businessday.ng/technology/article/startup-shuts-down-despite-raising-3-5-million/)). Consumer-subscription edtech in Nigeria has repeatedly failed to convert free users to paid at a price that covers CAC. That is the strongest argument for selling to schools, where one sale covers 300 students.

**Two names in the brief could not be verified.** No live public pricing page could be found for **Wasel** or **Eduketa** in October 2026 — not proof they are dead, but proof they are not competing for the same buyer with a public price. **STEMD** appears to correspond to STEM METS (Lagos, ages 3–13, camps and private tutoring, [stemmets.com](https://www.stemmets.com/)), whose pricing is gated behind a booking flow. The Lagos STEM-club segment is real but small and mostly donor- or camp-funded: the STEM Education for Children Foundation launched its first club in January 2026 with 14 children and reports 100% completion across a 50-child cohort ([impact](https://stemachildinitiative.org/impact)) — credible because the cohort was 14 and the programme 8 weeks. **Teesas** runs after-school maths and science tutoring plus JAMB/WAEC/IGCSE prep in Lagos ([teesas.com](https://teesas.com/)) and is the closest analogue to a Clubes club; worth a founder call.

---

## 5. The synthesis

Five things are true at once, and they point one way.

1. **The take rate is not the lever; demand is.** Outschool charges 30% because it owns the parent's search. Clubes does not need search — the school has the roster.
2. **Peer effects beat tutoring effects.** A group of 11–25 wins on cost and, for the median student, on learning.
3. **Silence is normal.** 27.4% median participation over 90 days in *paid* communities. Design for attendance and artefacts.
4. **Mentor load is the binding constraint.** 2–3 mentees at 30 min/week is sustainable; a 20-student club is not.
5. **Parents pay ₦15,000–₦30,000 a term for a club; schools pay ₦100,000–₦300,000 a year for software.** The school is the payer, the parent the veto.

So build **a school-licensed club operating system with a staffed roster**, not a marketplace. That deletes acquisition cost, vetting cost, liquidity cold-start, and the PayPal payout problem (Outschool pays by PayPal only — effectively unavailable to Nigerian teachers) in one move.

---

## What Clubes should build because of this

**1. A staffed roster, not an open marketplace.** No public "become a mentor" signup — supply is teachers the school already employs, invited by the proprietor. This deletes the cold-start problem that kills marketplaces and turns vetting into HR, not trust-and-safety.

**2. TRCN number as the trust badge.** Outschool buys background checks because it has no other signal; Nigeria has one. Show the TRCN number and the school's confirmation on every club card — cheaper than a check and more meaningful than a "verified" tick.

**3. Naira bank payouts via Paystack or Flutterwave.** Not PayPal, not a wallet: a transfer to the teacher's own account, visible in-app, with term earnings broken down by club. Outschool's PayPal-only rail is the clearest failure not to import.

**4. A hard class-size band of 12–20, with a merge rule.** Completion peaks at 11–25 and the group is the active ingredient. Below 12, merge two clubs; above 20, split. Show the band on the create screen so a club is never accidentally 4:1.

**5. A named deliverable per cycle, not a chat.** Every cycle produces one artefact — a model, a coded game, a marked essay — that lands in the Logbook. The chat coordinates the work; it is not what the parent buys.

**6. A ten-second register, and a parent SMS on absence.** Outschool's refund regime rests on attendance being the disputed fact; make it undeniable. Teacher taps a name, parent gets a message in 60 seconds.

**7. A "quiet members" list for the mentor.** With ~73% of paying members silent for 90 days, the teacher needs a screen showing who has not spoken or submitted in 7 days, with one tap to nudge.

**8. Outschool's no-show policy, with a re-entry path.** Three consecutive misses forfeits the place, the place goes to a waiting student, and the original student can rejoin next cycle. The forfeit protects the mentor; the re-entry protects the child.

**9. A cap of two clubs per teacher per term, plus a named substitute.** Sustainable load is 2–3 mentees at 30 minutes a week; a club is heavier. Cap it, publish it, and keep one substitute per department so illness does not trigger a refund.

**10. A termly catalogue scoped to one school.** Discovery is not global search — it is a page inside the school's app listing that school's clubs: teacher's face, artefact, day, remaining places. It costs nothing to acquire.

**11. A school-level credit ledger, not per-transaction refunds.** At ₦25,000/class/year a refund is not worth the processor fee. Credit the school's account and let the proprietor apply it next term — how Nigerian schools already settle.

**12. The AI mark stays a draft until the teacher confirms it.** Every marketplace above monetises access; none can monetise verified learning, because none can see the exercise book.
