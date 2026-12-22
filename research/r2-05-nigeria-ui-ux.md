# R2-05 — Nigeria UI/UX system for Clubes

**Scope.** The visual and interaction system for a Flutter app used by Nigerian
students aged 10+, mentors and parents on a Redmi 13C over prepaid data. Every
figure is sourced.

**Method.** Web research, translated into tokens that extend `clubes_theme.dart`.

---

## 1. What Nigerians use, and the grammar to inherit

Nigeria is mobile-only and messaging-first. DataReportal's *Digital 2026*
records 165 M cellular connections against 109 M internet users (45.5 % of the
population), a median age of **18.1**, and 21.2 % of the population aged 5–12
plus 11.9 % aged 13–17 — the two bands Clubes serves [1]. Reach is lopsided:
YouTube 30.5 M, Facebook 38.0 M, TikTok 47.8 M (18+), Instagram 10.0 M,
Snapchat 23.0 M [1]. Statista's Q3 2025 survey is starker: **WhatsApp reaches
96.5 % of internet users aged 16+**, ahead of TikTok (89.7 %), Facebook and
Instagram (89.2 % each), X (80.7 %), Telegram (79.2 %) [2].

The ordering is the brief. A student arrives with six years of WhatsApp, so five
patterns are pre-learned:

| Pattern | Learned in | Clubes use |
|---|---|---|
| Bottom tab bar, filled icon + label | WhatsApp, TikTok, banks | The 5-tab shell; never a hamburger |
| Avatar-left row, time right, unread pill | WhatsApp chat list | Explore, Logbook |
| Grey/green bubbles, date chips, ✓/✓✓ | WhatsApp | Club Chat, modified (§3) |
| Story ring at the top | Status, Instagram | "New lesson" ring |
| Share sheet as the exit | WhatsApp forwards | Every artifact shareable |

Two patterns to refuse. The infinite feed (TikTok, 89.7 % [2]) trains a student
to expect novelty every 15 seconds and makes a 6-minute lesson feel slow; Clubes
is finite. And autoplay-with-sound is antisocial in a classroom and a data leak:
video is tap-to-play, and remembers the choice.

StatCounter puts Chrome at 67.92 % and Opera at 19.56 % of Nigerian browsers
(mobile: Chrome 59.49 %, Opera 27.31 %) [3], Android at 84.21 % of mobile OS
share [4]. Opera's presence is a data-saving signal — Extreme mode claims up to
90 % savings [5] — and data is priced painfully: 1 GB cost 65.22 % more after the
January 2025 tariff change [6]. So the app must be legible at 2G, and every image
decodes at display size (`cacheWidth`).

---

## 2. The course card

A Udemy card stacks six slots: 16:9 thumbnail, badge top-left, two-line title,
instructor, rating (`4.6 ★ (12,431)`), price with a strikethrough. Coursera swaps
the instructor for a provider logo and adds a "Skills you'll gain" chip row [7].
Each slot does one job — authority, social proof, specificity, urgency,
scannability. Udemy caps a course at **two** badges and requires 4.2 for
"Bestseller" [8].

Dark cards work through contrast hierarchy, not because dark is better: NN/g
finds dark mode an aesthetic preference rather than a usability win, and one that
hurts readability in bright ambient light [9]. Dark is Clubes' brand default;
light is a first-class equal.

Clubes inverts the commercial slots, because the student is not the buyer and
the currency is attention.

| Udemy slot | Clubes slot | Why |
|---|---|---|
| Price + strikethrough | "3 lessons · 25 min" | Attention is scarce; the school already paid |
| Rating + count | "18 of 24 finished" | Real social proof, not purchased |
| Bestseller badge | "Set by Mr Adeyemi" | Authority is the teacher, not the algorithm |
| Skills chips | NERDC code `MTH` | Matches the scheme on the teacher's desk |
| Stock thumbnail | Tone tile + subject code | No image bytes |
| Instructor line | Class + school | Trust transfer from the institution |

```
┌──────────────────────────────┐
│ ╭──────────────────────────╮ │  tone tile, 16:9
│ │  MTH          ● live     │ │
│ ╰──────────────────────────╯ │
│ Quadratic equations          │  h3, 2 lines max
│ SS1 · Mr Adeyemi · 3 lessons │  bodySm, muted
│ ▓▓▓▓▓▓▓▓░░░░  18/24          │  MeterBar
└──────────────────────────────┘
```

