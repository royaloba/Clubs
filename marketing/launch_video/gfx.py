"""Drawing primitives for the Clubes launch film.

Everything is authored in 1080x1920 design units and drawn on a
supersampled canvas (SS=2) which is downsampled at the end, so type and
rounded corners stay clean.

The visual system is the one in the reference clip: a near-white paper
canvas, heavy black display type, a highlighter marker behind the one
word that matters, and floating white UI cards with soft shadows.
"""

import os
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter

SS = 2
W, H = 1080, 1920

# ---- brand palette (lib/core/theme/clubes_theme.dart) ------------------
BLUE = (59, 59, 245)
BLUE_D = (42, 42, 201)
BLUE_T = (221, 224, 255)
PINK = (255, 111, 165)
PINK_D = (198, 40, 105)
PINK_T = (255, 218, 232)
SUN = (255, 207, 51)
SUN_D = (150, 96, 0)
SUN_T = (255, 240, 184)
MINT = (95, 221, 176)
MINT_D = (14, 122, 90)
MINT_T = (207, 247, 231)
INK = (21, 21, 46)
INK_SOFT = (58, 58, 92)
MUTED = (91, 91, 120)
PAPER = (246, 247, 255)
WHITE = (255, 255, 255)
LINE = (225, 226, 240)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FD = os.path.join(ROOT, "assets", "fonts")
F_XB = os.path.join(FD, "BricolageGrotesque-ExtraBold.ttf")
F_B = os.path.join(FD, "BricolageGrotesque-Bold.ttf")
F_SB = os.path.join(FD, "Figtree-SemiBold.ttf")
F_BB = os.path.join(FD, "Figtree-Bold.ttf")
F_M = os.path.join(FD, "Figtree-Medium.ttf")
F_R = os.path.join(FD, "Figtree-Regular.ttf")

_fonts = {}


def F(path, size):
    key = (path, round(size, 1))
    f = _fonts.get(key)
    if f is None:
        f = ImageFont.truetype(path, max(1, int(round(size * SS))))
        _fonts[key] = f
    return f


def px(v):
    return int(round(v * SS))


# ---- easing -----------------------------------------------------------
def clamp01(p):
    return 0.0 if p < 0 else (1.0 if p > 1 else p)


def seg(t, a, b):
    if b <= a:
        return 1.0 if t >= b else 0.0
    return clamp01((t - a) / (b - a))


def lerp(a, b, p):
    return a + (b - a) * p


def lerp_col(a, b, p):
    p = clamp01(p)
    return tuple(int(round(a[i] + (b[i] - a[i]) * p)) for i in range(3))


def e_out(p):
    return 1 - (1 - p) ** 3


def e_out5(p):
    return 1 - (1 - p) ** 5


def e_in(p):
    return p ** 3


def e_io(p):
    return 3 * p * p - 2 * p * p * p


def e_back(p, s=1.9):
    p = p - 1
    return 1 + (s + 1) * p ** 3 + s * p ** 2


def e_elastic(p):
    if p <= 0:
        return 0.0
    if p >= 1:
        return 1.0
    return 2 ** (-9 * p) * math.sin((p * 10 - 0.75) * (2 * math.pi / 3)) + 1


# ---- canvas -----------------------------------------------------------
_BG = None


def bg_image():
    """Paper with a faint dot grid. Built once, copied per frame."""
    global _BG
    if _BG is None:
        im = Image.new("RGB", (W * SS, H * SS), PAPER)
        d = ImageDraw.Draw(im)
        step = 48
        for yy in range(24, H, step):
            for xx in range(24, W, step):
                d.ellipse([px(xx - 1.5), px(yy - 1.5), px(xx + 1.5), px(yy + 1.5)],
                          fill=(223, 225, 242))
        _BG = im
    return _BG


class Cv:
    def __init__(self, bg=None):
        if bg is None:
            self.img = bg_image().copy()
        else:
            self.img = Image.new("RGB", (W * SS, H * SS), bg)
        self.d = ImageDraw.Draw(self.img)

    def done(self):
        return self.img.resize((W, H), Image.LANCZOS)


# ---- shadows ----------------------------------------------------------
_shcache = {}


