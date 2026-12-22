"""Real app screenshots, prepared once and cached.

The PNGs in ui/ come from `test/capture/marketing_capture_test.dart`, which
pumps the actual Flutter widgets offscreen at 412x915 @3x. Nothing here is
a redrawn mockup: if the app changes, re-run the capture and the ad follows.
"""

import os

from PIL import Image

import gfx as G

HERE = os.path.dirname(os.path.abspath(__file__))
UI = os.path.join(HERE, "ui")

_cache = {}


def shot(name, focus=0.0, out_w=1032, out_h=1620):
    """A screenshot scaled to out_w and cropped to out_h.

    focus 0 = top of the screen, 1 = bottom.
    """
    key = (name, round(focus, 3), out_w, out_h)
    im = _cache.get(key)
    if im is not None:
        return im
    src = Image.open(os.path.join(UI, f"{name}.png")).convert("RGB")
    w = G.px(out_w)
    h = int(round(src.height * w / src.width))
    im = src.resize((w, h), Image.LANCZOS)
    need = G.px(out_h)
    if h > need:
        top = int(round((h - need) * max(0.0, min(1.0, focus))))
        im = im.crop((0, top, w, top + need))
    elif h < need:
        pad = Image.new("RGB", (w, need), G.WHITE)
        pad.paste(im, (0, 0))
        im = pad
    _cache[key] = im
    return im
