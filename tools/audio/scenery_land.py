"""Land: forest, meadow, trees, wind and the creatures that live there.

LOOPS: name -> (function(rng) -> samples (mono, or [n, 2] for a bed with width), engine gain dB, vorbis quality, sample rate)
One-shots register themselves with @fx from .effects, exactly as in effects.py.

Leaves are not white noise but countless small collisions, so everything that rustles here is made by
`foliage`: grains whose number, loudness and brightness all follow the same gust.
"""
import numpy as np
from . import core as c
from . import critters as k
from .core import SR, secs, bp, band, hump, add_wrap, expd, drift
from .effects import fx

HOP = 100        # samples per step of the slow curves


# ---------- slow curves (all periodic, so they can go round a loop) ----------

def _wander(n, rng, lo, hi):
    """A random curve of unit size with everything between lo and hi Hz in it."""
    m = n // HOP
    f = np.fft.rfftfreq(m, HOP / SR)
    X = (rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f))) * ((f >= lo) & (f <= hi)) / np.sqrt(np.maximum(f, 0.05))
    x = np.fft.irfft(X, m)
    return np.interp(np.arange(n), np.arange(m) * HOP, x / max(1e-12, np.std(x)), period=m * HOP)


def _gusts(n, rng, every=5.0, rise=(0.8, 2.2), fall=(1.5, 4.0), low=0.25):
    """The strength of a breeze, 0..1: it breathes slowly, and single gusts lean in and let go at uneven intervals."""
    L = n / SR
    m = max(1, int(round(L / every)))
    t = np.arange(n) / SR
    g = np.zeros(n)
    for at in (np.arange(m) + rng.uniform(0.0, 0.8, m)) * L / m:
        r, d, a = rng.uniform(*rise), rng.uniform(*fall), rng.uniform(0.45, 1.0)
        x = (t - at) % L
        g += a * np.where(x < r, np.sin(0.5 * np.pi * np.minimum(x / r, 1.0)) ** 2, np.cos(0.5 * np.pi * np.clip((x - r) / d, 0, 1)) ** 2)
    g += 0.16 * _wander(n, rng, 0.04, 0.3) + 0.07 * _wander(n, rng, 0.5, 2.5) * (0.3 + g)
    return low + (1 - low) * np.clip(g / np.percentile(g, 98), 0.0, 1.15)


def _late(g, d):
    """The same gust reaching the other side d seconds later."""
    return np.roll(g, secs(d))


# ---------- things made of many small sounds ----------

def _grains(n, rng, g, rate, smooth):
    """Collisions: rate per second at full gust, fewer as it drops; `smooth` blends in the unresolved rest."""
    p = np.cumsum(g + 1e-6)
    m = int(rate * p[-1] / SR)
    at = np.minimum(np.searchsorted(p, rng.uniform(0, p[-1], m)), n - 1)
    x = np.bincount(at, rng.choice([-1.0, 1.0], m) * np.exp(rng.normal(0, 0.6, m)), n)
    return c.unit(x) * (1 - smooth) + rng.standard_normal(n) * smooth


def foliage(n, rng, g, dark=900.0, bright=2600.0, spread=(1.2, 1.2), swing=12.0, rate=2500.0, smooth=0.5, flutter=0.2, own=0.88):
    """Leaves in a breeze -> [n, 2]. g: gust 0..1 (one curve, or left and right).

    The centre of the sound climbs from `dark` to `bright` Hz as the gust fills; spread is its width in octaves
    below and above; swing the loudness range in dB; own the share each ear hears for itself."""
    gs = g if isinstance(g, tuple) else (g, g)
    fc = 240.0 * 2 ** (np.arange(12) * 0.5)
    f = np.maximum(np.fft.rfftfreq(n, 1.0 / SR), 1.0)
    src = [np.fft.rfft(_grains(n, rng, h, rate, smooth)) for h in (0.5 * (gs[0] + gs[1]), gs[0], gs[1])]
    share = (np.sqrt(1 - own ** 2), own)
    out = np.zeros((n, 2))
    centre = [np.log2(dark) + np.log2(bright / dark) * h for h in gs]
    loud = [10 ** (swing * (h - 1) / 20) for h in gs]
    for b in fc:
        w = np.cos(0.5 * np.pi * np.clip(np.abs(np.log2(f / b)) / 0.5, 0, 1))        # half-octave slices that add up again
        part = [c.unit(np.fft.irfft(X * w, n)) for X in src]
        both = _wander(n, rng, 0.8, 9.0)
        for e in (0, 1):
            d = np.log2(b) - centre[e]
            amp = np.exp(-0.5 * (d / np.where(d < 0, *spread)) ** 2 + flutter * (0.6 * both + 0.8 * _wander(n, rng, 0.8, 12.0)))
            out[:, e] += (share[0] * part[0] + share[1] * part[1 + e]) * amp * loud[e]
    return _calm(out / np.sqrt(np.mean(out ** 2)))


