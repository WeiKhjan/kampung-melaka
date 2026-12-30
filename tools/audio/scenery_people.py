"""People: the school, the eating house, the kampung at large and the small sounds of its buildings.

LOOPS: name -> (function(rng) -> samples (mono, or [n, 2] for a bed with width), engine gain dB, vorbis quality, sample rate)
One-shots register themselves with @fx from .effects, exactly as in effects.py.

Everybody here is wordless. A line of talk is a list of syllables made by phrase() (or given a sing-song
melody by chant()) and voiced by say(); who says what when is settled first, as turns, and only then rendered.
"""
import numpy as np
from . import core as c
from . import critters as k
from .core import SR, secs, bp, band, hump, add, edges, drift
from .effects import fx, buf, thud, click, knock, clink, scrape, blips, swish

CR = 250          # control points a second for the pitch, level and formant curves of a voice
TAIL = 0.27       # seconds of breath and silence say() leaves after the last syllable

# ---------- voices ----------

# F1, F2, F3 of a grown man; other people scale them
VOWEL = {"i": (290, 2250, 2950), "e": (420, 2000, 2650), "E": (560, 1800, 2550), "a": (740, 1260, 2550), "o": (490, 880, 2500),
         "u": (330, 830, 2350), "@": (510, 1450, 2500), "m": (260, 1050, 2150)}
OPEN = ["a", "a", "a", "@", "@", "e", "E", "i", "i", "o", "o", "u"]            # how often each vowel turns up
# onset: seconds, voice level during it, where the formants start from
ONSET = {"": (0.02, 0.35, None), "p": (0.05, 0.03, (320, 900, 2300)), "t": (0.05, 0.02, (320, 1750, 2700)), "k": (0.055, 0.02, (320, 1950, 2400)),
         "b": (0.045, 0.16, (300, 900, 2300)), "d": (0.04, 0.16, (300, 1700, 2650)), "s": (0.085, 0.03, (350, 1650, 2600)), "h": (0.05, 0.12, None),
         "n": (0.06, 0.36, (260, 1350, 2300)), "m": (0.065, 0.36, (260, 950, 2150)), "l": (0.05, 0.4, (350, 1250, 2700)), "y": (0.05, 0.42, (300, 2150, 2850)),
         "w": (0.05, 0.4, (320, 700, 2300))}
ONSETS = ["", "p", "t", "t", "k", "k", "b", "d", "d", "s", "h", "n", "n", "m", "m", "l", "l", "y", "w"]
CLEAR = ["p", "t", "k", "b", "d", "s", "n", "m"]                     # what a class says crisply together
BURST = {"p": (700, 2200, 0.10), "t": (2800, 6000, 0.16), "k": (1500, 3200, 0.14)}


def person(rng, kind, pace=5.0, loud=1.0, life=1.0, breath=0.03, high=None):
    """One lasting identity: pitch (high: 0..1 within what is usual), length of vocal tract, pace, loudness, liveliness of
    pitch, breathiness."""
    high = rng.uniform() if high is None else high
    lo, hi, tract = {"man": (104, 150, 1.0), "woman": (182, 236, 1.15), "child": (265, 325, 1.27)}[kind]
    return dict(f0=lo + (hi - lo) * high, tract=tract * (0.96 + 0.06 * high + rng.uniform(0, 0.02)), pace=pace * rng.uniform(0.9, 1.1), loud=loud, life=life, breath=breath,
                tilt=rng.uniform(0.9, 1.1))


def phrase(rng, who, count, end="fall"):
    """count syllables: [length, vowel, pitch at its middle, pitch at its end, level, onset]. Pitch sinks along the
    phrase and steps up on the stressed syllables; the end falls, rises (a question) or hangs on (more to come)."""
    out, beat = [], int(rng.integers(0, 2))
    for j in range(count):
        strong = j % 3 == beat or (rng.random() < 0.15 and j > 0)
        last = j == count - 1
        d = (1.3 if strong else 0.74) * rng.uniform(0.85, 1.18) * (1.45 if last else 1.0) / who["pace"]
        p = 1.1 - 0.2 * j / max(1, count - 1) + (0.11 if strong else 0.0) + rng.normal(0, 0.025)
        pe = p * 0.97
        if last:
            p, pe = {"fall": (0.9, 0.76), "rise": (1.12, 1.42), "level": (0.98, 0.98)}[end]
        elif end == "rise" and j == count - 2:
            p, pe = 0.96, 1.0
        lvl = (1.0 if strong else 0.66) * rng.uniform(0.88, 1.1) * (0.8 if last and end == "fall" else 1.0)
        out.append([d, str(rng.choice(OPEN)), 1 + (p - 1) * who["life"], 1 + (pe - 1) * who["life"], lvl, str(rng.choice(ONSETS))])
    return out


