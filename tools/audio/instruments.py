"""Instrument models. Each returns a mono array at core.SR; pitches are in Hz, lengths in seconds.

Strings are Karplus-Strong loops, winds and bowed strings are harmonic voices with moving pitch
(vibrato, slides, grace notes, gamaka), bronze and drums are sums of decaying modes plus noise.
"""
import functools, math
import numpy as np
from .core import (SR, SEED, secs, bp, shape, bell, band, expd, ad, edges, osc, gliss, modes, add, stretch, unit)


def cached(fn):
    store = {}

    @functools.wraps(fn)
    def wrap(*a, **k):
        key = (a, tuple(sorted(k.items())))
        if key not in store:
            store[key] = fn(*a, **k)
        return store[key]
    return wrap


def _rng(*key):
    return np.random.default_rng([SEED, 31] + [int(abs(x) * 1000) % (2 ** 31) for x in key])


# ---------- plucked strings ----------

def _ks(f, dur, t60, bright, pos, s, seed):
    """One Karplus-Strong string. s = loop filter weight (0.5 dull gut .. 0.2 wiry)."""
    N = max(2, int(round(SR / f - s)))
    K = int(dur * 1.02 * SR / N) + 3
    rng = _rng(f, seed, 7)
    X = np.fft.rfft(rng.uniform(-1, 1, N))
    k = np.arange(len(X), dtype=float)
    X *= 1.0 / (1.0 + (k / (2.0 + bright * 30.0)) ** 2)      # how hard the string is struck
    X *= np.abs(np.sin(np.pi * k * pos)) + 0.06                # where along the string
    X[0] = 0
    row = np.fft.irfft(X, N)
    row /= np.max(np.abs(row)) + 1e-12
    rho = 10 ** (-3.0 / (t60 * f))
    out = np.empty((K, N))
    out[0] = row
    last = row[-1]
    for i in range(1, K):
        prev = out[i - 1]
        sh = np.empty(N)
        sh[0] = last
        sh[1:] = prev[:-1]
        last = prev[-1]
        out[i] = rho * ((1 - s) * prev + s * sh)
    y = out.ravel()
    return stretch(y, f / (SR / (N + s)))[: secs(dur)]


@cached
def pluck(f, dur, kind="gambus", vel=0.8, seed=0):
    """gambus (short, warm, double course), sape (wiry, long), pipa (bright, nail), cak (small ukulele-like),
    belikan (the Iban lute: three strings on a narrow hollowed body, drier and quicker gone than the sape)."""
    p = {"gambus": dict(t60=1.5, bright=0.22, pos=0.16, s=0.5, body=[(190, 2.5, 1.2), (410, 3.0, 0.8)], pair=4.0, click=0.5),
         "sape": dict(t60=3.2, bright=0.6, pos=0.11, s=0.3, body=[(300, 2.0, 0.6), (1900, 2.0, 0.5)], pair=0.0, click=0.3),
         "pipa": dict(t60=1.1, bright=0.85, pos=0.08, s=0.38, body=[(520, 2.5, 0.8), (2600, 2.0, 0.7)], pair=0.0, click=0.8),
         "belikan": dict(t60=1.0, bright=0.5, pos=0.14, s=0.38, body=[(360, 2.2, 1.0), (980, 2.5, 0.7)], pair=0.0, click=0.7),
         "cak": dict(t60=0.7, bright=0.5, pos=0.2, s=0.5, body=[(480, 2.5, 1.0), (1100, 3.0, 0.5)], pair=0.0, click=0.4)}[kind]
    t60 = p["t60"] * (220.0 / f) ** 0.45
    y = _ks(f, dur, t60, p["bright"] * (0.6 + 0.5 * vel), p["pos"], p["s"], seed)
    if p["pair"]:
        y2 = _ks(f * 2 ** (p["pair"] / 1200), dur, t60 * 0.95, p["bright"] * (0.6 + 0.5 * vel), p["pos"] * 1.1, p["s"], seed + 1)
        n = min(len(y), len(y2))
        y = y[:n]
        y[secs(0.007):] += 0.8 * y2[: n - secs(0.007)]
    y = shape(y, lambda fr: 0.55 + sum(bell(fr, fc, q, g) for fc, q, g in p["body"]))
    k = secs(0.012)
    rng = _rng(f, seed, 3)
    y[:k] += p["click"] * 0.25 * bp(rng.standard_normal(k), 1200, 7000) * expd(k, 0.003)
    return edges(y, 0.0005, min(0.08, dur * 0.3)) * vel


