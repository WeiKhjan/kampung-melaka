#!/usr/bin/env python3
"""Checks for the generated audio, for when nobody can listen.

    python3 tools/audio/check.py levels [names...]       peak / RMS / DC / length / size / loop seam, as a table
    python3 tools/audio/check.py spec OUTDIR names...    spectrogram PNGs (log frequency, 40 Hz - 16 kHz, 80 dB)
    python3 tools/audio/check.py seam OUTDIR names...    spectrogram of the last + first second of a loop
    python3 tools/audio/check.py sheet OUTDIR TAG names...   many small spectrograms on one sheet
    python3 tools/audio/check.py tune                    the sampan melody on paper, and against the rowing song
    python3 tools/audio/check.py roll OUTDIR names...    piano roll + melody statistics from <name>.events.json
                                                         (written when KM_AUDIO_SCRATCH=OUTDIR is set during a build)
"""
import json, math, os, subprocess, sys, wave

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import numpy as np
from audio import core as c


def load(path):
    """-> (mono samples, rate)"""
    if path.endswith(".wav"):
        with wave.open(path) as w:
            x = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(float) / 32768.0
            if w.getnchannels() == 2:
                x = x.reshape(-1, 2).mean(axis=1)
            return x, w.getframerate()
    rate, ch = (int(v) for v in subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=sample_rate,channels", "-of", "csv=p=0", path], capture_output=True, text=True).stdout.strip().split(","))
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"], capture_output=True).stdout
    x = np.frombuffer(raw, dtype="<f4").astype(float)
    return (x.reshape(-1, ch).mean(axis=1) if ch > 1 else x), rate      # the mean of the sides (ffmpeg's own mono mix adds them)


def find(name):
    for ext in (".ogg", ".wav"):
        p = os.path.join(c.OUT, name + ext)
        if os.path.exists(p):
            return p
    raise SystemExit("no file for " + name)


def seam_score(x, rate):
    """Is the loop point audible? Join the last and first second and compare the frames that straddle the join
    with their neighbours: (a) broadband click: energy in the top third of the band at the join against the
    loudest ordinary frame in that band, in dB - a click is a spike well above 0; (b) the sample step at the
    join against the 99.5th percentile of sample steps round it. A note that starts exactly on the bar line
    raises both a little, which is music, not a fault."""
    k = rate
    y = np.concatenate([x[-k:], x[:k]])
    win, hop = 256, 64
    frames = np.lib.stride_tricks.sliding_window_view(y, win)[::hop] * np.hanning(win)
    S = np.abs(np.fft.rfft(frames, axis=1)) ** 2
    hf = S[:, int(S.shape[1] * 0.66):].sum(axis=1) + 1e-14
    mid = (k - win // 2) // hop
    at = hf[mid - 2: mid + 3].max()
    rest = np.concatenate([hf[: mid - 3], hf[mid + 4:]])
    step = abs(x[0] - x[-1]) / (np.percentile(np.abs(np.diff(y)), 99.5) + 1e-9)
    return 10 * np.log10(at / np.percentile(rest, 99)), step


def levels(names):
    files = sorted(f for f in os.listdir(c.OUT) if f.endswith((".ogg", ".wav")))
    if names:
        files = [f for f in files if any(f.startswith(n) for n in names)]
    total = 0
    print("%-26s %7s %7s %7s %7s %7s %8s  %s" % ("file", "sec", "KB", "peak", "rms", "active", "dc", "loop seam (hf click dB, step)"))
    for f in files:
        p = os.path.join(c.OUT, f)
        x, rate = load(p)
        size = os.path.getsize(p)
        total += size
        loop = f.startswith(("music_", "fest_", "amb_"))
        seam = "%+5.1f dB %.2f" % seam_score(x, rate) if loop else ""
        flag = " CLIP" if np.max(np.abs(x)) > 0.999 else ""
        print("%-26s %7.2f %7.1f %7.1f %7.1f %7.1f %8.4f  %s%s" % (f, len(x) / rate, size / 1024, c.db(np.max(np.abs(x))), c.db(c.rms(x)), c.db(c.active_rms(x)), float(np.mean(x)), seam, flag))
    print("total: %d files, %.2f MB" % (len(files), total / 1048576))


PALETTE = np.array([[0, 0, 4], [40, 11, 84], [101, 21, 110], [159, 42, 99], [212, 72, 66], [245, 125, 21], [250, 193, 39], [252, 255, 164]], dtype=float)


def colour(v):
    """v in 0..1 -> RGB (an inferno-like ramp)."""
    v = np.clip(v, 0, 1) * (len(PALETTE) - 1)
    i = np.minimum(v.astype(int), len(PALETTE) - 2)
    f = (v - i)[..., None]
    return (PALETTE[i] * (1 - f) + PALETTE[i + 1] * f).astype(np.uint8)


def spectrogram(x, rate, path, title="", width=1400, height=420, fmin=40.0, fmax=16000.0):
    from PIL import Image, ImageDraw
    win = 2048 if len(x) > 4096 else 512
    hop = max(16, int(math.ceil(max(1, len(x) - win) / width)))
    if len(x) < win + hop:
        x = np.concatenate([x, np.zeros(win + hop - len(x))])
    frames = np.lib.stride_tricks.sliding_window_view(x, win)[::hop] * np.hanning(win)
    S = 20 * np.log10(np.abs(np.fft.rfft(frames, axis=1)) / (win / 4) + 1e-9)
    freqs = np.fft.rfftfreq(win, 1.0 / rate)
    fmax = min(fmax, rate / 2)
    rows = np.exp(np.linspace(np.log(fmax), np.log(fmin), height))
    idx = np.clip(np.searchsorted(freqs, rows), 1, len(freqs) - 1)
    img = colour((S[:, idx].T + 80.0) / 80.0)
    im = Image.fromarray(img).resize((max(200, min(width, img.shape[1] * (2 if img.shape[1] < 600 else 1))), height))
    d = ImageDraw.Draw(im)
    for f in (100, 200, 500, 1000, 2000, 5000, 10000):
        if fmin < f < fmax:
            y = int(height * (math.log(fmax / f) / math.log(fmax / fmin)))
            d.line([(0, y), (6, y)], fill=(255, 255, 255))
            d.text((8, y - 6), "%g" % f, fill=(255, 255, 255))
    dur = len(x) / rate
    tick = 10.0 if dur > 40 else 1.0 if dur > 4 else 0.1
    t = 0.0
    while t < dur:
        px = int(t / dur * im.width)
        d.line([(px, height - 6), (px, height)], fill=(255, 255, 255))
        t += tick
    d.text((60, 4), "%s  %.2f s, tick %.1f s" % (title, dur, tick), fill=(255, 255, 255))
    im.save(path)


def roll(outdir, name):
    from PIL import Image, ImageDraw
    data = json.load(open(os.path.join(outdir, name + ".events.json")))
    ev = [e for e in data["events"] if e[3]]
    L = data["length"]
    beat = 60.0 / data["bpm"]
    parts = sorted({e[0] for e in ev}, key=lambda p: -np.median([e[3] for e in ev if e[0] == p]))
    lo = min(e[3] for e in ev)
    hi = max(e[3] for e in ev)
    semis = int(12 * math.log2(hi / lo)) + 3
    W, rowh = 1500, max(4, min(9, 620 // semis))
    H = semis * rowh + 30 + 14 * len(parts)
    im = Image.new("RGB", (W, H), (18, 18, 22))
    d = ImageDraw.Draw(im)
    b = 0
    while b * beat < L:
        x = int(b * beat / L * W)
        d.line([(x, 0), (x, semis * rowh)], fill=(70, 70, 80) if b % 16 == 0 else (38, 38, 46) if b % 4 == 0 else (26, 26, 31))
        b += 1
    cols = [(240, 200, 80), (110, 200, 250), (250, 120, 120), (140, 230, 140), (220, 150, 250), (250, 170, 90), (120, 160, 250), (200, 200, 200), (90, 220, 200), (250, 130, 200)]
    for e in ev:
        y = (semis - 1 - 12 * math.log2(e[3] / lo)) * rowh
        col = cols[parts.index(e[0]) % len(cols)]
        x0 = (e[1] % L) / L * W
        d.rectangle([x0, y, max(x0 + 2, x0 + min(e[2], 4.0) / L * W - 1), y + rowh - 2], fill=col)
    for i, p in enumerate(parts):
        d.text((6, semis * rowh + 22 + 14 * i - 14), "%s: %d notes, %.0f-%.0f Hz" % (p, sum(1 for e in ev if e[0] == p), min(e[3] for e in ev if e[0] == p), max(e[3] for e in ev if e[0] == p)), fill=cols[i % len(cols)])
    im.save(os.path.join(outdir, name + ".roll.png"))
    # melody statistics for the sung / leading parts
    cents = sorted(float(v) for v in data["cents"].values())
    print("== %s: %.1f s, %g bpm, %d beats, %d pitched events" % (name, L, data["bpm"], data["beats"], len(ev)))
    for p in parts:
        notes = sorted((e for e in ev if e[0] == p), key=lambda e: e[1])
        if len(notes) < 6:
            continue
        off = []
        for e in notes:
            cc = (1200 * math.log2(e[3] / data["tonic"])) % 1200
            off.append(min(min(abs(cc - s), 1200 - abs(cc - s)) for s in cents))
        steps = [round(12 * math.log2(notes[i + 1][3] / notes[i][3])) for i in range(len(notes) - 1)]
        sounding = sum(min(e[2], (notes[i + 1][1] - e[1]) if i + 1 < len(notes) else e[2]) for i, e in enumerate(notes))
        small = sum(1 for s in steps if abs(s) <= 4) / max(1, len(steps))
        span = 12 * math.log2(max(e[3] for e in notes) / min(e[3] for e in notes))
        print("  %-14s %4d notes  in scale: %s (worst %.0f cents)  range %4.1f semitones  steps<=maj3rd %3.0f%%  biggest leap %2d  sounding %3.0f%% of loop" % (
            p, len(notes), "yes" if max(off) < 1.0 else "NO", max(off), span, 100 * small, max(abs(s) for s in steps) if steps else 0, 100 * sounding / L))


SEMI = {1: 0, 2: 2, 3: 4, 4: 5, 5: 7, 6: 9, 7: 11}
# The opening of the rowing song the owner mentioned, as I remember it (several readings, since memory is
# not a score): used only to make sure the original melody in music_sampan does NOT follow it.
ROWING_SONG = {
    "opening, reading 1": "3 5 6 3 2 1 2 3",
    "opening, reading 2": "3 5 6 3 1 2 3 2 1 2 3",
    "opening, reading 3": "3 5 6 3 1 2 3 3 2 1 2 3",
    "second line": "1 6, 1 2 3 5 3 2 1 2",
}


def _semis(cipher):
    from audio import score
    return [(pos, ln, SEMI[d] + 12 * o) for pos, ln, d, o, m in score.parse(cipher)[0] if d in SEMI]


def _shared(a, b):
    best, where = 0, 0
    for i in range(len(a)):
        for j in range(len(b)):
            k = 0
            while i + k < len(a) and j + k < len(b) and a[i + k] == b[j + k]:
                k += 1
            if k > best:
                best, where = k, j
    return best, b[where: where + best]


def tune():
    """On-paper checks of the sampan melody: singable? and does any stretch follow the rowing song?"""
    from audio import music
    for name in ("SAMPAN_A", "SAMPAN_B"):
        cipher = getattr(music, name)
        ns = _semis(cipher)
        iv = [ns[i + 1][2] - ns[i][2] for i in range(len(ns) - 1)]
        bars = [b.strip() for b in cipher.split("|")]
        print("%s  (%d bars of 4/4, unit = quaver; 1 = G)" % (name, len(bars)))
        for i in range(0, len(bars), 4):
            print("    " + " | ".join(bars[i:i + 4]))
        span = max(n[2] for n in ns) - min(n[2] for n in ns)
        print("  %d notes, range %d semitones (a tenth or less is comfortable to sing: %s)" % (len(ns), span, "yes" if span <= 16 else "wide"))
        print("  moves: %d%% by step, %d%% by third, %d%% wider; widest %d semitones" % (
            100 * sum(abs(x) <= 2 for x in iv) / len(iv), 100 * sum(2 < abs(x) <= 4 for x in iv) / len(iv),
            100 * sum(abs(x) > 4 for x in iv) / len(iv), max(abs(x) for x in iv)))
        ends = [b.replace("-", "").replace(".", "").split()[0] for b in (bars[3], bars[7])]
        print("  phrase ends: bar 4 on degree %s (open), bar 8 on degree %s (home)" % (ends[0], ends[1]))
        print("  pentatonic (1 2 3 5 6) only: %s" % ("yes" if all(n[2] % 12 in (0, 2, 4, 7, 9) for n in ns) else "no"))
        print("  intervals: " + " ".join("%+d" % x for x in iv))
        for label, ref in ROWING_SONG.items():
            r = _semis(ref)
            riv = [r[i + 1][2] - r[i][2] for i in range(len(r) - 1)]
            k, run = _shared(iv, riv)
            print("  against the rowing song, %-20s longest run of matching intervals: %d of %d  %s" % (label + ":", k, len(riv), " ".join("%+d" % x for x in run)))
        print("  opening cell 3-5-6 (+3 +2) at the head of a phrase: %s" % ("PRESENT" if any(iv[i:i + 2] == [3, 2] and ns[i][0] % 32 == 0 for i in range(len(iv))) else "absent"))


def sheet(outdir, tag, names, cols=6, tw=232, th=150):
    """Contact sheet of small spectrograms, to look over many sounds at once."""
    from PIL import Image, ImageDraw
    rows = (len(names) + cols - 1) // cols
    out = Image.new("RGB", (cols * tw, rows * th), (0, 0, 0))
    d = ImageDraw.Draw(out)
    for k, name in enumerate(names):
        x, rate = load(find(name))
        tmp = os.path.join(outdir, "_thumb.png")
        spectrogram(x, rate, tmp, "", tw - 4, th - 4)
        im = Image.open(tmp).resize((tw - 4, th - 4))
        ox, oy = (k % cols) * tw, (k // cols) * th
        out.paste(im, (ox, oy))
        d.rectangle([ox, oy, ox + tw - 5, oy + 11], fill=(0, 0, 0))
        d.text((ox + 2, oy), "%s %.2fs" % (name, len(x) / rate), fill=(255, 255, 255))
    os.remove(os.path.join(outdir, "_thumb.png"))
    out.save(os.path.join(outdir, "sheet_%s.png" % tag))


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "levels"
    if cmd == "tune":
        tune()
        return
    if cmd == "sheet":
        os.makedirs(sys.argv[2], exist_ok=True)
        sheet(sys.argv[2], sys.argv[3], sys.argv[4:])
        return
    if cmd == "levels":
        levels(sys.argv[2:])
        return
    outdir = sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    for name in sys.argv[3:]:
        if cmd == "roll":
            roll(outdir, name)
            continue
        x, rate = load(find(name))
        if cmd == "seam":
            x = np.concatenate([x[-rate:], x[:rate]])
            spectrogram(x, rate, os.path.join(outdir, name + ".seam.png"), name + " seam (join at the middle)", 1000)
        else:
            spectrogram(x, rate, os.path.join(outdir, name + ".png"), name)


if __name__ == "__main__":
    main()
