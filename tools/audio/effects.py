"""One-shot effects. Each generator takes (rng, take) and returns a mono array at core.SR; the
take number lets a sound have deliberately different versions on top of the random variation.

FX: name -> dict(fn, takes, kind (0 interface, 1 world), gain dB, gap ms, spread (pitch), rms dB, long)
`long` sounds are stored as Vorbis, short ones as 16-bit WAV.
"""
import math
import numpy as np
from . import core as c
from . import critters as k
from . import instruments as I
from .core import SR, secs, bp, band, hump, expd, add, edges, modes, osc, gliss

FX = {}


def fx(name, takes=1, ui=False, gain=-6.0, gap=90, spread=0.04, rms=-14.0, long=False, rate=22050):
    def deco(fn):
        FX[name] = dict(fn=fn, takes=takes, kind=0 if ui else 1, gain=gain, gap=gap, spread=spread, rms=rms, long=long, rate=rate)
        return fn
    return deco


def buf(d):
    return np.zeros(secs(d))


def nz(rng, d, lo, hi, order=1):
    return band(secs(d), rng, lo, hi, order)


def thud(rng, f=90.0, d=0.25, drop=0.4, noise=0.3, hi=600.0):
    n = secs(d)
    t = np.arange(n) / SR
    y = osc(f * (1 + drop * np.exp(-t / 0.02))) * np.exp(-t / (d * 0.3))
    return y + noise * band(n, rng, 40, hi, 1) * np.exp(-t / (d * 0.15))


def click(rng, d=0.006, lo=1800, hi=9000):
    n = secs(d * 4)
    return band(n, rng, lo, hi, 1) * expd(n, d)


def swish(rng, d, lo, hi, peak=0.5, p=1.0):
    n = secs(d)
    return band(n, rng, lo, hi, 1) * hump(n, peak, p)


def knock(rng, f, d=0.1, hollow=0.5):
    return I.wood(float(f), d, int(rng.integers(100)), hollow)


def clink(rng, f, d=0.3, tau=0.06, ratios=(1.0, 2.32, 3.86, 5.9)):
    return modes(d, [(f * r * rng.uniform(0.98, 1.02), 1.0 / (i + 1), tau / (1 + 0.6 * i)) for i, r in enumerate(ratios)], rng, 0.001)


def scrape(rng, d, lo, hi, rate=60.0, depth=0.7):
    n = secs(d)
    t = np.arange(n) / SR
    return band(n, rng, lo, hi, 1) * (1 - depth + depth * np.abs(np.sin(np.pi * rate * t * (1 + 0.2 * np.sin(7 * t))))) * hump(n, 0.4, 0.7)


def blips(rng, d, rate, flo, fhi, up=0.3, shape=None):
    n = secs(d)
    out = np.zeros(n)
    for _ in range(max(1, int(rate * d))):
        q = secs(rng.uniform(0.015, 0.06))
        f = math.exp(rng.uniform(math.log(flo), math.log(fhi)))
        at = rng.uniform(0, d)
        g = rng.uniform(0.3, 1.0) * (shape[min(n - 1, int(at * SR))] if shape is not None else 1.0)
        add(out, osc(gliss(q, f, f * (1 + rng.uniform(0.05, up)))) * hump(q, 0.15, 1.0), at, g)
    return out


def crackles(rng, d, rate, shape=None, lo=1500, hi=9000):
    n = secs(d)
    out = np.zeros(n)
    for _ in range(int(rate * d)):
        at = rng.uniform(0, d)
        g = (rng.pareto(2.5) * 0.3 + 0.1) * (shape[min(n - 1, int(at * SR))] if shape is not None else 1.0)
        add(out, click(rng, rng.uniform(0.001, 0.004), lo, hi), at, min(g, 1.5))
    return out


# ================================================================ work

@fx("chop", 4, gain=-7, gap=110, spread=0.05)
def chop(rng, take):
    out = buf(0.22)
    f = rng.uniform(170, 300)
    add(out, knock(rng, f, 0.13, 0.7), 0, 1.0)
    add(out, click(rng, 0.003, 1500, 7000), 0, 0.8)
    add(out, thud(rng, 85, 0.12, 0.3, 0.3), 0.002, 0.6)
    return out


@fx("tree_fall", 2, gain=-4, gap=1500, spread=0.03, long=True)
def tree_fall(rng, take):
    out = buf(2.6)
    n = secs(0.8)
    t = np.arange(n) / SR
    groan = c.formants(np.sign(np.sin(2 * np.pi * np.cumsum(gliss(n, 38, 95)) / SR)) * rng.uniform(0.6, 1.0, n), [(260, 3, 1.0), (640, 4, 0.8), (1500, 4, 0.4)]) * hump(n, 0.7, 0.8)
    add(out, groan, 0, 0.5)
    add(out, crackles(rng, 0.9, 60, hump(secs(0.9), 0.7, 1.0), 800, 6000), 0.3, 0.5)
    add(out, swish(rng, 1.1, 1500, 8000, 0.6, 1.5), 0.6, 0.5)
    add(out, thud(rng, 55, 0.7, 0.5, 0.8, 500), 1.25, 1.6)
    add(out, swish(rng, 0.9, 2000, 9000, 0.1, 1.0), 1.3, 0.5)
    add(out, crackles(rng, 0.6, 40, hump(secs(0.6), 0.1, 1.0), 800, 6000), 1.3, 0.4)
    return c.room(out, 0.9, 0.2)


@fx("saw", 3, gain=-8, gap=500, long=True)
def saw(rng, take):
    out = buf(0.95)
    for j, (at, lo) in enumerate([(0.0, 900), (0.42, 700)]):
        y = scrape(rng, 0.38, lo, lo * 6, rng.uniform(75, 95), 0.8)
        add(out, c.formants(y, [(1200 if j == 0 else 950, 3, 1.0), (2600, 3, 0.6)], 0.3), at, 1.0 if j == 0 else 0.8)
    return out


@fx("hoe", 3, gain=-8, gap=120, spread=0.06)
def hoe(rng, take):
    out = buf(0.24)
    add(out, thud(rng, rng.uniform(95, 125), 0.16, 0.3, 0.6, 700), 0, 1.0)
    add(out, nz(rng, 0.12, 400, 2800) * expd(secs(0.12), 0.03), 0.004, 0.5)
    add(out, crackles(rng, 0.12, 60, None, 1200, 5000), 0.05, 0.12)
    return out


@fx("plant", 3, gain=-9, gap=120, spread=0.06)
def plant(rng, take):
    out = buf(0.3)
    add(out, swish(rng, 0.16, 250, 1900, 0.25, 1.0), 0, 0.8)
    add(out, blips(rng, 0.2, 40, 300, 900, 0.8), 0.02, 0.5)
    q = secs(0.07)
    add(out, osc(gliss(q, 260, 700)) * hump(q, 0.3, 1.0), 0.14, 0.7)
    return out


@fx("thresh", 3, gain=-8, gap=160, spread=0.05)
def thresh(rng, take):
    out = buf(0.5)
    add(out, swish(rng, 0.12, 800, 6000, 0.8, 1.5), 0, 0.3)
    add(out, nz(rng, 0.1, 500, 6500) * expd(secs(0.1), 0.02), 0.11, 1.0)
    add(out, thud(rng, 140, 0.1, 0.2, 0.2), 0.11, 0.5)
    add(out, crackles(rng, 0.3, 140, hump(secs(0.3), 0.1, 1.0), 2500, 9000), 0.13, 0.25)
    return out


