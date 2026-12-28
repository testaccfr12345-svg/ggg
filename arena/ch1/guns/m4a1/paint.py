"""m4a1/paint.py: the surfaces of the rifle. Whose wear is it: one of the guns that came into the country in crates under sacks of salt.
So the brine dried in its corners and left pale rims, the bare steel (barrel, front sight, pins) has small freckles of rust,
the teeth of the rails and the mouth of the magazine well are knocked bare from being pulled out of the crate, and the hands that carry it now polished grip and fore-grip."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "kit"))
from paint import *

STEEL, ALU = col(0.46, 0.46, 0.475), col(0.52, 0.525, 0.53)
RUST, RUST2, SALT = col(0.165, 0.074, 0.032), col(0.075, 0.034, 0.018), col(0.44, 0.435, 0.415)


def salt(s, seed, k=1.0):
    """dried brine: thickest in the corners, with a thin rim where the drop ended"""
    mid, fin = s.fbm(0.16, 401 + seed), s.fbm(1.3, 403 + seed, 3)
    wet = s.gap * 1.05 + (mid - 0.5) * 1.1  # how long the water stood here
    film = ss(0.50, 0.95, wet) * 0.42
    rim = ss(0.075, 0.0, np.abs(wet - 0.47)) * ss(0.42, 0.62, fin) * 0.34
    return np.clip(film * (0.45 + 0.9 * fin) + rim, 0, 0.6) * k


def coat(s, m, base, sheet, uv, met, rough, bright, seed, edge=1.0, worn=0.0, brine=1.0, rust=0.0, lines=None):
    """a dark coat on metal: bare on the edges, soft marks, brine, rust where the metal is steel"""
    fin, mid, big = s.fbm(1.5, 81 + seed, 3), s.fbm(0.30, 91 + seed), s.fbm(0.045, 71 + seed)
    soft, deep = sheet.at(*uv)
    e = np.maximum(s.e1 * 0.95, s.e2 * 0.62) * edge
    bare = np.clip(np.maximum(ss(0.48, 0.80, e + (mid - 0.5) * 0.75 + (fin - 0.5) * 0.45 + worn), deep * (0.45 + 0.6 * fin)), 0, 1)
    streak = s.noise(0.9, 31 + seed, (1, 0.05, 1)) - 0.5 if lines is None else lines
    b = col(*base)
    c = tone(b, (big - 0.5) * 0.42, (mid - 0.5) * 0.36, (fin - 0.5) * 0.28, streak * 0.20)
    c = mix(c, b * 2.2 + 0.02, np.clip(soft * 0.55 + e * 0.28, 0, 1))
    c = mix(c, tone(bright, (fin - 0.5) * 0.30, streak * 0.35), bare * 0.92)
    r = rough + (big - 0.5) * 0.12 + (fin - 0.5) * 0.16 - soft * 0.06
    r = r * (1 - bare) + (0.33 + (fin - 0.5) * 0.12) * bare
    me = met + (1 - met) * bare
    h = -0.015 * soft - 0.045 * deep - 0.015 * bare + 0.012 * (fin - 0.5)
    if rust:
        f = s.fbm(0.55, 411 + seed) * 0.62 + s.fbm(2.4, 413 + seed, 2) * 0.38 + s.gap * 0.10
        a = np.clip(ss(0.585, 0.69, f) * rust, 0, 1)
        c = mix(c, mix(RUST2, RUST, ss(0.60, 0.74, f)), a * 0.9)
        r, me, h = r * (1 - a) + 0.86 * a, me * (1 - a), h + a * (0.03 + 0.05 * (fin - 0.5))
    w = salt(s, seed, brine)
    c = mix(c, SALT * (0.55 + 0.3 * met), w)
    r, me = r * (1 - w) + 0.88 * w, me * (1 - w * 0.9)
    s.put(m, c * (0.60 + 0.40 * s.ao)[:, None], r, me, h + w * 0.02)
    return bare


def plastic(s, m, base, rough, seed, grain=0.05, hand=0.0, brine=0.7, scuff=0.55):
    """moulded plastic: fine grain, pale scuffs on its corners, shiny where a hand lies"""
    fin, mid, big = s.fbm(1.0, 211 + seed, 3), s.fbm(0.20, 213 + seed), s.fbm(0.05, 215 + seed)
    g = s.cells(0.60, 217 + seed)
    wear = ss(0.46, 0.82, np.maximum(s.e1 * 0.75, s.e2 * 0.85) + (mid - 0.5) * 0.8 + (fin - 0.5) * 0.3)
    b = col(*base)
    c = tone(b, (fin - 0.5) * 0.30, (mid - 0.5) * 0.30, (big - 0.5) * 0.35, (g - 0.4) * 0.22)
    c = mix(c, b * 2.3 + 0.025, np.clip(wear * scuff, 0, 1))
    c = mix(c, b * 0.75, hand * 0.5)
    w = salt(s, seed + 40, brine) * (1 - hand * 0.7)
    c = mix(c, SALT * 0.5, w * 0.8)
    s.put(m, c * (0.55 + 0.45 * s.ao)[:, None], rough - wear * 0.08 - hand * 0.24 + (fin - 0.5) * 0.12 + (big - 0.5) * 0.08 + w * 0.2, 0, g * grain * (1 - 0.7 * hand) + (fin - 0.5) * 0.015)


def small(s):
    """pins, brass, holes: the same on both pictures"""
    m = s.mat == "Hole"
    s.put(m, col(0.004, 0.004, 0.004), 0.9, 0, 0.0)
    for name, base, r0 in (("Brass", (0.60, 0.41, 0.155), 0.29), ("Copper", (0.50, 0.225, 0.110), 0.32)):
        m = s.mat == name
        fin, mid = s.fbm(1.2, 181, 3), s.fbm(0.3, 183)
        t = ss(0.50, 0.80, mid + (fin - 0.5) * 0.3) * 0.55
        c = mix(tone(col(*base), (fin - 0.5) * 0.18, (s.noise(1.2, 187, (0.5, 0.05, 0.5)) - 0.5) * 0.14), col(*base) * col(0.42, 0.36, 0.34), t)
        s.put(m, c * (0.7 + 0.3 * s.ao)[:, None], r0 + t * 0.2 + (fin - 0.5) * 0.06, 1 - t * 0.2, 0.0)


BLACK = (0.0330, 0.0336, 0.0362)


def m4_a():  # set A: receiver, bolt, grip, sights
    s = Surface("m4a1", "M4_A")
    sheet = Sheet(200, 90, 25)
    sheet.draw(1300, (1.5, 11), 0, 25, (0.09, 0.14), (0.09, 0.34)).draw(420, (1, 6), 65, 40, (0.09, 0.14), (0.08, 0.28)).draw(26, (3, 14), 8, 18, (0.09, 0.16), (0.35, 0.85), True)
    flat = (s.y + 40, s.z + s.x * 0.6 + 120)
    well = ss(-62, -72, s.z) * ss(78, 70, s.y) * (s.part == "Receiver")  # mouth of the magazine well
    teeth = ss(17, 21, s.z) * (s.part == "Receiver") * (s.x < 12)  # rail on top
    latch = (s.part == "ChargingHandle") * ss(118, 150, s.y)  # pulled by two fingers
    m = np.isin(s.mat, ["Alu", "Guard"])
    coat(s, m, BLACK, sheet, flat, 0.36, 0.47, ALU, 1, 1.0, well * 0.22 + teeth * 0.12 + latch * 0.20, 1.0)
    m = s.mat == "Sight"
    coat(s, m, (0.0275, 0.0278, 0.0300), sheet, (s.y + 90, s.x + s.z + 20), 0.30, 0.52, ALU, 2, 1.0, 0.02, 0.8)
    # bolt carrier: grey steel, two bright lanes where it runs, black from the gas at its end
    m = s.mat == "Carrier"
    fin, mid = s.fbm(1.5, 301, 3), s.fbm(0.22, 303)
    run = s.noise(1.0, 305, (1, 0.03, 1))
    soft, deep = sheet.at(s.y + 60, np.arctan2(s.z, s.x) * 12 + 45)
    lane = np.clip(ss(8.5, 10.5, np.abs(s.z)) + ss(8.5, 10.5, s.x) * 0.7 + s.e1 * 0.8, 0, 1) * ss(0.30, 0.62, run * 0.7 + mid * 0.4)
    c = mix(tone(col(0.082, 0.082, 0.086), (fin - 0.5) * 0.4, (mid - 0.5) * 0.4), tone(col(0.43, 0.43, 0.445), (run - 0.5) * 0.4, (fin - 0.5) * 0.2), np.clip(lane + deep * 0.6, 0, 1))
    gas = ss(0.35, 0.8, s.gap + (mid - 0.5) * 0.7) * 0.7
    c = mix(c, col(0.022, 0.021, 0.021), gas)
    s.put(m, c * (0.65 + 0.35 * s.ao)[:, None], np.clip(0.46 - lane * 0.20 + (fin - 0.5) * 0.14 + gas * 0.2 - soft * 0.03, 0.12, 0.9), 0.75 + 0.25 * lane - gas * 0.5, -soft * 0.012 - deep * 0.03)
    m = np.isin(s.mat, ["Steel", "Screw"])
    coat(s, m, (0.058, 0.057, 0.058), sheet, flat, 0.65, 0.42, STEEL, 4, 1.25, 0.12 + 0.18 * (s.part == "Trigger"), 0.9, 0.55)
    m = s.mat == "Grip"
    hand = ss(0.15, 0.6, s.e2 + s.nx * 0.35) * ss(0.35, 0.6, s.fbm(0.06, 311) + 0.12)
    plastic(s, m, (0.0245, 0.0245, 0.0250), 0.66, 1, 0.045, hand, 0.8)
    m = np.isin(s.mat, ["Poly"])
    plastic(s, m, (0.0265, 0.0265, 0.0270), 0.68, 2, 0.05)
    m = s.mat == "Rubber"
    plastic(s, m, (0.0200, 0.0200, 0.0205), 0.84, 3, 0.07, 0.0, 1.0, 0.3)
    # lens of the red dot: amber on the outside, clear in the middle, brine at the rim
    m = s.mat == "Glass"
    zc = 0.19229 / 0.00287
    rr = np.hypot(s.x, s.z - zc) / 15.0
    w = ss(0.72, 1.0, rr) * ss(0.35, 0.7, s.fbm(0.4, 321))
    s.put(m, mix(mix(col(0.110, 0.034, 0.010), col(0.055, 0.022, 0.030), ss(0.3, 1.0, rr)), SALT * 0.5, w * 0.4), 0.07 + w * 0.4, 0.45, 0.0)
    s.put(s.mat == "Red", col(0.95, 0.04, 0.02), 0.4, 0, 0.0)
    small(s)
    s.save()
    print("M4_A painted", flush=True)


def m4_b():  # set B: fore-end, barrel, fore-grip, stock, magazine
    s = Surface("m4a1", "M4_B")
    ang = np.arctan2(s.z, s.x)
    sheet = Sheet(200, 90, 35)
    sheet.draw(1200, (1.5, 12), 0, 20, (0.09, 0.14), (0.09, 0.32)).draw(380, (1, 6), 65, 40, (0.09, 0.14), (0.08, 0.28)).draw(24, (4, 16), 5, 14, (0.09, 0.16), (0.35, 0.85), True)
    rad = np.hypot(s.x, s.z)
    m = np.isin(s.mat, ["Guard", "Alu"])
    under = ss(-14, -24, s.z) * ss(-60, -110, s.y)
    coat(s, m, (0.0385, 0.0375, 0.0380), sheet, (s.y + 200, ang * 22 + 60), 0.36, 0.52, ALU, 1, 1.05, ss(23.5, 26.5, rad) * 0.16 + under * 0.08, 1.1)
    m = np.isin(s.mat, ["Steel", "Screw", "Sight", "Carrier"])
    coat(s, m, (0.0420, 0.0415, 0.0425), sheet, (s.y + 400, ang * 12 + 40), 0.50, 0.48, STEEL, 4, 1.0, 0.05, 0.7, 0.85)
    # soot at the muzzle
    fin, mid = s.fbm(1.0, 331, 3), s.fbm(0.12, 333)
    soot = np.clip(ss(-338, -372, s.y), 0, 1) * ss(0.22, 0.62, mid * 0.6 + fin * 0.5) * (np.isin(s.part, ["Muzzle", "Barrel"]))
    s.C[:] = mix(s.C, col(0.040, 0.038, 0.036), np.clip(soot * 0.8, 0, 1))
    s.R[:] = s.R * (1 - soot) + 0.84 * soot
    s.ME[:] = s.ME * (1 - soot * 0.8)
    m = np.isin(s.mat, ["Poly", "Grip"])
    fore = (s.part == "Foregrip") & (s.z < -45)
    hand = np.where(fore, ss(0.1, 0.55, s.e2 + 0.15) * ss(0.35, 0.6, s.fbm(0.06, 341) + 0.10), 0) + (s.part == "Stock") * ss(0.4, 0.9, s.nz) * ss(0.35, 0.65, s.fbm(0.04, 343) + 0.1) * 0.8
    plastic(s, m, (0.0265, 0.0265, 0.0270), 0.68, 6, 0.05, np.clip(hand, 0, 1), 0.9, np.where(fore, 0.22, 0.55))  # its ribs are thin: only a little paler
    m = s.mat == "Rubber"
    plastic(s, m, (0.0200, 0.0200, 0.0205), 0.84, 7, 0.07, 0.0, 1.0, 0.3)
    # magazine: grey sheet metal, drawn up and down by the well, corners bare
    box = Sheet(120, 90, 39).draw(900, (4, 30), 90, 5, (0.09, 0.13), (0.10, 0.42)).draw(260, (1, 6), 20, 50, (0.09, 0.13), (0.08, 0.30)).draw(22, (8, 34), 90, 4, (0.09, 0.15), (0.4, 0.9), True)
    m = s.mat == "MagAlu"
    inwell = ss(-78, -60, s.z)  # the part that sits in the gun
    coat(s, m, (0.0830, 0.0845, 0.0860), box, (s.y + 40, s.z + s.x * 0.4 + 180), 0.55, 0.44, ALU, 8, 1.1, 0.03 + 0.17 * inwell, 0.8, 0.0, s.noise(0.9, 351, (1, 1, 0.05)) - 0.5)
    small(s)
    s.save()
    print("M4_B painted")


for name, paint in (("M4_A", m4_a), ("M4_B", m4_b)):
    if len(sys.argv) < 2 or name in sys.argv[1:]:
        paint()
