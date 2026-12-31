"""The soundtrack. Every tune here is original; each festival piece works in its own idiom
(instruments, scale, rhythm, form) without quoting an existing melody.

Each function returns (samples, gain dB for the engine's MUSIC table).
"""
import math
import os
import re
import numpy as np
from . import core as c
from . import instruments as I
from .score import Song, Scale, parse, MAJOR, SLENDRO, PELOG, AEOLIAN, HAMSADHWANI, MAYAMALAVA

KOMPANG = {"b": (lambda s: I.frame("bum", 150.0, s), 1.0), "p": (lambda s: I.frame("pak", 150.0, s), 0.8), "t": (lambda s: I.frame("tik", 150.0, s), 0.55)}
KOMPANG2 = {"b": (lambda s: I.frame("bum", 138.0, s + 3), 1.0), "p": (lambda s: I.frame("pak", 138.0, s + 3), 0.8), "t": (lambda s: I.frame("tik", 138.0, s + 3), 0.55)}
REBANA = {"d": (lambda s: I.frame("bum", 104.0, s), 1.0), "t": (lambda s: I.frame("tik", 104.0, s), 0.5), "p": (lambda s: I.frame("pak", 104.0, s), 0.6)}
GENDANG = {"d": (lambda s: I.gendang("dung", s), 1.0), "g": (lambda s: I.gendang("ding", s), 0.7), "t": (lambda s: I.gendang("tak", s), 0.55), "p": (lambda s: I.gendang("pak", s), 0.5)}
TAVIL = {"d": (lambda s: I.tavil("dhom", s), 1.0), "t": (lambda s: I.tavil("ta", s), 0.75), "k": (lambda s: I.tavil("ki", s), 0.5)}
THAPPU = {"t": (lambda s: I.thappu("ta", s), 0.8), "d": (lambda s: I.thappu("dhin", s), 1.0)}
LION = {"d": (lambda s: I.lion_drum("dong", s), 1.0), "u": (lambda s: I.lion_drum("dung", s), 0.8), "t": (lambda s: I.lion_drum("tak", s), 0.7),
        "c": (lambda s: I.cymbal(0.35, 1.0, True, s), 0.7), "x": (lambda s: I.cymbal(1.3, 1.0, False, s), 0.8), "g": (lambda s: I.luo(330.0, 1.6, -0.08, 0.8), 0.9)}

CHORD = {"I2": (1, 2, 5), "V2": (5, 6, 2), "I": (1, 3, 5), "ii": (2, 4, 6), "iii": (3, 5, 7), "IV": (4, 6, 1), "V": (5, 7, 2), "vi": (6, 1, 3)}


def arp(s, part, kind, prog, at, bar, pattern, octave=-1, gain=0.5, pan=0.0, send=0.2, unit=1.0):
    """Broken chords: prog = one chord name per bar; pattern = [(unit in bar, chord tone 0..2, octave lift, loudness)]."""
    for k, name in enumerate(prog):
        if name == "-":
            continue
        tones = CHORD[name]
        for pos, idx, lift, vel in pattern:
            d = tones[idx]
            o = octave + lift + (1 if d < tones[0] else 0)
            f = s.scale.hz(d, o)
            v = round(vel * float(s.rng.uniform(0.9, 1.05)), 2)
            s.put(part, I.pluck(f, 1.4, kind, min(1.0, v), (k + idx) % 3), s.sec(at + k * bar + pos * unit) + s._jit(0.009), gain, pan, send, f, 0.5, v)


def ripple(s, part, digits, at, octave=1, step=0.25, gain=0.12, pan=0.2, send=0.5, fn=None):
    """Water on bronze: a quick run of small kettles, each softer than the last."""
    fn = fn or (lambda f: I.kettle(f, 1.6, 0.7))
    for k, (d, o) in enumerate(digits):
        f = s.scale.hz(d, o + octave)
        s.put(part, fn(f), s.sec(at + k * step) + s._jit(0.006), gain * (0.92 ** k), pan, send, f, 0.3, 0.6)


def accel(s, part, kit_fn, t0, t1, hits, g0, g1, pan=0.0, send=0.2, ratio=0.87):
    """A roll that gathers speed: hits between beats t0 and t1, each gap `ratio` of the one before."""
    gaps = np.array([ratio ** k for k in range(hits)])
    pos = np.concatenate([[0.0], np.cumsum(gaps)[:-1]]) / gaps.sum()
    for k, p in enumerate(pos):
        s.put(part, kit_fn(k % 3), s.sec(t0 + p * (t1 - t0)), g0 + (g1 - g0) * k / max(1, hits - 1), pan, send, None, 0.1, 1.0)


# ---------------------------------------------------------------- the village by day

def music_day():
    """Gamelan Melayu in slendro: six gong cycles of sixteen beats. The saron carries the core melody,
    bonang and peking decorate it, a gambus ripples underneath and a bamboo flute sings a question and
    an answer over the middle cycles."""
    sc = Scale(233.08, SLENDRO)
    s = Song("music_day", 74, 96, sc, rt60=1.9)
    bal = {"A": "3 5 6 5 3 2 3 5", "A1": "3 5 6 5 3 2 1 -", "B": "5 6 1' 6 5 3 5 6", "B1": "1' 6 5 3 2 3 2 1", "C": "2 3 5 3 2 1 6, 1"}
    form = ["A", "A1", "B", "B1", "C", "A1"]
    for g, name in enumerate(form):
        b0 = g * 16.0
        notes, _ = parse(bal[name])
        quiet = name == "C"
        s.bronze("saron", lambda f: I.bar(f, 2.6, 0.7), bal[name], b0, 2.0, 0, gain=0.2 if quiet else 0.3, pan=-0.25, send=0.35)
        for pos, ln, d, o, _m in notes:
            b = b0 + pos * 2.0
            if g >= 1 and not quiet:          # bonang runs ahead of the melody note it is leading to
                f = sc.hz(d, o + 1)
                s.put("bonang", I.kettle(f, 1.3, 0.3), s.sec(b - 1.0) + s._jit(0.008), 0.1, 0.3, 0.4, f, 0.4, 0.6)
                s.put("bonang", I.kettle(f, 1.3, 0.3), s.sec(b - 0.5) + s._jit(0.008), 0.13, 0.3, 0.4, f, 0.4, 0.7)
            if name in ("B", "B1"):           # peking doubles the melody at twice the pace, an octave up
                f = sc.hz(d, o + 1)
                for k in range(2):
                    s.put("peking", I.bar(f, 1.2, 1.0, 2.4), s.sec(b + k) + s._jit(0.006), 0.09, -0.4, 0.4, f, 0.4, 0.6)
            if g >= 1:                         # the gambus ripples round each melody note
                d2, o2 = sc.step(d, o, 2)
                fig = [(0.0, d, o - 1, 0.9), (0.5, d2, o2 - 1, 0.6), (1.0, d, o, 0.75), (1.5, d2, o2 - 1, 0.55)]
                if quiet:
                    fig = fig[:1]
                for off, dd, oo, v in fig:
                    f = sc.hz(dd, oo)
                    s.put("gambus", I.pluck(f, 1.5, "gambus", round(v, 2), int(off * 2)), s.sec(b + off) + s._jit(0.01), 0.55, 0.15, 0.2, f, 0.5, v)
        mid, end = notes[3], notes[-1]
        s.put("kempul", I.gong(sc.hz(notes[1][2], notes[1][3] - 1), 4.0, 1.0, 0.3), s.sec(b0 + 4), 0.3, 0.1, 0.4, sc.hz(notes[1][2], notes[1][3] - 1), 2.0)
        s.put("kenong", I.kettle(sc.hz(mid[2], mid[3]), 3.2, 0.6), s.sec(b0 + 8), 0.26, 0.35, 0.4, sc.hz(mid[2], mid[3]), 2.0)
        s.put("kempul", I.gong(sc.hz(notes[5][2], notes[5][3] - 1), 4.0, 1.0, 0.3), s.sec(b0 + 12), 0.3, 0.1, 0.4, sc.hz(notes[5][2], notes[5][3] - 1), 2.0)
        s.put("kenong", I.kettle(sc.hz(end[2], end[3]), 3.2, 0.6), s.sec((b0 + 16) % 96), 0.26, 0.35, 0.4, sc.hz(end[2], end[3]), 2.0)
        s.put("gong", I.gong(sc.hz(1, -2), 9.0, 1.3), s.sec((b0 + 16) % 96), 0.62, 0.0, 0.4, sc.hz(1, -2), 6.0)
        pat = "d . . . . . t ." if g == 0 else ("d . . . . . . ." if quiet else "d . . t . d t .")
        s.drums("gendang", GENDANG, pat, b0, 0.5, gain=0.2, pan=-0.1, send=0.2, reps=4)
    # the flute: a question over B, the answer over B1, and a short echo of it to close
    s.voice("suling", "suling", ". . 5 - 6 5 3 - | 5 6 1' - 6 - - .", 32, 1.0, 1, gain=0.11, pan=0.1, send=0.5)
    s.voice("suling", "suling", "1' - 6 5 6 - 3 5 | 2 - 3 2 1 - - .", 48, 1.0, 1, gain=0.11, pan=0.1, send=0.5)
    s.voice("suling", "suling", ". . 3 - 5 6 5 - | 3 2 1 - - - . .", 80, 1.0, 1, gain=0.09, pan=0.1, send=0.55)
    # the gambus alone over the quiet cycle
    s.plucks("gambus", "gambus", "2 3 5 - 3 2 3 - | 5 6 5 3 2 - - . | 3 5 6 - 5 3 2 3 | 1 - - . 6, 1 - .", 64, 0.5, 0, gain=0.75, pan=0.15, send=0.3)
    return s.render(-20.0), 0.0


