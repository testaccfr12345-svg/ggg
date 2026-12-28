#!/usr/bin/env python3
"""peek.py OUT.png P4_hallin [P9_lookout ...] [--size 448x207] [--flags power_all,gate] [--up lane1] [--at x,y,z --look x,y,z] [--top] : pictures of the map without an engine, some seconds each.
Boxes only, light by the formula measured on the phone. Names = cams of layout.json."""
import argparse, json, math, subprocess, sys, tempfile
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
L = json.loads((HERE / "layout.json").read_text())
lin = lambda c: [(x / 255 / 12.92 if x <= 10 else ((x / 255 + .055) / 1.055) ** 2.4) for x in c]
BIN = Path(tempfile.gettempdir()) / "peek_m2"


def shapes(flags, off, thing=True):
    out = []
    def put(kind, c, h, R, look, tr=0, glow=None):
        k = L["looks"][look]; g = 1.6 if k[0] == "Neon" else 0; out.append((kind, *c, *h, *[R[0][i] for i in range(3)], *[R[1][i] for i in range(3)], *[R[2][i] for i in range(3)], *lin(k[2]), tr, g if glow is None else glow))
    I = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
    def turn(yaw): c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); return [[c, 0, -s], [0, 1, 0], [s, 0, c]]       # rows = own axes in the world
    for b in L["blocks"]:
        if b.get("ghost"): continue
        a = b["b"]; put(0, [(a[0] + a[1]) / 2, (a[2] + a[3]) / 2, (a[4] + a[5]) / 2], [(a[1] - a[0]) / 2, (a[3] - a[2]) / 2, (a[5] - a[4]) / 2], I, b["look"], b.get("tr", 0))
    for w in L["wedges"]:
        if not w["look"]: continue
        a = w["b"]; x, y, z = a[1] - a[0], a[3] - a[2], a[5] - a[4]; yaw = {"+z": 0, "-z": 180, "+x": 90, "-x": -90}[w["up"]]; along = w["up"][1] == "x"
        put(1, [(a[0] + a[1]) / 2, (a[2] + a[3]) / 2, (a[4] + a[5]) / 2], [(z if along else x) / 2, y / 2, (x if along else z) / 2], turn(yaw), w["look"])
    for p in L["parts"]: m = p["cf"]; put(0, m[:3], [q / 2 for q in p["s"]], [[m[3], m[6], m[9]], [m[4], m[7], m[10]], [m[5], m[8], m[11]]], p["look"], p.get("tr", 0))
    for h in L["heaps"]: put(2, h["at"], [h["r"], h["h"], h["r"]], I, "saltheap")
    for p in L["props"]:
        R = turn(p["yaw"]); q = p["s"]
        for x, y, z, w, h, d in L["stand"][p["m"]]["col"]: put(0, [p["at"][0] + (x * R[0][0] + z * R[2][0]) * q, p["at"][1] + y * q, p["at"][2] + (x * R[0][2] + z * R[2][2]) * q], [w * q / 2, h * q / 2, d * q / 2], R, L["stand"][p["m"]]["look"])
    for t in L["things"]:
        f, k = t["a"].get("Flag"), t["a"].get("Kind")
        if k == "show" and f not in flags or k in ("hide", "item") and f in flags or k in ("door", "swing", "shutter") and f in flags: continue
        for p in t["parts"]: a = p["b"]; put(0, [(a[0] + a[1]) / 2, (a[2] + a[3]) / 2, (a[4] + a[5]) / 2], [(a[1] - a[0]) / 2, (a[3] - a[2]) / 2, (a[5] - a[4]) / 2], I, "dark" if k == "lamp" and t["a"].get("Id") in off and p["look"] == "glow" else p["look"], p.get("tr", 0))
    return out


def shot(eye, look, size=(448, 207), flags=(), off=(), fov=70, aa=2, gain=1.):
    if not BIN.exists() or BIN.stat().st_mtime < (HERE / "peek.c").stat().st_mtime: subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-o", str(BIN), str(HERE / "peek.c"), "-lm"], check=True)
    S, K = shapes(flags, off), L["light"]
    ex = 2 ** K["Exposure"]; fog = [x * .55 for x in lin(K["AtmoColor"])]
    lat, hour = math.radians(K["Latitude"]), math.radians((K["ClockTime"] - 12) * 15); moon = (-math.sin(hour), math.cos(hour) * math.cos(lat), -math.cos(hour) * math.sin(lat)); moon = (moon[0], max(.45, moon[1]), moon[2])
    t = [f"{size[0]} {size[1]} {fov} {aa} 1", *(" ".join(map(str, q)) for q in (eye, look, lin(K["Ambient"]), lin(K["OutdoorAmbient"]), fog, moon, [x * .8 for x in lin(K["ShiftTop"])], [x * .7 for x in fog])), f"{K['AtmoDensity'] * K['AtmoHaze'] * .0065} {K['Brightness']}", str(len(S))] + [" ".join(f"{x:.5g}" for x in q) for q in S]
    lamps = [l for l in L["lamps"] if (not l["flag"] or l["flag"] in flags) and l["zone"] not in off and l["id"] not in off]
    t.append(str(len(lamps)))
    for l in lamps: d = np.array(l["aim"] or (0, -1, 0), float); d /= np.linalg.norm(d); t.append(" ".join(map(str, (*l["pos"], *d, *lin(l["color"]), l["brightness"], l["range"], math.cos(math.radians(l["angle"] / 2)) if l["angle"] else -1, 1 if l["kind"] != "desk" else 0))))
    o = subprocess.run([str(BIN)], input="\n".join(t).encode(), stdout=subprocess.PIPE, check=True).stdout
    c = np.frombuffer(o, np.float32).reshape(size[1], size[0], 3) * ex * gain
    c = c * (1 + c / 6.) / (1 + c)                                    # soft shoulder
    c = np.clip(np.where(c <= .0031308, c * 12.92, 1.055 * np.power(np.maximum(c, 1e-6), 1 / 2.4) - .055), 0, 1)
    return Image.fromarray((c * 255).astype(np.uint8))


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__); p.add_argument("out"); p.add_argument("cams", nargs="*"); p.add_argument("--size", default="448x207"); p.add_argument("--flags", default=""); p.add_argument("--off", default=""); p.add_argument("--at"); p.add_argument("--look"); p.add_argument("--cols", type=int, default=2); p.add_argument("--fov", type=float, default=70); p.add_argument("--gain", type=float, default=1); p.add_argument("--aa", type=int, default=2)
    a = p.parse_args(); size = tuple(map(int, a.size.split("x"))); F, O = tuple(filter(None, a.flags.split(","))), tuple(filter(None, a.off.split(",")))
    jobs = [(n, L["cams"][n]["pos"], L["cams"][n]["look"]) for n in a.cams] + ([("free", [float(x) for x in a.at.split(",")], [float(x) for x in a.look.split(",")])] if a.at else [])
    ims = [(n, shot(e, l, size, F, O, a.fov, a.aa, a.gain)) for n, e, l in jobs]
    if len(ims) == 1: ims[0][1].save(a.out)
    else:
        rows = math.ceil(len(ims) / a.cols); sheet = Image.new("RGB", (a.cols * (size[0] + 4), rows * (size[1] + 20)), (12, 12, 13)); d = ImageDraw.Draw(sheet)
        for i, (n, im) in enumerate(ims): x, y = i % a.cols * (size[0] + 4), i // a.cols * (size[1] + 20); sheet.paste(im, (x, y + 16)); d.text((x + 4, y + 2), n, fill=(230, 230, 230))
        sheet.save(a.out)