def say(rng, who, syls, wobble=0.0, steps=False):
    """Voice a list of syllables as this person, at a level of 0.1 x loudness. wobble (seconds) unsettles the timing;
    steps: each syllable sits on its own note, set apart from the next, as in chanting."""
    t, FT, FV, AT, AV, PT, PV, extra = 0.03, [0.0], [], [0.0, 0.028], [0.0, 0.0], [], [], []
    for d, v, p, pe, lvl, on in syls:
        d = max(0.09, d + rng.normal(0, wobble))
        V = np.array(VOWEL[v], dtype=float)
        co, a, locus = ONSET[on]
        co = min(co, 0.45 * d)
        start = V if locus is None else np.array(locus, dtype=float)
        nose = 1.0 if on in ("m", "n") else 0.0
        FV += [[*start, nose]] * (2 if FV else 3)
        FV += [[*V, 1.0 if v == "m" else 0.0]] * 2
        FT += [t, t + co, t + co + min(0.055, 0.35 * (d - co)), t + 0.86 * d]
        AT += [t + 0.012, t + co + 0.013, t + co + 0.03, t + co + 0.4 * (d - co), t + 0.88 * d]
        AV += [a * lvl, a * lvl, 0.9 * lvl, lvl, (0.28 if steps else 0.48) * lvl]
        if steps:
            PT.append(t + co)
            PV.append(p)
        PT += [t + 0.5 * d, t + 0.92 * d]
        PV += [p, pe]
        if on in BURST:
            lo, hi, g = BURST[on]
            extra.append((t + co - 0.006, band(secs(0.03), rng, lo, hi, 1) * c.ad(secs(0.03), 0.002, 0.008), g * lvl))
        elif on == "s":
            q = secs(co + 0.03)
            extra.append((t, band(q, rng, 3200, 6000, 1) * hump(q, 0.5, 0.8), 0.075 * lvl))
        elif on == "h":
            q = secs(co + 0.04)
            extra.append((t - 0.01, c.formants(band(q, rng, 300, 5000, 1), [(V[0] * who["tract"], 3, 0.6), (V[1] * who["tract"], 4, 1.0)]) * hump(q, 0.5), 0.12 * lvl))
        t += d
    AT += [t, t + 0.07]
    AV += [0.35 * syls[-1][4], 0.0]
    n = secs(t + TAIL)
    ct, at = np.arange(int(CR * n / SR) + 2) / CR, np.arange(n) / SR
    ker = np.hanning(9)[1:-1] / np.hanning(9).sum()

    def curve(x, y, smooth=1):
        z = np.interp(ct, x, y)
        for _ in range(smooth):
            z = np.convolve(np.pad(z, 3, mode="edge"), ker, "valid")
        return np.interp(at, ct, z)

    FV = np.array(FV)
    F1, F2, F3 = (curve(FT, FV[:, j], 2) * who["tract"] for j in range(3))
    nose = curve(FT, FV[:, 3], 2)
    amp = curve(AT, AV)
    f0 = who["f0"] * curve(PT, PV, 2 if steps else 6) * (1 + 0.012 * drift(n, rng, 5.0, -1, 1, False) + 0.004 * drift(n, rng, 30.0, -1, 1, False))
    w = 0.42 * who["f0"]                                                     # a formant always catches a harmonic or two
    y = c.vox(f0, 1.0, [(F1, max(85.0, w), 1.0), (F2, max(120.0, w), 0.62 * (1 - 0.75 * nose)), (F3, max(170.0, w), 0.34 * (1 - 0.8 * nose)),
                        (3500.0 * who["tract"], 300.0, 0.16 * (1 - 0.9 * nose)), (1200.0, 1500.0, 0.05)],
              rng, 0.0, who["tilt"], 0.0, int(min(36, 4600 / who["f0"])))
    even = np.sqrt(np.maximum(bp(y * y, None, 8.0, 1), 1e-6))                # a harmonic crossing a formant must not boom
    y *= amp * (np.median(even) / np.maximum(even, 0.25 * np.median(even))) ** 0.7
    y += who["breath"] * amp * c.formants(rng.standard_normal(n), [(550 * who["tract"], 2, 0.6), (1500 * who["tract"], 2.5, 1.0), (2700 * who["tract"], 3, 0.8)])
    q = secs(0.26)                                                           # the breath let go at the end
    add(y, band(q, rng, 500, 2600, 1) * hump(q, 0.25), t - 0.02, 0.10 * who["breath"])
    for when, snd, g in extra:
        add(y, snd, when, g)
    y = bp(y, 90, 5200, 1)
    return edges(y / max(1e-9, c.active_rms(y)) * 0.1 * who["loud"], 0.01, 0.03)