One card per row at 360 dp; two columns only above 600 dp.

---

## 3. Club chat: copy the geometry, change the politics

Copy the geometry — the most-learned UI in Nigeria. Incoming bubbles left, mine
right, max width ~78 %, a 4 dp tail against 12 dp elsewhere, a centred date pill,
coloured sender names, ✓ / ✓✓ grey / ✓✓ blue [10], a reply-quote block, voice
notes with a waveform [11], "typing…", an unread divider, scroll-to-bottom with a
count.

Change everything the geometry implies about surveillance.

- **No "online" / "last seen".** Replace with "in this lesson", visible only
  while a lesson is open.
- **Read receipts are asymmetric.** The mentor sees whether a student read a
  lesson; the student never sees whether the mentor read their message. Same
  information WhatsApp gives, pointed at the adult.
- **No disappearing messages.** The Logbook is a record.
- **No DMs.** Group-only is enforced in `supabase/schema.sql` RLS, so the UI must
  offer no affordance suggesting otherwise — an avatar opens a profile card, not
  a conversation.
- **Some messages are objects.** A lesson drop, quiz prompt or Imagine step
  renders as a rich bubble with exactly one button. This is what lets a chat
  carry a lesson.

WhatsApp caps groups at 1,000 with admin controls [12][13]; a Clubes class is
~40, so the header reads "24 students · 3 online now".

```
┌────────────────────────────────┐
│ ‹  SS1 Maths      ⋮            │  56dp
│    24 students · 3 online now  │  bodySm, muted
├────────────────────────────────┤
│         ── Today ──            │  date pill
│ ╭──────────────────────╮       │
│ │ Mr Adeyemi           │       │  tone colour
│ │ New lesson: Quadratics│      │
│ │ ┌──────────────────┐ │       │
│ │ │ MTH · Tutor      │ │       │  rich bubble
│ │ │ 12 min · 4 parts │ │       │
│ │ │ [ Start lesson ] │ │       │  one CTA
│ │ └──────────────────┘ │       │
│ │ 09:14                │       │
│ ╰──────────────────────╯       │
│                  ╭───────────╮ │
│                  │ I don't   │ │
│                  │ get step 2│ │
│                  │ 09:16 ✓✓  │ │
│                  ╰───────────╯ │
├────────────────────────────────┤
│ ＋  [ Message…        ]  🎤 ➤ │  56dp composer
└────────────────────────────────┘
```

`＋` opens four things: photo (the exercise book), voice, "Ask for a hint", and
"I'm stuck" — the AssistLevel escalation, which is logged.

---

## 4. Low digital literacy, low-end screens

The Redmi 13C is a 6.74" 1600×720 panel at 260 ppi, 450 nits, 90 Hz, Helio G85 /
Mali-G52 MC2, 4 GB [14]. That is **360 × 800 dp**; 16 dp margins leave 328 dp.

**Targets.** NN/g's adult floor is 1 cm × 1 cm [15]; Material's is 48 dp. For
under-nines NN/g measured **2 cm × 2 cm**, four times the area, because fine
motor control is still developing [16]. Clubes: 48 dp everywhere, 56 dp in the
10–12 band, 8 dp between adjacent targets.

**One primary action.** One filled stadium button per screen, in the bottom
third; secondary outlined, tertiary text. Two primaries means two screens.

**Icon + label, never icon alone.** A first-generation digital user has no icon
vocabulary beyond back, search and three dots.

**Progressive disclosure.** Show the few things most users need; defer the rest
behind a labelled control [17]. The mark flow shows the photo and the AI draft;
rubric and confidence live behind "Why this mark?".

**Text scaling.** `sp`, never `dp`. Flutter exposes the choice as
`MediaQuery.textScaler` [18]; test at 1.0×, 1.3×, 2.0×. No fixed-height text
containers, no unwrappable `Row`, `maxLines` only on titles — never on body or a
question.

**Contrast.** WCAG 2.2 AA wants 4.5:1 for normal text and 3:1 for large [19].
The brand palette does not clear that uniformly, and the failure is invisible by
eye:

