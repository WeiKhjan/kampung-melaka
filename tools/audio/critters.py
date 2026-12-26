"""Living things: birds, insects, animals and wordless human voices. All take a numpy Generator
so that every take differs, and return mono arrays at core.SR."""
import math
import numpy as np
from . import core as c
from .core import SR, secs, bp, band, hump, edges, add, osc, gliss, expd


def whistle(f, amp=None, h2=0.06, h3=0.02, breath=0.0, rng=None):
    """A pure bird-like tone following the frequency array f."""
    n = len(f)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + h2 * np.sin(2 * ph) + h3 * np.sin(3 * ph)
    if breath and rng is not None:
        y += breath * band(n, rng, float(np.min(f)) * 0.8, float(np.max(f)) * 1.5)
    return y * (hump(n, 0.3, 0.7) if amp is None else amp)


def seq(parts, gap=0.0):
    """Join sounds end to end with gaps (a number or one per join)."""
    gaps = gap if isinstance(gap, (list, tuple)) else [gap] * len(parts)
    n = sum(len(p) for p in parts) + sum(secs(g) for g in gaps[: len(parts) - 1])
    out = np.zeros(n)
    i = 0
    for k, p in enumerate(parts):
        out[i:i + len(p)] += p
        i += len(p) + (secs(gaps[k]) if k < len(parts) - 1 else 0)
    return out


# ---------- birds ----------

def bulbul(rng):
    """Yellow-vented bulbul: a bubbling handful of liquid notes."""
    parts, gaps = [], []
    base = rng.uniform(2000, 2600)
    for _ in range(int(rng.integers(4, 8))):
        d = rng.uniform(0.06, 0.11)
        n = secs(d)
        x = np.linspace(0, 1, n)
        f = base * rng.uniform(0.85, 1.3) * (1 + rng.uniform(0.12, 0.3) * np.sin(np.pi * x) * rng.choice([-1, 1]))
        parts.append(whistle(f, None, 0.1, 0.03) * rng.uniform(0.6, 1.0))
        gaps.append(rng.uniform(0.03, 0.09))
    return seq(parts, gaps)


def robin(rng):
    """Oriental magpie-robin: clear, slow, varied whistles with slurs."""
    parts, gaps = [], []
    f = rng.uniform(2400, 3600)
    for _ in range(int(rng.integers(4, 9))):
        d = rng.uniform(0.1, 0.26)
        f2 = float(np.clip(f * rng.choice([0.67, 0.75, 0.84, 1.0, 1.19, 1.33, 1.5]), 1900, 5200))
        n = secs(d)
        curve = gliss(n, f, f2) if rng.random() < 0.6 else np.full(n, f2)
        parts.append(whistle(curve, hump(n, 0.25, 0.6), 0.04, 0.01) * rng.uniform(0.6, 1.0))
        gaps.append(rng.uniform(0.02, 0.16))
        f = f2
    return seq(parts, gaps)


def koel(rng):
    """Asian koel: 'ko-EL', again and again, each a little higher."""
    parts = []
    f = rng.uniform(700, 800)
    for k in range(int(rng.integers(3, 6))):
        a = whistle(np.full(secs(0.16), f), None, 0.12, 0.04)
        n = secs(0.3)
        b = whistle(gliss(n, f * 1.25, f * 1.7), hump(n, 0.5, 0.7), 0.12, 0.04)
        parts.append(seq([a, b], 0.04) * (0.6 + 0.1 * k))
        f *= 1.06
    return seq(parts, 0.45)


def dove(rng):
    """Zebra dove: a soft rolling coo."""
    f = rng.uniform(560, 680)
    parts = [whistle(np.full(secs(0.3), f), None, 0.15, 0.03)]
    for _ in range(int(rng.integers(4, 8))):
        parts.append(whistle(np.full(secs(0.09), f * 1.06), None, 0.15, 0.03) * 0.8)
    return seq(parts, [0.18] + [0.07] * (len(parts) - 1))