def talk(rng, who, end="fall", lo=3, hi=9):
    return say(rng, who, phrase(rng, who, int(rng.integers(lo, hi + 1)), end))


def mm(rng, who):
    """The listener's 'mm' or 'ah'."""
    v, on = [("m", ""), ("m", "h"), ("a", ""), ("@", "m")][int(rng.integers(4))]
    up = rng.random() < 0.4
    return say(rng, who, [[rng.uniform(0.24, 0.36), v, 0.92, 1.08 if up else 0.8, 1.0, on]]) * 0.6


def chuckle(rng, who):
    """A small laugh kept in the throat: a few breathy syllables, falling and fading."""
    m, p = int(rng.integers(3, 6)), rng.uniform(1.2, 1.35)
    v = str(rng.choice(["a", "@", "E"]))
    return say(rng, dict(who, breath=0.07), [[rng.uniform(0.13, 0.17), v, p * 0.95 ** j, p * 0.9 * 0.95 ** j, 1.0 - 0.16 * j, "h"] for j in range(m)]) * 0.75


# ---------- where they sit ----------

class Stage:
    """One turn of a stereo loop: sounds are placed left to right, share one room, and wrap round the end."""

    def __init__(self, d):
        self.n = secs(d)
        self.dry, self.send = np.zeros((self.n, 2)), np.zeros(self.n)

    def put(self, y, at, gain=1.0, pan=0.0, wet=0.2):
        a = (pan + 1) * np.pi / 4
        for ch, g in enumerate((np.cos(a), np.sin(a))):
            c.add_wrap(self.dry[:, ch], y, at, gain * g)
        c.add_wrap(self.send, y, at, gain * wet)

    def mix(self, rt60, seed=9, bright=5000.0):
        w = c.reverb(self.send, rt60, seed=seed, bright=bright)
        return self.dry + np.stack([c.fold(w[:, ch], self.n) for ch in (0, 1)], axis=1)

    def air(self, rng, lo, hi):
        """The unplaced hush of the place itself, different left and right."""
        return np.stack([band(self.n, rng, lo, hi, 1, True) for _ in (0, 1)], axis=1)


def both(x, fn):
    """Apply a one-channel function to left and right."""
    return np.stack([fn(x[:, 0]), fn(x[:, 1])], axis=1)


def conversation(rng, people, length, start=0.0, laughs=0.25, pause=0.25):
    """The turns of one table, [(time, sound)]: somebody says a phrase or three, the next answers after a short gap
    or just before the end; the others put in an 'mm'; now and then a chuckle or a lull."""
    out, t, i, misses = [], start, int(rng.integers(len(people))), 0
    while misses < 8:
        who, begin = people[i], t
        others = [j for j in range(len(people)) if j != i]
        ask = rng.random() < 0.3
        turn, m = [], int(rng.choice([1, 1, 2, 2, 3]))
        for j in range(m):
            end = "level" if j < m - 1 and rng.random() < 0.5 else "rise" if j == m - 1 and ask else "fall"
            y = talk(rng, who, end)
            turn.append((t, y))
            t += len(y) / SR - TAIL
            if j < m - 1:
                if rng.random() < 0.45:
                    turn.append((t + rng.uniform(-0.05, 0.12), mm(rng, people[int(rng.choice(others))])))
                t += rng.uniform(0.25, 0.5)
        if t > start + length:                                               # too long for what is left: something shorter
            misses, t = misses + 1, begin
            continue
        out += turn
        if not ask and rng.random() < laughs:
            out.append((t + rng.uniform(0.02, 0.2), chuckle(rng, people[int(rng.choice(others))])))
            if rng.random() < 0.5:
                out.append((t + rng.uniform(0.25, 0.45), chuckle(rng, who) * 0.8))
            t += rng.uniform(0.6, 0.9)
        t += rng.uniform(-0.12, 0.35) if rng.random() > pause else rng.uniform(0.8, 1.7)
        i = int(rng.choice(others))
    return out


