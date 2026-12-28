"""Post chain: speed, pitch and throat size, clean-up, phone / radio / whisper / room, loudness and peak."""
import subprocess
import numpy as np
from scipy import signal
from . import audio as A

SR = 44100


# ---------------------------------------------------------------- filters
def sos(x, kind, f, sr=SR, order=2, q=None):
    return signal.sosfilt(signal.butter(order, f, kind, fs=sr, output="sos"), x)


def peak_eq(x, f0, gain_db, q=1.0, sr=SR):
    if abs(gain_db) < 0.05:
        return x
    a = 10 ** (gain_db / 40)
    w = 2 * np.pi * f0 / sr
    al = np.sin(w) / (2 * q)
    b = np.array([1 + al * a, -2 * np.cos(w), 1 - al * a])
    c = np.array([1 + al / a, -2 * np.cos(w), 1 - al / a])
    return signal.lfilter(b / c[0], c / c[0], x)


def shelf(x, f0, gain_db, high=True, sr=SR, s=0.8):
    if abs(gain_db) < 0.05:
        return x
    a = 10 ** (gain_db / 40)
    w = 2 * np.pi * f0 / sr
    al = np.sin(w) / 2 * np.sqrt((a + 1 / a) * (1 / s - 1) + 2)
    c = np.cos(w)
    r = 2 * np.sqrt(a) * al
    k = 1 if high else -1
    b0 = a * ((a + 1) + k * (a - 1) * c + r)
    b1 = -2 * k * a * ((a - 1) + k * (a + 1) * c)
    b2 = a * ((a + 1) + k * (a - 1) * c - r)
    a0 = (a + 1) - k * (a - 1) * c + r
    a1 = 2 * k * ((a - 1) - k * (a + 1) * c)
    a2 = (a + 1) - k * (a - 1) * c - r
    return signal.lfilter(np.array([b0, b1, b2]) / a0, np.array([1, a1 / a0, a2 / a0]), x)


def _follow(level_db, sr, att, rel):
    """One pole attack / release follower on a dB curve taken every 32 samples."""
    ka, kr = np.exp(-32 / (sr * att)), np.exp(-32 / (sr * rel))
    out = np.empty_like(level_db)
    g = level_db[0]
    for i, v in enumerate(level_db):
        k = ka if v > g else kr
        g = v + (g - v) * k
        out[i] = g
    return out


def compress(x, sr=SR, thr=-24.0, ratio=2.0, att=0.006, rel=0.12, makeup=0.0, knee=6.0):
    n = len(x)
    if n < 64:
        return x
    m = int(np.ceil(n / 32))
    y = np.abs(np.pad(x, (0, m * 32 - n))).reshape(m, 32).max(axis=1)
    lv = _follow(20 * np.log10(y + 1e-7), sr, att, rel)
    over = lv - thr
    red = np.where(over <= -knee / 2, 0.0, np.where(over >= knee / 2, over, (over + knee / 2) ** 2 / (2 * knee)))
    g = -red * (1 - 1 / ratio) + makeup
    gi = np.interp(np.arange(n), np.arange(m) * 32 + 16, g)
    return x * 10 ** (gi / 20)


def limit(x, ceil_db=-1.7, sr=SR, look=0.004, rel=0.06):
    """Look-ahead limiter on the 4x oversampled peak, so the true peak stays under the ceiling."""
    import soxr
    up = np.abs(soxr.resample(x.astype(np.float32), sr, sr * 4, quality="HQ"))
    n = len(x)
    up = np.pad(up, (0, max(0, 4 * n - len(up))))[: 4 * n].reshape(n, 4).max(axis=1)
    pk = np.maximum(up, np.abs(x))
    c = 10 ** (ceil_db / 20)
    need = np.minimum(1.0, c / np.maximum(pk, 1e-9))
    if need.min() >= 1.0:
        return x
    L = max(1, int(look * sr))
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    g = minimum_filter1d(need, 2 * L + 1)
    # smooth release, then smooth attack inside the look-ahead window
    k = np.exp(-1 / (sr * rel))
    r = np.empty(n)
    s = 1.0
    for i in range(n):
        s = g[i] if g[i] < s else g[i] + (s - g[i]) * k
        r[i] = s
    r = uniform_filter1d(r, L)
    r = np.minimum(r, minimum_filter1d(need, 3))
    return x * r


