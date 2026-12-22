# CLUBES — Launch Film · Cut Sheet

**Runtime** 19.7 s · **1080×1920** · 30 fps · **140 BPM** · **no voice-over**
**Format** silent-first feature reel. The on-screen copy is the script.
**Music** synthesised in `audio.py` — no library track, no licensing.

Every frame of product is a **real screenshot** of the app, captured from
the Flutter widgets by `test/capture/marketing_capture_test.dart`. There
are no redrawn mockups. If a screen changes, re-run the capture and the
film follows.

---

## 1. Edit decision list

Every cut lands on a downbeat. Six beats per feature = 2.57 s.

| Time | Beat | Picture | On screen | What it solves | Sound |
|---|---|---|---|---|---|
| 0.00 | 0 | Exercise page, tilted, running off the bottom | **200 books.** | The teacher's actual weekend | Impact, kick starts |
| 0.86 | 2 | — | **one weekend.** (highlighter) | — | Riser builds |
| 1.71 | 4 | `mark_work.png` — the real Mark work screen | **Snap the page**<br>the mark is drafted | Marking time. No typing, ever. | Whoosh, full drop |
| 4.29 | 10 | `mentor_ingest.png` — the real Draft a lesson screen | **Drop in a PDF**<br>a lesson comes back | Lesson planning from zero | Whoosh |
| 6.86 | 16 | `chat.png` — the real club chat | **It teaches**<br>it doesn't just answer | The answer-machine problem | Whoosh |
| 9.43 | 22 | `logbook.png` — the real Logbook | **A record**<br>not a streak | Parents and teachers can't see the work | Whoosh |
| 12.00 | 28 | `dashboard.png` — the real Class overview | **See who's behind**<br>while there's still time | No visibility until the exam | Whoosh |
| 14.57 | 34 | Paper, no product | **₦25,000**<br>per class. per year.<br>not per student | Cost, and who pays | Riser, impact |
| 17.14 | 40 | The real mark: three overlapping circles | **CLUBES**<br>The teacher decides. | The position in four words | Bell, drums out |

**Progress bar** at the top of every feature frame: five segments, filling
as the reel advances. It tells the viewer how much is left, which is the
cheapest retention device in a short-form ad.

---

## 2. Why there is no voice-over

- **Most short-form is watched on mute.** The copy has to carry the film
  on its own, so it is written as the script rather than as a transcript
  of one. A VO on top of this would be a second, competing read of the
  same six words.
- **A VO dates the film.** A synthesised voice sounds cheap, and a real
  voice needs re-recording every time a screen changes. The screenshots
  and the type can be updated independently.
- **The music does the pacing.** 140 BPM, a cut every six beats, an
  impact on every section change. That is the rhythm a VO would fight.

If a VO is ever added, read the on-screen copy and nothing else. Do not
add a second sentence per beat — two reads of one idea is the fastest way
to make 19 seconds feel like 40.

---

## 3. The five features, and the complaint each answers

Source: `research/r2-04-user-pain-points.md` §2.

| Feature | Screen | Complaint it answers | # |
|---|---|---|---|
| Mark work | `mark_work_screen.dart` | "The app cannot see their real work. It marks a multiple-choice tap, not the exercise book." | 3, §3.3 |
| Draft a lesson | `mentor_ingest_screen.dart` | "The AI made the teacher's job harder — generic output that has to be checked line by line." | 22 |
| Club chat | `chat_screen.dart` | "The AI just gives me the answer." | 6 |
| Logbook | `logbook_screen.dart` | "I can't tell if my child did anything." | 13 |
| Class overview | `teacher_dashboard_screen.dart` | "The app is for JSS but the scheme is SS2." — and no coverage view at all | 17 |

The price beat answers **#9 and #16** — subscription traps and dollar
pricing. The end card answers the whole category: *the teacher decides.*

---

## 4. What is deliberately not in it

- **No students on camera.** The film contains no people at all, which
  removes the consent and NDPA question entirely.
- **No "revolutionary", "AI-powered", "game-changing".** The category is
  drowning in it and a head teacher has stopped reading.
- **No device claim.** An earlier cut carried a "runs on a Redmi 13C"
  badge. It is true and it belongs in the pitch deck, but in a 19-second
  ad it reads as a disclaimer and it slows the last beat. Cut.
- **No exam-pass promise.** The film says what the tool does, not what a
  student will score.
- **No free-trial CTA.** The price *is* the CTA. "Ask your school" is the
  landing page's job.

---

## 5. Sound design

| Cue | Time | What |
|---|---|---|
| Impact + kick | 0.00 | No intro. The first frame is already moving. |
| Riser | 0.00 → 1.71 | Under the hook |
| Whoosh | every cut | 0.18 s before each feature |
| Full drop | 1.71 | Hats, clap and bass enter together |
| Riser + impact | 14.57 | The price |
| Bell, drums out | 17.14 | The logo |
| Fade | 19.30 → 19.71 | −6 dB out |

Master: −1.7 dBTP, −14.4 LUFS mean. The headroom is deliberate —
platforms normalise up, and a hot master distorts after their limiter.

---

## 6. Re-cutting it

```bash
# 1. re-capture the real UI after a screen change
flutter test --update-goldens test/capture/marketing_capture_test.dart

# 2. preview stills
cd marketing/launch_video && python render.py stills 2.0 5.0 8.0

# 3. full render + encode
python audio.py && python render.py par 4
```

To change what a feature says, edit `FEATURES` at the top of `scenes.py`:

```python
("mark_work", 0.00, "Snap the page", "the mark is drafted", BLUE),
#  shot         focus  big line        what it solves        tone
```

`focus` picks the vertical crop of the screenshot (0 = top of the screen,
1 = bottom). Use it when the interesting part of a screen is not its
header.

---

## 7. Accessibility

- Captions ship as `clubes_launch.srt`, timed to the on-screen copy.
- The film is legible with the sound off by design — that is the point.
- Contrast: ink `#15152E` on paper `#F6F7FF` is 15.9:1; muted `#5B5B78`
  on the same paper is 6.1:1. Both clear WCAG AA at the sizes used.