# ---------------------------------------------------------------- dusk and the night bazaar

def music_evening():
    """A slow joget lilt in six-eight, in the manner of dondang sayang: rebana and a soft gong keep the
    sway, a gambus breaks the chords, and a rebab sings an eight-bar tune that comes back ornamented."""
    sc = Scale(293.66, MAJOR)
    s = Song("music_evening", 174, 216, sc, rt60=1.7)         # the beat here is the quaver; six to the bar
    bar = 6.0
    prog_a = ["I", "vi", "IV", "V", "I", "vi", "V", "I"]
    prog_b = ["IV", "I", "IV", "V", "IV", "I", "V", "I"]
    prog = ["I", "vi", "IV", "V"] + prog_a + prog_a + prog_b + ["I", "vi", "V", "I"] + ["I", "vi", "IV", "V"]
    pat = [(0, 0, 0, 0.95), (2, 1, 0, 0.6), (3, 2, 0, 0.7), (5, 1, 0, 0.5)]
    arp(s, "gambus", "gambus", prog, 0, bar, pat, -1, gain=0.6, pan=-0.2)
    for k in range(36):
        hemiola = k % 4 == 3 and 4 <= k < 32
        s.drums("rebana", REBANA, "d t d t d t" if hemiola else "d . t d t .", k * bar, 1.0, gain=0.24, pan=0.15, send=0.2)
        if k % 4 == 0:
            s.put("gong", I.gong(sc.hz(1, -2) if k % 8 == 0 else sc.hz(5, -3), 6.0, 1.2, 0.3), s.sec(k * bar), 0.36, 0.0, 0.4, sc.hz(1, -2), 4.0)
    tune_a = "3 - 5 6 - 5 | 3 - 2 3 - - | 4 - 6 5 - 4 | 2 - - - - . | 3 - 5 6 - 1' | 7 - 6 5 - 3 | 4 - 3 2 - 7, | 1 - - - - ."
    tune_a2 = "3 - 5 6^ - 5 | 3 - 2 /3 - - | 4 - 6 5^ - 4 | 2 - - - (3 2) . | 3 - 5 6 - /1' | 7 - 6 5^ - 3 | 4 - 3 2 - 7, | 1 - - - - ."
    tune_b = "6 - 1' 2' - 1' | 6 - 5 3 - 5 | 6 - 1' 2' - /3' | 2' - - 1' 7 - | 1' - 6 4 - 6 | 5 - 3 1 - 3 | 2 - 4 3 - 2 | 1 - - - - ."
    s.voice("rebab", "rebab", tune_a, 4 * bar, 1.0, 0, gain=0.1, pan=0.1, send=0.45, legato=1.0, slide=True)
    s.voice("rebab", "rebab", tune_a2, 12 * bar, 1.0, 0, gain=0.1, pan=0.1, send=0.45, legato=1.0, slide=True)
    s.voice("rebab", "rebab", tune_b, 20 * bar, 1.0, 0, gain=0.1, pan=0.1, send=0.45, legato=1.0, slide=True)
    s.voice("rebab", "rebab", "3 - 5 6 - 5 | 3 - 2 3 - - | 4 - 3 2 - 7, | 1 - - - - .", 28 * bar, 1.0, 0, gain=0.09, pan=0.1, send=0.5, legato=1.0, slide=True)
    # the gambus answers the ends of the phrases; bronze glints where the tune rests
    s.plucks("gambus_lead", "gambus", ". . . 5 6 5", 7 * bar, 1.0, 0, gain=0.6, pan=-0.2, send=0.3)
    s.plucks("gambus_lead", "gambus", ". . . 3 2 1", 11 * bar, 1.0, 0, gain=0.6, pan=-0.2, send=0.3)
    s.plucks("gambus_lead", "gambus", ". . . 5 6 5", 15 * bar, 1.0, 0, gain=0.6, pan=-0.2, send=0.3)
    s.plucks("gambus_lead", "gambus", ". . . 5 3 1", 27 * bar, 1.0, 0, gain=0.6, pan=-0.2, send=0.3)
    s.plucks("gambus_lead", "gambus", "1 - 3 5 - 3 | 6, - 1 3 - 1 | 4, - 6, 1 - 6, | 5, - 7, 2 - .", 32 * bar, 1.0, 0, gain=0.6, pan=-0.2, send=0.3)
    for k in (7, 15, 19, 27, 35):
        ripple(s, "bonang", [(5, 0), (6, 0), (1, 1), (6, 0)] if k != 19 else [(1, 1), (6, 0), (5, 0), (3, 0)], k * bar + 3, 1, 0.5, 0.1)
    return s.render(-20.5), 0.0


# ---------------------------------------------------------------- deep night