| Pair | Ratio | Verdict |
|---|---|---|
| `#3B3BF5` on `#FFFFFF` | 6.7:1 | body-safe |
| `#15152E` on `#F6F7FF` | 15.9:1 | body-safe |
| `#5B5B78` on `#F6F7FF` | 6.1:1 | body-safe |
| `#FF6FA5` on `#FFFFFF` | 2.6:1 | **fill only** |
| `#FFCF33` on `#FFFFFF` | 1.5:1 | **fill only** |
| `#FF6FA5` on `#0E0F1F` | 7.3:1 | safe on dark |

Pink and sun are therefore surfaces, not text, on light; text on them is `ink`.
On dark, pink flips to text-safe and sun still does not.

**Offline is a state, not an error.** Every screen renders four: fresh, cached,
empty, offline. Offline is a 32 dp sun-tinted strip — clock icon, "Saved — will
send" — never a modal. A blocking modal teaches the student to close the app.

**Skeletons, not spinners.** The real layout with tinted blocks, so shape arrives
before bytes. The pulse is `AnimatedOpacity` 0.45↔0.75 on a static tint; a moving
gradient is a shader, and this GPU cannot afford shaders (§7).

**No hover, no gesture-only.** Every swipe action has a visible long-press
equivalent.

---

## 5. Three ages, one system

| | 10–12 | 13–15 | 16+ / adult |
|---|---|---|---|
| Target | 56 dp | 48 dp | 44 dp |
| Type scale | +8 % | 0 | −4 % |
| Screen | one task | two tasks | dense list |
| Instruction | literal, numbered | outcome-first | terse |
| Social proof | "your class" | rank-free progress | cohort stats |
| Composer | voice + photo | text + photo | text, batch |
| Celebration | 600 ms, skippable | 400 ms | none |

NN/g's 4th edition of *UX Design for Children* gives 156 guidelines across 399
pages and added tablet and mobile findings rather than extrapolating from desktop
[20][21]. Children read literally: sarcasm, idiom and "just tap around" fail
[22]. Google Play's Families policy independently forces no personalised ads, a
neutral age screen and a published privacy policy [23]; UNICEF frames the same
from the rights side — protection *and* participation [24].

Implementation: one `Density` enum (`kid`, `teen`, `adult`) multiplying type and
target size and hiding secondary chrome. One theme, three settings — no separate
"kids mode" palette, which is how you tell a 12-year-old they are a baby.

---

## 6. Accessibility and inclusion

**Dyslexia.** The British Dyslexia Association asks for sans-serif, a 12–14 pt
minimum, generous line spacing, left alignment, no justification and no long
all-caps runs [25]. Figtree 15/1.45 is close; the reading view goes 16/1.5.
All-caps stays in the eyebrow, ≤4 words.

**Text-to-speech.** Android's `TextToSpeech` runs on-device, so "Listen" works
with the radio off [26]. A speaker on every Tutor section and Assess question is
the highest-leverage accessibility feature here — low-vision students, struggling
readers, anyone on a bus.

**Languages.** Federal policy makes English the sole medium of instruction, so
content stays English; the *chrome* — buttons, empty states, errors — ships in
English, Nigerian Pidgin, Hausa, Yoruba and Igbo. BBC's 2016 launch of BBC Pidgin
alongside 11 other services is commercial proof that Pidgin is an audience, not a
gesture [27]. Yoruba and Igbo need `ọ ẹ ṣ ʼ` and tone marks; Figtree may not
carry them, so `fontFamilyFallback` needs a Noto face — Noto covers 1,000+
languages across 150+ scripts [28].

**Low vision, one hand.** Text scale to 2.0× without clipping; `Semantics` on
every icon-only control; focus order matching visual order; primaries inside the
bottom 200 dp.

**Reduce motion.** Read `MediaQuery.disableAnimations` and drop to cross-fades;
90 Hz makes motion look better and motion sickness worse.

---

## 7. Motion that reads as premium and costs nothing

Animate `transform` and `opacity` only. Both composite on the GPU; `height`,
`width`, `padding` and `color` force layout or repaint every frame. Flutter's
guidance is explicit that `saveLayer()` is expensive and forces a render-target
switch [29] — hence `BackdropFilter`, `ImageFiltered` and `ShaderMask` are banned
here, not merely discouraged.