def _calm(x, top=3.0):
    """Round off the odd grain that stands far above its neighbours (measured over about 60 ms)."""
    near = np.stack([np.sqrt(np.maximum(c.shape(x[:, e] ** 2, lambda f: np.exp(-0.5 * (f / 6.0) ** 2), True), 1e-9)) for e in range(x.shape[1])], axis=1)
    y = c.soft_clip(x / near, top) * near
    return np.stack([bp(y[:, e], 190, 9500, 3, True) for e in range(x.shape[1])], axis=1)


def _even(x, top=15.0):
    """Hold the tallest peaks of a bed to `top` dB above its average."""
    return c.limit(c.to_rms(x, 0.0), top)


def _fronds(n, rng, g, bursts, gain=1.0):
    """Dry palm leaflets slapping one another: little runs of papery ticks, more of them in a gust -> [n, 2]."""
    out = np.zeros((n, 2))
    p = np.cumsum(g ** 2.5)
    for _ in range(int(bursts * n / SR)):
        at = np.searchsorted(p, rng.uniform(0, p[-1])) / SR
        loud, side, f = rng.uniform(0.25, 1.0) ** 1.5 * g[int(at * SR) % n], rng.uniform(0.2, 0.8), rng.uniform(1500, 3800)
        for j in range(int(rng.integers(3, 14))):
            q = secs(rng.uniform(0.006, 0.02))
            y = band(q, rng, f * rng.uniform(0.7, 1.0), f * rng.uniform(1.3, 2.0), 1) * c.ad(q, 0.0008, rng.uniform(0.0015, 0.004))
            _place(out, y, at, side, gain * loud * rng.uniform(0.3, 1.0))
            at += rng.uniform(0.012, 0.055)
    return out


def _narrow(n, rng, f, width):
    """Noise `width` Hz wide round a wandering centre f (array): never a fixed line. The centre is nudged to join up round a loop."""
    z = (rng.standard_normal(n) + 1j * rng.standard_normal(n))
    F = np.fft.fftfreq(n, 1.0 / SR)
    z = np.fft.ifft(np.fft.fft(z) * np.exp(-0.5 * (F / (0.5 * width)) ** 2))
    ph = np.cumsum(f) / SR
    ph *= round(ph[-1]) / ph[-1]
    y = np.real(z * np.exp(2j * np.pi * ph))
    return y / np.sqrt(np.mean(y ** 2))


def _shimmer(n, rng, voices, flo, fhi, width=260.0, stay=(6.0, 12.0), pulse=(18.0, 40.0), deep=0.35):
    """A far insect chorus: soft narrow bands, each breathing in and out in its own time and place -> [n, 2]."""
    L = n / SR
    out = np.zeros((n, 2))
    for j in range(voices):
        side = rng.uniform(0.15, 0.85)
        e = np.zeros(n)
        add_wrap(e, hump(secs(rng.uniform(*stay)), rng.uniform(0.35, 0.65), 1.2), (j + rng.uniform(0, 0.8)) * L / voices)
        f = rng.uniform(flo, fhi) * (1 + 0.012 * _wander(n, rng, 0.05, 0.5) + 0.02 * e)
        beat = np.cumsum(rng.uniform(*pulse) * (1 + 0.12 * _wander(n, rng, 0.1, 2.0))) / SR
        beat *= round(beat[-1]) / beat[-1]
        y = _narrow(n, rng, f, width) * e * (1 - deep + deep * np.sin(2 * np.pi * beat)) * rng.uniform(0.5, 1.0)
        for ch, w in ((0, np.sqrt(1 - side)), (1, np.sqrt(side))):
            out[:, ch] += w * y
    return out


# ---------- distance ----------

def _place(bus, y, at, side=0.5, gain=1.0):
    """Put a call into the loop, between left (0) and right (1)."""
    for e, w in ((0, np.sqrt(1 - side)), (1, np.sqrt(side))):
        add_wrap(bus[:, e], y, at, w * gain)


