"""Signal helpers shared by every sound: filters, noise, envelopes, levels, reverb and file writing.

Everything is plain numpy; filters are zero-phase and work in the frequency domain, which also lets a
noise bed be filtered "around the corner" so that a loop has no seam.
"""
import math, os, subprocess, tempfile, wave, zlib
import numpy as np

SR = 44100
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "game", "assets", "audio")
SEED = 1403  # the year the Ming court first recorded Melaka


def rng_for(name, salt=0):
    """Every sound owns a generator seeded from its name, so one sound can be rebuilt alone."""
    return np.random.default_rng([SEED, zlib.crc32(name.encode()), salt])


def secs(d):
    return int(round(SR * d))


def tt(d):
    return np.arange(secs(d)) / SR


def nice(n):
    """Next length the FFT handles quickly (2^a 3^b 5^c)."""
    while True:
        m = n
        for p in (2, 3, 5):
            while m % p == 0:
                m //= p
        if m == 1:
            return n
        n += 1


# ---------- filters ----------

def _butter(f, lo, hi, order):
    h = np.ones_like(f)
    if lo:
        h = h / np.sqrt(1.0 + (lo / np.maximum(f, 1e-6)) ** (2 * order))
    if hi:
        h = h / np.sqrt(1.0 + (f / hi) ** (2 * order))
    return h


def shape(x, fn, wrap=False):
    """Multiply the spectrum by fn(frequencies). wrap=True treats x as one turn of a loop."""
    n = len(x)
    m = n if wrap else nice(n + 2048)
    X = np.fft.rfft(x, m)
    f = np.fft.rfftfreq(m, 1.0 / SR)
    return np.fft.irfft(X * fn(f), m)[:n]


def bp(x, lo=None, hi=None, order=2, wrap=False):
    return shape(x, lambda f: _butter(f, lo, hi, order), wrap)


def bell(f, fc, q, gain):
    """A resonance: gain (linear, added to 1) at fc, width fc / q."""
    ff = np.maximum(f, 1e-6)
    return gain / (1.0 + (q * (ff / fc - fc / ff)) ** 2)


def formants(x, peaks, floor=0.0, wrap=False):
    """peaks: [(centre Hz, q, gain)]. The response is floor + the sum of the resonances."""
    return shape(x, lambda f: floor + sum(bell(f, fc, q, g) for fc, q, g in peaks), wrap)


# ---------- noise and slow random curves ----------

def unit(x):
    return x / max(1e-12, np.sqrt(np.mean(x * x)))


def band(n, rng, lo=None, hi=None, order=2, wrap=False):
    return unit(bp(rng.standard_normal(n), lo, hi, order, wrap))


def pink(n, rng, wrap=False):
    return unit(shape(rng.standard_normal(n), lambda f: 1.0 / np.sqrt(np.maximum(f, 20.0)), wrap))


def drift(n, rng, rate, lo=0.0, hi=1.0, wrap=True):
    """A smooth random curve between lo and hi that wanders at about `rate` Hz (periodic when wrap)."""
    x = unit(bp(rng.standard_normal(n), None, rate, 3, wrap))
    return lo + (hi - lo) * (0.5 + 0.5 * np.tanh(x * 0.9))


# ---------- envelopes and oscillators ----------

def expd(n, tau):
    return np.exp(-np.arange(n) / (SR * tau))


def ad(n, a, tau):
    """Linear attack over a seconds, then exponential decay."""
    e = expd(n, tau)
    k = max(1, min(n, secs(a)))
    e[:k] *= np.linspace(0.0, 1.0, k)
    return e


def edges(x, a=0.003, r=0.01):
    """Fade the ends so nothing clicks."""
    x = np.array(x, dtype=float)
    n = len(x)
    ka, kr = min(n, max(1, secs(a))), min(n, max(1, secs(r)))
    x[:ka] *= np.sin(np.linspace(0, np.pi / 2, ka)) ** 2
    x[n - kr:] *= np.cos(np.linspace(0, np.pi / 2, kr)) ** 2
    return x


def hump(n, a=0.5, p=1.0):
    """A rise-and-fall window; a is the position of the top (0..1)."""
    x = np.linspace(0, 1, n)
    y = np.where(x < a, x / max(a, 1e-6), (1 - x) / max(1 - a, 1e-6))
    return np.sin(np.clip(y, 0, 1) * np.pi / 2) ** (2 * p)


