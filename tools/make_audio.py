#!/usr/bin/env python3
"""Synthesises every sound in the game (music, ambience, effects) from scratch.

Nothing is sampled or downloaded: run `python3 tools/make_audio.py` to rebuild game/assets/audio.
Needs numpy and ffmpeg.
"""
import os, subprocess, sys, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "audio")
rng = np.random.default_rng(1403)  # the year the Ming court first recorded Melaka


def env_exp(n, decay):
    return np.exp(-np.arange(n) / (SR * decay))


def metal(freq, dur, bright=1.0, beat=1.8):
    """A struck bronze bar: inharmonic partials, each with its own decay, and a slow beating pair."""
    n = int(SR * dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for ratio, amp, dec in [(1.0, 1.0, 0.9), (2.76, 0.42 * bright, 0.35), (5.4, 0.2 * bright, 0.16), (8.93, 0.08 * bright, 0.08)]:
        out += amp * np.sin(2 * np.pi * freq * ratio * t) * env_exp(n, dec * dur)
    out += 0.5 * np.sin(2 * np.pi * (freq + beat) * t) * env_exp(n, 0.8 * dur)
    out[: int(SR * 0.004)] *= np.linspace(0, 1, int(SR * 0.004))
    return out / 2.2


def gong(freq, dur):
    n = int(SR * dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for ratio, amp, dec in [(1.0, 1.0, 0.5), (1.5, 0.35, 0.3), (2.02, 0.5, 0.35), (3.01, 0.2, 0.2)]:
        out += amp * np.sin(2 * np.pi * freq * ratio * t + 1.5 * np.sin(2 * np.pi * 3.1 * t) * ratio * 0.2) * env_exp(n, dec * dur)
    out[: int(SR * 0.02)] *= np.linspace(0, 1, int(SR * 0.02))
    return out / 2.0


def flute(freq, dur):
    n = int(SR * dur)
    t = np.arange(n) / SR
    vib = 1.0 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.4, 0, 1)
    ph = 2 * np.pi * np.cumsum(freq * vib) / SR
    tone = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    breath = np.convolve(rng.normal(0, 1, n), np.ones(24) / 24, "same") * 0.25
    a = np.clip(t / 0.09, 0, 1) * np.clip((dur - t) / 0.18, 0, 1)
    return (tone + breath) * a * 0.42


def drum(freq, dur, noise=0.3):
    n = int(SR * dur)
    t = np.arange(n) / SR
    f = freq * (1.0 + 0.9 * np.exp(-t * 28))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9 / dur * 0.35)
    slap = rng.normal(0, 1, n) * np.exp(-t * 60) * noise
    return (body + slap) * 0.8


def add(buf, snd, at, gain=1.0):
    i = int(at * SR)
    n = min(len(snd), len(buf) - i)
    if n > 0:
        buf[i : i + n] += snd[:n] * gain


def save(name, data, peak=0.89, ogg=False, rate=SR):
    data = data / max(1e-9, np.max(np.abs(data))) * peak
    pcm = (data * 32767).astype("<i2")
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, name + ".ogg")], check=True)
        os.remove(wav)


def loop_wrap(buf, length):
    """Fold whatever rings on past the loop point back onto the start, so the loop has no seam."""
    out = buf[:length].copy()
    tail = buf[length:]
    out[: len(tail)] += tail[:length]
    return out


