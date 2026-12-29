"""The sounds that tell where the view is and what hour it is: the heat of the afternoon in the trees, rain on a
thatched roof and rain on leaves, and people on and in the water or at a stall.

LOOPS: name -> (function(rng) -> samples (mono, or [n, 2] for a bed with width), engine gain dB, vorbis quality, sample rate)
One-shots register themselves with @fx from .effects, exactly as in effects.py.

Every bed here is one turn of at least twenty seconds with nothing in it that comes at an even pace, so that a
watcher who leaves the view standing does not come to know it.
"""
import numpy as np
from . import core as c
from . import scenery_land as L
from . import scenery_water as W
from .core import SR, secs, bp, band, hump, add, add_wrap, expd, drift
from .effects import fx, buf, thud, knock, blips, swish
from .scenery_people import person, talk, chuckle, mm, TAIL


# ---------- the heat of the afternoon ----------

def _cicada(rng, f, d, slow=9.0, fast=42.0):
    """One cicada's song of d seconds: slow ticks that quicken into a whirr, hold, and run down again."""
    n = secs(d)
    x = np.linspace(0, 1, n)
    whirr = np.clip(np.minimum(x / 0.25, (1 - x) / 0.2), 0, 1) ** 0.8
    beat = np.cumsum(slow + (fast - slow) * whirr) / SR % 1.0
    pulse = np.minimum(1.0, beat * 6) * np.exp(-beat * (4.5 - 3.0 * whirr))
    ff = f * (0.95 + 0.05 * whirr + 0.004 * L._wander(n, rng, 0.5, 4.0))
    y = L._narrow(n, rng, ff, 520.0) + 0.35 * L._narrow(n, rng, ff * 1.28, 900.0)
    return c.level(bp(y * pulse * (0.25 + 0.75 * whirr) * hump(n, 0.5, 0.35), 2500, 8000), -18, -3)


def amb_cicada(rng):
    """The heat of the afternoon: cicadas in the trees take the song up one from another: three of them, then after a
    rest one alone, then two; no two rests are of one length, and in them the air only shimmers, far off."""
    n = secs(30)
    near = np.zeros((n, 2))
    for at, d, f, side, a in ((1.2, 5.6, 4300, 0.3, 1.0), (3.0, 4.6, 4900, 0.72, 0.7), (4.8, 3.6, 3900, 0.5, 0.5),
                              (11.6, 3.4, 4450, 0.8, 0.5),
                              (22.0, 5.0, 4600, 0.65, 0.85), (23.6, 4.2, 4150, 0.2, 0.65)):
        L._place(near, _cicada(rng, f * rng.uniform(0.97, 1.03), d, rng.uniform(8.0, 11.0), rng.uniform(36.0, 46.0)), at + rng.uniform(-0.3, 0.3), side, a)
    out = 0.7 * near + 0.3 * L._far(near, 1.0, 0.0, 2500, 8000, 8)                               # through the leaves
    return out + 0.02 * L._shimmer(n, rng, 5, 4000, 6200, 700.0, (6.0, 11.0), (22.0, 46.0), 0.45)   # those further off, never still


# ---------- rain, by what it falls on ----------

def amb_thatch(rng):
    """Rain on a thatched roof, heard from under the eaves: a thick soft patter with no hard edge to it, the open rain
    beyond, and the eaves letting their drops go, each runnel at its own pace."""
    n = secs(20)
    out = 0.55 * band(n, rng, 250, 2200, 1, True) * drift(n, rng, 0.35, 0.8, 1.0)       # the roof itself
    out += 0.1 * band(n, rng, 2200, 6500, 1, True) * drift(n, rng, 0.5, 0.6, 1.0)       # the rain beyond it
    pat = np.zeros(n)
    for _ in range(2400):                                                              # drops into soaked palm leaf
        q = secs(rng.uniform(0.012, 0.035))
        add_wrap(pat, band(q, rng, 300, 1800, 1) * expd(q, 0.008), rng.uniform(0, 20), rng.uniform(0.1, 1.0) ** 2)
    out += 0.5 * pat
    drips = np.zeros(n)
    for _ in range(6):
        f, every, at, a = rng.uniform(420, 1100), rng.uniform(0.3, 0.95), rng.uniform(0, 1), rng.uniform(0.3, 1.0)
        while at < 20:
            add_wrap(drips, W._plop(rng, f * rng.uniform(0.94, 1.06), 0.5), at, a * rng.uniform(0.5, 1.0))
            at += every * rng.uniform(0.7, 1.4)
    return out + 0.16 * drips


def amb_canopy(rng):
    """Rain in the trees: a bright hiss high overhead, and big drops let go from leaf to leaf, each with its small
    round knock; the wood behind answers softly."""
    n = secs(20)
    out = np.stack([0.3 * band(n, rng, 2500, 9000, 1, True) * drift(n, rng, 0.4, 0.7, 1.0) + 0.1 * band(n, rng, 500, 2500, 1, True) for _ in (0, 1)], axis=1)
    taps = np.zeros((n, 2))
    for _ in range(800):
        L._place(taps, L._drip(rng, rng.uniform(500, 2200)), rng.uniform(0, 20), rng.uniform(0.05, 0.95), rng.uniform(0.15, 1.0) ** 2)
    return out + 0.11 * taps + 0.07 * L._far(taps, 1.2, 0.0, 400, 6000, 6)