def strum(freqs, dur, kind="cak", vel=0.7, spread=0.014, up=False, seed=0):
    out = np.zeros(secs(dur + spread * len(freqs)))
    order = list(reversed(freqs)) if up else list(freqs)
    for i, f in enumerate(order):
        add(out, pluck(f, dur, kind, round(vel * (1.0 - 0.07 * i), 3), seed + i), i * spread)
    return out


# ---------- sustained voices: flutes, reeds, bowed strings ----------

VOICES = {
    # spec: harmonic k -> amplitude; body: resonances; vib: (Hz, cents, delay s); a / r: attack / release s
    "suling": dict(spec=lambda k: [1.0, 0.26, 0.1, 0.05, 0.025, 0.012][k - 1] if k <= 6 else 0.0, body=[], vib=(4.8, 11, 0.3),
                   a=0.07, r=0.12, breath=0.11, chiff=0.5, scoop=18, jit=4),
    "dizi": dict(spec=lambda k: 1.0 / k ** 0.9 * (1.25 if k % 2 else 0.8), body=[(2400, 2.0, 1.4), (4200, 2.5, 1.0)], vib=(5.4, 14, 0.22),
                 a=0.035, r=0.08, breath=0.05, chiff=0.7, scoop=12, jit=4, top=14),
    "rebab": dict(spec=lambda k: 1.0 / k ** 0.95, body=[(480, 3.0, 1.6), (1150, 3.5, 2.2), (2500, 3.0, 1.0)], vib=(5.3, 22, 0.18),
                  a=0.09, r=0.12, breath=0.04, chiff=0.0, scoop=25, jit=7, floor=0.25),
    "erhu": dict(spec=lambda k: 1.0 / k ** 0.85, body=[(430, 3.0, 1.5), (900, 3.0, 1.6), (2900, 2.5, 1.5)], vib=(5.9, 28, 0.2),
                 a=0.07, r=0.1, breath=0.035, chiff=0.0, scoop=30, jit=6, floor=0.3),
    "serunai": dict(spec=lambda k: 1.0 / k ** 0.55 * (1.2 if k % 2 else 0.85), body=[(1350, 3.0, 2.5), (2750, 3.0, 1.8)], vib=(5.8, 10, 0.25),
                    a=0.02, r=0.06, breath=0.03, chiff=0.2, scoop=20, jit=8, floor=0.2),
    "nadaswaram": dict(spec=lambda k: 1.0 / k ** 0.6 * (1.2 if k % 2 else 0.9), body=[(950, 2.5, 2.2), (1900, 3.0, 1.8), (3300, 3.0, 0.9)], vib=(5.5, 8, 0.3),
                       a=0.03, r=0.07, breath=0.03, chiff=0.15, scoop=35, jit=9, floor=0.2),
    "accordion": dict(spec=lambda k: 1.0 / k ** 1.05 * (1.15 if k % 2 else 0.8), body=[(700, 1.5, 0.8), (1800, 1.5, 0.5)], vib=(0, 0, 0),
                      a=0.045, r=0.07, breath=0.01, chiff=0.0, scoop=0, jit=2, floor=0.5, pair=9.0, top=18),
    "sompoton": dict(spec=lambda k: 1.0 / k ** 1.2 * (1.3 if k % 2 else 0.6), body=[(750, 2.5, 1.2), (1500, 3.0, 0.7)], vib=(0, 0, 0),
                     a=0.06, r=0.09, breath=0.05, chiff=0.0, scoop=0, jit=3, floor=0.45, pair=5.0, top=14),
    "drone": dict(spec=lambda k: 1.0 / k ** 1.1, body=[(600, 2.0, 1.0), (1400, 2.5, 0.6)], vib=(0, 0, 0),
                  a=0.4, r=0.5, breath=0.02, chiff=0.0, scoop=0, jit=3, floor=0.4, pair=3.0, top=16),
}


