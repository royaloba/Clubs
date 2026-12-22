# r2-10 — Growth, onboarding and retention

**Scope:** landing-page audit, seven first-session teardowns, five Clubes entry flows with copy, retention, Nigerian acquisition, metrics and a 90-day plan.
**Method:** live HTML read directly, not screenshots. Sourced numbers are cited; everything else is **estimate**.

---

## 1. Landing page audit — https://clubswaitlist.netlify.app

### 1.1 What the page says

Twelve sections: hero → *Find your people* → *What are you into?* → *Clubs collaboration* → *See it inside* → *Clubs Intern* → *Clubs Tutor* → *Coming at launch* → *Safe by design* → *Who it's for* → *Partner companies* → final CTA.

> **Join a club. Make something real.**
> Extracurriculars on a global level.
> Clubs emphasizes **learning by doing**, unlike courses that offer no sense of direction or encouragement to act.
> Small groups. Real mentors. A verified record of your work.
> [Your email] [Join the waitlist]
> *Under 18? Use a parent or guardian's email.*

> **Clubs Intern** — "a more convenient, automated alternative to traditional internships" — **$50 a year.**
> **Clubs Tutor** — courses for kids, "guided by an AI tutor and a mentor." Price: *"Set by each mentor."*
> **Safe by design** — Vetted mentors · Group spaces only · Parent approval under 18 · Private until you share.
> *"Sample mentors. Companies shown are for illustration only."* — 11px, under a grid of Boeing, Google, Netflix, Spotify, Flutterwave, Novartis, Deloitte, Airbnb, Siemens, Penguin and Chess.com.

### 1.2 What is strong

- **The headline is the best asset.** Verb-led, concrete, survives being read aloud.
- **"Small groups. Real mentors. A verified record of your work."** is the real positioning, buried as line four. It answers *why this instead of YouTube*: a group, a person, proof.
- **The demo is product thinking.** "Send a 60-second intro about what you'd like to build"; "ship a playable game by week 6"; "Self-logged, waiting for mentor → Mentor-verified."
- **Craft is good.** Inline SVG avatars, dark mode, reduced motion, native `<dialog>`, honeypot, ~98 KB; the interest picker filters eleven chips instantly with "5 spots left".

### 1.3 What is confusing or broken

1. **Two audiences, one page.** Hero and "Under 18?" sell to a school student and parent; the paid product sells to a graduate ("don't live close to your preferred companies"), and the `<title>` repeats the internship frame. A parent cannot tell if this is for a 12- or 22-year-old.
2. **The worst paragraph is in the hero.** "Clubs emphasizes learning by doing…" is third-person, argues with a strawman ("courses"), and delays the form.
3. **"Extracurriculars on a global level"** shrinks the product; "global" clashes with a mentor grid that is foreign except for one.
4. **No social proof.** The counter is hidden and empty — `<p class="proof" hidden><b></b> people already inside</p>`, gated by `SHOW_COUNT_FROM = 50`. The only proof is labelled "for illustration only."
5. **Pricing contradicts itself.** Intern is $50/year; the demo says "Clubs Intern / Free"; fine print says joining is free. No naira, no monthly anchor, no product table.
6. **"Kids" vs 10+.** Tutor serves "kids"; the product is 10+, including adults.
7. **A section for an unbuilt feature.** *Clubs collaboration* has a chat mock and "Coming at launch" twice, before demo and price; the phrase appears three times.
8. **The wrong consent model.** "Use a parent's email" means the adult never sees the request and the list fills with addresses the child does not control. The form has no age field, so nothing routes. NDPA 2023 s.31 requires parent consent **and** age verification [23][24][25].
9. **Privacy is weakest where trust matters.** "A private Google Sheet", a personal Gmail (`danielokperin@gmail.com`), no named controller, retention period, NDPA reference or AI-training statement.
10. **No navigation.** Logo, "Dark", "Join the waitlist"; no parent, pricing or mentor links, no mobile menu.
11. **No analytics.** Zero `gtag`, `plausible` or `dataLayer`, though the notice claims link attribution.
12. **The wrong key.** Email only in the hero; the modal adds name, role, interests. No age, state, WhatsApp or intent — yet WhatsApp reaches 96% of online Nigerians 16+ [18].

