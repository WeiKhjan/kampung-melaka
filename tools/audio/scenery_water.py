"""Water: the sea, rivers, streams, the waterfall and ponds.

Everything here is made of two materials. `_body` is moving water heard as a mass: noise split into
half-octave bands whose balance follows a wandering spectral centre, so the water brightens as it hurries
and dulls as it ebbs. `_ring` is water heard close to: single air bubbles, each a short rising ping whose
pitch is set by its size, tens of thousands at a time. A place is a mixture of the two.

LOOPS: name -> (function(rng) -> samples (mono, or [n, 2] for a bed with width), engine gain dB, vorbis quality, sample rate)
One-shots register themselves with @fx from .effects, exactly as in effects.py.
"""
import numpy as np
from . import core as c
from . import critters as k
from .core import SR, secs, band, hump, drift, ad
from .effects import fx

BANDS = 110.0 * 2.0 ** (np.arange(14) * 0.5)          # 110 Hz - 10 kHz


# ---------------------------------------------------------------- materials

def _body(n, rng, centre, width=1.2, swirl=(1.5, 0.35), corr=0.4, fall=1.0, stereo=True):
    """Noise whose spectral centre follows `centre` (Hz, a number or a curve); periodic over n.

    width: octaves to either side; swirl: (rate Hz, depth) of the separate flutter of every band - eddies;
    corr: how much left and right share; fall: how much steeper the top is than the bottom."""
    f = np.fft.rfftfreq(n, 1.0 / SR)
    lf = np.log2(np.maximum(f, 1.0))
    sides = 2 if stereo else 1
    noise = [np.fft.rfft(rng.standard_normal(n)) for _ in range(sides + 1)]
    spec = [np.sqrt(corr) * noise[0] + np.sqrt(1 - corr) * noise[s + 1] for s in range(sides)]
    lc = np.log2(centre)
    out = np.zeros((n, sides))
    for fb in BANDS:
        x = np.log2(fb) - lc
        g = np.exp(-0.5 * (x * np.where(x > 0, fall, 1.0) / width) ** 2)
        if np.max(g) < 0.004:
            continue
        g = g * drift(n, rng, swirl[0] * (fb / 800.0) ** 0.3, 1.0 - swirl[1], 1.0 + swirl[1])
        h = np.exp(-0.5 * ((lf - np.log2(fb)) / 0.26) ** 2)
        h /= np.sqrt(2.0 * np.sum(h * h)) / n * np.sqrt(n)      # every band equally strong
        for s in range(sides):
            out[:, s] += np.fft.irfft(spec[s] * h, n) * g
    out /= np.sqrt(3.5 * width)                                 # about unit level whatever the width
    return out if stereo else out[:, 0]