@fx("pound", 3, gain=-6, gap=140, spread=0.05)
def pound(rng, take):
    out = buf(0.32)
    f = rng.uniform(105, 135)
    add(out, modes(0.3, [(f, 1.0, 0.07), (f * 2.05, 0.5, 0.04), (f * 3.3, 0.2, 0.02)]), 0, 1.0)
    add(out, thud(rng, 70, 0.2, 0.5, 0.4), 0, 0.7)
    add(out, click(rng, 0.004, 800, 4000), 0, 0.3)
    return out


@fx("mallet", 4, gain=-6, gap=110, spread=0.05)
def mallet(rng, take):
    """A wooden maul on a hardwood wedge: a short dry knock, and the log's low answer under it."""
    out = buf(0.26)
    f = rng.uniform(330, 420)
    add(out, knock(rng, f, 0.07, 0.25), 0, 1.0)
    add(out, knock(rng, f * 0.52, 0.12, 0.6), 0.001, 0.5)
    add(out, thud(rng, 95, 0.14, 0.35, 0.25), 0.002, 0.55)
    add(out, click(rng, 0.003, 1200, 5000), 0, 0.45)
    return out


@fx("wood_crack", 3, gain=-5, gap=900, spread=0.03)
def wood_crack(rng, take):
    """A log opening along the grain: one sharp crack, the fibres tearing, the two halves settling on the ground."""
    out = buf(0.95)
    add(out, click(rng, 0.004, 900, 8000), 0, 1.0)
    add(out, knock(rng, rng.uniform(210, 260), 0.1, 0.5), 0.002, 0.8)
    add(out, crackles(rng, 0.3, 90, hump(secs(0.3), 0.05, 1.0), 1200, 7000), 0.02, 0.6)
    add(out, thud(rng, 80, 0.2, 0.3, 0.3), 0.34, 0.7)
    add(out, knock(rng, 150, 0.12, 0.7), 0.36, 0.5)
    add(out, thud(rng, 72, 0.18, 0.3, 0.3), 0.47, 0.45)
    return out


@fx("net_splash", 2, gain=-7, gap=600, long=True)
def net_splash(rng, take):
    out = buf(1.3)
    add(out, swish(rng, 0.35, 1500, 7000, 0.7, 1.2), 0, 0.3)
    add(out, swish(rng, 0.7, 350, 7000, 0.08, 0.8), 0.33, 1.0)
    add(out, blips(rng, 0.7, 50, 300, 1800, 0.5, hump(secs(0.7), 0.15, 1.0)), 0.36, 0.5)
    return out


@fx("fish_flop", 3, gain=-9, gap=200, spread=0.06)
def fish_flop(rng, take):
    out = buf(0.5)
    at = 0.0
    for j in range(int(rng.integers(2, 4))):
        add(out, nz(rng, 0.06, 400, 3500) * expd(secs(0.06), 0.012), at, 1.0 - 0.2 * j)
        add(out, blips(rng, 0.1, 50, 400, 1500, 0.5), at + 0.01, 0.4)
        at += rng.uniform(0.1, 0.17)
    return out


@fx("hammer_anvil", 4, gain=-7, gap=110, spread=0.03, rate=32000)
def hammer_anvil(rng, take):
    out = buf(0.5)
    f = rng.uniform(1900, 2300)
    hit = modes(0.45, [(f, 1.0, 0.09), (f * 1.52, 0.7, 0.07), (f * 2.41, 0.5, 0.05), (f * 3.6, 0.3, 0.03), (430, 0.5, 0.03)], rng, 0.0008)
    add(out, hit, 0, 1.0)
    add(out, click(rng, 0.002, 2500, 11000), 0, 0.7)
    if take == 3:
        add(out, hit, 0.11, 0.35)
    return out


@fx("bellows", 2, gain=-9, gap=700, long=True)
def bellows(rng, take):
    out = buf(1.2)
    add(out, swish(rng, 0.55, 250, 2600, 0.6, 0.8), 0, 1.0)
    add(out, swish(rng, 0.5, 180, 1500, 0.3, 0.8), 0.6, 0.6)
    add(out, creak(rng, 0) * 0.25, 0.5, 1.0)
    return out


@fx("pick", 4, gain=-7, gap=120, spread=0.05, rate=32000)
def pick(rng, take):
    out = buf(0.4)
    f = rng.uniform(1500, 2100)
    add(out, modes(0.12, [(f, 1.0, 0.018), (f * 1.7, 0.7, 0.012), (f * 2.9, 0.4, 0.008)], rng, 0.0005), 0, 1.0)
    add(out, click(rng, 0.002, 2500, 11000), 0, 0.8)
    add(out, thud(rng, 120, 0.1, 0.2, 0.5, 900), 0, 0.5)
    for j in range(int(rng.integers(2, 6))):
        add(out, modes(0.04, [(rng.uniform(900, 2600), 1.0, 0.006)], rng, 0.0005), rng.uniform(0.06, 0.3), rng.uniform(0.1, 0.3))
    return out


@fx("pan_wash", 2, gain=-9, gap=900, long=True)
def pan_wash(rng, take):
    n = secs(1.6)
    t = np.arange(n) / SR
    sw = 0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(2.2, 2.8) * t)
    out = band(n, rng, 1500, 8000, 1) * (0.25 + 0.75 * sw ** 2) * hump(n, 0.3, 0.6)
    out += 0.6 * blips(rng, 1.6, 30, 400, 1800, 0.4, sw * hump(n, 0.3, 0.6))
    out += 0.5 * crackles(rng, 1.6, 70, sw, 1500, 7000)
    return out


@fx("ore_drop", 3, gain=-8, gap=160, spread=0.05)
def ore_drop(rng, take):
    out = buf(0.45)
    at = 0.0
    for j in range(int(rng.integers(2, 5))):
        f = rng.uniform(650, 1500)
        add(out, modes(0.07, [(f, 1.0, 0.012), (f * 1.9, 0.6, 0.008), (f * 3.1, 0.3, 0.005)], rng, 0.0005), at, rng.uniform(0.5, 1.0))
        add(out, thud(rng, 150, 0.06, 0.2, 0.3), at, 0.3)
        at += rng.uniform(0.04, 0.12)
    return out


@fx("loom", 3, gain=-9, gap=300, spread=0.04)
def loom(rng, take):
    out = buf(0.55)
    add(out, swish(rng, 0.1, 1500, 6000, 0.5, 1.5), 0, 0.15)
    add(out, knock(rng, rng.uniform(850, 1000), 0.06, 0.2), 0.09, 0.8)
    add(out, knock(rng, rng.uniform(280, 330), 0.12, 0.8), 0.24, 1.0)
    add(out, knock(rng, rng.uniform(280, 330), 0.12, 0.8), 0.38, 0.8)
    return out


@fx("stir_pot", 2, gain=-10, gap=500, long=True)
def stir_pot(rng, take):
    out = buf(0.95)
    for j in range(2):
        y = scrape(rng, 0.4, 500, 3200, rng.uniform(18, 26), 0.5)
        add(out, c.formants(y, [(360, 4, 1.0), (840, 5, 0.8), (1900, 4, 0.3)], 0.15), j * 0.45, 1.0)
    add(out, clink(rng, 780, 0.2, 0.05), 0.02, 0.2)
    return out


@fx("sizzle", 2, gain=-10, gap=800, long=True, rate=32000)
def sizzle(rng, take):
    n = secs(1.7)
    t = np.arange(n) / SR
    env = (0.35 + 0.65 * np.exp(-t / 0.3)) * np.clip((1.7 - t) / 0.6, 0, 1) * np.clip(t / 0.01, 0, 1)
    out = band(n, rng, 3000, 11000, 1) * env * c.drift(n, rng, 9.0, 0.6, 1.0, False)
    return out + 0.7 * crackles(rng, 1.7, 90, env, 2500, 10000)