def music_night():
    """Almost nothing: a great gong every half minute, small gongs between, and a far flute that plays
    three short phrases in five-tone pelog and leaves long silences."""
    sc = Scale(196.0, PELOG)
    s = Song("music_night", 40, 52, sc, rt60=3.0, tail=16.0)
    s.put("gong", I.gong(sc.hz(1, -2), 13.0, 0.9, 0.5), 0.0, 0.7, 0.0, 0.5, sc.hz(1, -2), 9.0)
    s.put("gong", I.gong(sc.hz(5, -3), 12.0, 0.8, 0.4), s.sec(26), 0.6, 0.0, 0.5, sc.hz(5, -3), 9.0)
    for b, d, o in [(12, 5, -1), (20, 3, -1), (38, 6, -2), (46, 2, -1)]:
        s.put("kempul", I.gong(sc.hz(d, o), 7.0, 1.1, 0.25), s.sec(b), 0.3, 0.2, 0.55, sc.hz(d, o), 4.0)
    s.voice("suling", "suling", "5 - 6 5 3 - - .", 5, 1.0, 1, gain=0.075, pan=-0.25, send=0.9, legato=0.97)
    s.voice("suling", "suling", "3 5 6 - 1' 6 5 - - .", 16, 1.0, 1, gain=0.075, pan=-0.25, send=0.9, legato=0.97)
    s.voice("suling", "suling", "6 - 5 3 2 - 1 - - .", 32, 1.0, 1, gain=0.075, pan=-0.25, send=0.9, legato=0.97)
    # a gender-like bar echoes the flute's last tone, far apart
    for b, d, o in [(10, 3, 0), (11.5, 5, 0), (23.5, 5, 0), (25, 6, 0), (30, 1, 1), (42, 1, 0), (43.5, 2, 0), (49.5, 5, 0), (50.5, 3, 0)]:
        s.put("gender", I.bar(sc.hz(d, o), 4.5, 0.25, 1.1), s.sec(b) + s._jit(0.03), 0.14, 0.3, 0.7, sc.hz(d, o), 2.5, 0.5)
    return s.render(-24.0), 0.0


# ---------------------------------------------------------------- harbour, river and jetties

SAMPAN_A = "5, - - 6, 1 - 3 - | 2 - - 3 5 - - . | 6, - - 1 2 - 5 - | 3 - - - - - . . | 6 - - 5 3 - 5 - | 2 - - 1 6, - - . | 5, - - 6, 1 - 2 - | 1 - - - - - . ."
SAMPAN_B = "1' - - 6 5 - 6 - | 1' - - 2' 1' - 6 - | 5 - - 6 5 - 3 - | 2 - - - - - . . | 2 - - 3 5 - 1' - | 6 - - 5 3 - 5 - | 2 - - 1 6, - 2 - | 1 - - - - - . ."


def music_sampan():
    """An original rowing song: a swaying long-short-long figure like a pair of oars, in four-bar
    question and answer. Cak-cuk style strumming off the beat, a rebana stroke and a wash of water on
    one and three, flute first and then a bowed line with the flute answering, bronze ripples between."""
    sc = Scale(392.0, MAJOR)
    s = Song("music_sampan", 88, 112, sc, rt60=1.6)
    prog = ["I", "V"] + ["I", "V", "vi", "I", "vi", "ii", "V2", "I"] * 2 + ["IV", "I", "I", "V", "V2", "vi", "V2", "I"] + ["I", "V"]
    for k, name in enumerate(prog):
        b = k * 4.0
        tones = CHORD[name]
        s.put("bass", I.pluck(sc.hz(tones[0], -2 + (1 if tones[0] < 4 else 0)), 1.8, "gambus", 0.85, k % 3), s.sec(b) + s._jit(0.008), 0.75, -0.1, 0.15, sc.hz(tones[0], -2 + (1 if tones[0] < 4 else 0)), 1.0)
        s.put("bass", I.pluck(sc.hz(tones[2], -2 + (1 if tones[2] < 4 else 0)), 1.4, "gambus", 0.7, k % 3), s.sec(b + 2) + s._jit(0.008), 0.65, -0.1, 0.15, sc.hz(tones[2], -2 + (1 if tones[2] < 4 else 0)), 1.0)
        fr = [sc.hz(d, -1 + (1 if d < tones[0] else 0)) for d in tones] + [sc.hz(tones[0], 0)]
        for j, off in enumerate([0.5, 1.5, 2.5, 3.0, 3.5]):        # cak on the off-beats, cuk filling in
            y = I.strum(fr, 0.5, "cak", 0.55 if j != 3 else 0.4, 0.011, up=j % 2 == 1, seed=j)
            s.put("cak", y, s.sec(b + off) + s._jit(0.008), 0.42, 0.3, 0.2, fr[0], 0.3, 0.5)
        s.drums("rebana", REBANA, "d . . t d . t .", b, 0.5, gain=0.22, pan=-0.2, send=0.2)
        for off in (0.0, 2.0):                                      # the oar going through the water
            n = c.secs(0.9)
            sw = c.band(n, s.rng, 500, 2600, 1) * c.hump(n, 0.3, 1.5)
            s.put("oar", sw, s.sec(b + off), 0.035, 0.4 if off else -0.4, 0.3, None, 0.9)
    s.voice("suling", "suling", SAMPAN_A, 8, 0.5, 0, gain=0.115, pan=0.05, send=0.45, legato=0.97)
    s.voice("rebab", "rebab", SAMPAN_A, 40, 0.5, 0, gain=0.09, pan=-0.05, send=0.45, legato=1.0, slide=True)
    for b0, ans in [(40 + 12, ". . 5 6 5 3 . ."), (40 + 28, ". . 3 5 3 1 . .")]:     # the flute answers where the bowed line rests
        s.voice("suling", "suling", ans, b0, 0.5, 1, gain=0.075, pan=0.2, send=0.5)
    s.voice("suling", "suling", SAMPAN_B, 72, 0.5, 0, gain=0.115, pan=0.05, send=0.45, legato=0.97)
    s.voice("rebab", "rebab", ". . . . . . . . | . . . . . . . . | . . . . . . . . | . . 2 3 2 1 6, - | . . . . . . . . | . . . . . . . . | 2 - - 1 6, - 2 - | 1 - - - - - . .", 72, 0.5, 0, gain=0.07, pan=-0.2, send=0.5, legato=1.0, slide=True)
    for b in (0, 4, 20.5, 36.5, 52.5, 68.5, 84.5, 104, 108):
        ripple(s, "bonang", [(5, 0), (6, 0), (1, 1), (2, 1), (1, 1), (6, 0)] if b not in (4, 108) else [(2, 1), (1, 1), (6, 0), (5, 0), (3, 0), (5, 0)], b, 1, 0.25, 0.09)
    s.put("gong", I.gong(sc.hz(1, -3), 7.0, 1.2, 0.3), 0.0, 0.3, 0.0, 0.4, sc.hz(1, -3), 5.0)
    s.put("gong", I.gong(sc.hz(1, -3), 7.0, 1.2, 0.3), s.sec(72), 0.3, 0.0, 0.4, sc.hz(1, -3), 5.0)
    return s.render(-20.0), 0.0


# ---------------------------------------------------------------- Hari Raya

def _kompang_band(s, at, bars, gain=0.22, fill_last=True):
    """Three interlocking kompang parts: melalu (the ground), menyilang (the crossing) and meningkah (the play on top)."""
    for k in range(bars):
        b = at + k * 4.0
        s.drums("kompang1", KOMPANG, "P . p p B . p ." if k % 2 == 0 else "P . p p B . B .", b, 0.5, gain=gain, pan=-0.35, send=0.15)
        s.drums("kompang2", KOMPANG2, ". p . b . p . p", b, 0.5, gain=gain * 0.85, pan=0.35, send=0.15)
        last = fill_last and k == bars - 1
        s.drums("kompang3", KOMPANG, "p p p p b b p p P p p p B . . ." if last else ". . p p . b . p . p p . b . p p", b, 0.25, gain=gain * 0.7, pan=0.0, send=0.15)


