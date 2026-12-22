"""Shared timeline for the Clubes launch film.

Everything that both the renderer and the audio builder need to agree on
lives here: frame size, frame rate, total duration, scene boundaries, and
the cue points for whooshes / impacts / risers.

The cut is built on a 6-beat grid at 140 BPM, so every scene change lands
exactly on a downbeat. There is no voice-over: the picture and the music
carry it, and the on-screen copy is the only text.
"""

FPS = 30
W, H = 1080, 1920          # 9:16, TikTok / Reels / Shorts

BPM = 140
SPB = 60.0 / BPM           # 0.4286 s per beat
BEATS = 46
DUR = BEATS * SPB          # 19.71 s
TOTAL_FRAMES = int(round(DUR * FPS))


def b(n):
    """Beats -> seconds."""
    return n * SPB


# (name, start, end) — every boundary sits on a beat
SCENES = [
    ("hook",    b(0),  b(4)),
    ("mark",    b(4),  b(10)),
    ("lesson",  b(10), b(16)),
    ("chat",    b(16), b(22)),
    ("logbook", b(22), b(28)),
    ("class",   b(28), b(34)),
    ("price",   b(34), b(40)),
    ("end",     b(40), b(46)),
]

CUTS = [s for _, s, _ in SCENES[1:]]
WHOOSH = CUTS
IMPACT = [b(0), b(4), b(34), b(40)]
RISER = [(b(0), b(4)), (b(30), b(34)), (b(36), b(40))]


def scene_at(t):
    """Return (name, local_time) for a global time in seconds."""
    for name, a, bb in SCENES:
        if a <= t < bb:
            return name, t - a
    name, a, bb = SCENES[-1]
    return name, bb - a
