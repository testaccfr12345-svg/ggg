"""Hs_Plants (picture with alpha): palms, agaves, bougainvillea for the garden, a palm in a pot for the rooms. Leaves are drawn here, trunks wear palm bark (CC0)."""
import numpy as np, math
from PIL import Image, ImageDraw, ImageFilter
from kit import *; import surfs
from painter import noise, smooth, hexc
reset(); S = 1024; SS = 2048
def canvas(): return Image.new('RGBA', (SS, SS), (60, 74, 40, 0)), Image.new('L', (SS, SS), 128)
im, hi = canvas(); D = ImageDraw.Draw(im); Hd = ImageDraw.Draw(hi); r = np.random.RandomState(7); jit = lambda c, a=14: tuple(int(max(0, min(255, v + r.normal(0, a * .4) + (r.rand() - .5) * a))) for v in c) + (255,)
# picture places in shares of the sheet: frond (upright, foot at the bottom), dead frond, agave leaf, bougainvillea, bark, clay
REG = dict(frond=(0, 0, .30, 1), dead=(.30, 0, .50, 1), agave=(.50, 0, .62, .62), agave2=(.62, 0, .74, .62), boug=(.74, 0, 1, .30), boug2=(.74, .30, 1, .60), bark=(.50, .64, 1, 1), stem=(.74, .60, 1, .64))
def px(R, u, v): x0, y0, x1, y1 = REG[R]; return ((x0 + (x1 - x0) * u) * SS, (1 - (y0 + (y1 - y0) * v)) * SS)
def frond(R, col, tip, n, wide, rag, gap):
    for i in range(n):
        t = .06 + .93 * (i + r.rand() * .6) / n; l = wide * (math.sin(math.pi * min(1, t * .90 + .12)) ** .6) * (1 - .25 * t) * (.88 + .2 * r.rand())
        for sx in (-1, 1):
            if r.rand() < gap: continue
            a = math.radians(38 + 24 * t + r.normal(0, 4 + rag * 10)); bx, by = px(R, .5, t); ex = bx + sx * l * math.sin(a) * SS * .30; ey = by - l * math.cos(a) * SS * .30 * (1 - rag * 1.6 * r.rand()); mx, my = (bx + ex) / 2, (by + ey) / 2 - 7; w = 8.5 * (1 - .35 * t) * (1 - rag * .4); k = r.rand(); c = jit([a_ * (1 - k * .5) + b_ * k * .5 for a_, b_ in zip(col, tip)], 22); nx, ny = -(ey - by), ex - bx; q = math.hypot(nx, ny) + 1e-6; nx, ny = nx / q * w, ny / q * w
            D.polygon([(bx - nx * .4, by - ny * .4), (mx - nx, my - ny), (ex, ey), (mx + nx, my + ny), (bx + nx * .4, by + ny * .4)], fill=c); D.line([(bx, by), (mx, my), (ex, ey)], fill=jit([min(255, v * 1.25) for v in c[:3]], 6), width=2); Hd.polygon([(bx, by), (mx - nx, my - ny), (ex, ey)], fill=150 + r.randint(40)); Hd.polygon([(bx, by), (mx + nx, my + ny), (ex, ey)], fill=70 + r.randint(40))
    for k in range(60): t0, t1 = k / 60, (k + 1) / 60; w = 15 * (1 - t0) + 3; D.line([px(R, .5, t0), px(R, .5, t1)], fill=jit(tip, 10), width=int(w)); Hd.line([px(R, .5, t0), px(R, .5, t1)], fill=220, width=int(w * .5))