def fest_raya():
    """Hari Raya: an inang-like festive tune in D on a reed organ, gambus strumming and answering,
    three kompang parts locking together underneath. Form A A' B A."""
    sc = Scale(293.66, MAJOR)
    s = Song("fest_raya", 112, 128, sc, rt60=1.3)
    pa = ["I", "I", "IV", "V", "I", "vi", "V", "I"]
    pb = ["IV", "I", "IV", "V", "IV", "I", "V", "I"]
    prog = pa + pa + pb + pa
    pat = [(0, 0, 0, 1.0), (1, 1, 0, 0.55), (1.5, 2, 0, 0.6), (2, 0, 1, 0.7), (3, 1, 0, 0.55), (3.5, 2, 0, 0.6)]
    arp(s, "gambus", "gambus", prog, 0, 4.0, pat, -1, gain=0.55, pan=-0.15)
    _kompang_band(s, 0, 8, fill_last=True)
    _kompang_band(s, 32, 8, fill_last=True)
    _kompang_band(s, 64, 8, fill_last=True)
    _kompang_band(s, 96, 8, fill_last=True)
    for k in range(32):
        s.drums("gendang", GENDANG, "d . . . . d . .", k * 4.0, 0.5, gain=0.2, send=0.15)
        if k % 4 == 0:
            s.put("gong", I.gong(sc.hz(1, -2), 4.0, 1.5, 0.4), s.sec(k * 4.0), 0.3, 0.0, 0.3, sc.hz(1, -2), 3.0)
    ta = "5 - 3 5 1' - 6 - | 5 - 6 5 3 - - . | 4 - 6 1' 2' - 1' - | 7 - 2' 1' 7 - - . | 1' - 6 5 3 - 5 - | 6 - 5 3 2 - 3 - | 4 - 3 2 7, - 2 - | 1 - - - - - . ."
    ta2 = "5 - 3 5 1'^ - 6 - | 5 - 6 5 3 - - . | 4 - 6 1' 2'^ - 1' - | 7 - 2' 1' 7 - (7 1') 2' | 1' - 6 5 3 - 5 - | 6^ - 5 3 2 - 3 - | 4 - 3 2 7, - 2 - | 1 - - - - - . ."
    tb2 = ". . . . . . . . | . . . . . . . . | . . . . . . . . | . . . . . . . . | 6 - 1' 2' 1' - 6 - | 5 - 6 1' 5 - 3 - | 2 - 4 3 2 - 7, - | 1 - - - 1 . . ."
    s.voice("accordion", "accordion", ta, 0, 0.5, 0, gain=0.085, pan=0.1, send=0.25, legato=0.9)
    s.voice("accordion", "accordion", ta2, 32, 0.5, 0, gain=0.085, pan=0.1, send=0.25, legato=0.9)
    s.plucks("gambus_lead", "gambus", "6 - 6 1' 6 - 4 - | 5 - 5 6 5 - 3 - | 4 - 4 6 5 - 4 - | 2 - - 3 2 - - .", 64, 0.5, 0, gain=0.8, pan=-0.15, send=0.25)
    s.voice("accordion", "accordion", tb2, 64, 0.5, 0, gain=0.085, pan=0.1, send=0.25, legato=0.9)
    s.voice("accordion", "accordion", ta, 96, 0.5, 0, gain=0.085, pan=0.1, send=0.25, legato=0.9)
    s.plucks("gambus_lead", "gambus", ". . . . . . . . | . . . . . 3 5 6 | . . . . . . . . | . . . . . 5 6 7", 0, 0.5, 0, gain=0.7, pan=-0.15, send=0.25)
    s.plucks("gambus_lead", "gambus", "5 - 3 5 1' - 6 - | . . . . . 3 5 6 | 4 - 6 1' 2' - 1' - | . . . . . 5 6 7 | . . . . . . . . | . . . . . . . . | . . . . . . . . | . . 1 3 5 3 1 .", 96, 0.5, 0, gain=0.7, pan=-0.15, send=0.25)
    return s.render(-19.5), 0.0


# ---------------------------------------------------------------- Chinese New Year

def _lion_walk(s, at, bars, gain=0.3):
    for k in range(bars):
        b = at + k * 4.0
        s.drums("lion_drum", LION, "D . u u D . u ." if k % 4 != 3 else "D . u u D u D .", b, 0.5, gain=gain, pan=-0.1, send=0.2)
        s.drums("cymbal", LION, ". c . c . c . c" if k % 4 != 3 else ". c . c . c x .", b, 0.5, gain=gain * 0.45, pan=0.3, send=0.2)
        s.put("luo", I.luo(330.0, 1.6, -0.08, 0.8), s.sec(b), gain * 0.5, 0.15, 0.3, 330.0, 1.0)
        s.drums("rim", LION, ". . . . . . . t" if k % 2 else ". . . . . . . .", b, 0.5, gain=gain * 0.6, pan=-0.3)


def _lion_break(s, at, gain=0.34):
    """Four bars: a roll that gathers speed, a held breath, then three great strokes."""
    accel(s, "lion_drum", lambda k: I.lion_drum("dung", k), at, at + 9.5, 34, gain * 0.35, gain * 1.0, -0.1)
    accel(s, "cymbal", lambda k: I.cymbal(0.3, 1.0, True, k), at + 4.0, at + 9.5, 18, gain * 0.1, gain * 0.4, 0.3)
    for b in (11.0, 12.0, 13.0):
        s.put("lion_drum", I.lion_drum("dong", int(b)), s.sec(at + b), gain * 1.35, -0.1, 0.25)
    s.put("lion_drum", I.lion_drum("dong", 1), s.sec(at + 13.5), gain * 1.0, -0.1, 0.25)
    s.put("cymbal", I.cymbal(1.6, 1.0, False, 2), s.sec(at + 14.0), gain * 0.6, 0.3, 0.3)
    s.put("luo", I.luo(300.0, 2.2, -0.1, 1.0), s.sec(at + 14.0), gain * 0.9, 0.15, 0.35, 300.0, 1.5)
    s.put("lion_drum", I.lion_drum("dong", 2), s.sec(at + 14.0), gain * 1.4, -0.1, 0.25)


