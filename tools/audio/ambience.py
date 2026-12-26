"""Ambience beds. Each is one turn of a loop: noise is filtered round the corner and events that
run past the end come back in at the start, so there is no seam.

LOOPS: name -> (function(rng) -> samples, length s, engine gain dB, vorbis quality, sample rate)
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


def amb_day(rng):
    """A kampung at midday: leaves, a light air, a few birds taking turns, a cock far off."""
    n = secs(28)
    out = 0.035 * band(n, rng, 2500, 9000, 1, True) * drift(n, rng, 0.3, 0.3, 1.0)         # leaves
    out += 0.05 * band(n, rng, 120, 700, 2, True) * drift(n, rng, 0.15, 0.3, 1.0)           # air
    _scatter(out, rng, [(k.bulbul, 0.5), (k.robin, 0.45), (k.dove, 0.35), (k.chips, 0.3)], 7)
    add_wrap(out, c.level(k.rooster(rng, True), -18), 17.0, 0.12)
    return c.fold(c.room(out, 1.2, 0.25), n)


def amb_dawn(rng):
    """The dawn chorus: everyone at once, koels calling across the village, cocks answering each other."""
    n = secs(28)
    out = 0.03 * band(n, rng, 2500, 9000, 1, True) * drift(n, rng, 0.3, 0.4, 1.0)
    _scatter(out, rng, [(k.robin, 0.5), (k.bulbul, 0.5), (k.chips, 0.35), (k.dove, 0.35)], 16)
    _scatter(out, rng, [(k.koel, 0.4)], 3)
    _scatter(out, rng, [(lambda r: k.rooster(r, True), 0.16)], 2)
    return c.fold(c.room(out, 1.4, 0.3), n)


def amb_night(rng):
    """Crickets without end, frogs in the ditches, a house gecko on the wall."""
    n = secs(24)
    out = 0.16 * k.crickets(n, rng, 4)
    out += 0.02 * band(n, rng, 5500, 9500, 2, True) * drift(n, rng, 0.2, 0.5, 1.0)          # the shimmer of far insects
    frogs = np.zeros(n)
    for _ in range(26):
        add_wrap(frogs, k.frog(rng, rng.uniform(420, 800)), rng.uniform(0, 24), rng.uniform(0.1, 0.35))
    out += bp(c.fold(c.room(frogs, 1.6, 0.6), n), 250, 2200, 1, True) * 0.5
    add_wrap(out, k.gecko(rng, False), 9.0, 0.1)
    return out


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


def amb_sea(rng):
    """Surf: each wave gathers, breaks and draws back hissing over the sand."""
    n = secs(26)
    L = 26.0
    out = 0.12 * band(n, rng, 60, 400, 2, True) * drift(n, rng, 0.15, 0.5, 1.0)
    t = np.arange(n) / SR
    crash = band(n, rng, 150, 3500, 1, True)
    hiss = band(n, rng, 1800, 9000, 1, True)
    e1 = np.zeros(n)
    e2 = np.zeros(n)
    for at, g in [(1.0, 1.0), (7.6, 0.7), (13.8, 0.95), (20.2, 0.75)]:
        d = (t - at) % L
        e1 += g * np.where(d < 1.6, (d / 1.6) ** 2, np.exp(-(d - 1.6) / 1.3))
        e2 += g * np.where(d < 2.2, (d / 2.2) ** 3, np.exp(-(d - 2.2) / 2.6))
    return out + 0.5 * crash * e1 + 0.3 * hiss * e2


def amb_river(rng):
    """A river running over stones."""
    n = secs(24)
    out = 0.35 * c.pink(n, rng, True) * drift(n, rng, 0.5, 0.7, 1.0)
    out = bp(out, 250, 6000, 1, True)
    out += 0.55 * _blips(n, rng, 55, 350, 2200, 0.02, 0.07, 0.4)
    return out


def amb_fall(rng):
    """The waterfall: a heavy, unbroken roar with spray."""
    n = secs(20)
    out = 0.6 * bp(c.pink(n, rng, True), 70, 7000, 1, True) * drift(n, rng, 1.5, 0.8, 1.0)
    out += 0.3 * band(n, rng, 40, 220, 2, True) * drift(n, rng, 0.6, 0.6, 1.0)
    out += 0.2 * band(n, rng, 3000, 10000, 1, True) * drift(n, rng, 2.0, 0.6, 1.0)
    out += 0.2 * _blips(n, rng, 30, 250, 1200, 0.03, 0.08, 0.4)
    return out


def amb_jungle(rng):
    """The forest edge by day: cicadas swelling, a barbet's steady took-took, gibbons and a hornbill far away."""
    n = secs(28)
    out = 0.22 * k.cicadas(n, rng, 4)
    out += 0.03 * band(n, rng, 3500, 9500, 1, True) * drift(n, rng, 0.2, 0.4, 1.0)
    far = np.zeros(n)
    add_wrap(far, k.gibbon(rng), 3.0, 0.5)
    add_wrap(far, k.hornbill(rng), 15.0, 0.35)
    add_wrap(far, k.gibbon(rng), 19.5, 0.3)
    for j in range(14):                    # a barbet
        q = secs(0.09)
        add_wrap(far, k.whistle(np.full(q, 930.0), None, 0.2, 0.05), 9.0 + j * 0.45, 0.25)
    out += bp(c.fold(c.room(far, 2.2, 1.2), n), 300, 3200, 1, True) * 0.5
    _scatter(out, rng, [(k.robin, 0.25), (k.chips, 0.2)], 3)
    out += 0.2 * _blips(n, rng, 1.2, 700, 1600, 0.03, 0.05, 0.2)       # drips from the leaves
    return out