# ---------- the school ----------

TUNES = [[1, 1, 1.125, 1, 0.84], [1, 1.19, 1, 0.89, 1], [1, 1, 0.84, 1, 1.125], [1.125, 1, 1.125, 1, 0.84], [0.84, 1, 1, 1.125, 1]]


def chant(rng, syls, beat, tune):
    """The same syllables as learnt by rote: even beats on a few sing-song notes, the last one low and held."""
    out = []
    for j, (_, v, _, _, _, on) in enumerate(syls):
        last = j == len(syls) - 1
        r = 0.84 if last else tune[j % len(tune)]
        out.append([beat * (1.75 if last else 1.0), v, r, r * (0.97 if last else 1.0), 1.0 if j % 2 == 0 else 0.85, on if on in CLEAR else str(rng.choice(CLEAR))])
    return out


def pupils(rng, count):
    """A class of children: [(person, how late each one is, left-right place)]."""
    return [(person(rng, "child", loud=rng.uniform(0.6, 1.0)), rng.normal(0.03, 0.02), rng.uniform(-0.6, 0.6)) for _ in range(count)]


def unison(rng, row, syls):
    """The whole class says it together, nearly: [(delay, sound, place)]. They meet near one pitch and each misses it a little."""
    f0 = np.mean([w["f0"] for w, _, _ in row])
    return [(late, say(rng, dict(w, f0=f0 * (1 + rng.normal(0, 0.024))), syls, 0.009, True), pan) for w, late, pan in row]


def chalk_marks(rng, strokes):
    """Chalk on a slate: a tap as it lands, a dry powdery stroke, and the board behind it."""
    out = buf(0.2 + 0.24 * strokes)
    t = 0.005
    for j in range(strokes):
        add(out, knock(rng, rng.uniform(480, 620), 0.06, 0.5), t, rng.uniform(0.5, 0.8))
        add(out, click(rng, 0.003, 1500, 6000), t, 0.45)
        if rng.random() < 0.7:
            d = rng.uniform(0.07, 0.15)
            add(out, scrape(rng, d, 1800, 5500, rng.uniform(60, 90), 0.35), t + 0.012, 0.32)
            t += d
        t += rng.uniform(0.06, 0.12)
    return out


def amb_class(rng):
    """A village school from the doorway: the teacher gives a line, the class chants it back; a question, one child's answer,
    then everybody; and pauses with only the chalk or a page."""
    master = person(rng, "woman", 4.1, 1.0, 1.1)
    row = pupils(rng, 10)
    todo, t = [], 0.3                                      # (time, sound, gain, place, wet)

    def teacher(count, end="fall"):
        nonlocal t
        s = phrase(rng, master, count, end)
        y = say(rng, master, s)
        todo.append((t, y, 1.0, -0.12, 0.22))
        t += len(y) / SR - TAIL
        return s

    def everyone(s, tune):
        nonlocal t
        parts = unison(rng, row, chant(rng, s, rng.uniform(0.25, 0.285), TUNES[tune]))
        todo.extend((t + late, y, 0.5, pan, 0.3) for late, y, pan in parts)
        t += max(len(y) for _, y, _ in parts) / SR - TAIL + rng.uniform(0.35, 0.55)

    def line(count, tune, end):
        nonlocal t
        s = teacher(count, end)
        t += rng.uniform(0.2, 0.32)
        everyone(s, tune)

    def quiet(d, sounds):
        nonlocal t
        for j, (y, g, pan) in enumerate(sounds):
            todo.append((t + 0.1 + d * j / len(sounds), y, g, pan, 0.3))
        t += d

    line(5, 0, "level")
    line(7, 1, "fall")
    teacher(6, "rise")                                     # who knows?
    t += 0.65
    child = row[2][0]
    s = phrase(rng, child, 3)
    y = say(rng, child, s)
    todo.append((t, y, 0.8, 0.35, 0.3))
    t += len(y) / SR - TAIL + 0.3
    teacher(2)                                             # quite right - all together
    t += 0.25
    everyone(s, 1)
    quiet(1.5, [(chalk_marks(rng, 3), 0.15, -0.3), (chalk_marks(rng, 2), 0.12, -0.3)])
    line(4, 3, "level")
    line(8, 2, "fall")
    quiet(1.0, [(swish(rng, 0.3, 1500, 6000, 0.6, 1.2), 0.035, 0.4)])
    st = Stage(t)
    for at, y, g, pan, wet in todo:
        st.put(y, at, g, pan, wet)
    return both(st.mix(0.55, 9) + 0.0022 * st.air(rng, 200, 1400), lambda x: bp(x, 150, 5500, 1, True))