def fest_cny():
    """Chinese New Year: lion-dance drum, cymbals and gong (walking beat, gathering rolls, held breaths)
    under an original tune in the gong (do) pentatonic for pipa, then erhu and dizi."""
    sc = Scale(392.0, MAJOR)
    s = Song("fest_cny", 132, 160, sc, rt60=1.2)
    ta = "5 - 6 5 3 - 5 - | 1' - 6 1' 5 - - . | 6 - 5 3 2 - 3 5 | 2 - - . 2 3 2 - | 5 - 6 5 3 - 5 - | 1' - 2' 1' 6 - - . | 5 6 5 3 2 - 3 2 | 1 - - - 1 . . ."
    tb = "1' - 1' 2' 3' - 2' - | 1' - 6 1' 5 - - . | 6 - 6 1' 2' - 1' 6 | 5 - - . 5 6 1' - | 2' - 3' 2' 1' - 6 - | 5 - 6 5 3 - - . | 2 3 5 6 5 - 3 2 | 1 - - - 1 . . ."
    ta_r = "5r - 6 5 3r - 5 - | 1'r - 6 1' 5r - - . | 6 - 5 3 2 - 3 5 | 2r - - . 2 3 2 - | 5r - 6 5 3r - 5 - | 1'r - 2' 1' 6r - - . | 5 6 5 3 2 - 3 2 | 1r - - - 1 . . ."
    _lion_break(s, 0)
    _lion_walk(s, 16, 8)
    s.plucks("pipa", "pipa", ta_r, 16, 0.5, 0, gain=0.75, pan=-0.2, send=0.25)
    _lion_walk(s, 48, 8)
    s.voice("erhu", "erhu", ta, 48, 0.5, 0, gain=0.085, pan=0.15, send=0.35, legato=1.0, slide=True)
    s.voice("dizi", "dizi", ta, 48, 0.5, 1, gain=0.05, pan=0.3, send=0.35, legato=0.9)
    arp(s, "pipa", "pipa", ["I", "I", "vi", "V2", "I", "I", "V2", "I"], 48, 4.0, [(0, 0, 0, 0.9), (1, 2, 0, 0.6), (2, 1, 0, 0.7), (3, 2, 0, 0.6)], -1, gain=0.5, pan=-0.2)
    _lion_break(s, 80)
    _lion_walk(s, 96, 8, 0.27)
    s.voice("dizi", "dizi", tb, 96, 0.5, 0, gain=0.075, pan=0.3, send=0.35, legato=0.92)
    s.voice("erhu", "erhu", ". . . . . . . . | . . . . . 5 6 1' | . . . . . . . . | . . 5 6 5 - - . | . . . . . . . . | . . . . . 3 5 6 | 2 3 5 6 5 - 3 2 | 1 - - - 1 . . .", 96, 0.5, 0, gain=0.075, pan=0.15, send=0.35, legato=1.0, slide=True)
    arp(s, "pipa", "pipa", ["I", "I", "vi", "V2", "V2", "I", "V2", "I"], 96, 4.0, [(0, 0, 0, 0.9), (1, 2, 0, 0.6), (2, 1, 0, 0.7), (3, 2, 0, 0.6)], -1, gain=0.5, pan=-0.2)
    _lion_walk(s, 128, 7)
    s.plucks("pipa", "pipa", ta_r, 128, 0.5, 0, gain=0.7, pan=-0.2, send=0.25)
    s.voice("erhu", "erhu", ta, 128, 0.5, 0, gain=0.075, pan=0.15, send=0.35, legato=1.0, slide=True)
    s.voice("dizi", "dizi", ta, 128, 0.5, 1, gain=0.045, pan=0.3, send=0.35, legato=0.9)
    s.drums("lion_drum", LION, "D . D . D D D .", 156, 0.5, gain=0.36, pan=-0.1, send=0.25)        # the closing strokes
    s.drums("cymbal", LION, "c . c . c c x .", 156, 0.5, gain=0.15, pan=0.3, send=0.25)
    return s.render(-19.5), 0.0


# ---------------------------------------------------------------- Deepavali

def _drone(s, digits, gain=0.035, send=0.4):
    """A reed drone that never stops: rendered over the whole loop, with a slow swell that also loops."""
    n = s.n
    t = np.arange(n) / c.SR
    y = np.zeros(n)
    for k, (d, o, g) in enumerate(digits):
        f = s.scale.hz(d, o)
        cyc = round(f * n / c.SR) * c.SR / n                 # a whole number of cycles in the loop: no seam
        for h in range(1, 14):
            a = g / h ** 1.15 * (0.5 + float(c.bell(np.array([h * f]), 650, 2.0, 1.0)[0]) + 0.6 * float(c.bell(np.array([h * f]), 1500, 2.5, 1.0)[0]))
            y += a * np.sin(2 * np.pi * h * cyc * t + k + h) * (1.0 + 0.25 * np.sin(2 * np.pi * (3 + k + h % 3) * t / (n / c.SR) + h))
    y *= 0.8 + 0.2 * np.sin(2 * np.pi * 4 * t / (n / c.SR))
    s.dry[:n, 0] += y * gain
    s.dry[:n, 1] += y * gain
    s.send[:n] += y * gain * send
    s.events.append(("drone", 0.0, n / c.SR, s.scale.hz(digits[0][0], digits[0][1]), 0.5))


def fest_deepavali():
    """Deepavali: a nadaswaram-like reed with gamakas over a drone and tavil in an eight-beat cycle.
    Scale: Hamsadhwani (S R G P N, just intonation). Form: a slow opening, the theme twice, a higher
    second part, the theme again, and a three-fold drum cadence that lands on the first beat."""
    sc = Scale(293.66, HAMSADHWANI)
    s = Song("fest_deepavali", 84, 96, sc, rt60=1.5)
    _drone(s, [(1, -1, 1.0), (5, -1, 0.7), (1, 0, 0.5)])
    alap = "1 - - - 3~ - - 2 | 1 - - - - - . . | 5, - 7, - 1 - 2 3~ | - - 2 - 1 - - ."
    pal = "1 - 2 3~ - 5 - 3 | 2~ - 3 2 1 - 7, - | 1 - 3 5 - 7 5 - | 3~ - 2 - 1 - - ."
    pal2 = "1 - 2 3~ - 5 - 3 | 2~ - 3 2 1 - 7, - | 1 - 3 5 - 7 /1' - | 7~ - 5 3 2~ - 1 ."
    cha = "5 - 7 1' - 1' - 7 | 1'~ - 2' 1' 7 - 5 - | 3 - 5 7 - 1' 2' - | 3'~ - 2' 1' 7~ - 5 . | 1' - 7 5 - 3 5 - | 7~ - 5 3 2~ - 3 - | 5 - 3 2 - 3 2 1 | 7, - 1 2 3 - 2 ."
    kw = dict(gain=0.085, pan=0.05, send=0.35, legato=1.0, slide=True)
    s.voice("nadaswaram", "nadaswaram", alap, 0, 0.5, 0, **kw)
    s.voice("nadaswaram", "nadaswaram", pal, 16, 0.5, 0, **kw)
    s.voice("nadaswaram", "nadaswaram", pal2, 32, 0.5, 0, **kw)
    s.voice("nadaswaram", "nadaswaram", cha, 48, 0.5, 0, **kw)
    s.voice("nadaswaram", "nadaswaram", pal, 80, 0.5, 0, **kw)
    for cyc in range(12):
        b = cyc * 8.0
        if cyc < 2:
            pat = "D . . . . . k . | D . . . k . k ."
        elif 6 <= cyc < 10:
            pat = "D k t k D k t t | D t k t D t t k" if cyc % 2 == 0 else "D k t k D k t t | D t t D t t D t"
        elif cyc == 11:
            pat = "D . t t D . t . | t t D . t t D ."      # the cadence starts here ...
        else:
            pat = "D . t t D . t . | D t . t D t t ." if cyc % 2 == 0 else "D . t t D . t . | D t . t D t k t"
        s.drums("tavil", TAVIL, pat, b, 0.5, gain=0.26, pan=-0.2, send=0.2)
        if cyc == 11:
            s.drums("tavil", TAVIL, "t t D .", b + 7.0, 0.25, gain=0.3, pan=-0.2, send=0.2)       # ... and its third turn lands on one
        for beat, g in ((0, 1.0), (4, 0.7), (6, 0.7)):     # the hand cymbals count the cycle: clap, clap, wave
            if cyc >= 2:
                s.put("talam", I.chime(2350.0, 0.9, "cup"), s.sec(b + beat), 0.07 * g, 0.35, 0.3, 2350.0, 0.3)
    return s.render(-20.0), 0.0


