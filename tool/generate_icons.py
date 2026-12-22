#!/usr/bin/env python3
"""Generate every Clubes brand PNG from one geometry source.

Outputs (all run from the project root via `python tool/generate_icons.py`):

  web/favicon.png                          64x64  (rounded-square icon)
  web/icons/Icon-192.png / Icon-512.png    dark square, mark centred ~72% width
  web/icons/Icon-maskable-*.png            full-bleed dark bg, mark inside the
                                           inner 80% safe zone
  android/app/src/main/res/mipmap-*/ic_launcher.png   48/72/96/144/192

If Pillow is installed it is used for rasterisation and downsampling.
If not, the script falls back to a pure standard-library rasteriser
(zlib + struct PNG encoder, per-pixel supersampled coverage of filled
circles and the rounded-square background), so the script always runs
with `python` alone.
"""

import os
import struct
import zlib

# --- brand constants -------------------------------------------------------
NIGHT = (0x08, 0x08, 0x0E)
BLUE = (0x3B, 0x3B, 0xF5)
PINK = (0xFF, 0x6F, 0xA5)
SUN = (0xFF, 0xCF, 0x33)

# The landing page's exact 38x30 mark geometry: three circles, r=11,
# centred on cy=15 at cx=11/19/27. Draw order blue -> pink -> sun.
CIRCLES = [
    ((11.0, 15.0, 11.0), BLUE),
    ((19.0, 15.0, 11.0), PINK),
    ((27.0, 15.0, 11.0), SUN),
]

SS = 3          # supersampling factor (3x3 subsamples per output pixel)
MARK_RATIO = 0.72   # mark width as a fraction of the canvas
CORNER_RATIO = 0.1875  # rounded-square corner radius (96/512)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


# --- shared geometry -------------------------------------------------------
def mark_circles(size, mark_ratio=MARK_RATIO):
    """Circle specs (cx, cy, r) plus colour, scaled to a size x size canvas."""
    w = size * mark_ratio
    s = w / 38.0
    x0 = (size - w) / 2.0
    y0 = (size - (w * 30.0 / 38.0)) / 2.0
    return [
        ((x0 + cx * s, y0 + cy * s, r * s), color)
        for (cx, cy, r), color in CIRCLES
    ]


def inside_rounded_square(px, py, size, radius):
    """SDF test for the rounded square [0, size]^2."""
    hx = size / 2.0
    qx = abs(px - hx) - (hx - radius)
    qy = abs(py - hy(px, size, radius)) if False else abs(py - hx) - (hx - radius)
    outside = ((qx if qx > 0 else 0.0) ** 2 + (qy if qy > 0 else 0.0) ** 2) ** 0.5
    return (outside - radius) < 0


def hy(px, size, radius):  # pragma: no cover - never called
    raise NotImplementedError


# --- rasterisation ---------------------------------------------------------
def render_pixels(size, mode):
    """RGBA rows for a size x size icon. mode: 'icon' | 'bleed'.

    'icon'  -> rounded-square night background
    'bleed' -> full-bleed night background (maskable / edge-to-edge)
    """
    radius = size * CORNER_RATIO if mode == "icon" else 0.0
    circles = mark_circles(size, MARK_RATIO if mode == "icon" else 0.80)

    # Pre-split per row: for each output row list the circles whose band
    # overlaps it, so the inner loop stays cheap.
    rows_out = []
    step = 1.0 / SS
    half_sub = [(i + 0.5) * step - 0.5 for i in range(SS)]

    for y in range(size):
        row = bytearray()
        for x in range(size):
            r = g = b = a = 0
            for sy in half_sub:
                py = y + 0.5 + sy
                for sx in half_sub:
                    px = x + 0.5 + sx
                    if radius > 0:
                        if not inside_rounded_square(px, py, size, radius):
                            continue
                    color = NIGHT
                    hit = True
                    for (cx, cy, cr), ccol in circles:
                        dx = px - cx
                        dy = py - cy
                        if dx * dx + dy * dy <= cr * cr:
                            color = ccol
                    if hit:
                        r += color[0]
                        g += color[1]
                        b += color[2]
                        a += 255
            n = SS * SS
            if a == 0:
                row += b"\x00\x00\x00\x00"
            else:
                row += bytes((r // n, g // n, b // n, a // n))
        rows_out.append(row)
    return rows_out


# --- PNG encoding (stdlib, filter 0, RGBA8) --------------------------------
def write_png(path, size, rows):
    raw = b"".join(b"\x00" + bytes(row) for row in rows)

    def chunk(tag, data):
        payload = tag + data
        return (
            struct.pack(">I", len(data))
            + payload
            + struct.pack(">I", zlib.crc32(payload) & 0xFFFFFFFF)
        )

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )
    with open(path, "wb") as f:
        f.write(png)


# --- Pillow fast path ------------------------------------------------------
def render_pillow(size, mode):
    from PIL import Image, ImageDraw

    big = size * SS
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if mode == "icon":
        d.rounded_rectangle(
            [0, 0, big - 1, big - 1],
            radius=round(big * CORNER_RATIO),
            fill=NIGHT + (255,),
        )
    else:
        d.rectangle([0, 0, big - 1, big - 1], fill=NIGHT + (255,))
    ratio = MARK_RATIO if mode == "icon" else 0.80
    for (cx, cy, r), color in mark_circles(big, ratio):
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color + (255,))
    return img.resize((size, size), Image.LANCZOS)


def save(path, size, mode, use_pillow):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if use_pillow:
        render_pillow(size, mode).save(path)
    else:
        write_png(path, size, render_pixels(size, mode))
    print(f"  wrote {os.path.relpath(path, ROOT)} ({size}x{size}, {mode})")


def main():
    try:
        import PIL  # noqa: F401

        use_pillow = True
        print("Pillow found — using it for rasterisation.")
    except ImportError:
        use_pillow = False
        print("Pillow not found — using the stdlib supersampled rasteriser.")

    android = os.path.join(ROOT, "android", "app", "src", "main", "res")
    jobs = [
        # (path, size, mode)
        (os.path.join(ROOT, "web", "favicon.png"), 64, "icon"),
        (os.path.join(ROOT, "web", "icons", "Icon-192.png"), 192, "icon"),
        (os.path.join(ROOT, "web", "icons", "Icon-512.png"), 512, "icon"),
        (os.path.join(ROOT, "web", "icons", "Icon-maskable-192.png"), 192, "bleed"),
        (os.path.join(ROOT, "web", "icons", "Icon-maskable-512.png"), 512, "bleed"),
        (os.path.join(android, "mipmap-mdpi", "ic_launcher.png"), 48, "icon"),
        (os.path.join(android, "mipmap-hdpi", "ic_launcher.png"), 72, "icon"),
        (os.path.join(android, "mipmap-xhdpi", "ic_launcher.png"), 96, "icon"),
        (os.path.join(android, "mipmap-xxhdpi", "ic_launcher.png"), 144, "icon"),
        (os.path.join(android, "mipmap-xxxhdpi", "ic_launcher.png"), 192, "icon"),
    ]
    print("Generating Clubes brand PNGs...")
    for path, size, mode in jobs:
        save(path, size, mode, use_pillow)
    print("Done.")


if __name__ == "__main__":
    main()