def tone(kind, f, dur, vel=0.8, f_from=None, glide=0.07, grace=None, gamaka=None, trill=None, fall=0.0, seed=0, vib=1.0):
    """One note of a sustained voice.

    f_from: slide in from this pitch; grace: (Hz, seconds) a short note before the main pitch;
    gamaka: (cents, Hz) a wide oscillation round the note; trill: (Hz, rate) alternate with a neighbour;
    fall: cents the pitch drops at the very end.
    """
    v = VOICES[kind]
    n = secs(dur)
    t = np.arange(n) / SR
    rng = _rng(f, dur, seed, 11)
    cents = np.zeros(n)
    if f_from:
        cents += 1200 * math.log2(f_from / f) * np.exp(-t / glide)
    if v["scoop"] and not f_from and not grace:
        cents -= v["scoop"] * np.exp(-t / 0.035)
    if grace:
        g = 1200 * math.log2(grace[0] / f)
        cents += g * 0.5 * (1 - np.tanh((t - grace[1]) / 0.008))
    if trill:
        up = 1200 * math.log2(trill[0] / f)
        sq = 0.5 + 0.5 * np.tanh(4 * np.sin(2 * np.pi * trill[1] * t - np.pi / 2))
        cents += up * sq * np.clip(1.2 - t / (dur * 0.7), 0, 1)
    if gamaka:
        cents += gamaka[0] * np.sin(2 * np.pi * gamaka[1] * t) * np.clip(t / 0.08, 0, 1) * np.clip((dur - t) / (dur * 0.35), 0, 1)
    vr, vc, vd = v["vib"]
    if vr and dur > vd + 0.15:
        cents += vib * vc * np.sin(2 * np.pi * vr * t + rng.uniform(0, 6.28)) * np.clip((t - vd) / 0.35, 0, 1)
    if fall:
        cents -= fall * np.clip((t - (dur - 0.12)) / 0.12, 0, 1) ** 2
    if v["jit"]:
        cents += v["jit"] * bp(rng.standard_normal(n), None, 6.0, 2) * 12
    fr = f * 2 ** (cents / 1200)
    top = min(v.get("top", 30), int(SR * 0.42 / (f * 1.1)))
    floor = v.get("floor", 0.0)
    amps = []
    for k in range(1, top + 1):
        a = v["spec"](k) * (0.5 + 0.5 * vel) ** (0.35 * (k - 1))        # softer = duller
        if v["body"]:
            a *= floor + sum(float(bell(np.array([k * f]), fc, q, g)[0]) for fc, q, g in v["body"])
        amps.append(a)
    ph = 2 * np.pi * np.cumsum(fr) / SR
    y = np.zeros(n)
    for k, a in enumerate(amps, 1):
        y += a * np.sin(k * ph + rng.uniform(0, 6.28))
    if v.get("pair"):
        ph2 = ph * 2 ** (v["pair"] / 1200)
        for k, a in enumerate(amps, 1):
            y += 0.8 * a * np.sin(k * ph2 + rng.uniform(0, 6.28))
    y /= max(1e-9, math.sqrt(sum(a * a for a in amps)))
    a_, r_ = v["a"], min(v["r"], dur * 0.4)
    env = np.clip(t / a_, 0, 1) ** 1.5 * np.clip((dur - t) / r_, 0, 1) ** 1.2
    env *= 1.0 + 0.06 * bp(rng.standard_normal(n), None, 5.0, 2) * 10      # the breath or bow is never quite steady
    if v["breath"]:
        nz = bp(rng.standard_normal(n), f * 1.5, min(9000.0, f * 9), 1)
        y += v["breath"] * 3.0 * nz
    y *= env
    if v["chiff"]:
        k = min(n, secs(0.05))
        y[:k] += v["chiff"] * 0.25 * bp(rng.standard_normal(k), f * 2, f * 7, 1) * np.hanning(2 * k)[k:]
    return y * vel


# ---------- bronze ----------