def _far(bus, rt60, dry, lo, hi, seed=3):
    """Calls heard through a wood: mostly echo, the top worn off."""
    n = len(bus)
    wet = c.fold(c.reverb(bus.mean(axis=1), rt60, seed=seed), n)
    return np.stack([bp(dry * bus[:, e] + 0.5 * wet[:, e] + 0.2 * wet[:, 1 - e], lo, hi, 2, True) for e in (0, 1)], axis=1)


def _call(y):
    return c.level(y, -18, -3)


# ---------- voices of the wood ----------

def _barbet(rng, notes, f=930.0):
    """A barbet: round, hollow, evenly spaced 'took ... took'."""
    parts = []
    for _ in range(notes):
        q = secs(0.1)
        parts.append(k.whistle(f * (1 + 0.06 * expd(q, 0.012)), hump(q, 0.22, 0.8), 0.18, 0.04) * rng.uniform(0.75, 1.0))
    return k.seq(parts, [float(rng.normal(0.42, 0.014)) for _ in parts])


def _shama(rng):
    """A shama deep in shade: a few slow flute notes, each leaning into the next."""
    parts, gaps = [], []
    f = rng.uniform(1250, 1700)
    for _ in range(int(rng.integers(3, 6))):
        q = secs(rng.uniform(0.16, 0.42))
        to = float(np.clip(f * rng.choice([0.75, 0.84, 0.89, 1.12, 1.19, 1.33]), 1100, 2500))
        x = np.linspace(0, 1, q)
        parts.append(k.whistle(f + (to - f) * x ** 3, hump(q, 0.35, 0.8), 0.05, 0.01) * rng.uniform(0.55, 1.0))
        gaps.append(rng.uniform(0.05, 0.2))
        f = to
    return k.seq(parts, gaps)


def _trogon(rng):
    """A trogon: a short row of soft falling notes."""
    f = rng.uniform(1150, 1350)
    parts = []
    for j in range(int(rng.integers(5, 8))):
        q = secs(0.15)
        parts.append(k.whistle(c.gliss(q, f * 1.06, f * 0.94), hump(q, 0.3, 0.8), 0.1, 0.02) * (1 - 0.08 * j))
        f *= 0.985
    return k.seq(parts, 0.13)


def _drip(rng, f):
    """A drop falling on a leaf: a small round tap, and sometimes the plink of water after it."""
    q = secs(0.09)
    y = c.osc(f * (1 + 0.25 * expd(q, 0.006))) * c.ad(q, 0.001, rng.uniform(0.009, 0.02))
    y += 0.35 * band(q, rng, 900, 5000, 1) * c.ad(q, 0.0008, 0.003)
    if rng.random() < 0.3:
        p = secs(0.05)
        b = f * rng.uniform(1.4, 2.0)
        c.add(y, c.osc(c.gliss(p, b, b * 1.3)) * hump(p, 0.15, 1.0), 0.02, 0.5)
    return y


def _bee(rng, d, f=205.0, bend=0.09, near=0.12):
    """One bee going by: the hum swells, brightens and drops in pitch as it passes."""
    n = secs(d)
    x = np.linspace(-1, 1, n)
    f = f * (1 - bend * np.tanh(x / near)) * (1 + 0.012 * drift(n, rng, 7.0, -1.0, 1.0, False))
    close = 1 / np.sqrt(1 + (x / near) ** 2)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(h * ph + 1.7 * h * h) / h ** (1.2 - 0.6 * close) for h in range(1, 15))
    return bp(y, 330, 4500) * close ** 1.4 * hump(n, 0.5, 0.3)


def _hopper(rng, d, f=5600.0, rate=32.0):
    """A grasshopper's dry little zither: leg over wing, a stroke at a time, swelling and stopping."""
    n = secs(d)
    r = rate * (1 + 0.1 * np.sin(np.pi * np.linspace(0, 1, n)))
    ph = np.cumsum(r) / SR % 1.0
    stroke = np.exp(-ph * 4.5) * np.minimum(1.0, ph * 14)
    y = band(n, rng, f * 0.86, f * 1.14, 4) + 0.5 * band(n, rng, f * 0.95, f * 1.05, 3)
    return y * stroke * hump(n, 0.65, 0.7)