frond('frond', (62, 88, 44), (132, 140, 76), 96, 1.22, 0, .02); frond('dead', (112, 90, 58), (150, 128, 88), 60, .92, .5, .22)
for R, c0, c1 in (('agave', (96, 122, 116), (148, 164, 142)), ('agave2', (84, 110, 100), (160, 160, 112))): # thick leaf: blue grey, light edge, thorns
    x0, y0, x1, y1 = [int(v * SS) for v in REG[R]]; h, w = y1 - y0, x1 - x0; v = np.linspace(1, 0, h)[:, None]; u = np.linspace(-1, 1, w)[None]; n = noise(h, w, 4, 3 if R == 'agave' else 5, 4, (1, .35)); c = np.array(c0, float) * (1 - v[..., None]) * .75 + np.array(c0, float) * v[..., None] * 1.0; c = c * (.78 + .44 * n[..., None]); band = np.abs(np.abs(u) - .5 - .06 * np.sin(v * 9)); c = c * (1 + .12 * (band < .05))[..., None]; e = smooth(np.abs(u) + 0 * v, .84, .93)[..., None]; c = c * (1 - e) + np.array(c1, float) * e; th = ((v * 26) % 1 < .16) & (np.abs(u) > .88); c = np.where(th[..., None], np.array([62, 34, 26]), c); c = np.where((v > .955)[..., None] + 0 * c > 0, np.array([44, 28, 24]), c); st = smooth(noise(h, w, 7, 9, 3), .66, .72)[..., None] * .5; c = c * (1 - st) + np.array([128, 116, 84]) * st; im.paste(Image.fromarray(np.dstack([np.clip(c, 0, 255), np.full((h, w), 255)]).astype(np.uint8)), (x0, SS - y1)); hi.paste(Image.fromarray((110 + 60 * n + 40 * e[..., 0]).clip(0, 255).astype(np.uint8)), (x0, SS - y1))
for R, k in (('boug', 0), ('boug2', 1)): # twigs, leaves, magenta bracts
    for _ in range(16): a = r.rand() * 6.3; p0 = px(R, .5 + .10 * math.cos(a), .5 + .10 * math.sin(a)); p1 = px(R, .5 + .42 * math.cos(a), .5 + .40 * math.sin(a)); D.line([p0, p1], fill=(74, 62, 40, 255), width=4)
    for _ in range(260):
        a = r.rand() * 6.3; q = r.rand() ** .55 * .43; u, v = .5 + q * math.cos(a), .5 + q * math.sin(a); x, y = px(R, u, v); l = 15 + 11 * r.rand(); t = r.rand() * 6.3; flower = r.rand() < (.62 if k == 0 else .45); c = jit((150, 34, 84) if flower else (66, 88, 44), 40); pts = [(x + l * math.cos(t), y + l * math.sin(t)), (x + l * .62 * math.cos(t + 1.3), y + l * .62 * math.sin(t + 1.3)), (x - l * .7 * math.cos(t), y - l * .7 * math.sin(t)), (x + l * .62 * math.cos(t - 1.3), y + l * .62 * math.sin(t - 1.3))]; D.polygon(pts, fill=c); D.line([pts[0], pts[2]], fill=jit([min(255, v_ * 1.3) for v_ in c[:3]], 8), width=2); Hd.polygon(pts, fill=80 + r.randint(120))