LOOPS = {
    "amb_cicada": (amb_cicada, -13.0, 3.0, 22050), "amb_thatch": (amb_thatch, -10.0, 0.0, 22050), "amb_canopy": (amb_canopy, -10.0, 1.0, 22050),
}


# ---------- people on and in the water ----------

def _drops(out, rng, at, count, lo=750.0, hi=1500.0, gain=0.3, pace=(0.04, 0.14)):
    """A few drops falling back, one after another, the last ones the faintest."""
    for j, t in enumerate(at + np.cumsum(rng.uniform(pace[0], pace[1], count))):
        add(out, W._plop(rng, rng.uniform(lo, hi), 0.4), t, gain * rng.uniform(0.4, 1.0) * (1.0 - 0.6 * j / count))


@fx("oar", 3, gain=-11, gap=700, spread=0.06, rms=-18, long=True, rate=32000)
def oar(rng, take):
    """One stroke of a paddle: the blade goes in, the water is drawn past and curls behind it, a few drops as it lifts."""
    d = (1.25, 1.1, 1.4)[take]
    out = buf(d + 1.2)
    add(out, W._plop(rng, rng.uniform(330, 460), 1.2), 0.0, 0.7)                      # the blade in
    add(out, swish(rng, 0.14, 500, 3500, 0.2, 1.0), 0.0, 0.3)
    m = secs(d * 0.6)
    add(out, band(m, rng, 200, 900, 2) * hump(m, 0.45, 1.0), 0.12, 0.2)               # the pull: a low swirl...
    add(out, blips(rng, d * 0.6, 60, 300, 1300, 0.4, hump(m, 0.5, 1.0)), 0.14, 0.5)   # ...full of small eddies
    _drops(out, rng, d * 0.75, int(rng.integers(4, 8)))                               # the blade out
    return out


@fx("pole_dip", 2, gain=-11, gap=1200, spread=0.05, rms=-18, long=True, rate=32000)
def pole_dip(rng, take):
    """A boat's pole: it goes down with a hollow gulp and finds the bottom, the boat's wood answers as it is leaned on,
    the water slides along the hull, and the pole comes up dripping."""
    out = buf(3.4)
    add(out, W._plop(rng, (300.0, 250.0)[take], 1.5), 0.0, 0.9)
    add(out, swish(rng, 0.22, 300, 2500, 0.15, 1.0), 0.0, 0.28)
    add(out, thud(rng, 70, 0.18, 0.3, 0.3, 400), 0.32, 0.22)                          # the bottom
    add(out, knock(rng, (190, 230)[take], 0.12, 0.7), 0.55 + rng.uniform(0, 0.1), 0.25)   # pole against the side
    m = secs(0.6)
    add(out, band(m, rng, 250, 1000, 2) * hump(m, 0.5, 1.0), 0.5, 0.08)                # water along the hull
    add(out, blips(rng, 0.6, 30, 300, 1100, 0.4, hump(m, 0.5, 1.0)), 0.5, 0.3)
    _drops(out, rng, 1.15, int(rng.integers(6, 10)), 750, 1400, 0.3, (0.05, 0.15))
    return out


@fx("splash_leap", 2, gain=-8, gap=900, spread=0.05, rms=-16, long=True, rate=32000)
def splash_leap(rng, take):
    """Somebody jumps in: the water gives way with a soft thump, a sheet of it goes up and comes down as rain, and
    the bubbles follow them up."""
    out = buf(3.0)
    add(out, thud(rng, (95.0, 80.0)[take], 0.3, 0.6, 0.7, 500), 0.0, 0.8)
    add(out, swish(rng, 0.5, 300, 6000, 0.06, 0.9), 0.0, 0.9)                         # the sheet going up
    add(out, swish(rng, 0.9, 1200, 8000, 0.35, 1.2), 0.25, 0.35)                      # and falling back
    m = secs(1.1)
    add(out, blips(rng, 1.1, 70, 250, 1400, 0.5, hump(m, 0.2, 1.0)), 0.3, 0.45)
    q = int(rng.integers(14, 22))
    late = np.minimum(rng.exponential(0.3, q), 1.4)
    for t in late:
        add(out, W._plop(rng, rng.uniform(700, 1800), 0.5), 0.5 + t, rng.uniform(0.1, 0.3) * np.exp(-t / 0.7))
    return out


# ---------- at a stall ----------

@fx("haggle", 3, gain=-11, gap=4000, spread=0.03, rms=-17, long=True)
def haggle(rng, take):
    """A buyer and a seller, wordless: the price, a doubtful question, a short firm answer, a longer plea, and the
    laugh (or the 'mm') that settles it."""
    seller, buyer = [person(rng, kind, 5.6, life=1.3) for kind in (("woman", "man"), ("man", "woman"), ("woman", "woman"))[take]]
    out = buf(8.0)
    t = 0.0
    for who, end, lo, hi, g in ((seller, "fall", 3, 5, 1.0), (buyer, "rise", 2, 4, 0.9), (seller, "level", 2, 3, 1.0), (buyer, "fall", 3, 5, 0.9)):
        y = talk(rng, who, end, lo, hi)
        add(out, y, t, g)
        t += len(y) / SR - TAIL + rng.uniform(0.03, 0.2)
    add(out, mm(rng, seller) if take == 1 else chuckle(rng, seller), t + 0.05, 0.9)
    return c.room(out, 0.45, 0.12)
