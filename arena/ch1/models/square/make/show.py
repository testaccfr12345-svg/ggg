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
        elif h.get('set'): S.add(p, nr, q['uv'], h['set'], at=at, rot=R, scale=scale, tint=(tints or {}).get(n) or h.get('tint'))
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


def sheet(out, family=None, cell=(236, 214), cols=8, names=None):
    B = book(); es = [m for m in B.values() if (not family or m['family'] == family) and (not names or m['name'] in names)]; rows = -(-len(es) // cols); w, h = cell; F1, F2 = font(13), font(11); im = Image.new('RGB', (cols * w, rows * h), (196, 194, 190)); d = ImageDraw.Draw(im)
    for i, e in enumerate(es):
        S = Scene(); hang = e['pivot'].startswith('hang') or e['foot'] < -.01; a, b = put(S, e, (0, -e['foot'], 0)); s = b - a; small = max(s) < 2.2
        if small: # a small thing is shown big; the man stands behind it in true size on the second picture
            eye, look = frame(a, b, 30, w / (h - 34), 28, 20, 1.15); S.ground(-.001, color=(150, 146, 140)); p = S.render(None, w, h - 34, eye, look, 30, ss=2, rays=6, dist=4)
            T = Scene(); m = max(s[0], .3); T.man((m / 2 + 2.1, 0, 0)); put(T, e, (0, 2.6 if max(s) < 1.4 else -e['foot'], 0)); T.ground(-.001, color=(150, 146, 140)); eye, look = frame((-.4 - m / 2, 0, -.6), (m / 2 + 3.7, 5.1, .6), 30, 62 / 70, 20, 8); q = T.render(None, 62, 70, eye, look, 30, ss=3, rays=4); p.paste(q, (w - 64, 2)); ImageDraw.Draw(p).rectangle((w - 65, 1, w - 2, 72), outline=(90, 88, 84))
        else:
            S.man((b[0] + 1.9, 0, max(0, b[2] - .5) if s[2] < 6 else 0)); a2, b2 = np.minimum(a, [a[0], 0, -.5]), np.maximum(b, [b[0] + 3.6, 5.05, .5]); eye, look = frame(a2, b2, 30, w / (h - 34), 28, 14, 1.05); S.ground(-.001, color=(150, 146, 140)); p = S.render(None, w, h - 34, eye, look, 30, ss=2, rays=6, dist=6)
        x, y = i % cols * w, i // cols * h; im.paste(p, (x, y)); d.rectangle((x, y + h - 34, x + w, y + h), fill=(24, 24, 26)); d.text((x + 6, y + h - 32), e['name'], fill=(233, 230, 225), font=F1); d.text((x + 6, y + h - 16), f"{s[0]:.1f} x {s[1]:.1f} x {s[2]:.1f}   {e['triangles']} tris", fill=(160, 158, 152), font=F2); d.rectangle((x, y, x + w - 1, y + h - 1), outline=(24, 24, 26))
    im.save(out); print(out, len(es), 'models', im.size)


if __name__ == '__main__':
    a = sys.argv[1:]
    if a[0] == 'sheet': sheet(a[1], a[2] if len(a) > 2 else None)
    else: one(a[0], a[1].split(','), dict(q.split('=', 1) for q in a[2:] if '=' in q), {q for q in a[2:] if '=' not in q})
