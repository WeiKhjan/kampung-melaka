"""Ambience beds. Each is one turn of a loop: noise is filtered round the corner and events that
run past the end come back in at the start, so there is no seam.

LOOPS: name -> (function(rng) -> samples, engine gain dB, vorbis quality, sample rate)
A bed at full weight plays at about -24 dB + its engine gain (see AMB_DB in sfx.gd).
"""
import numpy as np
from . import core as c
from . import critters as k
from . import instruments as I
from .core import SR, secs, bp, band, hump, add_wrap, expd, drift


def _blips(n, rng, rate, flo, fhi, dlo=0.02, dhi=0.06, up=0.3, gain=1.0, weight=None):
    """Bubbles: many tiny rising tones - the sound of moving water."""
    out = np.zeros(n)
    m = int(rate * n / SR)
    for _ in range(m):
        d = rng.uniform(dlo, dhi)
        f = np.exp(rng.uniform(np.log(flo), np.log(fhi)))
        q = secs(d)
        y = c.osc(c.gliss(q, f, f * (1 + rng.uniform(0.05, up)))) * hump(q, 0.15, 1.0)
        at = rng.uniform(0, n / SR)
        g = rng.uniform(0.2, 1.0) ** 2 * gain
        if weight is not None:
            g *= weight[int(at * SR) % n]
        add_wrap(out, y, at, g)
    return out


def _scatter(out, rng, makers, count, gain=1.0, lp=None):
    """Drop `count` calls into the loop, spread out so they do not pile up."""
    n = len(out)
    L = n / SR
    slots = (np.arange(count) + rng.uniform(0.15, 0.85, count)) * L / count
    for at in slots:
        fn, g = makers[int(rng.integers(len(makers)))]
        y = fn(rng)
        if lp:
            y = bp(y, 200, lp)
        add_wrap(out, c.level(y, -18, -3), at, g * gain * rng.uniform(0.6, 1.0))


def amb_dawn(rng):
    """The dawn chorus: everyone at once, koels calling across the village, cocks answering each other."""
    n = secs(28)
    out = 0.03 * band(n, rng, 2500, 9000, 1, True) * drift(n, rng, 0.3, 0.4, 1.0)
    _scatter(out, rng, [(k.robin, 0.5), (k.bulbul, 0.5), (k.chips, 0.35), (k.dove, 0.35)], 16)
    _scatter(out, rng, [(k.koel, 0.4)], 3)
    _scatter(out, rng, [(lambda r: k.rooster(r, True), 0.16)], 2)
    return c.fold(c.room(out, 1.4, 0.3), n)


def amb_rain(rng):
    """Steady tropical rain on thatch and leaves."""
    n = secs(16)
    out = 0.5 * band(n, rng, 1500, 10000, 1, True) * drift(n, rng, 0.4, 0.75, 1.0)
    out += 0.5 * band(n, rng, 150, 700, 2, True) * drift(n, rng, 0.3, 0.6, 1.0)             # the drum of it on the roof
    drops = np.zeros(n)
    for _ in range(2600):
        q = secs(rng.uniform(0.004, 0.02))
        add_wrap(drops, band(q, rng, 1800, 9000, 1) * expd(q, 0.004), rng.uniform(0, 16), rng.uniform(0.1, 1.0) ** 2)
    out += 0.5 * drops
    out += 0.25 * _blips(n, rng, 14, 500, 1800, 0.02, 0.05)                                  # drips into puddles
    return out


def amb_fire(rng):
    """A fire: snaps, pops and a low breathing roar."""
    n = secs(10)
    out = 0.16 * band(n, rng, 90, 900, 1, True) * drift(n, rng, 1.2, 0.5, 1.0)
    for _ in range(280):
        q = secs(rng.uniform(0.003, 0.012))
        add_wrap(out, band(q, rng, 1500, 9000, 1) * expd(q, 0.002), rng.uniform(0, 10), rng.pareto(2.5) * 0.12 + 0.03)
    for _ in range(34):
        q = secs(0.03)
        add_wrap(out, band(q, rng, 300, 1400, 2) * expd(q, 0.007), rng.uniform(0, 10), rng.uniform(0.15, 0.5))
    return out


def amb_bubble(rng):
    """Something simmering or fermenting: slow fat bubbles and a breath of steam."""
    n = secs(20)
    return 0.6 * _blips(n, rng, 9, 140, 520, 0.03, 0.08, 0.5) + 0.03 * band(n, rng, 3000, 9000, 1, True) * drift(n, rng, 0.8, 0.5, 1.0)


def amb_bees(rng):
    """Bees working the pepper vines, and leaves moving."""
    n = secs(20)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for j in range(5):
        f = rng.uniform(185, 250) * (1 + 0.06 * (drift(n, rng, 1.5, -1.0, 1.0)))
        ph = 2 * np.pi * np.cumsum(f) / SR
        ph = ph * (round(ph[-1] / (2 * np.pi)) * 2 * np.pi / ph[-1])                 # whole cycles: no seam
        y = sum(np.sin(h * ph + h) / h for h in range(1, 11))
        out += y * drift(n, rng, 0.5, 0.0, 1.0) ** 2 * 0.12
    out = bp(out, 150, 3500, 1, True)
    out += 0.03 * band(n, rng, 2500, 9000, 1, True) * drift(n, rng, 0.6, 0.0, 1.0) ** 2
    return out


def amb_drone(rng):
    """The temple's drone: four long strings plucked in turn, over and over."""
    n = secs(20)
    out = np.zeros(n)
    for rep in range(4):                          # (a hand, not a clock: no round is quite like the one before)
        for j, (f, g) in enumerate([(110.0, 0.8), (146.83, 1.0), (146.83 * 1.002, 0.9), (73.42, 1.0)]):
            y = I.pluck(f, 4.8, "sape", 0.6, j + rep)
            add_wrap(out, y, rep * 5.0 + j * 1.2 + rng.normal(0, 0.035), g * rng.uniform(0.82, 1.0))
    return c.fold(c.room(out, 1.8, 0.4), n)


def _people(n, rng, count, f_lo, f_hi, lively, scale=1.0):
    out = np.zeros(n)
    for j in range(count):
        child = scale > 1.1
        f0 = rng.uniform(f_lo, f_hi) if (j % 2 == 0 or child) else rng.uniform(f_lo * 1.6, f_hi * 1.6)      # men and women
        out += k.speaker(n, rng, f0, rng.uniform(4.2, 5.6), scale * (1.0 if j % 2 == 0 else 1.12), lively) * rng.uniform(0.4, 1.0)
    return out


def amb_crowd(rng):
    """A market crowd: many voices at once, feet and movement under them."""
    n = secs(22)
    out = _people(n, rng, 13, 100, 160, 1.0)
    out = c.fold(c.room(out, 1.1, 0.7), n)
    out += 0.5 * c.rms(out) * band(n, rng, 250, 1800, 1, True) * drift(n, rng, 0.8, 0.6, 1.0)   # the crowd further off
    return bp(out, 140, 4500, 1, True)


# (the places and the people have modules of their own: scenery_water, scenery_land, scenery_people)
LOOPS = {
    "amb_dawn": (amb_dawn, -10.0, 0.5, 22050), "amb_rain": (amb_rain, -9.0, 0.0, 32000), "amb_fire": (amb_fire, -13.0, 0.0, 32000),
    "amb_bubble": (amb_bubble, -15.0, 0.0, 22050), "amb_bees": (amb_bees, -15.0, 0.0, 22050), "amb_drone": (amb_drone, -12.0, 0.5, 22050),
    "amb_crowd": (amb_crowd, -6.0, 0.5, 22050),
}