def chips(rng):
    """Tailorbird / sparrow: a string of bright double chips."""
    f = rng.uniform(4200, 5400)
    parts = []
    for _ in range(int(rng.integers(4, 10))):
        n = secs(0.05)
        parts.append(whistle(gliss(n, f * 1.15, f * 0.8), None, 0.05, 0.0))
        parts.append(whistle(gliss(n, f * 0.8, f), None, 0.05, 0.0) * 0.8)
    return seq(parts, [0.02 if i % 2 == 0 else float(rng.uniform(0.1, 0.16)) for i in range(len(parts))])


def lone(rng):
    """One plaintive falling whistle - a bird alone."""
    f = rng.uniform(2100, 2700)
    n1, n2 = secs(rng.uniform(0.3, 0.45)), secs(rng.uniform(0.45, 0.7))
    a = whistle(np.full(n1, f), hump(n1, 0.3, 0.6), 0.03)
    b = whistle(gliss(n2, f * 0.84, f * 0.78), hump(n2, 0.2, 0.6), 0.03)
    out = seq([a, b], 0.08)
    if rng.random() < 0.5:
        out = seq([out, b * 0.6], 0.3)
    return out


def song(rng):
    return [bulbul, robin, koel, dove, chips][int(rng.integers(0, 5))](rng)


def rooster(rng, far=False):
    """A cock crow in four syllables: ku-ku-RU-kuuu."""
    base = rng.uniform(480, 560)
    shape = [(0.14, 1.0, 1.15), (0.12, 1.1, 1.2), (0.26, 1.3, 1.45), (0.75, 1.5, 1.05)]
    parts = []
    for d, a, b in shape:
        n = secs(d * rng.uniform(0.9, 1.1))
        x = np.linspace(0, 1, n)
        f0 = base * (a + (b - a) * np.sin(np.pi * x * (0.5 if d < 0.5 else 0.62)))
        amp = hump(n, 0.15 if d > 0.5 else 0.4, 0.5)
        parts.append(c.vox(f0, amp, [(1150, 260, 1.0), (2700, 420, 0.8), (3900, 500, 0.3)], rng, 0.02, 0.7, 0.25))
    y = seq(parts, [0.05, 0.05, 0.04])
    return bp(y, 300, 1800 if far else 7000)


def owl(rng):
    """A soft hooting owl: hoo ... hoo-hoo."""
    f = rng.uniform(300, 380)
    parts = []
    for k in range(int(rng.integers(2, 4))):
        n = secs(rng.uniform(0.28, 0.42))
        parts.append(whistle(f * (1 - 0.05 * np.linspace(0, 1, n) ** 2), hump(n, 0.35, 0.8), 0.1, 0.02, 0.02, rng))
    return seq(parts, [0.5] + [0.16] * 3)


