# R2-09 · Monetization and payments

**Scope.** What Nigerian families and schools will pay, what the rails cost, what Google Play takes, how the paywall should behave, and three models for the first three years. Research cut-off: 22 October 2026.

**FX.** US$1 = ₦1,330, the midpoint of two market feeds on 23 October 2026 (₦1,324.60 [38]; ₦1,332.10 [39]). Naira prices are quoted as published; USD comparables are converted at this rate. A 15% naira move changes every converted figure by 15%, not the conclusions.

**The answer.**

1. The school *price point* is the problem. ₦25,000/class/year is ₦556/student/year at 45 students — 2.2% of uLesson: too cheap to signal value, too small to fund a field visit.
2. Keep ₦25,000 as the entry price; add a ₦60,000/class School tier with marking, parent reports and onboarding. Blended ₦40,000 is the base case.
3. Parent subscription: ₦14,900/year (₦1,900/month), below uLesson and inside the streaming band. Annual-first, installments, never a child at checkout.
4. Mentor clubs: 80/20 to the mentor, weekly payout, no trial commission — cheaper than Outschool (30%), Preply (33%) and Wyzant (25% + 9%).
5. Android is a companion app. School and club payments are real-world services settled outside Play; the parent subscription is the only exposed line, where Play's 15% costs ₦1,911.50/subscriber/year more than Paystack.

---

## 1. What Nigerian households already pay

| Product | Published price | Monthly equivalent | % of ₦70,000 minimum wage |
|---|---|---|---|
| uLesson | ₦25,000/year (list ₦50,000, 50% off) [1] | ₦2,083 | 3.0% |
| Spotify Individual | ₦1,600/month [2] | ₦1,600 | 2.3% |
| Spotify Family (6 accounts) | ₦2,500/month [2] | ₦2,500 | 3.6% |
| Netflix Mobile / Basic / Standard / Premium | ₦2,200 / 3,500 / 5,500 / 7,000 per month (Jul 2024) [3] | ₦2,200–7,000 | 3.1–10.0% |
| YouTube Premium | ₦1,700/month (Apr 2025, up from ₦1,100) [4] | ₦1,700 | 2.4% |
| Mid-range private school | ₦200,000–600,000 per term [6] | ₦66,667–200,000 | 95–286% |

The minimum wage is ₦70,000/month (July 2024) [7]. A one-wage household can afford one streaming subscription, not three. uLesson prices at ₦2,083/month and still advertises installments [1] — even ₦25,000/year is a cash-flow decision.

Streaming anchors cluster at ₦1,600–₦2,500/month, the band a parent recognises as "a subscription". ₦1,900/month sits inside it; ₦2,500 collides with Spotify Family *and* Paystack's fee cliff (§4).

School fees are 24–72× any app subscription; a ₦25,000/class licence is 0.03–0.09% of a mid-range school's annual fee per student. The barrier is the head teacher's time and the fear of a parent grievance, not affordability. Techpoint's estimate that Africans work 3 hours to 4 days for Netflix [5] is the frame: entertainment is already a stretch; education must be sold as a school decision.

## 2. Comparable prices, in naira

| Product | USD price | ₦/month | ₦/year | Note |
|---|---|---|---|---|
| Brilliant | $20/mo; $40/mo family | 26,600 / 53,200 | 319,200 / 638,400 | 6 seats on family [19] |
| Khanmigo | $4/mo; $44/yr | 5,320 | 58,520 | up to 10 children, US-only [20] |
| Synthesis | $119/yr family; $300/yr list | 13,192 | 158,270 / 399,000 | up to 7 children [21] |
| Teachable | $39–189/mo | 51,870–251,370 | 622,440–3,017,240 | creator platform [14] |
| Skool | $9/mo + 10%; $99/mo + 2.9% | 11,970 / 131,670 | — | community [17] |
| Circle | $89–419/mo + 2–0.5% | 118,370–557,270 | — | community [18] |
| Preply tutor | $23–27/hr average; $55–100/hr top | — | — | per hour [11] |
| Outschool | 30% take | — | — | per class [8][9] |

Global consumer education runs ₦58,000–₦400,000/year. Khanmigo at $44/year (₦58,520) is the closest analogue and still 2.3× uLesson; Synthesis at $119/year (₦158,270) is 6.3×. That is the arbitrage: a NERDC-grounded tutor at ₦14,900–₦19,900/year is the cheapest credible AI tutor in the market, at ~97% contribution because AI costs ₦54/student/year.

