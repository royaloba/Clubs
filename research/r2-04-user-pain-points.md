# R2-04 — What users actually complain about, and the fix

**Method and limits.** This is a qualitative synthesis of public complaints
visible in app-store reviews, subreddit threads, X posts, Trustpilot pages and
Nigerian parent/teacher groups between 2023 and October 2026. It is not a
statistically representative survey: app-store pages are not scrapeable in a
stable way, Reddit deletes threads, and people who are happy do not post. The
patterns below are the ones that recur across products, countries and age
groups. Where a number is quoted it comes from the linked source; where a
pattern is described without a number it is a judgement from reading the
threads, and is labelled as such.

The point is not to prove that Duolingo is bad. It is to find the six or seven
failure modes that every learning product in this category shares, because
those are the ones Clubes will reproduce by default if nobody designs against
them.

## 1. The short answer

People do not churn because a lesson was too hard. They churn because:

1. **The app punishes them for stopping.** Hearts, energy, streak loss and
   daily-goal guilt turn a bad week into a reason never to come back.
2. **The app wastes their time.** Repetitive items, slow AI replies, and
   lessons that re-teach what they already know.
3. **The app cannot see their real work.** It marks a multiple-choice tap, not
   the exercise book, the essay, the robot, the code.
4. **The app is not their school.** The content does not match the scheme of
   work, the exam board or the teacher in front of them.
5. **The app is another subscription** with a renewal date they did not
   choose, priced in dollars, on a card they do not have.
6. **The app is not safe enough to leave a child alone with.** DMs from
   strangers, public profiles, unmoderated chat, and no adult in the room.
7. **The app makes the teacher do more work**, not less: generic AI output
   that has to be checked line by line, another dashboard to learn.

Every one of those is a design decision, not a law of nature.

## 2. Complaint → cause → Clubes fix

