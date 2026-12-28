"""M6_Hedge (opaque leaves, repeats every 10 studs) and M6_Green (alpha: pine sprays, box twigs, bark): clipped hedges and three pines for the hill"""
from mk import *
reset(); r = np.random.RandomState(11)
def jit(c, a): return tuple(int(max(0, min(255, v * (1 + a * (r.rand() - .5)) + r.normal(0, 3)))) for v in c)
def leafpoly(x, y, l, w, a): # blunt oval leaf of the box tree
    c, s = math.cos(a), math.sin(a); return [(x + l * u * c - w * v * s, y + l * u * s + w * v * c) for u, v in ((-.5, 0), (-.25, .42), (.15, .5), (.42, .3), (.5, 0), (.42, -.3), (.15, -.5), (-.25, -.42))]
def hedge(S=2048):
    im = Image.new('RGB', (S, S), (16, 20, 13)); nm = Image.new('RGB', (S, S), (128, 128, 200)); D = ImageDraw.Draw(im); N = ImageDraw.Draw(nm); L = 7; cl = wrap(S, S, 6, 5)
    for k in range(L): # from deep dark ones to the light ones outside
        t = k / (L - 1); n = 9000 if k < 3 else 6500
        for _ in range(n):
            x, y = r.rand() * S, r.rand() * S; c0 = cl[int(y), int(x)]
            if k >= 3 and r.rand() > .35 + 1.1 * c0 * (1.1 - .4 * t): continue
            a = r.rand() * 6.3; l = 40 * (.75 + .5 * r.rand()); w = l * .56; b = (.30 + .78 * t) * (.72 + .56 * c0); q = r.rand(); base = (52, 68, 42) if q < .80 else (68, 82, 48) if q < .97 else (92, 80, 52); col = jit([v * b for v in base], .2); nx, ny = r.normal(0, .42), r.normal(0, .42); nn = np.array([nx, ny, 1]); nn /= np.linalg.norm(nn); nc = tuple(int(v * 127 + 128) for v in nn)
            for ox in ((0, S) if x < 60 else (0, -S) if x > S - 60 else (0,)):
                for oy in ((0, S) if y < 60 else (0, -S) if y > S - 60 else (0,)):
                    p = leafpoly(x + ox, y + oy, l, w, a); sh = [(u + 3, v + 5) for u, v in p]; D.polygon(sh, fill=tuple(int(v * .32) for v in col)); D.polygon(p, fill=col); N.polygon(p, fill=nc); D.line([p[0], p[4]], fill=tuple(min(255, int(v * 1.28)) for v in col), width=2)
    c = np.asarray(im.resize((1024, 1024), Image.LANCZOS)).astype(np.float32) / 255; n = np.asarray(nm.resize((1024, 1024), Image.LANCZOS)).astype(np.float32) / 255; save3('M6_Hedge', c, n, np.full((1024, 1024), .62, np.float32) + (c.mean(-1) - .2) * -.3)