def osc(f, phase=0.0):
    """Sine whose frequency follows the array f."""
    return np.sin(phase + 2 * np.pi * np.cumsum(f) / SR)


def ramp(n, a, b, curve=1.0):
    x = np.linspace(0, 1, n) ** curve
    return a + (b - a) * x


def gliss(n, a, b):
    """Exponential glide from a to b Hz."""
    return a * (b / a) ** np.linspace(0, 1, n)


def modes(dur, partials, rng=None, attack=0.002):
    """Sum of decaying sines: partials = [(Hz, amplitude, decay seconds)]."""
    n = secs(dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f, a, tau in partials:
        if f >= SR * 0.47:
            continue
        ph = rng.uniform(0, 2 * np.pi) if rng is not None else 0.0
        out += a * np.sin(2 * np.pi * f * t + ph) * np.exp(-t / tau)
    k = max(1, secs(attack))
    out[:k] *= np.linspace(0, 1, k)
    k = n // 3                       # whatever still rings at the end of the buffer is let go smoothly
    if k > 1:
        out[-k:] *= 0.5 * (1 + np.cos(np.linspace(0, np.pi, k)))
    return out


def harmonics(f, amps, rng=None):
    """Harmonic tone following the frequency array f; amps[k] may be a number or an array."""
    ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros(len(f))
    top = SR * 0.45 / max(1e-6, float(np.max(f)))
    for k, a in enumerate(amps, 1):
        if k > top:
            break
        out += a * np.sin(k * ph + (rng.uniform(0, 2 * np.pi) if rng is not None else 0.0))
    return out


def vox(f0, amp, track, rng, breath=0.03, tilt=1.0, rough=0.0, nh=36):
    """A wordless voice: a harmonic source at f0 (array) coloured by moving formants.

    track: [(F Hz array or number, bandwidth Hz, gain)] - each formant is a Gaussian bump evaluated at
    every harmonic's momentary frequency, so vowels glide without any recursive filter.
    """
    n = len(f0)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    if rough:
        ph = ph + rough * np.cumsum(band(n, rng, 20, 90)) / SR * 40.0
    out = np.zeros(n)
    fmax = float(np.max(f0))
    for k in range(1, nh + 1):
        if k * fmax > SR * 0.45:
            break
        fk = k * f0
        g = np.zeros(n)
        for F, bw, a in track:
            g += a * np.exp(-0.5 * ((fk - F) / bw) ** 2)
        out += g / k ** tilt * np.sin(k * ph + rng.uniform(0, 2 * np.pi))
    if breath:
        nz = rng.standard_normal(n)
        out += breath * formants(nz, [(float(np.mean(F)), 4.0, a) for F, bw, a in track]) * 0.2
    return out * amp


def add(buf, snd, at, gain=1.0):
    i = int(round(at * SR))
    if i < 0:
        snd = snd[-i:]
        i = 0
    n = min(len(snd), len(buf) - i)
    if n > 0:
        buf[i:i + n] += snd[:n] * gain


def add_wrap(buf, snd, at, gain=1.0):
    """Add into a loop: whatever runs past the end comes back in at the start."""
    n = len(buf)
    i = int(round(at * SR)) % n
    k = 0
    while k < len(snd):
        m = min(len(snd) - k, n - i)
        buf[i:i + m] += snd[k:k + m] * gain
        k += m
        i = 0


def fold(buf, length):
    """Fold whatever rings on past the loop point back onto the start, so the loop has no seam."""
    out = np.array(buf[:length], dtype=float)
    tail = buf[length:]
    while len(tail):
        m = min(len(tail), length)
        out[:m] += tail[:m]
        tail = tail[m:]
    return out


def stretch(x, ratio):
    """Play x faster (ratio > 1) or slower by plain interpolation; ratio may be an array (a pitch bend)."""
    if np.isscalar(ratio):
        pos = np.arange(int(len(x) / ratio)) * ratio
    else:
        pos = np.cumsum(ratio) - ratio[0]
        pos = pos[pos < len(x) - 1]
    return np.interp(pos, np.arange(len(x)), x)


# ---------- levels ----------

def db(x):
    return 20.0 * math.log10(max(1e-12, x))


def rms(x):
    return float(np.sqrt(np.mean(np.square(x)))) if len(x) else 0.0


def active_rms(x, win=0.02, span_db=20.0):
    """RMS over the part that is actually sounding (frames within span_db of the loudest frame)."""
    x = np.asarray(x, dtype=float)
    if x.ndim == 2:
        x = x.mean(axis=1)
    k = max(8, secs(win))
    m = len(x) // k
    if m < 2:
        return rms(x)
    p = np.mean(x[:m * k].reshape(m, k) ** 2, axis=1)
    keep = p >= p.max() * 10 ** (-span_db / 10)
    return float(np.sqrt(p[keep].mean()))


def soft_clip(x, lim, knee=0.6):
    k = lim * knee
    a = np.abs(x)
    over = a > k
    y = np.array(x, dtype=float)
    y[over] = np.sign(x[over]) * (k + (lim - k) * np.tanh((a[over] - k) / (lim - k)))
    return y


def level(x, rms_db=-14.0, peak_db=-1.0, max_clip_db=5.0):
    """Bring a one-shot to a target loudness while it sounds, rounding off peaks rather than clipping."""
    x = np.asarray(x, dtype=float)
    x = x - np.mean(x)
    lim = 10 ** (peak_db / 20)
    pk = float(np.max(np.abs(x))) or 1.0
    g = 10 ** (rms_db / 20) / max(1e-9, active_rms(x))
    g = min(g, lim / pk * 10 ** (max_clip_db / 20))
    y = x * g
    if np.max(np.abs(y)) > lim * 0.6:
        y = soft_clip(y, lim)
    return y


def limit(x, peak_db=-1.5, block=256):
    """Transparent peak limiter for long material (works on mono or [n, 2])."""
    lim = 10 ** (peak_db / 20)
    a = np.abs(x) if x.ndim == 1 else np.abs(x).max(axis=1)
    n = len(a)
    m = int(math.ceil(n / block))
    pad = np.zeros(m * block)
    pad[:n] = a
    pk = pad.reshape(m, block).max(axis=1)
    g = np.minimum(1.0, lim / np.maximum(pk, 1e-9))
    # look both ways so the gain is already down when the peak arrives, then smooth
    for _ in range(3):
        g = np.minimum(g, np.minimum(np.roll(g, 1), np.roll(g, -1)))
    ker = np.hanning(9)
    ker /= ker.sum()
    gs = np.minimum(g, np.convolve(np.pad(g, 4, mode="wrap"), ker, "valid"))
    gain = np.interp(np.arange(n), (np.arange(m) + 0.5) * block, gs, period=m * block)
    y = x * (gain if x.ndim == 1 else gain[:, None])
    return np.clip(y, -lim * 1.02, lim * 1.02)


def to_rms(x, rms_db):
    r = rms(x if x.ndim == 1 else x.mean(axis=1))
    return x * (10 ** (rms_db / 20) / max(r, 1e-9))


# ---------- reverb: a feedback delay network, rendered once to an impulse response ----------

_IR = {}


def fdn_ir(rt60=1.5, dur=None, damp=0.32, seed=5, bright=6500.0):
    """Eight delay lines fed back through a Hadamard matrix; returns a stereo impulse response [n, 2]."""
    key = (rt60, dur, damp, seed, bright)
    if key in _IR:
        return _IR[key]
    dur = dur or rt60 * 1.25
    n = secs(dur)
    rng = np.random.default_rng([SEED, 77, seed])
    d = np.array([1031, 1327, 1523, 1801, 2053, 2311, 2579, 2903]) + rng.integers(-40, 40, 8)
    H = np.array([[1]])
    for _ in range(3):
        H = np.block([[H, H], [H, -H]])
    H = H / math.sqrt(8)
    g = 10 ** (-3.0 * d / (rt60 * SR))
    dm = int(d.max()) + 2
    w = np.zeros((8, n + dm))
    x = np.zeros(n)
    x[0] = 1.0
    b = rng.choice([-1.0, 1.0], 8)
    cl, cr = rng.choice([-1.0, 1.0], 8), rng.choice([-1.0, 1.0], 8)
    out = np.zeros((n, 2))
    blk = int(d.min()) - 2
    for n0 in range(0, n, blk):
        n1 = min(n, n0 + blk)
        o = np.stack([w[i, dm + n0 - d[i]:dm + n1 - d[i]] for i in range(8)])
        o1 = np.stack([w[i, dm + n0 - d[i] - 1:dm + n1 - d[i] - 1] for i in range(8)])
        f = g[:, None] * ((1 - damp) * o + damp * o1)
        w[:, dm + n0:dm + n1] = H @ f + b[:, None] * x[n0:n1]
        out[n0:n1, 0] = cl @ o
        out[n0:n1, 1] = cr @ o
    # smear the first discrete echoes and keep the tail out of the mud
    k = secs(0.006)
    sm = rng.standard_normal(k) * np.exp(-np.arange(k) / (k / 3))
    for c in range(2):
        y = np.convolve(out[:, c], sm)[:n]
        out[:, c] = bp(y, 180.0, bright, 1)
    out /= np.sqrt(np.sum(out ** 2) / 2)
    _IR[key] = out
    return out


def convolve(x, h):
    m = nice(len(x) + len(h))
    return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:len(x) + len(h) - 1]