def _shadow(w, h, r, blur, alpha):
    key = (w, h, r, blur, alpha)
    s = _shcache.get(key)
    if s is not None:
        return s
    pad = int(blur * SS * 2.2)
    im = Image.new("L", (px(w) + pad * 2, px(h) + pad * 2), 0)
    dd = ImageDraw.Draw(im)
    dd.rounded_rectangle(
        [pad, pad, pad + px(w), pad + px(h)], radius=px(r), fill=alpha
    )
    im = im.filter(ImageFilter.GaussianBlur(blur * SS * 0.55))
    s = (im, pad)
    _shcache[key] = s
    return s


def card(cv, x, y, w, h, r=34, fill=WHITE, outline=None, ow=2,
         shadow=True, alpha=255, blur=22, sh_alpha=46, dy=10):
    if shadow:
        im, pad = _shadow(w, h, r, blur, sh_alpha)
        layer = Image.new("RGBA", im.size, (21, 21, 46, 255))
        layer.putalpha(im)
        cv.img.paste(layer, (px(x) - pad, px(y + dy) - pad), layer)
    d = cv.d
    if alpha >= 255:
        d.rounded_rectangle([px(x), px(y), px(x + w), px(y + h)],
                            radius=px(r), fill=fill,
                            outline=outline, width=px(ow) if outline else 0)
    else:
        lay = Image.new("RGBA", (px(w) + 4, px(h) + 4), (0, 0, 0, 0))
        dd = ImageDraw.Draw(lay)
        f = fill + (alpha,)
        o = (outline + (alpha,)) if outline else None
        dd.rounded_rectangle([2, 2, px(w) + 2, px(h) + 2], radius=px(r),
                             fill=f, outline=o, width=px(ow) if outline else 0)
        cv.img.paste(lay, (px(x), px(y)), lay)


def leaf(size, r=None, sharp="tr", color=BLUE):
    """The brand's asymmetric 'leaf' squircle as an RGBA tile."""
    r = size * 0.30 if r is None else r
    s = px(size)
    m = Image.new("L", (s, s), 0)
    dd = ImageDraw.Draw(m)
    rr = px(r)
    dd.rounded_rectangle([0, 0, s - 1, s - 1], radius=rr, fill=255)
    # sharpen one corner
    if sharp == "tr":
        dd.rectangle([s - rr, 0, s, rr], fill=255)
    elif sharp == "bl":
        dd.rectangle([0, s - rr, rr, s], fill=255)
    out = Image.new("RGBA", (s, s), color + (255,))
    out.putalpha(m)
    return out


def logo_mark(cv, cx, cy, size, color=BLUE, glyph=WHITE, p=1.0):
    """The real Clubes mark: three overlapping circles, blue / pink / sun,
    multiplied where they overlap. Mirrors lib/core/widgets/clubes_logo.dart
    (a 38x30 viewBox, r=11, centres at x=11,19,27)."""
    from PIL import ImageChops
    w = size
    h = size * 30.0 / 38.0
    tw, th = px(w), px(h)
    s = w / 38.0
    r = 11.0 * s
    cyy = h / 2
    tile = Image.new("RGB", (tw, th), (255, 255, 255))
    mask = Image.new("L", (tw, th), 0)
    for i, (x, col) in enumerate(((11.0, BLUE), (19.0, PINK), (27.0, SUN))):
        lay = Image.new("RGB", (tw, th), (255, 255, 255))
        ImageDraw.Draw(lay).ellipse(
            [px(x * s - r), px(cyy - r), px(x * s + r), px(cyy + r)], fill=col)
        m = Image.new("L", (tw, th), 0)
        ImageDraw.Draw(m).ellipse(
            [px(x * s - r), px(cyy - r), px(x * s + r), px(cyy + r)], fill=255)
        if i == 0:
            tile = lay
        else:
            tile = ImageChops.multiply(tile, lay)
        mask = ImageChops.lighter(mask, m)
    tile.putalpha(mask)
    cv.img.paste(tile, (px(cx - w / 2), px(cy - h / 2)), tile)


# ---- type -------------------------------------------------------------
STYLE = {
    "ink": (INK, None),
    "soft": (INK_SOFT, None),
    "muted": (MUTED, None),
    "blue": (BLUE, None),
    "blueD": (BLUE_D, None),
    "pink": (PINK_D, None),
    "mint": (MINT_D, None),
    "sun": (SUN_D, None),
    "white": (WHITE, None),
    "hi": (INK, SUN),
    "hi_blue": (BLUE_D, SUN),
    "hi_pink": (PINK_D, PINK_T),
    "hi_mint": (MINT_D, MINT_T),
    "hi_sun": (INK, SUN),
    "mark_blue": (WHITE, BLUE),
}