def loudness(x, target=-18.0, ceil_db=-1.7, sr=SR):
    """Equal loudness with a safe true peak. A few rounds, because the limiter lowers the loudness a little."""
    y = x
    for _ in range(5):
        L = A.lufs(y, sr)
        if L < -90:
            return y
        y = limit(y * 10 ** ((target - L) / 20), ceil_db, sr)
        if abs(A.lufs(y, sr) - target) < 0.15:
            break
    tp = A.true_peak_db(y, sr)
    if tp > ceil_db + 0.15:
        y = y * 10 ** ((ceil_db - tp) / 20)
    return y


# ---------------------------------------------------------------- speed, pitch, throat
def rubber(x, sr, tempo=1.0, pitch=1.0, formant_keep=True):
    """Rubber Band through ffmpeg: tempo and pitch apart from each other."""
    if abs(tempo - 1) < 1e-3 and abs(pitch - 1) < 1e-3:
        return x
    f = f"rubberband=tempo={tempo:.5f}:pitch={pitch:.5f}:transients=smooth:detector=compound:phase=laminar:window=standard:" \
        f"smoothing=off:formant={'preserved' if formant_keep else 'shifted'}:pitchq=quality:channels=together"
    p = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(sr), "-ac", "1", "-i", "-", "-af", f, "-f", "f32le",
                        "-ar", str(sr), "-ac", "1", "-"], input=x.astype(np.float32).tobytes(), capture_output=True, check=True)
    return np.frombuffer(p.stdout, np.float32).copy()


def body(x, sr, speed=1.0, pitch_st=0.0, throat=1.0):
    """speed: 1.05 = 5 % faster. pitch_st: semitones. throat: 0.95 = a 5 % bigger person (lower formants), 1.05 = smaller.

    The throat size is changed like a tape machine (all resonances move together, the natural way a bigger body sounds),
    then tempo and pitch are put back with Rubber Band.
    """
    y = x
    if abs(throat - 1) > 1e-3:
        y = A.resample(y, int(round(sr * throat)), sr)            # played slower: longer, pitch and formants lower
        y = rubber(y, sr, tempo=1.0 / throat * speed, pitch=2 ** (pitch_st / 12) / throat, formant_keep=True)
    else:
        y = rubber(y, sr, tempo=speed, pitch=2 ** (pitch_st / 12), formant_keep=True)
    return y


# ---------------------------------------------------------------- rooms and devices
_IR = {}


def room_ir(rt=0.38, size=0.012, bright=5200.0, seed=7, sr=SR):
    k = (rt, size, bright, seed)
    if k in _IR:
        return _IR[k]
    r = np.random.default_rng(seed)
    n = int(sr * rt * 1.2)
    t = np.arange(n) / sr
    tail = r.standard_normal(n) * 10 ** (-3 * t / rt)
    tail[: int(size * 2.2 * sr)] = 0
    tail = sos(sos(tail, "lowpass", bright, order=1), "highpass", 160, order=1)
    tail /= np.sqrt(np.sum(tail ** 2)) + 1e-9
    ir = np.zeros(n)
    for i in range(9):                                        # early reflections
        d = int((size * (1 + i * 0.62) + r.uniform(0, 0.003)) * sr)
        ir[d] += r.choice([-1, 1]) * 0.42 * 0.8 ** i
    ir = sos(ir, "lowpass", bright * 1.2, order=1)
    _IR[k] = (ir, tail)
    return _IR[k]


def room(x, wet_db=-15.0, rt=0.38, size=0.012, bright=5200.0, sr=SR, tail_s=0.45):
    e, t = room_ir(rt, size, bright, sr=sr)
    y = np.pad(x, (0, int(min(tail_s, rt * 1.1) * sr)))
    w = signal.fftconvolve(y, e)[: len(y)] * 0.8 + signal.fftconvolve(y, t)[: len(y)] * 0.55
    return y + w * 10 ** (wet_db / 20) * 2.0


