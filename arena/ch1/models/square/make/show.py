"""show.py: opens the finished FBX files and pictures and draws them.
show.py OUT.jpg Name[@part=deg][,Name..] [yaw=28] [pitch=16] [w=900] [h=600] [man] [zoom=1] [at=x,y,z] [fov=30] [night]   one picture, things side by side
show.py sheet OUT.png [family]   all models with a man of five studs"""
import json, math, sys
import numpy as np
from atlas import OUT, L3
from geo import rx, ry, rz
from see import Scene, frame
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, '/home/user/ggg/arena/ch1/tools')
import meshes

AX = {'x': rx, 'y': ry, 'z': rz}
_f = {}


def book(): return {m['name']: m for m in json.load(open(OUT + '/models.json'))['models']}


def parts(e):
    if e['name'] not in _f: _f[e['name']] = {q['name']: {**q, 'uv': np.stack([q['uv'][..., 0], 1 - q['uv'][..., 1]], -1)} for q in meshes.read_fbx(f"{OUT}/{e['file']}")}   # the reader counts v from the top
    return _f[e['name']]


def put(S, e, at=(0, 0, 0), rot=None, scale=1., pose=None, tints=None):
    """model into the scene. pose = {part: degrees}"""
    R = np.eye(3) if rot is None else rot; at = np.asarray(at, float); lo, hi = np.full(3, 1e9), np.full(3, -1e9); have = parts(e); assert set(have) == set(e['meshes']), (e['name'], set(have) ^ set(e['meshes']))
    for n, h in e['meshes'].items():
        q = have[n]; p, nr = q['pos'].copy(), q['nrm']
        if pose and n in pose and pose[n]:
            g = e['hinges'][n]; r = AX[g['axis']](pose[n]); c = np.array(g['at']); p = (p - c) @ r.T + c + np.array(g.get('slide', (0, 0, 0))) * (1 if 'slide' in g else 0); nr = nr @ r.T
        elif pose and n in pose and 'slide' in e['hinges'][n]: p = p + np.array(e['hinges'][n]['slide'])
        if h.get('neon'): S.add(p, nr, None, color=h['color'], glow=2.2, at=at, rot=R, scale=scale)
        elif h.get('set'): S.add(p, nr, q['uv'], h['set'], at=at, rot=R, scale=scale, tint=(tints or {}).get(h.get('paint')) or h.get('tint'))
        elif h.get('transparency', 0) > .3: S.add(p, nr, None, color=h['color'], rough=h.get('rough', .1), clear=h['transparency'], at=at, rot=R, scale=scale)
        else: S.add(p, nr, None, color=h.get('color', (120, 120, 120)), rough=h.get('rough', .5), at=at, rot=R, scale=scale)
        w = (p * scale) @ R.T + at; lo, hi = np.minimum(lo, w.reshape(-1, 3).min(0)), np.maximum(hi, w.reshape(-1, 3).max(0))
    return lo, hi


def font(n):
    for f in ('/home/user/ggg/arena/ui/fonts/Oswald.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'):
        try: return ImageFont.truetype(f, n)
        except OSError: pass
    return ImageFont.load_default()