b = Image.open(src('palm_bark')).convert('RGB'); x0, y0, x1, y1 = [int(v * SS) for v in REG['bark']]; w, h = x1 - x0, y1 - y0; b = np.asarray(b.resize((w, w), Image.LANCZOS)).astype(np.float32)[:h]; g = b.mean(-1, keepdims=True); b = (g + (b - g) * .5) / g.mean() * np.array([104, 90, 72]); im.paste(Image.fromarray(np.dstack([b.clip(0, 255), np.full((h, w), 255)]).astype(np.uint8)), (x0, SS - y1)); hi.paste(Image.fromarray(g[..., 0].astype(np.uint8)), (x0, SS - y1))
x0, y0, x1, y1 = [int(v * SS) for v in REG['stem']]; im.paste(Image.new('RGBA', (x1 - x0, y1 - y0), (96, 82, 56, 255)), (x0, SS - y1))
a = np.asarray(im.resize((S, S), Image.BOX)).astype(np.float32) / 255; al = a[..., 3]; C = bleed(np.dstack([a[..., :3], (al > .35).astype(np.float32)]), 40); al = np.clip((al - .28) / .4, 0, 1); Image.fromarray((np.dstack([C, al]) * 255 + .5).astype(np.uint8), 'RGBA').save(f'{TEX}/Hs_Plants_C.png', optimize=True)
H = np.asarray(hi.resize((S, S), Image.BOX).filter(ImageFilter.GaussianBlur(.7))).astype(np.float32) / 255; dx = np.gradient(H, axis=1) * 3.2; dy = np.gradient(H, axis=0) * 3.2; n = np.dstack([-dx, dy, np.ones((S, S))]); n /= np.linalg.norm(n, axis=-1, keepdims=True); Image.fromarray(((n * .5 + .5) * 255 + .5).astype(np.uint8)).save(f'{TEX}/Hs_Plants_N.jpg', quality=93, subsampling=0); R_ = np.full((S, S), .62, np.float32); x0, y0, x1, y1 = [int(v * S) for v in REG['bark']]; R_[S - y1:S - y0, x0:x1] = .92; Image.fromarray((R_ * 255).astype(np.uint8)).resize((512, 512)).save(f'{TEX}/Hs_Plants_R.png'); print('leaves drawn', flush=True)
# ------------------------------------------------------------------------------------------------ shapes with picture places
surf('leaf', col=(90, 110, 70))
class Leaves:
    def __init__(s): s.p = []; s.u = []; s.n = []
    def quad(s, P4, U4, soft=None):
        p = [np.array(q, float) for q in P4]; n = np.cross(p[1] - p[0], p[3] - p[0])
        if soft is not None and np.dot(n, soft) < 0: p, U4 = p[::-1], U4[::-1]      # the front looks where the light normal looks
        n = n / (np.linalg.norm(n) + 1e-9) if soft is None else soft
        for t in ((0, 1, 2), (0, 2, 3)): s.p.append([p[i] for i in t]); s.u.append([U4[i] for i in t]); s.n.append([n if np.ndim(n) == 1 else n[i] for i in t])
    def unit(s, both=True):
        p, u, n = np.array(s.p), np.array(s.u), np.array(s.n); q = dict(p=p, u=u, n=n, set='Hs_Plants'); return put(q, back=both)
def uv(R, a, b): x0, y0, x1, y1 = REG[R]; return (x0 + (x1 - x0) * a, y0 + (y1 - y0) * b)
def frond3(L, base, yaw, pitch, l, w, droop, R='frond', seg=5, roll=.35, up=np.array([0, 1, 0.])):
    """a leaf that rises and bends down: two halves folded along the middle"""
    d = np.array([math.cos(yaw), 0, math.sin(yaw)]); sd = np.array([-math.sin(yaw), 0, math.cos(yaw)]); p = np.array(base, float); a = pitch; P_ = [p.copy()]; T_ = []
    for k in range(seg): t = d * math.cos(a) + up * math.sin(a); T_.append(t); p = p + t * l / seg; P_.append(p.copy()); a -= droop / seg * (.6 + .8 * k / seg)
    T_.append(T_[-1])
    for k in range(seg):
        n0, n1 = (np.cross(sd, T_[k]) * -1, np.cross(sd, T_[k + 1]) * -1); f0, f1 = k / seg, (k + 1) / seg
        for sx in (-1, 1): # leaflets stand up a little, light comes from above
            o0 = (sd * sx * math.cos(roll) + n0 * math.sin(roll)) * w / 2; o1 = (sd * sx * math.cos(roll) + n1 * math.sin(roll)) * w / 2; q = [P_[k], P_[k] + o0, P_[k + 1] + o1, P_[k + 1]]; ue = 0 if sx < 0 else 1; U = [uv(R, .5, f0), uv(R, ue, f0), uv(R, ue, f1), uv(R, .5, f1)]; m = up * .8 + d * .25 + sd * sx * .3; m = m / np.linalg.norm(m)
            if sx > 0: q = q[::-1]; U = U[::-1]
            L.quad(q, U, m)
