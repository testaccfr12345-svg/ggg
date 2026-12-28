"""Small audio helpers: load, save, loudness, true peak, silence, pitch."""
import warnings
import numpy as np
import soundfile as sf
import soxr

warnings.filterwarnings("ignore")
SR = 44100


def load(path, sr=None):
    x, r = sf.read(path, dtype="float32", always_2d=True)
    x = x.mean(axis=1)
    if sr and r != sr:
        x = soxr.resample(x, r, sr, quality="VHQ")
        r = sr
    return x.astype(np.float32), r


def save(path, x, sr=SR):
    sf.write(path, np.clip(x, -1.0, 1.0), sr, subtype="PCM_16")


def resample(x, a, b):
    return x if a == b else soxr.resample(x, a, b, quality="VHQ").astype(np.float32)


def db(v):
    return 20.0 * np.log10(max(float(v), 1e-9))


def lufs(x, sr):
    """Integrated loudness (BS.1770). Lines shorter than 0.4 s are looped so the meter can read them."""
    import pyloudnorm as pyln
    if len(x) == 0 or np.max(np.abs(x)) < 1e-6:
        return -99.0
    y = x
    need = int(0.45 * sr)
    if len(y) < need:
        y = np.tile(y, int(np.ceil(need / len(y))))
    v = pyln.Meter(sr).integrated_loudness(y.astype(np.float64))
    return float(v) if np.isfinite(v) else -99.0


def true_peak_db(x, sr):
    if len(x) == 0:
        return -99.0
    y = soxr.resample(x, sr, sr * 4, quality="HQ") if len(x) > 64 else x
    return db(max(np.max(np.abs(y)), np.max(np.abs(x))))


def frames_db(x, sr, win=0.02, hop=0.005):
    w, h = int(win * sr), int(hop * sr)
    if len(x) < w:
        x = np.pad(x, (0, w - len(x)))
    n = 1 + (len(x) - w) // h
    idx = np.arange(w)[None, :] + h * np.arange(n)[:, None]
    e = np.sqrt(np.mean(x[idx].astype(np.float64) ** 2, axis=1) + 1e-12)
    return 20 * np.log10(e), h, w


def speech_bounds(x, sr, rel_db=-38.0, abs_db=-62.0):
    """First and last sample that belong to the voice (relative to the loud part)."""
    d, h, w = frames_db(x, sr)
    ref = np.percentile(d, 95)
    thr = max(ref + rel_db, abs_db)
    on = np.where(d > thr)[0]
    if len(on) == 0:
        return 0, len(x)
    return int(on[0] * h), int(min(len(x), on[-1] * h + w))


def silences(x, sr, rel_db=-35.0, min_len=0.25):
    """Inner pauses in seconds (list of (start, length)) between the first and the last sound."""
    a, b = speech_bounds(x, sr)
    y = x[a:b]
    if len(y) < int(0.05 * sr):
        return []
    d, h, w = frames_db(y, sr)
    thr = np.percentile(d, 95) + rel_db
    out, run = [], None
    for i, v in enumerate(d):
        if v < thr:
            run = i if run is None else run
        elif run is not None:
            L = (i - run) * h / sr
            if L >= min_len:
                out.append((a / sr + run * h / sr, L))
            run = None
    return out


def fall(x, sr):
    """How long the last sound takes to die away (seconds from 12 dB to 40 dB under the loud level). Under 0.05 = sounds cut."""
    d, h, _ = frames_db(x, sr, 0.015, 0.005)
    ref = np.percentile(d, 95)
    a, b = np.where(d > ref - 12)[0], np.where(d > ref - 40)[0]
    return float((b[-1] - a[-1]) * h / sr) if len(a) and len(b) else 0.0


def noise_floor(x, sr):
    """Level of the quietest 5 % of the frames under the loud level (dB). A big number means a clean line."""
    d, _, _ = frames_db(x, sr)
    return float(np.percentile(d, 95) - np.percentile(d, 5)), float(np.percentile(d, 5))


def clipped(x):
    """Share of samples that sit in flat tops of at least 3 samples."""
    m = np.max(np.abs(x)) if len(x) else 0
    if m < 0.5:
        return 0.0
    flat = (np.abs(x) >= 0.999 * m)
    run = np.convolve(flat.astype(np.int32), np.ones(3, np.int32), "same") >= 3
    return float(run.mean())


def pitch(x, sr, lo=45.0, hi=500.0):
    """Median pitch (Hz), spread (semitones, standard deviation and P5-P95) and the voiced share (Praat)."""
    import parselmouth
    if len(x) < int(0.12 * sr):
        return dict(f0=0.0, f0_sd=0.0, f0_range=0.0, voiced=0.0)
    s = parselmouth.Sound(x.astype(np.float64), sampling_frequency=sr)
    p = s.to_pitch_ac(time_step=0.01, pitch_floor=lo, pitch_ceiling=hi, voicing_threshold=0.45)
    f = p.selected_array["frequency"]
    v = f[f > 0]
    if len(v) < 5:
        return dict(f0=0.0, f0_sd=0.0, f0_range=0.0, voiced=float(len(v) / max(1, len(f))))
    med = float(np.median(v))
    # second pass around the median removes octave jumps
    p = s.to_pitch_ac(time_step=0.01, pitch_floor=max(lo, med * 0.5), pitch_ceiling=min(hi, med * 2.3), voicing_threshold=0.45)
    f = p.selected_array["frequency"]
    v = f[f > 0]
    if len(v) < 5:
        return dict(f0=med, f0_sd=0.0, f0_range=0.0, voiced=float(len(v) / max(1, len(f))))
    med = float(np.median(v))
    st = 12 * np.log2(v / med)
    return dict(f0=med, f0_sd=float(np.std(st)), f0_range=float(np.percentile(st, 95) - np.percentile(st, 5)),
                voiced=float(len(v) / max(1, len(f))))


def formants(x, sr):
    """Median F1..F4 in Hz of the voiced part (vocal tract size, Praat Burg)."""
    import parselmouth
    s = parselmouth.Sound(x.astype(np.float64), sampling_frequency=sr)
    p = s.to_pitch_ac(time_step=0.01, pitch_floor=50, pitch_ceiling=450)
    fm = s.to_formant_burg(time_step=0.01, max_number_of_formants=5, maximum_formant=5000)
    out = [[], [], [], []]
    for t in p.xs():
        if p.get_value_at_time(t) > 0:
            for k in range(4):
                v = fm.get_value_at_time(k + 1, t)
                if np.isfinite(v):
                    out[k].append(v)
    return [float(np.median(o)) if o else 0.0 for o in out]