# ---------- talk at tables ----------

def stir(rng, turns=7):
    """A teaspoon going round in a glass of teh: quick thin tinks, slowing down, then a tap on the rim."""
    out = buf(0.35 + 0.19 * turns)
    f, t = rng.uniform(2250, 2700), 0.005
    for j in range(turns):
        for bend, g in ((1.0, 1.0), (1.045, 0.6)):
            add(out, clink(rng, f * bend, 0.16, 0.028), t, rng.uniform(0.5, 0.9) * g)
            t += (0.066 + 0.005 * j) * rng.uniform(0.92, 1.08)
    add(out, clink(rng, f * 1.02, 0.28, 0.07), t + 0.05, 0.8)
    return out


def glass(rng):
    """A glass put down on a wooden table."""
    out = buf(0.3)
    add(out, knock(rng, rng.uniform(260, 340), 0.1, 0.6), 0.004, 1.0)
    add(out, clink(rng, rng.uniform(2300, 3000), 0.24, 0.035), 0.004, 0.3)
    return out


def tables(rng, d, plan, wet=0.2):
    """A Stage with one conversation per table. plan: [(who sits there, gain, place, muffle Hz or None, start, laughs)]"""
    st = Stage(d)
    for people, gain, pan, far, start, laughs in plan:
        for at, y in conversation(rng, people, d - 0.3 - start, start, laughs):
            st.put(bp(y, None, far, 1) if far else y, at, gain, pan + rng.uniform(-0.06, 0.06), wet * (2.0 if far else 1.0))
    return st


def amb_chat(rng):
    """The mamak at an easy hour: three tables in conversation, one of them close by; answers, 'mm's, a chuckle; a spoon in a glass."""
    d = 28.0
    near = [person(rng, "man", 5.2, 1.0, 1.15, high=0.3), person(rng, "woman", 5.4, 0.95, 1.15, high=0.6)]
    side = [person(rng, "man", 4.6, 1.0, high=0.0), person(rng, "man", 5.5, 0.9, 1.2, high=0.95), person(rng, "woman", 5.0, 0.9, high=0.2)]
    back = [person(rng, "woman", 5.3, 1.0, 1.2, high=1.0), person(rng, "man", 4.8, 1.0, high=0.6)]
    st = tables(rng, d, [(near, 1.0, -0.15, None, 0.2, 0.3), (side, 0.42, 0.6, 3200, 1.3, 0.3), (back, 0.3, -0.65, 2200, 0.7, 0.25)])
    for at, m, g, pan in ((4.6, 6, 0.045, -0.3), (14.2, 5, 0.028, 0.6), (22.3, 7, 0.036, -0.5)):
        st.put(stir(rng, m), at, g, pan, 0.3)
    for _ in range(6):
        st.put(glass(rng), rng.uniform(0, d), rng.uniform(0.025, 0.06), rng.uniform(-0.7, 0.7), 0.4)
    room = 0.0035 * st.air(rng, 250, 1600) * drift(st.n, rng, 0.4, 0.7, 1.0)[:, None]
    return both(st.mix(0.75, 12) + room, lambda x: bp(x, 140, 5500, 1, True))


def amb_murmur(rng):
    """Two people talking quietly in the next room and another pair further in: low, unhurried, each waiting for the other."""
    d = 24.0
    low = dict(pace=4.5, life=0.7, breath=0.07)
    near = [person(rng, "woman", **low), person(rng, "man", **low)]
    far = [person(rng, "man", **low), person(rng, "woman", **low)]
    st = tables(rng, d, [(near, 1.0, -0.2, 2600, 0.2, 0.08), (far, 0.38, 0.5, 1500, 1.4, 0.0)], 0.1)
    return both(st.mix(0.5, 14, 3000.0) + 0.0025 * st.air(rng, 200, 900), lambda x: bp(x, 150, 2600, 1, True))


