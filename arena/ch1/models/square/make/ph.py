"""ph.py: Poly Haven models (CC0) that ph_in.py made small: as Shape with their own picture as a field of our sheet."""
import glob
from atlas import *
from geo import *


def pics(asset, stem=None):
    """colour (light values, a little shadow in the corners), normal, roughness, metal"""
    d = f'{SRC}/ph/{asset}/textures/{stem or asset}_'; g = lambda k: next((q for q in (f'{d}{k}_1k.jpg', f'{d}{k}_1k.png') if os.path.exists(q)), None); rd = lambda k, m: np.asarray(Image.open(g(k)).convert(m), F) / 255
    C = lin(rd('diff', 'RGB')); arm = rd('arm', 'RGB') if g('arm') else None; N = rd('nor_gl', 'RGB'); return C * (.6 + .4 * arm[..., :1]), N, arm[..., 1], arm[..., 2]


def field(a, name, px, asset, stem=None, tone=None, rough=(1, 0), sat=1.0, patch=()):
    """picture of a model as one field of a sheet. tone = colour factors. patch = (x0, y0, x1, y1, dx, dy): brand names are covered with clean surface from beside"""
    C, N, R, M = [np.array(q) for q in pics(asset, stem)]
    for x0, y0, x1, y1, dx, dy in patch:
        h, w = R.shape; a0, a1, b0, b1 = int(y0 * h), int(y1 * h), int(x0 * w), int(x1 * w); oy, ox = int(dy * h), int(dx * w)
        for q in (C, N, R, M): q[a0:a1, b0:b1] = q[a0 + oy:a1 + oy, b0 + ox:b1 + ox].copy()
    C = resize(C, px, px); l = lum(C)[..., None]; C = l + (C - l) * sat; C = C * np.array(tone or (1, 1, 1), F); N = resize(N, px, px); return a.pic(name, px, C, N, np.clip(resize(R, px, px) * rough[0] + rough[1], .05, 1), resize(M, px, px))


def raw(f): return np.load(f'{WORK}/ph/{f}.npy', allow_pickle=True)[0]


def shape(a, f, chart, scale=1.0, at=(0, 0, 0), rot=None, only=None, drop=None, into=None, zero=None, fit=False, two=False):
    """triangles of one file. only / drop = words in the material name; zero = 'foot' (middle of the foot at 0) or 'middle'"""
    q = raw(f); s = into or Shape(a); keep = np.array([(not only or any(w in q['mats'][m] for w in only)) and not (drop and any(w in q['mats'][m] for w in drop)) for m in q['mat']]); v = q['v'].copy(); R = I3 if rot is None else rot; ids = q['ids'][keep]; v = v @ R.T
    if zero: u = v[np.unique(ids)]; lo, hi = u.min(0), u.max(0); v = v - np.array([(lo[0] + hi[0]) / 2, lo[1] if zero == 'foot' else (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2])
    n0 = s._pts(v * scale + np.asarray(at, float), (0, 0, 0), None); nr = q['nrm'][keep] @ R.T; uv = q['uv'][keep]; uv = uv / np.maximum(uv.reshape(-1, 2).max(0), 1) * .995 if fit else uv - np.floor(uv.min(1, keepdims=True) + 1e-4); uv = np.clip(uv, .001, .999)
    mat = a.c[chart]['mat']
    for t, w, n in zip(ids, uv, nr):
        s.face([n0 + int(i) for i in t], w.tolist(), chart, mat, nr=[tuple(x) for x in n])
        if two: s.face([n0 + int(i) for i in t][::-1], w.tolist()[::-1], chart, mat, nr=[tuple(-x) for x in n][::-1])
    return s


def flat_of(f, word, rot=None, scale=1.0, zero=None, only=None):
    """corners of the picture inside of a frame: middle, right, up, width, height"""
    q = raw(f); R = I3 if rot is None else rot; v = q['v'] @ R.T; k = np.array([word in q['mats'][m] for m in q['mat']])
    if zero: u = v[np.unique(q['ids'])]; lo, hi = u.min(0), u.max(0); v = v - np.array([(lo[0] + hi[0]) / 2, lo[1] if zero == 'foot' else (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2])
    p = v[q['ids'][k]] * scale; n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]).sum(0); n = unit(n); r = unit(np.cross([0, 1, 0], n)); u = np.cross(n, r); w = p.reshape(-1, 3); a, b, c = w @ r, w @ u, w @ n; m = r * (a.min() + a.max()) / 2 + u * (b.min() + b.max()) / 2 + n * c.max(); return m, r, u, np.ptp(a), np.ptp(b), n