@cached
def bar(f, dur=2.2, hard=0.8, beat=1.6):
    """Saron / peking: a struck bronze bar with a detuned partner for the slow shimmer."""
    y = modes(dur, [(f, 1.0, 0.42 * dur), (f + beat, 0.5, 0.36 * dur), (f * 2.76, 0.4 * hard, 0.14 * dur), (f * 5.4, 0.2 * hard, 0.06 * dur), (f * 8.93, 0.08 * hard, 0.03 * dur)], attack=0.003)
    k = secs(0.01)
    y[:k] += 0.12 * hard * bp(_rng(f, 1).standard_normal(k), 1500, 8000) * expd(k, 0.002)
    return y / 2.0


@cached
def kettle(f, dur=2.0, soft=0.5):
    """Bonang / kenong / engkerumong: a small bossed gong - round, with a quick bloom."""
    y = modes(dur, [(f, 1.0, 0.4 * dur), (f * 1.004 + 0.8, 0.45, 0.33 * dur), (f * 1.51, 0.22, 0.15 * dur), (f * 2.01, 0.35, 0.2 * dur), (f * 2.92, 0.12 * (1 - soft * 0.5), 0.08 * dur), (f * 4.1, 0.06 * (1 - soft * 0.6), 0.04 * dur)], attack=0.004 + 0.006 * soft)
    return y / 1.8


@cached
def gong(f, dur=7.0, ombak=1.4, strike=0.6):
    """A big hanging gong: deep boss tone, an octave partial that beats against it, a slow swell."""
    t = np.arange(secs(dur)) / SR
    y = modes(dur, [(f, 1.0, 0.36 * dur), (f + ombak, 0.6, 0.33 * dur), (f * 1.99, 0.42, 0.22 * dur), (f * 2.01 + ombak * 0.5, 0.25, 0.2 * dur), (f * 2.52, 0.1, 0.1 * dur), (f * 3.01, 0.16, 0.12 * dur), (f * 4.2, 0.05, 0.05 * dur)], attack=0.03)
    y *= 1.0 - 0.35 * np.exp(-t / 0.25)            # the bloom after the stroke
    k = secs(0.09)
    y[:k] += strike * 0.5 * bp(_rng(f, 2).standard_normal(k), 40, 420) * expd(k, 0.02)
    return y / 2.0


@cached
def luo(f, dur=1.4, bend=0.12, bright=1.0):
    """Chinese gong: the pitch slides (up for the small hand gong, down for the big one)."""
    n = secs(dur)
    t = np.arange(n) / SR
    g = 1.0 + bend * (1 - np.exp(-t / 0.12)) if bend > 0 else 1.0 + bend * (1 - np.exp(-t / 0.25))
    y = np.zeros(n)
    for r, a, tau in [(1.0, 1.0, 0.3), (1.48, 0.5, 0.2), (2.07, 0.6, 0.22), (2.94, 0.35 * bright, 0.14), (3.9, 0.25 * bright, 0.1), (5.3, 0.16 * bright, 0.07)]:
        y += a * osc(f * r * g) * np.exp(-t / (tau * dur))
    k = secs(0.05)
    y[:k] += 0.5 * bp(_rng(f, 4).standard_normal(k), 900, 7000) * expd(k, 0.012)
    y[: secs(0.002)] *= np.linspace(0, 1, secs(0.002))
    return y / 2.4


@cached
def cymbal(dur=1.2, size=1.0, choke=False, seed=0):
    """Bo / small cymbals: a crowd of inharmonic partials plus a noise wash."""
    rng = _rng(dur, size, seed, 5)
    n = secs(dur)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for _ in range(46):
        f = rng.uniform(900, 9500) / size
        tau = (0.05 if choke else 0.42 * dur) * rng.uniform(0.35, 1.0) * (2500 / f) ** 0.35
        y += rng.uniform(0.3, 1.0) * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / tau)
    y = y / 6.0 + 0.5 * bp(rng.standard_normal(n), 3000 / size, 12000) * np.exp(-t / (0.03 if choke else 0.16 * dur))
    y[: secs(0.001)] *= np.linspace(0, 1, secs(0.001))
    return y * 0.5