def amb_feast(rng):
    """A jolly gathering: four tables in high spirits, laughter passing round, cups and bowls, and the rest of the hall behind."""
    d = 24.0

    def folk(*kinds):
        return [person(rng, kind, 5.6, rng.uniform(0.85, 1.0), 1.5) for kind in kinds]

    st = tables(rng, d, [(folk("man", "woman", "man"), 1.0, -0.2, None, 0.1, 0.6), (folk("man", "man", "woman"), 0.75, 0.5, None, 0.8, 0.6),
                         (folk("woman", "woman"), 0.55, -0.7, 3500, 0.4, 0.5), (folk("man", "man"), 0.5, 0.75, 3000, 1.2, 0.5)], 0.3)
    for j in range(6):
        y = k.laugh(rng, float(rng.choice([150.0, 175.0, 215.0, 240.0])))
        st.put(bp(y, 120, 3500, 1) / c.active_rms(y) * 0.1, d * (j + rng.uniform(0.1, 0.9)) / 6, 0.55, rng.uniform(-0.7, 0.7), 0.4)
    for _ in range(19):
        st.put(glass(rng), rng.uniform(0, d), rng.uniform(0.05, 0.11), rng.uniform(-0.8, 0.8), 0.4)
    out = st.mix(0.95, 16)
    hall = st.air(rng, 280, 1700) * drift(st.n, rng, 0.9, 0.6, 1.0)[:, None]
    return both(out + 0.12 * c.rms(out) * hall, lambda x: bp(x, 140, 5200, 1, True))


# ---------- the kampung at large ----------

def amb_kampung(rng):
    """The village by day from above the roofs: mostly air; far off a few words over a fence, children at play for a moment,
    a pestle in a mortar, a broom on the earth, a shutter, a hen."""
    st = Stage(28.0)

    def far(y, hi):
        return bp(y, 180, hi, 1)

    a, b, e = person(rng, "man", 4.6), person(rng, "woman", 4.8), person(rng, "woman", 4.6)
    for pair, start, length, g, pan in (((a, b), 0.8, 5.0, 0.28, -0.55), ((e, a), 15.2, 5.5, 0.29, 0.5)):
        for at, y in conversation(rng, pair, length, start, 0.2, 0.5):
            st.put(far(y, 1500), at, g, pan, 0.45)
    row = [person(rng, "child", 5.4, life=1.5) for _ in range(4)]
    for t, m in ((10.2, 4), (23.4, 3)):
        for j in range(m):
            w = row[int(rng.integers(4))]
            y = chuckle(rng, w) if rng.random() < 0.5 else talk(rng, w, "level", 2, 4)
            st.put(far(y, 1700), t, rng.uniform(0.15, 0.23), rng.uniform(0.3, 0.8), 0.6)
            t += rng.uniform(0.4, 0.9)
    for start, m, pan in ((6.2, 5, 0.35), (19.0, 6, -0.7)):
        for j in range(m):
            y = thud(rng, rng.uniform(150, 165), 0.2, 0.25, 0.4, 900)
            add(y, knock(rng, 330, 0.2, 0.8), 0.0)
            st.put(far(y, 1100), start + j * 0.62 + rng.normal(0, 0.02), rng.uniform(0.055, 0.085), pan, 0.7)
    for start, m, pan in ((12.9, 4, -0.4), (25.3, 4, 0.55)):
        for j in range(m):
            st.put(far(scrape(rng, 0.34, 1200, 4500, 38, 0.4), 3200), start + j * 0.56 + rng.normal(0, 0.03), rng.uniform(0.016, 0.026), pan, 0.5)
    for at, f, pan in ((9.6, 240, 0.1), (9.82, 200, 0.1), (22.6, 220, -0.6)):
        st.put(far(knock(rng, f, 0.16, 0.8), 1300), at, 0.06, pan, 0.7)
    for at, pan in ((3.9, 0.7), (21.2, 0.2)):
        y = k.hens(rng)
        st.put(far(y, 2000) / c.active_rms(y) * 0.1, at, 0.2, pan, 0.4)
    air = 0.0045 * st.air(rng, 180, 700) * drift(st.n, rng, 0.15, 0.5, 1.0)[:, None]
    return both(st.mix(1.1, 21, 2200.0) + air, lambda x: bp(x, 150, 3000, 1, True))


