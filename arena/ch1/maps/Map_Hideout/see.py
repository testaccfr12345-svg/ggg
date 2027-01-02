#!/usr/bin/env python3
"""see.py OUT.jpg [NAME ..] [--size 672x310] [--at x,y,z --look x,y,z] [--visit H4 --flags a,b --time h4_monday] [--count: only the triangles in every view]: draws the map without the engine and without waiting for a seat: finished models with their pictures,
sun and lamps with shadows. Not Roblox's light: for places, sizes, what stands in the way, what one sees from where. NAMES of VIEWS below, none = all of them on one sheet."""
import ctypes, json, math, re, subprocess, sys
from pathlib import Path
import numpy as np
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path[:0] = [str(HERE), str(CH1 / "tools")]
import core, meshes
import data as D, make
from PIL import Image, ImageDraw

TMP = core.SCRATCH / "hideout"
IDS = core.Table().d
CAT = json.loads((CH1 / "build/data/catalog.json").read_text())
LK = json.loads((HERE / "layout.json").read_text())["looks"]
TILE = {}
for m in re.finditer(r'\{ "(\w+)", "(\w+)", (\d+), "(\w+)"', (CH1 / "build/10_materials.lua").read_text()):
    TILE[m[1]] = (float(m[3]), m[4])
LOOK = {"AsphaltWet": "M1_AsphaltWet", "SlabWet": "M1_SlabWet", "ConcreteWet": "M1_ConcreteWet", "ConcreteDry": "M1_ConcreteDry", "Trim": "M1_ConcreteWet", "BrickSoot": "M1_BrickSoot", "BrickGrey": "M1_BrickGrey", "Plaster": "M1_Plaster", "Plain": "", "Tiles": "", "Steel": "HitMetal", "Wood": "HitWood"}
TEX, TEXI = [], {}


