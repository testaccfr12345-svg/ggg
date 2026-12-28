"""kit.py: the sound workshop of THE HIT. It only cuts, cleans, layers and shapes REAL recordings (all CC0, see sources.json).
Nothing in here makes sound out of nothing: no tone, no noise, no synthesizer.

Samples are float64 at 48 kHz, 1.0 = full scale; mono = (n,), stereo = (n, 2). Seconds everywhere, loudness in dB.

    rec(id)                      a whole recording, mono (ch="st" both channels, ch=0 or 1 one of them)
    E(("hp", 90), ("high", 7000, -3))    a chain of filters: hp lp (Hz), low high (shelf: Hz, dB), bell (Hz, dB, width)
    L(id, a, b, hit, fx, semi=0, g=0, ms=0, fo=.08, fi=.002)     one layer: seconds a to b of a recording, hit = second in the recording when things touch
    shot(name, file, what, takes, contact=, want=, near=, far= ...)      a short sound with several takes
    loop(name, file, what, id, start, seconds, ...)                      a seamless loop, stereo when start is a pair
    pattern(name, file, what, seconds, hits, also=)                      a loop put together out of single hits
    long(name, file, what, takes, ...)                                   long single sounds (cars, thunder)
    same(name, of, what, want, near, far)                                a second name for the same piece
"""
import functools, json, os, subprocess, sys
from pathlib import Path

for k in ("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS"):  # more threads only wait for each other here
    os.environ.setdefault(k, "1")
import numpy as np
from scipy import signal as S

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
import fetch

SR = 48000
AUDIO = fetch.AUDIO
WORK = fetch.RAW.parent  # scratch: recordings, pieces, pictures


def db(x):
    return 20 * np.log10(np.maximum(np.abs(x), 1e-9))


def lin(d):
    return 10 ** (np.asarray(d, float) / 20)


# ---------------------------------------------------------------- reading and writing
def read(path, sr=SR):
    p = str(path)
    n = int(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels", "-of", "csv=p=0", p], capture_output=True, text=True).stdout.strip().split(",")[0])
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-f", "f32le", "-ar", str(sr), "-"], capture_output=True).stdout
    x = np.frombuffer(raw, np.float32).reshape(-1, n).astype(float)
    return x[:, 0] if n == 1 else x


@functools.lru_cache(24)
def rec(i, ch=None):
    x = read(fetch.RAW / f"{i}.mp3")
    if x.ndim == 1:
        return x if ch != "st" else np.stack([x, x], 1)
    return x if ch == "st" else x[:, ch] if ch is not None else x.mean(1)


def write(path, x, q=5, sr=SR):
    """ogg by quality q, wav 16 bit, mp3 192"""
    n = 1 if x.ndim == 1 else x.shape[1]
    kind = str(path).rsplit(".", 1)[1]
    how = {"ogg": ["-c:a", "libvorbis", "-q:a", str(q)], "wav": ["-c:a", "pcm_s16le"], "mp3": ["-c:a", "libmp3lame", "-b:a", "192k"]}[kind]
    # -bitexact, no metadata: the same samples give the same file every time
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(n), "-i", "-", "-ar", str(sr), *how, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)],
                   input=np.clip(x, -1, 1).astype(np.float32).tobytes(), check=True)


# ---------------------------------------------------------------- filters (they keep the attack where it is)
def hp(x, f, o=2):
    return S.sosfilt(S.butter(o, f, "high", fs=SR, output="sos"), x, axis=0)


def lp(x, f, o=2):
    return S.sosfilt(S.butter(o, f, "low", fs=SR, output="sos"), x, axis=0)


def _biquad(x, f, g, q, kind):
    A = 10 ** (g / 40)
    w = 2 * np.pi * f / SR
    c, al = np.cos(w), np.sin(w) / (2 * q)
    r = np.sqrt(A) * 2 * al
    if kind == "bell":
        b, a = [1 + al * A, -2 * c, 1 - al * A], [1 + al / A, -2 * c, 1 - al / A]
    elif kind == "low":
        b, a = [A * ((A + 1) - (A - 1) * c + r), 2 * A * ((A - 1) - (A + 1) * c), A * ((A + 1) - (A - 1) * c - r)], [(A + 1) + (A - 1) * c + r, -2 * ((A - 1) + (A + 1) * c), (A + 1) + (A - 1) * c - r]
    else:
        b, a = [A * ((A + 1) + (A - 1) * c + r), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - r)], [(A + 1) - (A - 1) * c + r, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - r]
    return S.lfilter(np.array(b) / a[0], np.array(a) / a[0], x, axis=0)