@cached
def chime(f, dur=2.5, kind="temple"):
    """temple: a cast bell with hum, tierce and nominal; hand: a small bright brass bell; cup: tiny finger cymbals."""
    sets = {"temple": [(0.5, 0.5, 0.9), (1.0, 1.0, 0.6), (1.19, 0.6, 0.45), (1.5, 0.3, 0.3), (2.0, 0.7, 0.3), (2.51, 0.3, 0.18), (3.01, 0.22, 0.13), (4.17, 0.14, 0.08)],
            "hand": [(1.0, 1.0, 0.5), (1.003, 0.6, 0.5), (2.74, 0.6, 0.3), (5.2, 0.4, 0.16), (8.1, 0.2, 0.09)],
            "cup": [(1.0, 1.0, 0.5), (1.012, 0.9, 0.5), (2.32, 0.4, 0.25), (4.25, 0.2, 0.1)]}[kind]
    y = modes(dur, [(f * r, a, tau * dur) for r, a, tau in sets], attack=0.002)
    k = secs(0.008)
    y[:k] += 0.2 * bp(_rng(f, 6).standard_normal(k), 2500, 11000) * expd(k, 0.002)
    return y / 2.4


# ---------- drums ----------

def _head(f, dur, drop, partials, noise, nlo, nhi, ntau, seed, thump=0.0):
    n = secs(dur)
    t = np.arange(n) / SR
    rng = _rng(f, dur, seed, 9)
    g = 1.0 + drop * np.exp(-t / 0.018)
    y = np.zeros(n)
    for r, a, tau in partials:
        y += a * osc(f * r * g, rng.uniform(0, 0.6)) * np.exp(-t / tau)
    y += noise * bp(rng.standard_normal(n), nlo, nhi) * np.exp(-t / ntau)
    if thump:
        y += thump * bp(rng.standard_normal(n), 30, 180) * np.exp(-t / 0.03)
    y[: secs(0.0012)] *= np.linspace(0, 1, secs(0.0012))
    return edges(y, 0.0002, 0.02)


@cached
def frame(stroke="bum", f=150.0, seed=0):
    """Kompang / rebana. bum: open low tone from the middle of the skin; pak: sharp slap at the rim."""
    if stroke == "bum":
        return _head(f, 0.42, 0.12, [(1.0, 1.0, 0.13), (1.59, 0.35, 0.07), (2.14, 0.2, 0.05)], 0.25, 200, 2200, 0.012, seed, 0.3) * 0.8
    if stroke == "pak":
        return _head(f * 2.4, 0.16, 0.05, [(1.0, 0.5, 0.03), (1.6, 0.4, 0.022), (2.5, 0.25, 0.015)], 1.0, 900, 6500, 0.018, seed) * 0.6
    return _head(f * 1.7, 0.2, 0.06, [(1.0, 0.8, 0.05), (1.59, 0.3, 0.03)], 0.4, 500, 4000, 0.012, seed) * 0.6     # "tik": light finger


@cached
def gendang(stroke="dung", seed=0):
    """Two-headed barrel drum: dung (low open), ding (mid), tak (high rim), pak (closed slap)."""
    if stroke == "dung":
        return _head(92, 0.5, 0.35, [(1.0, 1.0, 0.16), (1.52, 0.3, 0.08), (2.2, 0.12, 0.05)], 0.2, 100, 1500, 0.01, seed, 0.4) * 0.85
    if stroke == "ding":
        return _head(185, 0.32, 0.12, [(1.0, 1.0, 0.1), (1.6, 0.3, 0.05)], 0.2, 300, 2500, 0.01, seed) * 0.7
    if stroke == "tak":
        return _head(410, 0.14, 0.05, [(1.0, 0.8, 0.035), (1.7, 0.4, 0.02), (2.6, 0.2, 0.014)], 0.8, 1200, 7000, 0.012, seed) * 0.6
    return _head(300, 0.12, 0.03, [(1.0, 0.5, 0.02), (1.5, 0.3, 0.015)], 1.0, 600, 4500, 0.016, seed) * 0.6