## 3. Marketplace take rates and mentor resentment

| Platform | Headline take | Mentor keeps | What the take actually buys |
|---|---|---|---|
| Outschool | 30% [8][9] | 70% | Demand, payments, class tools |
| Preply | 100% on trial, then 33% falling to 18% [10] | 0–82% | Demand; take falls with hours taught |
| Wyzant | 25% + 9% student fee [12] | 75% | Demand; student pays the 9% |
| Udemy | 63% marketplace; 3% on own coupon [13] | 37% / 97% | Demand on marketplace; almost nothing on own traffic |
| Topmate | 10% profile; 20% marketplace [15] | 90% / 80% | Creator-led |
| Skool | 10% + $9/mo; 2.9% + $99/mo [17] | 90% / 97.1% | Software fee carries the model |
| Circle | 2% + $89/mo; 1% + $199/mo [18] | 98–99% | Software fee carries the model |
| Teachable | 7.5% + $39/mo; 0% + $89/mo [14] | 92.5–100% | Software fee carries the model |

The headline take is not the effective take. Preply's 100% trial means the first hour is free; at 33%, a tutor grossing ₦30,000/month keeps ₦20,100. Udemy's 63% share on marketplace sales versus 3% on the instructor's own coupon shows what a marketplace sells: demand, not software.

Mentors complain less about the percentage than about surprises: on Preply's Trustpilot page, that "the commission is rather high" [37]; on Outschool's BBB page, an educator unpaid after a learner transfer and a parent billed after pausing [36]. Both are payout-timing and entitlement bugs wearing a pricing costume.

Design implication: 20% with a weekly payout, a visible net figure before publishing, and no commission on the first lesson beats 15% with a 30-day hold. The mentor's net, not the headline rate, is the product.

## 4. The rails

| | Paystack | Flutterwave |
|---|---|---|
| Local card | 1.5% + ₦100, cap ₦2,000; ₦100 waived under ₦2,500 [22] | 2% (1.4% + 0.6%) [28] |
| International card | 3.9% + ₦100 [22] | 4.8% [28] |
| Bank transfer in | 1.5% + ₦100 (same as card) [22] | 2% [28] |
| Dedicated virtual account | 1%, cap ₦300 [22] | — |
| Payout | ₦10 ≤₦5k; ₦25 ≤₦50k; ₦50 above [22][27] | ₦10 / ₦25 / ₦50 [28] |
| Settlement | within 24h [22][23] | T+1 [28] |
| Channels | card, transfer, USSD, POS, Apple/Google Pay, Visa QR, mobile money [23] | card, transfer, USSD, POS, mobile money [28] |

| Ticket | Paystack fee | Effective rate |
|---|---|---|
| ₦1,900 | ₦28.50 | 1.50% |
| ₦2,400 | ₦36.00 | 1.50% |
| ₦2,499 | ₦37.49 | 1.50% |
| ₦2,500 | ₦137.50 | 5.50% |
| ₦3,000 | ₦145.00 | 4.83% |
| ₦5,000 | ₦175.00 | 3.50% |
| ₦14,900 | ₦323.50 | 2.17% |
| ₦19,900 | ₦398.50 | 2.00% |
| ₦25,000 | ₦475.00 | 1.90% |
| ₦150,000 | ₦2,000 (cap) | 1.33% |
| ₦450,000 by card | ₦2,000 (cap) | 0.44% |
| ₦450,000 by DVA | ₦300 (cap) | 0.07% |

**The cliff at ₦2,500 is real.** ₦2,400/month pays ₦36; ₦2,500 pays ₦137.50. Price monthly at ₦1,900 or ₦2,400, never ₦2,500–₦4,999 unless the ticket is one-off.

**School invoices should never touch a card.** A DVA costs 1% capped at ₦300: a ₦450,000 invoice costs ₦300 instead of ₦2,000, and the reference reconciles itself.

**Success rates are not auditable.** Paystack claims "near-100%" on directly integrated banks and "the highest success rates in the market" [24]; Flutterwave publishes volume (500k+/day) but no rate [28]. Instrument by channel, issuer and amount band from day one; demote any channel below 85% completion after 3DS.