def amb_wind(rng):
    """Wind on high ground: low gusts and a thin whistle that comes and goes."""
    n = secs(18)
    out = 0.5 * band(n, rng, 90, 520, 2, True) * drift(n, rng, 0.25, 0.25, 1.0) ** 1.5
    out += 0.22 * band(n, rng, 500, 2200, 2, True) * drift(n, rng, 0.35, 0.1, 1.0) ** 2
    out += 0.07 * c.formants(rng.standard_normal(n), [(760, 9.0, 1.0), (1180, 11.0, 0.6)], 0.0, True) * drift(n, rng, 0.3, 0.0, 1.0) ** 2 * 6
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


def amb_lap(rng):
    """Water lapping at posts and hulls."""
    n = secs(12)
    out = 0.05 * band(n, rng, 200, 1500, 1, True)
    at = 0.4
    while at < 11.5:
        q = secs(rng.uniform(0.9, 1.5))
        add_wrap(out, band(q, rng, 300, 2200, 1) * hump(q, 0.35, 0.8), at, rng.uniform(0.07, 0.14))
        for _ in range(int(rng.integers(2, 6))):
            m = secs(rng.uniform(0.04, 0.09))
            f = rng.uniform(220, 600)
            add_wrap(out, c.osc(c.gliss(m, f, f * rng.uniform(1.2, 1.7))) * hump(m, 0.2, 1.0), at + rng.uniform(0.1, 0.7), rng.uniform(0.1, 0.25))
        at += rng.uniform(1.3, 2.3)
    return out


def amb_trickle(rng):
    """A thin run of water: field channel, fountain, basin."""
    n = secs(10)
    return 0.6 * _blips(n, rng, 32, 600, 2800, 0.015, 0.045, 0.35) + 0.04 * band(n, rng, 1500, 7000, 1, True)


def amb_bubble(rng):
    """Something simmering or fermenting: slow fat bubbles and a breath of steam."""
    n = secs(8)
    return 0.6 * _blips(n, rng, 9, 140, 520, 0.03, 0.08, 0.5) + 0.03 * band(n, rng, 3000, 9000, 1, True) * drift(n, rng, 0.8, 0.5, 1.0)


def amb_bees(rng):
    """Bees working the pepper vines, and leaves moving."""
    n = secs(10)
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
    n = secs(10)
    out = np.zeros(n)
    for rep in range(2):
        for j, (f, g) in enumerate([(110.0, 0.8), (146.83, 1.0), (146.83 * 1.002, 0.9), (73.42, 1.0)]):
            y = I.pluck(f, 4.8, "sape", 0.6, j + rep)
            add_wrap(out, y, rep * 5.0 + j * 1.2, g)
    return c.fold(c.room(out, 1.8, 0.4), n)


def _people(n, rng, count, f_lo, f_hi, lively, scale=1.0):
    out = np.zeros(n)
    for j in range(count):
        child = scale > 1.1
        f0 = rng.uniform(f_lo, f_hi) if (j % 2 == 0 or child) else rng.uniform(f_lo * 1.6, f_hi * 1.6)      # men and women
        out += k.speaker(n, rng, f0, rng.uniform(4.2, 5.6), scale * (1.0 if j % 2 == 0 else 1.12), lively) * rng.uniform(0.4, 1.0)
    return out