def gecko(rng, tokay=True):
    """Tokay gecko 'to-KAY' several times, slowing; or the house gecko's quick chak-chak-chak."""
    if not tokay:
        parts = []
        for k in range(int(rng.integers(5, 8))):
            n = secs(0.035)
            parts.append(band(n, rng, 1800, 5200, 2) * expd(n, 0.009) * (1 - 0.08 * k))
        return seq(parts, [0.09 + 0.012 * k for k in range(len(parts))])
    parts = []
    reps = int(rng.integers(3, 6))
    for k in range(reps):
        for d, f0, g in ((0.11, 420, 0.7), (0.2, 330, 1.0)):
            n = secs(d)
            f = f0 * (1 - 0.15 * np.linspace(0, 1, n))
            parts.append(c.vox(f, hump(n, 0.2, 0.6) * g * (1 - 0.1 * k), [(1100, 300, 1.0), (2300, 400, 0.6)], rng, 0.08, 0.6, 0.4))
    return seq(parts, [0.05 if i % 2 == 0 else 0.55 + 0.07 * (i // 2) for i in range(len(parts))])


def frog(rng, f=None):
    """A croak: a tone chopped into a rattle."""
    f = f or rng.uniform(480, 950)
    parts = []
    for d in (rng.uniform(0.12, 0.2), rng.uniform(0.16, 0.3)):
        n = secs(d)
        t = np.arange(n) / SR
        rate = rng.uniform(30, 46)
        y = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * 2.02 * f * t)) * (np.sin(2 * np.pi * rate * t) > -0.2) * hump(n, 0.3, 0.6)
        parts.append(bp(y, 250, 4000))
        f *= 1.12
    return seq(parts, 0.07)


def hornbill(rng, helmeted=False):
    """Rhinoceros hornbill: nasal honks in a pair of pitches. Helmeted: hoots that quicken into a cackle."""
    if helmeted:
        parts, gaps = [], []
        g = 0.9
        for k in range(11):
            n = secs(0.13)
            parts.append(whistle(np.full(n, 620.0 + 4 * k), hump(n, 0.2, 0.6), 0.3, 0.12))
            gaps.append(g)
            g *= 0.8
        for k in range(9):
            n = secs(0.07)
            parts.append(c.vox(np.full(n, 700.0 - 12 * k), hump(n, 0.3, 0.6), [(1300, 300, 1.0), (2400, 400, 0.5)], rng, 0.05, 0.6, 0.3) * (1 - 0.06 * k))
            gaps.append(0.07)
        return seq(parts, gaps)
    parts = []
    for k in range(int(rng.integers(2, 5))):
        f0 = rng.choice([340.0, 400.0])
        n = secs(rng.uniform(0.16, 0.24))
        f = f0 * (1 + 0.1 * np.sin(np.pi * np.linspace(0, 1, n)))
        parts.append(c.vox(f, hump(n, 0.2, 0.5), [(900, 200, 1.0), (1750, 300, 0.8), (2900, 400, 0.3)], rng, 0.04, 0.6, 0.35))
    return seq(parts, [float(rng.uniform(0.18, 0.5)) for _ in parts])


def gibbon(rng):
    """Far whoops that climb and quicken."""
    parts, gaps = [], []
    top = 900.0
    for k in range(int(rng.integers(5, 9))):
        n = secs(max(0.3, 0.8 - 0.07 * k))
        parts.append(whistle(gliss(n, 480, top), hump(n, 0.6, 0.6), 0.08, 0.02))
        gaps.append(max(0.1, 0.5 - 0.05 * k))
        top = min(1500.0, top * 1.08)
    return seq(parts, gaps)


def monkey(rng):
    """Macaque chatter: a few harsh barks."""
    parts = []
    for k in range(int(rng.integers(2, 6))):
        n = secs(rng.uniform(0.07, 0.14))
        f = rng.uniform(520, 760) * (1 + 0.2 * np.sin(np.pi * np.linspace(0, 1, n)))
        parts.append(c.vox(f, hump(n, 0.25, 0.5), [(1400, 350, 1.0), (2800, 500, 0.7)], rng, 0.15, 0.5, 0.6))
    return seq(parts, [float(rng.uniform(0.06, 0.2)) for _ in parts])


def gull(rng):
    """Tern / gull: a harsh falling cry or two."""
    parts = []
    for k in range(int(rng.integers(1, 4))):
        n = secs(rng.uniform(0.25, 0.42))
        f = gliss(n, rng.uniform(2300, 2900), rng.uniform(1400, 1800)) * 0.5
        parts.append(c.vox(f, hump(n, 0.2, 0.5), [(1900, 500, 1.0), (3400, 700, 0.8)], rng, 0.05, 0.4, 0.5, 14))
    return seq(parts, [float(rng.uniform(0.12, 0.35)) for _ in parts])


def sea_eagle(rng, kite=False):
    """White-bellied sea eagle: goose-like honks gathering pace. Brahminy kite: a long mewing squeal."""
    if kite:
        n = secs(rng.uniform(0.7, 1.0))
        x = np.linspace(0, 1, n)
        f = 1050 * (1.1 - 0.35 * x + 0.03 * np.sin(2 * np.pi * 9 * x))
        return c.vox(f, hump(n, 0.15, 0.6), [(2100, 400, 1.0), (3300, 600, 0.6)], rng, 0.03, 0.5, 0.2, 10)
    parts, gaps = [], []
    g = 0.3
    for k in range(int(rng.integers(5, 9))):
        n = secs(0.15)
        f = (480.0 + 15 * (k % 2)) * (1 + 0.08 * np.sin(np.pi * np.linspace(0, 1, n)))
        parts.append(c.vox(f, hump(n, 0.2, 0.5), [(1000, 220, 1.0), (2000, 350, 0.8), (3000, 500, 0.3)], rng, 0.04, 0.6, 0.3))
        gaps.append(g)
        g = max(0.08, g * 0.85)
    return seq(parts, gaps)


# ---------- insects (loops) ----------

def crickets(n, rng, voices=3):
    """Steady trills from several crickets, each with its own pitch and pulse; periodic over n samples."""
    t = np.arange(n) / SR
    L = n / SR
    out = np.zeros(n)
    for k in range(voices):
        f = rng.uniform(3900, 5100)
        pulse = round(rng.uniform(52, 74) * L) / L           # whole pulses per loop
        chirp = round(rng.uniform(1.6, 3.2) * L) / L
        f = round(f * L) / L
        gate = (np.sin(2 * np.pi * pulse * t + k) > 0.2) * (np.sin(2 * np.pi * chirp * t + 2 * k) > -0.3 * k)
        out += np.sin(2 * np.pi * f * t) * bp(gate.astype(float), None, 900, 1, True) * c.drift(n, rng, 0.25, 0.35, 1.0) * rng.uniform(0.5, 1.0)
    return out


def cicadas(n, rng, voices=3):
    """Cicadas: a rasping band that swells and dies away, a few of them out of step."""
    out = np.zeros(n)
    t = np.arange(n) / SR
    L = n / SR
    for k in range(voices):
        f = rng.uniform(5200, 7400)
        y = band(n, rng, f * 0.93, f * 1.07, 4, True)
        buzz = round(rng.uniform(110, 190) * L) / L
        y *= 0.55 + 0.45 * np.sin(2 * np.pi * buzz * t)
        swell = np.clip(np.sin(2 * np.pi * (t / L * int(rng.integers(2, 5)) + rng.random())), 0, 1) ** 1.5
        out += y * swell * rng.uniform(0.5, 1.0)
    return out


# ---------- animals ----------

def hens(rng):
    parts = []
    k_n = int(rng.integers(3, 7))
    for k in range(k_n):
        last = k == k_n - 1 and rng.random() < 0.5
        n = secs(0.2 if last else rng.uniform(0.05, 0.08))
        f = rng.uniform(330, 430) * (1 + (0.5 if last else 0.15) * np.linspace(0, 1, n))
        parts.append(c.vox(f, hump(n, 0.3, 0.5), [(1250, 300, 1.0), (2600, 450, 0.6)], rng, 0.05, 0.6, 0.3) * (1.0 if last else 0.7))
    return seq(parts, [float(rng.uniform(0.09, 0.22)) for _ in parts])


def duck(rng):
    parts = []
    for k in range(int(rng.integers(2, 5))):
        n = secs(rng.uniform(0.12, 0.18))
        f = rng.uniform(215, 260) * (1 - 0.12 * np.linspace(0, 1, n))
        parts.append(c.vox(f, hump(n, 0.2, 0.5) * (1 - 0.15 * k), [(1100, 220, 1.0), (2200, 350, 0.9), (3300, 500, 0.4)], rng, 0.06, 0.4, 0.7))
    return seq(parts, 0.07)


def buffalo(rng):
    n = secs(rng.uniform(1.0, 1.5))
    x = np.linspace(0, 1, n)
    f = rng.uniform(80, 95) * (1 + 0.3 * np.sin(np.pi * x) ** 2)
    F1 = 280 + 320 * np.sin(np.pi * x) ** 2
    F2 = 750 + 350 * np.sin(np.pi * x) ** 2
    return c.vox(f, hump(n, 0.35, 0.6), [(F1, 110, 1.0), (F2, 160, 0.6), (2300, 300, 0.15)], rng, 0.1, 1.0, 0.5)


def cat(rng):
    n = secs(rng.uniform(0.55, 0.85))
    x = np.linspace(0, 1, n)
    f = rng.uniform(520, 600) * (1 + 0.35 * np.sin(np.pi * x ** 0.7))
    F1 = 450 + 500 * np.sin(np.pi * x)
    F2 = 2500 - 1300 * x
    return c.vox(f, hump(n, 0.3, 0.6), [(F1, 160, 1.0), (F2, 260, 0.8), (3600, 400, 0.3)], rng, 0.03, 0.8, 0.1, 16)


def deer(rng):
    """Barking deer: a short hoarse bark, sometimes twice."""
    parts = []
    for k in range(int(rng.integers(1, 3))):
        n = secs(rng.uniform(0.2, 0.3))
        f = rng.uniform(520, 640) * (1 - 0.25 * np.linspace(0, 1, n))
        parts.append(c.vox(f, hump(n, 0.12, 0.5), [(900, 260, 1.0), (1900, 400, 0.7)], rng, 0.2, 0.5, 0.8))
    return seq(parts, 0.5)


def tiger(rng, roar=False):
    dur = rng.uniform(1.7, 2.2) if roar else rng.uniform(1.3, 1.8)
    n = secs(dur)
    x = np.linspace(0, 1, n)
    if roar:
        f = 95 * (1 + 0.6 * np.sin(np.pi * x ** 0.6) ** 2)
        F1 = 380 + 380 * np.sin(np.pi * x ** 0.7)
        F2 = 900 + 500 * np.sin(np.pi * x ** 0.7)
        amp = hump(n, 0.3, 0.5)
    else:
        f = rng.uniform(52, 64) * (1 + 0.12 * np.sin(2 * np.pi * 1.3 * x))
        F1, F2 = 260 + 60 * np.sin(2 * np.pi * x), 700.0
        amp = hump(n, 0.4, 0.7)
    y = c.vox(f, amp, [(F1, 150, 1.0), (F2, 220, 0.7), (2200, 400, 0.2)], rng, 0.25, 0.8, 1.2)
    t = np.arange(n) / SR
    y *= 0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(24, 32) * t) ** 2          # the rattle in the throat
    y += 0.35 * band(n, rng, 150, 1400, 1) * amp * (0.6 + 0.4 * np.sin(2 * np.pi * 27 * t))
    return y


