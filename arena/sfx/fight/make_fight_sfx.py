import numpy as np, subprocess, wave, os
from scipy.signal import butter, lfilter
SR = 44100
rng = np.random.default_rng(7)

def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    return lfilter(b, a, x)

def lp(x, f, order=2):
    b, a = butter(order, f / (SR / 2))
    return lfilter(b, a, x)

def env(n, attack, decay):
    t = np.arange(n) / SR
    e = np.minimum(t / attack, 1.0) * np.exp(-np.maximum(t - attack, 0) / decay)
    return e

def save(name, x, gain=0.9):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    pad = np.zeros(int(SR * 0.02))
    x = np.concatenate([x, pad])
    w = f"{name}.wav"
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "6", f"{name}.ogg"], check=True)
    os.remove(w)

def swing():
    n = int(SR * 0.22)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    out = np.zeros(n)
    for i in range(0, n, 256):
        k = i / n
        f = 500 + 1400 * np.sin(np.pi * k)
        seg = bp(noise[max(0, i - 2048):i + 256], f * 0.6, f * 1.4)[-min(256, n - i):]
        out[i:i + len(seg)] = seg
    shape = np.sin(np.pi * np.clip(t / 0.22, 0, 1)) ** 2
    return out * shape

def impact(pitch=1.0, dull=False):
    n = int(SR * 0.28)
    t = np.arange(n) / SR
    f0 = 95 * pitch
    freq = f0 * (1 + 0.8 * np.exp(-t / 0.012))
    phase = 2 * np.pi * np.cumsum(freq) / SR
    body = np.sin(phase) * env(n, 0.002, 0.07)
    mid = bp(rng.standard_normal(n), 250 * pitch, 900 * pitch) * env(n, 0.001, 0.03)
    slap = bp(rng.standard_normal(n), 1500, 5000) * env(n, 0.0005, 0.008)
    x = body * 1.0 + mid * (0.5 if dull else 0.9) + slap * (0.15 if dull else 0.45)
    if dull:
        x = lp(x, 1200)
    return x

save("Hit_PunchSwing", swing(), 0.6)
save("Hit_PunchImpact", impact(1.0))
save("Hit_PunchImpact2", impact(0.85))
save("Hit_PunchBlock", impact(1.3, dull=True), 0.8)