# ---------------------------------------------------------------- Thaipusam

def fest_thaipusam():
    """Thaipusam: a procession. Urumi moans on the bar line, stick drums drive in quavers and
    semiquavers, hand bells ring throughout, and a reed throws short calls that the drums answer."""
    sc = Scale(329.63, MAYAMALAVA)
    s = Song("fest_thaipusam", 138, 144, sc, rt60=1.1)
    calls = ["5 - 5 6 5 - 4 3 | 4 - 5 - - - . .", "5 - 5 6 5 - 7 1' | 1' - - 7 6 5 - .", "3 - 4 5 - 4 3 2 | 1 - - - - - . ."]
    for k in range(36):
        b = k * 4.0
        build = k < 4
        answer = (k % 4) in (2, 3) and 4 <= k < 32
        brk = 16 <= k < 20 or k >= 32
        if build:
            pat = "D . . . D . . ." if k < 2 else "D . t . D . t t"
        elif brk:
            pat = "D t t D t t D t" if k % 2 == 0 else "D D t t D t D D"
        elif answer:
            pat = "D t D t D t t t" if k % 4 == 2 else "D . D . D D D ."
        else:
            pat = "D . t t D . t t" if k % 2 == 0 else "D t t D . t D ."
        s.drums("thappu", THAPPU, pat, b, 0.5, gain=0.3, pan=-0.2, send=0.15)
        if k >= 2:
            s.drums("pambai", TAVIL, "k k t k k k t k k k t k k t t k" if not answer else "t k t k t k t k t t k t t t t t", b, 0.25, gain=0.15, pan=0.25, send=0.15)
            s.put("urumi", I.urumi(0.55, 150.0, k % 3), s.sec(b), 0.3, 0.05, 0.2, 150.0, 0.5)
            s.put("urumi", I.urumi(0.4, 168.0, k % 3), s.sec(b + 2.5), 0.2, 0.05, 0.2, 168.0, 0.4)
        s.drums("bass", TAVIL, "D . . . D . . D" if not brk else "D . D . D . D D", b, 0.5, gain=0.26, pan=0.0, send=0.15)
        if k >= 1:                     # hand bells and the jingle of ankle bells
            for j in range(8):
                s.put("bells", I.chime(1760.0 if j % 2 == 0 else 2090.0, 0.5, "hand"), s.sec(b + j * 0.5) + s._jit(0.008), 0.05 if j % 2 else 0.08, 0.35, 0.3, 1760.0, 0.2)
            for j in (0, 2):
                n = c.secs(0.16)
                jing = c.band(n, s.rng, 5500, 11000, 2) * c.expd(n, 0.04)
                s.put("jingle", jing, s.sec(b + j), 0.03, -0.35, 0.2)
        if 4 <= k < 32 and k % 4 == 0 and not brk:
            idx = (k // 4 - 1) % 3
            s.voice("reed", "nadaswaram", calls[idx], b, 0.5, 0, gain=0.095, pan=0.1, send=0.3, legato=1.0, slide=True)
            if k >= 20:
                s.voice("reed2", "serunai", calls[idx], b, 0.5, 0, gain=0.03, pan=-0.1, send=0.3, legato=1.0, slide=True)
    _drone(s, [(1, -1, 1.0), (5, -1, 0.6)], gain=0.022)
    accel(s, "thappu", lambda k: I.thappu("ta", k), 136.0, 143.0, 30, 0.1, 0.34, -0.2, 0.15, 0.93)
    return s.render(-19.5), 0.0


# ---------------------------------------------------------------- Kaamatan

def fest_kaamatan():
    """Kaamatan: the sumazau. Six hanging gongs each keep one small pattern; together they make the
    steady, circling beat the dancers ride, with a drum under them and a sompoton (gourd mouth organ,
    with its drone pipe) singing a five-tone line. Gongs enter one by one and thin out again."""
    sc = Scale(392.0, MAJOR)
    s = Song("fest_kaamatan", 104, 128, sc, rt60=1.5)
    gongs = [  # (digit, octave, detune cents, two-bar pattern in quavers, loudness, pan, first bar, last bar)
        (2, -2, -12, "X . . . X . . . | X . . . X . X .", 1.0, 0.0, 0, 32),
        (5, -2, 9, ". . X . . . X . | . . X . . . X .", 0.8, -0.3, 2, 32),
        (6, -2, -6, ". X . . . X . . | . X . X . X . .", 0.6, 0.3, 4, 30),
        (1, -1, 14, "X . . X . . X . | X . . X . . X .", 0.7, -0.15, 2, 32),
        (2, -1, -9, ". . . X . . . X | . . X X . . . X", 0.55, 0.15, 4, 30),
        (5, -1, 5, ". X X . . X X . | . X X . . X X .", 0.45, 0.4, 6, 28),
    ]
    for d, o, cents, pat, g, pan, first, last in gongs:
        f = sc.hz(d, o) * 2 ** (cents / 1200)
        p = [ch for ch in pat if ch in "X."]
        for k in range(first, last):
            for j in range(8):
                if p[(k % 2) * 8 + j] == "X":
                    v = float(s.rng.uniform(0.85, 1.05))
                    s.put("gong%d" % (gongs.index((d, o, cents, pat, g, pan, first, last)) + 1), I.gong(f, 2.6 if o == -2 else 1.8, 1.2, 0.5), s.sec(k * 4 + j * 0.5) + s._jit(0.008), 0.3 * g * v, pan, 0.3, f, 0.8, v)
    for k in range(32):
        s.drums("gandang", GENDANG, "D . t d . t d t" if k % 4 != 3 else "D . t d . t d d", k * 4.0, 0.5, gain=0.22, pan=-0.05, send=0.15)
    s1 = "5 - 6 5 3 - 2 3 | 5 - - - 6 - 5 - | 3 - 5 3 2 - 1 2 | 3 - - - - - . ."
    s2 = "5 - 6 1' 6 - 5 3 | 5 - - - 6 - 1' - | 6 - 5 3 2 - 3 2 | 1 - - - - - . ."
    s1v = "5 - 6 5 3 - (2 3) 5 | 5 - - - 6 - 5 - | 3 - 5 3 2 - 1 2 | 3 - - - - - . ."
    kw = dict(gain=0.07, pan=0.1, send=0.3, legato=1.02)
    s.voice("sompoton", "sompoton", s1, 32, 0.5, 0, **kw)
    s.voice("sompoton", "sompoton", s2, 48, 0.5, 0, **kw)
    s.voice("sompoton", "sompoton", s1v, 80, 0.5, 0, **kw)
    s.voice("sompoton", "sompoton", s2, 96, 0.5, 0, **kw)
    for b0 in (32, 80):                 # the drone pipe sounds for as long as the player breathes
        for k in range(8):
            s.put("sompoton_drone", I.tone("sompoton", sc.hz(5, -1), s.beat * 4 * 0.98, 0.6, seed=k), s.sec(b0 + k * 4), 0.035, 0.1, 0.3, sc.hz(5, -1), s.beat * 4)
    for k in range(16, 20):             # bamboo answers while the sompoton breathes
        s.drums("bamboo", {"x": (lambda q: I.wood(620.0 + 90 * q, 0.14, q), 1.0)}, ". x x . x . x x", k * 4.0, 0.5, gain=0.12, pan=0.35, send=0.25)
    return s.render(-20.0), 0.0


# ---------------------------------------------------------------- Gawai

def taboh(part):
    """The strokes of one player of the taboh, one sign per half beat, read from game/scripts/taboh.gd: the hands of
    the players in the game go by the same lines."""
    path = os.path.join(os.path.dirname(__file__), "..", "..", "game", "scripts", "taboh.gd")
    with open(path, encoding="utf-8") as fh:
        block = re.search(r"const %s: Array\[String\] = \[(.*?)\n\]" % part, fh.read(), re.S).group(1)
    out = re.sub(r"[ |]", "", "".join(re.findall(r'"([^"]*)"', block)))
    assert len(out) == 192, (part, len(out))
    return out


# the eight small gongs from the deepest up, in cents above the second of them. (Every set is tuned by its own smith and
# to no scale outside the house: five steps, none of them quite even.)
ENGKERUMONG = [-258, 0, 226, 488, 702, 951, 1207, 1430]


def fest_gawai():
    """Gawai: the taboh, the gongs of the longhouse, and nothing else. The bebendai sets the beat alone, the drum
    answers, the tawak lays the ground, then the row of small gongs comes in and leads; at the end they leave one after
    another until only the bebendai is left, and it begins again."""
    base = 392.0
    late = 0.03          # so that no stroke is cut in two where the loop closes
    s = Song("fest_gawai", 75, 96, Scale(base, MAJOR), rt60=1.5)
    for j, ch in enumerate(taboh("ENGKERUMONG")):
        if ch == ".":
            continue
        k = int(ch) - 1
        f = base * 2 ** (ENGKERUMONG[k] / 1200)
        v = (1.0 if j % 4 == 0 else 0.8) * float(s.rng.uniform(0.88, 1.05))
        s.put("engkerumong", I.kettle(f, 1.5, 0.35), s.sec(j * 0.5) + late + s._jit(0.006), 0.3 * v, 0.12 + 0.04 * (k - 3.5), 0.3, f, 0.5, v)
        s.put("stick", c.band(c.secs(0.03), s.rng, 900, 4200) * c.expd(c.secs(0.03), 0.006), s.sec(j * 0.5) + late, 0.03 * v, 0.12, 0.1)
    for j, ch in enumerate(taboh("BEBENDAI")):
        if ch != ".":     # the middle gong, half damped with the free hand: short and dry
            v = (1.0 if ch == "X" else 0.6) * float(s.rng.uniform(0.92, 1.04))
            s.put("bebendai", I.gong(196.0, 1.0 if ch == "X" else 0.5, 1.6, 0.9), s.sec(j * 0.5) + late + s._jit(0.005), 0.17 * v, 0.3, 0.25, 196.0, 0.5, v)
    for j, ch in enumerate(taboh("TAWAK")):
        if ch != ".":
            v = 1.0 if ch == "X" else 0.6
            s.put("tawak", I.gong(98.0, 5.0, 1.1, 0.5), s.sec(j * 0.5) + late + s._jit(0.006), 0.36 * v, -0.1, 0.35, 98.0, 3.0, v)
    s.drums("dumbak", GENDANG, taboh("DUMBAK"), late / s.beat, 0.5, gain=0.55, pan=-0.3, send=0.2)
    return s.render(-20.0), 0.0


# ---------------------------------------------------------------- National Day

def fest_national():
    """Everyone together. Over one pulse in D, a motif from each community enters in turn - Malay reed
    organ and gambus with kompang, Chinese dizi and pipa with the lion drum, Indian reed with tavil,
    Kadazan-Dusun gongs and sompoton, the Iban taboh (small gongs in a row over drum and deep gong) - then they
    share eight bars, a sape from the upriver peoples among them, and close on one phrase played by all."""
    sc = Scale(293.66, MAJOR)
    s = Song("fest_national", 96, 144, sc, rt60=1.4)
    malay = "5 - 3 5 1' - 6 - | 5 - 6 5 3 - - ."
    china = "5 - 6 5 3 - 5 - | 1' - 6 1' 5 - - ."
    india = "1 - 2 3~ - 5 - 3 | 2~ - 3 2 1 - 7, -"
    kadazan = "5 - 6 5 3 - 2 3 | 5 - - - 6 - 5 -"
    iban = "5 . 3 5 6 . 5 3 | 2 . 3 2 1 . . ."
    upriver = "1' - 6 5 6 - 5 3 | 5 - 3 2 3 - - ."
    unity = "1 - 2 3 5 - 3 5 | 1' - - - - - . ."

    def gongs(at, bars, g=1.0):
        for k in range(bars):
            for d, o, pat, gg, pan in [(5, -2, "X . . . X . X .", 1.0, 0.0), (1, -1, "X . . X . . X .", 0.7, -0.2), (2, -1, ". . X . . . X .", 0.6, 0.2), (5, -1, ". X X . . X X .", 0.45, 0.35)]:
                p = pat.split()
                for j in range(8):
                    if p[j] == "X":
                        s.put("gongs", I.gong(sc.hz(d, o), 1.8, 1.2, 0.5), s.sec(at + k * 4 + j * 0.5) + s._jit(0.008), 0.2 * gg * g, pan, 0.3, sc.hz(d, o), 0.8)

    for k in range(36):                       # the pulse everyone shares
        b = k * 4.0
        s.drums("kompang1", KOMPANG, "P . p p B . p .", b, 0.5, gain=0.17, pan=-0.35)
        s.drums("kompang2", KOMPANG2, ". p . b . p . p", b, 0.5, gain=0.14, pan=0.35)
        s.drums("gendang", GENDANG, "d . . . . d . .", b, 0.5, gain=0.2)
        if k % 4 == 0:
            s.put("gong", I.gong(sc.hz(1, -2), 5.0, 1.4, 0.4), s.sec(b), 0.34, 0.0, 0.35, sc.hz(1, -2), 3.0)
    arp(s, "gambus", "gambus", ["I", "I", "IV", "V"] * 9, 0, 4.0, [(0, 0, 0, 1.0), (1.5, 2, 0, 0.6), (2, 0, 1, 0.7), (3, 1, 0, 0.55), (3.5, 2, 0, 0.6)], -1, gain=0.5, pan=-0.15)
    # Malay
    for at in (16, 24):
        s.voice("accordion", "accordion", malay, at, 0.5, 0, gain=0.08, pan=0.1, send=0.25, legato=0.9)
    # Chinese
    for at in (32, 40):
        s.voice("dizi", "dizi", china, at, 0.5, 0, gain=0.075, pan=0.3, send=0.3, legato=0.92)
        s.plucks("pipa", "pipa", china.replace("1' -", "1'r -").replace("5 - 6", "5r - 6"), at, 0.5, 0, gain=0.55, pan=-0.25)
    for k in range(8, 12):
        s.drums("lion_drum", LION, "D . u u D . u .", k * 4.0, 0.5, gain=0.2, pan=-0.1)
        s.drums("cymbal", LION, ". c . c . c . c", k * 4.0, 0.5, gain=0.08, pan=0.3)
    # Indian
    for at in (48, 56):
        s.voice("nadaswaram", "nadaswaram", india, at, 0.5, 0, gain=0.08, pan=0.05, send=0.3, legato=1.0, slide=True)
    for k in range(12, 16):
        s.drums("tavil", TAVIL, "D . t t D . t . | D t . t D t t .", k * 4.0, 0.25, gain=0.2, pan=-0.2)
    # Kadazan-Dusun
    gongs(64, 4)
    for at in (64, 72):
        s.voice("sompoton", "sompoton", kadazan, at, 0.5, 0, gain=0.065, pan=0.1, send=0.3, legato=1.02)
    # Iban
    for at in (80, 88):
        s.bronze("engkerumong", lambda f: I.kettle(f, 1.4, 0.35), iban, at, 0.5, 1, gain=0.2, pan=0.1, send=0.3)
        s.drums("dumbak", GENDANG, "d . t t . d t . | d t t d . t t t", at, 0.5, gain=0.2, pan=-0.2)
        s.put("tawak", I.gong(sc.hz(1, -2), 4.0, 1.1, 0.5), s.sec(at + 4), 0.3, 0.0, 0.35, sc.hz(1, -2), 3.0)
    # together
    gongs(96, 8, 0.8)
    for k in range(24, 32):
        s.drums("lion_drum", LION, "D . . u D . u .", k * 4.0, 0.5, gain=0.16, pan=-0.1)
        s.drums("tavil", TAVIL, ". . t . . t . t | . t . t . t t .", k * 4.0, 0.25, gain=0.13, pan=-0.2)
    s.voice("accordion", "accordion", malay, 96, 0.5, 0, gain=0.07, pan=0.1, send=0.25, legato=0.9)
    s.plucks("sape", "sape", upriver, 96, 0.5, 0, gain=0.7, pan=-0.1, send=0.3, ring=2.4)
    s.voice("dizi", "dizi", china, 104, 0.5, 0, gain=0.07, pan=0.3, send=0.3, legato=0.92)
    s.voice("sompoton", "sompoton", kadazan, 104, 0.5, 0, gain=0.055, pan=0.1, send=0.3, legato=1.02)
    s.voice("nadaswaram", "nadaswaram", india, 112, 0.5, 0, gain=0.075, pan=0.05, send=0.3, legato=1.0, slide=True)
    s.plucks("pipa", "pipa", "1 - 3 5 3 - 5 - | 2 - 5 7 5 - 2 -", 112, 0.5, 0, gain=0.5, pan=-0.25)
    s.voice("accordion", "accordion", unity, 120, 0.5, 0, gain=0.065, pan=0.1, send=0.25, legato=0.92)
    s.voice("dizi", "dizi", unity, 120, 0.5, 1, gain=0.04, pan=0.3, send=0.3, legato=0.92)
    s.voice("nadaswaram", "nadaswaram", unity, 120, 0.5, 0, gain=0.05, pan=0.05, send=0.3, legato=1.0)
    s.voice("sompoton", "sompoton", unity, 120, 0.5, 0, gain=0.045, pan=0.1, send=0.3, legato=1.0)
    s.plucks("sape", "sape", unity, 120, 0.5, 0, gain=0.7, pan=-0.1, send=0.3, ring=2.4)
    s.plucks("pipa", "pipa", unity.replace("1' -", "1'r -"), 120, 0.5, 0, gain=0.5, pan=-0.25)
    s.put("cymbal", I.cymbal(1.8, 1.0, False, 1), s.sec(124), 0.14, 0.3, 0.3)
    s.put("luo", I.luo(300.0, 2.2, -0.1, 1.0), s.sec(124), 0.2, 0.15, 0.35, 300.0, 1.5)
    # the close: the pulse alone, with a last echo of the shared phrase
    s.plucks("gambus_lead", "gambus", ". . . . . . . . | 1 - 2 3 5 - 3 5 | 1' - - - . . . .", 128, 0.5, 0, gain=0.7, pan=-0.15, send=0.3)
    return s.render(-19.5), 0.0


# ---------------------------------------------------------------- a wedding procession

def fest_wedding():
    """Kompang procession: the three kompang parts with a roll to open, a serunai tune over them,
    a drum break, and the second half of the tune again."""
    sc = Scale(293.66, {1: 0, 2: 200, 3: 400, 4: 500, 5: 700, 6: 900, 7: 1000})
    s = Song("fest_wedding", 104, 80, sc, rt60=1.2)
    _kompang_band(s, 0, 4, 0.26)
    _kompang_band(s, 16, 8, 0.22)
    for k in range(12, 16):
        b = k * 4.0
        s.drums("kompang1", KOMPANG, "P p . p B . B .", b, 0.5, gain=0.26, pan=-0.35)
        s.drums("kompang2", KOMPANG2, ". p p . . p . p", b, 0.5, gain=0.22, pan=0.35)
        s.drums("kompang3", KOMPANG, "p p . p p . b b p p . p B . . ." if k < 15 else "p p p p b b p p P p p p B . . .", b, 0.25, gain=0.2)
    _kompang_band(s, 64, 4, 0.22)
    for k in range(20):
        if k % 2 == 0:
            s.put("gong", I.gong(sc.hz(1, -2), 4.0, 1.5, 0.4), s.sec(k * 4.0), 0.3, 0.0, 0.3, sc.hz(1, -2), 3.0)
        s.drums("gendang", GENDANG, "d . . t . d . .", k * 4.0, 0.5, gain=0.2)
    t1 = "5 - 5 6 5 - 3 - | 4 - 3 2 3 - - . | 5 - 5 6 1' - 6 - | 5 - - - - - . ."
    t2 = "6 - 1' 6 5 - 3 - | 4 - 5 4 3 - 2 - | 3 - 2 1 2 - 3 - | 1 - - - - - . ."
    kw = dict(gain=0.075, pan=0.1, send=0.3, legato=0.96, slide=True)
    s.voice("serunai", "serunai", t1, 16, 0.5, 0, **kw)
    s.voice("serunai", "serunai", t2, 32, 0.5, 0, **kw)
    s.voice("serunai", "serunai", t2.replace("6 - 1' 6", "6^ - 1' 6").replace("3 - 2 1 2", "3^ - 2 1 2"), 64, 0.5, 0, **kw)
    return s.render(-19.5), 0.0


# ---------------------------------------------------------------- mourning

def fest_mourning():
    """One flute and a soft gong, very slow, with silence between the phrases."""
    sc = Scale(329.63, AEOLIAN)
    s = Song("fest_mourning", 40, 34, sc, rt60=3.0, tail=16.0)
    for b in (0, 12, 23):
        s.put("gong", I.gong(sc.hz(1, -2), 11.0, 0.8, 0.3), s.sec(b), 0.5, 0.0, 0.5, sc.hz(1, -2), 8.0)
    kw = dict(gain=0.085, pan=0.0, send=0.75, legato=0.98, vib=0.7)
    s.voice("suling", "suling", "5 - 4 3 - - 1 - - .", 2, 1.0, 0, **kw)
    s.voice("suling", "suling", "1 - 3 4 - 5 - 4 3 - .", 13, 1.0, 0, **kw)
    s.voice("suling", "suling", "4 - 3 1 - 7, 1 - - .", 24, 1.0, 0, **kw)
    return s.render(-25.0), 0.0


MUSIC = {
    "music_day": music_day, "music_evening": music_evening, "music_night": music_night, "music_sampan": music_sampan,
    "fest_raya": fest_raya, "fest_cny": fest_cny, "fest_deepavali": fest_deepavali, "fest_thaipusam": fest_thaipusam,
    "fest_kaamatan": fest_kaamatan, "fest_gawai": fest_gawai, "fest_national": fest_national,
    "fest_wedding": fest_wedding, "fest_mourning": fest_mourning,
}