# ---------- wordless human voices ----------

VOWELS = [(300, 2300), (400, 2000), (550, 1800), (720, 1250), (600, 1000), (450, 820), (350, 900), (500, 1500)]


def speaker(n, rng, f0=140.0, rate=4.8, scale=1.0, lively=1.0, nh=22):
    """One person talking without words: syllables, phrases and breaths, vowels drifting at random."""
    env = np.zeros(n)
    F1 = np.full(n, 500.0)
    F2 = np.full(n, 1500.0)
    pitch = np.full(n, f0)
    cons = np.zeros(n)
    pos = rng.uniform(0.0, 1.5)
    L = n / SR
    while pos < L - 1.2:
        k_n = int(rng.integers(3, 10))
        base = f0 * rng.uniform(0.9, 1.0 + 0.2 * lively)
        for j in range(k_n):
            d = rng.uniform(0.6, 1.4) / rate
            i0, m = int(pos * SR), int(d * SR)
            if i0 + m >= n - secs(0.2):
                break
            env[i0:i0 + m] = hump(m, rng.uniform(0.2, 0.5), 0.8) * rng.uniform(0.5, 1.0)
            v = VOWELS[int(rng.integers(len(VOWELS)))]
            F1[i0:], F2[i0:] = v[0] * scale, v[1] * scale
            pitch[i0:] = base * (1.1 - 0.22 * j / k_n) * rng.uniform(0.94, 1.06 + 0.06 * lively)
            if rng.random() < 0.3:
                k = min(secs(0.04), m)
                cons[i0:i0 + k] += band(k, rng, 2500, 6500, 1) * hump(k, 0.3, 1.0) * 0.12
            pos += d
        pos += rng.uniform(0.3, 1.8) / lively
    sm = lambda a: bp(a, None, 14.0, 2, True)
    y = c.vox(sm(pitch), env, [(sm(F1), 95, 1.0), (sm(F2), 140, 0.7), (2750.0 * scale, 220, 0.25)], rng, 0.0, 1.0, 0.0, nh)
    return y + cons