def _culm(rng, f, soft=1.0):
    """Two bamboo stems touching: a hollow, rounded knock."""
    y = c.modes(0.3, [(f, 1.0, 0.035), (f * 1.52, 0.35, 0.02), (f * 2.74, 0.3, 0.012), (f * 4.9, 0.12, 0.005)], rng, 0.0015)
    y[:secs(0.02)] += 0.12 * band(secs(0.02), rng, 700, 3500, 1) * expd(secs(0.02), 0.003)
    return y * soft


def _groan(rng, d, f):
    """Stems leaning on one another: a slow, soft stick-slip creak."""
    n = secs(d)
    rate = c.gliss(n, rng.uniform(30, 42), rng.uniform(48, 66)) * (1 + 0.1 * drift(n, rng, 6.0, -1, 1, False))
    imp = np.diff(np.floor(np.cumsum(rate) / SR), prepend=0.0) * rng.uniform(0.5, 1.0, n)
    y = c.formants(imp, [(f, 9.0, 1.0), (f * 2.1, 9.0, 0.6), (f * 3.7, 8.0, 0.25)])
    return y / np.max(np.abs(y)) * hump(n, 0.5, 0.8)


# ================================================================ beds

def amb_jungle(rng):
    """The forest edge by day: leaves stirring, insects that breathe in and out, a barbet and a rare call far off."""
    n = secs(30)
    g = _gusts(n, rng, 5.5, low=0.3)
    out = foliage(n, rng, (g, _late(g, 0.5)), 1000, 2600, (1.4, 1.1), 9.0, 2200, 0.5)
    out += 0.6 * _shimmer(n, rng, 9, 4200, 6600, 800.0, (4.0, 8.0), (14.0, 34.0), 0.42)
    out += 0.2 * _shimmer(n, rng, 4, 3200, 4000, 300.0, (3.0, 6.0), (9.0, 15.0), 0.5)
    far = np.zeros((n, 2))
    _place(far, _call(_barbet(rng, 9)), 2.6, 0.75, 1.0)
    _place(far, _call(_barbet(rng, 6, 915.0)), 19.8, 0.7, 0.8)
    _place(far, _call(k.hornbill(rng)), 12.4, 0.2, 0.8)
    _place(far, _call(_shama(rng)), 9.0, 0.35, 0.6)
    _place(far, _call(k.bulbul(rng)), 16.0, 0.55, 0.35)
    _place(far, _call(_trogon(rng)), 25.5, 0.25, 0.5)
    return _even(out + 9.0 * _far(far, 1.6, 0.4, 300, 3000))


def amb_forest(rng):
    """Deep rainforest under a tall canopy: a high hush far above, slow drips, a few flute notes and one far gibbon, all in long echo."""
    n = secs(32)
    g = _gusts(n, rng, 8.0, (1.8, 3.5), (3.0, 6.0), 0.35)
    leaves = foliage(n, rng, (g, _late(g, 0.9)), 520, 1150, (1.1, 1.0), 12.0, 1500, 0.65, 0.18)
    out = 0.4 * leaves + 0.32 * _far(leaves, 2.4, 0.0, 250, 3200, 4)
    out += 0.08 * _shimmer(n, rng, 6, 3500, 4800, 700.0, (7.0, 13.0), (12.0, 22.0), 0.3)
    wet = np.zeros((n, 2))
    for _ in range(7):                                  # each twig drips in its own time, on its own leaf
        f, every, at, side, a = rng.uniform(480, 1500), rng.uniform(2.6, 6.5), rng.uniform(0, 6), rng.uniform(0.1, 0.9), rng.uniform(0.25, 1.0)
        while at < 32:
            _place(wet, _drip(rng, f * rng.uniform(0.96, 1.04)), at, side, a * rng.uniform(0.5, 1.0))
            at += every * rng.uniform(0.7, 1.35)
    out += 4.5 * (0.55 * wet + _far(wet, 1.8, 0.0, 350, 5000, 6))
    far = np.zeros((n, 2))
    _place(far, _call(_shama(rng)), 3.0, 0.25, 0.9)
    _place(far, _call(_trogon(rng)), 9.5, 0.8, 0.7)
    _place(far, _call(_shama(rng)), 14.0, 0.6, 0.55)
    _place(far, _call(k.gibbon(rng)), 18.5, 0.35, 0.5)
    _place(far, _call(_shama(rng)), 28.0, 0.75, 0.75)
    return out + 8.5 * _far(far, 3.0, 0.15, 300, 2400)


