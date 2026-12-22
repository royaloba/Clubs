# Nigeria market fact base, 2025–2026

**r2-03 · 22 October 2026 · numbers that change what we build**

Devices, data, payments, money, regulation and connection behaviour for a
school-first mobile learning product used by children from age 10.

Method: primary sources first (rate cards, regulator statistics, processor
pricing, platform policy), press second. Every number carries a date. Labels:
**est.** = my arithmetic on published prices; **press** = reported without a
stable link, directional only; **unverified** = could not confirm. Currency:
**₦1,518 = US$1**, the 2025 World Bank average official rate
([World Bank](https://data.worldbank.org/indicator/PA.NUS.FCRF?locations=NG)).

## Numbers that change product decisions

| # | Number | Value (as of) | What it decides |
|---|---|---|---|
| 1 | Android 11+ share of mobile traffic | **84.5%** (Sep 2026) | minSdk 24 is defensible; 15.5% on Android ≤10 still needs to render |
| 2 | 2G share of active subscriptions | **36.05%** (Aug 2026) | SMS/USSD is not legacy support, it is a third of the base |
| 3 | 4G share of subscriptions | **54.77%** (Aug 2026) | video is opt-in only, never default |
| 4 | Transsion share (Tecno + Infinix + itel) | **42.16%** (Sep 2026) | design against Helio G85 / Mali-G52, not Snapdragon |
| 5 | Median mobile download | **44.96 Mbps** (Aug 2025) | bandwidth is not the constraint; price and power are |
| 6 | Cost of a 40 MB session | **₦18–30** (Oct 2026) | one lesson must fit in 40 MB |
| 7 | Cost of a 100 MB session | **₦44–75** (Oct 2026) | a whole term of text fits in 100 MB, so under ₦75 |
| 8 | Out-of-bundle rate | **₦4.60/MB** (Airtel) | an unbundled 40 MB session is ₦184 — never auto-play media |
| 9 | Student data spend, 1 GB/month | **₦400–750** | a ₦5,000/year club fee is 7–12 months of a child's data |
| 10 | Paystack fee on ₦5,000 | **₦175** (3.5%) | the reference cost of collecting a club fee |
| 11 | Google Play fee on ₦5,000 | **₦750** (15%) | Play is 4.3x Paystack; 7.9x on ₦25,000 |
| 12 | Play payment methods in Nigeria | **card only** | Play excludes every parent who pays by transfer or USSD |
| 13 | National minimum wage | **₦70,000/month** (2024 Act) | a teacher's whole salary is a pricing ceiling |
| 14 | Entry private-school teacher pay | **₦25,000–60,000/month** (press, Aug 2025) | many earn below minimum wage; never charge them |
| 15 | Mid-market private school fee | **₦80,000–100,000/term** (press) | ₦25,000 per class per year is ~0.2% of a class's fees |
| 16 | Age of digital consent | **18** (NDPA 2023) | every user is a child; parental consent is the default path |
| 17 | NDPC registration trigger | **200+ data subjects / 6 months** | one school pilot already triggers registration |
| 18 | NDPC ordinary-tier fee | **₦10,000** (GAID 2025) | compliance cost is trivial; the paperwork is not |
| 19 | Zero-rated education data | **100 MB/day** (from 1 Oct 2026) | the largest distribution lever available to us |
| 20 | Household electricity | **6.6 h/day** (Oct 2024) | offline-first is a power feature, not just a data feature |
| 21 | Adults with a bank/mobile-money account | **63%** (2025) | 37% cannot pay digitally at all; invoice and cash matter |
| 22 | Card penetration | **unverified** | do not assume card-first checkout |

---

## 1. Devices and networks

**Subscriptions.** The NCC's August 2026 statistics record **197,416,694** active
subscriptions, teledensity **91.07%** and **158,066,217** GSM internet
subscriptions. Generation mix: 2G **36.05%**, 3G **4.27%**, 4G **54.77%**, 5G
**4.92%** ([NCC](https://www.ncc.gov.ng/statistics-reports/industry-overview)).

Read the 2G number carefully: it is a subscription count, so it carries feature
phones, POS terminals and IoT. But it also means a large minority of the people
we serve cannot load a modern app. **SMS and USSD are the channel for a third of
the SIMs here, not a fallback.**

**Vendors.** Mobile web traffic, September 2026: Tecno **20.47%**, Samsung
**17.2%**, Infinix **16.89%**, Apple **15.67%**, Xiaomi **12.89%**, itel **4.8%**
([StatCounter](https://gs.statcounter.com/vendor-market-share/mobile/nigeria)).
Transsion's three brands total **42.16%**. Apple's share is traffic, not
population — it over-weights Lagos and Abuja.

**Android versions** (traffic-weighted, September 2026): 16 **13.72%**, 15
**20.98%**, 14 **15.91%**, 13 **12.66%**, 12 **11.63%**, 11 **9.57%**
([StatCounter](https://gs.statcounter.com/android-version-market-share/mobile/nigeria)).
Derived: **11+ ≈ 84.5%**, 12+ ≈ 74.9%, 13+ ≈ 63.3%, **≤10 ≈ 15.5%** (est.).
Caveat: a browser sample over-represents phones that browse. The ₦80,000 Transsion
device in a student's bag is older than the sample.

**The reference device.** Redmi 13C: Helio G85 (12 nm), Mali-G52 MC2, 4/6/8 GB
RAM, 128/256 GB eMMC 5.1, 6.74" 720×1600 90 Hz, 5000 mAh, LTE only, shipped on
Android 13 and upgradable to Android 15 / HyperOS 2
([GSMArena](https://www.gsmarena.com/xiaomi_redmi_13c-12593.php)). Launch price in
Nigeria was **₦98,100** for 4/128 GB (Nov 2023); street price in October 2026 is
**₦80,000 and up** on [Jiji](https://jiji.ng/) and about **₦94,000** on
[Jumia](https://www.jumia.com.ng/) (press). A 720p, 4 GB, Mali-G52 device is
exactly what `performance_profile.dart` already assumes.

**Direction.** Omdia puts African smartphone shipments at **84.4m units in 2025,
+13%**, Transsion near **47–48%**; Canalys had Nigerian shipments **down 7% in Q1
2025** ([Omdia](https://omdia.tech.informa.com/), press). The installed base is
growing *down-market*: assume worse devices next year.

## 2. What data actually costs

Operators price in bands, and the band a student can afford is the small one.
MTN (October 2026): **2 GB / ₦1,500** (30 days), **10 GB / ₦4,500**, **20 GB /
₦7,500**, **165 GB / ₦35,000** ([MTN](https://www.mtn.ng/data/)). Airtel: **₦100
/ 110 MB / 1 day**, **₦1,500 / 2 GB / 30 days**, **₦4,000 / 10 GB**, **₦10,000 /
35 GB** ([Airtel](https://www.airtel.com.ng/ng/personal/data/data_offers/data_plans)).
Glo: **₦100 / 125 MB daily**, **₦500 / 1.55 GB** and **₦1,000 / 3.7 GB** weekly
([Glo](https://www.gloworld.com/ng/personal/data/data-plans)). 9mobile, now
trading as T2, sits in the same band at roughly **₦424–500/GB** at the top of its
list (press, reseller-reported).

Per gigabyte, from the rate cards (est.):

| Bundle | Price | Effective ₦/GB |
|---|---|---|
| Airtel 110 MB / 1 day | ₦100 | **₦910** |
| MTN 2 GB / 30 days | ₦1,500 | **₦750** |
| Airtel 10 GB / 30 days | ₦4,000 | **₦400** |
| MTN 20 GB / 30 days | ₦7,500 | **₦375** |
| Airtel 35 GB / 30 days | ₦10,000 | **₦286** |
| MTN 165 GB / 90 days | ₦35,000 | **₦212** |

Two things follow. The **small bundle is 3–4x the price per MB of the big one**,
so a student buying ₦100 at a time pays ₦910/GB. And operators advertise a
"rate/MB" that includes free night and social data — Airtel quotes ₦0.35/MB on
its 2 GB plan because it counts 2 GB of 1 a.m.–5 a.m. YouTube data; the daytime
rate is ₦0.73/MB. **Use the daytime number.** Cable.co.uk's **US$0.39/GB ≈
₦592/GB** is a fair cross-check on the 1–10 GB band but understates what a child
on ₦100 bundles pays
([Cable.co.uk](https://www.cable.co.uk/mobiles/worldwide-data-pricing/)).

**Worked session costs (est.):** **40 MB** = ₦18 at ₦450/GB, **₦30** at MTN's
₦750/GB, ₦36 at the ₦910/GB small-bundle rate, **₦184** out-of-bundle at Airtel's
₦4.60/MB PAYU rate. **100 MB** = ₦44 / **₦75** / ₦91 / **₦460** on the same four
bases. A **1 GB/month** habit costs **₦400–750**; 2 GB/month ₦750–1,500.

A five-minute 480p video is 25–40 MB. That is **one lesson's entire data budget on
one video**, and ₦115–184 out-of-bundle. The plan's `<100 MB per term` target is
not stinginess — it is the difference between a product a child can use weekly and
one they cannot.

The **NCC/ALTON zero-rating programme** changes the arithmetic. From **1 October
2026**, eligible users get up to **100 MB per day** free on approved educational
platforms — ~3 GB/month, 36.5 GB/year — on MTN, Airtel and Glo, no bundle
required. The approved list includes WAEC's OIS and e-Study, WAECKONNECT,
Edurevamp and the FG eLearn portal; the pilot covered 5,000 learners, with an
industry commitment reported near ₦200bn ([Vanguard, Sep
2026](https://www.vanguardngr.com/2026/09/ncc-offers-students-free-100mb-daily-for-online-learning/);
[Daily Post, 1 Oct
2026](https://dailypost.ng/2026/10/01/free-daily-data-ncc-alton-roll-out-zero-rated-access-to-educational-platforms/)).
**If Clubes is on that list, the biggest adoption barrier disappears.**

## 3. Payments

**Processors.** Paystack: **1.5% + ₦100**, capped **₦2,000**, the ₦100 waived below
₦2,500; USSD the same; dedicated virtual accounts **1% capped ₦300**; bank
transfer **₦10/₦25/₦50** by band; settlement **T+1**
([Paystack](https://paystack.com/pricing)). Flutterwave Nigeria local cards
**2.0%** (1.4% + 0.6% platform, since 11 April 2025), international 4.8%
([Flutterwave](https://flutterwave.com/ng/pricing)). OPay checkout **1.5% capped
₦2,000**, international 4% ([OPay](https://www.opayweb.com/)). Moniepoint POS
**0.5% to ₦20,000, ₦100 flat above** ([Moniepoint](https://moniepoint.com/)).

**Worked cost of collecting a fee (est.):**

| Amount | Paystack | Flutterwave | OPay | Google Play (15%) |
|---|---|---|---|---|
| ₦5,000 club fee | **₦175** (3.5%) | ₦100 (2.0%) | ₦75 (1.5%) | **₦750** (15%) |
| ₦25,000 class invoice | **₦475** (1.9%) | ₦500 (2.0%) | ₦375 (1.5%) | **₦3,750** (15%) |
| ₦25,000 bank transfer | ₦10–50 | n/a | n/a | n/a |

Play is **4.3x** Paystack on the club fee and **7.9x** on the class invoice. On a
₦25,000 class price, the gap between Play and a bank transfer is **₦3,700 — 15%
of revenue**.

**The Play problem.** Play billing is mandatory for in-app digital goods and
subscriptions. The "1:1 paid services" exemption (education, fitness, hobby
classes) applies only where the service is between **two individuals**, is not
replayable and is not a content library — a school club with teacher-authored
lessons fails all three tests. Steering users to an external payment method in
the app is prohibited outside the US, EEA, India and Korea ([Play payments
policy](https://support.google.com/googleplay/android-developer/answer/10281818)).
Service fee: **15%** on the first US$1m a year, 30% after; Google says 99% of
developers pay 15% or less ([Play service
fees](https://support.google.com/googleplay/android-developer/answer/9858738)).
And in Nigeria Play accepts **Visa, Mastercard, JCB and Verve only** — no
transfer, no USSD, no OPay/Moniepoint wallet, no airtime ([Play payment
methods](https://support.google.com/googleplay/answer/2651410)). With **63%** of
adults holding any account and card penetration **unverified but clearly lower**,
Play checkout would fail for a large share of parents.

**In practice.** Sell to the **school**, collect by **invoice + bank transfer**
against a reference. Where a parent must pay, use a **Paystack/Flutterwave
transfer or USSD flow outside the app** — a link sent by WhatsApp or SMS, not an
in-app store. Recurring exists only on **card and Nigerian direct debit**; no
processor publishes failure rates (**unverified**). Termly invoicing, aligned to
the school calendar, is the honest model.

**Fraud and inclusion.** The [CBN](https://www.cbn.gov.ng/) recorded **₦25.85bn**
lost to fraud in 2025, **₦52.3bn in 2024**, **₦134.48bn across 2020–2025**
(press, CBN report). EFInA's A2F 2026 puts overall inclusion at **79%**, formal
**73%**, exclusion **21%**, digital financial services use **64.4%**, rural
**58%** against urban **85%**, women **67%**
([EFInA](https://www.efina.org.ng/)). About **2 million** agent locations
([SANEF](https://www.sanef.org.ng/)) are how cash becomes a digital payment.

## 4. What households and schools can pay

**Income.** Minimum wage is **₦70,000/month** (National Minimum Wage Act 2024).
GDP per capita was **US$1,224** in 2025, about **₦1.86m a year** ([World
Bank](https://data.worldbank.org/indicator/NY.GDP.PCAP.CD?locations=NG)). Two
earners at minimum wage gross ₦140,000/month.

**Teachers.** Private secondary teachers are paid **₦25,000–₦60,000** at entry,
**₦60,000–₦120,000** mid-level, with adverts at **₦15,000** (press, *The Guardian
Nigeria*, 17 Aug 2025). **A large share of the teachers who would run a Clubes
club earn less than the minimum wage** — and they are the people we ask to review
AI drafts, photograph exercise books and confirm marks.

**School fees.** The market is bimodal. **48%** of low-cost private schools charge
**₦10,000 a year or less**; a mid-market Lagos sample sits at
**₦80,000–₦100,000 per term**, and one Lagos school moved from ₦86,000 to
₦124,000 per term in a year (press; *The Conversation* on low-cost schools).
Above that: Ihifix at **₦200,000–₦300,000/term**, Landmark College boarding at
**₦220,000/term**, Charterhouse at **₦5.5m–₦10.5m/term** (press).

At **₦25,000 per class per year** and 40 students, Clubes costs **₦625 per
student per year** — about **0.2%** of a ₦300,000 annual fee and **6%** of a
₦10,000/year low-cost fee. That is a line item a proprietor can approve without a
parent vote, which is why the price is per class.

**Extracurriculars.** Robotics and coding clubs advertise **₦25,000–₦80,000 a
month**; STEM holiday bootcamps **₦30,000–₦50,000**; private lesson teachers
about **₦5,000/hour** (press, Lagos listings). A ₦5,000 club fee is below market
for a term of structured activity, and about one hour of a lesson teacher.

**Willingness to pay.** No credible Nigeria-specific edtech WTP study exists that
I could verify (**unverified**). What the fee data supports is narrower: schools
already collect termly fees in cash and transfer, parents already pay ₦25,000+
for clubs, and ₦5,000–₦25,000 sits inside existing budget lines.

## 5. Regulation

**NDPA 2023.** A child is anyone **under 18**. Section 31 requires **verifiable
parental consent** before processing a child's data, with reasonable efforts to
confirm the consenter holds parental responsibility
([NDPC](https://www.ndpc.gov.ng/)). There is no education exemption. Section 41
permits cross-border transfer under adequacy, contractual safeguards or consent —
**Nigeria has no localisation mandate**, so Supabase in the EU is lawful with
safeguards, but the DPIA and the transfer basis must exist on paper.

**Registration.** A controller processing **200 or more data subjects in six
months** must register. The GAID 2025 fee schedule sets **₦10,000** for the
ordinary high-level tier (200–999, expressly including primary and secondary
schools), **₦100,000** for 1,000–5,000 and **₦250,000** above. Annual compliance
audit returns are due **31 March** (the 2025 cycle ran to 30 May 2026). **One
school pilot crosses the threshold** — registration is a week-one task.

**Platform rules.** Play's Families policy requires neutral age screening, no
behavioural advertising to children and certified ad SDKs; a club product with no
ads is most of the way there. Apple's Kids Category does not bind v1.

## 6. How the connection is actually used

**WhatsApp is the internet.** Digital 2026 Nigeria: mobile connections **165m
(69.2%)**, internet users **109m (45.5%)**, social identities **47.8m**, median
age **18.1**, with **21.2%** of the population aged 5–12 and **11.9%** aged 13–17
([DataReportal](https://datareportal.com/reports/digital-2026-nigeria)). WhatsApp
is used by **more than 96%** of Nigerian social media users (press, Statista Q3
2025). Median mobile download was **44.96 Mbps** (Ookla, Aug 2025) — fast enough
for video, which is why cost, not speed, binds.

**The 3G device problem.** GSMA found **69%** of smartphones used for mobile
internet in sub-Saharan Africa were **3G-only** in 2023, even where 4G coverage
exists ([GSMA](https://www.gsma.com/solutions-and-impact/connectivity-for-good/mobile-for-development/)).
Network generation and device capability are different numbers; plan for the
weaker one.

**Power.** The average household received **6.6 hours of electricity a day**
(NBS, Oct 2024) ([NBS](https://www.nbs.gov.ng/)). A 5000 mAh phone is about two
days of mixed use and four hours of screen-on video. **A product that assumes a
charged phone at 7 p.m. is wrong half the time.**

**Sharing.** GSMA documents extensive **phone sharing** within households,
including among children. A device-bound identity, single-session login and
"remember me" are all hostile to this. Assume one handset serves two students and
a parent; make account switching cheap and private.

**Offline habits.** Students pre-download on Wi-Fi or at a cybercafé, screenshot,
and forward files on WhatsApp. Make **cached, resumable, low-byte** the default
path; treat the network as an optional accelerator.

---

## What is not verified

- **Card penetration.** No current CBN or EFInA figure isolates card ownership
  among adults. Do not assume card-first checkout.
- **Recurring failure rates.** No Nigerian processor publishes them. Paystack
  supports recurring on card and Nigerian direct debit only.
- **Carrier billing for Play.** MTN and Airtel Nigeria do not publicly document
  it; 9mobile/Bango did in 2017. Treat as unavailable.
- **Edtech willingness to pay** specifically — the fee data above is schools and
  clubs, not software.
- **NDPC tier assignment** for a school-facing processor should be confirmed with
  the Commission before filing.

## 10 implications for Clubes

1. **Sell to the school, bill by invoice, collect by transfer.** Put a Paystack
   transfer/USSD link in the invoice PDF and in a WhatsApp message. No price and
   no "pay here" button in the Android app — Play forbids steering, and its
   card-only checkout excludes most parents.
2. **Keep ₦25,000 per class per year and invoice termly.** At 40 students that is
   ₦625 per child per year, ~0.2% of a mid-market school's fees, 6% of a
   low-cost school's. Per-student pricing puts the cost on the fee bill.
3. **Treat 40 MB as the unit of a lesson.** ₦30 at ₦750/GB, ₦184 out-of-bundle.
   Hard-cap each lesson's payload, block auto-play, show the naira cost before a
   download.
4. **Get onto the NCC/ALTON zero-rated list before the first pilot scales.**
   100 MB/day free removes the only objection every parent raises. It is a
   relationship task, not an engineering one — start now.
5. **Build the SMS/USSD spine in v1.** 36% of subscriptions are 2G. A student
   without a smartphone must still see the assignment; a parent without one must
   still be able to pay and approve.
6. **One universal APK under 20 MB per ABI, tested on Helio G85 / 4 GB.**
   Transsion is 42% of traffic and the reference device is 720p with a Mali-G52.
   No `BackdropFilter`, no `InkSparkle`, `cacheWidth` on every image.
7. **Target Android 11+, degrade to 9–10.** 84.5% of traffic is 11+, but the
   15.5% below it is the poorest. Degrade to text and static images rather than
   refusing to install.
8. **Make the teacher's data cost zero.** Entry teachers earn ₦25,000–60,000 a
   month, below minimum wage. Never charge a teacher, never require video
   download; let marking review run on a cached thumbnail plus the AI draft.
9. **Register with the NDPC and paper the consent flow before the first school
   signs.** ₦10,000 at the ordinary tier, verifiable parental consent under s.31,
   a DPIA, and a written controller/processor clause. Every user is under 18.
10. **Design for 6.6 hours of power and a shared phone.** Offline-first,
    resumable, account switching that does not leak one student's work to
    another, and a session that survives the phone dying mid-quiz.

---

## Sources

All sources are linked inline. Press items without stable links are marked
**press**: *The Guardian Nigeria* (17 Aug 2025) on teacher pay; *The Conversation*
on low-cost school fees; published fee schedules for Landmark College, Ihifix and
Charterhouse; Statista Q3 2025 on WhatsApp reach.