### 1.4 What is missing

A three-step "how it works"; a parent door ("Who it's for" lists Students, Mentors and Companies — no parents or schools); a real session film; one testimonial, pilot school or mentor name; naira pricing, sponsored seats, refund line; an FAQ (time, device, data use, launch date, cities); WhatsApp CTA, app-store badge, low-data promise; a date.

---

## 2. What the best consumer learning apps do first

| App | First session | Length | Transferable move |
|---|---|---|---|
| **Duolingo** | Account fork → "Just 7 quick questions" → course → self-rating → motivation → daily goal by identity → "That's 50 words in your first week!" → 2-minute lesson [2] | 25 screens, ~4 min | Promise a **lesson**, not a signup; number the questions; reflect answers back; first exercise is recognition so nobody fails. Its 2026 flow paywalls before the lesson — don't copy that. |
| **Headspace** | Launch animation → account wall → value card → intent question → trial paywall → notification ask with benefit labels → guided session → home plan → referral [3] | 22 screens | Ask for notifications with **benefit labels**; run a real first session; ask for referral after the win. It signs up before value and drops the intent it collects. |
| **Spotify** | Email → password → DOB → gender → name → **notifications at 1:10** → artists → podcasts → home [4] | 21 screens, 2:11 | The taste picker *is* onboarding: it produces the first personalised screen. It asks for notifications before that value moment. |
| **TikTok** | **Birthday at 0:08** → signup → human check → contacts → home → camera → mic → **notifications at 2:02** [5] | 23 screens, 2:07 | Age gate first, before account creation; permissions in context. Contact upload is a default ask. |
| **Brilliant** | Intro → interests → topics → daily-goal reminder; soft paywall [6] | 12 steps | Interest + topic + goal before any paywall. |
| **Outschool** | Browse classes **before** registering; parent account is the anchor; no learner-to-learner DMs [7][8] | Browse-first | Value before signup; child attaches to parent's account. A cold marketplace is hard for a 12-year-old. |
| **ClassDojo** | Five role doors → parent email → name → **connect to child** by invite code [9][10] | 4–5 steps | Role-first routing; parent's first job is connecting to a child. |

Winning flows are 12–25 screens but 2–4 minutes, and the questions are about *taste, goal and confidence*, never demographics. Value appears before the paywall except for the two strongest brands, and permission asks land after the behaviour they protect.

---

## 3. The Clubes onboarding flow

**Rules.** Age gate before account creation. Role door first. Five questions maximum before the first win. One question per screen, answer reflected back. The first win produces a real Logbook entry. Parent consent is a **linked account**, not a checkbox. Notification permission after the first artifact.

### 3.1 Shared student spine (10 screens)

1. **Age gate.** "How old are you?" — *10–13* / *14–17* / *18+*. "Younger members need a parent's OK."
2. **Role door.** "Who's setting this up?" — *Me* / *Me and my parent* / *I'm a parent*.
3. **Interests.** "What could you spend a whole Saturday on?" Coding, Music, Film, Design, Robotics, Writing, Science, Business, Debate, Chess. *Next* at 1.
4. **Goal.** "What do you want to walk away with?" — *Something I built* / *A skill for school* / *A portfolio* / *People who get it*.
5. **Placement.** "How much have you done?" — *Never tried* / *A few tutorials* / *I've built small things* / *I've shipped something*. "This picks your starting point, not your level."
6. **Reflection.** "Got it — we'll start you at **Builder** and skip the basics."
7. **Recommendation.** "**Pixel Forge** — build and ship a mobile game. 6 weeks, 4 seats left. Mentor: Amara O., software engineer." "Because you picked Coding and *something I built*." *Join this club* / *See others*.
8. **5-minute win.** "Make the player jump." One editable canvas, one hint, "About 5 minutes." On completion: "That's your first Logbook entry — Amara will verify it this week."
9. **Notifications.** "A ping when Amara replies, and a Sunday recap?" *Mentor replies* (on), *Weekly recap* (on), *Not now*.
10. **Home.** Club chat opens with the mentor's welcome; Logbook entry pinned.