LOOPS = {
    "amb_class": (amb_class, -4.0, 1.0, 22050), "amb_chat": (amb_chat, -4.0, 1.0, 22050), "amb_kampung": (amb_kampung, -13.0, 0.5, 22050),
    "amb_murmur": (amb_murmur, -10.0, 0.5, 22050), "amb_feast": (amb_feast, -6.0, 0.5, 22050),
}


# ---------- one-shots: voices ----------

@fx("chatter", 3, gain=-11, gap=2500, spread=0.03, rms=-17, long=True)
def chatter(rng, take):
    """Two people meet: a few words, and an answer or a chuckle."""
    a, b = [person(rng, kind, 5.2, life=1.15) for kind in (("woman", "man"), ("man", "man"), ("woman", "woman"))[take]]
    first = talk(rng, a, ("rise", "fall", "fall")[take], 4, 6)
    reply = chuckle(rng, b) if take == 1 else talk(rng, b, "fall", 2, 4)
    out = buf(4.5)
    add(out, first, 0.0)
    add(out, reply, len(first) / SR - TAIL + rng.uniform(0.08, 0.25), 0.9)
    return c.room(out, 0.5, 0.15)


def hum(rng, f0, notes, tract=1.0, breath=0.02):
    """Humming with closed lips: notes = [(ratio to f0, seconds)], slurred, with a slow slight vibrato."""
    n = secs(sum(d for _, d in notes) + 0.2)
    t = np.arange(n) / SR
    f, amp, at = np.full(n, f0 * notes[-1][0]), np.zeros(n), 0.0
    for r, d in notes:
        i, m = secs(at), secs(d)
        f[i:i + m] = f0 * r
        amp[i:i + m] = 0.72 + 0.28 * hump(m, 0.35, 0.7)
        at += d
    f = f0 * np.exp(np.convolve(np.pad(np.log(f / f0), secs(0.04), mode="edge"), np.hanning(2 * secs(0.04) + 1) / secs(0.04), "valid"))
    f *= 1 + 0.007 * np.sin(2 * np.pi * 4.8 * t) * np.clip(t / 0.5, 0, 1) + 0.004 * drift(n, rng, 3.0, -1, 1, False)
    amp = np.clip(bp(amp, None, 8.0, 2), 0, None) * hump(n, 0.12, 0.4)
    y = c.vox(f, amp, [(270.0 * tract, 130, 1.0), (620.0 * tract, 180, 0.3), (1050.0 * tract, 200, 0.16), (2150.0 * tract, 300, 0.07)], rng, 0.0, 0.9, 0.0, 16)
    return y + 0.3 * breath * amp * band(n, rng, 400, 2200, 1)


@fx("hum_tune", 2, gain=-13, gap=5000, spread=0.02, rms=-18, long=True)
def hum_tune(rng, take):
    """Somebody humming at work: a low voice, then a higher one; a few pentatonic notes."""
    if take == 0:
        y = hum(rng, 165.0, [(1.5, 0.42), (1.25, 0.3), (1.125, 0.3), (1.25, 0.5), (1.0, 0.8)])
    else:
        y = hum(rng, 247.0, [(1.0, 0.3), (1.125, 0.3), (1.5, 0.55), (1.25, 0.32), (1.125, 0.32), (1.0, 0.85)], 1.15)
    return c.room(y, 0.6, 0.15)


@fx("lullaby", 2, gain=-14, gap=70000, spread=0.015, rms=-20, long=True)
def lullaby(rng, take):
    """A mother humming to a baby: long and short, long and short, rocking down to rest."""
    down = [[(1.5, 0.78), (1.25, 0.4), (1.5, 0.78), (1.25, 0.4), (1.125, 0.78), (1.0, 0.4), (1.125, 1.3)],
            [(1.25, 0.78), (1.125, 0.4), (1.0, 0.78), (1.125, 0.4), (0.8333, 0.78), (0.75, 0.4), (1.0, 1.5)]][take]
    return c.room(hum(rng, 215.0, down, 1.15, 0.03), 0.6, 0.2)


# ---------- one-shots: things ----------