def reverb(x, rt60=1.5, **kw):
    """Mono in, stereo wet out [n + tail, 2]."""
    ir = fdn_ir(rt60, **kw)
    return np.stack([convolve(x, ir[:, 0]), convolve(x, ir[:, 1])], axis=1)


def room(x, rt60=0.5, wet=0.15, seed=9):
    """A little air round a one-shot (mono in, mono out, same length plus tail)."""
    ir = fdn_ir(rt60, seed=seed)[:, 0]
    y = convolve(x, ir) * wet
    y[:len(x)] += x
    return y


# ---------- files ----------

def resample(x, rate):
    """Band-limited change of sample rate (from SR) by cropping the spectrum."""
    if rate == SR:
        return x
    g = math.gcd(SR, rate)
    q = SR // g
    n = int(math.ceil(len(x) / q)) * q
    m = n // q * (rate // g)
    if x.ndim == 2:
        return np.stack([resample(x[:, c], rate) for c in range(x.shape[1])], axis=1)
    X = np.fft.rfft(x, n)[: m // 2 + 1].copy()
    edge = max(1, len(X) // 40)
    X[-edge:] *= np.cos(np.linspace(0, np.pi / 2, edge)) ** 2
    return np.fft.irfft(X, m) * (m / n)


def _pcm(x):
    return (np.clip(x, -1.0, 1.0) * 32767.0).round().astype("<i2")


def write_wav(path, x, rate):
    with wave.open(path, "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else x.shape[1])
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(_pcm(x).tobytes())


def save_wav(name, x, rate=22050, at_rate=False):
    """at_rate: x is already at `rate` (so the level set after resampling is the level written)."""
    y = np.asarray(x, dtype=float) if at_rate else resample(np.asarray(x, dtype=float), rate)
    path = os.path.join(OUT, name + ".wav")
    write_wav(path, y, rate)
    return path


def _decoded_peak(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return float(np.max(np.abs(np.frombuffer(raw, dtype="<f4")))) if raw else 0.0


def save_ogg(name, x, q=2.0, rate=SR, loop=False, at_rate=False, ceiling=0.93):
    """Vorbis through ffmpeg, bit-exact so that a rebuild gives the same bytes.

    A lossy codec can overshoot the peaks it was given, so the result is decoded and, if it comes back
    above `ceiling`, encoded again a little quieter."""
    y = np.asarray(x, dtype=float)
    if rate != SR and not at_rate:
        n = len(y)
        y = resample(y, rate)
        if loop:   # keep a loop exactly one turn long
            y = y[: int(round(n * rate / SR))]
    path = os.path.join(OUT, name + ".ogg")
    fd, tmp = tempfile.mkstemp(suffix=".wav")
    os.close(fd)
    try:
        for _ in range(6):
            write_wav(tmp, y, rate)
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-map_metadata", "-1", "-fflags", "+bitexact",
                            "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
            pk = _decoded_peak(path)
            if pk <= ceiling:
                break
            y = y * (ceiling / pk * 0.95)
    finally:
        os.remove(tmp)
    return path