SS = 2048; REG = dict(spray=(0, .5, .42, 1), spray2=(.42, .5, .84, 1), tuft=(0, 0, .30, .5), dead=(.30, 0, .58, .5), box=(.58, .25, .84, .5), box2=(.58, 0, .84, .25), bark=(.86, 0, 1, 1))
def px(R, u, v): x0, y0, x1, y1 = REG[R]; return ((x0 + (x1 - x0) * u) * SS, (1 - (y0 + (y1 - y0) * v)) * SS)
def green():
    im = Image.new('RGBA', (SS, SS), (40, 50, 36, 0)); hi = Image.new('L', (SS, SS), 110); D = ImageDraw.Draw(im); H = ImageDraw.Draw(hi)
    def needles(R, pts, l, n, col, tip, w=3): # needles stand round a twig, longer in the middle, all lean forward
        for i in range(n):
            t = i / n * (len(pts) - 1); k = min(int(t), len(pts) - 2); f = t - k; x = pts[k][0] * (1 - f) + pts[k + 1][0] * f; y = pts[k][1] * (1 - f) + pts[k + 1][1] * f; d = math.atan2(pts[k + 1][1] - pts[k][1], pts[k + 1][0] - pts[k][0])
            for sg in (-1, 1): a = d + sg * math.radians(24 + 34 * r.rand()) ; q = l * (.7 + .5 * r.rand()) * (1 - .35 * abs(i / n - .55)); m = r.rand(); c = jit([u * (1 - m) + v * m for u, v in zip(col, tip)], .35); D.line([(x, y), (x + q * math.cos(a), y + q * math.sin(a))], fill=c + (255,), width=w); H.line([(x, y), (x + q * math.cos(a), y + q * math.sin(a))], fill=90 + r.randint(130), width=w)
    def spray(R, col, tip, n=9, dens=60, bare=0): # a branch seen from above: foot at the lower edge, side twigs with bunches
        P = [px(R, .5 + .03 * math.sin(4 * t), .02 + .90 * t) for t in np.linspace(0, 1, 12)]; D.line(P, fill=(74, 60, 48, 255), width=13); tw = []
        for i in range(n):
            t = .16 + .80 * i / n
            for sg in (-1, 1): a = math.radians(48 - 16 * t + r.normal(0, 6)) * sg; l = (.40 * math.sin(math.pi * min(1, .28 + .66 * t)) + .06) * (.85 + .3 * r.rand()); tw.append([px(R, .5 + .03 * math.sin(4 * t) + l * math.sin(a) * s * (1 - .08 * s), .02 + .90 * t + l * math.cos(a) * s * .82) for s in np.linspace(0, 1, 6)])
        tw.append(P[7:]); [D.line(q, fill=(82, 66, 50, 255), width=7) for q in tw]
        for k in range(2):
            for q in tw:
                if r.rand() < bare: continue
                e = .62 if k == 0 else 1.0; needles(R, q[1:] if len(q) > 3 else q, 74, dens, [v * e for v in col], [v * e for v in tip])
    spray('spray', (44, 66, 50), (92, 112, 74)); spray('spray2', (40, 60, 50), (84, 106, 76), n=7, dens=52); spray('dead', (104, 82, 54), (136, 112, 76), n=6, dens=30, bare=.35)
    cs = sorted([(r.rand() ** .6 * .33, r.rand() * 6.3) for _ in range(26)], key=lambda q: -q[0])
    for j, (cr, ca) in enumerate(cs): # many small bunches, dark ones behind
        cx, cy = .5 + cr * math.cos(ca), .5 + cr * math.sin(ca) * .92; e = .55 + .5 * j / 26; D.line([px('tuft', .5, .5), px('tuft', cx, cy)], fill=(70, 58, 46, 255), width=5)
        for i in range(70): a = r.rand() * 6.3; q = .155 * (.6 + .4 * r.rand()); m = r.rand(); c = jit([(u * (1 - m) + v * m) * e for u, v in zip((48, 72, 52), (102, 124, 80))], .3); p0, p1 = px('tuft', cx, cy), px('tuft', cx + q * math.cos(a), cy + q * math.sin(a) * .95); D.line([p0, p1], fill=c + (255,), width=4); H.line([p0, p1], fill=80 + r.randint(140), width=4)
    for R, n in (('box', 150), ('box2', 110)): # twigs that stick out of the clipped hedge
        for sg in (-.8, -.35, 0, .4, .85):
            p = [px(R, .5 + sg * .42 * t, .02 + (.90 - .2 * abs(sg)) * t) for t in np.linspace(0, 1, 7)]; D.line(p, fill=(70, 60, 40, 255), width=5)
            for i in range(n // 5): t = .12 + .88 * r.rand(); a = r.rand() * 6.3; x, y = px(R, .5 + sg * .42 * t, .02 + (.90 - .2 * abs(sg)) * t); l = 44 * (.75 + .5 * r.rand()); c = jit([v * (.6 + .5 * t) for v in ((54, 70, 43) if r.rand() < .8 else (70, 84, 50))], .3); q = leafpoly(x + .42 * l * math.cos(a), y + .42 * l * math.sin(a), l, l * .56, a); D.polygon(q, fill=c + (255,)); H.polygon(q, fill=90 + r.randint(120)); D.line([q[0], q[4]], fill=tuple(min(255, int(v * 1.25)) for v in c) + (255,), width=2)
    a = np.asarray(im.resize((1024, 1024), Image.BOX)).astype(np.float32) / 255; al = a[..., 3]; C = bleed(np.dstack([a[..., :3] / np.maximum(al, .2)[..., None] if 0 else a[..., :3], (al > .5).astype(np.float32)]), 40); al = np.clip((al - .22) / .4, 0, 1); h = np.asarray(hi.resize((1024, 1024), Image.BOX).filter(ImageFilter.GaussianBlur(.7))).astype(np.float32) / 255
    N = np.dstack([-np.gradient(h, axis=1) * 3, np.gradient(h, axis=0) * 3, np.ones_like(h)]); N = N / np.linalg.norm(N, axis=-1, keepdims=True) * .5 + .5; R_ = np.full(h.shape, .68, np.float32)
    x0, y0, x1, y1 = [int(round(v * 1024)) for v in REG['bark']]; w, hh = x1 - x0, y1 - y0; b = L_(pic('pine_bark', 'diff', 1024)); d = pic('pine_bark', 'disp', 1024, 'L'); g = b.mean(-1, keepdims=True); b = (g + (b - g) * .22) / g.mean() * L_(np.float32(np.array([88, 80, 73]) / 255)); k = 256; f = lambda q: np.asarray(Image.fromarray((np.clip(q, 0, 1) * 255).astype(np.uint8)).resize((w, k), Image.LANCZOS)).astype(np.float32) / 255; t = lambda q: np.concatenate([q] * 4, 0)[:hh]; bn = normal(d, 5) # bark repeats four times up the trunk
    C[1024 - y1:1024 - y0, x0:x1] = t(f(S_(b))); al[1024 - y1:1024 - y0, x0:x1] = 1; N[1024 - y1:1024 - y0, x0:x1] = t(f(bn)); R_[1024 - y1:1024 - y0, x0:x1] = .88; save3('M6_Green', np.dstack([C, al]).astype(np.float32), N, R_)
if 'nopic' not in sys.argv: hedge(); green()
# ------------------------------------------------------------------------------------------------ leaves with places on the picture
class Cards:
    def __init__(s): s.p = []; s.u = []; s.n = []
    def quad(s, P4, U4, n4): # n4 = one soft normal for every corner
        g = np.cross(P4[1] - P4[0], P4[3] - P4[0]); 
        for t in ((0, 1, 2), (0, 2, 3)): s.p.append([P4[i] for i in t]); s.u.append([U4[i] for i in t]); s.n.append([n4[i] for i in t])
    def unit(s, both=True): q = soup(s.p, s.u, s.n, 'M6_Green'); return dict(p=np.concatenate([q['p'], q['p'][:, ::-1]]), u=np.concatenate([q['u'], q['u'][:, ::-1]]), n=np.concatenate([q['n'], q['n'][:, ::-1]]), set='M6_Green') if both else q
def uv(R, a, b): x0, y0, x1, y1 = REG[R]; return (x0 + (x1 - x0) * a, y0 + (y1 - y0) * b)
nz = lambda v: np.asarray(v, float) / (np.linalg.norm(v) + 1e-9)
V3 = lambda *a: np.array(a, float)
# ---- hedges: a box with round upper edges, clipped by hand: soft waves, straight where two pieces meet
def bump(p, seed): x, y, z = p; return .5 * math.sin(x * 1.9 + seed) * math.sin(y * 1.7 + 2.1 * z + seed * 2) + .35 * math.sin(x * 3.7 + z * 3.1 + y * 2.9 + seed * 3) + .25 * math.sin(x * .8 + seed * 5 + z)
def hedge_piece(name, lo, hi, H, faces, joins, note, pivot, solid, seed, nu=9, nv=4, twigs=40):
    """lo, hi = (x, z) corners; faces that are closed: 'X' 'x' 'Z' 'z'; joins = sides where another piece follows (no waves there)"""
    R0 = .42; cx, cz = (lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2; r = np.random.RandomState(seed)
    def shape(p):
        x, y, z = p; q = V3(min(hi[0] - R0, x) if 'X' in faces else x, min(H - R0, y), z); q[0] = max(lo[0] + R0, q[0]) if 'x' in faces else q[0]; q[2] = min(hi[1] - R0, q[2]) if 'Z' in faces else q[2]; q[2] = max(lo[1] + R0, q[2]) if 'z' in faces else q[2]
        d = V3(x, y, z) - q; n = nz(d) if np.linalg.norm(d) > 1e-6 else V3(0, 1, 0); f = 1.0
        for j in joins: e = {'X': hi[0] - x, 'x': x - lo[0], 'Z': hi[1] - z, 'z': z - lo[1]}[j]; f = min(f, max(0, e) / .9)
        foot = .16 * max(0, 1 - y / .9) ** 2; o = q + n * min(np.linalg.norm(d), R0) if np.linalg.norm(d) > 1e-6 else V3(x, y, z); return o + n * .10 * bump((x, y, z), seed) * f - V3(n[0], 0, n[2]) * foot, n
    P, U, N = [], [], []
    def sheet(fn, a, b, guv):
        g = [[fn(i / a, j / b) for i in range(a + 1)] for j in range(b + 1)]
        for j in range(b):
            for i in range(a):
                q = [g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]; s_ = [shape(p) for p in q]
                for t in ((0, 1, 2), (0, 2, 3)): P.append([s_[k][0] for k in t]); N.append([s_[k][1] for k in t]); U.append([guv(q[k]) for k in t])
    hx, hz = hi[0] - lo[0], hi[1] - lo[1]; ny = [0, .28, .6, .87, 1.0] if H < 5 else [0, .14, .34, .56, .78, .94, 1.0]; b = len(ny) - 1; Y = lambda v: H * ny[int(round(v * b))]; au = max(2, round(hx / 1.12)); aw = max(2, round(hz / .75))
    if 'Z' in faces: sheet(lambda u, v: (lo[0] + hx * u, Y(v), hi[1]), au, b, lambda p: (p[0] / 10, p[1] / 10))
    if 'z' in faces: sheet(lambda u, v: (hi[0] - hx * u, Y(v), lo[1]), au, b, lambda p: (-p[0] / 10 + .37, p[1] / 10))
    if 'X' in faces: sheet(lambda u, v: (hi[0], Y(v), hi[1] - hz * u), aw, b, lambda p: (-p[2] / 10 + .11, p[1] / 10))
    if 'x' in faces: sheet(lambda u, v: (lo[0], Y(v), lo[1] + hz * u), aw, b, lambda p: (p[2] / 10 + .61, p[1] / 10))
    sheet(lambda u, v: (lo[0] + hx * u, H, hi[1] - hz * v), au, max(4, aw), lambda p: (p[0] / 10, .3 + H / 10 - p[2] / 10)); C = Cards()
    for i in range(twigs): # twigs that the shears missed
        k = r.rand(); on = [f for f in faces]; x, z = lo[0] + hx * r.rand(), lo[1] + hz * r.rand()
        if k < .42: p, n = shape((x, H, z)); up = nz(V3(r.normal(0, .5), 1, r.normal(0, .5)))
        else:
            f = on[r.randint(len(on))]; y = H * (.10 + .88 * r.rand() ** .7); p, n = shape((hi[0] if f == 'X' else lo[0] if f == 'x' else x, y, hi[1] if f == 'Z' else lo[1] if f == 'z' else z)); up = nz(n * .8 + V3(r.normal(0, .3), .75, r.normal(0, .3)))
        sd = nz(np.cross(up, V3(r.normal(), r.normal(), r.normal()))); l = .40 + .30 * r.rand(); w = l * 1.2; b0 = p - up * l * .42; R = 'box' if r.rand() < .5 else 'box2'; C.quad([b0 - sd * w / 2, b0 + sd * w / 2, b0 + sd * w / 2 + up * l, b0 - sd * w / 2 + up * l], [uv(R, .04, .02), uv(R, .96, .02), uv(R, .96, .98), uv(R, .04, .98)], [nz(n + up * .4)] * 4)
    M = Model(name, pivot, note, kind='Plant', tags=['cover', 'plant'], group=G2); M.part('Leaves', soup(P, U, N, 'M6_Hedge')); M.part('Twigs', C.unit(), alpha=True); M.solid(*solid); M.write()
TX = 'middle of the foot, long side along x'
for t, H, w, s0 in (('Low', 3.2, 1.3, 3), ('Tall', 7.0, 1.5, 8)):
    hedge_piece('Hedge' + t, (-5, -w), (5, w), H, 'Zz', 'Xx', 'clipped box hedge, 10 long, %.1f high, %.1f thick. Pieces meet without a gap' % (H, 2 * w), TX, ((0, H / 2, 0), (10, H, 2 * w - .2)), s0, twigs=56 if H < 5 else 90)
    hedge_piece('Hedge' + t + 'Corner', (-w, -w), (w, w), H, 'XZxz', '', 'corner block: straight pieces come from -x and from -z (middle of the straight piece 5 + %.1f away)' % w, 'middle of the foot', ((0, H / 2, 0), (2 * w - .1, H, 2 * w - .1)), s0 + 1, twigs=22 if H < 5 else 40)
    hedge_piece('Hedge' + t + 'End', (0, -w), (w, w), H, 'XZz', 'x', 'round end, set it where the straight piece stops; turn it for the other end', 'end of the straight piece, on the ground; goes to +x', ((w / 2, H / 2, 0), (w, H, 2 * w - .2)), s0 + 2, twigs=14 if H < 5 else 26)
# ---- pines
def trunk(C, path, rad, n=7, rep=5.0):
    R_ = [[(p + V3(q * math.cos(2 * math.pi * i / n), 0, q * math.sin(2 * math.pi * i / n)), V3(math.cos(2 * math.pi * i / n), 0, math.sin(2 * math.pi * i / n))) for i in range(n + 1)] for p, q in zip(path, rad)]; y = 0
    for k in range(len(path) - 1):
        for i in range(n): v0 = .25 * (k % 4); q = [R_[k][i], R_[k + 1][i], R_[k + 1][i + 1], R_[k][i + 1]]; U = [uv('bark', .02 + .96 * a / n, v0 + b) for a, b in ((i, 0), (i, .25), (i + 1, .25), (i + 1, 0))]; C.quad([a for a, _ in q], U, [b for _, b in q])
def limb(C, a, b, ra, rb, n=4): # bare branch
    d = nz(b - a); x = nz(np.cross(d, V3(0, 1, .01))); y = np.cross(x, d); f = lambda c, q: [(c + x * math.cos(2 * math.pi * i / n) * q + y * math.sin(2 * math.pi * i / n) * q, x * math.cos(2 * math.pi * i / n) + y * math.sin(2 * math.pi * i / n)) for i in range(n + 1)]; A_, B_ = f(a, ra), f(b, rb)
    for i in range(n): q = [A_[i], A_[i + 1], B_[i + 1], B_[i]]; C.quad([p for p, _ in q], [uv('bark', .3 + .1 * i, .01), uv('bark', .4 + .1 * i, .01), uv('bark', .4 + .1 * i, .24), uv('bark', .3 + .1 * i, .24)], [m for _, m in q])
def bough(C, foot, yaw, pitch, l, w, droop, mid, R='spray', roll=0.0, seg=2):
    """a spray of needles, bent downwards, folded along the middle like a low roof"""
    d = V3(math.cos(yaw), 0, math.sin(yaw)); sd = V3(-math.sin(yaw), 0, math.cos(yaw)); p = np.array(foot, float); a = pitch; row = []
    for k in range(seg + 1): t = d * math.cos(a) + V3(0, math.sin(a), 0); up = nz(np.cross(sd, t) * -1); s_ = nz(sd * math.cos(roll) + up * math.sin(roll)); row.append((p.copy(), s_, up)); p = p + t * l / seg; a -= droop / seg
    for k in range(seg):
        (p0, s0, u0), (p1, s1, u1) = row[k], row[k + 1]; f0, f1 = k / seg, (k + 1) / seg
        for sx in (-1, 1):
            q = [p0, p0 + s0 * sx * w / 2 - u0 * w * .13, p1 + s1 * sx * w / 2 - u1 * w * .13, p1]; ue = .5 + .5 * sx; U = [uv(R, .5, f0), uv(R, ue, f0), uv(R, ue, f1), uv(R, .5, f1)]; N = [nz(nz(c - mid) * .8 + V3(0, .7, 0)) for c in q]
            if sx < 0: q, U, N = q[::-1], U[::-1], N[::-1]
            C.quad(q, U, N)
def parts_(M, name, u, **k):
    """no mesh may be longer than 20.48: long ones are cut in the middle"""
    p = u['p'].reshape(-1, 3); d = p.max(0) - p.min(0); a = int(np.argmax(d))
    if d[a] <= 20.4: M.part(name, u, **k); return [name]
    m = u['p'].mean(1)[:, a]; h = m > (p[:, a].max() + p[:, a].min()) / 2; [M.part(name + n, {c: (v[q] if c != 'set' else v) for c, v in u.items()}, **k) for n, q in (('', ~h), ('Top', h))]; return [name, name + 'Top']
def tuft(C, c, size, mid, k=2, yaw=0):
    """bunches of needles that stand upright: fill the crown from the side"""
    for i in range(k):
        y = yaw + math.pi * i / k; x = V3(math.cos(y), .15 * math.sin(yaw * 3 + i), math.sin(y)) * size / 2; u = nz(V3(.25 * math.sin(yaw * 5), 1, .25 * math.cos(yaw * 7 + i))) * size * .36; q = [c - x - u, c + x - u, c + x + u, c - x + u]; C.quad(q, [uv('tuft', 0, 0), uv('tuft', 1, 0), uv('tuft', 1, 1), uv('tuft', 0, 1)], [nz(nz(p - mid) * .8 + V3(0, .7, 0)) for p in q])
def pine(name, note, H, r0, r1, bend, fn, solid, seed):
    global r; r = np.random.RandomState(seed); T = Cards(); L = Cards(); K = 8; path = [V3(bend[0] * t * t + .35 * math.sin(t * 5 + seed) * t, H * t, bend[1] * t * t + .3 * math.sin(t * 4) * t) for t in np.linspace(0, 1, K + 1)]; rad = [r0 * 1.45] + [r0 + (r1 - r0) * t for t in np.linspace(0, 1, K + 1)][1:]; path.insert(1, path[0] * .85 + path[1] * .15); rad.insert(1, r0); trunk(T, path, rad); at_ = lambda t: np.array([np.interp(t, np.linspace(0, 1, K + 1), [q[i] for q in [path[0]] + path[2:]]) for i in range(3)]); fn(T, L, at_, H); M = Model(name, 'middle of the foot', note, kind='Wood', tags=['plant'], group=G2); parts_(M, 'Trunk', T.unit(False)); w = parts_(M, 'Needles', L.unit(), alpha=True); M.hinge('Needles', at_(.5).tolist(), (1, 0, 0), (-1.5, 1.5), 'wind', **({'with': w[1:]} if w[1:] else {})); M.solid((0, solid[1] / 2, 0), (solid[0], solid[1], solid[0])); M.write()
def tall(T, L, at_, H): # bare trunk with stumps, pads of needles higher up, longer on the side away from the sea wind
    for i in range(5): t = .20 + .06 * i; y = i * 2.4 + 1; d = V3(math.cos(y), .15 - .1 * i, math.sin(y)); limb(T, at_(t), at_(t) + d * (1.2 + .5 * i), .13, .03)
    n = 26
    for i in range(n):
        t = .44 + .53 * i / n; yaw = i * 2.39996 + r.normal(0, .2); l = (8.2 * (1 - (t - .44) / .60) ** .75 + 1.4) * (.8 + .35 * r.rand()) * (1 + .22 * math.cos(yaw - .6)); a = math.radians(4 + 34 * (t - .44) / .5 + r.normal(0, 6)); f = at_(t); e = f + V3(math.cos(yaw) * math.cos(a), math.sin(a), math.sin(yaw) * math.cos(a)) * l * .45; l > 3.5 and limb(T, f, e, .16, .06, 3); bough(L, e - (e - f) * .55, yaw, a, l * .82, l * .74, math.radians(38), at_(t) - V3(0, 3, 0), 'spray' if i % 2 else 'spray2'); i % 2 == 0 and bough(L, e - (e - f) * .2, yaw + .55, a + .30, l * .55, l * .55, math.radians(30), at_(t) - V3(0, 3, 0), 'spray2', roll=.4)
        tuft(L, e + V3(0, .1, 0), min(4.2, l * .52), at_(t) - V3(0, 3, 0), 2, yaw); i % 3 and tuft(L, f + (e - f) * .45, min(4.2, l * .5), at_(t) - V3(0, 3, 0), 1, yaw + .8)
    for k in range(3): bough(L, at_(.96), k * 2.1, math.radians(66), 3.6, 2.8, math.radians(20), at_(.8), 'spray2')
    for k in range(3): bough(L, at_(.36 + .04 * k), k * 2.2 + 1, math.radians(-12), 4.2, 3.0, math.radians(40), at_(.5), 'dead')
def umbrella(T, L, at_, H):
    top = at_(1.0)
    for i in range(9): # arms that carry the flat crown
        y = i * 2.39996; l = 5.0 + 2.4 * r.rand(); f = at_(.60 + .035 * i); e = f + V3(math.cos(y) * l, top[1] - f[1] - .5 + 1.2 * r.rand(), math.sin(y) * l) * .92; m = (f + e) / 2 + V3(0, -.7, 0); limb(T, f, m, .24, .16, 4); limb(T, m, e, .16, .07, 3)
        for k in range(3): bough(L, e + V3(0, .2 + .5 * r.rand(), 0) - V3(math.cos(y), 0, math.sin(y)) * 1.6, y + (k - 1) * .95, math.radians(20 + 8 * r.rand()), 5.2, 4.6, math.radians(58), top - V3(0, 5, 0), 'spray' if k % 2 else 'spray2')
        tuft(L, e + V3(math.cos(y), .3, math.sin(y)), 4.6, top - V3(0, 5, 0), 2, y); tuft(L, e - V3(math.cos(y) * 1.4, .1, math.sin(y) * 1.4), 4.4, top - V3(0, 5, 0), 2, y + .7)
        bough(L, e - V3(0, .5, 0), y + 1.6, math.radians(4), 4.0, 3.8, math.radians(40), top - V3(0, 5, 0), 'spray2', roll=.3)
    for k in range(7): bough(L, top + V3(0, .2, 0), k * .9, math.radians(40 - 8 * (k % 3)), 6.0, 5.0, math.radians(62), top - V3(0, 6, 0), 'spray' if k % 2 else 'spray2')
def young(T, L, at_, H):
    for j in range(9):
        t = .09 + .84 * (j / 9) ** .95; l = 5.0 * (1 - t) ** .8 + .7; n = 6 if j < 6 else 5
        for i in range(n): y = 2 * math.pi * (i + .5 * (j % 2)) / n + r.normal(0, .12); bough(L, at_(t), y, math.radians(12 + 26 * t + r.normal(0, 4)), l * (.88 + .24 * r.rand()), l * .80, math.radians(44), at_(t) - V3(0, 2, 0), 'spray' if (i + j) % 2 else 'spray2')
        j < 8 and tuft(L, at_(t + .04), l * 1.15, at_(t) - V3(0, 2, 0), 2, j * .8)
    for k in range(2): bough(L, at_(.92), k * 1.6, math.radians(84), 2.6, 1.6, 0.05, at_(.5), 'spray2')
pine('PineTall', 'tall pine, 42 high: bare trunk with stumps, crown leans away from the wind', 40, .95, .22, (1.6, .8), tall, (1.7, 14), 5)
pine('PineUmbrella', 'flat crown on a leaning trunk, 28 high', 25, .85, .42, (4.2, -1.5), umbrella, (1.6, 10), 21)
pine('PineYoung', 'young pine, 16 high, green down to the ground: hides a man', 15.5, .38, .06, (.3, .2), young, (.9, 12), 33)