def one(out, names, kw, flags):
    B = book(); S = Scene(); x = 0; lo, hi = np.full(3, 1e9), np.full(3, -1e9); yaw, pitch = float(kw.get('yaw', 28)), float(kw.get('pitch', 16)); gap = float(kw.get('gap', .4)); foot = 1e9
    for n in names:
        n, *ps = n.split('@'); pose = {a.split('=')[0]: float(a.split('=')[1]) for a in ps if '=' in a}; e = B[n]; t = Scene(); a, b = put(t, e, pose=pose); at = np.array([x - a[0], 0 if 'pivot' in flags else -a[1], -(a[2] + b[2]) / 2 if 'mid' in flags else 0]); a, b = put(S, e, at, pose=pose); x = b[0] + gap; lo, hi = np.minimum(lo, a), np.maximum(hi, b); foot = min(foot, a[1])
    if 'man' in flags: S.man((x + 1.8, foot, 0)); hi = np.maximum(hi, [x + 3.8, foot + 5, .5]); lo = np.minimum(lo, [lo[0], foot, -.5])
    if 'air' not in flags: S.ground(foot - .001, color=(118, 112, 104))
    W, H = int(kw.get('w', 900)), int(kw.get('h', 600)); fov = float(kw.get('fov', 30)); e, l = frame(lo, hi, fov, W / H, yaw, pitch)
    if 'at' in kw: d = e - l; l = np.array([float(q) for q in kw['at'].split(',')]) + (0 if 'abs' in flags else 0); e = l + d
    e = l + (e - l) / float(kw.get('zoom', 1)); k = {}
    if 'night' in flags: k = dict(sunc=(.05, .06, .08), top=(.10, .12, .16), hor=(.10, .11, .13), gro=(.05, .05, .05), expo=1.6); S.lamps = [((l + np.array([1.5, 2.6, 2.2])).tolist(), (2.2, 1.7, 1.15), 14)]
    if 'sun' in kw: k['sun'] = tuple(float(q) for q in kw['sun'].split(','))
    S.render(out, W, H, e, l, fov, ss=int(kw.get('ss', 2)), rays=int(kw.get('rays', 8)), dist=float(kw.get('dist', 5)), **k)


def house(S, n, at=(0, 0, 0), rot=None):
    """one of the five houses, put together from its pieces"""
    d = json.load(open(OUT + '/models.json')); h = d['about']['houses'][n]; B = {m['name']: m for m in d['models']}; R0 = np.eye(3) if rot is None else rot; at = np.asarray(at, float); lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    for m, x, y, z, yaw in h['pieces']: a, b = put(S, B[m], at + R0 @ np.array([x, y, z]), R0 @ ry(yaw), tints={'wall': h['wall'], 'band': h['band']}); lo, hi = np.minimum(lo, a), np.maximum(hi, b)
    W, H, D = h['size']; p = np.array([[-W / 2, H + .02, 0], [W / 2, H + .02, 0], [W / 2, H + .02, -D], [-W / 2, H + .02, -D]], float) @ R0.T + at; u = np.array([[0, 0], [W / 10, 0], [W / 10, D / 10], [0, D / 10]], float); S.add(p[[[0, 1, 2], [0, 2, 3]]], np.tile([0, 1., 0], (2, 3, 1)), u[[[0, 1, 2], [0, 2, 3]]], ('SQ_RoofRed', 'SQ_RoofTar', 'SQ_RoofSlab')[len(n + str(W)) % 3 if n[0] != 'C' else 2]); return lo, hi


def houses(out, W=2360, H=640, yaw=16, pitch=9, back=False, names=None, eye=None, look=None, fov=30):
    d = json.load(open(OUT + '/models.json'))['about']['houses']; S = Scene(); x = 0; lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    for n in (names or d): w = d[n]['size'][0]; a, b = house(S, n, (x + w / 2, 0, 0 if not back else 0), None if not back else ry(180)); x += w + 2.5; lo, hi = np.minimum(lo, a), np.maximum(hi, b)
    S.man((x + 1.5, 0, 6)); hi[0] = max(hi[0], x + 4); S.ground(-.02, color=(170, 156, 134)); eye, look = frame([lo[0], 0, -2 if not back else 0], [hi[0], hi[1] + 2, 2 if not back else 20], 30, W / H, yaw, pitch, 1.02) if eye is None else (eye, look); S.render(out, W, H, eye, look, fov, ss=2, rays=5, dist=8)