@fx("roti_slap", 3, gain=-7, gap=200, spread=0.05)
def roti_slap(rng, take):
    out = buf(0.3)
    add(out, swish(rng, 0.09, 700, 5000, 0.8, 1.5), 0, 0.2)
    add(out, nz(rng, 0.08, 200, 2600) * expd(secs(0.08), 0.016), 0.085, 1.0)
    add(out, thud(rng, 115, 0.13, 0.2, 0.3), 0.085, 0.8)
    return out


@fx("pour_tea", 2, gain=-9, gap=1200, long=True)
def pour_tea(rng, take):
    """The long pour between two cups: the note of the stream climbs as the cup fills, then froth."""
    d = rng.uniform(1.7, 2.0)
    n = secs(d)
    out = np.zeros(n)
    env = hump(n, 0.15, 0.5)
    for _ in range(int(120 * d)):
        at = rng.uniform(0, d - 0.1)
        f = 450 * (1 + 2.2 * (at / d) ** 1.5) * rng.uniform(0.75, 1.35)
        q = secs(rng.uniform(0.015, 0.04))
        add(out, osc(gliss(q, f, f * 1.25)) * hump(q, 0.2, 1.0), at, rng.uniform(0.3, 1.0) * env[int(at * SR)])
    out += 0.25 * band(n, rng, 900, 6000, 1) * env
    add(out, swish(rng, 0.35, 2500, 9000, 0.2, 1.0), d - 0.4, 0.15)
    return out


@fx("pour_water", 2, gain=-10, gap=800, long=True)
def pour_water(rng, take):
    d = rng.uniform(0.9, 1.2)
    n = secs(d)
    env = hump(n, 0.2, 0.6)
    return 0.8 * blips(rng, d, 90, 350, 1600, 0.4, env) + 0.3 * band(n, rng, 600, 5000, 1) * env


@fx("cup", 3, gain=-11, gap=150, spread=0.05, rate=32000)
def cup(rng, take):
    out = buf(0.3)
    f = rng.uniform(2100, 2900)
    add(out, clink(rng, f, 0.25, 0.05), 0, 1.0)
    if take != 1:
        add(out, clink(rng, f * 1.07, 0.2, 0.04), rng.uniform(0.05, 0.09), 0.5)
    add(out, knock(rng, 420, 0.05, 0.3), 0.0, 0.3)
    return out


@fx("broom", 3, gain=-10, gap=350, spread=0.05)
def broom(rng, take):
    out = buf(0.62)
    for j in range(2):
        add(out, scrape(rng, 0.27, 2500, 9000, rng.uniform(35, 50), 0.5), j * 0.31, 1.0 - 0.2 * j)
    return out


@fx("water_draw", 2, gain=-8, gap=1500, long=True)
def water_draw(rng, take):
    out = buf(2.1)
    add(out, c.room(swish(rng, 0.5, 300, 4500, 0.08, 0.8) + 0.5 * blips(rng, 0.5, 40, 250, 1200, 0.5), 0.8, 0.5), 0.0, 0.8)
    add(out, creak(rng, 1), 0.65, 0.4)
    add(out, creak(rng, 2), 1.0, 0.35)
    add(out, pour_water(rng, 0), 1.2, 0.7)
    return out


@fx("footsteps", 3, gain=-13, gap=140, spread=0.07)
def footsteps(rng, take):
    out = buf(0.16)
    add(out, nz(rng, 0.12, 70, 650, 2) * expd(secs(0.12), 0.022), 0, 1.0)
    add(out, nz(rng, 0.08, 1200, 5000) * hump(secs(0.08), 0.3, 1.0), 0.01, 0.12)
    return out


@fx("footsteps_plank", 3, gain=-12, gap=140, spread=0.07)
def footsteps_plank(rng, take):
    out = buf(0.2)
    add(out, knock(rng, rng.uniform(140, 210), 0.14, 0.9), 0, 1.0)
    add(out, nz(rng, 0.06, 80, 500, 2) * expd(secs(0.06), 0.015), 0, 0.6)
    return out


@fx("cart", 2, gain=-9, gap=1500, long=True)
def cart(rng, take):
    n = secs(1.9)
    t = np.arange(n) / SR
    rot = rng.uniform(4.5, 6.5)
    out = band(n, rng, 50, 420, 2) * (0.6 + 0.4 * np.sin(2 * np.pi * rot * t) ** 2) * hump(n, 0.4, 0.5)
    for j in range(int(1.7 * rot)):
        q = secs(0.08)
        add(out, k.whistle(gliss(q, 1150, 1500), hump(q, 0.5, 1.0), 0.3, 0.1), 0.1 + j / rot, 0.07)
        add(out, knock(rng, rng.uniform(200, 380), 0.07, 0.6), 0.1 + (j + rng.uniform(0.3, 0.7)) / rot, rng.uniform(0.1, 0.3))
    return out * hump(n, 0.4, 0.4)


# ================================================================ animals and people

def _wrap(name, fn, takes, gain=-8.0, gap=600, long=True, rms=-16.0, spread=0.03, room=None, rate=22050):
    def gen(rng, take):
        y = fn(rng, take)
        return c.room(y, room[0], room[1]) if room else y
    FX[name] = dict(fn=gen, takes=takes, kind=1, gain=gain, gap=gap, spread=spread, rms=rms, long=long, rate=rate)


_wrap("rooster", lambda r, t: k.rooster(r), 2, -7, 2500, room=(0.6, 0.15))
_wrap("hens", lambda r, t: k.hens(r), 3, -11, 500)
_wrap("duck", lambda r, t: k.duck(r), 2, -10, 500, long=False)
_wrap("buffalo", lambda r, t: k.buffalo(r), 2, -8, 1500)
_wrap("cat", lambda r, t: k.cat(r), 2, -11, 1000)
_wrap("deer_call", lambda r, t: k.deer(r), 2, -9, 1000, room=(0.9, 0.3))
_wrap("tiger_growl", lambda r, t: k.tiger(r, False), 2, -6, 2000)
_wrap("tiger_roar", lambda r, t: k.tiger(r, True), 2, -3, 3000, room=(1.2, 0.3))
_wrap("tiger_far", lambda r, t: bp(c.room(k.tiger(r, True), 2.4, 1.2), 60, 700), 2, -8, 5000)
_wrap("hornbill", lambda r, t: k.hornbill(r, t == 1), 2, -9, 2000, room=(1.6, 0.5))
_wrap("monkey", lambda r, t: k.monkey(r), 2, -10, 1500, room=(1.2, 0.4))
_wrap("gecko", lambda r, t: k.gecko(r, t == 0), 2, -11, 2500)
_wrap("baby_cry", lambda r, t: k.cry(r), 2, -9, 3000)
_wrap("children_laugh", lambda r, t: sum_at([(k.laugh(r, f0, 1.25), at) for f0, at in ((330.0, 0.0), (390.0, 0.18), (300.0, 0.45))]), 2, -10, 2000, room=(0.6, 0.2))
_wrap("laugh", lambda r, t: k.laugh(r, [150.0, 210.0, 260.0][t]), 3, -11, 1500)
_wrap("owl", lambda r, t: k.owl(r), 3, -10, 3000, room=(1.8, 0.6))
_wrap("gull", lambda r, t: k.gull(r), 3, -11, 1500, room=(1.0, 0.3))
_wrap("sea_eagle", lambda r, t: k.sea_eagle(r, t == 1), 2, -10, 2500, room=(1.2, 0.4))
_wrap("frog", lambda r, t: k.frog(r), 3, -12, 700, long=False)
_wrap("bird_song", lambda r, t: [k.bulbul, k.robin, k.koel, k.dove, k.chips][t](r), 5, -12, 1500, rate=32000)
_wrap("bird_lone", lambda r, t: k.lone(r), 3, -12, 2500, room=(1.4, 0.5))
_wrap("cough", lambda r, t: k.cough(r), 2, -13, 2000, long=False)
_wrap("kiai", lambda r, t: k.shout(r, r.uniform(190, 250), r.uniform(0.2, 0.3), 0.1, 0.3, [(750, 1250), (600, 1900), (720, 1250)][t]), 3, -9, 500, long=False, room=(0.5, 0.15))
_wrap("work_call", lambda r, t: sum_at([(k.shout(r, 200.0, 0.32, 0.1, 0.1, (550, 1800)), 0.0), (k.shout(r, 165.0, 0.45, 0.05, 0.2, (480, 850)), 0.42)]), 2, -9, 2500, room=(1.0, 0.3))
_wrap("vendor_call", lambda r, t: k.sung(r, [[(1.0, 0.25), (1.26, 0.5), (0.84, 0.5)], [(1.0, 0.18), (1.0, 0.18), (1.33, 0.6)], [(1.19, 0.4), (1.0, 0.25), (0.75, 0.55)]][t], [215.0, 300.0, 180.0][t]), 3, -9, 2500, room=(0.8, 0.25))