def trunk(h, r0, r1, bend, n=9, seg=9, bulge=.25, mat=None):
    L = Leaves(); ring = []
    for k in range(seg + 1):
        t = k / seg; r = r0 + (r1 - r0) * t + bulge * math.exp(-(t / .07) ** 2) + (.10 * math.exp(-((t - 1) / .05) ** 2)); c = np.array([bend * t * t, h * t, bend * .4 * math.sin(t * 3)]); ring.append([(c + np.array([r * math.cos(2 * math.pi * i / n), 0, r * math.sin(2 * math.pi * i / n)]), np.array([math.cos(2 * math.pi * i / n), 0, math.sin(2 * math.pi * i / n)])) for i in range(n + 1)])
    for k in range(seg):
        for i in range(n):
            q = [ring[k][i], ring[k + 1][i], ring[k + 1][i + 1], ring[k][i + 1]]; v0 = (k % 3) / 3; v1 = v0 + 1 / 3; U = [uv('bark', i / n, v0), uv('bark', i / n, v1), uv('bark', (i + 1) / n, v1), uv('bark', (i + 1) / n, v0)]; P4 = [a for a, _ in q]; N4 = [b for _, b in q]
            for t in ((0, 1, 2), (0, 2, 3)): L.p.append([P4[j] for j in t]); L.u.append([U[j] for j in t]); L.n.append([N4[j] for j in t])
    return L, ring[-1][0][0] - np.array([ring[-1][0][0][0] - np.mean([a[0] for a, _ in ring[-1]]), 0, ring[-1][0][0][2] - np.mean([a[2] for a, _ in ring[-1]])])
def palm(name, h, r0, r1, bend, n, l, w, dead, note, seed):
    global r; r = np.random.RandomState(seed); T_, top = trunk(h, r0, r1, bend); F = Leaves()
    for i in range(n): t = i / n; yaw = i * 2.39996 + r.normal(0, .12); frond3(F, top + np.array([0, .1 + .5 * t, 0]), yaw, math.radians(8 + 66 * t + r.normal(0, 5)), l * (.86 + .2 * r.rand()), w, math.radians(96 - 26 * t))
    for i in range(dead): frond3(F, top + np.array([0, -.2 - .4 * r.rand(), 0]), i * 2.1 + r.rand(), math.radians(-38 - 22 * r.rand()), l * .62, w * .72, math.radians(38), 'dead', 4)
    M = Model(name, 'middle of the foot', note, kind='Wood', tags=['plant'], group='10 garden'); M.part('Trunk', T_.unit(False)); M.part('Leaves', F.unit(True), alpha=True); M.hinge('Leaves', tuple(top), (1, 0, 0), (-3, 3), 'wind'); M.solid((0, 4, 0), (r0 * 1.8, 8, r0 * 1.8)); M.write()
palm('PalmTall', 19.5, .82, .52, 1.6, 20, 7.8, 3.3, 7, 'tall palm, 26 high, bends a little', 3); palm('PalmYoung', 7.0, .95, .62, .5, 16, 6.4, 3.0, 5, 'young palm, 12 high', 9)
def agave(L, n, l, w, seed, base=(0, 0, 0)):
    global r; r = np.random.RandomState(seed); b = np.array(base, float)
    for i in range(n): # leaves with a hollow upper side and a round back: three sides
        t = i / n; yaw = i * 2.39996 + r.normal(0, .08); pit = math.radians(12 + 72 * t ** 1.1); ll = l * (1 - .38 * t) * (.92 + .16 * r.rand()); ww = w * (1 - .35 * t); R = 'agave' if r.rand() < .6 else 'agave2'; d = np.array([math.cos(yaw), 0, math.sin(yaw)]); sd = np.array([-math.sin(yaw), 0, math.cos(yaw)]); up = np.array([0, 1, 0.]); p = b + d * .16 * (1 - t) + up * (.10 + .32 * t); a = pit; seg = 4; prof = [.62, 1.0, .86, .50, .02]; row = []
        for k in range(seg + 1): q = d * math.cos(a) + up * math.sin(a); nn = up * math.cos(a) - d * math.sin(a); hw = ww * prof[k] / 2; row.append((p - sd * hw + nn * hw * .45, p - nn * hw * .12, p + sd * hw + nn * hw * .45, p - nn * hw * .75, nn, q)); p = p + q * ll / seg; a -= math.radians(9 if k < 2 else -6)
        for k in range(seg):
            A_, B_ = row[k], row[k + 1]; f0, f1 = k / seg, (k + 1) / seg; na, nb = A_[4], B_[4]
            for i0, i1, u0, u1, sg, sn in ((0, 1, 0, .5, 1, -1), (1, 2, .5, 1, 1, 1), (2, 3, 1, .5, -1, 1), (3, 0, .5, 0, -1, -1)):
                m0 = na * sg - sd * sn * sg * .5; m1 = nb * sg - sd * sn * sg * .5; m0, m1 = m0 / np.linalg.norm(m0), m1 / np.linalg.norm(m1); P4 = [A_[i0], A_[i1], B_[i1], B_[i0]]; U4 = [uv(R, u0, f0), uv(R, u1, f0), uv(R, u1, f1), uv(R, u0, f1)]; N4 = [m0, m0, m1, m1]; g = np.cross(P4[1] - P4[0], P4[3] - P4[0])
                if np.dot(g, m0) < 0: P4, U4, N4 = P4[::-1], U4[::-1], N4[::-1]
                for tt in ((0, 1, 2), (0, 2, 3)): L.p.append([P4[j] for j in tt]); L.u.append([U4[j] for j in tt]); L.n.append([N4[j] for j in tt])