### 3.2 Student 10–13 (parent required)

After screen 1: **"Get a grown-up."** *"You're under 14, so a parent or guardian has to say yes. Type their email or WhatsApp number — we'll send one message, not a newsletter."* Continue screens 3–8 so the child gets value **while** consent is pending. At screen 9: *"We've asked [parent] to approve. You can keep building — you can't post in the club chat until they say yes."* The parent gets the child's first name, club, mentor and badge, weekly commitment, price, and one button: *Approve*. Approval creates the parent account, links the child, unlocks chat.

### 3.3 Teen 14–17

Screen 2 defaults to *Me*, so the teen is not forced through a parent. Consent is asked at screen 8, after the win: *"Almost in. NDPA rules say a parent has to approve for under-18s. Send this to them?"* While pending: **read-only club access** and "your seat is held for 72 hours" — avoiding the dead-end that kills teen funnels.

### 3.4 Adult 18+

No consent step. Screen 4 becomes *"What are you here for?"* — *Change career* / *Build a portfolio* / *Learn a skill for work* / *A project I can show*. Screen 7 adds price and time ("6 weeks, ~3 hours/week, ₦X"). Screen 10 says "your cohort" and adds *Share profile*.

### 3.5 Mentor (6 screens)

1. "What do you do?" — role, company, years.
2. "What could you teach a 14-year-old in six weeks?" — a template (Pixel Forge, Sonic Bloom, Maverick) or *Start from scratch*.
3. "When can you show up?" — one 45-minute session/week + 15 minutes of feedback. "This is the promise. We'll hold you to it."
4. Verification: government ID, one reference, LinkedIn or portfolio. "We check every mentor before a club opens. This takes 2 working days."
5. "Here's your first session, drafted." A pre-filled 45-minute plan. *Edit* / *Use this*.
6. "Your club is live. 4 of 8 seats filled." A share link for WhatsApp.

### 3.6 Parent (5 screens)

1. "**Amara wants to join Pixel Forge.** 6 weeks, 2 sessions/week, mentor Amara O. (verified, Google)."
2. "What she'll do" — six milestones, first task, the artifact at the end.
3. "What it costs" — free to join; Intern ₦X/year or a sponsored seat; "no card needed to approve."
4. "Who she'll talk to" — group chat only, no DMs, mentor sees everything, you can see the chat, report/block on every message.
5. *Approve* → parent account → "What your child is doing this week" home.

---

## 4. Retention loops

| Loop | Design for Clubes | Evidence | Failure mode |
|---|---|---|---|
| **Streak** | **Weekly** contribution streak, two auto-applied passes per term; never one an exam can break. | 7-day Duolingo streak = **3.6×** more likely to finish; streak animations +**1.7%** 7-day retention; two freezes +**0.38%** DAU [11] | Duolingo: breaking one "can feel quite demotivating" [11] |
| **Daily goal** | "One contribution a week" + "15 minutes on Tutor"; identity first, outcome second. | Duolingo's goals are identities; it converts minutes into words-per-week [2] | Minutes with no outcome feel like homework |
| **Club chat** | Mentor messages notify; peer messages batch into one daily digest. | Over-messaging is the top opt-out reason (**51%**), ahead of irrelevance (40%); 39% disable notifications, 8% delete the app [19][26] | An unbatched chat gets muted |
| **Mentor nudges** | *Seen*, *stuck*, *ship* templates with a specific next action. | Median first response < 24h is the product promise (**target, estimate**) | "Keep going!" trains students to ignore mentors |
| **Weekly recap** | Sunday 18:00: shipped, next, reactions, streak; shareable image. | Headspace puts a guided plan on home, not a blank dashboard [3] | Reporting opens is noise |
| **Logbook sharing** | Private by default; share **one entry**, not the profile; artifact, skills, "Verified by Amara O." | The verified record is why anyone stays past week 6; Outschool keeps learner messaging off [8] | A public child profile is a safeguarding risk |
| **Certificates** | Mentor, company, skills, two artifacts, verification ID; PDF + image. | A self-issued certificate is worthless; the mentor's name is the asset | Attendance certificates devalue verified ones |
| **Leaderboards** | **None globally**; club milestones and a private "you vs last week". | Gamification is context-dependent [12]; ranking children publicly is a safeguarding issue | Mixing 10-year-olds and adults is a trust incident |
| **WhatsApp cards** | Each artifact makes a 9:16 card + invite link; no install to view. | WhatsApp reaches **96%** of online Nigerians 16+ [18] | Requiring an install breaks the loop |
| **Re-engagement** | Day 3 mentor nudge; day 7 recap + "seat held"; day 14 next cohort; day 30 parent WhatsApp. | Push in the first 90 days correlates with about a third higher retention [19] | Messaging a child directly is a consent problem |