@fx("chalk", 3, gain=-13, gap=600, spread=0.05, rms=-18)
def chalk(rng, take):
    """A few taps and strokes of chalk on the slate."""
    return c.room(chalk_marks(rng, (2, 4, 3)[take]), 0.4, 0.12)


@fx("spoon_stir", 2, gain=-13, gap=1500, spread=0.04, rms=-18, long=True, rate=32000)
def spoon_stir(rng, take):
    """A teaspoon in a glass of teh."""
    return c.room(stir(rng, (6, 8)[take]), 0.4, 0.08)


@fx("plates", 2, gain=-12, gap=900, spread=0.05, rms=-17, long=True, rate=32000)
def plates(rng, take):
    """Enamel plates put down one on another: a dull tinny clatter, quickly damped."""
    out, t = buf(0.95), 0.005
    for j in range((3, 4)[take]):
        f = rng.uniform(820, 1150)
        for late, g in ((0.0, 1.0), (0.045, 0.45), (0.075, 0.2)):            # each one settles with a rattle
            add(out, clink(rng, f, 0.2, 0.03, (1.0, 1.58, 2.41, 3.3)), t + late * rng.uniform(0.9, 1.1), g * (1 - 0.15 * j))
        add(out, knock(rng, 300, 0.06, 0.4), t, 0.5)
        t += rng.uniform(0.12, 0.2)
    return c.room(bp(out, 200, 5500, 1), 0.4, 0.1)


@fx("ox_bell", 2, gain=-11, gap=2500, spread=0.03, rms=-17, long=True)
def ox_bell(rng, take):
    """A bullock's neck bell as it walks: a dull clonk, brass round a wooden clapper, two or three swings."""
    out, t = buf(2.1), 0.005
    f = (545.0, 470.0)[take]
    for _ in range((2, 3)[take]):
        for back, g in ((0.0, 1.0), (rng.uniform(0.17, 0.22), 0.5)):
            add(out, c.modes(0.6, [(f, 1.0, 0.11), (f * 1.52, 0.7, 0.08), (f * 2.34, 0.45, 0.05), (f * 3.4, 0.2, 0.03)], rng, 0.001), t + back, g * rng.uniform(0.85, 1.0))
            add(out, knock(rng, f * 0.8, 0.07, 0.7), t + back, 0.6 * g)
        t += rng.uniform(0.52, 0.62)
    return c.room(out, 0.7, 0.12)


@fx("congkak", 3, gain=-12, gap=900, spread=0.05, rms=-17, long=True, rate=32000)
def congkak(rng, take):
    """Seeds dropped one by one round the hollows of a congkak board, each cup with its own small note."""
    m = (5, 7, 6)[take]
    out, t = buf(0.4 + 0.2 * m), 0.005
    for j in range(m):
        g = rng.uniform(0.7, 1.0)
        add(out, knock(rng, 520 * 1.06 ** ((j * 3 + take) % 7), 0.09, 0.8), t, g)
        for late, b in ((0.0, 0.8), (rng.uniform(0.022, 0.032), 0.35)):      # a cowrie clicks on the ones already there
            add(out, clink(rng, rng.uniform(2300, 3300), 0.05, 0.007, (1.0, 1.7)), t + late, b * g)
        t += rng.uniform(0.14, 0.19) * (1.5 if j == m - 2 else 1.0)
    return c.room(out, 0.35, 0.1)


@fx("bucket", 2, gain=-11, gap=1500, spread=0.04, rms=-17, long=True)
def bucket(rng, take):
    """A full wooden bucket set down: a hollow bump, the handle dropping, and the water rocking to and fro."""
    out, rock = buf(1.9), (0.35, 0.31)[take]
    add(out, thud(rng, 120, 0.25, 0.3, 0.5, 700), 0.005, 1.0)
    add(out, knock(rng, 215, 0.25, 0.9), 0.005, 1.0)
    add(out, knock(rng, 390, 0.12, 0.6), 0.16 + 0.05 * take, 0.35)
    for j in range(4):
        s = c.formants(swish(rng, 0.36, 300, 2400, 0.45, 1.3), [((520, 700)[j % 2], 2.5, 1.0), (1500, 3, 0.4)], 0.1)
        add(out, s, 0.12 + j * rock, 0.5 * 0.68 ** j)
        add(out, blips(rng, 0.36, 34, 380, 1100, 0.5), 0.16 + j * rock, 0.24 * 0.7 ** j)
    return c.room(out, 0.4, 0.1)