for name, n, l, w, note, seed in (('AgaveBig', 30, 3.1, .92, 'big agave, 5.5 across', 4), ('AgaveSmall', 20, 1.6, .55, 'small agave, 3 across', 8)): L = Leaves(); agave(L, n, l, w, seed); M = Model(name, 'middle of the foot', note + '. Hard leaves, no alpha', kind='Plant', tags=['plant'], group='10 garden'); M.part('Leaves', L.unit(False)); M.solid((0, l * .3, 0), (l * .8, l * .6, l * .8)); M.write()
def bush(name, w, h, d, n, note, seed, hang):
    global r; r = np.random.RandomState(seed); L = Leaves()
    for i in range(n):
        x = (r.rand() - .5) * w; y = h * (r.rand() ** .8); z = d * (.15 + .85 * r.rand()) * (1 - .4 * abs(y / h - .6)); q = 1.05 + .7 * r.rand(); a = r.normal(0, .5); b = r.normal(-.25, .35); X = np.array([math.cos(a), 0, math.sin(a)]) * q; Y = np.array([math.sin(a) * math.sin(b), math.cos(b), -math.cos(a) * math.sin(b)]) * q; c = np.array([x, y - hang, z]); t = r.rand() * 6.3; U_ = X * math.cos(t) + Y * math.sin(t); V_ = Y * math.cos(t) - X * math.sin(t); R = 'boug' if r.rand() < .55 else 'boug2'; m = np.array([x / w * .8, .55, .75]); m /= np.linalg.norm(m); P4 = [c - U_ - V_, c + U_ - V_, c + U_ + V_, c - U_ + V_]; U4 = [uv(R, 0, 0), uv(R, 1, 0), uv(R, 1, 1), uv(R, 0, 1)]
        if np.cross(P4[1] - P4[0], P4[3] - P4[0])[2] < 0: P4, U4 = P4[::-1], U4[::-1]
        L.quad(P4, U4, m)
    M = Model(name, 'upper edge of the wall, middle (+z = away from the wall)' if hang else 'middle of the foot, at the wall', note, kind='Plant', tags=['plant'], group='10 garden', attrs={'NoCollide': True}); M.part('Leaves', L.unit(True), alpha=True); M.write()
bush('Bougainvillea', 9.0, 5.2, 1.6, 64, 'red flowers that hang over the garden wall, 10 long', 5, 3.6); bush('BougainvilleaSmall', 4.2, 3.4, 1.2, 28, 'red flowers, smaller piece for a gate pillar or balcony', 12, 2.2)
# in pots (the pot itself is PotBig / PotSmall of yard.py)
L = Leaves(); r = np.random.RandomState(2)
for i in range(11): frond3(L, (.05 * math.cos(i), 1.75, .05 * math.sin(i)), i * 2.39996, math.radians(80 - 5.2 * i), 3.7 * (.85 + .25 * r.rand()), 1.7, math.radians(70), 'frond', 4)
M = Model('PlantPalm', 'middle of the foot of PotBig', 'leaves of a room palm, put it into PotBig: together 5.5 high', kind='Plant', tags=['plant'], group='10 garden', attrs={'NoCollide': True}); M.part('Leaves', L.unit(True), alpha=True); M.write()
L = Leaves(); agave(L, 18, 1.35, .46, 6, (0, .95, 0)); M = Model('PlantAgave', 'middle of the foot of PotSmall', 'small agave, put it into PotSmall', kind='Plant', tags=['plant'], group='10 garden'); M.part('Leaves', L.unit(False)); M.write()