Durations come from Material: ~300 ms mobile, 225 entering, 195 exiting, past 400
feels slow [30]. `C.fast` (150) is tap feedback, `C.base` (240) the standard
enter; `C.slow` (420) and `C.slower` (700) belong only to `CelebrateBanner`. A
transition still running at 400 ms is a bug.

The vocabulary, all cheap:

- **Shared element** card → lesson, 240 ms, `C.curve`.
- **Fade-through** on tab switch, 150 out / 240 in.
- **Stagger** 30 ms per item, capped at 6 — past six it reads slow.
- **Skeleton pulse**, 900 ms, opacity only.
- **Press scale** to 0.97, 90 ms down, 150 up.
- **Celebrate**: mint banner, 24 dp slide, 240 ms, tap-skippable.

Flutter's implicit animations cover all six without an `AnimationController` [31].
No particles, no blur, no shaders, no `InkSparkle` — `InkRipple` only.

---

## 8. Tokens, components, screens

### 8.1 Tokens

| Group | Token | Light | Dark |
|---|---|---|---|
| Surface | `bg` / `surface` | `#F6F7FF` / `#FFFFFF` | `#0E0F1F` / `#191A33` |
| | `line` | `#E1E2F0` | `#2D2F52` |
| Text | `fg` / `muted` | `#15152E` / `#5B5B78` | `#EEF0FF` / `#A9ABCB` |
| Brand | `blue` | `#3B3BF5` | `#A0A0FF` |
| | `pink` `sun` `mint` | `#FF6FA5` `#FFCF33` `#5FDDB0` | same |
| Tint | `blueTint` / `Deep` | `#DDE0FF` / `#262A6B` | same |
| | `pinkTint` / `Deep` | `#FFDAE8` / `#4F2339` | same |
| | `sunTint` / `Deep` | `#FFF0B8` / `#4A3E12` | same |
| | `mintTint` / `Deep` | `#CFF7E7` / `#184638` | same |
| Space | `s4 … s64` | 4 / 8 / 12 / 16 / 24 / 32 / 48 / 64 | — |
| Radius | `rSm` `rMd` `rLg` `rXl` | 10 / 16 / 24 / 32 | — |
| | `leaf(r, soft)` | one corner at `r × 0.25` | — |
| Type | display / text | Bricolage Grotesque 800 / Figtree 400·600·700 | — |
| | scale | 40 / 32 / 24 / 18 / 15 / 13.5 / 11 | — |
| Motion | `fast` / `base` | 150 ms / 240 ms | — |
| | `curve` | `cubic-bezier(.2,.8,.2,1)` | — |
| Elevation | `shadow` | none; 1 px `line` | none; 1 px `line` |
| Opacity | `disabled` / `scrim` | 0.38 / 0.48 | 0.38 / 0.60 |

### 8.2 The twelve components

1. **`LeafCard`** — `surface`, `leaf(24)`, 1 px `line`, no shadow.
2. **`ClubCard`** — tone tile, title (2 lines), meta, `MeterBar`.
3. **`LessonTile`** — `ModeChip`, title, duration.
4. **`ModeChip`** — 28 dp pill, `toneTint` fill, `toneTintDeep` text, icon + word.
5. **`Avatar`** — 40 dp, initials, tone hashed from user id.
6. **`MeterBar`** — 6 dp, 999 radius, tone on `chip`.
7. **`SectionHeader`** — eyebrow, h3, "See all".
8. **`Skeleton` / `ClubCardSkeleton`** — layout-true, opacity-pulsed, no gradient.
9. **`EmptyState`** — 96 dp leaf art, one sentence, one button.
10. **`OfflineStrip`** — 32 dp, `sunTint`, clock, "Saved — will send".
11. **`ChatBubble` / `RichBubble`** — WhatsApp geometry, one CTA max.
12. **`BottomBar`** — 5 destinations, 56 dp, dot badge above 9.

`Pill`, `StatTile`, `CelebrateBanner` and `SparkBars` are variants.

### 8.3 Explore