def music():
    # a five-tone scale close to slendro, the tuning of the gamelan Melayu court ensembles
    base = 233.0
    steps = [0, 240, 480, 720, 960]
    def hz(deg, octave=0):
        return base * 2 ** ((steps[deg % 5] + 1200 * (deg // 5 + octave)) / 1200)
    beat = 60 / 74
    phrase = [
        [2, 3, 4, 2, 1, 2, 4, 3], [2, 3, 4, 5, 7, 5, 4, 2],
        [4, 5, 7, 5, 4, 3, 2, 1], [2, 4, 3, 2, 1, 0, 1, 2],
        [2, 3, 4, 2, 1, 2, 4, 3], [5, 7, 8, 7, 5, 4, 5, 7],
        [8, 7, 5, 4, 5, 4, 3, 2], [1, 2, 4, 3, 2, 1, 0, 2],
    ]
    beats = sum(len(p) for p in phrase)
    length = int(beats * beat * SR)
    buf = np.zeros(length + SR * 8)
    k = 0
    for bar, notes in enumerate(phrase):
        for j, deg in enumerate(notes):
            t = k * beat
            add(buf, metal(hz(deg), 2.2, 0.9), t, 0.5)                      # saron: the core melody
            if bar >= 2:                                                       # bonang: off-beat filigree
                add(buf, metal(hz(deg + 5), 0.9, 1.3, 3.0), t + beat * 0.5, 0.16)
                add(buf, metal(hz(notes[(j + 1) % 8] + 5), 0.9, 1.3, 3.0), t + beat * 0.75, 0.12)
            if j % 4 == 3:
                add(buf, metal(hz(deg - 5), 3.5, 0.5, 1.2), t, 0.38)           # kenong
            if j % 2 == 0 and bar >= 1:
                add(buf, drum(92, 0.35, 0.15), t, 0.2)                         # gendang, low hand
            if j % 2 == 1 and bar >= 1:
                add(buf, drum(180, 0.2, 0.5), t + beat * 0.5, 0.11)            # gendang, slap
            k += 1
        add(buf, gong(hz(notes[-1] % 5, -2), 7.5), (k - 1) * beat, 0.62 if bar % 2 == 1 else 0.3)
    # a bamboo flute answers over the second half
    melody = [(32, 7, 3), (35, 8, 1), (36, 10, 3), (39.5, 9, 0.5), (40, 8, 2), (42, 7, 2), (44, 5, 3), (48, 7, 2), (50, 8, 2), (52, 9, 1.5), (54, 7, 1.5), (56, 5, 2), (58, 4, 2), (60, 2, 3.5)]
    for start, deg, dur in melody:
        add(buf, flute(hz(deg, 1), dur * beat), start * beat, 0.3)
    save("music", loop_wrap(buf, length), 0.8, ogg=True)


def night():
    n = SR * 10
    buf = np.zeros(n + SR)
    t = np.arange(n + SR) / SR
    for f, rate, ph, g in [(4100, 15.5, 0.0, 0.5), (4650, 13.0, 0.3, 0.35), (3550, 17.0, 0.6, 0.3)]:
        gate = (np.sin(2 * np.pi * rate * t + ph) > 0.35).astype(float)
        swell = 0.5 + 0.5 * np.sin(2 * np.pi * 0.3 * t + ph * 9)
        buf += np.sin(2 * np.pi * f * t) * gate * swell * g * 0.2
    for at in [1.2, 4.7, 7.9]:  # a frog now and then
        d = int(SR * 0.22)
        tt = np.arange(d) / SR
        add(buf, np.sin(2 * np.pi * 240 * tt) * (np.sin(2 * np.pi * 38 * tt) > 0) * np.exp(-tt * 9), at, 0.2)
        add(buf, np.sin(2 * np.pi * 240 * tt) * (np.sin(2 * np.pi * 38 * tt) > 0) * np.exp(-tt * 9), at + 0.3, 0.16)
    buf += np.convolve(rng.normal(0, 1, len(buf)), np.ones(60) / 60, "same") * 0.12
    save("night", loop_wrap(buf, n), 0.5, ogg=True)


def rain():
    n = SR * 8
    x = rng.normal(0, 1, n + SR)
    hi = x - np.convolve(x, np.ones(6) / 6, "same")
    lo = np.convolve(x, np.ones(90) / 90, "same") * 2.5
    buf = hi * 0.5 + lo
    for at in rng.uniform(0, 8, 260):  # single drops on thatch
        d = int(SR * 0.03)
        tt = np.arange(d) / SR
        add(buf, np.sin(2 * np.pi * rng.uniform(900, 2600) * tt) * np.exp(-tt * 160), at, rng.uniform(0.2, 0.9))
    fade = np.linspace(0, 1, SR)
    out = buf[:n].copy()
    out[:SR] = out[:SR] * fade + buf[n : n + SR] * (1 - fade)
    save("rain", out, 0.6, ogg=True)


def day():
    n = SR * 14
    buf = np.zeros(n + SR)
    for at, f0, kind in [(0.8, 3200, 0), (1.5, 2500, 1), (4.2, 3600, 0), (6.0, 2100, 2), (8.3, 2900, 1), (10.1, 3400, 0), (12.2, 2300, 2)]:
        reps = [3, 2, 5][kind]
        for r in range(reps):
            d = int(SR * [0.09, 0.16, 0.06][kind])
            tt = np.arange(d) / SR
            sweep = f0 * (1 + [0.25, -0.2, 0.1][kind] * tt / tt[-1])
            add(buf, np.sin(2 * np.pi * np.cumsum(sweep) / SR) * np.sin(np.pi * tt / tt[-1]) ** 2, at + r * [0.13, 0.26, 0.085][kind], 0.25)
    wind = np.convolve(rng.normal(0, 1, len(buf)), np.ones(400) / 400, "same")
    buf += wind * (0.8 + 0.5 * np.sin(2 * np.pi * np.arange(len(buf)) / SR / 7.0)) * 1.2
    save("day", loop_wrap(buf, n), 0.35, ogg=True)


def effects():
    def mix(parts, dur):
        buf = np.zeros(int(SR * dur))
        for snd, at, g in parts:
            add(buf, snd, at, g)
        return buf
    save("tap", mix([(drum(520, 0.07, 0.6), 0, 1)], 0.09), 0.5)
    save("pop", mix([(metal(1245, 0.25, 0.6), 0, 1)], 0.26), 0.45)
    save("coin", mix([(metal(1568, 0.4, 1.4), 0, 1), (metal(2093, 0.5, 1.4), 0.07, 1)], 0.6), 0.6)
    save("build", mix([(drum(150, 0.16, 0.9), 0, 1), (drum(170, 0.16, 0.9), 0.14, 0.9), (drum(130, 0.25, 0.7), 0.28, 1), (metal(784, 0.7, 1.0), 0.3, 0.5)], 1.0), 0.75)
    save("good", mix([(metal(f, 0.9, 1.0), i * 0.09, 0.8) for i, f in enumerate([587, 698, 880, 1175])], 1.3), 0.6)
    save("warn", mix([(drum(110, 0.3, 0.3), 0, 1), (drum(82, 0.4, 0.3), 0.2, 1)], 0.7), 0.75)
    roll = [(drum(140 + 20 * (i % 2), 0.14, 0.6), 0.5 + i * 0.085, 0.35 + i * 0.05) for i in range(10)]
    save("alarm", mix([(gong(98, 2.6), 0, 1.0)] + roll, 2.7), 0.85)
    fan = [(metal(f, 1.6, 1.0), i * 0.14, 0.7) for i, f in enumerate([466, 587, 698, 932, 1175, 1397])]
    save("win", mix(fan + [(gong(116.5, 3.2), 0.84, 0.9)], 4.0), 0.8)
    save("chop", mix([(drum(260, 0.09, 1.2), 0, 1)], 0.12), 0.4)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    music(); night(); rain(); day(); effects()
    print("audio written to", os.path.normpath(OUT))