def bell(x, f, g, q=1.0):
    return _biquad(x, f, g, q, "bell")


def low(x, f, g):
    return _biquad(x, f, g, 0.707, "low")


def high(x, f, g):
    return _biquad(x, f, g, 0.707, "high")


def E(*chain):
    todo = {"hp": hp, "lp": lp, "bell": bell, "low": low, "high": high}

    def fx(x):
        for k in chain:
            x = todo[k[0]](x, *k[1:])
        return x
    return fx


# ---------------------------------------------------------------- shape
def fade(x, i=0.001, o=0.02):
    x = x.copy()
    a, b = min(int(i * SR), len(x)), min(int(o * SR), len(x))
    up, down = np.sin(np.linspace(0, np.pi / 2, a)) ** 2, np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    if x.ndim == 2:
        up, down = up[:, None], down[:, None]
    if a:
        x[:a] *= up
    if b:
        x[-b:] *= down
    return x


def pitch(x, semi):
    """like a tape that runs slower or faster (the length changes too): natural up to about 5 half tones"""
    n = int(len(x) / 2 ** (semi / 12))
    return S.resample(x, n) if n > 16 else x


def env(x, ms=2.0):
    n = max(1, int(ms * SR / 1000))
    return np.sqrt(np.convolve(x * x, np.ones(n) / n, "same"))


def dry(per_second, after=0.12, fx=None):
    """the room behind a hit gets shorter: so many dB more per second, from `after` seconds on"""
    def f(x):
        t = np.arange(len(x)) / SR
        return (fx(x) if fx else x) * lin(-per_second * np.maximum(0, t - after))
    return f


def clean(noise_from, noise_to, i, amount=1.5, floor=-18):
    """takes the hiss of a recording away; the seconds given are a place of recording i where nothing happens"""
    def f(x):
        noise = rec(i)[int(noise_from * SR):int(noise_to * SR)]
        _, _, X = S.stft(x, SR, nperseg=1024, noverlap=768)
        _, _, N = S.stft(noise, SR, nperseg=1024, noverlap=768)
        m = np.sqrt((np.abs(N) ** 2).mean(1, keepdims=True))
        G = S.medfilt2d(np.maximum(1 - amount * m / np.maximum(np.abs(X), 1e-9), lin(floor)), (3, 3))
        _, y = S.istft(X * G, SR, nperseg=1024, noverlap=768)
        y = y[:len(x)]
        return np.pad(y, (0, len(x) - len(y)))
    return f


def limit(x, ceiling=-1.0, release=0.05):
    """nothing over the ceiling, the attack stays"""
    if x.ndim == 2:
        g = np.abs(x).max(1)
    else:
        g = np.abs(x)
    c = float(lin(ceiling))
    if g.max(initial=0) <= c:
        return x
    n, step = int(0.002 * SR), 16
    pad = np.concatenate([g, np.zeros(n + step)])
    blocks = np.lib.stride_tricks.sliding_window_view(pad, n)[::step].max(1)
    want = np.minimum(1, c / np.maximum(blocks, 1e-9))
    a = float(np.exp(-step / (release * SR)))
    out = np.empty_like(want)
    v = 1.0
    for k, w in enumerate(want):
        v = w if w < v else a * v + (1 - a) * w
        out[k] = v
    m = np.interp(np.arange(len(g)), np.arange(len(out)) * step, out)
    m = np.minimum(m, np.repeat(out, step)[:len(g)])
    y = x * (m[:, None] if x.ndim == 2 else m)
    return np.clip(y, -c, c)


# ---------------------------------------------------------------- measuring
def lufs(x):
    """how loud the loudest tenth of a second is (short sounds)"""
    x = x if x.ndim == 1 else x.mean(1)
    y = high(hp(x, 60), 1700, 4.0)
    n = int(0.1 * SR)
    y = np.pad(y, (0, max(0, n - len(y))))
    c = np.concatenate([[0], np.cumsum(y * y)])
    return round(float(-0.691 + 10 * np.log10(max(((c[n:] - c[:-n]) / n).max(), 1e-12))), 1)


