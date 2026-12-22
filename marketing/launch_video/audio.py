"""Synthesised soundtrack for the Clubes launch film.

No samples, no licensing: everything here is generated from sine/noise
primitives so the file is safe to ship anywhere. 132 BPM, A minor,
four-on-the-floor with a sidechained bass, whooshes on every cut and
sub-bass impacts on the three big turns.
"""

import numpy as np
import wave
import os

import timeline as TL

SR = 44100
N = int(TL.DUR * SR)
t_axis = np.arange(N) / SR

rng = np.random.default_rng(7)


def secs(d):
    return np.arange(int(d * SR)) / SR


def env_ad(n, a, d, curve=6.0):
    """Attack/decay envelope over n samples."""
    t = np.arange(n) / SR
    at = np.clip(t / max(a, 1e-4), 0, 1)
    return at * np.exp(-t * curve)


def onepole_lp(x, cutoff):
    """Cheap one-pole low-pass; cutoff in Hz."""
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def lp_fast(x, cutoff):
    """Vectorised approximation of a one-pole via FFT (much faster)."""
    X = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(len(x), 1 / SR)
    H = 1.0 / np.sqrt(1.0 + (freqs / cutoff) ** 2)
    return np.fft.irfft(X * H, n=len(x))


def hp_fast(x, cutoff):
    X = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(len(x), 1 / SR)
    H = (freqs / cutoff) ** 2 / np.sqrt(1.0 + (freqs / cutoff) ** 4)
    return np.fft.irfft(X * H, n=len(x))


# ---------------------------------------------------------------- voices

def kick(dur=0.36):
    n = int(dur * SR)
    t = secs(dur)
    f = 128 * np.exp(-t * 30) + 46
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-t * 8.5)
    click = rng.standard_normal(n) * np.exp(-t * 320) * 0.35
    return np.tanh((body + click) * 1.7)


def clap(dur=0.24):
    n = int(dur * SR)
    t = secs(dur)
    noise = rng.standard_normal(n)
    noise = hp_fast(noise, 1400)
    noise = lp_fast(noise, 5200)
    e = np.zeros(n)
    for off, amp in ((0.0, 1.0), (0.010, 0.7), (0.021, 0.55), (0.034, 0.35)):
        i = int(off * SR)
        seg = np.exp(-(t[: n - i]) * 55) * amp
        e[i:] += seg[: n - i]
    return noise * e * 0.5


def hat(dur=0.09, open_=False):
    n = int(dur * SR)
    t = secs(dur)
    noise = rng.standard_normal(n)
    noise = hp_fast(noise, 7000)
    e = np.exp(-t * (14 if open_ else 70))
    return noise * e * 0.5


def bass_note(f0, dur):
    n = int(dur * SR)
    t = secs(dur)
    saw = 2 * ((t * f0) % 1.0) - 1
    sub = np.sin(2 * np.pi * f0 * t)
    x = 0.6 * saw + 0.7 * sub
    x = lp_fast(x, 220)
    e = np.minimum(1, t / 0.008) * np.exp(-t * 2.2)
    return np.tanh(x * e * 1.5)


def pad(freqs, dur):
    n = int(dur * SR)
    t = secs(dur)
    out = np.zeros(n)
    for f in freqs:
        for det in (-0.006, 0.0, 0.007):
            out += np.sin(2 * np.pi * f * (1 + det) * t + rng.random() * 6.28)
    out /= (len(freqs) * 3)
    a = np.minimum(1, t / 0.9)
    r = np.minimum(1, (dur - t) / 1.2)
    return out * a * r


def whoosh(dur=0.42):
    n = int(dur * SR)
    t = secs(dur)
    noise = rng.standard_normal(n)
    # sweep the band up then down
    out = np.zeros(n)
    steps = 8
    for i in range(steps):
        a, b = i * n // steps, (i + 1) * n // steps
        c = 500 + 4200 * (i / steps) ** 1.4
        out[a:b] = lp_fast(hp_fast(noise[a:b], c * 0.6), c)[: b - a]
    e = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 2
    return out * e * 0.55


def riser(dur):
    n = int(dur * SR)
    t = secs(dur)
    noise = rng.standard_normal(n)
    out = np.zeros(n)
    steps = 14
    for i in range(steps):
        a, b = i * n // steps, (i + 1) * n // steps
        c = 400 * (1.19 ** i)
        out[a:b] = lp_fast(hp_fast(noise[a:b], c * 0.7), c * 1.8)[: b - a]
    e = np.linspace(0.05, 1, n) ** 2.2
    tone = np.sin(2 * np.pi * np.cumsum(np.linspace(180, 900, n)) / SR) * e * 0.12
    return (out * e * 0.5) + tone


def impact(dur=1.1):
    n = int(dur * SR)
    t = secs(dur)
    f = 96 * np.exp(-t * 4.5) + 34
    sub = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 3.2)
    burst = lp_fast(rng.standard_normal(n), 900) * np.exp(-t * 12) * 0.5
    return np.tanh((sub + burst) * 1.4)