def amb_meadow(rng):
    """Open grass in the sun: soft swishing gusts, a daytime chirr here and there, a bee going by."""
    n = secs(26)
    g = _gusts(n, rng, 4.2, (0.7, 1.8), (1.2, 3.0), 0.12)
    out = foliage(n, rng, (g, _late(g, 0.7)), 1500, 3000, (0.9, 0.95), 17.0, 9000, 0.75, 0.2)
    for at, f, rate, side, a in ((2.2, 5200, 27, 0.8, 0.5), (3.6, 5200, 27, 0.8, 0.4), (9.3, 4500, 35, 0.2, 0.35), (15.1, 5700, 30, 0.6, 0.45),
                                 (16.2, 5700, 30, 0.6, 0.5), (17.6, 5700, 30, 0.6, 0.35), (22.4, 4700, 33, 0.3, 0.4)):
        _place(out, _hopper(rng, rng.uniform(0.5, 1.0), f, rate), at + rng.uniform(-0.4, 0.4), side, 4.0 * a)
    _place(out, _bee(rng, 3.4), 11.2, 0.4, 0.5)
    return _even(np.stack([bp(out[:, e], 260, 7500, 1, True) for e in (0, 1)], axis=1))


def amb_leaves(rng):
    """A big tree and a palm close by: the soft rush of broad leaves, and dry fronds pattering as each gust goes through."""
    n = secs(20)
    g = _gusts(n, rng, 4.0, (0.6, 1.6), (1.4, 3.2), 0.15)
    h = _late(g, 0.6)
    out = foliage(n, rng, (g, h), 620, 1550, (1.1, 1.0), 13.0, 1100, 0.3, 0.3)
    return _even(out + _fronds(n, rng, h, 16, 2.0))


def amb_wind(rng):
    """A mountain breeze: open air leaning over the ridge, grass bending under it, now and then the faintest breath of a whistle."""
    n = secs(24)
    g = _gusts(n, rng, 5.5, (1.2, 2.8), (2.0, 4.5), 0.2)
    h = _late(g, 0.8)
    out = foliage(n, rng, (g, h), 380, 900, (0.8, 1.0), 11.0, 40000, 0.95, 0.12)
    out += 0.3 * foliage(n, rng, (_late(g, 0.3), _late(h, 0.3)), 1400, 2600, (0.8, 0.9), 15.0, 9000, 0.8, 0.2)
    airy = _narrow(n, rng, 820 * 2 ** (0.35 * g + 0.1 * _wander(n, rng, 0.1, 0.8)), 110.0) * np.clip(g - 0.55, 0, 1) ** 1.5
    return out + 0.35 * airy[:, None]


def amb_bamboo(rng):
    """A bamboo stand: thin silky leaves, and hollow stems that knock and creak when the breeze leans on them."""
    n = secs(20)
    g = _gusts(n, rng, 3.6, (0.8, 2.0), (1.5, 3.5), 0.15)
    out = foliage(n, rng, g, 2300, 3900, (1.0, 0.8), 12.0, 14000, 0.75, 0.25, 0.0)[:, 0]
    stems = np.zeros(n)
    pitch = rng.uniform(290, 820, 7)
    p = np.cumsum(g ** 1.5)
    for _ in range(11):
        at = np.searchsorted(p, rng.uniform(0, p[-1])) / SR
        f = float(rng.choice(pitch))
        a = rng.uniform(0.35, 1.0)
        for _ in range(int(rng.integers(1, 5))):        # they bounce off one another a time or two
            add_wrap(stems, _culm(rng, f * rng.uniform(0.99, 1.01), a), at)
            at += rng.uniform(0.11, 0.42)
            a *= rng.uniform(0.4, 0.85)
    for _ in range(4):
        at = np.searchsorted(p, rng.uniform(0, p[-1])) / SR
        add_wrap(stems, _groan(rng, rng.uniform(0.6, 1.2), rng.uniform(380, 620)), at, 0.35)
    return bp(out, 300, 8000, 1, True) + 2.2 * bp(c.fold(c.room(stems, 0.8, 0.16), n), 190, None, 2, True)