def sum_at(parts):
    n = max(len(y) + secs(at) for y, at in parts)
    out = np.zeros(n)
    for y, at in parts:
        add(out, y, at)
    return out


@fx("cheer", 2, gain=-7, gap=2500, long=True, rms=-16)
def cheer(rng, take):
    out = buf(2.6)
    for j in range(12):
        f0 = rng.choice([130.0, 150.0, 175.0, 240.0, 280.0, 320.0])
        d = rng.uniform(1.0, 1.9)
        y = k.shout(rng, f0, d, 0.25, 0.1, (700, 1300) if j % 2 else (600, 1800), 1.0 if f0 < 200 else 1.15, 0.2)
        add(out, y, rng.uniform(0.0, 0.5), rng.uniform(0.4, 1.0))
    add(out, _applause(rng, 2.2, 55), 0.3, 0.25 * c.rms(out) / 0.05)
    return c.room(out, 1.0, 0.35)


def _applause(rng, d, rate):
    n = secs(d)
    out = np.zeros(n)
    shape = hump(n, 0.25, 0.6)
    for _ in range(int(rate * d)):
        at = rng.uniform(0, d - 0.05)
        q = secs(0.03)
        lo = rng.uniform(700, 1400)
        add(out, band(q, rng, lo, lo * 3.2, 2) * expd(q, 0.006), at, rng.uniform(0.3, 1.0) * shape[int(at * SR)])
    return out


@fx("clap", 2, gain=-9, gap=2000, long=True, rms=-16)
def clap(rng, take):
    return c.room(_applause(rng, 2.0, 45), 0.6, 0.2)


# ================================================================ town and ceremony

@fx("drum_call", 1, gain=-3, gap=4000, long=True, spread=0.0)
def drum_call(rng, take):
    """The great drum calling the people: slow strokes that quicken into a roll and one last blow."""
    out = buf(5.2)
    at, gap = 0.0, 0.8
    j = 0
    while at < 3.6:
        add(out, I.lion_drum("dong", j % 3), at, 0.75 + 0.07 * min(j, 4))
        at += gap
        gap = max(0.1, gap * 0.8)
        j += 1
    add(out, I.lion_drum("dong", 1), 4.0, 1.3)
    return c.room(bp(out, 30, 5000), 1.4, 0.3)


@fx("gong_big", 1, gain=-3, gap=3000, long=True, spread=0.0)
def gong_big(rng, take):
    return c.room(I.gong(61.0, 7.0, 1.3, 0.7), 2.2, 0.3)[: secs(8.0)]


@fx("gong_small", 2, gain=-7, gap=1500, long=True, spread=0.0)
def gong_small(rng, take):
    return c.room(I.gong([196.0, 233.0][take], 3.0, 1.6, 0.4), 1.5, 0.25)[: secs(3.6)]


@fx("bell_temple", 1, gain=-6, gap=3000, long=True, spread=0.0)
def bell_temple(rng, take):
    return c.room(I.chime(410.0, 4.5, "temple"), 2.0, 0.3)[: secs(5.0)]


@fx("beduk", 1, gain=-3, gap=6000, long=True, spread=0.0)
def beduk(rng, take):
    """The mosque drum: three slow strokes, then a quickening run to a last one."""
    out = buf(7.0)
    times = [0.0, 1.1, 2.2, 3.1, 3.7, 4.15, 4.5, 4.78, 5.0, 5.18, 5.34, 5.9]
    for j, at in enumerate(times):
        add(out, I.beduk(j % 3), at, 1.0 if j in (0, 1, 2, 11) else 0.55 + 0.03 * j)
    return c.room(out, 1.8, 0.35)[: secs(8.0)]


@fx("handbell", 2, gain=-10, gap=500, long=True, spread=0.0, rate=32000)
def handbell(rng, take):
    out = buf(1.0)
    f = [2050.0, 2480.0][take]
    for j, at in enumerate([0.0, 0.16, 0.3] if take == 0 else [0.0, 0.19]):
        add(out, I.chime(f, 0.8, "hand"), at, 1.0 - 0.2 * j)
    return out


@fx("lion_drum_hit", 3, gain=-4, gap=120, spread=0.02)
def lion_drum_hit(rng, take):
    out = buf(0.8)
    add(out, I.lion_drum("dong", take), 0, 1.0)
    if take == 1:
        add(out, I.lion_drum("tak", 0), 0.16, 0.6)
    if take == 2:
        add(out, I.lion_drum("dung", 1), 0.14, 0.7)
    return out


@fx("cymbal_crash", 2, gain=-8, gap=300, long=True, spread=0.02, rate=44100)
def cymbal_crash(rng, take):
    return I.cymbal(1.5 if take == 0 else 0.5, 1.0, take == 1, take)


@fx("kompang_roll", 1, gain=-5, gap=2500, long=True, spread=0.0)
def kompang_roll(rng, take):
    out = buf(2.6)
    m = 30
    for j in range(m):
        at = 2.0 * j / m + rng.normal(0, 0.006)
        g = 0.3 + 0.7 * j / m
        add(out, I.frame("pak" if j % 2 else "tik", 150.0, j % 3), max(0, at), g * 0.8)
        if j % 4 == 0:
            add(out, I.frame("bum", 138.0, j % 3), max(0, at), g)
    add(out, I.frame("bum", 150.0, 1), 2.08, 1.3)
    add(out, I.frame("pak", 150.0, 2), 2.08, 1.0)
    return c.room(out, 0.7, 0.2)


@fx("firework_launch", 2, gain=-9, gap=300, long=True)
def firework_launch(rng, take):
    d = rng.uniform(0.8, 1.1)
    n = secs(d)
    f = gliss(n, rng.uniform(500, 800), rng.uniform(2200, 3200))
    y = k.whistle(f * (1 + 0.02 * np.sin(2 * np.pi * 40 * np.arange(n) / SR)), hump(n, 0.6, 0.6), 0.3, 0.1)
    return 0.5 * y + 0.5 * band(n, rng, 1500, 8000, 1) * hump(n, 0.5, 0.6) * c.drift(n, rng, 30, 0.5, 1.0, False)


