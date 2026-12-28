"""Automatic listener: words, loudness, pitch, pauses, noise, speaker identity, naturalness score."""
import os
import re
import unicodedata
import numpy as np
from . import audio as A
from .where import ROOT

MODELS = os.path.join(ROOT, "models")
THREADS = int(os.environ.get("VOICE_THREADS", "2"))

# ---------------------------------------------------------------- words
_ONES = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split()
_TENS = "_ _ twenty thirty forty fifty sixty seventy eighty ninety".split()


def num_words(n):
    n = int(n)
    if n < 20:
        return _ONES[n]
    if n < 100:
        return _TENS[n // 10] + ("" if n % 10 == 0 else " " + _ONES[n % 10])
    if n < 1000:
        return _ONES[n // 100] + " hundred" + ("" if n % 100 == 0 else " " + num_words(n % 100))
    if n < 1000000:
        return num_words(n // 1000) + " thousand" + ("" if n % 1000 == 0 else " " + num_words(n % 1000))
    return str(n)


_SAME = {
    "ok": "okay", "k": "okay", "alright": "all right", "gonna": "going to", "wanna": "want to", "gotta": "got to",
    "cause": "because", "cuz": "because", "mr": "mister", "ya": "you", "yeah": "yes", "yep": "yes", "'em": "them",
    "em": "them", "til": "until", "till": "until", "c'mon": "come on", "cmon": "come on", "lemme": "let me",
    "dunno": "do not know", "outta": "out of", "kinda": "kind of", "seatbelt": "seat belt", "anymore": "any more",
    "someone's": "someone is", "nobody's": "nobody is", "towards": "toward", "grey": "gray",
}
_CONTR = [(r"n't\b", " not"), (r"'re\b", " are"), (r"'ll\b", " will"), (r"'ve\b", " have"), (r"'m\b", " am"),
          (r"\blet's\b", "let us"), (r"\b(it|he|she|that|what|there|who|here|where|how)'s\b", r"\1 is"), (r"'d\b", " would")]
_FILL = {"uh", "um", "uhm", "hmm", "hm", "mm", "mhm", "ah", "oh", "huh", "er", "erm", "eh", "ha", "heh", "mmm", "ahh", "ohh", "shh"}


def norm_words(t):
    t = "".join(c for c in unicodedata.normalize("NFD", t) if not unicodedata.combining(c))
    t = t.lower().replace("’", "'").replace("‘", "'").replace("—", " ").replace("–", " ").replace("-", " ").replace("…", " ")
    t = re.sub(r"[\[\(<][^\]\)>]*[\]\)>]", " ", t)
    t = re.sub(r"\d+", lambda m: " " + num_words(m.group(0)) + " ", t)
    t = re.sub(r"\bcan't\b", "can not", t)
    t = re.sub(r"\bcannot\b", "can not", t)
    t = re.sub(r"\bwon't\b", "will not", t)
    t = re.sub(r"\bain't\b", "is not", t)
    for a, b in _CONTR:
        t = re.sub(a, b, t)
    t = re.sub(r"[^a-z' ]+", " ", t)
    out = []
    for w in t.split():
        w = w.strip("'")
        if not w or w in _FILL:
            continue
        out += _SAME.get(w, w).split()
    return out


def _sound(w):
    """Rough sound key, so a name the recogniser spells in another way still counts as right."""
    w = re.sub(r"[^a-z]", "", w.lower())
    for a, b in (("ph", "f"), ("ck", "k"), ("qu", "kw"), ("x", "ks"), ("wh", "w"), ("gh", "g"), ("c", "k"), ("z", "s"), ("v", "b"), ("y", "i")):
        w = w.replace(a, b)
    w = re.sub(r"(.)\1+", r"\1", w)
    return w


def _ratio(a, b):
    import difflib
    return max(difflib.SequenceMatcher(None, a, b).ratio(), difflib.SequenceMatcher(None, _sound(a), _sound(b)).ratio())


_ORD = {w: str(i + 1) for i, w in enumerate("first second third fourth fifth sixth seventh eighth ninth tenth".split())}


def as_digits(t):
    """Every run of numbers as one string of digits: "Two fourteen three" and "214.3" are both 2143."""
    t = re.sub(r"(?<=\d)[.,:\s-]+(?=\d)", "", re.sub(r"(?<=\d)(?:st|nd|rd|th)\b", "", t.lower()))
    t = re.sub(r"(?<=ty)[- ](" + "|".join(_ORD) + r")\b", lambda m: " " + _ONES[int(_ORD[m.group(1)]) % 10], t)
    out, run = [], ""
    for w in re.findall(r"\d+|[a-z']+", t.replace("-", " ")):
        if w.isdigit():
            run += w
        elif w in _ONES:
            n = str(_ONES.index(w))
            run = run[:-1] + n if len(n) == 1 and n != "0" and run.endswith("0") and len(run) > 1 and out[-1:] != ["#"] else run + n
        elif w in _TENS[2:]:
            run += str(_TENS.index(w)) + "0"
        elif w == "hundred" and run:
            continue
        else:
            out += [run] if run else []
            run = ""
            out.append(w)
    return " ".join(out + ([run] if run else []))


def word_error(ref, hyp, names=()):
    """Word error rate. Near-same sounding words cost less, names are allowed to be spelled in another way."""
    r, h = norm_words(ref), norm_words(hyp)
    if "".join(r) == "".join(h) or (re.search(r"\d", as_digits(ref)) and as_digits(ref) == as_digits(hyp)):
        return 0.0
    names = {n.lower() for n in names}
    n, m = len(r), len(h)
    if n == 0:
        return float(m > 0)
    D = np.zeros((n + 1, m + 1))
    D[:, 0] = np.arange(n + 1)
    D[0, :] = np.arange(m + 1)
    for i in range(1, n + 1):
        for j in range(1, m + 1):
            if r[i - 1] == h[j - 1]:
                c = 0.0
            else:
                q = _ratio(r[i - 1], h[j - 1])
                if r[i - 1] in names:
                    c = 0.0 if q >= 0.5 else 0.5
                else:
                    c = 0.25 if q >= 0.8 else 1.0
            D[i, j] = min(D[i - 1, j - 1] + c, D[i - 1, j] + 1, D[i, j - 1] + 1)
    return float(D[n, m] / n)


def sounds_like(ref, hyp):
    """For a Spanish shout the English recogniser writes something English that sounds the same."""
    return _ratio("".join(norm_words(ref)), "".join(norm_words(hyp)))


class Words:
    """Speech recogniser: Parakeet TDT 0.6b v2 (CC-BY-4.0)."""

    def __init__(self):
        import onnx_asr
        import onnxruntime as ort
        so = ort.SessionOptions()
        so.intra_op_num_threads = THREADS
        so.inter_op_num_threads = 1
        m = onnx_asr.load_model("nemo-parakeet-tdt-0.6b-v2", os.path.join(MODELS, "parakeet"), quantization="int8",
                                sess_options=so, providers=["CPUExecutionProvider"])
        self.m = m.with_timestamps()

    def timed(self, x, sr):
        """-> text, [(word, start, end)] in seconds."""
        x = A.resample(x, sr, 16000)
        m = np.max(np.abs(x)) if len(x) else 0
        pad = np.zeros(int(0.3 * 16000), np.float32)
        r = self.m.recognize(np.concatenate([pad, x * (0.7 / m) if m > 0 else x, pad]), sample_rate=16000)
        out = []
        for tok, a, b in zip(r.tokens or [], r.timestamps or [], r.end_timestamps or r.timestamps or []):
            w = tok.strip(" \u2581").replace("’", "'")
            if out and w == "'":                                 # he ' s
                out[-1][0] += w
            if not re.search(r"[A-Za-z0-9]", w):
                continue
            if out and not tok.startswith((" ", "\u2581")):
                out[-1][0] += w
                out[-1][2] = b - 0.3
            else:
                out.append([w, a - 0.3, b - 0.3])
        return r.text.strip(), [tuple(w) for w in out]

    def hear(self, x, sr):
        return self.timed(x, sr)[0]


def quietest(x, sr, a, b):
    """The most silent place between a and b seconds -> where, how many dB under the loud level."""
    d, h, w = A.frames_db(x, sr, 0.03, 0.005)
    i, j = max(0, int(a * sr / h)), min(len(d), int(b * sr / h) + 1)
    if j <= i:
        i, j = max(0, min(i, len(d) - 1)), max(1, min(i + 1, len(d)))
    k = i + int(np.argmin(d[i:j]))
    return (k * h + w / 2) / sr, float(np.percentile(d, 95) - d[k])


def cut_carrier(x, sr, timed, carrier, behind):
    """Takes the few words of the line out of "No. Seven birds flew over the river." (behind) or "The river was quiet. No."
    -> sound, words, how silent the place of the cut is (dB)   or None when the second sentence was not found."""
    key, heard = norm_words(carrier), [norm_words(w)[:1] or [""] for w, _, _ in timed]
    n, best = len(heard), None
    for i in range(n):                                          # where does the carrier begin (behind) or end
        piece = [heard[k][0] for k in (range(i, min(n, i + 3)) if behind else range(max(0, i - 2), i + 1))]
        want = key[:3] if behind else key[-3:]
        s = sum(_ratio(a, b) for a, b in zip(piece, want)) if len(piece) == len(want) else 0.0
        if best is None or s > best[0]:
            best = (s, i)
    if best is None or best[0] < 2.1:
        return None
    i = best[1]
    if behind:
        if i < 1:
            return None
        at, deep = quietest(x, sr, timed[i - 1][1] + 0.08, timed[i][1] + 0.04)
        return x[: int(at * sr)], " ".join(w for w, _, _ in timed[:i]), deep
    if i + 1 >= n:
        return None
    at, deep = quietest(x, sr, timed[i][1] + 0.08, timed[i + 1][1] + 0.04)
    return x[int(at * sr):], " ".join(w for w, _, _ in timed[i + 1:]), deep


def add_pauses(x, sr, timed, text, gaps):
    """gaps = [(words before it, seconds)]: makes the natural gap between two words as long as the script asks for."""
    count, ends = 0, []
    for k, (w, _, _) in enumerate(timed):
        count += len(norm_words(w))
        ends.append((count, k))
    for before, seconds in sorted(gaps, reverse=True):
        want = len(norm_words(" ".join(text.split()[:before])))
        k = next((k for c, k in ends if c >= want), None)
        if k is None or k + 1 >= len(timed):
            continue
        at, _ = quietest(x, sr, timed[k][1] + 0.08, timed[k + 1][1] + 0.04)
        d, h, _ = A.frames_db(x, sr, 0.02, 0.005)
        thr, i = np.percentile(d, 95) - 32, min(len(d) - 1, int(at * sr / h))
        a = b = i
        while a > 0 and d[a - 1] < thr:
            a -= 1
        while b + 1 < len(d) and d[b + 1] < thr:
            b += 1
        add = int(max(0.0, seconds - (b - a) * h / sr) * sr)
        c, f = int(at * sr), int(0.01 * sr)
        if add > f and f < c < len(x) - f:
            l, r = x[:c].copy(), x[c:].copy()
            l[-f:] *= np.linspace(1, 0, f)
            r[:f] *= np.linspace(0, 1, f)
            x = np.concatenate([l, np.zeros(add, x.dtype), r])
    return x


# ---------------------------------------------------------------- who is speaking
class Speaker:
    """ECAPA-TDNN speaker print (speechbrain, Apache-2.0)."""

    def __init__(self):
        import torch
        from speechbrain.lobes.models.ECAPA_TDNN import ECAPA_TDNN
        from speechbrain.lobes.features import Fbank
        from speechbrain.processing.features import InputNormalization
        torch.set_num_threads(THREADS)
        self.torch = torch
        self.fb = Fbank(n_mels=80)
        self.nm = InputNormalization(norm_type="sentence", std_norm=False)
        self.m = ECAPA_TDNN(input_size=80, channels=[1024, 1024, 1024, 1024, 3072], kernel_sizes=[5, 3, 3, 3, 1],
                            dilations=[1, 2, 3, 4, 1], attention_channels=128, lin_neurons=192)
        sd = torch.load(os.path.join(MODELS, "ecapa", "embedding_model.ckpt"), map_location="cpu", weights_only=True)
        self.m.load_state_dict(sd)
        self.m.eval()

    def embed(self, x, sr):
        t = self.torch
        y = A.resample(x, sr, 16000)
        a, b = A.speech_bounds(y, 16000)
        y = y[a:b]
        if len(y) < 16000:
            y = np.tile(y, int(np.ceil(16000 / max(1, len(y)))))
        with t.inference_mode():
            w = t.from_numpy(y.copy())[None]
            L = t.ones(1)
            f = self.nm(self.fb(w), L)
            e = self.m(f, L)[0, 0].numpy()
        return e / np.linalg.norm(e)


# ---------------------------------------------------------------- naturalness
class Mos:
    """UTMOS22 strong (MIT): guesses the 1-5 score listeners would give. Only used to compare takes."""

    def __init__(self):
        import torch
        torch.set_num_threads(THREADS)
        self.torch = torch
        import sys
        sys.path.insert(0, os.path.join(ROOT, "src", "speechmos"))
        from speechmos.utmos22.strong.model import UTMOS22Strong
        self.m = UTMOS22Strong()
        self.m.load_state_dict(torch.load(os.path.join(MODELS, "utmos", "utmos22_strong_step7459_v1.pt"), map_location="cpu",
                                          weights_only=True))
        self.m.eval()

    def score(self, x, sr):
        y = A.resample(x, sr, 16000)
        with self.torch.inference_mode():
            return float(self.m(self.torch.from_numpy(y.copy())[None], 16000)[0])


def syllables(text):
    n = 0
    for w in norm_words(text):
        g = re.findall(r"[aeiouy]+", w)
        k = len(g)
        if w.endswith("e") and not w.endswith(("le", "ee", "ye")) and k > 1:
            k -= 1
        n += max(1, k)
    return max(1, n)


def measure(x, sr, text=None):
    a, b = A.speech_bounds(x, sr)
    y = x[a:b]
    d = dict(dur=len(x) / sr, voice=len(y) / sr, head=a / sr, tail=(len(x) - b) / sr, lufs=A.lufs(x, sr), peak=A.true_peak_db(x, sr),
             clip=A.clipped(x))
    d["snr"], d["floor"] = A.noise_floor(x, sr)
    d["fall"] = A.fall(x, sr)
    p = A.silences(x, sr)
    d["pause_max"] = max([q[1] for q in p], default=0.0)
    d["pause_sum"] = sum(q[1] for q in p)
    d.update(A.pitch(y, sr))
    if text:
        d["rate"] = syllables(text) / max(0.1, d["voice"] - d["pause_sum"])
    return d