**Chargebacks.** Paystack exposes disputes, lets you reject with evidence, and issues partial/full refunds [25], but publishes no chargeback fee. Under ₦25,000, refund first: evidence costs more than the ticket.

**Subscriptions.** Paystack supports plans and recurring charges on saved authorisations [26]; failure modes are card expiry, issuer declines and insufficient funds. No recurring success rate is published. Annual-first with a transfer fallback and three retries over 10 days is safer than monthly card billing on ₦14,900.

**USSD and transfer are primary rails, not fallbacks.** Paystack lists USSD, transfer, bank account, POS, mobile money and wallets alongside cards [23]. Default to the parent's last successful channel.

**Refunds and FX.** International cards settle in Naira by default (or USD on request) at 3.9% + ₦100 [22]. Price diaspora parents in USD (e.g. $19/year) and absorb the fee; do not surcharge. Publish the refund SLA you can meet; the 7-day "nothing posted" rule is right.

## 5. Google Play in 2026

| Transaction | Nigeria today | 2026 regime (EEA/UK/US/AU/JP) |
|---|---|---|
| Auto-renewing subscription | 15% [30] | 10% + 5% billing fee on first $1M; 20% + 5% after [30] |
| Other digital goods | 15% on first $1M, 30% after [30] | 20% + 5% / 25% + 5% [30] |
| External web link | Not available in Nigeria | 20% (15% in Games Level Up / Apps Experience) [30] |

The 2026 regime does not apply to Nigeria: rollout is 30 June 2026 for EEA/UK/US and 30 September 2026 for Australia/Japan [30]. Nigeria stays on 15% for subscriptions.

The 1:1 exemption is narrow but useful: a paid 1:1 service between two individuals, not recorded or replayable, needs no Play billing; education and hobby classes are the named example [29]. A live 1:1 mentor lesson qualifies; a group club, recording or subscription does not.

The parent subscription is the exposed line. At ₦14,900, Play's 15% is ₦2,235 versus Paystack's ₦323.50 — ₦1,911.50 more per subscriber per year. To net ₦14,900, the in-app price must be ₦17,529; at 1,500 subscribers the gap is ₦2.87m/year.

The US court order allowing alternative billing and external links applies to US developers while it remains in effect [31], not to Nigeria. Do not build on it.

**Decision:** keep Android free; sell school licences and mentor clubs as real-world services outside the app; make the parent subscription web-first. If Play requires billing, ship it at ₦17,529 in-app, keep ₦14,900 on the website, and do not link out from inside the app.

## 6. Paywall UX and dark patterns

| Evidence | Number | Design rule |
|---|---|---|
| Median paywall conversion, 30 days | US 2.75%; Europe 1.38%; MEA top 10% 3.30% [34] | Model 2–3%, not 10% |
| Median trial-to-paid | US 26.2%; MEA 15.1% [34] | A 14-day trial is a ~15% conversion event, not a growth hack |
| Onboarding vs later paywall | 0.85% vs 0.23% [34] | Show the offer at the moment of intent (join club), not at install |
| First purchase timing | 93% on install day [34] | The first session must reach a real artefact |
| Hard paywall | +48% trials, −33% direct purchases; better in 57% of apps; 11% use one [34] | Do not hard-gate a child before the first lesson |
| Plan display | 62% show two plans; 67% pre-select annual; 68% say "cancel anytime"; 83% put trial on CTA [34] | Two plans, annual default, plain cancellation |
| Annual churn | ~30% cancel in month one; cheap annual retains up to 36% after a year vs 6.7% for high-priced monthly [35] | Annual-first, but only with a real refund |

The current paywall does one thing right: the child never sees a checkout; "Ask a parent to pay" is the default. The gap is one plan, no renewal date, no visible cancellation path.

The offer matters more than the design: 62% of localization tests, 60% of trial tests and 59% of plan-duration tests raised LTV [34]. Test price and plan mix before layout.

Ban by name: false urgency ("only 2 seats left" when there are 40), fees revealed at the last step, confirmshaming ("Are you sure you want your child to fall behind?"), pre-checked add-ons, cancellation by email. The FTC's 2022 report documents these as a system [32]; its negative-option rulemaking is the US attempt to make cancellation as easy as sign-up [33].