def amb_day(rng):
    """A kampung at midday: leaves barely moving, and a few garden birds taking turns with long rests between."""
    n = secs(34)
    g = _gusts(n, rng, 7.0, (1.2, 2.8), (2.0, 5.0), 0.3)
    out = foliage(n, rng, (g, _late(g, 0.7)), 700, 1700, (1.2, 1.2), 9.0, 2500, 0.6, 0.15)
    birds = np.zeros((n, 2))
    for at, call, side, a in ((1.5, k.bulbul, 0.7, 0.8), (6.2, k.dove, 0.3, 0.8), (11.0, k.robin, 0.45, 0.8), (13.4, k.robin, 0.45, 0.6), (17.6, k.bulbul, 0.2, 0.6),
                              (20.9, k.dove, 0.35, 0.65), (24.8, k.lone, 0.8, 0.6), (28.3, k.bulbul, 0.65, 0.7), (31.0, k.chips, 0.25, 0.3)):
        _place(birds, _call(call(rng)), at + rng.uniform(-0.6, 0.6), side, a)
    return 0.6 * out + 12.0 * _far(birds, 1.3, 0.8, 350, 4800, 8)


def _chirper(n, rng, f, side, bout, start):
    """One cricket: soft chirps of three or four pulses, for as long as it feels like singing -> [n, 2]."""
    out = np.zeros((n, 2))
    pulses, gap, every = int(rng.integers(3, 5)), rng.uniform(0.026, 0.034), rng.uniform(0.36, 0.62)
    at = 0.0
    while at < bout:
        a = np.sin(np.pi * np.clip(at / bout, 0.03, 0.97)) ** 0.7 * rng.uniform(0.75, 1.0)
        for j in range(pulses):
            q = secs(0.021)
            _place(out, k.whistle(f * c.ramp(q, 1.012, 0.985), hump(q, 0.4, 1.0), 0.02, 0.0), start + at + j * gap, side, a * (0.55 + 0.45 * (j + 1) / pulses))
        at += every * rng.uniform(0.93, 1.09) * (1.0 if rng.random() > 0.08 else 2.2)
    return out


def amb_night(rng):
    """A warm night: crickets singing by turns, a far shimmer that breathes, soft frogs down by the ditch, an owl once."""
    n = secs(30)
    out = np.zeros((n, 2))
    for j in range(7):
        out += _chirper(n, rng, rng.uniform(2900, 4300), rng.uniform(0.1, 0.9), rng.uniform(8, 15), j * 30 / 7 + rng.uniform(0, 3)) * rng.uniform(0.35, 1.0)
    out = 0.6 * out + 0.5 * _far(out, 0.9, 0.0, 1500, 6000, 7)
    out += 0.075 * _shimmer(n, rng, 8, 3400, 5000, 900.0, (6.0, 12.0), (10.0, 20.0), 0.3)
    out += 0.03 * foliage(n, rng, _gusts(n, rng, 8.0, (2.0, 3.5), (3.0, 5.0), 0.4), 500, 900, (1.0, 1.2), 7.0, 2000, 0.8, 0.12)
    far = np.zeros((n, 2))
    ponds = [(rng.uniform(430, 760), rng.uniform(0.15, 0.85)) for _ in range(5)]
    for _ in range(17):
        f, side = ponds[int(rng.integers(5))]
        _place(far, k.frog(rng, f * rng.uniform(0.98, 1.02)), rng.uniform(0, 30), side, rng.uniform(0.15, 0.4))
    _place(far, k.owl(rng), 21.0, 0.7, 0.3)
    return out + 0.55 * _far(far, 1.8, 0.2, 280, 1700, 5)


LOOPS = {
    "amb_day": (amb_day, -11.0, 3.0, 22050), "amb_night": (amb_night, -11.0, 3.0, 22050),
    "amb_jungle": (amb_jungle, -7.0, 3.0, 22050), "amb_forest": (amb_forest, -6.0, 3.0, 22050), "amb_meadow": (amb_meadow, -9.0, 3.0, 22050),
    "amb_leaves": (amb_leaves, -7.0, 3.0, 22050), "amb_wind": (amb_wind, -8.0, 3.0, 22050), "amb_bamboo": (amb_bamboo, -9.0, 3.0, 22050),
}


# ================================================================ single sounds