@fx("firework_burst_small", 3, gain=-6, gap=120, spread=0.06)
def firework_burst_small(rng, take):
    out = buf(0.5)
    add(out, click(rng, 0.004, 600, 9000), 0, 1.0)
    add(out, thud(rng, rng.uniform(90, 140), 0.2, 0.6, 0.8, 1500), 0, 1.0)
    add(out, crackles(rng, 0.35, 70, hump(secs(0.35), 0.1, 1.0)), 0.05, 0.3)
    return out


@fx("firework_burst_big", 2, gain=-3, gap=250, long=True, spread=0.04)
def firework_burst_big(rng, take):
    out = buf(2.6)
    add(out, click(rng, 0.006, 300, 8000), 0, 1.0)
    add(out, thud(rng, rng.uniform(48, 64), 1.0, 0.8, 1.2, 900), 0, 1.5)
    add(out, nz(rng, 0.5, 100, 2500) * expd(secs(0.5), 0.1), 0, 0.6)
    add(out, crackles(rng, 1.6, 110, hump(secs(1.6), 0.2, 1.0)), 0.25, 0.35)
    return c.room(out, 1.6, 0.35)[: secs(3.2)]


@fx("firework_crackle", 2, gain=-9, gap=400, long=True, rate=32000)
def firework_crackle(rng, take):
    return crackles(rng, 1.5, 150, hump(secs(1.5), 0.25, 0.8), 2000, 11000)


@fx("firecracker_string", 2, gain=-5, gap=1500, long=True, rate=32000)
def firecracker_string(rng, take):
    d = rng.uniform(2.4, 2.9)
    out = buf(d + 0.3)
    at = 0.05
    while at < d:
        x = at / d
        g = rng.uniform(0.5, 1.0)
        add(out, click(rng, 0.003, 500, 10000), at, g)
        add(out, nz(rng, 0.04, 300, 5000) * expd(secs(0.04), 0.008), at, g * 0.8)
        add(out, thud(rng, rng.uniform(110, 180), 0.07, 0.4, 0.5, 1200), at, g * 0.6)
        at += rng.uniform(0.02, 0.07) * (2.5 if x < 0.08 or x > 0.92 else 1.0)
    return c.room(out, 0.8, 0.2)[: secs(d + 0.5)]


@fx("bamboo_cannon", 2, gain=-3, gap=1000, long=True)
def bamboo_cannon(rng, take):
    out = buf(1.4)
    f = rng.uniform(78, 96)
    add(out, modes(0.9, [(f, 1.0, 0.16), (f * 2.0, 0.6, 0.1), (f * 3.02, 0.35, 0.07), (f * 4.05, 0.2, 0.05)]), 0, 1.2)
    add(out, nz(rng, 0.3, 80, 1800) * expd(secs(0.3), 0.045), 0, 1.0)
    add(out, click(rng, 0.004, 400, 6000), 0, 0.8)
    return c.room(out, 1.5, 0.4)[: secs(2.2)]


@fx("fountain_fizz", 1, gain=-10, gap=1500, long=True, rate=32000)
def fountain_fizz(rng, take):
    n = secs(2.2)
    env = hump(n, 0.25, 0.6)
    return band(n, rng, 3000, 12000, 1) * env * c.drift(n, rng, 14, 0.6, 1.0, False) + 0.8 * crackles(rng, 2.2, 120, env, 2500, 11000)


@fx("ember_hiss", 2, gain=-10, gap=200, spread=0.05, rate=32000)
def ember_hiss(rng, take):
    n = secs(0.4)
    return band(n, rng, 3500, 11000, 1) * np.exp(-np.arange(n) / SR / 0.09) * np.clip(np.arange(n) / SR / 0.004, 0, 1) + 0.5 * crackles(rng, 0.4, 50, hump(n, 0.1, 1.0))


@fx("swat", 2, gain=-8, gap=400, spread=0.05)
def swat(rng, take):
    out = buf(0.25)
    add(out, swish(rng, 0.07, 900, 6000, 0.85, 2.0), 0, 0.4)
    add(out, nz(rng, 0.05, 500, 5000) * expd(secs(0.05), 0.008), 0.068, 1.0)
    add(out, knock(rng, 330, 0.06, 0.4), 0.068, 0.5)
    return out


# ---- a fight: everything of a blow sounds on the moment it lands (click, body, thump); heavier is lower and longer

@fx("swing", 3, gain=-13, gap=120, spread=0.07)
def swing(rng, take):
    out = buf(0.2)
    add(out, swish(rng, 0.16, 1200, 7000, 0.45, 1.6), 0, 1.0)
    return out


@fx("hit", 4, gain=-8, gap=70, spread=0.06)
def hit(rng, take):
    out = buf(0.2)
    add(out, click(rng, 0.004, 2400, 4200), 0, 0.9)
    add(out, nz(rng, 0.09, 500, 1100) * expd(secs(0.09), 0.02), 0.001, 1.0)
    add(out, thud(rng, rng.uniform(150, 190), 0.12, 0.6, 0.25, 500), 0.002, 0.55)
    return out


@fx("hit_heavy", 3, gain=-6, gap=120, spread=0.05)
def hit_heavy(rng, take):
    out = buf(0.29)
    add(out, click(rng, 0.005, 1800, 3600), 0, 0.8)
    add(out, nz(rng, 0.12, 300, 900) * expd(secs(0.12), 0.03), 0.001, 1.0)
    add(out, thud(rng, rng.uniform(85, 105), 0.26, 0.9, 0.3, 400), 0.002, 1.0)
    return out


@fx("clang", 3, gain=-8, gap=120, spread=0.05)
def clang(rng, take):
    out = buf(0.29)
    f = rng.uniform(1500, 1900)
    add(out, modes(0.28, [(f, 1.0, 0.05), (f * 1.47, 0.8, 0.04), (f * 2.3, 0.6, 0.03), (f * 3.4, 0.35, 0.02), (f * 0.52, 0.3, 0.02)], rng, 0.0006), 0, 1.0)
    add(out, click(rng, 0.002, 3000, 10000), 0, 0.8)
    return out


@fx("body_fall", 2, gain=-9, gap=300, spread=0.06)
def body_fall(rng, take):
    out = buf(0.29)
    add(out, thud(rng, rng.uniform(62, 78), 0.24, 0.5, 0.9, 450), 0, 1.0)
    add(out, swish(rng, 0.18, 900, 4000, 0.15, 1.0), 0.01, 0.2)
    return out


@fx("fly_buzz", 2, gain=-14, gap=1500, long=True)
def fly_buzz(rng, take):
    n = secs(rng.uniform(1.0, 1.5))
    f = rng.uniform(175, 215) * (1 + 0.1 * c.drift(n, rng, 3.0, -1.0, 1.0, False))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(h * ph + h) / h ** 0.8 for h in range(1, 13))
    return bp(y, 150, 5000) * c.drift(n, rng, 2.5, 0.1, 1.0, False) ** 1.5 * hump(n, 0.5, 0.5)


@fx("coin_tin", 3, gain=-9, gap=150, spread=0.04, rate=32000)
def coin_tin(rng, take):
    out = buf(0.3)
    f = rng.uniform(1050, 1350)
    add(out, clink(rng, f, 0.25, 0.045, (1.0, 2.2, 3.6, 5.3)), 0, 1.0)
    add(out, clink(rng, f * 1.12, 0.2, 0.035, (1.0, 2.2, 3.6, 5.3)), rng.uniform(0.05, 0.08), 0.5)
    add(out, thud(rng, 200, 0.05, 0.1, 0.3), 0, 0.3)
    return out


