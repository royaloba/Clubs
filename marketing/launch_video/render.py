"""Frame loop -> PNG sequence -> H.264."""

import os
import sys
import subprocess
import time

from PIL import Image

import timeline as TL
import gfx as G
from gfx import Cv, apply_vignette
import scenes

HERE = os.path.dirname(os.path.abspath(__file__))
FRAMES = os.path.join(HERE, "frames")
OUT = os.path.join(HERE, "out")


def frame(gt):
    name, _lt = TL.scene_at(gt)
    cv = Cv(G.PAPER)
    scenes.SCENE_FN[name](cv, gt)
    im = cv.done()
    im = apply_vignette(im)
    # 1-frame flash on the hard cuts, to sell the hit
    for c in TL.CUTS:
        d = gt - c
        if 0 <= d < 0.034:
            im = Image.blend(im, Image.new("RGB", im.size, (255, 255, 255)), 0.42)
        elif 0.034 <= d < 0.067:
            im = Image.blend(im, Image.new("RGB", im.size, (255, 255, 255)), 0.14)
    return im


def still(times, tag="s"):
    os.makedirs(os.path.join(OUT, "stills"), exist_ok=True)
    for i, t in enumerate(times):
        im = frame(t)
        p = os.path.join(OUT, "stills", f"t{t:06.2f}.png")
        im.save(p)
        print("still", p)


def _work(args):
    i, path = args
    im = frame(i / TL.FPS)
    im.save(path, compress_level=1)
    return i


def render_parallel(workers=4):
    import multiprocessing as mp
    os.makedirs(FRAMES, exist_ok=True)
    jobs = [(i, os.path.join(FRAMES, f"f{i:05d}.png"))
            for i in range(TL.TOTAL_FRAMES)]
    jobs = [j for j in jobs if not os.path.exists(j[1])]
    print(f"{len(jobs)} frames to render on {workers} workers", flush=True)
    t0 = time.time()
    with mp.Pool(workers) as pool:
        for k, _ in enumerate(pool.imap_unordered(_work, jobs, chunksize=8)):
            if k % 100 == 0:
                el = time.time() - t0
                print(f"{k}/{len(jobs)}  {el:.0f}s  "
                      f"{el / max(1, k + 1):.2f}s/frame", flush=True)
    print("frames done", round(time.time() - t0, 1), "s")


def render(start=0, end=None, step=1):
    os.makedirs(FRAMES, exist_ok=True)
    n = TL.TOTAL_FRAMES if end is None else end
    t0 = time.time()
    for i in range(start, n, step):
        gt = i / TL.FPS
        im = frame(gt)
        im.save(os.path.join(FRAMES, f"f{i:05d}.png"), compress_level=1)
        if i % 60 == 0:
            el = time.time() - t0
            done = (i - start) / step + 1
            print(f"{i}/{n}  {el:.0f}s  {el/done:.2f}s/frame", flush=True)
    print("frames done", time.time() - t0)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "stills"
    if cmd == "stills":
        ts = [float(x) for x in sys.argv[2:]] or [0.6, 2.0, 3.0, 4.9, 7.6, 9.0,
                                                 11.9, 13.2, 15.2, 16.9, 18.2,
                                                 20.6, 23.0, 25.0, 27.2, 28.9,
                                                 30.0, 31.3, 33.2, 35.0, 37.4]
        still(ts)
    elif cmd == "par":
        render_parallel(int(sys.argv[2]) if len(sys.argv) > 2 else 4)
    else:
        render()