def cell_(e, w, h):
    S = Scene(); a, b = put(S, e, (0, -e['foot'], 0)); s = b - a; small = max(s) < 2.2; up = e['pivot'].startswith('under side')
    if small: # a small thing is shown big, a second little picture shows it beside the man
        eye, look = frame(a, b, 30, w / h, 28, 20 if s[1] > .12 else 42, 1.12); S.ground(-.001, color=(150, 146, 140)); p = S.render(None, w, h, eye, look, 30, ss=2, rays=5, dist=4); T = Scene(); m = max(s[0], .3); T.man((m / 2 + 2.1, 0, 0)); put(T, e, (0, 2.4 - (0 if e['foot'] > -.01 else 0), 0)); T.ground(-.001, color=(150, 146, 140)); eye, look = frame((-.3 - m / 2, 0, -.6), (m / 2 + 3.7, 5.1, .6), 30, 64 / 72, 20, 8); q = T.render(None, 64, 72, eye, look, 30, ss=2, rays=3); p.paste(q, (w - 66, 2)); ImageDraw.Draw(p).rectangle((w - 67, 1, w - 2, 74), outline=(90, 88, 84))
    else:
        S.man((b[0] + 1.9, 0, max(0, b[2] - .5) if s[2] < 6 else 0)); a2, b2 = np.minimum(a, [a[0], 0, -.5]), np.maximum(b, [b[0] + 3.5, 5.05, .5]); eye, look = frame(a2, b2, 30, w / h, 28, -24 if up else 13, 1.04)
        if not up: S.ground(-.001, color=(150, 146, 140))
        p = S.render(None, w, h, eye, look, 30, ss=2, rays=5, dist=6)
    return p


ORDER = ['hero', 'small', 'photos', 'hideout', 'burnt', 'range', 'plaza', 'plants', 'cafe', 'market', 'street', 'roof', 'ways', 'front', 'top', 'corner', 'back']


def sheet(out, family=None, cell=(232, 206), cols=10, names=None):
    """all models with a man of five studs. Finished cells are kept, only changed models are drawn again"""
    import hashlib, os
    B = book(); es = [m for m in B.values() if (not family or m['family'].startswith(family)) and (not names or m['name'] in names)]; es.sort(key=lambda m: (ORDER.index(m['group']) if m['group'] in ORDER else 99)); rows = -(-len(es) // cols); w, h = cell; F1, F2 = font(13), font(11); hs = 0 if family or names else 600; im = Image.new('RGB', (cols * w, rows * h + hs), (24, 24, 26)); d = ImageDraw.Draw(im); K = os.environ.get('SQ_WORK', '/tmp') + '/cache/cells'; os.makedirs(K, exist_ok=True)
    for i, e in enumerate(es):
        sets = sorted({q['set'] for q in e['meshes'].values() if q.get('set')}); key = hashlib.md5((open(f"{OUT}/{e['file']}", 'rb').read()[100:] and str(os.path.getmtime(f"{OUT}/{e['file']}")) + str([os.path.getmtime(f'{OUT}/tex/{q}_C.png') for q in sets]) + str(cell)).encode()).hexdigest(); f = f"{K}/{e['name']}_{key}.png"
        if os.path.exists(f): p = Image.open(f).convert('RGB')
        else: p = cell_(e, w, h - 32); p.save(f)
        s = np.array(e['size']); x, y = i % cols * w, i // cols * h; im.paste(p, (x, y)); d.text((x + 6, y + h - 31), e['name'], fill=(233, 230, 225), font=F1); d.text((x + 6, y + h - 15), f"{s[0]:.1f} x {s[1]:.1f} x {s[2]:.1f}   {e['triangles']} tris", fill=(160, 158, 152), font=F2); d.rectangle((x, y, x + w - 1, y + h - 1), outline=(24, 24, 26))
        if i % 10 == 0: im.save(out); print(i, e['name'], flush=True)
    if hs: houses(K + '/houses.png', cols * w, hs); im.paste(Image.open(K + '/houses.png'), (0, rows * h))
    im.save(out); print(out, len(es), 'models', im.size)


if __name__ == '__main__':
    a = sys.argv[1:]
    if a[0] == 'sheet': sheet(a[1], a[2] if len(a) > 2 else None)
    elif a[0] == 'houses': kw = dict(q.split('=', 1) for q in a[2:] if '=' in q); houses(a[1], int(kw.get('w', 1400)), int(kw.get('h', 460)), float(kw.get('yaw', 16)), float(kw.get('pitch', 9)), 'back' in a, kw['names'].split(',') if 'names' in kw else None, *([np.array([float(q) for q in kw[k].split(',')]) for k in ('eye', 'look')] if 'eye' in kw else (None, None)), float(kw.get('fov', 30)))
    else: one(a[0], a[1].split(','), dict(q.split('=', 1) for q in a[2:] if '=' in q), {q for q in a[2:] if '=' not in q})
