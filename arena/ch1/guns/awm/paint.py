"""awm/paint.py: the surfaces of the rifle. Whose wear is it: somebody practised with it for three years on a floor, hardly ever fired it, and carried it in a case.
So the bolt is polished bright by thousands of pulls, its knob, the grip and the cheek piece shine from skin, the underside of the fore-end is pale from parapets and sandbags,
while barrel and scope are nearly clean: only edges, the marks of the rings and a little soot at the brake."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "kit"))
from paint import *

Y = lambda px: (px - 1130) * 0.395  # points of the traced photo -> mm
Z = lambda py: (25 - py) * 0.395
YD = lambda x: Y(1.483 * x - 1660)
ZD = lambda y: Z(1.483 * y - 330)
STEEL, RUST = col(0.50, 0.50, 0.515), col(0.19, 0.095, 0.048)
DUST, PALE = col(0.155, 0.140, 0.112), col(0.235, 0.225, 0.200)


def poly(y, z, pts):  # inside of an outline, and how far from its border (mm, + = inside)
    p = np.array(pts, np.float32)
    ins, d = np.zeros(len(y), bool), np.full(len(y), 1e9, np.float32)
    for i in range(len(p)):
        a, b = p[i], p[(i + 1) % len(p)]
        ins ^= ((a[1] > z) != (b[1] > z)) & (y < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1] + 1e-9) + a[0])
        t = np.clip(((y - a[0]) * (b[0] - a[0]) + (z - a[1]) * (b[1] - a[1])) / ((b - a) ** 2).sum(), 0, 1)
        d = np.minimum(d, np.hypot(y - a[0] - t * (b[0] - a[0]), z - a[1] - t * (b[1] - a[1])))
    return np.where(ins, d, -d)


def metal(s, m, base, sheet, uv, met=0.45, rough=0.44, edge=1.0, bright=STEEL, seed=0, dust=0.4, worn=0.0, lines=None):
    """black steel or aluminium: a thin coat, bare where it is touched most"""
    fin, mid, big = s.fbm(1.5, 81 + seed, 3), s.fbm(0.30, 91 + seed), s.fbm(0.045, 71 + seed)
    soft, deep = sheet.at(*uv)
    e = np.maximum(s.e1 * 0.95, s.e2 * 0.60) * edge
    bare = np.clip(np.maximum(ss(0.46, 0.80, e + (mid - 0.5) * 0.75 + (fin - 0.5) * 0.45 + worn), deep * (0.45 + 0.6 * fin)), 0, 1)
    streak = s.noise(0.9, 31 + seed, (1, 0.05, 1)) - 0.5 if lines is None else lines
    c = tone(col(*base), (big - 0.5) * 0.45, (mid - 0.5) * 0.40, (fin - 0.5) * 0.30, streak * 0.25)
    c = mix(c, col(*base) * 2.4 + 0.02, np.clip(soft * 0.55 + e * 0.25, 0, 1))
    c = mix(c, tone(bright, (fin - 0.5) * 0.35, streak * 0.4), bare)
    du = ss(0.40, 0.95, s.gap * 1.15 + (mid - 0.5) * 0.5) * dust
    c = mix(c, DUST * 0.75, du)
    r = rough + (big - 0.5) * 0.14 + (fin - 0.5) * 0.16 - soft * 0.06 + du * 0.22
    r = r * (1 - bare) + (0.30 + (fin - 0.5) * 0.12) * bare
    s.put(m, c * (0.62 + 0.38 * s.ao)[:, None], r, np.clip(met + (1 - met) * bare - du * 0.5, 0, 1), -0.015 * soft - 0.045 * deep - 0.015 * bare + 0.012 * (fin - 0.5))
    return bare


def awm_a():  # set A: stock, bolt, magazine
    s = Surface("awm", "AWM_A")
    sheet = Sheet(180, 90, 5)
    sheet.draw(1500, (1.5, 9), 0, 22, (0.09, 0.14), (0.10, 0.38)).draw(420, (1, 5), 70, 40, (0.09, 0.14), (0.08, 0.30)).draw(26, (4, 16), 4, 14, (0.09, 0.16), (0.35, 0.85), True)
    m = s.part == "Stock"
    fin, mid, big = s.fbm(1.1, 1, 3), s.fbm(0.22, 11), s.fbm(0.035, 21)
    soft, deep = sheet.at(s.y + 450, s.z + s.x * 0.6 + 170)
    side = ss(0.45, 0.8, s.nx)
    grain = s.cells(0.62, 3)  # moulded grain, bumps of 1.6 mm
    # the two fields with a rough pattern: where the fingers close around the grip, and along the fore-end
    grip = poly(s.y, s.z, [(Y(a), Z(b)) for a, b in [(1236, 268), (1290, 262), (1306, 300), (1330, 352), (1352, 392), (1300, 400), (1258, 392), (1250, 330)]])
    fore = poly(s.y, s.z, [(Y(a), Z(b)) for a, b in [(150, 101), (165, 95), (548, 95), (566, 101), (572, 113), (566, 126), (548, 131), (165, 131), (150, 126), (144, 113)]])
    field = np.maximum(ss(0, 0.9, grip), ss(0, 0.9, fore)) * side
    rim = np.maximum(ss(1.3, 0.25, np.abs(grip + 0.2)), ss(1.3, 0.25, np.abs(fore + 0.2))) * side
    d = 2.9  # lozenges, 2.9 mm wide, slightly longer along the gun
    a, b = s.y / (d * 1.25) + s.z / d, s.y / (d * 1.25) - s.z / d
    stud = np.clip(np.minimum(np.abs(((a) % 1) - 0.5), np.abs(((b) % 1) - 0.5)) * 2.6, 0, 1)
    seam = ss(0.55, 0.15, s.x) * ss(0.75, 0.45, s.nx)  # the two halves of the stock meet in the middle
    skin = np.clip(ss(62, 26, np.hypot(s.y - 88, (s.z + 82) * 0.8)) + ss(26, 0, np.hypot(s.y - 60, s.z + 40)) * 0.6, 0, 1)  # hand on the grip, thumb over the neck
    under = ss(-0.25, -0.8, s.nz) * ss(-120, -200, s.y)  # lies on walls and bags
    lay = under * ss(0.34, 0.66, mid * 0.6 + fin * 0.4)
    wear = ss(0.42, 0.78, np.maximum(s.e1 * 0.8, s.e2 * 0.75) + (mid - 0.5) * 0.8 + (fin - 0.5) * 0.4)
    base = col(0.0720, 0.0795, 0.0425)
    c = tone(base, (big - 0.5) * 0.36, (mid - 0.5) * 0.26, (fin - 0.5) * 0.18, (grain - 0.4) * 0.16, field * (stud - 0.6) * 0.45)
    c = mix(c, col(0.050, 0.052, 0.032), skin * 0.45)  # darker from hands
    c = mix(c, col(0.132, 0.136, 0.092), np.clip(wear * 0.62 + soft * 0.42 + field * ss(0.8, 1, stud) * ss(0.4, 0.75, mid) * 0.30, 0, 1))
    c = mix(c, col(0.165, 0.165, 0.128), np.clip(deep * 0.75, 0, 1))
    c = mix(c, PALE * 0.80, np.clip(lay * 0.55, 0, 1))
    soil = np.clip(ss(0.30, 0.90, s.gap + (mid - 0.5) * 0.5) * 0.65 + field * (1 - stud) ** 2 * ss(0.35, 0.7, mid) * 0.35 + rim * 0.35 + seam * 0.7, 0, 1)
    c = mix(c, col(0.060, 0.052, 0.038), soil * 0.75)
    top = ss(0.55, 0.95, s.nz) * ss(0.42, 0.75, big * 0.5 + mid * 0.5) * 0.16
    c = mix(c, DUST, top)
    r = 0.66 + (big - 0.5) * 0.10 + (fin - 0.5) * 0.16 - wear * 0.10 - soft * 0.05 - skin * 0.17 + lay * 0.18 + soil * 0.10 + top * 0.25 - field * ss(0.7, 1, stud) * 0.06
    s.put(m, c * (0.55 + 0.45 * s.ao * (0.6 + 0.4 * s.aw))[:, None], r, 0, (grain * 0.075 + (fin - 0.5) * 0.02) * (1 - 0.65 * skin) * (1 - field) + field * stud * 0.34 - rim * 0.16 - seam * 0.30 - deep * 0.10 - soft * 0.02 - lay * 0.03)

    # ---- bolt: a bright round body, black handle, knob of hard rubber
    ang = np.arctan2(s.z, s.x)
    uv = (s.y + 200, ang * 9.7 + 40)
    m = (s.part == "Bolt") & (s.mat == "Steel")
    body = np.hypot(s.x, s.z) < 10.6
    rub = ss(0.30, 0.62, s.noise(0.9, 131, (1, 0.03, 1)) * 0.6 + s.fbm(0.05, 137) * 0.5)
    bare = metal(s, m & ~body, (0.040, 0.041, 0.045), sheet, uv, 0.45, 0.40, 1.15, seed=2, worn=0.10)
    fin, mid = s.fbm(1.6, 141, 3), s.fbm(0.25, 143)
    soft, deep = sheet.at(*uv)
    line = s.noise(1.1, 147, (0.4, 0.035, 0.4)) - 0.5  # polished along the gun, by the bolt way
    turn = s.noise(0.5, 151, (0.3, 2.4, 0.3)) - 0.5  # fine rings of the lathe under it
    st = tone(col(0.44, 0.44, 0.455), line * 0.42, turn * 0.16, (fin - 0.5) * 0.22, -soft * 0.25)
    dark = ss(0.62, 0.86, 1 - rub + (mid - 0.5) * 0.6) * 0.75 + ss(-150, -172, s.y) * 0.5
    st = mix(st, col(0.075, 0.075, 0.082), np.clip(dark, 0, 0.85))
    s.put(m & body, st * (0.75 + 0.25 * s.ao)[:, None], np.clip(0.22 + turn * 0.10 + (fin - 0.5) * 0.10 + dark * 0.20 + soft * 0.10, 0.12, 0.7), 1 - 0.35 * np.clip(dark, 0, 1), turn * 0.012 - soft * 0.015 - deep * 0.03)
    m = (s.part == "Bolt") & (s.mat == "Rubber")
    fin, mid = s.fbm(1.0, 161, 3), s.fbm(0.18, 163)
    palm = np.clip(ss(-30, -52, s.X) * 0.8 + s.e2, 0, 1) * ss(0.25, 0.6, mid + 0.15)
    c = mix(tone(col(0.026, 0.026, 0.027), (fin - 0.5) * 0.5, (mid - 0.5) * 0.4), col(0.075, 0.074, 0.072), palm * 0.55)
    s.put(m, c * (0.6 + 0.4 * s.ao)[:, None], 0.58 - palm * 0.26 + (fin - 0.5) * 0.12, 0, (fin - 0.5) * 0.05 * (1 - palm))

    # ---- shroud, magazine, trigger, rounds
    m = (s.part == "Shroud") & (s.mat != "Steel")
    metal(s, m, (0.040, 0.041, 0.045), sheet, (s.y + 40, s.x + s.z + 40), 0.45, 0.42, 1.2, seed=3)
    m = (s.part == "Shroud") & (s.mat == "Steel") | (s.part == "Trigger")
    metal(s, m, (0.085, 0.085, 0.092), sheet, (s.y + 60, s.z + s.x + 60), 0.75, 0.34, 1.3, seed=4, worn=0.12, dust=0.2)
    box = Sheet(120, 90, 9).draw(700, (4, 26), 90, 5, (0.09, 0.13), (0.10, 0.42)).draw(240, (1, 6), 20, 50, (0.09, 0.13), (0.08, 0.30)).draw(16, (8, 30), 90, 4, (0.09, 0.15), (0.4, 0.9), True)
    m = (s.part == "Magazine") & (s.mat != "Plastic")
    metal(s, m, (0.060, 0.061, 0.066), box, (s.y + 160, s.z + s.x * 0.5 + 125), 0.60, 0.42, 1.05, seed=5, dust=0.55, worn=0.18 * ss(-52, -40, s.z), lines=s.noise(0.9, 171, (1, 1, 0.05)) - 0.5)
    m = (s.part == "Magazine") & (s.mat == "Plastic")
    s.put(m, tone(col(0.020, 0.020, 0.021), (s.fbm(0.6, 173) - 0.5) * 0.5), 0.55, 0, 0.0)
    for name, base, r0 in (("Brass", (0.62, 0.42, 0.155), 0.27), ("Copper", (0.52, 0.235, 0.115), 0.30)):
        m = (s.part == "Rounds") & (s.mat == name)
        fin, mid = s.fbm(1.2, 181, 3), s.fbm(0.2, 183)
        t = ss(0.52, 0.82, mid + (fin - 0.5) * 0.3) * 0.5
        c = mix(tone(col(*base), (fin - 0.5) * 0.18, (s.noise(1.2, 187, (0.5, 0.05, 0.5)) - 0.5) * 0.14), col(*base) * col(0.42, 0.36, 0.34), t)
        s.put(m, c * (0.7 + 0.3 * s.ao)[:, None], r0 + t * 0.20 + (fin - 0.5) * 0.06, 1 - t * 0.2, 0.0)
    s.save()
    print("AWM_A painted")


def awm_b():  # set B: barrel, receiver, screws, rubber, scope
    s = Surface("awm", "AWM_B")
    ang = np.arctan2(s.z, s.x)
    sheet = Sheet(200, 90, 15)
    sheet.draw(1000, (2, 14), 0, 12, (0.10, 0.14), (0.08, 0.30)).draw(300, (1, 6), 60, 45, (0.10, 0.14), (0.08, 0.26)).draw(14, (4, 14), 3, 10, (0.10, 0.15), (0.35, 0.8), True)
    BLACK = (0.0355, 0.0365, 0.0400)
    rad = np.hypot(s.x, s.z)
    barrel = (s.part == "Metal") & (s.mat == "Metal") & (s.y < -215.7) & (rad < 16)
    rest = (s.part == "Metal") & np.isin(s.mat, ["Metal"]) & ~barrel
    metal(s, rest, BLACK, sheet, (s.y + 300, s.x + s.z + 90), 0.45, 0.43, 1.05, seed=1, worn=0.06 * (s.z > 15))
    metal(s, barrel, BLACK, sheet, (s.y + 950, ang * 13 + 40), 0.45, 0.38, 0.75, seed=2, dust=0.25)
    # soot: out of the ports of the brake, grey and dull, thins out along the barrel
    ports = np.min([np.hypot((s.y - Y(-1090 - i * 34)) * 0.75, s.z) for i in range(3)], 0)
    fin, mid = s.fbm(1.0, 201, 3), s.fbm(0.12, 203)
    soot = np.clip(ss(17, 4, ports) * 0.9 + ss(Y(-990), Y(-1060), s.y) * 0.35, 0, 1) * ss(0.25, 0.7, mid * 0.7 + fin * 0.45) * barrel
    s.C[:] = mix(s.C, col(0.046, 0.044, 0.042), np.clip(soot * 0.85, 0, 1))
    s.R[:] = s.R * (1 - soot) + 0.82 * soot
    s.ME[:] = s.ME * (1 - soot * 0.8)
    m = s.mat == "Hole"
    s.put(m, col(0.004, 0.004, 0.004), 0.9, 0, 0.0)
    m = (s.part == "Metal") & (s.mat == "Screw")
    metal(s, m, (0.055, 0.055, 0.060), sheet, (s.y + 300, s.x + s.z + 90), 0.70, 0.38, 1.35, seed=3, dust=0.7, worn=0.10)
    m = (s.part == "Metal") & (s.mat == "Steel")
    metal(s, m, (0.200, 0.200, 0.210), sheet, (s.y + 300, s.x + s.z + 90), 0.95, 0.30, 1.0, seed=4, dust=0.5, worn=0.2)
    for name, base, g in (("Rubber", (0.0230, 0.0230, 0.0240), 0.10), ("Plastic", (0.0190, 0.0190, 0.0200), 0.05)):
        m = (s.part == "Metal") & (s.mat == name)
        fin, mid, big = s.fbm(1.0, 211, 3), s.fbm(0.18, 213), s.fbm(0.05, 215)
        grain = s.cells(0.55, 217)
        cheek = (s.y < 262) & (s.z > -40)
        face = ss(0.2, 0.7, s.nz + s.nx * 0.5) * cheek * ss(0.3, 0.6, big + 0.12)  # polished by a cheek
        wear = ss(0.45, 0.8, s.e2 * 0.9 + (mid - 0.5) * 0.8)
        du = np.clip(ss(0.35, 0.9, s.gap + (mid - 0.5) * 0.6) * 0.7 + ss(0.45, 0.8, big) * 0.16, 0, 1) * (1 - face)
        c = tone(col(*base), (fin - 0.5) * 0.35, (mid - 0.5) * 0.35, (grain - 0.4) * 0.25)
        c = mix(c, col(0.070, 0.069, 0.067), np.clip(wear * 0.6, 0, 1))
        c = mix(c, DUST * 0.9, du * 0.55)
        s.put(m, c * (0.55 + 0.45 * s.ao)[:, None], 0.80 - face * 0.30 - wear * 0.08 + (fin - 0.5) * 0.10, 0, grain * g * (1 - 0.7 * face))

    # ---- scope: hard matte coat. Lines where the rings held it before, white marks on the turrets
    zs, yt = ZD(148), YD(1649)
    m = (s.part == "Scope") & (s.mat == "ScopeBlack")
    sa = np.arctan2(s.z - zs, s.x)
    tube = np.hypot(s.x, s.z - zs)
    bare = metal(s, m, (0.0285, 0.0288, 0.0310), sheet, (s.y + 420, sa * 20 + 60), 0.30, 0.50, 0.95, bright=col(0.42, 0.42, 0.43), seed=6, dust=0.35)
    fin, mid = s.fbm(1.3, 231, 3), s.fbm(0.2, 233)
    old = sum(ss(0.8, 0.2, np.abs(s.y - y)) for y in (YD(1558) - 3.0, YD(1593) + 2.2, YD(1768) + 4.0)) * (np.abs(tube - 17.8) < 1.6) * ss(0.35, 0.65, mid) * m
    s.C[:] = mix(s.C, col(0.22, 0.22, 0.225), np.clip(old * 0.8, 0, 1))
    s.H -= old * 0.03
    WHITE = col(0.62, 0.61, 0.57)
    # top turret: a mark every 6 degrees on the smooth band, every fifth is longer
    ta = np.degrees(np.arctan2(s.y - yt, s.x)) % 360
    tr = np.hypot(s.x, s.y - yt)
    near = lambda a, step: np.abs((a + step / 2) % step - step / 2)
    band = m & (np.abs(tr - 17.4) < 1.3) & (s.z > zs + 21.2) & (s.z < zs + 33.3)
    w = near(ta, 6) * np.pi / 180 * 17.4
    long_ = near(ta, 30) < 2
    tick = band * ss(0.34, 0.16, w) * (s.z > zs + 23) * (s.z < zs + np.where(long_, 30.0, 26.6))
    # zoom ring: seven marks on the tube in front of it, on the side of the eye
    zb = m & (np.abs(tube - 17.7) < 1.4) & (s.y > YD(1800)) & (s.y < YD(1822))
    za = np.degrees(sa)
    tick = tick + zb * ss(0.36, 0.16, near(za - 2, 13) * np.pi / 180 * 17.7) * (za > 14) * (za < 98) * (s.y > YD(1808))
    tick = np.clip(tick, 0, 1) * (0.55 + 0.45 * ss(0.30, 0.55, fin * 0.5 + mid * 0.6))
    s.C[:] = mix(s.C, WHITE, tick)
    s.R[:] = s.R * (1 - tick) + 0.6 * tick
    s.H -= tick * 0.06
    # mount and rings
    m = (s.part == "Scope") & (s.mat != "ScopeBlack") & (s.mat != "Hole")
    metal(s, m, BLACK, sheet, (s.y + 420, s.x + s.z + 40), 0.45, 0.42, 1.15, seed=7, dust=0.45, worn=0.04)
    # glass: coated, dark violet with a green edge, a little dust at the rim
    m = s.part == "Lens"
    rr = np.where(s.y < -200, tube / 26.7, tube / 18.1)
    c = mix(col(0.012, 0.008, 0.030), col(0.016, 0.045, 0.034), ss(0.45, 0.95, rr))
    du = ss(0.72, 1.0, rr) * ss(0.35, 0.7, s.fbm(0.4, 241)) * 0.5
    s.put(m, mix(c, DUST * 0.8, du * 0.5), 0.06 + du * 0.35 + ss(0.62, 0.8, s.fbm(0.25, 243)) * 0.05, 0.35, 0.0)
    s.save()
    print("AWM_B painted")


for name, paint in (("AWM_A", awm_a), ("AWM_B", awm_b)):
    if len(sys.argv) < 2 or name in sys.argv[1:]:
        paint()