def _conch(rng, f0, d):
    n = secs(d)
    x = np.linspace(0, 1, n)
    f = f0 * (0.94 + 0.08 * np.clip(x / 0.15, 0, 1) + 0.01 * np.sin(2 * np.pi * 4.5 * x * d))
    y = c.vox(f, hump(n, 0.2, 0.45), [(880, 220, 1.0), (1750, 350, 0.6), (2700, 500, 0.2)], rng, 0.12, 1.1, 0.1, 14)
    return c.room(y, 2.0, 0.5)


@fx("ship_horn_conch", 1, gain=-5, gap=5000, long=True, spread=0.0)
def ship_horn_conch(rng, take):
    out = buf(5.5)
    add(out, _conch(rng, 262.0, 2.4), 0, 1.0)
    add(out, I.gong(98.0, 3.5, 1.2, 0.4), 1.9, 0.5)
    return out


@fx("conch", 1, gain=-8, gap=3000, long=True, spread=0.0)
def conch(rng, take):
    return _conch(rng, 392.0, 1.3)


@fx("thunder", 3, gain=-5, gap=6000, long=True, spread=0.03)
def thunder(rng, take):
    d = [4.5, 5.5, 3.8][take]
    n = secs(d)
    t = np.arange(n) / SR
    env = np.zeros(n)
    for j in range(int(rng.integers(3, 6))):
        at = rng.uniform(0, d * 0.5)
        env += rng.uniform(0.4, 1.0) * np.where(t > at, np.exp(-(t - at) / rng.uniform(0.5, 1.3)), 0)
    y = band(n, rng, 28, 190 if take else 320, 2) * env * c.drift(n, rng, 5.0, 0.4, 1.0, False)
    if take == 0:
        add(y, nz(rng, 0.25, 150, 2200) * expd(secs(0.25), 0.05), 0.0, 1.5)
    return edges(c.room(y, 2.4, 0.5), 0.02, 1.0)


# ================================================================ sounds of particular buildings

@fx("creak", 3, gain=-11, gap=800, spread=0.06)
def creak(rng, take):
    """Stick-slip: a slowing train of little jerks ringing a few wooden resonances."""
    d = rng.uniform(0.3, 0.5)
    n = secs(d)
    rate = gliss(n, rng.uniform(70, 110), rng.uniform(30, 45))
    ph = np.cumsum(rate) / SR
    imp = np.diff(np.floor(ph), prepend=0.0) * rng.uniform(0.5, 1.0, n)
    f = rng.uniform(280, 420)
    y = np.zeros(n)
    for fc, a, tau in ((f, 1.0, 0.012), (f * 2.6, 0.7, 0.008), (f * 5.1, 0.35, 0.005)):
        k = secs(tau * 6)
        t = np.arange(k) / SR
        y += a * np.convolve(imp, np.sin(2 * np.pi * fc * t) * np.exp(-t / tau))[:n]
    return y * hump(n, 0.3, 0.5)


@fx("bowstring", 2, gain=-9, gap=400, spread=0.05)
def bowstring(rng, take):
    out = buf(0.45)
    f = rng.uniform(105, 140)
    add(out, I.pluck(f, 0.35, "pipa", 0.9, take)[: secs(0.35)] * expd(secs(0.35), 0.07), 0, 1.0)
    add(out, swish(rng, 0.2, 2500, 9000, 0.15, 1.5), 0.01, 0.35)
    return out


@fx("fletch", 2, gain=-13, gap=400, spread=0.06)
def fletch(rng, take):
    out = buf(0.4)
    for j in range(2):
        add(out, scrape(rng, 0.14, 2000, 7500, rng.uniform(90, 130), 0.5), j * 0.19, 1.0)
    return out


@fx("rustle", 3, gain=-14, gap=400, spread=0.07)
def rustle(rng, take):
    n = secs(rng.uniform(0.3, 0.45))
    return band(n, rng, 2500, 9500, 1) * c.drift(n, rng, 18, 0.0, 1.0, False) ** 2 * hump(n, 0.4, 0.6)


@fx("sack_drop", 2, gain=-8, gap=500, spread=0.06)
def sack_drop(rng, take):
    out = buf(0.4)
    add(out, thud(rng, rng.uniform(60, 80), 0.25, 0.3, 1.2, 500), 0, 1.0)
    add(out, swish(rng, 0.25, 1000, 5000, 0.1, 1.0), 0.02, 0.12)
    return out


@fx("abacus", 3, gain=-13, gap=300, spread=0.05)
def abacus(rng, take):
    out = buf(0.5)
    at = 0.0
    for j in range(int(rng.integers(3, 7))):
        add(out, knock(rng, rng.uniform(1500, 2300), 0.03, 0.1), at, rng.uniform(0.5, 1.0))
        at += rng.uniform(0.04, 0.1)
    return out


@fx("shop_bell", 1, gain=-12, gap=1500, long=True, spread=0.03, rate=32000)
def shop_bell(rng, take):
    out = buf(1.1)
    for j, at in enumerate([0.0, 0.11, 0.25, 0.36]):
        add(out, I.chime(1680.0, 0.8, "hand"), at, [1.0, 0.5, 0.7, 0.35][j])
    return out


@fx("stamp", 2, gain=-7, gap=200, spread=0.05)
def stamp(rng, take):
    out = buf(0.3)
    add(out, thud(rng, rng.uniform(70, 90), 0.22, 0.4, 0.8, 900), 0, 1.0)
    add(out, nz(rng, 0.04, 600, 3500) * expd(secs(0.04), 0.008), 0, 0.5)
    return out


@fx("silat_drum", 1, gain=-6, gap=3000, long=True, spread=0.0)
def silat_drum(rng, take):
    out = buf(4.2)
    pat = "D.ttD.tDt.DDttD."
    for j, ch in enumerate(pat):
        if ch != ".":
            add(out, I.gendang("dung" if ch == "D" else "tak", j % 3), j * 0.16 + rng.normal(0, 0.005) + 0.01, 1.0 if ch == "D" else 0.7)
    add(out, I.gong(110.0, 2.2, 1.5, 0.4), 2.56, 0.9)
    return c.room(out, 0.9, 0.2)[: secs(4.6)]


@fx("clapper", 2, gain=-9, gap=1500, long=True, spread=0.03)
def clapper(rng, take):
    out = buf(1.1)
    f = rng.uniform(480, 560)
    for j, at in enumerate([0.0, 0.24, 0.48] if take == 0 else [0.0, 0.2, 0.32, 0.56]):
        add(out, I.wood(f, 0.16, j, 1.0), at, 1.0 - 0.1 * j)
    return c.room(out, 1.2, 0.3)


@fx("wood_fish", 2, gain=-10, gap=1500, long=True, spread=0.03)
def wood_fish(rng, take):
    out = buf(1.9)
    f = [430.0, 520.0][take]
    at, gap = 0.0, 0.42
    for j in range(5):
        y = modes(0.25, [(f, 1.0, 0.05), (f * 1.5, 0.35, 0.03), (f * 2.9, 0.15, 0.015)])
        add(out, y, at, 1.0 - 0.06 * j)
        add(out, click(rng, 0.003, 800, 4000), at, 0.2)
        at += gap
        gap *= 0.88
    return c.room(out, 0.9, 0.2)


@fx("quench", 1, gain=-8, gap=2500, long=True, rate=32000)
def quench(rng, take):
    n = secs(1.5)
    t = np.arange(n) / SR
    env = np.clip(t / 0.01, 0, 1) * np.exp(-t / 0.4)
    return band(n, rng, 2500, 12000, 1) * env + 0.5 * blips(rng, 1.5, 60, 400, 1600, 0.5, env) + 0.3 * band(n, rng, 300, 2000, 1) * env