def tex(name):
    if name not in TEXI:
        e = IDS.get(name)
        f = next((core.STORE / f"{e['id']}{x}" for x in (".png", ".jpg") if (core.STORE / f"{e['id']}{x}").exists()), None) if e else None
        if f is None:
            TEXI[name] = -1
        else:
            im = Image.open(f).convert("RGBA")
            if max(im.size) > 512:
                im = im.resize((512, 512 * im.height // im.width), Image.BILINEAR)
            TEXI[name] = len(TEX)
            TEX.append(np.ascontiguousarray(np.asarray(im)))
    return TEXI[name]


def rot(rx=0, ry=0, rz=0):  # CFrame.Angles
    x, y, z = map(math.radians, (rx, ry, rz))
    X = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    Y = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    Z = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return X @ Y @ Z


class CF:
    def __init__(s, p=(0, 0, 0), r=None):
        s.p, s.r = np.array(p, float), np.eye(3) if r is None else r

    def __mul__(s, o):
        return CF(s.p + s.r @ o.p, s.r @ o.r)

    def inv(s):
        return CF(-s.r.T @ s.p, s.r.T)


tris, infos, whose = [], [], []


def put(pos, uv, cf, t, col, alpha=1.0, flags=0, who="box"):
    whose.append(who)
    p = pos.reshape(-1, 3) @ cf.r.T + cf.p
    a = np.zeros((len(pos), 3, 5), np.float32)
    a[:, :, :3] = p.reshape(-1, 3, 3)
    if uv is not None:
        a[:, :, 3:] = uv
    tris.append(a.reshape(-1, 15))
    i = np.zeros((len(pos), 8), np.float32)
    c = (np.array(col[:3], float) / 255) ** 2.2 if t < 0 else (np.array(col[:3], float) / 255) ** 2.2
    i[:, 0], i[:, 1:4], i[:, 4], i[:, 5] = t, c, alpha, flags
    infos.append(i)


FACES = [((0, 1, 3, 2), 0, (2, 1)), ((4, 6, 7, 5), 0, (2, 1)), ((0, 4, 5, 1), 1, (0, 2)), ((2, 3, 7, 6), 1, (0, 2)), ((0, 2, 6, 4), 2, (0, 1)), ((1, 5, 7, 3), 2, (0, 1))]


def box(size, cf, col, variant="", alpha=1.0, neon=False):
    h = np.array(size, float) / 2
    v = np.array([[x, y, z] for x in (-h[0], h[0]) for y in (-h[1], h[1]) for z in (-h[2], h[2])])
    T, U = [], []
    tile, t = (1, -1)
    if variant in TILE:
        tile, n = TILE[variant]
        t = tex(n + "_C")
    for q, ax, (a, b) in FACES:
        for tr in ((0, 1, 2), (0, 2, 3)):
            c = v[[q[i] for i in tr]]
            T.append(c)
            U.append(np.stack([(c[:, a] + cf.p[a]) / tile, (c[:, b] + cf.p[b]) / tile], 1))
    put(np.array(T), np.array(U), cf, t, col or (255, 255, 255), alpha, 1 if neon else 0)


def cyl(size, cf, col, variant="", neon=False):  # along x
    n, T = 14, []
    ring = [(size[1] / 2 * math.cos(2 * math.pi * i / n), size[2] / 2 * math.sin(2 * math.pi * i / n)) for i in range(n)]
    x = size[0] / 2
    for i in range(n):
        (y0, z0), (y1, z1) = ring[i], ring[(i + 1) % n]
        T += [[[-x, y0, z0], [x, y1, z1], [x, y0, z0]], [[-x, y0, z0], [-x, y1, z1], [x, y1, z1]], [[x, 0, 0], [x, y0, z0], [x, y1, z1]], [[-x, 0, 0], [-x, y1, z1], [-x, y0, z0]]]
    put(np.array(T, float), None, cf, -1, col, 1.0, (1 if neon else 0) | 2)


GEO = {}


def geo(name):
    if name not in GEO:
        f = IDS[name]["file"]
        p = core.WORK / f[5:] if f.startswith("work:") else core.REPO / f
        GEO[name] = {m["name"]: (m["pos"], m["uv"]) for m in meshes.read_fbx(p)}
    return GEO[name]


def model(name, cf, looks, scale=1.0, only=None, tint=None, move=None):
    for mesh, (pos, uv) in geo(name).items():
        s = looks.get(mesh)
        if s is None or only and mesh not in only:
            continue
        c = cf * move[mesh] if move and mesh in move else cf
        t = tex(s["set"] + "_C") if s.get("set") else -1
        col = tint or s.get("neon") or s.get("col") or ((186, 196, 206) if "Brick" in mesh else (255, 255, 255))
        put(pos * scale, uv, c, t, col, 1 - (s.get("tr") or 0), (1 if s.get("neon") or s.get("mat") == "Neon" else 0) | (2 if s.get("alpha") or min(IDS.get(name + "/" + mesh, {}).get("size", [1])) < 0.03 else 0) | (4 if s.get("alpha") else 0), name)


MEN = json.loads((CH1 / "guns/world/men.json").read_text())


def gun(name, k, mz, my, at):  # a gun of RS.GunShow on the wall, as the build step hangs it
    if name == "Knife":
        return [put(pos * k, uv, at * CF(r=np.array([[0, -1, 0], [0, 0, 1], [-1, 0, 0]], float)), tex("Knife_C"), (255, 255, 255), who="Knife") for pos, uv in geo("Knife").values()]
    cf = at * CF((-mz * k, -my * k, 0), rot(0, 90, 0))
    if name in ("AWM", "M4A1"):
        rows = [("GunShow", x, x, 1) for x in {"AWM": ("AWM_A", "AWM_B"), "M4A1": ("M4_A", "M4_B")}[name]]
    else:
        real, d = {"UZI": 0.655, "AKM": 0.55, "R870": 0.55}.get(name, 0.52), MEN[name]
        rows = [("MenGuns", name + "_" + x, d["look"], real) for x in ("Body", d["extra"])]
    for m, mesh, skin, real in rows:
        pos, uv = geo(m)[mesh]
        put(pos * real * k, uv, cf, tex(skin + "_C"), (255, 255, 255), who=name)


def front(t):
    x, z, nx, nz = t
    f = np.array([nx, 0, nz], float)
    r = np.cross(f, [0, 1, 0])
    return CF((x, 0, z), np.stack([r, [0, 1, 0], -f], 1))


def world(visit, flags):
    tris.clear(), infos.clear(), whose.clear()
    on = set(make.visits()[visit]) | set(flags)
    B = lambda b, look, col=None: box((b[1] - b[0], b[3] - b[2], b[5] - b[4]), CF(((b[0] + b[1]) / 2, (b[2] + b[3]) / 2, (b[4] + b[5]) / 2)), col or ((200, 204, 208) if look == "Trim" else None), LOOK[look])
    for g in D.GROUND:
        b, n = g[2], max(1, int((g[2][1] - g[2][0]) // 28))
        for i in range(n):
            B((b[0] + (b[1] - b[0]) * i / n, b[0] + (b[1] - b[0]) * (i + 1) / n, *b[2:]), g[1], g[3] if len(g) > 3 else None)
    for w in [*D.SHOP, *D.SHOPOWN, *D.WALLS]:
        B(w[2], w[1], w[3] if len(w) > 3 else None)
    for at, s in D.FAR:
        box(s, CF(at), (40, 44, 50))
    for f in D.FRONTS:
        cf = CF((0, f.get("y", 0), 0)) * front(f["to"]) * front(f["from"]).inv() if f.get("from") else CF()
        if f["model"] in IDS:
            model(f["model"], cf, CAT[f.get("look") or f["model"]]["meshes"])
    for n in D.BAKED:
        model(n, CF(), CAT[n]["meshes"])
    for n, i, at, yaw in D.THINGS:
        model(n, CF(at, np.array(yaw, float).reshape(3, 3) if isinstance(yaw, tuple) else rot(0, yaw, 0)), CAT[n]["meshes"])
    for e in D.THING:
        a = e.get("attr", {})
        kind, flag = a.get("Kind"), a.get("Flag")
        if e.get("v") and "v" + e["v"] not in on or e.get("box") or kind == "show" and flag not in on or kind == "hide" and flag in on or kind == "car" and flag not in on:
            continue
        cf = CF(e["at"], np.array(e["mat"], float).reshape(3, 3) if e.get("mat") else None) * CF(r=rot(0, e.get("yaw", 0), 0)) * CF(r=rot(e.get("pitch", 0), 0, 0)) * CF(r=rot(*e.get("rot", (0, 0, 0))))
        if flag in on and kind in ("slide", "lever"):
            if a.get("To"):
                cf = CF(a["To"][:3], rot(0, a["To"][3], 0))
            elif a.get("Move"):
                cf = cf * CF(a["Move"])
            elif a.get("Open"):
                cf = cf * CF(r=rot(*a["Open"]["rot"]))
        if e.get("made") == "slats":
            up = 8.35 if "shutter" in on else 0
            for i in range(1, 21):
                y = 0.215 + (i - 1) * 0.43
                if y + up < 8.7:
                    if i == e["bent"]:
                        x = D.OX - 3
                        for p, q in ((D.OX - 6.55, x - 1.1), (x + 1.1, D.OX + 6.55)):
                            box((q - p, 0.43, 0.1), CF(((p + q) / 2, y + up, cf.p[2])), (74, 78, 80), "HitMetal")
                    else:
                        model("House_Slat", CF((0, y + up, 0)), CAT["House_Slat"]["meshes"])
            continue
        n = e.get("model")
        if n and (n in CAT or n in IDS):
            mv = None
            if e.get("hinge") and e["hinge"]["flag"] in on:
                mv = {k: CF(r=rot(0, 105 if n.endswith("R") else -105, 0)) for k in ("Leaf", "Handle", "Glass")}
            split = {m: f for f, l in e.get("split", {}).items() for m in l}
            looks = CAT[n]["meshes"] if n in CAT else LK.get(n, {})
            model(n, cf, looks, e.get("scale", 1), only={m for m in looks if m not in split or split[m] in on}, tint=e.get("colour"), move=mv)
        elif n:
            s = e["stand"] if isinstance(e.get("stand"), tuple) else (1, 1, 1)
            box(s, cf * CF((0, s[1] / 2 if s[2] > 1 else 0, 0)), (128, 130, 132))
        if e.get("show"):
            gun(*e["show"], cf)
        for q in e.get("more", []) if e.get("show") else e.get("parts", []):
            if len(q) > 13 and q[13] >= 1:
                continue
            c = cf * CF(q[4:7], rot(*q[7:10]))
            (cyl if q[0] == "c" else box)(q[1:4], c, q[10], q[12], **({} if q[0] == "c" else {"alpha": 1 - (q[13] if len(q) > 13 else 0)}), neon=q[11] == "Neon")
    return on


def draw(eye, look, visit="H1", flags=(), time="h1_morning", fov=70, size=(672, 310)):
    so = TMP / "see.so"
    if not so.exists() or so.stat().st_mtime < (HERE / "see.c").stat().st_mtime:
        TMP.mkdir(exist_ok=True)
        subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", str(so), str(HERE / "see.c"), "-lm"], check=True)
    lib = ctypes.CDLL(str(so))
    on = world(visit, flags)
    W, H = size
    A, I = np.concatenate(tris), np.concatenate(infos)
    f = np.array(look, float) - np.array(eye, float)
    f /= np.linalg.norm(f)
    r = np.cross(f, [0, 1, 0])
    r /= np.linalg.norm(r)
    cam = np.array([*eye, *r, *np.cross(r, f), *f, H / 2 / math.tan(math.radians(fov / 2))], np.float32)
    gb = np.zeros((W * H, 10), np.float32)
    gb[:, 0] = 1e9
    fp = lambda a: a.ctypes.data_as(ctypes.POINTER(ctypes.c_float))
    n = len(TEX)
    ptr = (ctypes.c_void_p * n)(*[t.ctypes.data for t in TEX])
    tw, th = np.array([t.shape[1] for t in TEX], np.int32), np.array([t.shape[0] for t in TEX], np.int32)
    lib.draw(len(A), fp(np.ascontiguousarray(A)), fp(np.ascontiguousarray(I)), n, tw.ctypes.data_as(ctypes.POINTER(ctypes.c_int)), th.ctypes.data_as(ctypes.POINTER(ctypes.c_int)), ptr, fp(cam), W, H, fp(gb))
    T = make.TIMES[time]
    night = T["Sky"] == "night"
    h = (T["ClockTime"] - 6) / 12 * math.pi  # as Graphics.sun says: east x+, noon up, the earth leans 23.5
    la = math.radians(T["Latitude"] - 23.5)
    sun = np.array([math.cos(h) * math.cos(la), max(0.02, math.sin(h) * math.cos(la)), math.sin(la)])
    sun /= np.linalg.norm(sun)
    lin = lambda c: (np.array(c, float) / 255) ** 2.2
    s = np.array([*sun, *(lin(T["ShiftTop"]) * T["Brightness"] * 1.5)], np.float32)
    sky = np.array(lin(T["OutdoorAmbient"]) * (4.2 if not night else 2.6) + lin(T["Ambient"]), np.float32)
    lamps = []
    for i, k, p, c, b, rg, an, aim, z, fl, sh, flag in D.LAMPS:
        if flag and flag not in on:
            continue
        a = np.array(aim or (0, -1, 0), float)
        a /= np.linalg.norm(a)
        lamps.append([*p, *(lin(c) * b * (0.55 if night else 0.5)), rg, math.cos(math.radians(an / 2)) if an else -2, *a, 0 if z == "Street" else 1, 0])
    if "van" in on or "vanBack" in on:
        pass
    for e in D.THING:
        if e.get("glow") and e["attr"]["Flag"] in on:
            lamps.append([*e["at"][:2], e["at"][2] - (0.5 if e["name"] == "SpyPhone" else 0), *(lin(e["glow"][0]) * e["glow"][1]), e["glow"][2], -2, 0, -1, 0, 0, 0])
    lamps = np.array(lamps, np.float32)
    import plan
    bx = np.array([b for n_, b, k in plan.boxes(visit, on) if k in ("wall", "house") or k == "thing" and (b[1] - b[0]) * (b[3] - b[2]) * (b[5] - b[4]) > 3], np.float32)
    rooms = np.array([[*D.SB(-8.05, 11.95, 0, 10, -26, -0.9), 0.24 if "shutter" in on else 0.1], [-32.5, -8.5, 0, 9.6, 0.9, 18.6, 0.2], [-31, 31, 0, 11, -99, -87, 0.7]], np.float32)
    out = np.zeros((H, W, 3), np.uint8)
    lib.light(W, H, fp(gb), fp(s), fp(sky), len(lamps), fp(lamps), len(bx), fp(np.ascontiguousarray(bx)), len(rooms), fp(rooms), fp(np.array(lin(T["AtmoColor"]) * (1.2 if not night else 1), np.float32)), out.ctypes.data_as(ctypes.POINTER(ctypes.c_ubyte)))
    return Image.fromarray(out), len(A)


def count(eye, look, visit, flags, fov=70, size=(672, 310)):
    """triangles of all parts whose box stands in the picture, as the engine throws parts out (what stands behind a wall counts too) -> number, parts, [(triangles, model)]"""
    world(visit, flags)
    f = np.array(look, float) - np.array(eye, float)
    f /= np.linalg.norm(f)
    r = np.cross(f, [0, 1, 0])
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    ty = math.tan(math.radians(fov / 2))
    tx = ty * size[0] / size[1]
    sides = np.array([f, f * tx + r, f * tx - r, f * ty + u, f * ty - u])
    n, k, by = 0, 0, {}
    for t, w in zip(tris, whose):
        p = t.reshape(-1, 5)[:, :3]
        lo, hi = p.min(0) - eye, p.max(0) - eye
        c = np.array([[x, y, z] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])])
        if ((c @ sides.T).max(0) > 0).all():
            n, k = n + len(t), k + 1
            by[w] = by.get(w, 0) + len(t)
    return n, k, sorted(((v, w) for w, v in by.items()), reverse=True)


base = ["tool1", "shutter", "cartIn", "orderHung", "newsHung", "calendarHung", "gun_USP", "gun_KNIFE", "photo1", "lamp"]
late = [*base, "gun_AKM", "gun_AWM", "gun_USPSD", "gun_UZI", "gun_R870", "photo2", "photo3", "listHung", "frontHung", "newsElena", "pictures1", "pictures2", "pictures3", "pictures4", "notebookPinned", "capOnHook", "herThings", "lampHers", "tape1", "tape2", "tape3", "tape4", "tool4", "ladder"]
S = D.S
VIEWS = {  # name: visit, flags, time, eye, look
    "start": ("H1", ["shutter", "photo1"], "h1_morning", S(1.6, 4.5, 7.6), S(-0.8, 3.6, -8)), "door": ("H1", base, "h1_morning", S(0.6, 4.5, -1.6), S(1.6, 3.6, -16)),
    "guns": ("H4", late, "h4_monday", S(-0.8, 4.5, -6.4), S(-8, 4.6, -9.4)), "bench": ("H4", late, "h4_monday", S(3.2, 4.5, -7.2), S(10.4, 3.4, -14.6)),
    "board": ("H4", late, "h4_monday", S(9.0, 4.7, -8.6), S(11.9, 5.0, -15.4)), "cot": ("H2", [*base, "pictures1", "case"], "h2_night", S(-1.6, 4.5, -10.4), S(-6.4, 1.6, -22.6)),
    "back": ("H4", [*late, "backdoor"], "h4_monday", S(-3.0, 4.5, -21.4), S(8, 3.8, -26)), "street": ("H1", [*base, "van", "salLight", "salBlinds", "salCup"], "h1_evening", (20.4, 4.5, -55.0), (-14, 5.5, -4)),
    "sal": ("H5", [*base, "salLight", "salBlinds", "salDoor", "cross", "envelopeDown", "cansOut", "bagPacked"], "h5_dusk", (-21.5, 4.5, 1.6), (-17.5, 3.4, 12)), "salout": ("H5", [*base, "salLight", "salBlinds", "cross"], "h5_dusk", (-20, 4.5, 8.2), (6, 3.6, -40)),
    "lane": ("H1", [*base, "backdoor"], "h1_morning", (27.2, 4.5, -91.4), (-6, 3.2, -94)), "ladder": ("H6", [*late, "wrenchThere", "salLight", "salBlinds"], "h6_dawn", (6.4, 4.5, -45.6), (14.4, 6.6, -53)),
    "say": ("H6", [*[f for f in late if f not in ("newsHung", "newsElena")], "photo4OnBench", "stoolGiven"], "h6_dawn", S(5.0, 3.65, -15.0), S(10.3, 4.1, -15.9)), "slat": ("H2", ["salBlinds", "spyPhone"], "h2_night", S(-2.9, 4.52, -1.5), (-14.5, 13.0, 0)),
    "vanback": ("H4", [*late, "vanBack", "wrenchThere"], "h4_tuesday", S(0.4, 4.5, -4.4), S(0.4, 4.2, 12)), "north": ("H1", [*base, "van"], "h1_morning", (-22, 6.5, -3), (18, 6, -60)),
}

if __name__ == "__main__":
    a = sys.argv[1:]
    opt = {k: a[a.index("--" + k) + 1] for k in ("size", "at", "look", "visit", "flags", "time", "fov") if "--" + k in a}
    size = tuple(int(v) for v in opt.get("size", "672x310").split("x"))
    names = [n for n in a[1:] if n in VIEWS] or (list(VIEWS) if "at" not in opt else [])
    pics = []
    if "--count" in a:
        for n in names:
            v, fl, t, e, l = VIEWS[n]
            c, k, by = count(e, l, v, fl)
            print("%-8s %4d k triangles in %4d parts: %s" % (n, c // 1000, k, ", ".join("%s %.1f" % (w, x / 1000) for x, w in by[:7])))
        sys.exit()
    if "at" in opt:
        p = lambda t: tuple(float(v) for v in t.split(","))
        im, n = draw(p(opt["at"]), p(opt["look"]), opt.get("visit", "H1"), opt.get("flags", "").split(",") if opt.get("flags") else base, opt.get("time", "h1_morning"), float(opt.get("fov", 70)), size)
        pics.append(("", im))
    for n in names:
        v, fl, t, e, l = VIEWS[n]
        im, k = draw(e, l, v, fl, t, size=size)
        ImageDraw.Draw(im).text((5, 3), f"{n}  {v} {t}  {k // 1000}k", fill=(255, 235, 120))
        pics.append((n, im))
    cols = 1 if len(pics) == 1 else 2
    sheet = Image.new("RGB", (cols * size[0], (len(pics) + cols - 1) // cols * size[1]))
    for i, (_, im) in enumerate(pics):
        sheet.paste(im, (i % cols * size[0], i // cols * size[1]))
    sheet.save(a[0], quality=88)
    print(a[0], sheet.size)
