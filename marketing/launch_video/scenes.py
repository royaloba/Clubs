"""Scene renderer — feature reel cut.

19.7 s, 1080x1920, 140 BPM, no voice-over.

Every feature beat is a real screenshot of the app (captured from the
Flutter widgets by test/capture/marketing_capture_test.dart) under a thin
caption band. The band carries two short lines: what the feature is, and
what it solves. Nothing else is on screen.
"""

import math
import random

from PIL import Image, ImageDraw

import gfx as G
import shots as S
from gfx import (Cv, F, px, seg, lerp, lerp_col, clamp01, e_out, e_in, e_io,
                 e_back, card, pill, label, rule, circle, check, icon,
                 draw_value, paste, text_layer, new_layer, logo_mark, W, H,
                 BLUE, BLUE_D, BLUE_T, PINK, PINK_D, PINK_T, SUN, SUN_D,
                 SUN_T, MINT, MINT_D, MINT_T, INK, INK_SOFT, MUTED, PAPER,
                 WHITE, LINE, F_XB, F_B, F_SB, F_BB, F_M, F_R)
import timeline as TL

BAND = 360                 # caption band height
INSET = 24                 # screenshot card inset
SHOT_TOP = BAND

FEATURES = [
    # shot name,      focus, big line,           what it solves,             tone
    ("mark_work",     0.00, "Snap the page",    "the mark is drafted",       BLUE),
    ("mentor_ingest", 0.00, "Drop in a PDF",    "a lesson comes back",       MINT_D),
    ("chat",          0.04, "It teaches",       "it doesn't just answer",    PINK_D),
    ("logbook",       0.00, "A record",         "not a streak",              SUN_D),
    ("dashboard",     0.00, "See who's behind", "while there's still time",  BLUE),
]


# ------------------------------------------------------------------ utils
def ink_at(p, col=INK):
    return lerp_col(PAPER, col, clamp01(p))


def slam(cv, t, t0, lines, cy, size=76, gap=1.02, d=0.16, path=F_XB,
         marker=None):
    """A caption block that punches in and settles."""
    p = seg(t, t0, t0 + d)
    if p <= 0:
        return
    sc = lerp(0.82, 1.0, e_back(p, 2.0))
    al = clamp01(p * 2.4)
    dy = (1 - e_out(p)) * 22
    mp = None
    if marker:
        mp = {0: {i: seg(t, s, s + dur) for i, (s, dur) in marker.items()}}
    lay = text_layer(lines, size, path, gap, 0.0, mp)
    paste(cv, lay, W / 2, cy + dy, scale=sc, alpha=al)


def paste_shot(cv, im, top=BAND, x=INSET, r=44):
    """The screenshot as a card: inset, rounded, with a real shadow."""
    wd = im.width / G.SS
    hd = im.height / G.SS
    card(cv, x, top, wd, hd, r=r, fill=WHITE, shadow=True, blur=26,
         sh_alpha=58, dy=14)
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle(
        [0, 0, im.width - 1, im.height - 1], radius=px(r), fill=255)
    cv.img.paste(im, (px(x), px(top)), m)


def progress(cv, t, upto, y=46):
    """Five segments: the reel's place in the set."""
    n = 5
    gap = 12
    total = 700
    sw = (total - gap * (n - 1)) / n
    x0 = W / 2 - total / 2
    for i in range(n):
        x = x0 + i * (sw + gap)
        cv.d.rounded_rectangle([px(x), px(y), px(x + sw), px(y + 6)],
                               radius=px(3), fill=(214, 216, 233))
        f = clamp01(upto - i)
        if f > 0:
            cv.d.rounded_rectangle([px(x), px(y), px(x + sw * f), px(y + 6)],
                                   radius=px(3), fill=INK)


def caption_band(cv, t, big, small, tone, t0, fill_upto):
    progress(cv, t, fill_upto)
    slam(cv, t, t0, [[(big, "ink")]], 198, 78)
    q = seg(t, t0 + 0.07, t0 + 0.23)
    if q > 0:
        lay = text_layer([[(small, "muted")]], 40, F_SB, 1.0)
        paste(cv, lay, W / 2, 282 + (1 - e_out(q)) * 14, alpha=clamp01(q * 2.4))