The Outschool BBB complaint is the cautionary tale: a parent paused a membership and was still billed, because a pause did not stop charges for enrollments [36]. In a child-facing product that story does more damage than a 5% price rise. Pause must stop future charges; cancel must be one tap; the receipt must show the next charge date.

Two-sided paywall: the child sees what they get; the parent sees the price, renewal date and cancellation path. Same screen, two reading paths.

## 7. Three models

**Assumptions.** 45 students per class (the app's own assumption). School price: ₦25,000 (conservative), ₦40,000 blended (base), ₦50,000 blended (aggressive). Parent ARPU: ₦14,900 (conservative, base), ₦19,900 (aggressive). Club GMV: ₦15,000/seat/year (3 × ₦5,000) for conservative and base, ₦18,000 (3 × ₦6,000) for aggressive; 20% take. AI: ₦17.98/student/term × 3 = ₦53.94, rounded to ₦54. Fees: DVA ₦300/school; parents 2.17% at ₦14,900 and 2.00% at ₦19,900; clubs ₦175 per ₦5,000 term payment, ₦190 per ₦6,000. Opex is illustrative: 2 people × ₦400k/month; 5 × ₦500k; 12 × ₦600k.

**Maths.** School revenue = schools × classes × price. Parent revenue = subscribers × ARPU. Club revenue = seats × GMV × 20%. Contribution = revenue − AI − payment fees − mentor payouts. Opex is shown separately because it is the assumption most likely to be wrong.

| Line | Conservative | Base | Aggressive |
|---|---|---|---|
| Schools | 25 | 100 | 350 |
| Classes per school | 6 | 8 | 10 |
| Blended ₦ per class | 25,000 | 40,000 | 50,000 |
| School revenue | ₦3.75m | ₦32.00m | ₦175.00m |
| Parent subscribers | 300 | 1,500 | 6,000 |
| Parent ARPU | ₦14,900 | ₦14,900 | ₦19,900 |
| Parent revenue | ₦4.47m | ₦22.35m | ₦119.40m |
| Club seats | 200 | 1,000 | 4,000 |
| Club GMV per seat | ₦15,000 | ₦15,000 | ₦18,000 |
| Club revenue (20%) | ₦0.60m | ₦3.00m | ₦14.40m |
| **Total revenue** | **₦8.82m** | **₦57.35m** | **₦308.80m** |
| Students reached | 7,050 | 37,500 | 163,500 |
| AI cost | ₦0.38m | ₦2.03m | ₦8.83m |
| Payment fees | ₦0.21m | ₦1.04m | ₦4.78m |
| Mentor payouts | ₦2.40m | ₦12.00m | ₦57.60m |
| **Contribution** | **₦5.83m** | **₦42.28m** | **₦237.60m** |
| Contribution margin | 66% | 74% | 77% |
| Illustrative opex | ₦9.60m | ₦30.00m | ₦86.40m |
| **After opex** | **(₦3.77m)** | **₦12.28m** | **₦151.20m** |

Three things follow. AI is not the margin problem: ₦54/student/year is 3–4% of revenue, under 1% optimized. Mentor payouts are the largest cost line (27% of conservative revenue, 21% of base, 19% of aggressive) and are pass-through, not a cost to squeeze. The conservative case loses money at 25 schools; on a two-person cost base, break-even is roughly 35 schools or 700 parent subscribers.

Base is ₦57.35m revenue and ₦12.28m after illustrative opex — 21% before sales CAC. At a planning assumption of ₦100k CAC/school, 100 schools cost ₦10m and base profit falls to ~₦2.3m. The constraint is distribution, not gross margin.

The parent subscription is the swing factor: 39% of base revenue at 1,500 subscribers; 51% of conservative revenue at 300 but only ₦4.47m. It is the highest-margin line (~97.5% contribution after AI and fees) and the easiest to test.

| Sensitivity | Effect on base contribution |
|---|---|
| AI unoptimized ₦54 → optimized ₦9.90 | +₦1.65m |
| Naira −15% (to ₦1,530/$) | AI +₦0.30m; all USD-linked costs +15% |
| Parent conversion 1% → 2% on 75,000 paywall views | +750 subscribers → +₦10.9m |
| School churn 20% → 10% | +10 schools → +₦3.2m |

## 8. Recommended pricing architecture

| Product | Buyer | Price | Billing | Rail | Rationale |
|---|---|---|---|---|---|
| Pilot | School | ₦0, one class, one term | Term | — | Removes procurement risk; 60-day decision |
| Starter | School | ₦25,000/class/year | Annual | Invoice/DVA | Published entry; ₦556/student; 2.2% of uLesson |
| School | School | ₦60,000/class/year, min 4 classes | Annual | Invoice/DVA | Marking, parent reports, onboarding; ₦1,333/student |
| Network | School group | ₦45,000/class/year, 12+ classes | Annual | Invoice | Volume; multi-campus |
| Tutor | Parent | ₦14,900/year or ₦1,900/month | Annual-first | Card/transfer/USSD | Below uLesson; inside streaming band; below fee cliff |
| Club | Parent | Mentor sets; floor ₦4,900/term; suggested ₦15,000/year | Term/annual | Card/transfer | 80% to mentor; 20% platform |
| Intern | Student | ₦9,900/year, or free while leading a club | Annual | Card | $50 = ₦66,500 is 2.7× uLesson; untenable |

The ladder is deliberate: ₦25,000 is the website number a head teacher can approve without a board meeting; ₦60,000 pays for the field visit, marking queue and parent reports; ₦45,000 is the volume price that stops a school group negotiating each campus separately.

The per-student equivalent is the sales tool: ₦556/student/year at Starter, ₦1,333 at School, against ₦25,000 for uLesson and ₦600,000–1,800,000 for a mid-range school. Put that on the pricing screen, not a feature list.

The parent price is below uLesson on purpose: uLesson is the reference for "an app that teaches my child"; Clubes is a supplement that must be an easier yes. ₦14,900 is 60% of uLesson and 78% of Spotify's annual price — a subscription, not a school fee.

The Intern tier must be repriced: US$50 is ₦66,500/year, 2.7× uLesson and 95% of a month's minimum wage. Make it free for verified student mentors who lead a club, or price it at ₦9,900.

## 9. Eight product changes

1. **Paywall: two plans, annual default, renewal date.** Annual ₦14,900 and Monthly ₦1,900; pre-select annual; show "₦1,242/month, billed ₦14,900 today, renews 12 Oct 2027"; put "Cancel anytime in the app" under the CTA. Test the offer before the layout [34].
2. **Parent pay: a link, not a checkout.** Keep "Ask a parent to pay" as the default; send the guardian a WhatsApp/SMS link with the child's name, club, price, renewal date and 7-day validity; card, transfer and USSD on one page; receipt to the parent. No auto-renew without explicit opt-in.
3. **School invoice: one invoice, one DVA, one entitlement event.** One annual invoice per school; a dedicated virtual account (1%, cap ₦300); PO/Remita references; entitle the cohort when the DVA settles, not when the invoice is raised; 7-day grace.
4. **Mentor payout: 80/20, weekly, visible net.** Mentor sets the price within a floor (₦4,900/term); the publish screen shows "Parent pays ₦15,000; platform fee ₦3,000; you receive ₦12,000; paid weekly"; hold refunds for 7 days; pay by Paystack Transfer every Friday. No trial commission.
5. **Fee-aware price points.** Monthly ₦1,900 (below the cliff), annual ₦14,900, club ₦15,000/year, school invoices by DVA. Ban one-off tickets in the ₦2,500–₦4,999 band unless bundled; the effective fee there is 3.5–5.5%.
6. **Entitlement service with offline grace.** One signed token per user, cached, valid 7 days offline; school, parent and club entitlements resolved server-side; no client-side trust; a lapse downgrades to read-only, never deletes the logbook.
7. **Dunning, refunds and cancellation.** Three retries over 10 days, then a transfer link; in-app cancel in two taps; 7-day refund if nothing was posted; publish the SLA; log every cancellation reason. A refund is cheaper than a chargeback [25].
8. **Android: companion app, not a storefront.** Ship Android free; school and club payments are real-world services settled outside Play; the parent subscription is web-first. If Play requires billing, price it at ₦17,529 in-app (to net ₦14,900 after 15%) and do not link out. The live 1:1 mentor lesson is exempt if unrecorded [29]; group clubs are not.

## 10. What would change this

- If school CAC exceeds ₦150,000 and the sales cycle exceeds 90 days, the per-class model fails; move to a local-government or school-group licence and price per campus.
- If parent paywall conversion stays below 1% after two offer tests, kill the standalone subscription and bundle Tutor into the school licence.
- If Play blocks the web-first parent subscription, the 15% cut removes ~₦1,900/subscriber/year; raise the in-app price or bundle.
- If mentor supply is the bottleneck, cut the take to 10% for the first 100 mentors for 12 months; the school line can subsidise the marketplace until seats exceed 1,000.

## Sources

1. uLesson — https://www.ulesson.com/
2. Spotify Nigeria — https://www.spotify.com/ng/premium/
3. Techpoint, Netflix Nigeria price hike (Jul 2024) — https://techpoint.africa/news/netflix-hikes-price-nigeria/
4. Techpoint, YouTube Premium Nigeria price (Apr 2025) — https://techpoint.africa/news/youtube-premium-nigeria-south-africa/
5. Techpoint, hours of work for a Netflix subscription — https://techpoint.africa/news/africans-hours-to-watch-netflix/
6. SchoolRegistry, school fees in Nigeria 2026 (aggregator; treat as a range) — https://schoolregistry.ng/blog/school-fees-nigeria-2026-hidden-costs
7. Atlas HXM, Nigeria minimum wage (Oct 2024) — https://www.atlashxm.com/resources/nigeria-minimum-wage-compensation-laws-2024
8. Outschool, teach — https://outschool.com/teach
9. Outschool, teacher earnings and payments policy (30% fee) — https://support.outschool.com/en/articles/2382129-teacher-earnings-and-payments-policy
10. Preply, teach (trial 100%; 33% → 18%) — https://preply.com/en/teach
11. Preply, English tutor rates — https://preply.com/en/online/english-tutors
12. Wyzant, fee structure (25% + 9%) — https://support.wyzant.com/hc/en-us/articles/115002724723-What-is-the-fee-structure-for-tutors-listed-on-Wyzant-
13. Udemy, instructor terms (37% / 97% / 80%) — https://www.udemy.com/terms/instructor/
14. Teachable, pricing — https://teachable.com/pricing
15. Topmate, pricing — https://topmate.io/pricing
16. Nas.io, pricing — https://nas.io/pricing
17. Skool, pricing — https://www.skool.com/pricing
18. Circle, pricing — https://circle.so/pricing
19. Brilliant, premium — https://brilliant.org/premium/
20. Khanmigo, parents — https://www.khanmigo.ai/parents
21. Synthesis, pricing — https://synthesis.com/pricing
22. Paystack, pricing — https://paystack.com/pricing
23. Paystack, for schools — https://paystack.com/schools
24. Paystack, success rates — https://paystack.com/success-rates
25. Paystack, manage disputes — https://paystack.com/docs/payments/manage-disputes/
26. Paystack, subscriptions — https://paystack.com/docs/payments/subscriptions/
27. Paystack, transfers — https://paystack.com/docs/transfers/
28. Flutterwave, Nigeria pricing — https://flutterwave.com/ng/pricing
29. Google Play, payments policy (1:1 exemption) — https://support.google.com/googleplay/android-developer/answer/10281818
30. Google Play, service fees (2026 regime) — https://support.google.com/googleplay/android-developer/answer/112622
31. Google Play, US alternative billing order — https://support.google.com/googleplay/android-developer/answer/15582165
32. FTC, Bringing Dark Patterns to Light (2022) — https://www.ftc.gov/reports/bringing-dark-patterns-light
33. FTC, negative option rule — https://www.ftc.gov/legal-library/browse/rules/negative-option-rule
34. Adapty, State of Paywalls 2026 — https://adapty.io/state-of-paywalls/
35. RevenueCat, State of Subscription Apps 2025 — https://www.revenuecat.com/state-of-subscription-apps-2025/
36. BBB, Outschool complaints — https://www.bbb.org/us/ca/san-francisco/profile/language-school/outschool-1116-930027/complaints
37. Trustpilot, Preply reviews — https://www.trustpilot.com/review/preply.com
38. ExchangeRate-API, USD rates (₦1,324.60, 23 Oct 2026) — https://open.er-api.com/v6/latest/USD
39. Currency API, USD/NGN (₦1,332.10, 23 Oct 2026) — https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.json
