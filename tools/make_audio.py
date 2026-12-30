#!/usr/bin/env python3
"""Synthesises every sound in the game (music, ambience, effects) from scratch.

Nothing is sampled or downloaded: instruments, animals and voices are small numpy models in tools/audio/.
    python3 tools/make_audio.py              rebuild everything (deterministic: fixed seeds, bit-exact Vorbis)
    python3 tools/make_audio.py chop fest_cny amb_sea     rebuild only these
    python3 tools/make_audio.py --list       names and kinds
    python3 tools/make_audio.py --table      only rewrite the tables in game/scripts/sfx.gd
    python3 tools/make_audio.py --clean      also delete files in assets/audio that no longer belong
    python3 tools/make_audio.py --no-table amb_sea    build without touching the tables in sfx.gd
Needs numpy and ffmpeg (libvorbis). Run `godot --headless --path game --import` afterwards for new files.
"""
import argparse, os, sys, time
from multiprocessing import Pool

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from audio import core as c
from audio.music import MUSIC
from audio.ambience import LOOPS
from audio.effects import FX
from audio import scenery_water, scenery_land, scenery_people, scenery_view      # their effects register themselves in FX

for _m in (scenery_water, scenery_land, scenery_people, scenery_view):          # the scenery beds: a name given here replaces an older one
    LOOPS.update(_m.LOOPS)

MUSIC_Q = 0.0
MUSIC_RATE = 32000
SFX_GD = os.path.join(c.ROOT, "game", "scripts", "sfx.gd")


def music_id(name):
    return name if name.startswith("fest_") else name[len("music_"):]


WAV_MAX = 0.3      # seconds: shorter one-shots are 16-bit WAV (cheapest to play), longer ones Vorbis


def fx_ext(name):
    """What a built effect is stored as (decided by its length when it was built)."""
    first = name if FX[name]["takes"] == 1 else name + "1"
    for ext in (".wav", ".ogg"):
        if os.path.exists(os.path.join(c.OUT, first + ext)):
            return ext
    return ".ogg" if FX[name]["long"] else ".wav"


def files_of(name, ext=None):
    if name in MUSIC or name in LOOPS:
        return [name + ".ogg"]
    f = FX[name]
    ext = ext or fx_ext(name)
    return [name + ext] if f["takes"] == 1 else ["%s%d%s" % (name, k + 1, ext) for k in range(f["takes"])]


def trim(y, floor_db=-62.0):
    """Drop the silent tail of a one-shot."""
    a = np.abs(y)
    idx = np.nonzero(a > a.max() * 10 ** (floor_db / 20))[0]
    return y[: min(len(y), idx[-1] + c.secs(0.02))] if len(idx) else y


def build(name):
    t0 = time.time()
    if name in MUSIC:
        y, _gain = MUSIC[name]()
        c.save_ogg(name, y, MUSIC_Q, MUSIC_RATE, loop=True)
    elif name in LOOPS:
        fn, _gain, q, rate = LOOPS[name]
        y = fn(c.rng_for(name))
        y = np.asarray(y, dtype=float)
        y = c.limit(c.to_rms(y - np.mean(y, axis=0), -24.0), -3.0)      # mono, or [n, 2] for a bed with width
        c.save_ogg(name, y, q, rate, loop=True)
    else:
        f = FX[name]
        takes = []
        for k in range(f["takes"]):
            y = np.asarray(f["fn"](c.rng_for(name, k), k), dtype=float)
            y = trim(y)
            k = min(len(y), c.secs(0.03))
            ringing = c.rms(y[-k:]) > 0.02 * np.max(np.abs(y))        # cut off while still sounding: let it go gently
            y = c.resample(c.edges(y, 0.0008, min(0.4, 0.3 * len(y) / c.SR) if ringing else 0.015), f["rate"])
            takes.append(y)
        ext = ".wav" if max(len(y) for y in takes) / f["rate"] <= WAV_MAX else ".ogg"
        for old in files_of(name, ".ogg" if ext == ".wav" else ".wav"):      # a sound that changed kind leaves nothing behind
            for p in (os.path.join(c.OUT, old), os.path.join(c.OUT, old + ".import")):
                if os.path.exists(p):
                    os.remove(p)
        for y, fname in zip(takes, files_of(name, ext)):
            if ext == ".wav":
                c.save_wav(fname[:-4], c.level(y, f["rms"], -1.0), f["rate"], at_rate=True)
            else:
                c.save_ogg(fname[:-4], c.level(y, f["rms"], -2.5), 3.0, f["rate"], at_rate=True)
    return name, time.time() - t0


def table():
    """Rewrite the generated tables in sfx.gd from the registries."""
    lines = ["#<generated>", "# name: [takes, 1 = .ogg / 0 = .wav, kind (0 interface, 1 world), gain dB, least gap ms, pitch spread]", "const SOUNDS := {"]
    for name in sorted(FX):
        f = FX[name]
        lines.append('\t"%s": [%d, %d, %d, %.1f, %d, %s],' % (name, f["takes"], 1 if fx_ext(name) == ".ogg" else 0, f["kind"], f["gain"], f["gap"], ("%.2f" % f["spread"])))
    lines += ["}", "# loop: gain dB", "const LOOPS := {"]
    names = sorted(LOOPS)
    for i in range(0, len(names), 5):
        lines.append("\t" + " ".join('"%s": %.1f,' % (n, LOOPS[n][1]) for n in names[i:i + 5]))
    lines += ["}", "# music id: gain dB", "const MUSIC := {"]
    ids = [music_id(n) for n in MUSIC]
    for i in range(0, len(ids), 6):
        lines.append("\t" + " ".join('"%s": 0.0,' % n for n in ids[i:i + 6]))
    lines += ["}", "#</generated>"]
    src = open(SFX_GD).read()
    a, b = src.index("#<generated>"), src.index("#</generated>") + len("#</generated>")
    new = src[:a] + "\n".join(lines) + src[b:]
    if new != src:
        open(SFX_GD, "w").write(new)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--jobs", type=int, default=3)
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--table", action="store_true")
    ap.add_argument("--clean", action="store_true")
    ap.add_argument("--no-table", action="store_true", help="leave game/scripts/sfx.gd alone")
    a = ap.parse_args()
    every = list(MUSIC) + list(LOOPS) + list(FX)
    if a.list:
        for n in every:
            print("%-22s %s" % (n, "music" if n in MUSIC else "loop" if n in LOOPS else "effect x%d" % FX[n]["takes"]))
        return
    if a.table:
        table()
        return
    names = a.names or every
    bad = [n for n in names if n not in every]
    if bad:
        sys.exit("unknown sound(s): " + ", ".join(bad))
    os.makedirs(c.OUT, exist_ok=True)
    t0 = time.time()
    order = sorted(names, key=lambda n: 0 if n in MUSIC else 1 if n in LOOPS else 2)     # the long jobs first
    with Pool(max(1, a.jobs)) as pool:
        for name, dt in pool.imap_unordered(build, order, chunksize=1):
            if dt > 2.0 or a.names:
                print("%-22s %5.1f s" % (name, dt), flush=True)
    if not a.no_table:
        table()
    if a.clean:
        want = {f for n in every for f in files_of(n)}
        for f in sorted(os.listdir(c.OUT)):
            base = f[:-7] if f.endswith(".import") else f
            if base not in want:
                os.remove(os.path.join(c.OUT, f))
                print("removed", f)
    print("%d sounds written to %s in %.0f s" % (len(names), os.path.normpath(c.OUT), time.time() - t0))


if __name__ == "__main__":
    main()