@fx("mortar", 2, gain=-11, gap=1200, long=True)
def mortar(rng, take):
    out = buf(1.1)
    add(out, modes(0.08, [(1300, 1.0, 0.012), (2300, 0.5, 0.008)]), 0, 0.5)
    for j in range(2):
        y = scrape(rng, 0.45, 400, 3200, rng.uniform(22, 30), 0.6)
        add(out, c.formants(y, [(520, 3, 1.0), (1500, 3, 0.6)], 0.2), 0.05 + j * 0.5, 1.0)
    return out


@fx("drawer", 2, gain=-12, gap=800, spread=0.05)
def drawer(rng, take):
    out = buf(0.5)
    add(out, scrape(rng, 0.24, 300, 2200, rng.uniform(40, 60), 0.4), 0, 0.5)
    add(out, knock(rng, rng.uniform(230, 290), 0.12, 0.8), 0.25, 1.0)
    return out


@fx("scales", 2, gain=-13, gap=800, spread=0.04, rate=32000)
def scales(rng, take):
    out = buf(0.55)
    for j in range(int(rng.integers(2, 4))):
        add(out, I.chime(rng.choice([2850.0, 3400.0]), 0.4, "cup"), j * rng.uniform(0.09, 0.14), rng.uniform(0.5, 1.0))
    add(out, crackles(rng, 0.3, 40, None, 3000, 9000), 0.02, 0.08)
    return out


@fx("coin_count", 2, gain=-12, gap=700, spread=0.04, long=True, rate=32000)
def coin_count(rng, take):
    out = buf(0.9)
    at = 0.0
    for j in range(int(rng.integers(4, 7))):
        add(out, clink(rng, rng.uniform(3000, 4200), 0.2, 0.035), at, rng.uniform(0.5, 1.0))
        at += rng.uniform(0.09, 0.15)
    return out


@fx("rock_fall", 2, gain=-7, gap=1500, long=True)
def rock_fall(rng, take):
    out = buf(1.6)
    at, gap = 0.0, 0.2
    for j in range(int(rng.integers(8, 14))):
        f = rng.uniform(280, 1100)
        add(out, modes(0.1, [(f, 1.0, 0.016), (f * 1.8, 0.6, 0.01), (f * 2.9, 0.3, 0.007)], rng, 0.0005), at, rng.uniform(0.4, 1.0))
        add(out, thud(rng, 90, 0.08, 0.2, 0.6), at, 0.5)
        at += gap * rng.uniform(0.5, 1.3)
        gap *= 0.88
    add(out, band(secs(1.3), rng, 50, 400, 2) * hump(secs(1.3), 0.3, 0.6), 0, 0.4)
    return c.room(out, 1.0, 0.3)


@fx("cart_rail", 1, gain=-9, gap=2500, long=True)
def cart_rail(rng, take):
    n = secs(2.0)
    t = np.arange(n) / SR
    out = band(n, rng, 60, 700, 2) * hump(n, 0.45, 0.5) * (0.7 + 0.3 * np.sin(2 * np.pi * 9 * t) ** 2)
    for j in range(7):
        at = 0.15 + j * 0.25
        add(out, knock(rng, 310, 0.08, 0.6), at, 0.5)
        add(out, knock(rng, 270, 0.08, 0.6), at + 0.07, 0.4)
    return out * hump(n, 0.45, 0.4)


@fx("gong_phrase", 1, gain=-6, gap=6000, long=True, spread=0.0)
def gong_phrase(rng, take):
    """Two bars of the sumazau gongs."""
    beat = 60.0 / 104
    out = buf(8 * beat + 3.0)
    for f, pat, g in [(110.0, "X...X...X...X.X.", 1.0), (146.8, "..X...X...X...X.", 0.8), (196.0, "X..X..X.X..X..X.", 0.7), (220.0, "...X...X..XX...X", 0.55), (293.7, ".XX..XX..XX..XX.", 0.45)]:
        for j, ch in enumerate(pat):
            if ch == "X":
                add(out, I.gong(f, 1.8, 1.2, 0.5), j * beat / 2 + rng.normal(0, 0.006) + 0.02, g * 0.5)
    return c.room(out, 1.2, 0.25)[: secs(8 * beat + 3.0)]


@fx("sape_phrase", 2, gain=-7, gap=6000, long=True, spread=0.0)
def sape_phrase(rng, take):
    from .score import Scale, MAJOR, parse
    sc = Scale(261.63, MAJOR)
    beat = 60.0 / 80
    tune = ["1' - 6 5 6 - 5 3 | 5 - 3 2 3 - - .", "3 5 6 5 3 - 2 1 | 2 - 3 2 1 - - ."][take]
    out = buf(8 * beat + 2.5)
    notes, _ = parse(tune)
    for j, (pos, ln, d, o, m) in enumerate(notes):
        at = pos * beat / 2 + 0.02 + rng.normal(0, 0.008)
        add(out, I.pluck(sc.hz(d, o), min(2.5, max(0.6, ln * beat)), "sape", 0.8, j % 3), at, 0.8)
        if pos % 2 == 0:
            add(out, I.pluck(sc.hz(1, -1), 1.5, "sape", 0.6, 3), at + 0.004, 0.45)
    return c.room(out, 1.4, 0.3)[: secs(8 * beat + 2.5)]


@fx("belikan_phrase", 2, gain=-8, gap=5000, long=True, spread=0.0)
def belikan_phrase(rng, take):
    """The Iban lute: quick, every note struck again on its way, the two lower strings thrown in between."""
    sc_hz = lambda d, o: 311.1 * 2 ** (({1: 0, 2: 226, 3: 392, 5: 702, 6: 951}[d] + 1200 * o) / 1200)
    beat = 60.0 / 132
    tune = [[(6, 0), (6, 0), (5, 0), (6, 0), (5, 0), (3, 0), (2, 0), (3, 0), (5, 0), (5, 0), (3, 0), (2, 0), (1, 0)],
            [(3, 0), (3, 0), (5, 0), (3, 0), (2, 0), (1, 0), (2, 0), (2, 0), (3, 0), (2, 0), (1, 0), (6, -1), (1, 0)]][take]
    out = buf(7 * beat + 1.2)
    for j, (d, o) in enumerate(tune):
        at = j * beat / 2 + 0.01 + (rng.normal(0, 0.005) if j else 0.0)
        add(out, I.pluck(sc_hz(d, o), 1.4 if j == 12 else 0.6, "belikan", 0.85 if j % 2 == 0 else 0.65, j % 3), at, 0.8)
        if j % 4 == 0:
            add(out, I.pluck(sc_hz(1, -1), 0.9, "belikan", 0.6, 3), at + 0.004, 0.45)
        elif j % 4 == 2:
            add(out, I.pluck(sc_hz(5, -1), 0.7, "belikan", 0.5, 4), at + 0.004, 0.4)
    return c.room(out, 0.8, 0.18)


@fx("cloth", 2, gain=-13, gap=1200, long=True)
def cloth(rng, take):
    out = buf(1.0)
    add(out, swish(rng, 0.4, 600, 4000, 0.4, 1.0), 0, 0.4)
    add(out, blips(rng, 0.7, 28, 500, 2200, 0.4, hump(secs(0.7), 0.3, 0.8)), 0.25, 0.8)
    return out


@fx("hand_drum", 3, gain=-8, gap=250, spread=0.03)
def hand_drum(rng, take):
    out = buf(0.6)
    if take == 0:
        add(out, I.frame("bum", 150.0, 0), 0, 1.0)
    elif take == 1:
        add(out, I.frame("pak", 150.0, 1), 0, 0.9)
        add(out, I.frame("bum", 150.0, 1), 0.17, 1.0)
    else:
        add(out, I.frame("pak", 150.0, 2), 0, 0.8)
        add(out, I.frame("pak", 150.0, 0), 0.12, 0.7)
        add(out, I.frame("bum", 150.0, 2), 0.24, 1.0)
    return out