---

## 5. Acquisition in Nigeria

| Channel | What it looks like | Cost | Credibility | Evidence |
|---|---|---|---|---|
| **WhatsApp sharing** | Artifact and certificate cards; invite links open a web preview | Near zero | High — from a friend or parent | 96% of online Nigerians 16+ use WhatsApp [18] |
| **School ambassadors** | One teacher per school; free club for their class; honorarium per **filled** club | Low | High — teacher is the trust anchor | ClassDojo grew teacher-first, now "loved by more than 45 million students and parents" [9] |
| **Mentor referrals** | Mentors bring their network; pay per filled club | Low | High — reputation at stake | Each mentor should arrive with 3–5 students |
| **TikTok / Instagram creators** | "Build this in 60 seconds", screen-recorded; 5 creators × 3 posts | Medium | Medium | TikTok reaches **37.4M** Nigerian adults, +**56.8%** YoY [17] |
| **Church / mosque communities** | Youth leaders host; the building provides wifi and a room | Low | Very high | Trust no ad can buy; keep religion out of the product |
| **Parents' WhatsApp groups** | "Club pack" (flyer, 60-second video, 3 forwardable messages) + founder AMA | Near zero | High | The buyer is already in the group |
| **Google search** | Six pages: "free coding club for teenagers in Lagos", "JSS3 maths tutor Nigeria", "WAEC computer studies project" | Low | Medium | Intent is subject + city + age |
| **ASO** | Title ≤30 chars ("Clubes: clubs for teens"), short description ≤80, chat and Logbook screenshots, no ranking claims | Low | Medium | Google Play: 30-char title, 80-char short description, no "#1"/"best" [20] |

**Cheap and credible:** a teacher with a room, a parent with a WhatsApp group, an artifact a child is proud of. **Not credible:** billboards, generic Meta ads, "global mentors" a Lagos parent cannot verify.

uLesson won on distribution, not ads: offline bundles and telco partnerships, then replacing centres with a learning bundle [21][22]. Clubes needs no hardware — just a club a school can host, with the app as the record.

---

## 6. Metrics and the funnel

**Definitions.** *Activation* = 5-minute win + joined a club + one message within 72h. *Weekly active club* = ≥1 mentor message and ≥50% of members contributing. *Fill rate* = filled ÷ offered seats at cohort start.

| Metric | Definition | Launch target | Anchor |
|---|---|---|---|
| Activation | Win + club + message, 72h | **15–20%** of installs (warm cohorts 35%+) | Target, estimate |
| D1 / D7 / D30 | Any learning action | **35% / 18% / 9%** | All-app medians 25.4%/—/5.3% iOS, 20.2%/—/3.8% Android [13][14]; clubs justify a premium |
| Club fill rate | Seats filled at start | **70%** | Target, estimate |
| Weekly active club | Mentor + ≥50% members | **60%** | Target, estimate |
| Lessons / learner / week | Tutor or club tasks | **2** | Target, estimate |
| Mentor first response | Median hours | **< 24h** (p90 < 48h) | Target, estimate |
| Paid conversion | Activated → paid, day 30 | **10–13%** of activated (≈2% of installs) | Freemium median download-to-paid ≈2.1% by day 35 vs 10.7% hard paywall [15][16] |
| Refund rate | Refunds ÷ paid | **< 5%** | Target, estimate |
| NPS | Parent / student | **+40 / +30** | Target, estimate |