def _tw(cv, s, font, tracking=0.0):
    if not s:
        return 0.0
    if tracking == 0:
        return cv.d.textlength(s, font=font) / SS
    w = 0.0
    for ch in s:
        w += cv.d.textlength(ch, font=font) / SS + tracking
    return w - tracking


def token_width(cv, tk, font, tracking=0.0):
    return _tw(cv, tk[0], font, tracking)


def draw_line(cv, cx, baseline, tokens, font, tracking=0.0,
              marker_p=None, marker_dy=0.0, scale=1.0, alpha=1.0):
    """Draw one centred line of styled tokens on a shared baseline.

    tokens: list of (text, style_key)
    marker_p: dict {index: 0..1} reveal progress for the marker behind a token
    """
    if not tokens:
        return 0.0
    space = _tw(cv, " ", font, tracking)
    widths = [token_width(cv, tk, font, tracking) for tk in tokens]
    total = sum(widths) + space * (len(tokens) - 1)
    x = cx - total / 2
    size = font.size / SS

    for i, tk in enumerate(tokens):
        text, sk = tk
        col, mk = STYLE.get(sk, STYLE["ink"])
        w = widths[i]

        if mk is not None:
            p = 1.0 if marker_p is None else marker_p.get(i, 1.0)
            if p > 0.001:
                mx0 = x - size * 0.06
                mw = (w + size * 0.14) * e_out(clamp01(p))
                my0 = baseline - size * 0.72 + marker_dy
                my1 = baseline + size * 0.22 + marker_dy
                r = (my1 - my0) * 0.30
                lay = Image.new("RGBA", (px(mw) + 6, px(my1 - my0) + 6), (0, 0, 0, 0))
                dd = ImageDraw.Draw(lay)
                dd.rounded_rectangle([3, 3, px(mw) + 2, px(my1 - my0) + 2],
                                     radius=px(r), fill=mk + (int(235 * alpha),))
                cv.img.paste(lay, (px(mx0), px(my0)), lay)

        if tracking == 0:
            cv.d.text((px(x), px(baseline)), text, font=font,
                      fill=col + (int(255 * alpha),), anchor="ls")
        else:
            cx2 = x
            for ch in text:
                cv.d.text((px(cx2), px(baseline)), ch, font=font,
                          fill=col + (int(255 * alpha),), anchor="ls")
                cx2 += cv.d.textlength(ch, font=font) / SS + tracking

        x += w + space
    return total


def line_height(size):
    return size * 1.10


def block(cv, lines, cx, cy, size, path, gap=1.10, tracking=0.0,
          marker_p=None, marker_dy=0.0, alpha=1.0):
    """Centre a multi-line block vertically on cy.

    lines: list of token-lists
    marker_p: dict {line_index: {token_index: p}}
    """
    font = F(path, size)
    lh = size * gap
    total = lh * len(lines)
    top = cy - total / 2
    for i, toks in enumerate(lines):
        baseline = top + lh * i + size * 0.80
        mp = (marker_p or {}).get(i)
        draw_line(cv, cx, baseline, toks, font, tracking,
                  marker_p=mp, marker_dy=marker_dy, alpha=alpha)


def label(cv, x, y, text, size=26, color=MUTED, anchor="ls", path=F_BB,
          tracking=2.4):
    f = F(path, size)
    if tracking == 0:
        cv.d.text((px(x), px(y)), text, font=f, fill=color, anchor=anchor)
        return
    w = _tw(cv, text, f, tracking)
    sx = x if anchor[0] == "l" else (x - w / 2 if anchor[0] == "m" else x - w)
    for ch in text:
        cv.d.text((px(sx), px(y)), ch, font=f, fill=color, anchor="ls")
        sx += cv.d.textlength(ch, font=f) / SS + tracking


def pill(cv, x, y, text, size=28, bg=BLUE, fg=WHITE, padx=26, pady=14,
         r=None, path=F_BB, tracking=0.4, anchor="lt"):
    f = F(path, size)
    w = _tw(cv, text, f, tracking) + padx * 2
    h = size * 1.15 + pady * 2
    r = h / 2 if r is None else r
    if anchor[0] == "m":
        x = x - w / 2
    cv.d.rounded_rectangle([px(x), px(y), px(x + w), px(y + h)], radius=px(r), fill=bg)
    sx = x + padx
    base = y + h / 2 + size * 0.36
    if tracking == 0:
        cv.d.text((px(sx), px(base)), text, font=f, fill=fg, anchor="ls")
    else:
        for ch in text:
            cv.d.text((px(sx), px(base)), ch, font=f, fill=fg, anchor="ls")
            sx += cv.d.textlength(ch, font=f) / SS + tracking
    return w, h