def laugh(rng, f0=200.0, scale=1.0, pulses=None):
    """ha-ha-ha: falling, quickening, fading."""
    parts, gaps = [], []
    m = pulses or int(rng.integers(4, 8))
    f = f0 * rng.uniform(1.2, 1.5)
    for k in range(m):
        n = secs(rng.uniform(0.07, 0.11))
        fr = f * (1 - 0.12 * np.linspace(0, 1, n))
        parts.append(c.vox(fr, hump(n, 0.25, 0.6) * (1 - 0.6 * k / m), [(750 * scale, 150, 1.0), (1300 * scale, 200, 0.7), (2800 * scale, 300, 0.25)], rng, 0.12, 0.8, 0.1, 20))
        gaps.append(rng.uniform(0.07, 0.12))
        f *= rng.uniform(0.92, 0.98)
    return seq(parts, gaps)


def shout(rng, f0=180.0, dur=0.25, rise=0.0, fall=0.25, vowel=(750, 1250), scale=1.0, rough=0.15):
    n = secs(dur)
    x = np.linspace(0, 1, n)
    f = f0 * (1 + rise * np.sin(np.pi * x) - fall * x)
    return c.vox(f, hump(n, 0.12, 0.5), [(vowel[0] * scale, 150, 1.0), (vowel[1] * scale, 220, 0.8), (2800 * scale, 350, 0.3)], rng, 0.1, 0.7, rough, 22)