Nearly **30% of annual subscriptions cancel in month one**; cheap annual plans retain up to **36%** after a year versus **6.7%** for high-priced monthly [15], and education has the **lowest** annual retention of any category [13]. Optimise for the club finishing, not the $50 cheque.

### Waitlist-to-app funnel (per 1,000 emails — all rates estimates)

| Stage | Rate | People | What must be true |
|---|---|---|---|
| Waitlist email | — | 1,000 | Role + interest + WhatsApp captured |
| Open / click invite | 60% | 600 | Subject names the club, not the app |
| Install | 50% | 300 | Web preview first; APK < 30 MB |
| Age gate | 80% | 240 | Three buttons, no typing |
| Interest + goal | 70% | 168 | One question per screen |
| 5-minute win | 65% | 109 | Real artifact, not a tutorial |
| Join a club | 64% | 70 | "Why this club" recommendation |
| Parent consent | 85% | 60 | Approve link, 72h seat hold |
| First message | 75% | 45 | Mentor welcome already in chat |
| Return week 2 | 55% | 25 | Mentor nudge on day 3 |
| Paid by day 30 | 13% of activated | 6 | Price at the recommendation |

Activation is 45/300 installs (15%); paid is 6/45 activated (13%), or 2% of installs — the freemium median. At 3,000 emails that is **18 paying members**, not a revenue event. The other ~380 seats to 60 clubs come from mentors and schools, whose personal invites convert 3–5× better (**estimate**). The 90-day goal is evidence: 60 filled clubs, 60% weekly active, 20 artifacts.

---

## 7. 90-day launch plan

**Phase 0 — fix the shopfront (weeks −2 to 0).** One audience, parent door, real proof, one naira price table, analytics + UTM + WhatsApp capture, NDPA consent. The waitlist confirmation asks role, age band, city and one interest. *Exit:* ≥25% visitor-to-waitlist (**estimate**), every signup attributable.

**Phase 1 — Founding 10 (weeks 1–4).** Ten mentors, ten schools, coding + music, Lagos + Abuja. Invite in batches of 50 so cohorts fill. Mentor onboarding ends with a drafted first session; clubs start at 6–8 students. *Exit:* 10 clubs at ≥70% fill, 60% weekly active, 25 Logbook entries, response < 24h.

**Phase 2 — Proof (weeks 5–8).** 20 artifacts, three mentor films, three parent quotes, 30 clubs. Turn on WhatsApp cards and referral (invite a friend → both get a streak pass). Tutor becomes an upsell inside the club, not a separate product. *Exit:* 200 seats, 40% week-4 retention among members, 10% of activated paid.

**Phase 3 — Scale the wedge (weeks 9–12).** 60 clubs, three cities, school ambassador kit, paid pilot with three schools (per class per year, never per student), TikTok creators. *Exit:* ~420 seats, 18–25 paid, refunds < 5%, parent NPS +40.

**Mechanics:** email → WhatsApp community (the real list) → invite code tied to club and mentor → install → onboarding spine → first win → consent → first message. Every step has an owner and a 72-hour expiry, because a waitlist that goes cold is just a spreadsheet.

---

## Sources