def drive(x, amount):
    """Soft saturation at 2x rate."""
    import soxr
    if amount <= 0:
        return x
    m = np.max(np.abs(x)) + 1e-9
    y = soxr.resample((x / m).astype(np.float32), SR, SR * 2, quality="HQ")
    g = 1 + amount * 6
    y = np.tanh(y * g + 0.08 * amount) - np.tanh(0.08 * amount)
    y = soxr.resample(y.astype(np.float32), SR * 2, SR, quality="HQ")[: len(x)]
    y = np.pad(y, (0, len(x) - len(y)))
    return y * m / (np.max(np.abs(y)) + 1e-9)


def hiss(n, lo, hi, seed=3):
    r = np.random.default_rng(seed)
    return sos(sos(r.standard_normal(n), "highpass", lo, order=2), "lowpass", hi, order=2)


def clean(x, sr=SR, low=75.0):
    """Every line: no rumble, a little evening out."""
    x = sos(x, "highpass", low, order=2)
    return x


def fx_dry(x, warm=0.0, air=0.0, **k):
    y = compress(clean(x), thr=-26, ratio=1.8, att=0.008, rel=0.14)
    y = shelf(y, 190, warm, high=False)
    return shelf(y, 7000, air, high=True)


def fx_whisper(x, **k):
    y = clean(x, low=95)
    y = compress(y, thr=-34, ratio=3.0, att=0.003, rel=0.09)
    return peak_eq(shelf(y, 6000, 1.5), 230, -1.5)


def fx_phone(x, **k):
    """The other end of a mobile call: narrow band, squeezed, a little grit."""
    y = compress(clean(x), thr=-30, ratio=3.5, att=0.003, rel=0.08)
    y = sos(sos(y, "highpass", 330, order=4), "lowpass", 3350, order=6)
    y = peak_eq(peak_eq(y, 1150, 3.0, 0.9), 2400, 2.5, 1.2)
    y = drive(y, 0.22)
    y = A.resample(A.resample(y.astype(np.float32), SR, 8000), 8000, SR)
    y = np.pad(y, (0, max(0, len(x) - len(y))))[: len(x)]
    y = sos(y, "highpass", 300, order=2)
    return y


def fx_radio(x, **k):
    """Hand radio / earpiece: narrower, harder, a thin bed of air under the words."""
    y = compress(clean(x), thr=-34, ratio=6.0, att=0.002, rel=0.06)
    y = sos(sos(y, "highpass", 420, order=4), "lowpass", 2900, order=6)
    y = peak_eq(y, 1500, 5.0, 0.8)
    y = drive(y, 0.5)
    y = sos(sos(y, "highpass", 380, order=2), "lowpass", 3100, order=4)
    m = np.sqrt(np.mean(y ** 2)) + 1e-9
    return y + hiss(len(y), 700, 3000) * m * 10 ** (-34 / 20)


def fx_room(x, **k):
    return room(fx_dry(x), wet_db=-13.0, rt=0.42, size=0.011, bright=4800)


def fx_hall(x, **k):
    """Big hard place: warehouse, garage, church."""
    return room(fx_dry(x), wet_db=-10.5, rt=1.25, size=0.026, bright=4200, tail_s=1.1)


FX = dict(dry=fx_dry, whisper=fx_whisper, phone=fx_phone, radio=fx_radio, room=fx_room, hall=fx_hall)


def trim(x, sr=SR, keep=0.030, rel_db=-40.0, tail_db=-46.0, soft=0.0):
    """Cuts the ends so that `keep` seconds of quiet stay, with short fades. soft = seconds of the last sound that fade out too."""
    a, _ = A.speech_bounds(x, sr, rel_db=rel_db)
    _, b = A.speech_bounds(x, sr, rel_db=tail_db)
    k = int(keep * sr)
    s, e = max(0, a - k), min(len(x), b + k)
    y = x[s:e].copy()
    y = np.concatenate([np.zeros(max(0, k - (a - s)), y.dtype), y, np.zeros(max(0, k - (e - b)), y.dtype)])
    for f, end in ((min(int(0.008 * sr), len(y) // 4), False), (min(int((0.025 + soft) * sr), len(y) // 4), True)):
        if f > 1:
            w = 0.5 - 0.5 * np.cos(np.pi * np.arange(f) / f)
            if end:
                y[-f:] *= w[::-1]
            else:
                y[:f] *= w
    return y