# ---- shapes -----------------------------------------------------------
def rule(cv, x0, x1, y, color=LINE, w=2):
    cv.d.rounded_rectangle([px(x0), px(y - w / 2), px(x1), px(y + w / 2)],
                           radius=px(w / 2), fill=color)


def bar(cv, x, y, w, h, p, color=BLUE, track=LINE, r=None):
    r = h / 2 if r is None else r
    cv.d.rounded_rectangle([px(x), px(y), px(x + w), px(y + h)], radius=px(r), fill=track)
    ww = w * clamp01(p)
    if ww > 1:
        cv.d.rounded_rectangle([px(x), px(y), px(x + ww), px(y + h)], radius=px(r), fill=color)


def circle(cv, cx, cy, r, fill=None, outline=None, w=2):
    cv.d.ellipse([px(cx - r), px(cy - r), px(cx + r), px(cy + r)],
                 fill=fill, outline=outline, width=px(w) if outline else 0)


def check(cv, cx, cy, s, color=MINT_D, w=3.4):
    cv.d.line([(px(cx - s * 0.5), px(cy)), (px(cx - s * 0.1), px(cy + s * 0.42)),
               (px(cx + s * 0.55), px(cy - s * 0.45))], fill=color, width=px(w), joint="curve")


def strikethrough(cv, x0, x1, y, p, color=INK, w=5):
    xm = lerp(x0, x1, clamp01(p))
    cv.d.line([(px(x0), px(y)), (px(xm), px(y))], fill=color, width=px(w))


# ---- phone ------------------------------------------------------------
def phone(cv, cx, cy, w, h, alpha=255):
    """Bezel + white screen. Returns (sx, sy, sw, sh, r) of the screen."""
    x, y = cx - w / 2, cy - h / 2
    r = w * 0.115
    card(cv, x, y, w, h, r=r, fill=INK, shadow=True, blur=34, sh_alpha=90, dy=22)
    sx, sy, sw, sh = x + 10, y + 10, w - 20, h - 20
    rs = r - 7
    card(cv, sx, sy, sw, sh, r=rs, fill=WHITE, shadow=False)
    return sx, sy, sw, sh, rs