```
┌────────────────────────────────┐
│ Hi, Ada            🔔  ◉       │  h2 + bell + avatar
│ SS1 · Greensprings             │  bodySm, muted
│ [ Search subjects…        ]    │  48dp, stadium
│ Continue                       │  SectionHeader
│ ╭──────────────────────────╮   │
│ │ MTH  Tutor      ▓▓▓░ 70% │   │  resume card
│ │ Quadratics · 4 min left  │   │
│ ╰──────────────────────────╯   │
│ Your clubs          See all    │
│ ╭────╮ Maths        ● 3 new   │
│ │ AD │ Mr Adeyemi             │
│ ╰────╯ 09:14                  │
│ ╭────╮ Chemistry    ✓ done    │
│ │ KO │ Ms Okafor              │
│ ╰────╯ Yesterday              │
├────────────────────────────────┤
│  ⌂     ◎      ✎      ▤     ☺  │  56dp, 5 tabs
│ Home  Explore Lesson Log  Me   │
└────────────────────────────────┘
```

### 8.4 Lesson — Tutor / Imagine / Assess

```
┌────────────────────────────────┐
│ ‹   MTH · Tutor       🔊   ⋮   │
│ ▓▓▓▓▓▓▓▓▓░░░░░  3 of 5         │  MeterBar, no timer
├────────────────────────────────┤
│ Part 3 — Completing the square │  h2
│                                │
│ A quadratic like x² + 6x + 5   │  body 16/1.5
│ can be rewritten as a perfect  │
│ square plus a constant.        │
│                                │
│ ┌────────────────────────────┐ │
│ │ x² + 6x + 5                │ │  sun tint,
│ │ = (x + 3)² − 4             │ │  worked example
│ └────────────────────────────┘ │
│                                │
│ [ Got it ]      [ I'm stuck ]  │  one primary
└────────────────────────────────┘
```

The three modes share the shell and differ only in the body: **Tutor** is a
scroll with one check; **Imagine** a manipulable canvas with one "what happens
if…" prompt; **Assess** one question per screen with a persistent "Ask for a
hint", recorded and shown to the teacher per the AssistLevel rule.

### 8.5 Logbook

```
┌────────────────────────────────┐
│ Logbook                    ⚙   │
│ 14 entries · Term 1            │
│ [ All ] [ Maths ] [ Chem ]     │  32dp chips
│ ── This week ──                │
│ ╭──────────────────────────╮   │
│ │ MTH  Quadratics    ✓ 8/10│   │  teacher's mark
│ │ “Good method, check Q4.” │   │
│ │ 18 Oct · verified        │   │  mint dot
│ ╰──────────────────────────╯   │
│ ╭──────────────────────────╮   │
│ │ CHS  Acids         ◷ draft│  │  AI draft pending
│ │ Waiting for Ms Okafor    │   │
│ ╰──────────────────────────╯   │
└────────────────────────────────┘
```

Verified entries carry a mint dot and the teacher's mark; drafts a sun clock and
the word "draft". Never colour alone.

### 8.6 Paywall

```
┌────────────────────────────────┐
│ ✕                              │
│         ╭────────╮             │  leaf(32) tone art
│         │  MTH   │             │
│         ╰────────╯             │
│ Your class, all term           │  h1 32
│                                │
│ ✓ Every lesson, no limits      │  body, 3 rows max
│ ✓ Teacher marks in 48 hours    │
│ ✓ Works offline                │
│                                │
│ ₦— per class / year            │  price, not per pupil
│ Billed to the school           │  bodySm, muted
│ [ Ask your school ]            │  one primary
│ Already have a code?           │  text button
└────────────────────────────────┘
```

The paywall never says "per student": the price is per class per year, and the
CTA is "ask your school" — the buyer is the school, not a 13-year-old with no
card.

---

## 9. Ten UI changes to make to Clubes now, ranked by impact

1. **Ship `OfflineStrip` and the four-state contract.** Every screen assumes
   success; on a 45.5 %-penetration prepaid network that is the most frequent
   failure [1].
2. **Make pink and sun fills, never text on light.** Both fail AA at 2.6:1 and
   1.5:1 [19]; one theme line, the widest payoff.
3. **Replace every spinner with a layout-true skeleton.** Spinners hide
   structure; skeletons teach it.
4. **Add the `Density` enum.** 56 dp and +8 % type for the 10–12 band [16].
5. **Put a speaker button on every Tutor section and Assess question.**
   On-device `TextToSpeech`, offline, three audiences at once [26].
6. **Make the chat's rich bubble the primary lesson entry point.** One CTA, and
   the only surface a WhatsApp-native student already understands.
7. **Asymmetric read receipts.** Mentor sees; student does not — what makes the
   chat safe at 13.