def exercise_page(cv, x, y, w, h, r=22):
    card(cv, x, y, w, h, r=r, fill=(253, 252, 248), shadow=True, blur=26,
         sh_alpha=64, dy=16)
    d = cv.d
    d.line([(px(x + w * 0.14), px(y + 10)), (px(x + w * 0.14), px(y + h - 10))],
           fill=(236, 176, 176), width=px(2))
    n = 11
    for i in range(n):
        yy = y + 44 + i * (h - 70) / n
        d.line([(px(x + 18), px(yy)), (px(x + w - 18), px(yy))],
               fill=(214, 222, 240), width=px(1.4))
    rnd = random.Random(11)
    for i in range(9):
        yy = y + 52 + i * (h - 84) / 9
        x0 = x + w * 0.17
        x1 = x + w * (0.52 + rnd.random() * 0.36)
        pts = []
        for s in range(27):
            u = s / 26
            xx = lerp(x0, x1, u)
            amp = 6 + 5 * math.sin(u * 9 + i)
            pty = yy - abs(math.sin(u * 22 + i * 3)) * amp * 0.8 + math.sin(u * 6) * 2
            pts.append((px(xx), px(pty)))
        d.line(pts, fill=(46, 48, 92), width=px(2.6), joint="curve")


# ------------------------------------------------------------------ scenes
def s_hook(cv, t):
    """The problem, in four words and one object."""
    q = seg(t, 0.00, 0.16)
    if q <= 0:
        return
    al = clamp01(q * 2.4)

    lay = new_layer(W, H)
    exercise_page(lay, 150, 980, 780, 900)
    paste(cv, lay, W / 2, H / 2, scale=lerp(0.94, 1.0, e_out(q)), alpha=al,
          rot=-2.4)

    slam(cv, t, 0.00, [[("200 books.", "ink")]], 620, 132)
    slam(cv, t, 0.10, [[("one", "soft"), ("weekend.", "hi")]], 780, 132,
         marker={1: (0.26, 0.30)})


def s_feature(cv, t, i):
    shot_name, focus, big, small, tone = FEATURES[i]
    w = W - 2 * INSET
    h = H - BAND + 70
    paste_shot(cv, S.shot(shot_name, focus, w, h))
    caption_band(cv, t, big, small, tone, 0.0, fill_upto=i + clamp01(t / 2.4))


def s_mark(cv, t):
    s_feature(cv, t, 0)


def s_lesson(cv, t):
    s_feature(cv, t, 1)


def s_chat(cv, t):
    s_feature(cv, t, 2)


def s_logbook(cv, t):
    s_feature(cv, t, 3)


def s_class(cv, t):
    s_feature(cv, t, 4)


def s_price(cv, t):
    progress(cv, t, 5)
    p = seg(t, 0.00, 0.20)
    if p <= 0:
        return
    sc = lerp(0.80, 1.0, e_back(p, 2.1))
    al = clamp01(p * 2.4)
    lay = new_layer(W, 280)
    f = F(F_XB, 156)
    sym_w = f.getlength("₦") / G.SS
    gap = 156 * 0.15
    num = "25,000"
    total = sym_w + gap + f.getlength(num) / G.SS
    x0 = W / 2 - total / 2
    lay.d.text((px(x0), px(200)), "₦", font=f, fill=INK, anchor="ls")
    lay.d.text((px(x0 + sym_w + gap), px(200)), num, font=f, fill=INK, anchor="ls")
    paste(cv, lay, W / 2, 800, scale=sc, alpha=al)

    slam(cv, t, 0.10, [[("per", "soft"), ("class.", "ink")]], 1010, 74, path=F_B)
    slam(cv, t, 0.16, [[("per", "soft"), ("year.", "ink")]], 1100, 74, path=F_B)
    q = seg(t, 0.34, 0.54)
    if q > 0:
        lay = text_layer([[("not per student", "muted")]], 42, F_SB, 1.0)
        paste(cv, lay, W / 2, 1210, alpha=clamp01(q * 2.4))


def s_end(cv, t):
    q = seg(t, 0.00, 0.20)
    if q <= 0:
        return
    al = clamp01(q * 2.4)
    s = lerp(0.55, 1.0, e_back(q, 2.0))

    lay = new_layer(W, 420)
    logo_mark(lay, W / 2, 210, 320)
    paste(cv, lay, W / 2, 740, scale=s, alpha=al, rot=(1 - e_out(q)) * 10)

    slam(cv, t, 0.10, [[("CLUBES", "ink")]], 1046, 100)
    q2 = seg(t, 0.24, 0.44)
    if q2 > 0:
        lay = text_layer([[("The teacher decides.", "soft")]], 44, F_SB, 1.0)
        paste(cv, lay, W / 2, 1150, alpha=clamp01(q2 * 2.4))


SCENE_FN = {
    "hook": s_hook, "mark": s_mark, "lesson": s_lesson, "chat": s_chat,
    "logbook": s_logbook, "class": s_class, "price": s_price, "end": s_end,
}