1. Clubes landing page — https://clubswaitlist.netlify.app/
2. Botsi, Duolingo onboarding — https://www.botsi.com/resources/flows/apps/duolingo
3. Botsi, Headspace onboarding — https://www.botsi.com/resources/flows/apps/headspace
4. Page Flows, Spotify iOS — https://pageflows.com/post/ios/onboarding/spotify/
5. Page Flows, TikTok iOS — https://pageflows.com/post/ios/onboarding/tiktok/
6. ScreensDesign, Brilliant — https://screensdesign.com/explore/apps/brilliant/onboarding/
7. Outschool, parent signup — https://outschool.com/users/signup/
8. Outschool Support, parent guide — https://support.outschool.com/en/articles/2086860-how-to-use-outschool-as-a-parent
9. ClassDojo — https://www.classdojo.com/
10. ClassDojo Help, parent account — https://help.classdojo.com/hc/en-us/articles/205417305-Create-a-Parent-Account
11. Duolingo Blog, streak research — https://blog.duolingo.com/how-duolingo-streak-builds-habit/
12. Hamari et al., gamification review — https://ieeexplore.ieee.org/document/6758978
13. Business of Apps, retention (AppsFlyer) — https://www.businessofapps.com/data/app-retention/
14. AppsFlyer benchmarks — https://www.appsflyer.com/benchmarks/
15. RevenueCat, State of Subscription Apps 2025 — https://www.revenuecat.com/state-of-subscription-apps-2025
16. RevenueCat, 2025 report launch — https://www.revenuecat.com/blog/company/the-state-of-subscription-apps-2025-launch
17. DataReportal, Digital 2025: Nigeria — https://datareportal.com/reports/digital-2025-nigeria
18. Statista, social platforms Nigeria Q3 2025 — https://www.statista.com/statistics/1176101/leading-social-media-platforms-nigeria/
19. MobiLoud, push statistics — https://www.mobiloud.com/blog/push-notification-statistics/
20. Google Play, store listing best practices — https://support.google.com/googleplay/android-developer/answer/13393723
21. TechCabal, uLesson centres — https://techcabal.com/2023/09/25/ulesson-physical-centres-shutdown/
22. Marketing in Action, uLesson case — https://newsletter.marketinginaction.xyz/p/ulesson-marketing-led-growth-case-study
23. NDPA 2023, s.31 — https://www.lawglobalhub.com/section-31-nigeria-data-protection-act-2023/
24. NDPC, NDPA 2023 (PDF) — https://ndpc.gov.ng/wp-content/uploads/2024/03/Nigeria_Data_Protection_Act_2023.pdf
25. PDPA Initiative, children's data — https://pdpainitiative.com/2025/05/30/childrens-data-privacy-in-nigeria-and-the-obligation-of-data-controllers/
26. Airship, 2025 push benchmarks (PDF) — https://growth.airship.com/rs/313-QPJ-195/images/Airship-2025-Push-Notification-Benchmarks-EN.pdf

---

## 10 changes to ship before launch

1. **Cut the hero to one audience and one promise.** Delete "Clubs emphasizes learning by doing…" and "Extracurriculars on a global level." Lead with "Small groups. Real mentors. A verified record of your work." Keep "Join a club. Make something real." as the H1.
2. **Add the parent door.** A "For parents" section above pricing — safety, time, price, consent, outcome — and an "I'm a parent" CTA in the hero.
3. **Replace the internship frame.** Retire "alternative to traditional internships" from the title, meta and Intern section. Sell the six-week project and verified record; internships only as a later 16+ outcome.
4. **Fix the price.** One table: Clubs (free), Intern (₦/year, shown monthly), Tutor (from ₦X per club). Say what is free, what $50 buys, how sponsored seats work. Remove "Clubs Intern / Free."
5. **Make the proof true or remove it.** Turn on the counter with a real number, add one pilot school and three quotes. Label illustrative mentors on the card, not in 11px, and add two Nigeria-based mentors.
6. **Rebuild consent.** Age gate before signup, parent approval as a linked account with a magic link, and a notice naming controller, retention, NDPA s.31 and AI training. Move off the personal Gmail.
7. **Instrument everything.** Analytics, UTM capture, WhatsApp number, role and age band. The page has none, and a launch cannot be run blind.
8. **Reorder around the demo.** Hero → how it works → See it inside (Logbook first) → parents → price → mentors → waitlist. Cut "Clubs collaboration" to one line.
9. **Add the club-first path.** "Pick your club → join the waitlist" beside the email form, so intent is captured and the first recommendation is ready before install.
10. **Ship the onboarding spine, not the whole app.** Age gate → interest → goal → 5-minute win → club recommendation → parent consent → mentor welcome already in the chat. Notifications only after the first artifact.