def _k(x):
    x = S.lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585], x, axis=0)
    return S.lfilter([1, -2, 1], [1, -1.99004745483398, 0.99007225036621], x, axis=0)


def lufsi(x):
    """loudness of a whole sound (ITU-R BS.1770 with its gate)"""
    x = x[:, None] if x.ndim == 1 else x
    y = _k(x)
    n, h = int(0.4 * SR), int(0.1 * SR)
    if len(y) < n:
        y = np.pad(y, ((0, n - len(y)), (0, 0)))
    c = np.concatenate([np.zeros((1, y.shape[1])), np.cumsum(y * y, 0)])
    k = np.arange(0, len(y) - n + 1, h)
    p = ((c[k + n] - c[k]) / n).sum(1)
    loud = -0.691 + 10 * np.log10(p + 1e-14)
    g = p[loud > -70]
    if not len(g):
        return -99.0
    r = -0.691 + 10 * np.log10(g.mean()) - 10
    g = p[loud > max(r, -70)]
    return round(float(-0.691 + 10 * np.log10(g.mean())), 1)


def short(x, w=0.4, h=0.1):
    """loudness over time: (seconds, dB)"""
    x = x if x.ndim == 1 else x.mean(1)
    y = _k(x)
    n = int(w * SR)
    k = np.arange(0, max(1, len(y) - n), int(h * SR))
    c = np.concatenate([[0], np.cumsum(y * y)])
    return k / SR, -0.691 + 10 * np.log10((c[np.minimum(k + n, len(y))] - c[k]) / n + 1e-14)


def peak(x):
    """highest point between the samples (true peak, 4 times finer)"""
    y = S.resample_poly(x, 4, 1, axis=0) if len(x) < 30 * SR else x
    return round(float(db(np.abs(y).max(initial=0))), 1)


def octaves(x):
    x = x if x.ndim == 1 else x.mean(1)
    f, P = S.welch(x, SR, nperseg=min(8192, len(x)))
    return [round(float(10 * np.log10(P[(f >= c / 1.414) & (f < c * 1.414)].sum() * f[1] + 1e-14))) for c in (63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000)]


def onsets(x, gap=0.05, jump=9.0, under=42):
    """moments where it suddenly gets louder: [(seconds, peak dB)]"""
    x = x if x.ndim == 1 else x.mean(1)
    e = db(env(x, 1.5))
    k = int(0.012 * SR)
    before = np.concatenate([np.full(k, e[:k].min() if len(e) > k else -90), e[:-k]])
    j, out, i, top = e - before, [], 0, e.max()
    hot = np.nonzero((j > jump) & (e > top - under))[0]
    last = -1e9
    for i in hot:
        if i - last < gap * SR:
            continue
        w = np.abs(x[i:i + int(0.012 * SR)])
        p = i + int(np.argmax(w))
        out.append((round(p / SR, 3), round(float(db(abs(x[p]))), 1)))
        last = p
    return out


# ---------------------------------------------------------------- the sounds
THINGS = {}  # name -> recipe, in the order of the files


def L(i, a, b, hit=None, fx=None, semi=0, g=0, ms=0, fo=0.08, fi=0.002, ch=None):
    return dict(i=str(i), a=a, b=b, hit=a + 0.02 if hit is None else hit, fx=fx, semi=semi, g=g, ms=ms, fo=fo, fi=fi, ch=ch)


def _layer(l):
    """the cut piece at loudness 0, and the second of its hit"""
    pre = min(0.03, l["a"])
    x = rec(l["i"], l["ch"])[int((l["a"] - pre) * SR):int(l["b"] * SR)].copy()
    if len(x) < 0.01 * SR:
        raise SystemExit(f"recording {l['i']} has nothing at {l['a']} to {l['b']}")
    x = (l["fx"](x) if l["fx"] else x)[int(pre * SR):]
    x = pitch(x, l["semi"]) if l["semi"] else x
    q = (l["hit"] - l["a"]) / 2 ** (l["semi"] / 12)
    x = fade(x, min(l["fi"], max(0.0005, q * 0.8)), min(l["fo"], 0.7 * len(x) / SR))
    return x * lin(-lufs(x)), q