def amb_murmur(rng):
    """A few people talking quietly indoors - no words, only the shape of talk."""
    n = secs(11)
    out = _people(n, rng, 4, 105, 150, 0.7)
    return bp(c.fold(c.room(out, 0.7, 0.5), n), 150, 2600, 1, True)


def amb_crowd(rng):
    """A market crowd: many voices at once, feet and movement under them."""
    n = secs(13)
    out = _people(n, rng, 13, 100, 160, 1.0)
    out = c.fold(c.room(out, 1.1, 0.7), n)
    out += 0.5 * c.rms(out) * band(n, rng, 250, 1800, 1, True) * drift(n, rng, 0.8, 0.6, 1.0)   # the crowd further off
    return bp(out, 140, 4500, 1, True)


def amb_feast(rng):
    """A feast: louder, higher spirits, laughter breaking out, bowls and cups."""
    n = secs(13)
    out = _people(n, rng, 11, 110, 175, 1.5)
    for _ in range(5):
        y = k.laugh(rng, rng.choice([150.0, 190.0, 260.0, 300.0]))
        add_wrap(out, c.level(y, -16, -3), rng.uniform(0, 13), 0.35 * c.rms(out) / 0.1)
    for _ in range(16):
        f = rng.uniform(1700, 3600)
        add_wrap(out, c.modes(0.25, [(f, 1.0, 0.05), (f * 2.3, 0.5, 0.03), (f * 3.7, 0.2, 0.02)]), rng.uniform(0, 13), 0.03 * rng.uniform(0.4, 1.0))
    out = c.fold(c.room(out, 1.0, 0.6), n)
    out += 0.4 * c.rms(out) * band(n, rng, 250, 2000, 1, True) * drift(n, rng, 0.8, 0.6, 1.0)
    return bp(out, 140, 5500, 1, True)


def amb_recite(rng):
    """School: children chanting their lesson together in sing-song - syllables on three notes, no words."""
    n = secs(9.6)
    out = np.zeros(n)
    tune = [1.0, 1.0, 1.125, 1.0, 0.84, 0.84, 1.0, 1.0, 1.125, 1.125, 1.0, 0.84, 0.75, 0.84, 1.0, 1.0]
    for child in range(5):
        f0 = rng.uniform(290, 330)
        scale = rng.uniform(1.2, 1.32)
        for rep in range(2):
            for j, r in enumerate(tune):
                if j % 8 == 7:
                    continue                         # everyone breathes
                q = secs(0.24)
                v = k.VOWELS[int(rng.integers(len(k.VOWELS)))]
                f = f0 * r * (1 + 0.02 * rng.standard_normal()) * np.ones(q)
                y = c.vox(f, hump(q, 0.25, 0.6), [(v[0] * scale, 130, 1.0), (v[1] * scale, 190, 0.7), (3300.0, 300, 0.25)], rng, 0.03, 0.9, 0.0, 12)
                add_wrap(out, y, rep * 4.8 + j * 0.3 + rng.normal(0, 0.02), 0.3)
    return bp(c.fold(c.room(out, 0.8, 0.5), n), 200, 5000, 1, True)


LOOPS = {
    "amb_day": (amb_day, -12.0, 0.5, 22050), "amb_dawn": (amb_dawn, -10.0, 0.5, 22050), "amb_night": (amb_night, -13.0, 0.5, 22050),
    "amb_rain": (amb_rain, -8.0, 0.0, 32000), "amb_sea": (amb_sea, -9.0, 0.0, 32000), "amb_river": (amb_river, -12.0, 0.0, 22050),
    "amb_fall": (amb_fall, -8.0, 0.0, 22050), "amb_jungle": (amb_jungle, -12.0, 0.5, 22050), "amb_wind": (amb_wind, -13.0, 0.0, 22050),
    "amb_fire": (amb_fire, -13.0, 0.0, 32000), "amb_lap": (amb_lap, -13.0, 0.0, 22050), "amb_trickle": (amb_trickle, -15.0, 0.0, 22050),
    "amb_bubble": (amb_bubble, -15.0, 0.0, 22050), "amb_bees": (amb_bees, -15.0, 0.0, 22050), "amb_drone": (amb_drone, -13.0, 0.5, 22050),
    "amb_murmur": (amb_murmur, -13.0, 0.5, 22050), "amb_crowd": (amb_crowd, -9.0, 0.5, 22050), "amb_feast": (amb_feast, -9.0, 0.5, 22050),
    "amb_recite": (amb_recite, -12.0, 0.5, 22050),
}