@fx("woodpecker", 3, gain=-12, gap=2500, spread=0.05, rms=-17, long=True)
def woodpecker(rng, take):
    """A woodpecker drumming on a dry trunk some way off: a quick even roll that leans in and tails away."""
    out = np.zeros(secs(1.5))
    f = rng.uniform(560, 820)
    m = (17, 12, 21)[take]
    at = 0.0
    for j in range(m):
        q = secs(0.09)
        a = hump(m + 4, 0.4, 0.6)[j + 2]
        y = c.modes(0.09, [(f * rng.uniform(0.97, 1.03), 1.0, 0.008), (f * 1.83, 0.7, 0.005), (f * 3.1, 0.4, 0.003)], rng, 0.001) + 0.5 * band(q, rng, 1200, 5000, 1) * expd(q, 0.002)
        c.add(out, y, at, a * rng.uniform(0.85, 1.0))
        at += rng.normal(0.052, 0.0015) * (1 - 0.12 * j / m)
    return bp(c.room(out, 1.1, 0.3), 350, 4200)


def _coo(rng, d, f, bend=0.03, purr=0.0, rate=27.0, peak=0.35, h2=0.2):
    """One soft note of a dove; purr rolls it in the throat."""
    q = secs(d)
    x = np.linspace(0, 1, q)
    y = k.whistle(f * (1 + bend * np.sin(np.pi * x)), hump(q, peak, 0.8), h2, 0.4 * h2, 0.02, rng)
    return y * (1 - purr * (0.5 + 0.5 * np.cos(2 * np.pi * rate * x * d)))


@fx("merbok", 3, gain=-12, gap=3000, spread=0.03, rms=-17, long=True)
def merbok(rng, take):
    """A zebra dove singing in its cage: a rolled 'krrr-oo', a run of quick soft notes, then slow coos."""
    f = rng.uniform(690, 760)
    parts, gaps = [_coo(rng, 0.34, f * 0.94, 0.05, 0.85)], [0.09]
    for j in range((6, 4, 8)[take]):
        parts.append(_coo(rng, rng.uniform(0.075, 0.09), f * (1.08 - 0.008 * j), 0.03, 0.35, 40.0) * rng.uniform(0.7, 0.85))
        gaps.append(rng.uniform(0.055, 0.075))
    gaps[-1] = 0.13
    for j in range((3, 3, 2)[take]):
        parts.append(_coo(rng, 0.2 + 0.04 * j, f * (1.0 - 0.03 * j), 0.04) * (1.0 - 0.12 * j))
        gaps.append(0.13)
    return c.room(k.seq(parts, gaps), 0.6, 0.12)


@fx("pigeon", 2, gain=-12, gap=2500, spread=0.04, rms=-17, long=True)
def pigeon(rng, take):
    """Pigeons at the dovecote: a throaty 'oo-roo-coo'; in the second take one of them claps away on its wings."""
    f = rng.uniform(345, 375)
    parts = [_coo(rng, 0.3, f * 0.9, 0.05, 0.5, 21.0, h2=0.45), _coo(rng, 0.62, f, 0.16, 0.8, 23.0, 0.5, 0.45), _coo(rng, 0.3, f * 0.92, 0.04, 0.3, 21.0, h2=0.45) * 0.8]
    if take == 0:
        parts += [_coo(rng, 0.55, f * 0.97, 0.13, 0.8, 24.0, 0.5, 0.45) * 0.7]
    y = k.seq(parts, [0.07, 0.1, 0.3])
    y = bp(y + 0.5 * np.tanh(2.5 * y) * np.abs(y), 250, 2600)             # the crop swells: more overtones when it is loud
    out = np.zeros(secs(3.0))
    c.add(out, y, 0.0)
    if take == 1:
        at = 1.55
        for j in range(11):
            q = secs(0.075)
            clap = band(q, rng, 700, 3600, 1) * c.ad(q, 0.003, 0.012) + 0.35 * band(q, rng, 1500, 6000, 1) * hump(q, 0.6, 1.0)
            c.add(out, clap, at, 0.42 * (1 - 0.075 * j) * (1.0 if j % 2 == 0 else 0.6))
            at += 0.075 + 0.003 * j
    return c.room(out, 0.7, 0.15)


@fx("leaf_gust", 3, gain=-12, gap=1500, spread=0.06, rms=-19, long=True)
def leaf_gust(rng, take):
    """One gust passing through leaves: a broad tree, a palm with pattering fronds, a light garden bush."""
    d, dark, bright, rate = ((2.8, 650, 2200, 1500), (2.4, 900, 2500, 1200), (1.7, 1300, 3300, 3000))[take]
    n = secs(d)
    e = hump(n, rng.uniform(0.35, 0.5), 0.8)
    g = e * np.clip(1 + 0.16 * _wander(n, rng, 1.0, 5.0), 0.3, 1.3)
    out = foliage(n, rng, g, dark, bright, (1.1, 1.1), 26.0, rate, 0.4, 0.3)
    if take == 1:
        out += _fronds(n, rng, g, 14, 1.3)
    return out.mean(axis=1) * np.minimum(1.0, e * 6)