def phone_screen(cv, sx, sy, sw, sh, rs, fn):
    """Paint screen content clipped to the phone's rounded corners."""
    from PIL import ImageChops
    lay = new_layer(sw, sh)
    fn(lay)
    m = Image.new("L", lay.img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle(
        [0, 0, lay.img.width - 1, lay.img.height - 1], radius=px(rs), fill=255)
    lay.img.putalpha(ImageChops.multiply(lay.img.getchannel("A"), m))
    cv.img.paste(lay.img, (px(sx), px(sy)), lay.img)
    # notch, on top of the content
    nw = sw * 0.24
    cv.d.rounded_rectangle([px(sx + sw / 2 - nw / 2), px(sy + 5),
                            px(sx + sw / 2 + nw / 2), px(sy + 5 + sw * 0.052)],
                           radius=px(sw * 0.026), fill=INK)


def bubble(cv, x, y, w, lines, size=30, side="left", bg=WHITE, fg=INK,
           path=F_M, gap=1.34, tail=True, pad=24, alpha=255):
    f = F(path, size)
    lh = size * gap
    h = len(lines) * lh + pad * 1.5
    r = 26
    card(cv, x, y, w, h, r=r, fill=bg, shadow=True, blur=10, sh_alpha=26, dy=4,
         alpha=alpha)
    top = y + pad * 0.75
    for i, ln in enumerate(lines):
        cv.d.text((px(x + pad), px(top + lh * i + size * 0.82)), ln, font=f,
                  fill=fg, anchor="ls")
    return h


# ---- icons ------------------------------------------------------------
def icon(cv, name, cx, cy, s, color=INK, w=None, alpha=1.0):
    """A small stroked pictogram, centred on (cx, cy), `s` tall."""
    d = cv.d
    w = s * 0.085 if w is None else w
    c = color + (int(255 * alpha),)

    def L(pts, ww=None, col=None):
        d.line([(px(a), px(b)) for a, b in pts], fill=col or c,
               width=px(ww or w), joint="curve")

    def R(x0, y0, x1, y1, r=0.0, outline=True, fill=None, ww=None):
        d.rounded_rectangle([px(x0), px(y0), px(x1), px(y1)], radius=px(r),
                            outline=c if outline else None,
                            fill=fill, width=px(ww or w))

    if name == "phone":
        ww, hh = s * 0.54, s * 0.88
        R(cx - ww / 2, cy - hh / 2, cx + ww / 2, cy + hh / 2, s * 0.14)
        d.ellipse([px(cx - s * 0.03), px(cy + hh / 2 - s * 0.13),
                   px(cx + s * 0.03), px(cy + hh / 2 - s * 0.07)], fill=c)

    elif name == "signal":
        base = cy + s * 0.36
        for i, hgt in enumerate((0.30, 0.54, 0.80)):
            x = cx - s * 0.26 + i * s * 0.26
            d.rounded_rectangle([px(x - s * 0.07), px(base - s * hgt),
                                 px(x + s * 0.07), px(base)],
                                radius=px(s * 0.035), fill=c)

    elif name == "bulb":
        r = s * 0.25
        d.ellipse([px(cx - r), px(cy - s * 0.30), px(cx + r), px(cy + s * 0.20)],
                  outline=c, width=px(w))
        L([(cx - s * 0.10, cy + s * 0.26), (cx + s * 0.10, cy + s * 0.26)])
        L([(cx - s * 0.08, cy + s * 0.38), (cx + s * 0.08, cy + s * 0.38)])
        for a in (-0.42, 0.0, 0.42):
            L([(cx + a * s * 0.9, cy - s * 0.44),
               (cx + a * s * 1.12, cy - s * 0.52)])

    elif name == "book":
        R(cx - s * 0.34, cy - s * 0.42, cx + s * 0.34, cy + s * 0.42, s * 0.07)
        L([(cx - s * 0.18, cy - s * 0.42), (cx - s * 0.18, cy + s * 0.42)])
        L([(cx - s * 0.06, cy - s * 0.20), (cx + s * 0.20, cy - s * 0.20)],
          w * 0.8)
        L([(cx - s * 0.06, cy + s * 0.02), (cx + s * 0.20, cy + s * 0.02)],
          w * 0.8)

    elif name == "doc":
        x0, y0, x1, y1 = cx - s * 0.30, cy - s * 0.42, cx + s * 0.30, cy + s * 0.42
        f = s * 0.18
        d.line([(px(x0), px(y0)), (px(x1 - f), px(y0)), (px(x1), px(y0 + f)),
                (px(x1), px(y1)), (px(x0), px(y1)), (px(x0), px(y0))],
               fill=c, width=px(w), joint="curve")
        L([(cx - s * 0.14, cy - s * 0.02), (cx + s * 0.14, cy - s * 0.02)], w * 0.8)
        L([(cx - s * 0.14, cy + s * 0.18), (cx + s * 0.06, cy + s * 0.18)], w * 0.8)

    elif name in ("eye", "eye_off"):
        d.ellipse([px(cx - s * 0.44), px(cy - s * 0.26), px(cx + s * 0.44),
                   px(cy + s * 0.26)], outline=c, width=px(w))
        d.ellipse([px(cx - s * 0.11), px(cy - s * 0.11), px(cx + s * 0.11),
                   px(cy + s * 0.11)], fill=c)
        if name == "eye_off":
            L([(cx - s * 0.44, cy - s * 0.44), (cx + s * 0.44, cy + s * 0.44)],
              w * 1.25)

    elif name == "sun":
        r = s * 0.21
        d.ellipse([px(cx - r), px(cy - r), px(cx + r), px(cy + r)], fill=c)
        for k in range(8):
            a = math.radians(k * 45)
            L([(cx + math.cos(a) * s * 0.32, cy + math.sin(a) * s * 0.32),
               (cx + math.cos(a) * s * 0.47, cy + math.sin(a) * s * 0.47)],
              w * 1.05)

    elif name == "clock":
        r = s * 0.42
        d.ellipse([px(cx - r), px(cy - r), px(cx + r), px(cy + r)],
                  outline=c, width=px(w))
        L([(cx, cy), (cx, cy - s * 0.26)])
        L([(cx, cy), (cx + s * 0.18, cy + s * 0.06)])

    elif name == "person":
        d.ellipse([px(cx - s * 0.16), px(cy - s * 0.34), px(cx + s * 0.16),
                   px(cy - s * 0.02)], outline=c, width=px(w))
        d.arc([px(cx - s * 0.30), px(cy - s * 0.02), px(cx + s * 0.30),
               px(cy + s * 0.58)], 180, 360, fill=c, width=px(w))

    elif name == "chat":
        R(cx - s * 0.40, cy - s * 0.34, cx + s * 0.40, cy + s * 0.18, s * 0.12)
        d.line([(px(cx - s * 0.18), px(cy + s * 0.17)),
                (px(cx - s * 0.24), px(cy + s * 0.38)),
                (px(cx + s * 0.02), px(cy + s * 0.18))],
               fill=c, width=px(w), joint="curve")

    elif name == "lock":
        R(cx - s * 0.28, cy - s * 0.06, cx + s * 0.28, cy + s * 0.40, s * 0.07)
        d.arc([px(cx - s * 0.17), px(cy - s * 0.40), px(cx + s * 0.17),
               px(cy - s * 0.06)], 180, 360, fill=c, width=px(w))

    elif name == "spark":
        for ang in (0, 45, 90, 135):
            a = math.radians(ang)
            L([(cx + math.cos(a) * s * 0.14, cy + math.sin(a) * s * 0.14),
               (cx + math.cos(a) * s * 0.42, cy + math.sin(a) * s * 0.42)])

    elif name == "naira":
        f = F(F_XB, s * 0.92)
        d.text((px(cx), px(cy + s * 0.30)), "₦", font=f, fill=c, anchor="ms")


def draw_value(cv, x, baseline, text, size, fill, path=F_XB):
    """Left-aligned value string, with optical space after the naira sign.

    The naira glyph's crossbars sit on its right edge, so it collides with a
    following digit unless a gap is inserted by hand.
    """
    f = F(path, size)
    if text.startswith("₦"):
        sw = f.getlength("₦") / SS
        gap = size * 0.15
        cv.d.text((px(x), px(baseline)), "₦", font=f, fill=fill, anchor="ls")
        cv.d.text((px(x + sw + gap), px(baseline)), text[1:], font=f, fill=fill,
                  anchor="ls")
    else:
        cv.d.text((px(x), px(baseline)), text, font=f, fill=fill, anchor="ls")


# ---- misc -------------------------------------------------------------
def new_layer(w, h):
    """A transparent canvas of the same API, for compositing with transforms."""
    cv = Cv.__new__(Cv)
    cv.img = Image.new("RGBA", (max(1, px(w)), max(1, px(h))), (0, 0, 0, 0))
    cv.d = ImageDraw.Draw(cv.img)
    return cv


def paste(cv, layer, cx, cy, scale=1.0, alpha=1.0, rot=0.0):
    im = layer.img
    if scale != 1.0:
        nw = max(1, int(im.width * scale))
        nh = max(1, int(im.height * scale))
        im = im.resize((nw, nh), Image.LANCZOS)
    if rot:
        im = im.rotate(rot, resample=Image.BICUBIC, expand=True)
    if alpha < 1.0:
        a = im.getchannel("A").point(lambda v: int(v * alpha))
        im = im.copy()
        im.putalpha(a)
    cv.img.paste(im, (int(px(cx) - im.width / 2), int(px(cy) - im.height / 2)), im)


def text_layer(lines, size, path, gap=1.10, tracking=0.0, marker_p=None,
               marker_dy=0.0, w=W, pad=26):
    """Render a centred type block onto a transparent layer, sized to fit."""
    lh = size * gap
    hh = lh * len(lines) + size * 0.9
    lay = new_layer(w, hh)
    total = lh * len(lines)
    top = (hh - total) / 2
    font = F(path, size)
    for i, toks in enumerate(lines):
        baseline = top + lh * i + size * 0.80
        draw_line(lay, w / 2, baseline, toks, font, tracking,
                  marker_p=(marker_p or {}).get(i), marker_dy=marker_dy)
    return lay


def vignette():
    """Soft radial paper vignette, computed once at 1x."""
    import numpy as np
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    dx = (xx - W / 2) / (W * 0.62)
    dy = (yy - H / 2) / (H * 0.62)
    d = np.sqrt(dx * dx + dy * dy)
    v = np.clip(1.0 - 0.16 * np.clip(d - 0.45, 0, 2) ** 1.5, 0, 1)
    arr = np.stack([v, v, v], axis=2)
    return arr.astype(np.float32)


_VIG = None


def apply_vignette(im):
    global _VIG
    import numpy as np
    if _VIG is None:
        _VIG = vignette()
    a = np.asarray(im).astype(np.float32) * _VIG
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