@cached
def tavil(stroke="ta", seed=0):
    """South Indian temple drum: ta (ringing crack of the capped fingers), ki (light), dhom (stick on the bass head)."""
    if stroke == "ta":
        return _head(560, 0.16, 0.03, [(1.0, 1.0, 0.045), (1.47, 0.6, 0.03), (2.09, 0.4, 0.02), (2.9, 0.25, 0.012)], 0.9, 2000, 9000, 0.006, seed) * 0.6
    if stroke == "ki":
        return _head(620, 0.1, 0.02, [(1.0, 0.7, 0.025), (1.5, 0.4, 0.015)], 0.5, 2500, 9000, 0.004, seed) * 0.5
    return _head(108, 0.36, 0.3, [(1.0, 1.0, 0.11), (1.6, 0.35, 0.05), (2.3, 0.15, 0.03)], 0.5, 150, 1800, 0.008, seed, 0.5) * 0.85


@cached
def urumi(dur=0.5, f=150.0, seed=0):
    """The urumi's moan: a curved stick rubbed over the skin, the pitch swelling up and back."""
    n = secs(dur)
    t = np.arange(n) / SR
    rng = _rng(dur, f, seed, 13)
    fr = f * (1.0 + 0.5 * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 2)
    ph = 2 * np.pi * np.cumsum(fr) / SR
    y = np.sin(ph) + 0.5 * np.sin(2 * ph + 1) + 0.3 * np.sin(3 * ph + 2) + 0.15 * np.sin(4 * ph)
    y *= (0.55 + 0.45 * np.sin(2 * np.pi * 34 * t) ** 2) * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 0.7
    y += 0.25 * bp(rng.standard_normal(n), 300, 2500) * np.sin(np.pi * np.clip(t / dur, 0, 1))
    return edges(y, 0.005, 0.03) * 0.5


@cached
def thappu(stroke="ta", seed=0):
    """Stick-beaten frame drum of the procession: ta (thin stick, crack), dhin (thick stick, tone)."""
    if stroke == "ta":
        return _head(720, 0.1, 0.02, [(1.0, 0.6, 0.02), (1.6, 0.4, 0.014), (2.4, 0.3, 0.01)], 1.0, 1800, 9000, 0.008, seed) * 0.55
    return _head(230, 0.22, 0.1, [(1.0, 1.0, 0.07), (1.59, 0.4, 0.04), (2.3, 0.2, 0.025)], 0.5, 400, 3500, 0.008, seed) * 0.75


@cached
def lion_drum(stroke="dong", seed=0):
    """The big lion-dance drum: dong (centre), dung (softer centre), tak (sticks on the wooden rim)."""
    if stroke == "tak":
        y = modes(0.09, [(880, 1.0, 0.012), (1340, 0.6, 0.008), (2300, 0.3, 0.006)])
        k = len(y)
        return (y + 0.5 * bp(_rng(seed, 15).standard_normal(k), 1500, 8000) * expd(k, 0.004)) * 0.5
    soft = stroke == "dung"
    return _head(78, 0.75, 0.3, [(1.0, 1.0, 0.22), (1.52, 0.5, 0.12), (2.08, 0.3, 0.07), (2.9, 0.12, 0.04)], 0.25 if soft else 0.6, 200, 3500, 0.01, seed, 0.3 if soft else 0.7) * (0.6 if soft else 1.0)


@cached
def beduk(seed=0):
    """The great mosque drum: one deep, slow stroke."""
    return _head(52, 2.2, 0.18, [(1.0, 1.0, 0.55), (1.58, 0.45, 0.3), (2.12, 0.2, 0.16), (2.9, 0.08, 0.08)], 0.3, 60, 900, 0.02, seed, 0.9)


@cached
def wood(f=700.0, dur=0.12, seed=0, hollow=0.5):
    """Bamboo / wood block / clapper."""
    y = modes(dur, [(f, 1.0, 0.25 * dur), (f * 2.42, 0.4, 0.12 * dur), (f * 4.1, 0.15, 0.06 * dur), (f * 0.5, hollow * 0.4, 0.3 * dur)])
    k = len(y)
    return (y + 0.4 * bp(_rng(f, seed, 17).standard_normal(k), f, 9000) * expd(k, 0.003)) * 0.6