def _ring(n, rng, at, f, amp, pan=None, q=12.0, up=0.15):
    """Bubbles ringing: arrays of start (s), pitch (Hz), amplitude and place (-1..1), folded into a loop of
    n samples. q: how long each rings (cycles); up: how far the pitch rises as it nears the surface."""
    m = len(at)
    sides = 1 if pan is None else 2
    out = np.zeros((n, sides))
    if m == 0:
        return out if sides == 2 else out[:, 0]
    q = np.broadcast_to(q, m) * rng.uniform(0.6, 1.5, m)
    tau = q / (np.pi * f)
    size = np.maximum(24, (tau * 6.0 * SR).astype(int))
    phase = rng.uniform(0, 2 * np.pi, m)
    rise = rng.uniform(0, 2.0 * up, m)
    start = np.round(np.asarray(at) * SR).astype(np.int64)
    order = np.argsort(size)
    k0 = 0
    while k0 < m:
        k1 = min(m, k0 + max(8, 1000000 // int(size[order[min(m - 1, k0 + 2000)]])), k0 + 2000)
        i = order[k0:k1]
        N = int(size[i[-1]])
        t = np.arange(N) / SR
        x = t[None, :] / (6.0 * tau[i])[:, None]
        env = np.exp(-6.0 * x) * (1.0 - np.exp(-24.0 * x)) * np.clip(1.0 - x ** 4, 0.0, 1.0)
        y = np.sin(phase[i, None] + 2 * np.pi * f[i, None] * t * (1.0 + 0.5 * rise[i, None] * x)) * env * amp[i, None]
        where = ((start[i, None] + np.arange(N)) % n).ravel()
        for s in range(sides):
            w = 1.0 if pan is None else np.sin(np.pi / 4 * (1 + (pan[i] if s else -pan[i])))[:, None] * 1.414
            out[:, s] += np.bincount(where, (y * w).ravel(), n)
        k0 = k1
    return out if sides == 2 else out[:, 0]


def _sizes(m, rng, lo, hi, power=0.0):
    """Bubble pitches between lo and hi: power > 0 leans towards the many small high ones, < 0 to the few big."""
    u = rng.random(m)
    if abs(power) < 1e-6:
        return lo * (hi / lo) ** u
    return (lo ** power + u * (hi ** power - lo ** power)) ** (1.0 / power)


def _when(m, rng, weight):
    """m moments (s), more of them where the curve `weight` is high."""
    cdf = np.cumsum(weight)
    return np.interp(rng.random(m) * cdf[-1], cdf, np.arange(len(weight))) / SR


def _spray(n, rng, rate, lo, hi, weight, pan, q, power=0.0, soft=0.5):
    """A crowd of grains at `rate` a second on average, thickest where `weight` is high, louder there too."""
    m = int(rate * n / SR)
    at = _when(m, rng, weight)
    f = _sizes(m, rng, lo, hi, power)
    amp = rng.exponential(1.0, m) * (lo / f) ** soft
    y = _ring(n, rng, at, f, np.minimum(amp, 3.5), rng.uniform(pan[0], pan[1], m), q)
    return np.stack([c.bp(y[:, s], lo * 0.6, hi * 1.2, 2, True) for s in range(2)], axis=1)


def _gurgles(n, rng, count, lo, hi, notes=(3, 11), pace=(0.03, 0.09), spread=0.9, q=14.0, times=None):
    """Air caught under a bank or a plank: short runs of fat bubbles whose pitch wanders, one after another."""
    at, f, amp, pan = [], [], [], []
    for t in (rng.uniform(0, n / SR, count) if times is None else times):
        g = rng.uniform(0.25, 1.0)
        p = rng.uniform(-spread, spread)
        x = np.log(rng.uniform(lo, hi))
        m = int(rng.integers(*notes))
        for j in range(m):
            at.append(t)
            f.append(np.exp(np.clip(x, np.log(lo), np.log(hi))))
            amp.append(g * rng.uniform(0.3, 1.0) * np.sin(np.pi * (j + 1) / (m + 1)))
            pan.append(np.clip(p + rng.uniform(-0.1, 0.1), -1, 1))
            t += rng.uniform(*pace) * rng.choice([0.5, 1.0, 1.0, 1.7])
            x += rng.normal(0.02, 0.17)
    return _ring(n, rng, np.array(at), np.array(f), np.array(amp), np.array(pan), q, 0.25)


def _stones(n, rng, spots, rate, lo, hi, q=13.0, spread=0.9, calm=0.08, power=0.4, soft=0.6):
    """Water tumbling over stones: every stone has its place, its own range of voices and its own moods."""
    out = np.zeros((n, 2))
    centres = lo * (hi / lo) ** ((np.arange(spots) + rng.uniform(0.2, 0.8, spots)) / spots)
    places = np.linspace(-spread, spread, spots)[rng.permutation(spots)]
    for fc, p in zip(centres, places):
        mood = drift(n, rng, rng.uniform(0.25, 0.6), 0.25, 1.0) * drift(n, rng, rng.uniform(2.0, 6.0), 0.0, 1.0) ** 2 + calm
        m = int(rate / spots * n / SR * (fc / np.sqrt(lo * hi)) ** power)
        f = fc * np.exp(np.clip(rng.normal(0, 0.33, m), -0.5, 0.9))
        amp = np.minimum(rng.exponential(0.6, m) + 0.1, 2.5) * (lo / f) ** soft
        out += _ring(n, rng, _when(m, rng, mood), f, amp, np.clip(p + rng.normal(0, 0.12, m), -1, 1), q, 0.18)
    return out


def _at(out, y, t):
    """Add a stereo sound into a stereo loop at t seconds, round the corner if need be."""
    for s in range(2):
        c.add_wrap(out[:, s], y[:, s], t)


def _side(n, a, b):
    """Gains of left and right as a sound travels from a to b (-1..1)."""
    p = np.linspace(a, b, n)
    return np.stack([np.sin(np.pi / 4 * (1 - p)), np.sin(np.pi / 4 * (1 + p))], axis=1) * 1.414


# ---------------------------------------------------------------- the shore

def _wave(rng, size=1.0, travel=0.6):
    """One small wave on sand: it gathers, folds over along the beach, runs up and draws back fizzing."""
    d = 11.5
    n = secs(d)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    tb = rng.uniform(1.5, 2.1)                                              # the moment it folds
    way = rng.choice([-1.0, 1.0]) * travel
    gather = np.where(t < tb, np.clip(t / tb, 0, 1) ** 2.2, np.exp(-np.maximum(t - tb, 0) / 0.6))
    out += 0.26 * _body(n, rng, 290.0 + 170.0 * gather, 0.8, (2.0, 0.3), 0.6) * gather[:, None]
    parts = int(rng.integers(5, 8))                                         # the crest spills a stretch at a time
    late = (np.arange(parts) + rng.uniform(0, 0.8, parts)) * rng.uniform(1.0, 1.7) / parts
    m = secs(4.5)
    u = np.arange(m) / SR
    for j, dt in enumerate(late):
        rise, die = rng.uniform(0.4, 0.75), rng.uniform(0.4, 0.75)
        e = np.where(u < rise, np.sin(np.clip(u / rise, 0, 1) * np.pi / 2) ** 2, np.exp(-np.maximum(u - rise, 0) / die) * np.clip(4.5 - u, 0, 1))
        top = rng.uniform(1300, 2200) * size ** 0.4
        p = way * (2.0 * j / (parts - 1) - 1.0) + rng.uniform(-0.15, 0.15)
        y = _body(m, rng, 420 + (top - 420) * e, 1.0, (5.0, 0.4), 0.5, 1.2) * (e[:, None] * _side(m, p, p + 0.2 * np.sign(way)))
        i = max(0, secs(tb + dt - rise))
        out[i:i + m] += 0.5 * rng.uniform(0.6, 1.0) / np.sqrt(parts / 3.0) * y
    up, length = tb + rng.uniform(0.6, 0.9), rng.uniform(2.0, 2.9)          # the wash running up the sand
    x = np.clip((t - up) / length, 0, 1)
    e = np.sin(np.pi * x ** 0.62) ** 1.5
    out += 0.34 * _body(n, rng, 1100 * 2.6 ** x, 0.95, (4.0, 0.45), 0.35, 1.3) * e[:, None]
    back, tail = up + length * rng.uniform(0.1, 0.25), rng.uniform(1.5, 2.2)  # and drawing back through sand and shells
    u = t - back
    fizz = np.where(u < 1.7, np.sin(np.clip(u / 1.7, 0, 1) * np.pi / 2) ** 2, np.exp(-np.maximum(u - 1.7, 0) / tail))
    fizz *= np.clip((d - t) / 1.5, 0, 1)
    patchy = fizz * drift(n, rng, 3.0, 0.35, 1.0, False)
    out += 0.20 * _body(n, rng, 2900 - 1000 * np.clip(u / 5, 0, 1), 0.75, (6.0, 0.5), 0.25, 1.4) * patchy[:, None]
    out += 0.60 * _spray(n, rng, 1300, 1700, 6500, patchy + 1e-9, (-0.95, 0.95), 4.0, 0.0, 0.6)
    out += 0.32 * _spray(n, rng, 45, 700, 2400, patchy + 1e-9, (-0.9, 0.9), 13.0, 0.0, 0.5)     # last bubbles in the wet sand
    return out * size


def amb_sea(rng):
    """Small waves on a sandy beach, no two alike, with the quiet far-off sea behind them."""
    n = secs(40)
    swell = drift(n, rng, 0.12, 0.6, 1.0)
    out = 0.17 * _body(n, rng, 480 + 320 * swell, 1.15, (0.7, 0.35), 0.3, 1.0) * swell[:, None]
    gaps = np.array([6.6, 7.9, 3.7, 8.2, 6.0, 7.6]) * rng.uniform(0.92, 1.08, 6)
    gaps *= 40.0 / gaps.sum()
    for at, size in zip(np.cumsum(gaps), rng.permutation([1.0, 0.78, 0.92, 0.72, 0.95, 0.85])):
        _at(out, _wave(rng, size, rng.uniform(0.35, 0.75)), at)
    return out


def amb_swell(rng):
    """Open water: a slow deep heave, and wavelets slapping and chuckling against each other all round."""
    n = secs(28)
    heave = drift(n, rng, 0.14, 0.0, 1.0)
    out = 0.24 * _body(n, rng, 270 + 300 * heave, 0.95, (0.8, 0.35), 0.35, 1.1) * (0.3 + 0.7 * heave)[:, None]
    out += 0.045 * _body(n, rng, 1500 + 700 * heave, 0.9, (2.5, 0.6), 0.2, 1.2)                # light catching on it
    for at in _when(190, rng, 0.35 + heave):
        m = secs(rng.uniform(0.25, 1.0))
        e = hump(m, rng.uniform(0.25, 0.45), 1.2)
        p = rng.uniform(-0.9, 0.9)
        y = _body(m, rng, rng.uniform(450, 1000) * rng.uniform(1.2, 2.0) ** e, 0.7, (6.0, 0.4), 0.5, 1.2)
        _at(out, y * e[:, None] * _side(m, p, p + rng.uniform(-0.3, 0.3)) * rng.uniform(0.2, 1.0) ** 1.3 * 0.22, at)
    out += 1.15 * _gurgles(n, rng, 170, 360, 1400, (2, 8), (0.04, 0.1), 0.95, 16.0)
    out += 0.12 * _spray(n, rng, 140, 1000, 3600, heave ** 2 + 0.05, (-0.95, 0.95), 9.0)
    return out


# ---------------------------------------------------------------- running water

def amb_river(rng):
    """A kampung river sliding by: one smooth unhurried body of water, with eddies turning along the banks."""
    n = secs(28)
    pace = drift(n, rng, 0.2, 0.0, 1.0)
    out = 0.36 * _body(n, rng, 600 + 350 * pace, 1.2, (1.3, 0.38), 0.4, 1.1) * (0.82 + 0.18 * pace)[:, None]
    out += 0.12 * _body(n, rng, 1900 + 900 * pace, 0.8, (2.6, 0.5), 0.2, 1.3)
    out += 1.5 * _gurgles(n, rng, 130, 300, 1000, (4, 14), (0.035, 0.1), 0.95, 13.0)
    out += 1.4 * _stones(n, rng, 9, 120, 520, 2600, 13.0, 0.95, soft=0.4)
    return out


def amb_stream(rng):
    """A clear brook tumbling over stones: hundreds of small bright voices, babbling."""
    n = secs(22)
    out = 0.07 * _body(n, rng, 1700.0, 1.2, (3.0, 0.5), 0.3, 1.2)
    out += 0.62 * _stones(n, rng, 14, 300, 700, 4000, 17.0, 0.95, 0.04, 0.3, 0.05)
    out += 0.42 * _gurgles(n, rng, 60, 480, 1300, (4, 12), (0.03, 0.08), 0.8, 12.0)
    return out


def amb_fall(rng):
    """A jungle waterfall from the edge of its pool: falling water, the churn beneath it, airy spray above."""
    n = secs(24)
    breath = drift(n, rng, 0.22, 0.0, 1.0)
    clots = drift(n, rng, 2.5, 0.0, 1.0)                                    # the sheet comes down in handfuls
    out = 0.50 * _body(n, rng, 850 + 450 * breath, 1.45, (3.0, 0.32), 0.35) * (0.76 + 0.24 * breath)[:, None]
    out += 0.24 * _body(n, rng, 1500 + 900 * clots, 0.8, (5.0, 0.5), 0.25) * (0.3 + 0.7 * clots)[:, None]
    churn = drift(n, rng, 1.8, 0.2, 1.0)
    out += 0.22 * _body(n, rng, 330 + 200 * churn, 0.7, (4.0, 0.45), 0.55) * churn[:, None]
    out += 0.62 * _spray(n, rng, 300, 340, 2000, churn, (-0.75, 0.75), 9.0, 0.0, 0.3)
    out += 0.50 * _spray(n, rng, 2200, 2000, 6500, 0.3 + breath * drift(n, rng, 1.2, 0.2, 1.0), (-1, 1), 4.0, 0.0, 0.7)
    return out


def amb_trickle(rng):
    """A thin run of water: field channel, fountain, basin."""
    n = secs(12)
    out = 0.05 * _body(n, rng, 1700.0, 1.0, (4.0, 0.5), 0.5, 1.3)
    out += _stones(n, rng, 5, 75, 750, 2900, 18.0, 0.4, 0.12, 0.3, 0.1)
    return out.mean(axis=1)


# ---------------------------------------------------------------- still water

def _plop(rng, f, size=1.0):
    """Something small dropping into still water: a tick at the surface, then the bubble it pulled under."""
    n = secs(0.45)
    m = secs(0.03)
    y = np.zeros(n)
    y[:m] += 0.10 * band(m, rng, 900, 3500, 2) * hump(m, 0.3, 1.0)
    late = 0.012 + rng.uniform(0.004, 0.018) * size
    return y + _ring(n, rng, np.array([late, late + rng.uniform(0.05, 0.09)]), f * np.array([1.0, rng.uniform(1.3, 1.7)]), np.array([1.6, 0.4]), None, 16.0, 0.35)


def amb_pond(rng):
    """A lotus pond, almost silent: water barely moving, reeds touching, a bubble let go now and then."""
    n = secs(20)
    stir = drift(n, rng, 0.25, 0.45, 1.0)
    out = 0.014 * _body(n, rng, 420 + 380 * stir, 0.95, (1.2, 0.5), stereo=False) * stir
    reeds = np.clip(drift(n, rng, 0.35, -0.5, 1.0), 0, 1) * drift(n, rng, 5.0, 0.3, 1.0)
    out += 0.012 * _body(n, rng, 2500.0, 0.6, (5.0, 0.5), stereo=False, fall=1.3) * reeds
    lips = _when(130, rng, stir ** 2)                                      # water lipping at stems
    out += 0.13 * _ring(n, rng, lips, _sizes(130, rng, 420, 1500), rng.uniform(0.2, 1.0, 130) ** 1.5, None, 9.0, 0.2)
    gaps = rng.uniform(1.2, 3.6, 8)
    for at in np.cumsum(gaps * 20.0 / gaps.sum()):
        if rng.random() < 0.5:
            c.add_wrap(out, _plop(rng, rng.uniform(480, 1150), 0.6), at, rng.uniform(0.07, 0.15))
        else:
            q = int(rng.integers(2, 6))                                    # a string of marsh bubbles
            out += _ring(n, rng, at + np.cumsum(rng.uniform(0.05, 0.22, q)), rng.uniform(600, 1300) * rng.uniform(0.85, 1.2, q), rng.uniform(0.10, 0.26, q), None, 13.0, 0.3)
    return out


def amb_lap(rng):
    """Water at jetty posts and hulls: soft uneven slaps, and hollow gurgles under the planks."""
    n = secs(18)
    out = 0.032 * _body(n, rng, 560.0, 1.15, (0.9, 0.5), 0.45, 1.1)
    hollow = np.zeros((n, 2))
    at = 0.6
    while at < 17.6:
        for j in range(int(rng.choice([1, 1, 2, 3]))):                     # a wavelet often meets two or three posts
            m = secs(rng.uniform(0.35, 0.8))
            e = 0.3 * hump(m, 0.4, 1.0) + ad(m, rng.uniform(0.02, 0.05), rng.uniform(0.04, 0.09)) * hump(m, 0.02, 0.5)
            p = rng.uniform(-0.8, 0.8)
            t = at + j * rng.uniform(0.16, 0.4)
            g = rng.uniform(0.45, 1.0) * 0.8 ** j
            _at(out, _body(m, rng, 480 + rng.uniform(700, 1500) * e, 0.85, (12.0, 0.5), 0.6, 1.2) * e[:, None] * _side(m, p, p) * 0.34 * g, t)
            if rng.random() < 0.85:
                hollow += g * _gurgles(n, rng, 1, 330, 900, (2, 8), (0.05, 0.13), 0.7, 14.0, [t + rng.uniform(0.08, 0.35)])
        at += rng.uniform(0.7, 2.1)
    tube = np.stack([c.formants(hollow[:, s], [(420, 2.5, 0.5), (820, 3.0, 0.6), (1400, 3.0, 0.5)], 0.5, True) for s in range(2)], axis=1)
    return out + 1.7 * tube + 0.14 * _spray(n, rng, 22, 700, 2600, np.ones(n), (-0.9, 0.9), 13.0)


LOOPS = {
    "amb_sea": (amb_sea, -3.0, 1.0, 32000), "amb_swell": (amb_swell, -7.0, 1.0, 32000), "amb_river": (amb_river, -6.0, 1.0, 32000),
    "amb_stream": (amb_stream, -7.0, 1.0, 32000), "amb_fall": (amb_fall, -4.0, 1.0, 32000), "amb_pond": (amb_pond, -15.0, 1.0, 22050),
    "amb_lap": (amb_lap, -9.0, 1.0, 22050), "amb_trickle": (amb_trickle, -12.0, 1.0, 22050),
}


# ---------------------------------------------------------------- one-shots

@fx("wave_wash", 3, gain=-10, gap=2500, long=True, rms=-17, rate=32000)
def wave_wash(rng, take):
    """A single small wave up the sand and back."""
    y = _wave(rng, 1.0, 0.0).mean(axis=1)
    return c.edges(y[secs(0.5):secs([7.5, 8.5, 7.0][take])], 0.3, 1.8)


@fx("fish_jump", 3, gain=-11, gap=1500, spread=0.06, long=True, rate=32000)
def fish_jump(rng, take):
    """A fish breaking the surface: out with a flick, back with a plop, and a ring of droplets."""
    n = secs(1.5)
    out = np.zeros(n)
    m = secs(0.1)
    c.add(out, band(m, rng, 700, 4500, 1) * hump(m, 0.4, 1.0), 0.0, 0.24)
    back = rng.uniform(0.24, 0.42)
    m = secs(0.32)
    c.add(out, band(m, rng, 350, 3000, 1) * hump(m, 0.08, 1.2), back, 0.30)
    c.add(out, _plop(rng, [430, 560, 360][take] * rng.uniform(0.95, 1.05), 1.4), back + 0.015, 0.9)
    q = int(rng.integers(16, 26))
    late = rng.exponential(0.2, q)
    out += _ring(n, rng, np.minimum(back + 0.08 + late, 1.3), _sizes(q, rng, 900, 3400), 0.9 * rng.uniform(0.3, 1.0, q) * np.exp(-late / 0.5), None, 13.0, 0.25)
    return out


@fx("water_plop", 3, gain=-12, gap=300, spread=0.08, rms=-16, rate=32000)
def water_plop(rng, take):
    """One drop, or a pebble, into still water."""
    return _plop(rng, [950, 720, 1250][take], [0.6, 1.0, 0.4][take])


@fx("kingfisher", 2, gain=-12, gap=5000, spread=0.03, long=True, rms=-17, rate=32000)
def kingfisher(rng, take):
    """A kingfisher going down the river: a hard bright rattle that falls and slows as it passes."""
    m = [17, 11][take]
    top = rng.uniform(3000, 3300)
    parts, gaps = [], []
    for j in range(m):
        x = j / (m - 1)
        q = secs(rng.uniform(0.042, 0.052))
        f = c.gliss(q, 1.18, 0.86) * top * (1 - 0.24 * x) * rng.uniform(0.985, 1.015)
        rasp = 1 + 0.35 * np.sin(2 * np.pi * rng.uniform(140, 170) * np.arange(q) / SR)
        parts.append(k.whistle(f, hump(q, 0.22, 0.8) * rasp, 0.5, 0.25, 0.3, rng) * np.sin(np.pi * (0.16 + 0.78 * x)) ** 0.8)
        gaps.append((0.028 + 0.035 * x) * rng.uniform(0.9, 1.15))
    return c.room(k.seq(parts, gaps), 0.9, 0.22)