def ding(freq=1318.5, dur=1.6):
    n = int(dur * SR)
    t = secs(dur)
    x = np.sin(2 * np.pi * freq * t) + 0.4 * np.sin(2 * np.pi * freq * 2.0 * t)
    x += 0.2 * np.sin(2 * np.pi * freq * 3.01 * t)
    return x * np.exp(-t * 3.4) * 0.35


def tick(dur=0.05):
    n = int(dur * SR)
    t = secs(dur)
    return hp_fast(rng.standard_normal(n), 3000) * np.exp(-t * 180) * 0.35


# ---------------------------------------------------------------- arrange

def place(buf, sig, at, gain=1.0):
    i = int(at * SR)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(sig))
    buf[i:j] += sig[: j - i] * gain


def build():
    """Section-driven arrangement: sparse hook, full drop, clean outro."""
    music = np.zeros(N)
    drums = np.zeros(N)
    sfx = np.zeros(N)
    padbus = np.zeros(N)

    spb = TL.SPB
    t_hook_end = TL.SCENES[1][1]        # 1.71  — first feature cut
    t_outro = TL.SCENES[6][1]           # 17.14 — price beat
    beat_times = np.arange(0, TL.DUR, spb)
    bar = spb * 4

    # --- drums ------------------------------------------------------
    for i, bt in enumerate(beat_times):
        in_hook = bt < t_hook_end
        in_outro = bt >= t_outro
        if in_outro:
            continue
        place(drums, kick(), bt, 0.72 if in_hook else (0.95 if i % 4 == 0 else 0.84))
        if in_hook:
            continue
        if i % 4 in (1, 3):
            place(drums, clap(), bt, 0.40)
        for s in range(4):
            ht = bt + s * spb / 4
            if ht >= t_outro:
                break
            v = 0.20 if s == 0 else (0.13 if s == 2 else 0.07)
            place(drums, hat(open_=(s == 2)), ht, v)
        place(drums, kick(0.2), bt + spb * 0.75, 0.32)

    # --- bass: Am - F - C - G, one chord per bar ---------------------
    prog = [55.00, 43.65, 65.41, 49.00]
    for i, bt in enumerate(beat_times):
        if bt < t_hook_end or bt >= t_outro:
            continue
        root = prog[int(bt // bar) % 4]
        place(music, bass_note(root, spb * 0.9), bt, 0.46)
        place(music, bass_note(root * 2, spb * 0.35), bt + spb * 0.5, 0.15)

    # --- pad --------------------------------------------------------
    chord_map = {
        55.00: [220.0, 261.63, 329.63],
        43.65: [174.61, 220.0, 261.63],
        65.41: [196.0, 261.63, 329.63],
        49.00: [196.0, 246.94, 293.66],
    }
    for i in range(int(TL.DUR // bar) + 1):
        bt = i * bar
        root = prog[i % 4]
        p = pad(chord_map[root], bar * 1.02)
        if bt < t_hook_end:
            g = 0.30
        elif bt < t_outro:
            g = 0.10
        else:
            g = 0.34
        place(padbus, p, bt, g)

    # --- sidechain the music bus on every kick ----------------------
    sc = np.ones(N)
    for bt in beat_times:
        if bt >= t_outro:
            continue
        i = int(bt * SR)
        n = int(0.18 * SR)
        j = min(N, i + n)
        if i >= N:
            break
        tt = np.arange(j - i) / SR
        sc[i:j] = np.minimum(sc[i:j], 1 - 0.62 * np.exp(-tt * 24))
    music *= sc
    padbus *= sc

    # --- sfx -------------------------------------------------------
    for w in TL.WHOOSH:
        place(sfx, whoosh(), w - 0.18, 0.40)
    for im in TL.IMPACT:
        place(sfx, impact(), im, 0.60)
    for a, b in TL.RISER:
        place(sfx, riser(b - a), a, 0.36)
    for c in TL.CUTS:
        place(sfx, tick(), c + 0.02, 0.20)
    place(sfx, ding(), t_outro + 0.10, 0.50)

    mix = drums * 0.86 + music + padbus + sfx
    mix = np.tanh(mix * 1.05)
    mix /= max(1e-6, np.max(np.abs(mix)))
    mix *= 0.72          # -2.9 dBFS master: leaves headroom for AAC overshoot

    fi = int(0.015 * SR)
    mix[:fi] *= np.linspace(0, 1, fi)
    fo = int(0.42 * SR)
    mix[-fo:] *= np.linspace(1, 0, fo) ** 1.5
    return mix


def write_wav(path, mono):
    left = mono
    right = np.roll(mono, int(0.006 * SR)) * 0.97
    st = np.stack([left, right], axis=1)
    pcm = (np.clip(st, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    out = os.path.join(here, "out", "soundtrack.wav")
    mix = build()
    write_wav(out, mix)
    print("wrote", out, f"{len(mix)/SR:.2f}s", "peak", float(np.max(np.abs(mix))))