8. **Cap motion at 240 ms**, reserving 420/700 ms for `CelebrateBanner`.
9. **Add a Noto `fontFamilyFallback`** for `ọ ẹ ṣ ʼ` [28].
10. **Kill the two-column club grid below 600 dp.** At 360 dp it yields 164 dp
    cards with truncating titles.

---

## Sources

1. DataReportal, *Digital 2026: Nigeria* — https://datareportal.com/reports/digital-2026-nigeria
2. Statista, *Leading social media platforms in Nigeria, Q3 2025* — https://www.statista.com/statistics/1176101/leading-social-media-platforms-nigeria
3. StatCounter, *Browser market share Nigeria* — https://gs.statcounter.com/browser-market-share/all/nigeria
4. StatCounter, *Mobile OS market share Nigeria* — https://gs.statcounter.com/os-market-share/mobile/nigeria
5. Opera, *Opera Mini data savings* — https://www.opera.com/mini
6. BusinessDay, *Data prices after the January 2025 tariff change* — https://businessday.ng/technology/article/consumers-pay-65-22-more-for-1gb-of-data-after-tariff-hike/
7. Coursera, *Course catalogue card layout* — https://www.coursera.org/courses
8. Udemy, *Course badges* — https://support.udemy.com/hc/en-us/articles/229604968
9. NN/g, *Dark Mode vs. Light Mode* — https://www.nngroup.com/articles/dark-mode/
10. WhatsApp, *About read receipts* — https://faq.whatsapp.com/665919625497015
11. WhatsApp, *Voice messages* — https://faq.whatsapp.com/1015087688915260
12. WhatsApp, *Groups* — https://www.whatsapp.com/groups
13. WhatsApp, *Group admin settings* — https://faq.whatsapp.com/383282077948485
14. Xiaomi, *Redmi 13C specifications* — https://www.mi.com/global/product/redmi-13c/specs/
15. NN/g, *Touch Targets on Touchscreens* — https://www.nngroup.com/articles/touch-target-size/
16. NN/g, *Design for Kids Based on Their Stage of Physical Development* — https://www.nngroup.com/articles/children-ux-physical-development/
17. NN/g, *Progressive Disclosure* — https://www.nngroup.com/articles/progressive-disclosure/
18. Flutter, *`MediaQueryData.textScaler`* — https://api.flutter.dev/flutter/widgets/MediaQueryData/textScaler.html
19. W3C, *WCAG 2.2 SC 1.4.3 Contrast (Minimum)* — https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html
20. NN/g, *UX Design for Children (Ages 3–12), 4th ed.* — https://www.nngroup.com/reports/children-on-the-web
21. NN/g, *Children's UX: Usability Issues in Designing for Young People* — https://www.nngroup.com/articles/childrens-websites-usability-issues/
22. NN/g, *Cognitive Considerations When Designing for Kids* — https://www.nngroup.com/articles/children-ux-cognitive-development/
23. Google Play, *Families policy requirements* — https://support.google.com/googleplay/android-developer/answer/9893335
24. UNICEF, *The State of the World's Children 2017* — https://www.unicef.org/reports/state-worlds-children-2017
25. British Dyslexia Association, *Dyslexia-friendly style guide* — https://www.bdadyslexia.org.uk/advice/employers/creating-a-dyslexia-friendly-workplace/dyslexia-friendly-style-guide
26. Android, *`TextToSpeech`* — https://developer.android.com/reference/android/speech/tts/TextToSpeech
27. BBC, *BBC launches Pidgin and 11 other language services* — https://www.bbc.com/news/world-africa-37574056
28. Google Fonts, *Noto* — https://fonts.google.com/noto
29. Flutter, *Performance best practices* — https://docs.flutter.dev/perf/best-practices
30. Material 3, *Duration & easing* — https://m3.material.io/styles/motion/duration-easing
31. Flutter, *Implicit animations* — https://docs.flutter.dev/ui/animations/implicit-animations
32. Material 3, *Navigation bar* — https://m3.material.io/components/navigation-bar/overview
33. Android, *Grids and units (dp/sp)* — https://developer.android.com/design/ui/mobile/guides/layouts/grids
34. GSMA, *Accelerating Smartphone Adoption in Africa* — https://www.gsma.com/solutions-and-impact/connectivity-for-good/mobile-for-development/programme/digital-inclusion/