@fx("flag_flap", 2, gain=-12, gap=1500, spread=0.06, rms=-18, long=True)
def flag_flap(rng, take):
    """A flag on its pole: slow folds of cloth rolling out, each ending in a soft snap."""
    out = np.zeros(secs(2.4))
    at = 0.08
    for j in range((6, 8)[take]):
        q = secs(rng.uniform(0.16, 0.28))
        a = rng.uniform(0.45, 1.0)
        roll = band(q, rng, 260, 1300, 1) * hump(q, 0.7, 1.2)
        m = secs(0.09)
        snap = band(m, rng, 350, 2600, 1) * c.ad(m, 0.003, 0.016) + 0.6 * c.osc(c.gliss(m, 420, 210)) * c.ad(m, 0.003, 0.018)
        c.add(out, roll, at, 0.4 * a)
        c.add(out, snap, at + 0.68 * q / SR, a)
        if rng.random() < 0.5:
            c.add(out, snap * 0.35 * a, at + 0.68 * q / SR + rng.uniform(0.05, 0.08))
        at += rng.uniform(0.17, 0.36)
    return bp(out, 220, 4000)


@fx("kite_hum", 2, gain=-13, gap=4000, spread=0.04, rms=-18, long=True)
def kite_hum(rng, take):
    """A wau bulan high up, its bow humming: a reedy, wavering note that bends and swells with the wind."""
    n = secs((3.6, 2.8)[take])
    pull = np.clip(0.6 + 0.3 * _wander(n, rng, 0.3, 1.6), 0.0, 1.2) * hump(n, 0.45, 0.7)
    f = (182.0, 214.0)[take] * (0.94 + 0.14 * pull + 0.006 * _wander(n, rng, 4.0, 9.0))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(h * ph + 2.1 * h * h) * np.exp(-0.5 * (np.log2(h * f / (560.0 + 420.0 * pull)) / 0.85) ** 2) for h in range(1, 14))
    y *= pull * (1 + 0.22 * _wander(n, rng, 5.0, 14.0) * 0.6)                # the ribbon trembles
    y = c.unit(y) + 0.12 * band(n, rng, 600, 2400, 1) * pull                 # and the air rushing past it
    return bp(c.room(y, 1.0, 0.18)[:n] * np.minimum(1, hump(n, 0.5, 0.5) * 2), 150, 3600)


@fx("cicada", 2, gain=-14, gap=4000, spread=0.05, rms=-20, long=True)
def cicada(rng, take):
    """One cicada in a tree: slow ticks that quicken into a soft whirr, hold, and run down again."""
    n = secs((3.6, 2.7)[take])
    x = np.linspace(0, 1, n)
    whirr = np.clip(np.minimum(x / 0.3, (1 - x) / 0.22), 0, 1) ** 0.8
    beat = np.cumsum(9 + 33 * whirr) / SR % 1.0
    pulse = np.minimum(1.0, beat * 6) * np.exp(-beat * (4.5 - 3.0 * whirr))
    f = (4300.0, 4900.0)[take] * (0.95 + 0.05 * whirr + 0.004 * _wander(n, rng, 0.5, 4.0))
    y = _narrow(n, rng, f, 520.0) + 0.35 * _narrow(n, rng, f * 1.28, 900.0)
    return bp(y * pulse * (0.25 + 0.75 * whirr) * hump(n, 0.5, 0.35), 2500, 8000)


@fx("bee_pass", 2, gain=-14, gap=2500, spread=0.06, rms=-19, long=True)
def bee_pass(rng, take):
    """A bee going by, its note dropping as it passes."""
    return _bee(rng, (1.5, 1.1)[take], (215.0, 238.0)[take], 0.08, 0.3)


@fx("grasshopper", 2, gain=-14, gap=2500, spread=0.06, rms=-20, long=True)
def grasshopper(rng, take):
    """A grasshopper in the sun: one dry chirr, or two short ones."""
    if take == 0:
        return _hopper(rng, 0.8, 5000.0, 30.0)
    return k.seq([_hopper(rng, 0.38, 5500.0, 34.0), 0.8 * _hopper(rng, 0.45, 5500.0, 33.0)], 0.16)
