"""A small sequencer: cipher notation in, a seamless stereo loop out.

Cipher notation (as gamelan and Chinese players write it): digits are scale degrees, ' raises and ,
lowers an octave, - holds the last note one more unit, . is a rest, | is only for the eye,
(a b c) squeezes several notes into one unit. Marks after a note:
  ~ gamaka / wide shake    ^ grace note from the scale tone above    v grace from below
  t trill with the tone above    ! accent    ? soft    r tremolo (plucked) / roll
A / before a note slides into it from the note before.
"""
import json, math, math, os, re
import numpy as np
from . import core as c
from . import instruments as I


class Scale:
    def __init__(self, tonic, cents):
        self.tonic = tonic
        self.cents = dict(cents)            # digit -> cents above the tonic
        self.digits = sorted(self.cents)

    def hz(self, digit, octave=0):
        return self.tonic * 2 ** ((self.cents[digit] + 1200 * octave) / 1200)

    def step(self, digit, octave, k):
        """The scale tone k steps above (digit, octave)."""
        i = self.digits.index(digit) + k
        return self.digits[i % len(self.digits)], octave + i // len(self.digits)

    def index(self, digit, octave):
        return self.digits.index(digit) + len(self.digits) * octave


MAJOR = {1: 0, 2: 200, 3: 400, 4: 500, 5: 700, 6: 900, 7: 1100}
SLENDRO = {1: 0, 2: 231, 3: 474, 5: 717, 6: 955}          # close to a Javanese / Malay gamelan slendro
PELOG = {1: 0, 2: 125, 3: 275, 5: 675, 6: 800}             # the five-tone pelog most ensembles play in
AEOLIAN = {1: 0, 2: 200, 3: 300, 4: 500, 5: 700, 6: 800, 7: 1000}
HAMSADHWANI = {1: 0, 2: 203.9, 3: 386.3, 5: 702.0, 7: 1088.3}     # just intonation: S R2 G3 P N3
MAYAMALAVA = {1: 0, 2: 111.7, 3: 386.3, 4: 498.0, 5: 702.0, 6: 813.7, 7: 1088.3}

_TOK = re.compile(r"(/?)([1-7])([',]*)([~^vt!?r]*)$")


def parse(s):
    """-> [(start unit, length in units, digit, octave, marks)]"""
    out = []
    pos = 0.0
    toks = s.replace("|", " ").replace("(", " ( ").replace(")", " ) ").split()
    i = 0
    while i < len(toks):
        if toks[i] == "(":
            j = toks.index(")", i)
            group, i = toks[i + 1:j], j + 1
        else:
            group, i = [toks[i]], i + 1
        w = 1.0 / len(group)
        for tok in group:
            if tok == "-":
                if out:
                    out[-1][1] += w
            elif tok != ".":
                m = _TOK.match(tok)
                if not m:
                    raise ValueError("bad note %r in %r" % (tok, s))
                octv = m.group(3).count("'") - m.group(3).count(",")
                out.append([pos, w, int(m.group(2)), octv, m.group(1) + m.group(4)])
            pos += w
    return [tuple(x) for x in out], pos


