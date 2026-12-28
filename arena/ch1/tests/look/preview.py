#!/usr/bin/env python3
"""preview.py Map_X [camera ..] [--at x,y,z,lx,ly,lz] [--flags dark_house,lamp1,time=h2_night] [--wide 160] [--out DIR] : what the light of a map will look like, without the engine and without waiting for a seat.
Your real build step + your real light list run in the simulated world (offline.py), then a small ray tracer draws the blocks with the engine's own formulas (sky light, sun, lamps, fog, tone curve, colour filter).
Not a beautiful picture: no surfaces, no meshes with a shape, no glow, no rain. But dark, flat, orange, too bright are true to a few levels. Below every picture:
  dark = the darkest 5 % (under 11 of 255 = black hole), mid = the middle, light = the brightest 5 %, warm = share of the lit picture that is warm (over 85 % = all orange), flat = when light and dark lie closer than 1 : 3."""
import argparse, json, math, subprocess, sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path.insert(0, str(CH1 / "tools"))
sys.path.insert(0, str(HERE))
import core  # noqa: E402
import offline  # noqa: E402

# what the pictures of our wall and floor materials reflect on average (linear), measured from the files
VARIANT = {"M1_AsphaltWet": .030, "M1_SlabWet": .055, "M1_ConcreteWet": .06, "M1_ConcreteDry": .13, "M1_BrickSoot": .035, "M1_BrickGrey": .06, "M1_Plaster": .12, "HitRoad": .06}
SKY = {"night": np.array([[.030, .034, .046], [.030, .034, .046], [.012, .016, .028], [.018, .018, .022], [.030, .034, .046], [.030, .034, .046]]),  # +X -X +Y -Y +Z -Z, irradiance of our night picture
       "day": np.array([[.42, .50, .62], [.42, .50, .62], [.30, .45, .75], [.25, .27, .28], [.42, .50, .62], [.42, .50, .62]])}


def tone(x):
    x = np.maximum(x, 0)
    return np.clip(x * (.3 * x + .4) / (x * (.3 * x + .38) + .12), 0, 1)


def grade(c, L):
    c = (c - .5) * (1 + L["CCContrast"]) + .5 + L["CCBrightness"]
    luma = (c @ np.array([.34, .55, .11]))[..., None]
    c = luma + (c - luma) * (1 + L["CCSaturation"])
    return np.clip(c * np.array(L["CCTint"]), 0, 1)


class World:
    def __init__(s, boxes):
        s.C = np.array([b["p"] for b in boxes], np.float32)
        s.R = np.array([b["r"] for b in boxes], np.float32).reshape(-1, 3, 3)  # rows: right, up, back
        s.H = np.array([b["s"] for b in boxes], np.float32) / 2
        s.A = np.array([b["a"] for b in boxes], np.float32)
        s.neon = np.array([b["n"] for b in boxes], bool)
        s.cast = ~s.neon

    def hit(s, O, D, most, solid=None):
        """rays O + t D, nearest box within most: t, index (-1 none), normal"""
        M, idx = len(D), np.arange(len(s.C)) if solid is None else np.nonzero(solid)[0]
        T, I, N = np.full(M, np.inf, np.float32), np.full(M, -1), np.zeros((M, 3), np.float32)
        most = np.broadcast_to(np.asarray(most, np.float32), (M,))
        C, R, H = s.C[idx], s.R[idx], s.H[idx]
        rad = np.linalg.norm(H, axis=1)
        step = max(32, int(1.2e6 / max(1, len(idx))))
        for a in range(0, M, step):
            o, d, m = O[a:a + step], D[a:a + step], most[a:a + step]
            lo, hi = o.min(0) - m.max() if len(o) else 0, o.max(0) + m.max() if len(o) else 0
            near = np.nonzero(((C + rad[:, None]) > lo).all(1) & ((C - rad[:, None]) < hi).all(1))[0]
            if not len(near):
                continue
            rel = o[:, None, :] - C[near][None]
            lo_ = np.einsum("mnk,njk->mnj", rel, R[near])
            ld = np.einsum("mk,njk->mnj", d, R[near])
            with np.errstate(divide="ignore", invalid="ignore"):
                inv = 1 / np.where(np.abs(ld) < 1e-7, 1e-7, ld)
                t1, t2 = (-H[near] - lo_) * inv, (H[near] - lo_) * inv
            tn, tf = np.minimum(t1, t2), np.maximum(t1, t2)
            ent, out = tn.max(2), tf.min(2)
            ok = (ent < out) & (ent > 1e-3) & (ent < m[:, None])
            e = np.where(ok, ent, np.inf)
            j = e.argmin(1)
            r = np.arange(len(o))
            got = np.isfinite(e[r, j])
            ax = tn[r, j].argmax(1)
            sign = -np.sign(ld[r, j, ax])
            T[a:a + step] = e[r, j]
            I[a:a + step] = np.where(got, idx[near[j]], -1)
            N[a:a + step] = np.where(got[:, None], R[near[j], ax] * sign[:, None], 0)
        return T, I, N

    def clear(s, O, D, most):
        return ~np.isfinite(s.hit(O, D, most, s.cast)[0])