@fx("top_spin", 1, gain=-12, gap=3000, long=True)
def top_spin(rng, take):
    n = secs(2.2)
    t = np.arange(n) / SR
    f = 150 * np.exp(-t / 9.0) * (1 + 0.015 * np.sin(2 * np.pi * 6 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(h * ph) / h for h in range(1, 9)) * (0.7 + 0.3 * np.sin(2 * np.pi * 11 * t))
    y = bp(y, 100, 3000) + 0.25 * band(n, rng, 1500, 6000, 1) * (0.5 + 0.5 * np.sin(2 * np.pi * 22 * t))
    return y * hump(n, 0.1, 0.5)


# ================================================================ interface

PENTA = [587.33, 659.26, 739.99, 880.0, 987.77, 1174.66, 1318.5, 1480.0, 1760.0]      # D E F# A B ...


@fx("tap", 1, ui=True, gain=-10, gap=50, spread=0.05, rms=-16)
def tap(rng, take):
    return I.wood(880.0, 0.06, 1, 0.3)


@fx("pop", 1, ui=True, gain=-9, gap=130, spread=0.06, rms=-15, rate=32000)
def pop(rng, take):
    return I.kettle(1244.5, 0.3, 0.2)


@fx("coin", 2, ui=True, gain=-8, gap=70, spread=0.02, rate=32000)
def coin(rng, take):
    out = buf(0.5)
    f = [1568.0, 1760.0][take]
    add(out, clink(rng, f, 0.4, 0.09, (1.0, 2.76, 5.4)), 0, 1.0)
    add(out, clink(rng, f * 1.335, 0.42, 0.1, (1.0, 2.76, 5.4)), 0.07, 0.9)
    return out


@fx("build", 1, ui=True, gain=-6, gap=120, spread=0.0, long=True)
def build(rng, take):
    out = buf(1.3)
    for j, at in enumerate([0.0, 0.14, 0.28]):
        add(out, I.wood([240.0, 270.0, 210.0][j], 0.14, j, 0.8), at, 0.9)
        add(out, thud(rng, 95, 0.12, 0.3, 0.3), at, 0.5)
    add(out, I.bar(783.99, 0.9, 0.8), 0.3, 0.5)
    return out


@fx("good", 1, ui=True, gain=-8, gap=200, spread=0.0, long=True, rate=32000)
def good(rng, take):
    out = buf(1.4)
    for j, f in enumerate([PENTA[0], PENTA[2], PENTA[3], PENTA[5]]):
        add(out, I.bar(f, 1.0, 0.8), j * 0.085, 0.8)
    return out


@fx("warn", 1, ui=True, gain=-6, gap=400, spread=0.0, long=True)
def warn(rng, take):
    out = buf(0.8)
    add(out, I.gendang("dung", 0), 0, 1.0)
    add(out, I.gendang("dung", 1), 0.22, 0.9)
    add(out, I.wood(300.0, 0.1, 0, 0.8), 0.0, 0.3)
    return out


@fx("error", 1, ui=True, gain=-8, gap=250, spread=0.0)
def error(rng, take):
    out = buf(0.36)
    add(out, I.wood(230.0, 0.12, 0, 0.9), 0, 1.0)
    add(out, I.wood(195.0, 0.14, 1, 0.9), 0.15, 0.9)
    return out


@fx("alarm", 1, ui=True, gain=-4, gap=1500, spread=0.0, long=True)
def alarm(rng, take):
    out = buf(3.2)
    add(out, I.gong(98.0, 3.0, 2.2, 0.8), 0, 1.0)
    for j in range(12):
        add(out, I.gendang("tak" if j % 2 else "ding", j % 3), 0.45 + j * 0.08, 0.3 + 0.05 * j)
    add(out, I.gendang("dung", 0), 1.45, 1.0)
    return out


@fx("win", 1, ui=True, gain=-5, gap=1500, spread=0.0, long=True, rate=32000)
def win(rng, take):
    out = buf(4.4)
    for j, f in enumerate([PENTA[0] / 2, PENTA[2] / 2, PENTA[3] / 2, PENTA[0], PENTA[2], PENTA[3], PENTA[5]]):
        add(out, I.bar(f, 1.8, 0.8), j * 0.12, 0.6)
    for f in (PENTA[0], PENTA[3], PENTA[5]):
        add(out, I.kettle(f, 2.4, 0.3), 0.86, 0.35)
    add(out, I.gong(73.4, 3.4, 1.4, 0.5), 0.86, 0.9)
    return out


@fx("upgrade", 1, ui=True, gain=-6, gap=600, spread=0.0, long=True, rate=32000)
def upgrade(rng, take):
    """A rising flourish: a quick run up the bronze, then a bright chord that hangs with a shimmer."""
    out = buf(2.8)
    run = [PENTA[0] / 2, PENTA[1] / 2, PENTA[3] / 2, PENTA[4] / 2, PENTA[0], PENTA[1], PENTA[3], PENTA[4]]
    for j, f in enumerate(run):
        add(out, I.kettle(f, 0.9, 0.2), j * 0.055, 0.35 + 0.05 * j)
    for f, g in ((PENTA[5], 0.8), (PENTA[3], 0.5), (PENTA[7], 0.45)):
        add(out, I.bar(f, 2.0, 0.9, 2.2), 0.47, g)
    add(out, I.cymbal(1.6, 1.3, False, 3), 0.47, 0.12)
    add(out, I.gong(146.83, 2.2, 1.6, 0.3), 0.47, 0.5)
    return out


@fx("quest", 1, ui=True, gain=-8, gap=400, spread=0.0, long=True, rate=32000)
def quest(rng, take):
    out = buf(1.5)
    add(out, I.bar(PENTA[3], 1.0, 0.8), 0, 0.8)
    add(out, I.bar(PENTA[5], 1.3, 0.8), 0.16, 0.9)
    add(out, I.kettle(PENTA[5] / 2, 1.3, 0.4), 0.16, 0.4)
    return out


@fx("unlock", 1, ui=True, gain=-7, gap=500, spread=0.0, long=True, rate=32000)
def unlock(rng, take):
    out = buf(1.9)
    add(out, I.wood(420.0, 0.08, 0, 0.6), 0, 0.7)
    add(out, clink(rng, 1900, 0.12, 0.02), 0.03, 0.4)
    for j, f in enumerate([PENTA[1], PENTA[3], PENTA[6]]):
        add(out, I.kettle(f, 1.4, 0.3), 0.14 + j * 0.09, 0.6 + 0.1 * j)
    add(out, I.cymbal(1.2, 1.4, False, 4), 0.32, 0.07)
    return out


@fx("page", 2, ui=True, gain=-12, gap=90, spread=0.05, rms=-18)
def page(rng, take):
    n = secs(0.16)
    return band(n, rng, 1800, 8500, 1) * hump(n, 0.25, 0.8) * (0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(40, 60) * np.arange(n) / SR) ** 2)


@fx("camera", 1, ui=True, gain=-8, gap=300, spread=0.0)
def camera(rng, take):
    """A shutter for the fifteenth century: a wooden slide and a clack."""
    out = buf(0.3)
    add(out, scrape(rng, 0.06, 900, 5000, 120, 0.4), 0, 0.35)
    add(out, I.wood(640.0, 0.1, 2, 0.5), 0.07, 1.0)
    add(out, I.wood(410.0, 0.1, 3, 0.7), 0.15, 0.6)
    return out