class Song:
    def __init__(self, name, bpm, beats, scale, rt60=1.6, tail=11.0, seed=0):
        self.name, self.bpm, self.beats, self.scale, self.rt60 = name, bpm, beats, scale, rt60
        self.beat = 60.0 / bpm
        self.n = c.secs(beats * self.beat)
        self.dry = np.zeros((self.n + c.secs(tail), 2))
        self.send = np.zeros(self.n + c.secs(tail))
        self.rng = c.rng_for(name, seed)
        self.events = []
        self.parts = {}

    # -- placing sound --
    def put(self, part, snd, t, gain=1.0, pan=0.0, send=0.25, hz=None, dur=None, vel=1.0):
        i = int(round(t * c.SR))
        if i < 0:
            i += self.n               # a note pushed a hair before the bar line belongs to the end of the loop
        m = min(len(snd), len(self.send) - i)
        if m <= 0:
            return
        a = (pan * 0.5 + 0.5) * math.pi / 2
        self.dry[i:i + m, 0] += snd[:m] * (gain * math.cos(a) * 1.4142)
        self.dry[i:i + m, 1] += snd[:m] * (gain * math.sin(a) * 1.4142)
        self.send[i:i + m] += snd[:m] * (gain * send)
        self.events.append((part, round(i / c.SR, 4), round(dur if dur else len(snd) / c.SR, 4), round(hz, 2) if hz else None, round(vel, 3)))

    def sec(self, beat):
        return beat * self.beat

    def _jit(self, amount):
        return float(self.rng.normal(0, amount)) if amount else 0.0

    def _notes(self, s, at, unit, octave):
        notes, length = parse(s)
        out = []
        for pos, ln, digit, octv, marks in notes:
            out.append((at + pos * unit, ln * unit, digit, octv + octave, marks))
        return out, length * unit

    # -- parts --
    def voice(self, part, kind, s, at=0.0, unit=1.0, octave=0, gain=0.3, pan=0.0, send=0.3, human=0.012, legato=0.94, vib=1.0, slide=False):
        """A sung line: flute, reed or bowed string."""
        notes, length = self._notes(s, at, unit, octave)
        prev = None
        for k, (b, ln, digit, octv, marks) in enumerate(notes):
            f = self.scale.hz(digit, octv)
            dur = max(0.09, ln * self.beat * legato)
            vel = 0.8 * (1.25 if "!" in marks else 1.0) * (0.7 if "?" in marks else 1.0) * float(self.rng.uniform(0.92, 1.05))
            kw = {}
            if ("/" in marks or slide) and prev:
                kw["f_from"] = prev
                kw["glide"] = 0.09 if "/" in marks else 0.045
            if "^" in marks or "v" in marks:
                d2, o2 = self.scale.step(digit, octv, 1 if "^" in marks else -1)
                kw["grace"] = (self.scale.hz(d2, o2), min(0.075, dur * 0.3))
            if "t" in marks:
                d2, o2 = self.scale.step(digit, octv, 1)
                kw["trill"] = (self.scale.hz(d2, o2), 7.0)
            if "~" in marks:
                kw["gamaka"] = (55.0, 5.6)
            y = I.tone(kind, f, dur, min(1.0, vel), seed=k, vib=vib, **kw)
            self.put(part, y, self.sec(b) + self._jit(human), gain, pan, send, f, dur, vel)
            prev = f
        return length

    def plucks(self, part, kind, s, at=0.0, unit=1.0, octave=0, gain=0.5, pan=0.0, send=0.2, human=0.01, ring=1.6, drone=None):
        """A plucked line; drone = (digit, octave, gain) adds an open string under every accented beat."""
        notes, length = self._notes(s, at, unit, octave)
        for k, (b, ln, digit, octv, marks) in enumerate(notes):
            f = self.scale.hz(digit, octv)
            dur = min(3.5, max(0.45, ln * self.beat * ring))
            vel = 0.8 * (1.25 if "!" in marks else 1.0) * (0.7 if "?" in marks else 1.0) * float(self.rng.uniform(0.88, 1.05))
            t = self.sec(b) + self._jit(human)
            if "r" in marks:        # tremolo: the pipa's rolling fingers
                m = max(2, int(ln * self.beat * 11))
                for j in range(m):
                    v = round(min(1.0, vel * (0.55 + 0.45 * math.sin(math.pi * (j + 0.5) / m))), 2)
                    self.put(part, I.pluck(f, 0.4, kind, v, j % 3), t + j * ln * self.beat / m + self._jit(0.004), gain, pan, send, f, 0.4, v)
                continue
            if "^" in marks or "v" in marks:      # hammer-on from the neighbouring tone
                d2, o2 = self.scale.step(digit, octv, 1 if "^" in marks else -1)
                self.put(part, I.pluck(self.scale.hz(d2, o2), 0.3, kind, 0.55, 5), t - 0.065, gain * 0.7, pan, send, None, 0.07, 0.5)
            self.put(part, I.pluck(f, dur, kind, round(min(1.0, vel), 2), k % 3), t, gain, pan, send, f, dur, vel)
            if drone and (b - at) % 1.0 < 1e-6:
                fd = self.scale.hz(drone[0], drone[1])
                self.put(part + "_drone", I.pluck(fd, 1.6, kind, 0.6, 3), t + 0.004, gain * drone[2], pan, send, fd, 1.6, 0.6)
        return length

    def bronze(self, part, fn, s, at=0.0, unit=1.0, octave=0, gain=0.4, pan=0.0, send=0.35, human=0.008):
        """Struck bronze: fn(hz) -> sound."""
        notes, length = self._notes(s, at, unit, octave)
        for b, ln, digit, octv, marks in notes:
            f = self.scale.hz(digit, octv)
            vel = (1.25 if "!" in marks else 1.0) * (0.65 if "?" in marks else 1.0) * float(self.rng.uniform(0.85, 1.05))
            y = fn(f)
            self.put(part, y, self.sec(b) + self._jit(human), gain * vel, pan, send, f, min(len(y) / c.SR, ln * self.beat * 2), vel)
        return length

    def drums(self, part, kit, pattern, at=0.0, unit=0.5, gain=0.5, pan=0.0, send=0.15, human=0.007, reps=1):
        """pattern: one character per unit; '.' rests, capitals are accents. kit: char -> (fn(seed) -> sound, gain)."""
        pat = [ch for ch in pattern if ch not in " |"]
        k = 0
        for r in range(reps):
            for j, ch in enumerate(pat):
                if ch == ".":
                    continue
                fn, g = kit[ch.lower()]
                acc = 1.35 if ch.isupper() else 0.85
                vel = acc * float(self.rng.uniform(0.85, 1.05))
                self.put(part, fn(k % 3), self.sec(at + (r * len(pat) + j) * unit) + self._jit(human), gain * g * vel, pan, send, None, 0.1, vel)
                k += 1
        return len(pat) * unit * reps

    def hit(self, part, snd, beat, gain=0.5, pan=0.0, send=0.2, hz=None):
        self.put(part, snd, self.sec(beat), gain, pan, send, hz)

    # -- out --
    def render(self, rms_db=-20.0, wet=1.0, stereo=False, hp=35.0):
        mix = np.zeros((len(self.send) + len(c.fdn_ir(self.rt60)), 2))
        mix[: len(self.dry)] = self.dry
        w = c.reverb(self.send, self.rt60)
        mix[: len(w)] += w * wet
        out = np.stack([c.fold(mix[:, ch], self.n) for ch in range(2)], axis=1)
        out = np.stack([c.bp(out[:, ch], hp, None, 2, wrap=True) for ch in range(2)], axis=1)
        # Gongs and big drums can hold most of the energy below 150 Hz, where a phone speaker gives nothing
        # back: the track would then be measured loud and heard thin. Keep the bass at or under the rest.
        mono = out.mean(axis=1)
        X = np.abs(np.fft.rfft(mono)) ** 2
        f = np.fft.rfftfreq(len(mono), 1.0 / c.SR)
        low, rest = X[f < 150].sum(), X[f >= 150].sum()
        if low > 0.8 * rest:
            cut = max(10 ** (-9 / 20), math.sqrt(0.8 * rest / low))
            shelf = lambda fr: cut + (1 - cut) * np.clip(np.log2(np.maximum(fr, 1e-3) / 110.0), 0.0, 1.0)
            out = np.stack([c.shape(out[:, ch], shelf, wrap=True) for ch in range(2)], axis=1)
        if not stereo:
            out = out.mean(axis=1)
        out = c.limit(c.to_rms(out, rms_db), -1.5)
        scratch = os.environ.get("KM_AUDIO_SCRATCH")
        if scratch:
            with open(os.path.join(scratch, self.name + ".events.json"), "w") as fh:
                json.dump({"bpm": self.bpm, "beats": self.beats, "length": self.n / c.SR, "tonic": self.scale.tonic,
                           "cents": self.scale.cents, "events": self.events}, fh)
        return out