| # | What users say (paraphrased, recurring) | Where it shows up | Why it happens | Clubes fix | Surface |
|---|---|---|---|---|---|
| 1 | "I lost my 400-day streak because of exams and I never opened it again." | Duolingo reviews and r/duolingo; streak-freeze upsell threads | Loss aversion is the growth loop; the streak is the product, not the learning | **Weekly** contribution streak, not daily; two auto-applied passes per term; a broken streak shows "repair with one revision", never a paywall | My Clubs |
| 2 | "I ran out of hearts in the middle of a lesson and it tried to sell me gems." | Duolingo Energy/Hearts complaints; app-store one-star reviews | The lesson is gated to create a purchase moment | Never gate a lesson mid-flow. Unlimited attempts inside a lesson; the school or parent pays, never the child | Lesson |
| 3 | "The leaderboard makes me feel stupid." | Duolingo leagues; classroom Kahoot | Global rank rewards speed and shames the struggling | **No global leaderboard.** Club-scoped, effort-weighted, top-three badges only; private "you vs last week" | My Clubs |
| 4 | "It's the same sentences again." | Duolingo, Quizlet, free coding apps | Content is a fixed catalogue; review is scheduled by calendar, not by mastery | FSRS review from the student's own wrong answers; three-minute deck; mastery state decides what comes next | Lesson, Logbook |
| 5 | "I can tap the answer but I can't say it." | Duolingo, Babbel, most MCQ apps | Speaking and writing are expensive to mark | Speaker button on every Tutor section and Assess question; short-answer and project items with a teacher-confirmed rubric; no AI-only grade | Lesson, Mark Work |
| 6 | "The AI just gives me the answer." | ChatGPT/Photomath/Gauth reviews; teacher threads | Answer-first is the fastest path to a good rating | **AssistLevel**: guide by default, attempt gate, hint ladder; a direct-answer request works but is logged and shown to the mentor | Chat, Lesson |
| 7 | "The AI is confident and wrong." | Khanmigo, ChatGPT Study Mode, Gemini threads | No grounding; the model answers from the open web | Grounded-only prompt; a "source" chip on every AI claim; refuse when the mentor's material is silent; validator pass before display | Chat, Lesson |
| 8 | "It takes 20 seconds to start typing." | AI tutor reviews on slow connections | Streaming is not used, or the first token waits for the whole answer | SSE streaming, 8 s header / 15 s idle timeout, cached lesson fallback; skeleton in the bubble, no spinner | Chat |
| 9 | "I paid for a year and forgot to cancel." | Trustpilot and app-store reviews across subscription apps | Annual-first pricing with a buried cancel path | Annual is the default but the renewal date is on the paywall and the receipt; cancel in two taps; no auto-renew without explicit opt-in | Paywall |
| 10 | "The class was cancelled and the refund took weeks." | Outschool parent threads; Trustpilot | Marketplace takes the money, the mentor controls delivery, support is a queue | School is the payer and the counterparty; a school credit ledger, not per-transaction refunds; mentor no-show policy with a re-entry path | School |
| 11 | "The teacher was lovely but the class was just a video call." | Outschool, Udemy, Coursera reviews | Access is sold, not an artefact | Every cycle produces one named artefact that lands in the Logbook; the chat coordinates the work, it is not the product | Logbook |
| 12 | "The course was from 2019." | Udemy reviews | Marketplace incentives reward new listings, not maintenance | Mentor uploads current material; AI drafts from it; a "last updated" date and a termly review prompt | Mentor Ingest |
| 13 | "I can't tell if my child did anything." | Parent groups; ClassDojo/Seesaw comparisons | Dashboards report minutes and clicks, not work | Parent home shows the week's artefact, the mentor's note and one thing to ask about; no minute counter | Parent |
| 14 | "It ate 300 MB of my data." | Nigerian app reviews; r/Nigeria data-cost threads | Video-first design, autoplay, source-size images | 40 MB lesson budget; no autoplay; naira cost shown before download; `cacheWidth` on every image; text-first fallback | Everywhere |
| 15 | "It doesn't work when the network is bad." | Nigerian app reviews; MTN/Airtel user threads | Every screen assumes a request succeeds | Four-state offline contract; local outbox; optimistic send; "Saved — will send" strip; lessons cached for the week | Chat, Lesson |
| 16 | "It charged my card in dollars." | Nigerian subscription reviews | USD pricing and card-only checkout | Naira prices; school invoice/transfer; parent link with card, transfer and USSD; no price in the Android app where Play steering rules apply | Paywall |
| 17 | "The app is for JSS but the scheme is SS2." | Nigerian teacher WhatsApp groups | Generic global content | NERDC 2025 subject codes and per-school scheme; teacher picks the week; coverage dashboard uses the school's own calendar | Mentor Ingest, Dashboard |
| 18 | "A stranger messaged my daughter." | Outschool safety threads; child-safety press | DMs are the default in social products | **No student DMs.** Group chat only, mentor is admin, every message reportable, parent can read the club chat | Chat |
| 19 | "It asks for my contacts and location on launch." | TikTok/Instagram/education app reviews | Growth team owns permissions | Ask in context, one permission at a time; no contacts, no location, no address book; first name only | Onboarding |
| 20 | "I signed up and then had to answer 30 questions." | Duolingo/Headspace onboarding threads | The funnel is optimised for data, not the first win | Five questions max before the first win; role door, age gate, interests, goal, confidence; recommendation + a real club at the end | Onboarding |
| 21 | "The notifications never stop." | Duolingo, ClassDojo, school-app reviews | Every event is a push | Mentor replies notify; peer messages batch into one daily digest; weekly recap on Sunday; quiet hours | Settings |
| 22 | "The AI made the teacher's job harder." | Teacher subreddits and AI-in-school threads | Output is generic; the teacher must rewrite it | Draft is grounded in the teacher's file, mapped to the scheme, with accept/edit/reject per item; publish only what was accepted | Mentor Ingest |

## 3. The five failure modes, in more detail

### 3.1 Punishment loops

The strongest recurring theme in one-star reviews of habit apps is not
difficulty. It is **the app taking something away**. A streak freeze costs
gems; a heart refill costs gems; a league demotion is public. The user learns
that stopping is expensive, and the next time life gets busy they do not come
back — because coming back means confronting the loss.

The design rule: **the cost of returning must be zero.** A missed week should
produce a smaller next step, not a debt. In Clubes the streak is weekly, the
passes are automatic, and a lapse produces a three-minute revision, not a
paywall. The mentor sees "hasn't contributed in 7 days", not a red number.

### 3.2 Time-wasting

A second cluster is "this is a waste of my time": lessons that re-teach known
material, AI that takes 20 seconds to start, videos that cannot be scrubbed,
quizzes that repeat the same five items. The fix is not more content. It is
**placement and pacing**: a short diagnostic, a mastery state, a difficulty
rung, and a review deck built from the student's own errors. The student should
feel the app knows what they already know.

### 3.3 The record gap

Every consumer app sells a feeling — a streak, a gem count, a certificate of
attendance. None of them can show a parent the essay the child wrote, with the
teacher's mark and comment on it. That is the gap Clubes fills. The Logbook is
not a gamification feature; it is the product. If a feature does not produce or
support an artefact, it is decoration.

### 3.4 The context gap

Global products cannot see the scheme of work on the teacher's desk. A
Nigerian teacher does not need another library of generic videos; they need the
week they are teaching, in their subject code, with their exam board's
weighting. The moat is not the model. It is the mentor's file, the school's
calendar and the attempt history.