def sung(rng, notes, f0=220.0, scale=1.0, vowels=None):
    """A wordless call sung on a few notes: notes = [(ratio to f0, seconds)]."""
    total = sum(d for _, d in notes)
    n = secs(total)
    f = np.zeros(n)
    F1 = np.zeros(n)
    F2 = np.zeros(n)
    env = np.zeros(n)
    i = 0
    for k, (r, d) in enumerate(notes):
        m = min(n - i, secs(d))
        f[i:i + m] = f0 * r
        v = (vowels or VOWELS)[k % len(vowels or VOWELS)]
        F1[i:i + m], F2[i:i + m] = v[0] * scale, v[1] * scale
        env[i:i + m] = 1.0
        i += m
    sm = lambda a, hz: bp(a, None, hz, 2)
    env = sm(env, 9.0) * hump(n, 0.1, 0.5)
    f = sm(f, 12.0) * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * np.arange(n) / SR))
    return c.vox(np.maximum(f, 40.0), np.clip(env, 0, None), [(sm(F1, 12.0), 110, 1.0), (sm(F2, 12.0), 160, 0.8), (2800.0 * scale, 300, 0.3)], rng, 0.03, 0.9, 0.05, 22)


def cry(rng):
    """A newborn: a few wails with gasps between."""
    parts = []
    for k in range(int(rng.integers(2, 4))):
        n = secs(rng.uniform(0.55, 0.9))
        x = np.linspace(0, 1, n)
        f = rng.uniform(400, 460) * (1 + 0.28 * np.sin(np.pi * x ** 0.8)) * (1 + 0.02 * np.sin(2 * np.pi * 7 * x * n / SR))
        parts.append(c.vox(f, hump(n, 0.2, 0.5), [(950, 200, 1.0), (1700, 300, 0.8), (3100, 450, 0.5)], rng, 0.05, 0.6, 0.2, 14))
    return seq(parts, [float(rng.uniform(0.22, 0.35)) for _ in parts])


def cough(rng):
    parts = []
    for k in range(2):
        n = secs(rng.uniform(0.09, 0.14))
        y = c.formants(rng.standard_normal(n), [(650, 2.0, 1.0), (1500, 2.5, 0.7), (2600, 3.0, 0.3)], 0.05) * expd(n, 0.03)
        parts.append(y * (1.0 - 0.35 * k))
    return seq(parts, 0.09)