def picture(world, L, lamps, cam, wide):
    W, Hh = wide, round(wide * 414 / 896)
    f = math.tan(math.radians(cam.get("fov", 70) / 2))
    y, x = np.mgrid[0:Hh, 0:W]
    px, py = ((x + .5) / W * 2 - 1) * f * W / Hh, (1 - (y + .5) / Hh * 2) * f
    r, u, b = np.array(cam["r"]).reshape(3, 3)
    D = (px[..., None] * r + py[..., None] * u - b).reshape(-1, 3).astype(np.float32)
    D /= np.linalg.norm(D, axis=1, keepdims=True)
    O = np.broadcast_to(np.array(cam["p"], np.float32), D.shape)
    T, I, N = world.hit(O, D, 900.)
    got = I >= 0
    irr = SKY["day" if L["day"] else "night"]
    hazecol = np.array(L["AtmoColor"]) ** 2
    pos, neg = np.clip(D, 0, 1) ** 2, np.clip(-D, 0, 1) ** 2
    haze = (pos[:, :1] * irr[0] + neg[:, :1] * irr[1] + pos[:, 1:2] * irr[2] + neg[:, 1:2] * irr[3] + pos[:, 2:] * irr[4] + neg[:, 2:] * irr[5]) * hazecol
    hz = L["AtmoHaze"]
    thin = np.clip(np.exp2(-min(1, max(.05, hz)) / math.log(2) / (.001 + np.maximum(D[:, 1:2], 1e-5) ** (.25 * hz + .3))), 0, 1) if hz else np.ones((len(D), 1))
    sky = haze * (1 - thin) + irr[[0]] * thin
    c = sky.copy()
    P = O[got] + D[got] * T[got][:, None]
    n = N[got]
    P0 = P + n * .03
    amb, out = np.array(L["Ambient"]) ** 2, np.array(L["OutdoorAmbient"]) ** 2
    light = np.broadcast_to(amb, P.shape).copy()
    sv = np.zeros(len(P))
    for way, share in (((0, 1, 0), .4), ((.6, .6, 0), .15), ((-.6, .6, 0), .15), ((0, .6, .6), .15), ((0, .6, -.6), .15)):
        w = np.array(way, np.float32) / np.linalg.norm(way)
        sv += share * world.clear(P0, np.broadcast_to(w, P0.shape).astype(np.float32), 120.)
    light += np.maximum(out - amb, 0) * sv[:, None]
    up = np.clip(n[:, 1:2], 0, 1) ** 2
    light += L["EnvDiffuse"] * sv[:, None] * (up * irr[2] + (1 - up) * irr[0])
    sun = np.array(L["sun"], np.float32)
    ndl = np.clip(n @ sun, 0, 1)
    if L["Brightness"] > 0 and sun[1] > 0:
        go = ndl > .01
        s = np.zeros(len(P))
        s[go] = world.clear(P0[go], np.broadcast_to(sun, P0[go].shape).astype(np.float32), 300.) if L["GlobalShadows"] else 1
        shift = np.array(L["ColorShift_Top"]) ** 2
        tint = 1 + (shift - shift.mean()) * L["EnvDiffuse"]
        light += (.9 * .5625 * L["Brightness"] * ndl * s)[:, None] * tint
    for l in lamps:
        to = np.array(l["p"], np.float32) - P0
        d = np.linalg.norm(to, axis=1)
        w = to / np.maximum(d, 1e-4)[:, None]
        k = np.clip((n * w).sum(1), 0, 1)
        x0 = np.clip(d - .71 * l["range"], 0, None)
        t = np.clip(x0 / (.29 * l["range"]), 0, 1)
        k *= (2 * t ** 3 - 3 * t ** 2 + 1) * 110 / (110 + x0 ** 2) * (d < l["range"])
        if l["cone"] is not None:
            cut = l["cone"]
            k *= np.clip((-(w @ np.array(l["d"], np.float32)) - cut) / max(1 - cut, 1e-3), 0, 1) ** 2
        go = k * l["b"] > .003
        if l["shadow"] and go.any():
            k[go] *= world.clear(P0[go], w[go].astype(np.float32), np.maximum(d[go] - .9, .05))
        light += (k * l["b"])[:, None] * np.array(l["c"]) ** 2.2
    a = world.A[I[got]] ** 2
    col = a * light
    ne = world.neon[I[got]]
    col[ne] = np.minimum(4 * (1.35 * world.A[I[got]][ne]) ** 4, 4)
    vis = np.exp(-.1 * L["AtmoDensity"] ** 4 * T[got])[:, None]
    c[got] = col * vis + sky[got] * (1 - vis)
    v = grade(tone(c * 2 ** L["Exposure"]), L)
    img = (v.reshape(Hh, W, 3) * 255 + .5).astype(np.uint8)
    lum = (v @ np.array([.34, .55, .11])) * 255
    lit = lum > max(18, np.percentile(lum, 40))
    warm = float(((v[:, 0] > v[:, 2] * 1.12) & lit).sum() / max(1, lit.sum()))
    p5, p50, p95 = np.percentile(lum, [5, 50, 95])
    says = f"dark {p5:.0f}  mid {p50:.0f}  light {p95:.0f}  warm {warm * 100:.0f}%"
    bad = [w for w, yes in (("BLACK HOLES", p5 < 9), ("TOO DARK", p50 < 20), ("FLAT", p95 < max(p5, 6) * 2.6), ("ALL ORANGE", warm > .85), ("BURNT OUT", p95 > 245)) if yes]
    return Image.fromarray(img), says, bad


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("map")
    p.add_argument("cams", nargs="*")
    p.add_argument("--at", action="append", default=[], help="x,y,z,lookx,looky,lookz")
    p.add_argument("--flags", default="")
    p.add_argument("--wide", type=int, default=160)
    p.add_argument("--level", type=int, default=3)
    p.add_argument("--out")
    p.add_argument("--set", help="try another set of LookSets")
    a = p.parse_args()
    more = ", ".join("{" + x + "}" for x in a.at)
    head = f"local WANT, AT, FLAGS, LEVEL, SET = {{ {', '.join(json.dumps(c) for c in a.cams)} }}, {{ {more} }}, {json.dumps(a.flags)}, {a.level}, {json.dumps(a.set) if a.set else 'nil'}\n"
    text = offline.play(a.map, head + (HERE / "preview.lua").read_text())
    line = next((l for l in text.splitlines() if "@@SCENE " in l), None)
    if not line:
        print(text[-3000:])
        return 1
    for l in text.splitlines():
        if " WARN " in l or " ERROR " in l:
            print(l[:300])
    s = json.loads(line.split("@@SCENE ", 1)[1])
    for b in s["boxes"]:
        k = VARIANT.get(b.get("v"))
        if k:  # a part with a picture: its colour multiplies
            b["a"] = [math.sqrt(k) * x / max(max(b["a"]), .01) * min(1, max(b["a"]) * 1.0 + .0) if False else math.sqrt(k) for x in b["a"]]
    world = World(s["boxes"])
    L = s["look"]
    print(f"{a.map}: {len(s['boxes'])} blocks, Brightness {L['Brightness']:.2f}, Ambient {[round(x * 255) for x in L['Ambient']]}, OutdoorAmbient {[round(x * 255) for x in L['OutdoorAmbient']]}, Exposure {L['Exposure']}, fog {L['AtmoDensity']} = {100 * (1 - math.exp(-.1 * L['AtmoDensity'] ** 4 * 100)):.0f}% at 100 studs")
    out = Path(a.out) if a.out else core.SCRATCH / "look/preview"
    out.mkdir(parents=True, exist_ok=True)
    pics = []
    for cam in s["cams"]:
        im, says, bad = picture(world, L, cam["lamps"], cam, a.wide)
        print(f"  {cam['name']:16} {says}  {' '.join(bad)}   lamps: {' '.join(l['id'] + ('*' if l['shadow'] else '') for l in cam['lamps'])}", flush=True)
        pics.append((cam["name"], im, says, bad))
    k = max(1, round(448 / a.wide))
    w, h = pics[0][1].width * k, pics[0][1].height * k
    cols = min(4, max(1, math.ceil(math.sqrt(len(pics) * .6))))
    sheet = Image.new("RGB", (cols * (w + 6), math.ceil(len(pics) / cols) * (h + 34)), (30, 30, 30))
    d = ImageDraw.Draw(sheet)
    for i, (name, im, says, bad) in enumerate(pics):
        x, y = i % cols * (w + 6), i // cols * (h + 34)
        sheet.paste(im.resize((w, h), Image.BICUBIC), (x, y))
        d.text((x + 4, y + h + 2), name, fill=(255, 220, 120))
        d.text((x + 4, y + h + 15), says + "  " + " ".join(bad), fill=(255, 110, 90) if bad else (200, 200, 200))
    f = out / f"{a.map}{'_' + a.flags.replace(',', '_').replace('=', '-') if a.flags else ''}{'_' + a.set if a.set else ''}.png"
    sheet.save(f)
    print("picture:", f)
    return 0


if __name__ == "__main__":
    sys.exit(main())