def _take(layers, contact, longest, crest):
    """layers on top of each other, every hit at `contact` (+ its ms), loudness -20; what sticks out more than `crest` dB is limited"""
    o = np.zeros(int(longest * SR))
    for l in layers:
        x, q = _layer(l)
        s = int(round((contact + l["ms"] / 1000 - q) * SR))
        if s < 0:
            x, s = fade(x[-s:], 0.001, 0), 0
        k = min(len(x), len(o) - s)
        if k > 0:
            o[s:s + k] += x[:k] * lin(l["g"])
    for _ in range(6):
        o = o * lin(-20 - lufs(o))
        if np.abs(o).max() <= lin(-20 + crest) * 1.001:
            break
        o = limit(o, -20 + crest, 0.03)
    e = db(env(o, 5))
    last = min(np.nonzero(e > e.max() - 50)[0][-1] + int(0.02 * SR), len(o))
    o = o[:last].copy()
    f = int(min(0.05, 0.3 * last / SR) * SR)
    o[last - f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    return o


def shot(name, file, what, takes, contact=0.03, want=-20, near=8, far=60, longest=2.0, crest=16, wobble=0.05):
    """short sound. want = loudness at the ear when you stand beside it, near / far in studs (0 = only in your head)"""
    assert name not in THINGS, name
    THINGS[name] = dict(kind="shot", name=name, file=file, what=what, takes=takes, contact=contact, want=want, near=near, far=far, longest=longest, crest=crest, wobble=wobble)


def loop(name, file, what, i, start, seconds, cross=2.0, fx=None, want=-32, near=None, far=None, semi=0, ch=None, even=0, also=()):
    """seamless loop. start = one second, or (left, right): two different places of one recording = wide, and never thin on a phone that adds both sides.
    even = 1: the slow ups and downs of the recording are evened out. also = more recordings under it: (recording, start, dB, filters[, even])"""
    assert name not in THINGS, name
    THINGS[name] = dict(kind="loop", name=name, file=file, what=what, i=str(i), start=start, seconds=seconds, cross=cross, fx=fx, want=want, near=near, far=far, semi=semi, ch=ch, even=even, also=also)


def pattern(name, file, what, seconds, hits, also=(), want=-28, near=None, far=None):
    """a loop put together out of single real hits: hits = [(second in the loop, layer L)], what rings over the end goes on at the beginning. also = beds under it, as in loop(), dB against the hits"""
    assert name not in THINGS, name
    THINGS[name] = dict(kind="loop", name=name, file=file, what=what, seconds=seconds, cross=1.5, hits=hits, want=want, near=near, far=far, also=also)


def long(name, file, what, takes, want=-25, near=None, far=None, contact=0.0, wobble=0.0):
    """long single sounds. takes = functions that give samples, or lists of layers"""
    assert name not in THINGS, name
    THINGS[name] = dict(kind="long", name=name, file=file, what=what, takes=takes, want=want, near=near, far=far, contact=contact, wobble=wobble)


def same(name, of, what, want=None, near=None, far=None, takes=None):
    """a second name for a sound that is in a file already: other loudness, other reach, only some of its takes (1, 3). No extra seconds"""
    assert name not in THINGS and of in THINGS, (name, of)
    t = THINGS[of]
    THINGS[name] = {**t, "kind": "same", "name": name, "of": of, "what": what, "want": t["want"] if want is None else want, "near": t["near"] if near is None else near, "far": t["far"] if far is None else far, "only": takes}


def cut(i, a, b, fx=None, fi=0.05, fo=0.3, semi=0, ch=None):
    """a stretch of a recording for long()"""
    USED.append((str(i), a, b))
    pre = min(0.05, a)
    x = rec(i, ch)[int((a - pre) * SR):int(b * SR)].copy()
    x = (fx(x) if fx else x)[int(pre * SR):]
    x = pitch(x, semi) if semi else x
    return fade(x, fi, fo)


def add(*parts):
    """(samples, at second, dB)"""
    n = max(int(s * SR) + len(x) for x, s, _ in parts)
    o = np.zeros((n, 2) if any(x.ndim == 2 for x, _, _ in parts) else n)
    for x, s, g in parts:
        k = int(s * SR)
        o[k:k + len(x)] += (x if x.ndim == o.ndim else np.stack([x, x], 1)) * lin(g)
    return o


def ramp(x, points):
    """volume along a line of (second, dB)"""
    t = np.arange(len(x)) / SR
    g = lin(np.interp(t, [p[0] for p in points], [p[1] for p in points]))
    return x * (g[:, None] if x.ndim == 2 else g)


def level(x, to):
    return x * lin(to - lufsi(x))


USED = []  # (recording, from, to) of the sound that is being built


def _seam(x, a, n, k):
    y = x[int(a * SR):int(a * SR) + n + k].copy()
    if len(y) < n + k:
        raise SystemExit(f"the recording is too short for a loop: needs {a + (n + k) / SR:.1f} s, has {len(x) / SR:.1f}")
    w = np.linspace(0, np.pi / 2, k)
    o = y[:n].copy()
    o[:k] = y[:k] * np.sin(w) + y[n:] * np.cos(w)
    return o


def _even(x, strength):
    """slow changes of loudness (over 1.5 s) get smaller"""
    e = np.sqrt(S.sosfiltfilt(S.butter(1, 0.4, "low", fs=SR, output="sos"), x * x).clip(1e-12))
    return x * (np.sqrt((x * x).mean()) / e) ** strength


def make(name):
    """[takes as samples], what was used of which recording"""
    t = THINGS[name]
    USED.clear()
    if t["kind"] == "shot":
        out = [_take(layers, t["contact"], t["longest"], t["crest"]) for layers in t["takes"]]
        used = [[(l["i"], round(l["a"], 2), round(l["b"], 2)) for l in layers] for layers in t["takes"]]
    elif t["kind"] == "loop":
        n, k = int(round(t["seconds"] * SR)), int(t["cross"] * SR)
        used, out = [[]], []

        def sides(i, start, fx, semi, even, ch):
            r = 2 ** (semi / 12)
            o = []
            for a in start if isinstance(start, tuple) else (start,):
                pre = min(0.3, a)  # the filters need a moment to swing in
                x = rec(i, ch)[int((a - pre) * r * SR):int((a + t["seconds"] + t["cross"]) * r * SR) + 64]
                x = fx(x) if fx else x
                x = pitch(x, semi) if semi else x
                x = _seam(_even(x, even) if even else x, pre, n, k)
                o.append(x * lin(-lufsi(x) - 20))
                used[0].append((str(i), round(a * r, 1), round((a + t["seconds"] + t["cross"]) * r, 1)))
            return o
        if "hits" in t:
            y = np.zeros(n)
            for at, l in t["hits"]:
                x, q = _layer(l)
                p = (int(round((at - q) * SR)) + np.arange(len(x))) % n
                np.add.at(y, p, x * lin(l["g"]))
                used[0].append((l["i"], round(l["a"], 2), round(l["b"], 2)))
            main = [y * lin(-lufsi(y) - 20)]
        else:
            main = sides(t["i"], t["start"], t["fx"], t["semi"], t["even"], t["ch"])
        for i, start, g, fx, *even in t["also"]:
            more = sides(i, start, fx, 0, even[0] if even else 0, None)
            for q in range(len(main)):
                main[q] = main[q] + more[q % len(more)] * lin(g)
        out = [np.stack(main, 1) if len(main) == 2 else main[0]]
    else:
        out, used = [], []
        for f in t["takes"]:
            USED.clear()
            out.append(f())
            used.append(list(USED))
    return out, used


# ---------------------------------------------------------------- looking at sounds (there are no ears here)
def picture(items, out, marks=None, width=1000):
    """wave and spectrum of every item ((name, samples)); marks = {name: [(second, text)]}"""
    from PIL import Image, ImageDraw
    h1, h2 = 50, 120
    im = Image.new("RGB", (width + 70, (h1 + h2 + 26) * len(items)), (18, 18, 22))
    d = ImageDraw.Draw(im)
    for i, (n, x) in enumerate(items):
        x = x if x.ndim == 1 else x.mean(1)
        secs, y0 = len(x) / SR, i * (h1 + h2 + 26)
        d.text((6, y0 + 3), f"{n}   {secs:.2f} s   peak {float(db(np.abs(x).max(initial=0))):.1f}   loud {lufs(x)}", fill=(255, 220, 90))
        for k, s in enumerate(np.array_split(x / max(np.abs(x).max(initial=0), 1e-9), width)):
            if len(s):
                d.line((60 + k, y0 + 18 + h1 / 2 - s.max() * h1 / 2, 60 + k, y0 + 18 + h1 / 2 - s.min() * h1 / 2), fill=(120, 190, 255))
        ns = min(512 if secs < 1.5 else 2048, len(x))
        f, t, X = S.spectrogram(x, SR, nperseg=ns, noverlap=max(0, ns - max(1, len(x) // width)) if len(x) // width < ns else 0)
        X = 10 * np.log10(X + 1e-12)
        X -= X.max()
        fy = np.geomspace(60, 20000, h2)[::-1]
        P = X[np.searchsorted(f, fy).clip(0, len(f) - 1)][:, np.linspace(0, X.shape[1] - 1, width).astype(int)]
        v = np.clip((P + 80) / 80, 0, 1)
        rgb = np.stack([np.clip(v * 2.2 - 0.6, 0, 1), np.clip(v * 1.8 - 0.75, 0, 1), np.clip(0.25 + v * 0.9 - 1.2 * np.clip(v - 0.6, 0, 1), 0, 1) * (v > 0.02)], 2)
        im.paste(Image.fromarray((rgb * 255).astype(np.uint8)), (60, y0 + 18 + h1))
        for q in (100, 300, 1000, 3000, 10000):
            yy = y0 + 18 + h1 + int(np.argmin(np.abs(fy - q)))
            d.text((4, yy - 5), str(q), fill=(150, 150, 160))
        step = next(s for s in (0.1, 0.25, 0.5, 1, 2, 5, 10, 30, 60) if secs / s <= 20)
        for q in np.arange(0, secs, step):
            X_ = 60 + q / secs * width
            d.line((X_, y0 + 18 + h1 + h2, X_, y0 + 22 + h1 + h2), fill=(150, 150, 160))
            d.text((X_ - 6, y0 + 20 + h1 + h2 - 4), f"{q:g}", fill=(150, 150, 160))
        for s, tx in (marks or {}).get(n, []):
            X_ = 60 + s / secs * width
            d.line((X_, y0 + 16, X_, y0 + 18 + h1 + h2), fill=(90, 255, 120))
            d.text((X_ + 2, y0 + 18), tx, fill=(90, 255, 120))
    im.save(out)
    return im.size


def sheet(items, out, cols=6, w=250, h1=26, h2=54):
    """many sounds on one small picture: (name, samples, second of the contact or None)"""
    from PIL import Image, ImageDraw
    ch = h1 + h2 + 16
    im = Image.new("RGB", (cols * (w + 6), ch * (-(-len(items) // cols))), (18, 18, 22))
    d = ImageDraw.Draw(im)
    for k, (n, x, c) in enumerate(items):
        x = x if x.ndim == 1 else x.mean(1)
        X0, Y0, secs = k % cols * (w + 6), k // cols * ch, len(x) / SR
        d.text((X0 + 2, Y0 + 1), f"{n} {secs:.2f}s {float(db(np.abs(x).max(initial=0))):.0f}/{lufs(x) if secs < 3 else lufsi(x):.0f}", fill=(255, 220, 90))
        for q, s in enumerate(np.array_split(x / max(np.abs(x).max(initial=0), 1e-9), w)):
            if len(s):
                d.line((X0 + q, Y0 + 13 + h1 / 2 - s.max() * h1 / 2, X0 + q, Y0 + 13 + h1 / 2 - s.min() * h1 / 2), fill=(120, 190, 255))
        ns = min(512 if secs < 1.5 else 2048, len(x))
        f, _, P = S.spectrogram(x, SR, nperseg=ns, noverlap=max(0, ns - max(1, len(x) // w)) if len(x) // w < ns else 0)
        P = 10 * np.log10(P + 1e-12)
        P -= P.max()
        fy = np.geomspace(60, 16000, h2)[::-1]
        v = np.clip((P[np.searchsorted(f, fy).clip(0, len(f) - 1)][:, np.linspace(0, P.shape[1] - 1, w).astype(int)] + 75) / 75, 0, 1)
        rgb = np.stack([np.clip(v * 2.2 - .6, 0, 1), np.clip(v * 1.8 - .75, 0, 1), np.clip(.25 + v * .9 - 1.2 * np.clip(v - .6, 0, 1), 0, 1) * (v > .02)], 2)
        im.paste(Image.fromarray((rgb * 255).astype(np.uint8)), (X0, Y0 + 13 + h1))
        if c is not None:
            d.line((X0 + c / secs * w, Y0 + 12, X0 + c / secs * w, Y0 + 13 + h1 + h2), fill=(90, 255, 120))
    im.save(out)
    return im.size