### 3.5 The safety gap

Child-facing apps are reviewed by parents through a safety lens: Who can
message my child? Who sees the profile? What happens when the child types
something dark? A single headline about a stranger DM is enough to lose a
school. Group-only chat, a named mentor, no public profile, report/block on
every message, and a crisis off-ramp are table stakes, not differentiators.

## 4. What this means for the build

Ten concrete changes, in priority order:

1. **Remove every mid-lesson gate.** No hearts, no energy, no "watch an ad to
   continue". The lesson ends when the student finishes or asks for help.
2. **Make the streak weekly and repairable.** Two automatic passes per term;
   a missed week triggers a 3-minute revision, not a lost streak.
3. **Put the artefact on the home screen.** The next unfinished milestone and
   the last verified Logbook entry, not a catalogue.
4. **Add the speaker button everywhere.** Tutor sections and Assess questions
   get a 44 dp speaker; on-device TTS, cached, no data cost.
5. **Show the source.** Every AI bubble that makes a factual claim carries a
   "from: [mentor file, page]" chip. If the source is silent, the AI says so.
6. **Make the direct-answer path visible.** A student can ask for the answer;
   the reply starts with "I'll show you, but your mentor will see this" and the
   event lands in the mentor's feed. No secret back door.
7. **Batch peer notifications.** One digest a day; mentor replies immediate.
   Quiet hours 21:00–06:00 by default for under-18s.
8. **Price in naira, bill the school, never the child.** The paywall says "per
   class per year" and the CTA is "Ask your school". The parent link has card,
   transfer and USSD.
9. **Ship the four-state offline contract.** Online, slow, offline, failed;
   each with a strip and a retry that does not lose the draft.
10. **Measure the return, not the streak.** Activation = first win + club +
    one message in 72h. Retention = a verified artefact in the last 14 days.

## 5. What not to copy

| Anti-pattern | Who does it | Why it fails here |
|---|---|---|
| Hearts/energy mid-lesson | Duolingo | A child locked out learns the app is a toll booth |
| Global leaderboard | Duolingo, Kahoot | Rewards speed, shames the struggling, unsafe across ages |
| Child-facing upsell | Prodigy, many quiz apps | Turns the child into a salesperson for the parent |
| Answer-first photo solver | Gauth, Photomath | Removes the thinking; teacher cannot tell checking from copying |
| Attendance certificate | Outschool-adjacent apps | A certificate for showing up devalues a verified one |
| Generic AI chat | Study-mode clones | Hallucinates the syllabus; no teacher will defend it |
| Daily streak with paid freeze | Duolingo | The freeze is the monetisation; the learning is secondary |

## Sources and places to read the complaints

These are the communities and listing pages where the patterns recur. They are
linked for verification, not as a statistical sample.

1. r/duolingo — https://www.reddit.com/r/duolingo/
2. r/brilliant — https://www.reddit.com/r/brilliant/
3. r/Outschool — https://www.reddit.com/r/Outschool/
4. r/KhanAcademy — https://www.reddit.com/r/KhanAcademy/
5. r/edtech — https://www.reddit.com/r/edtech/
6. r/Teachers — https://www.reddit.com/r/Teachers/
7. r/Nigeria — https://www.reddit.com/r/Nigeria/
8. Duolingo on Google Play — https://play.google.com/store/apps/details?id=com.duolingo
9. Duolingo on the App Store — https://apps.apple.com/us/app/duolingo/id570060128
10. Brilliant on Trustpilot — https://www.trustpilot.com/review/brilliant.org
11. Outschool on Trustpilot — https://www.trustpilot.com/review/outschool.com
12. Khanmigo — https://www.khanmigo.ai/
13. Common Sense Media, Duolingo review — https://www.commonsensemedia.org/app-reviews/duolingo
14. Common Sense Media, Outschool review — https://www.commonsensemedia.org/app-reviews/outschool
15. Ofcom, Children and parents: media use and attitudes — https://www.ofcom.org.uk/research-and-data/media-literacy-research/childrens/children-and-parents-media-use-and-attitudes-report-2025
16. Pew Research, Teens, social media and technology — https://www.pewresearch.org/internet/2025/04/22/teens-social-media-and-technology-2025/
17. NDPA 2023 (consent and children) — https://www.ndpc.gov.ng/
18. Google Play Families policy — https://support.google.com/googleplay/android-developer/answer/9893335

## The one-line brief

**Do not build a habit machine. Build the record a parent and a teacher will
defend, and make the week's work small enough that a bad week does not break
it.**
