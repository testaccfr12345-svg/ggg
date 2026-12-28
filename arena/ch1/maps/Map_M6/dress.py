"""dress.py: the final look of Map_M6 on top of the measures of layout.py (layout.py calls run(L) at its end).
Idea: a bought house nobody ever moved into. Furniture under the plastic of the shop, chairs stacked, pale squares where the pictures of the last owner hung, a wall papered to the middle: the workers were not paid any more.
Writes into the plan: put = finished models on their places, bits = small things made of parts, mat = surfaces, models = the looks of the models used (out of models/*/models.json)."""
import hashlib, json, math
from pathlib import Path

CH1 = Path(__file__).resolve().parents[2]
UP, HILL, DEEP, DITCH, ROOF, TOP = 12, 30, -12, -6.5, 25, 24
SETS = ("house", "m6", "money", "docks", "square", "m5")
LIB = {}
for s in SETS:
    d = json.loads((CH1 / "models" / s / "models.json").read_text())
    pics = {**d.get("textures", {}), **d.get("sets", {})}
    for e in d.get("models") or d["units"]:
        LIB.setdefault(e["name"], (s, e, pics))
OLD = json.loads((CH1 / "build/data/catalog.json").read_text())
TABLE = {}
for f in sorted((CH1 / "assets").glob("ids*.json")):
    TABLE.update(json.loads(f.read_text()))

L = {}
PUT, BITS, USED, HULLS = [], [], {}, []


def picture(s, f):  # the name of a picture in the asset table
    if f.startswith("asset:"):
        return f[6:]
    n = Path(f).stem
    return n if n in TABLE or not n.startswith("T_") else "MN_" + n[2:]


def skin(s, pics, name):
    if name not in pics:
        name = "MN_" + name
    p = pics.get(name) or {"C": f"tex/{name}_C.png", "N": f"tex/{name}_N.png", "R": f"tex/{name}_R.png"}
    out = {k: picture(s, p[k]) for k in "CNR" if isinstance(p.get(k), str)}
    return {k: v for k, v in out.items() if v in TABLE}


def model(name):
    """the look of a model for the build step, once"""
    if name in USED:
        return USED[name]
    if name not in TABLE:
        raise SystemExit(f"{name} is not in the asset table (models/*/make/register.py)")
    out = {"m": {}}
    if name in LIB:
        s, e, pics = LIB[name]
        a = e.get("attributes") or {}
        for k, v in e["meshes"].items():
            q = {}
            if v.get("set"):
                q = skin(s, pics, v["set"])
            if not q.get("C"):
                q = {"col": v.get("color") or v.get("tint") or [120, 120, 120], "mat": v.get("material", "SmoothPlastic")}
            if v.get("transparency"):
                q["tr"] = v["transparency"]
            if v.get("alpha"):
                q["alpha"] = True
            out["m"][k] = q
        if a.get("DoubleSided") or name in ("Bougainvillea", "BougainvilleaSmall"):
            out["ds"] = True
        out["col"] = [[*(c.get("at") or c.get("position")), *c["size"], c.get("yaw", 0)] for c in e.get("colliders", []) if c.get("size") and not (c.get("mesh") or c.get("part"))]
        out["hinge"] = {h["mesh"]: h for h in e.get("hinges") or [] if isinstance(h, dict) and h.get("mesh")}
        out["kind"] = a.get("Kind") or "Wood"
    else:
        d = OLD[name]
        for k, v in d["meshes"].items():
            q = {c: v["set"] + "_" + c for c in "CNR" if v.get("set") and v["set"] + "_" + c in TABLE} or {"col": v.get("neon") or v.get("col") or [255] * 3, "mat": "Neon" if v.get("neon") else v.get("mat", "SmoothPlastic")}
            for c in ("tr", "alpha"):
                if v.get(c):
                    q[c] = v[c]
            out["m"][k] = q
        out["col"] = [[*c["at"], *c["size"], c.get("yaw", 0)] for c in d.get("solid", [])]
        out["hinge"], out["kind"] = {}, "Metal"
    USED[name] = out
    return out


SOUNDS = dict(Wood="WoodPlanks", Metal="Metal", Stone="Limestone", stone="Limestone", Cloth="Fabric", Ceramic="Marble", Plastic="Plastic", Glass="Glass", Paper="Cardboard", Plant="LeafyGrass")


def put(name, x, y, z, yaw=0, s=1, /, **o):
    """a finished model: pivot of the model on x y z. s = number or (x, y, z) in its own axes. hide = meshes that stay away, open = {mesh: 0..1}, solid = its bodies stop you, tint, q = 2/3 only on MEDIUM / HIGH, lamp = body of this lamp, attr, name, id"""
    m = model(name)
    k = [s] * 3 if isinstance(s, (int, float)) else list(s)
    e = dict(m=name, at=[round(x, 3), round(y, 3), round(z, 3)], yaw=yaw)
    if k != [1, 1, 1]:
        e["s"] = [round(v, 4) for v in k]
    turn = {}
    for mesh, u in (o.pop("open", None) or {}).items():
        h = m["hinge"][mesh]
        a = h["open"][1] * u
        for n in [mesh, *h.get("with", [])]:
            turn[n] = [*h["at"], *h["axis"], a, h.get("kind", "turn")]
    if turn:
        e["turn"] = turn
    solid = o.pop("solid", True)
    if solid and m["col"]:
        e["solid"] = True
        r = math.radians(yaw)
        for c in m["col"]:
            cx, cy, cz, w, h, d = (c[i] * k[i % 3] for i in range(6))
            q = r + math.radians(c[6])
            ex, ez = abs(w * math.cos(q)) / 2 + abs(d * math.sin(q)) / 2, abs(w * math.sin(q)) / 2 + abs(d * math.cos(q)) / 2
            px, pz = x + cx * math.cos(r) + cz * math.sin(r), z - cx * math.sin(r) + cz * math.cos(r)
            HULLS.append([round(v, 3) for v in (px - ex, px + ex, y + cy - h / 2, y + cy + h / 2, pz - ez, pz + ez)])
    e.update({k: v for k, v in o.items() if v is not None})
    PUT.append(e)
    return e


def bit(x, y, z, w, h, d, col, mat="Wood", **o):
    """a part, middle at x y z. ry rx rz degrees, shape Cylinder (axis = x) or Ball, var = MaterialVariant, solid, tr, f = folder, q"""
    BITS.append(dict(at=[round(v, 3) for v in (x, y, z)], size=[round(max(v, .02), 3) for v in (w, h, d)], col=col, mat=mat, **{k: v for k, v in o.items() if v}))


def bar(a, b, thick, col, mat="Metal", **o):
    """a round bar from a to b"""
    d = [q - p for p, q in zip(a, b)]
    n = math.sqrt(sum(v * v for v in d))
    yaw = math.degrees(math.atan2(-d[2], d[0]))
    bit(*[(p + q) / 2 for p, q in zip(a, b)], n, thick, thick, col, mat, ry=round(yaw, 2), rz=round(math.degrees(math.asin(d[1] / n)), 2), shape="Cylinder", **o)


def cable(a, b, sag, thick=.09, col=(18, 19, 21), n=6, **o):
    p = [[a[i] + (b[i] - a[i]) * k / n - (sag * 4 * (k / n) * (1 - k / n) if i == 1 else 0) for i in range(3)] for k in range(n + 1)]
    for u, v in zip(p, p[1:]):
        bar(u, v, thick, list(col), "SmoothPlastic", **o)


def spans(a0, a1, holes):
    a, out = a0, []
    for h0, h1 in sorted(holes):
        if h0 - a > .3:
            out.append((a, min(h0, a1)))
        a = max(a, h1)
    if a1 - a > .3:
        out.append((a, a1))
    return out


def along(axis, at, side, a0, a1, y0, y1, thick, col, mat, holes=(), **o):
    """a board on a wall. axis x: the wall runs along x at z = at, side +1 / -1 = where the room is"""
    for a, b in spans(a0, a1, holes):
        c = at + side * thick / 2
        if axis == "x":
            bit((a + b) / 2, (y0 + y1) / 2, c, b - a, y1 - y0, thick, col, mat, **o)
        else:
            bit(c, (y0 + y1) / 2, (a + b) / 2, thick, y1 - y0, b - a, col, mat, **o)


def crown(axis, at, side, a0, a1, y, model_="CrownRich"):
    n = max(1, round((a1 - a0) / 16))
    w = (a1 - a0) / n
    for i in range(n):
        c = a0 + w * (i + .5)
        yaw = (0 if side > 0 else 180) if axis == "x" else (90 if side > 0 else -90)
        put(model_, c if axis == "x" else at, y, at if axis == "x" else c, yaw, (w / 10, 1, 1), solid=False)


def row(name, axis, a0, a1, at, y, yaw, unit=10, k=(1, 1), **o):
    """pieces unit long, stretched a little so that they fit from a0 to a1"""
    n = max(1, round((a1 - a0) / unit))
    w = (a1 - a0) / n
    for i in range(n):
        c = a0 + w * (i + .5)
        put(name, c if axis == "x" else at, y, at if axis == "x" else c, yaw, (w / unit, *k), **o)


# colours of this house: chalk, slate blue, wet stone, dark wood
CHALK, SLATE, DARK, STEEL, PAPER, PALE = [206, 208, 202], [92, 116, 126], [96, 82, 72], [70, 74, 78], [214, 208, 190], [232, 232, 226]
WOOD2, OLDWOOD, ROPE, BLACK, RUST = [150, 128, 108], [116, 104, 92], [150, 138, 112], [24, 25, 27], [98, 74, 60]


def tag(x, y, z, yaw=0, tilt=0):  # the paper with the name of the shop, on everything he took
    bit(x, y, z, .5, .74, .02, PAPER, "SmoothPlastic", ry=yaw, rz=tilt, q=2)


def pale(axis, at, side, a, y, w, h):  # where a picture of the last owner hung
    along(axis, at, side, a - w / 2, a + w / 2, y - h / 2, y + h / 2, .03, [226, 226, 218], "Plaster", var="Hs_T_Room", q=2)
    along(axis, at, side, a - .04, a + .04, y + h / 2 + .25, y + h / 2 + .33, .16, STEEL, "Metal", q=3)


def window(x, z, yaw, y=UP + 1.5, kind="WindowHacienda", shut=0):
    """yaw = where the room is. shut 1 = inner shutters closed, 0 = folded to the wall"""
    if kind == "WindowHacienda":
        u = {"ShutterL": 1 - shut, "ShutterR": 1 - shut * .93}
        put(kind, x, y, z, yaw, solid=False, open=u, noshadow=["GlassL", "GlassR"], shadow=True)
    else:
        put(kind, x, y, z, yaw, solid=False, noshadow=["GlassL", "GlassR"], shadow=True)


ORDER = [0]


def lit(x, y, z, yaw, w=3.6, h=7.7, on=True, pane=None):
    """a window seen from outside: warm until the switch, then black. From inside you look through it. pane = Lit / Dark meshes of a bay"""
    if on:
        ORDER[0] += 1
        L["moving"].append(dict(n=f"Window{ORDER[0]}", attr=dict(Kind="hide", Flag="dark_house", Delay=round(.5 + ORDER[0] * .42, 2)), pivot=[x, y, z], parts=[], quad=dict(m="VillaHighWindow", mesh="Lit", w=w, h=h, yaw=yaw, col=[196, 178, 150])))
    L["moving"].append(dict(n="Pane", attr=dict(Kind="show", Flag="dark_house", Delay=round(.5 + ORDER[0] * .42, 2)) if on else {}, pivot=[x, y, z], parts=[], quad=dict(m="VillaHighWindow", mesh="Dark", w=w, h=h, yaw=yaw, col=[26, 33, 44])))


def bay(name, x, y, z, yaw=0, on=False, w=10):
    """one piece of the house front. Its own Lit pane dies with the power"""
    m = model(name)["m"]
    put(name, x, y, z, yaw, (w / 10, 1, 1), solid=False, hide=[k for k in ("Lit", "Dark") if k in m], f="Houses", far=True)
    if "Lit" in m:
        q = LIB[name][1]["meshes"]["Lit"]
        r = math.radians(yaw)
        lit(round(x - .3 * math.sin(r), 3), y + q["offset"][1], round(z - .3 * math.cos(r), 3), yaw, q["size"][0] * w / 10, q["size"][1], on)


# ===================================================================== the front
def front():
    low = ["VillaKitchenWindow", "VillaKitchenDoor", "VillaKitchenWindow", "VillaLowPlain", "VillaLowWindow", "VillaLowWindow", "VillaLowHole8", "VillaLowHole8"]
    high = ["VillaHighHole4", "VillaHighHole4", "VillaHighPlain", "VillaHighShut", "VillaHighWindow", "VillaHighHole4", "VillaHighHole4", "VillaHighHole4"]
    for i, (a, b) in enumerate(zip(low, high)):
        x = -56 + 10 * i
        bay(a, x, 0, 1, on=i in (0, 4))
        bay(b, x, UP, 1, on=i in (3,))
        if a != "VillaKitchenDoor" and x != 4:
            put("VillaBand", x, UP, 1, solid=False)
        put("VillaEave", x, TOP, 1, solid=False, far=True)
        put("VillaParapet", x, ROOF, .35, solid=False, far=True)
    bay("VillaLowPlain", 22.5, 0, 1, w=7)
    bay("VillaHighPlain", 22.5, UP, 1, w=7)
    put("VillaBand", 22.5, UP, 1, 0, (.7, 1, 1), solid=False)
    put("VillaEave", 22.5, TOP, 1, 0, (.7, 1, 1), solid=False)
    put("VillaParapet", 22.2, ROOF, .35, 0, (.64, 1, 1), solid=False)
    for x, on in ((-56, True), (-46, False), (-6, True), (4, True), (14, True)):
        lit(x, UP + 5.5, .42, 0, on=on)
    put("VillaPortal", 4, 0, 1, solid=False)
    put("VillaShield", -26, 6.6, 1, solid=False)
    put("VillaShield", 22.5, 18, 1, solid=False)
    for x, z, yaw in ((26, 1, 0), (-61, 1, -90)):
        put("VillaCorner", x, 0, z, yaw, solid=False)
        put("VillaCorner", x, UP, z, yaw, solid=False)
        put("VillaEaveCorner", x, TOP, z, yaw, solid=False)
    for x in (-60.4, -31, -1, 25.3):
        put("VillaParapetPost", x, ROOF, .3, solid=False)
    # the east side of the hall and the wing with the balcony
    for z, a, b, on in ((-4, "VillaLowHole8", "VillaHighHole4", True), (-14, "VillaLowHole8", "VillaHighHole4", False), (-24, "VillaLowPlain", "VillaHighHole4", True), (-34, "VillaLowPlain", "VillaHighPlain", False)):
        zz = z - 1
        bay(a, 26, 0, zz, 90)
        bay(b, 26, UP, zz, 90)
        put("VillaBand", 26, UP, zz, 90, solid=False)
        put("VillaEave", 26, TOP, zz, 90, solid=False, far=True)
        put("VillaParapet", 25.4, ROOF, zz, 90, solid=False, far=True)
        if b == "VillaHighHole4":
            lit(25.42, UP + 5.5, zz, 90, on=on)
    bay("VillaHighHole4", 31, UP, -40, 0)
    bay("VillaLowPlain", 31, 0, -40, 0)
    put("VillaEave", 31, TOP, -40, 0, solid=False)
    lit(30.5, UP + 5.5, -40.55, 0)
    for x, a, b in ((44, "VillaLowWindow", "VillaHighHole4"), (54, "VillaLowPlain", "VillaHighHole8"), (64, "VillaLowWindow", "VillaHighHole4")):
        bay(a, x, 0, -34, on=False)
        bay(b, x, UP, -34)
        put("VillaEave", x, TOP, -34, solid=False, far=True)
        put("VillaParapet", x, ROOF, -34.6, solid=False, far=True)
        if x != 54:
            lit(x, UP + 5.5, -34.58, 0)
    for x, w in ((37, 4), (71, 4)):
        bay("VillaLowPlain", x, 0, -34, w=w)
        bay("VillaHighPlain", x, UP, -34, w=w)
        put("VillaEave", x, TOP, -34, 0, (w / 10, 1, 1), solid=False)
        put("VillaParapet", x, ROOF, -34.6, 0, (w / 10, 1, 1), solid=False)
    put("VillaCorner", 73, 0, -34, solid=False)
    put("VillaCorner", 73, UP, -34, solid=False)
    put("VillaEaveCorner", 73, TOP, -34, solid=False)
    # roof: a tiled hip behind the roof walk gives the house a head against the sky; tank, chimneys, hatch, aerial
    for x in range(-20, 31, 10):
        put("VillaRoof", x, ROOF, -45, solid=False, far=True)
    bit(5, ROOF + 2.35, -50.2, 60.4, .2, 11.2, [52, 48, 46], "Slate", rx=26.57)
    bit(5, ROOF + 2.6, -55.2, 60, 5, .4, [92, 96, 98], "Plaster", var="Hs_T_Lime")
    for x, z in ((-36, -20), (36, -58), (-8, -56)):
        put("VillaChimney", x, ROOF, z, x * 7 % 40, solid=False)
    for x, z, r, h in ((-50, -34, 5.4, 5), (24, -31, 3.4, 3.6)):  # water tanks on a frame
        bit(x, ROOF + 1.6 + h / 2, z, h, r, r, [104, 112, 116], "CorrodedMetal", rz=90, shape="Cylinder", solid=True)
        bit(x, ROOF + 1.6 + h, z, .22, r + .3, r + .3, [84, 90, 94], "Metal", rz=90, shape="Cylinder")
        for a in (-1, 1):
            for b in (-1, 1):
                bit(x + a * r * .3, ROOF + .8, z + b * r * .3, .35, 1.6, .35, RUST, "CorrodedMetal")
        bar((x + r / 2, ROOF + 1.8, z), (x + r / 2 + 2, ROOF + .2, z + 1), .3, RUST, "CorrodedMetal")
    bit(12, ROOF + .9, -33.4, 4, 1.8, 3.4, [80, 84, 88], "Metal", solid=True)
    bit(12, ROOF + 1.9, -33.4, 4.4, .25, 3.8, [62, 66, 70], "Metal")
    bar((-18, ROOF, -30), (-18, ROOF + 9, -30), .14, STEEL)
    for y, w in ((8.6, 2.6), (7.8, 3.4), (7, 4.2)):
        bar((-18 - w / 2, ROOF + y, -30), (-18 + w / 2, ROOF + y, -30), .07, STEEL)
    # kitchen side: what the cooks left behind
    put("CrateStack", -55.6, 0, 2.7)
    put("TrashCan", -39.4, 0, 2.5, 15)
    for i, (x, z) in enumerate(((-37.3, 2.7), (-37.9, 4.2), (-36, 3.3))):  # nobody takes the rubbish away any more
        put("TrashBag", x, 0, z, i * 70, 1 - i * .08, solid=False)
    put("DrainPipe", -51.2, 0, 1, solid=False)
    put("DrainPipe", -51.2, 10, 1, solid=False)
    put("DrainPipe", 19, 0, 1, solid=False)
    put("DrainPipe", 19, 10, 1, solid=False)


# ===================================================================== garden, road, hill
def garden():
    def hedge(x0, x1, z, wild):
        a = "HedgeTall" if wild else "HedgeLow"
        e = 1.5 if x1 - x0 > 8 else 1
        row(a, "x", x0 + e, x1 - e, z, 0, 0, k=(1, 1), solid=False)
        put(a + "End", x1 - e, 0, z, 0, (e / 1.8, 1, 1), solid=False)
        put(a + "End", x0 + e, 0, z, 180, (e / 1.8, 1, 1), solid=False)
    for b in L["boxes"]:
        if b["n"] in ("HedgeWild", "HedgeCut"):
            r = b["b"]
            hedge(r[0], r[1], (r[4] + r[5]) / 2, b["n"] == "HedgeWild")
            b["see"] = False
    row("GardenWall", "x", -63.4, -3.9, 62, 0, 180, solid=False)
    row("GardenWall", "x", 11.9, 30.4, 62, 0, 180, solid=False)
    row("GardenWall", "z", 1, 60.6, -62, 0, 90, solid=False)
    row("GardenWall", "z", 1, 18.6, 29, 0, -90, solid=False)
    row("GardenWall", "z", 35.4, 60.6, 29, 0, -90, solid=False)
    row("GardenWall", "x", 27.6, 72, .5, 0, 0, solid=False)
    row("GardenWall", "z", -33, 0, 72.6, 0, -90, solid=False)
    for x, z in ((-2.45, 62), (10.45, 62), (29, 19.4), (29, 34.6)):
        put("GardenPillar", x, 0, z, 0, solid=False)
    put("GateIron", 29, 0, 27, -90, (.98, .95, 1), solid=False)
    # gravel edges along the ways
    for x0, x1, z, yaw in ((-54, -4, 9.2, 180), (12, 27, 9.2, 180), (-49, -4, 33.2, 180), (-49, -4, 26.8, 0), (12, 27, 45.2, 180), (12, 27, 38.8, 0)):
        row("GravelEdge", "x", x0, x1, z, 0, yaw, solid=False, q=2)
    for z0, z1 in ((10, 26), (34, 60)):
        row("GravelEdge", "z", z0, z1, -3.2, 0, 90, solid=False, q=2)
        row("GravelEdge", "z", z0, z1, 11.2, 0, -90, solid=False, q=2)
    # the fountain runs over in the rain
    put("Sq_Fountain", 4, 0, 30, 45, .5, solid=False)
    put("CoveredCar", 20.4, 0, 29.6, 88, id="covered", attr=dict(Kind="alarm"))
    put("Sq_Bench", -22, 0, 15.6)
    # the gardener stopped here: ladder, shears' heap, a barrow of clippings, then everything grows wild
    x, z = -41.5, 33.4
    for a, dz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        bar((x + a * 1.05, 0, z + dz * 1.5), (x + a * .7, 7, z + dz * .12), .22, WOOD2, "Wood")
    for i in range(7):
        y = .8 + i * .95
        w = 1.05 - .35 * y / 7
        bit(x, y, z - (1.5 - 1.38 * y / 7), w * 2, .12, .4, WOOD2, "Wood")
    bit(x, 7.05, z, 1.7, .14, .7, WOOD2, "Wood")
    for x, z, s, yaw in ((-36.5, 32.5, (1.3, .32, .9), 20), (-33.4, 32, (.8, .22, .7), 70), (-44.2, 32, (.7, .2, .6), 140)):
        put("HedgeLowCorner", x, -.05, z, yaw, s, solid=False, hide=["Twigs"], tint=[214, 206, 160])
    put("DoorMat", -46, 0, 4.4, solid=False)
    # shed in the far corner
    bit(-57.6, 3.6, 55.6, 6, 7.2, 6.4, [92, 98, 100], "WoodPlanks", var="Hs_T_Ceiling", solid=True)
    bit(-57.6, 7.6, 55.5, 7.2, .3, 7.8, [96, 86, 80], "CorrodedMetal", rx=7)
    put("DoorHacienda", -54.6, 0, 57.6, 90, (.92, .86, 1), solid=False)
    put("Drum", -53.4, 0, 53.2)
    bar((-54, 6.9, 52.6), (-54, 2.9, 52.8), .18, RUST, "CorrodedMetal")
    put("PlasticChair", -52.4, 0, 58.6, 40, solid=False)
    # trees and flowers
    put("Sq_TreeOrange", -30, 0, 19.2, 40, .8, solid=False)
    put("Sq_TreeOrange", 20, 0, 18.4, 200, .85, solid=False)
    put("Sq_TreeOrange", 24.4, 0, 55, 80, 1, solid=False)
    put("PalmTall", 49, 0, -10, 200, solid=False)
    put("PalmTall", -66, 0, 14, 20, 1.05, solid=False, far=True)
    put("PalmYoung", 34, 0, -8, 60, solid=False)
    put("Bougainvillea", -30, 10.1, 60.8, 180, solid=False)
    put("BougainvilleaSmall", -60.8, 10.2, 22, 90, solid=False)
    put("Bougainvillea", 19, 10.1, 60.8, 180, solid=False)
    put("BougainvilleaSmall", 27.8, 10.2, 12, -90, solid=False)
    for x, z, yaw, s in ((-7.4, 57.6, 0, 1), (14.4, 57.4, 100, .9), (-58.6, 6, 30, .9), (-12, 4, 60, .8), (22, 4, 200, .9)):
        put("AgaveSmall", x, 0, z, yaw, s, solid=False)
    for x, z in ((-4.4, 11.6), (12.4, 11.6), (-4.4, 24), (12.4, 24), (-4.4, 48.4), (12.4, 48.4), (-39.8, 8.6)):
        put("GardenLantern", x, 0, z, 0, solid=True, dark=True)
    for x, z in ((-2.4, 3.6), (10.4, 3.6)):  # big pots beside the front door
        put("Sq_PlanterRound", x, 0, z, x * 40, .72, solid=True)
    put("DoorMat", 4, .06, 3, 0, (1.6, 1, 1.3), solid=False)
    # way under the road and the big road
    for z in (92.5, 107.5):
        row("GravelEdge", "x", -92, -12, z, 3, 0 if z > 100 else 180, unit=16, solid=False, far=True)
        row("GravelEdge", "x", 20, 44, z, 3, 0 if z > 100 else 180, unit=12, solid=False)
    pole = [(-70, 88), (-30, 88), (17, 84), (33, 58)]
    top = [(x, 21, z) for x, z in pole]
    for (x, z), t in zip(pole, top):
        bar((x, -1, z), (x, 23, z), .8, [70, 62, 56], "Wood", solid=True)
        bit(x, 21.2, z, 5, .35, .35, [70, 62, 56], "Wood", ry=20)
        for a in (-2, 0, 2):
            bit(x + a, 21.6, z, .24, .5, .24, [120, 128, 126], "Marble")
    ways = top + [(25.4, 23, 1.4)]
    for a, b in zip(ways, ways[1:]):
        for d in (-1.8, 1.8):
            cable((a[0] + d, a[1] + .7, a[2]), (b[0] + (d if b[2] > 2 else d * .2), b[1] + .7, b[2]), 2.6 if b[2] > 2 else 1.6, .1)
    for x, z, w, h, r in ((-14, 112, 5, 3, 20), (18, 113, 7, 4, 50), (-26, 86, 4, 2.4, 75), (24, 74, 5, 3, 10), (-9, 71, 3.4, 2, 33), (40, 112, 9, 5, 64), (-48, 114, 10, 6, 15), (13, 125, 6, 5, 40)):
        bit(x, h * .22, z, w, h, w * .8, [92, 96, 98], "Rock", ry=r, rx=r % 13, rz=r % 9)
    for i, (x, z) in enumerate(((-20, 88), (-36, 74), (-52, 82), (18, 70), (42, 82), (-14, 76), (24, 116), (-8, 114), (60, 70), (-70, 70), (52, 112), (-34, 114))):
        put("AgaveBig" if i % 3 == 0 else "AgaveSmall", x, 0 if z < 108 else (z - 113) / 28 * 21 if 9 < x < 25 and z > 113 else (z - 108) / 42 * 30 if x > 25 else 0, z, i * 47, .9 + i % 4 * .12, solid=False)


def hill():
    kinds = ("PineTall", "PineUmbrella", "PineYoung")
    n = 0
    for p in L["props"]:
        if p["model"] == "PineTree":
            x, y, z = p["at"]
            s = p.get("scale", 1)
            near = abs(x) <= 25 and z >= 150
            k = kinds[(n * 2 + (0 if near else 1)) % 3]
            n += 1
            f = dict(PineTall=.72, PineUmbrella=.86, PineYoung=1.05)[k]
            put(k, x, y - .3, z, x * 31 % 360, s * f, solid=near, far=True, bark=1)
            p["done"] = True
    # the storm threw a pine over the old field wall: the rifle lies on it
    put("PineFallen", .4, HILL - .1, 152.2, 3, (.92, .74, .8), solid=False)
    for b in L["boxes"]:
        if b["n"] in ("RifleStone", "FieldWall"):
            b["see"] = b["n"] == "FieldWall"
            b["look"] = "drywall"
    for x0, x1 in ((-25, -9), (9, 25)):
        row("GravelEdge", "x", x0, x1, 151.6, HILL + 2.45, 0, unit=8, k=(1.6, .9), solid=False, hide=["Gravel"])
        row("GravelEdge", "x", x0, x1, 152.9, HILL, 0, unit=8, k=(1.8, 1), solid=False)
    for x, z, w, h, r in ((-17, 176, 4, 2.6, 30), (-7, 187, 5, 3, 70), (22.4, 163, 3.6, 2.4, 15), (12, 187, 3, 2, 50), (-23, 163, 3, 2.2, 80)):
        bit(x, HILL + h * .25, z, w, h, w * .75, [88, 92, 95], "Rock", ry=r, rx=r % 13, rz=r % 9, solid=True)
    for i, (x, z) in enumerate(((-6, 158), (18, 181), (-18, 187), (22.6, 172), (-12.6, 170), (5, 188))):
        put("AgaveSmall", x, HILL, z, i * 63, .8 + i % 3 * .2, solid=False)
    v = [p for p in L["props"] if p["model"] == "RosaVan"][0]
    x, y, z = v["at"]
    put("RosaVan", x, y, z, v["yaw"], hide=["HeadL", "HeadR"], seats=v["seats"], name="RosaVan")  # the engine is off, no light
    put("RosaVan", x, y, z, v["yaw"], solid=False, only=["HeadL", "HeadR"], name="VanHeads", tint=[96, 100, 104])
    v["done"] = True
    put("It_RifleCase", 9.4, HILL + .02, 175.4, 72, solid=False)
    # far: ridges of pines, the lights of his town by the sea
    for i, (x, y, z) in enumerate(((-150, 22, -150), (-108, 14, -138), (-60, 20, -150), (-24, 24, -158), (20, 18, -146), (64, 22, -152), (112, 16, -142), (152, 22, -152), (-140, 9, -30), (-150, 12, 40), (136, 6, 0), (150, 10, 60), (-128, 5, 84), (130, 5, 84))):
        put(kinds[i % 2], x, y, z, i * 77, 1.05 + i % 3 * .16, solid=False, far=True)
    for i in range(34):  # the dark edge of the wood behind the house and on the ridges
        a = i * 2.399
        x = -150 + i * 9.3
        z = -108 - (i * 37 % 60)
        y = max(0, (-z - 100) / 160 * 62) - 1
        put(kinds[i * 5 % 3], x, y, z, i * 77, 1.1 + i * 13 % 7 * .09, solid=False, far=True)
    for i in range(12):  # both sides of the road and the slopes under the hill
        x, z = ((-94, 86), (-76, 78), (-88, 60), (-72, 40), (-84, 20), (-78, -6), (84, 84), (96, 60), (86, 36), (100, 10), (88, -20), (92, -52))[i]
        put(kinds[i * 2 % 3], x, -.4, z, i * 50, .95 + i % 4 * .12, solid=False, far=True)
    for i in range(26):
        a = i * 2.399
        x, z = -205 + math.cos(a) * i * 3.1, 34 + math.sin(a) * i * 2.2
        y = max(1, (-x - 110) / 190 * 54) + 2
        bit(x, y, z, 1.5, 1.1, 1.5, [255, 226, 186] if i % 4 else [214, 232, 255], "Neon", q=2)


# ===================================================================== inside
def boxes_of(x, y, z, *list_):
    for dx, dy, dz, yaw, s in list_:
        put("CardboardBox", x + dx, y + dy, z + dz, yaw, s, solid=False)


def thin():
    """the budget of parts (2600): crumbs nobody sees go, and every second far light of his town"""
    town = [b for b in BITS if b.get("q") == 2 and b["mat"] == "Neon"][::2]
    BITS[:] = [b for b in BITS if b not in town and (b.get("solid") or b.get("tr") or max(b["size"]) >= .85)]
    pines = [p for p in PUT if p.get("far") and "Pine" in p["m"]][::2]
    PUT[:] = [p for p in PUT if p not in pines]


def trims():
    """skirting, painted band, crown for the rooms he walks through"""
    def room(x0, x1, z0, z1, y, top, holes, band=None, skirt=.9, col=DARK, crowns=True):
        for axis, at, side, a0, a1, h in (("x", z1, -1, x0, x1, holes.get("s", ())), ("x", z0, 1, x0, x1, holes.get("n", ())), ("z", x0, 1, z0, z1, holes.get("w", ())), ("z", x1, -1, z0, z1, holes.get("e", ()))):
            if h is None:
                continue
            wide = [(a - .5, b + .5) for a, b in h]
            along(axis, at, side, a0, a1, y, y + skirt, .22, col, "WoodPlanks", wide, var="Hs_T_Ceiling")
            if band:
                along(axis, at, side, a0, a1, y + skirt, y + band[0], .06, band[1], band[2], wide, var=band[3])
                along(axis, at, side, a0, a1, y + band[0], y + band[0] + .22, .16, col, "WoodPlanks", wide, var="Hs_T_Ceiling")
            if crowns:
                crown(axis, at, side, a0, a1, top)
    PAINT = (4.4, SLATE, "Plaster", "Hs_T_Peeled")
    room(-25, 25, -40, 0, 0, TOP, dict(s=[(0, 8), (10, 18)], n=[(-12.6, 6.6)], w=[(-37.5, -33), (-22.4, -5.5)], e=[(-9, -1), (-19, -11)]), band=(4.4, SLATE, "Plaster", "Hs_T_Room"))
    room(-38, -26, -70, 0, UP, TOP, dict(w=[(-12, -7.5), (-32, -27.5), (-55, -50.5), (-67, -62.5)], e=[(-23.5, -14.5), (-37, -29), (-57, -49)]), band=(3.8, [122, 112, 104], "WoodPlanks", "Hs_T_Ceiling"))
    room(36, 72, -65, -35, UP, TOP, dict(w=[(-57, -49)], n=[(45.6, 56.4), (66, 70.5)], s=[(50, 58)]), band=(3.6, [122, 108, 98], "WoodPlanks", "Hs_T_Ceiling"))
    room(-25, 35, -65, -41, UP, TOP, dict(w=[(-57, -49)], e=[(-57, -49)]), crowns=False)
    for z0, z1, h in ((-19, 0, [(-12, -7.5)]), (-40, -20, [(-32, -27.5)]), (-58, -47, [(-55, -50.5)]), (-70, -59, [(-67, -62.5)])):
        d = [(-50, -45.5)]
        room(-60, -39, z0, z1, UP, TOP, dict(e=h, n=d if z0 in (-19, -58) else (), s=d if z1 == -20 or z1 == -59 else [(-59.8, -55.3)] if z1 == -47 else ()), skirt=.6, col=[200, 200, 194], crowns=False)


def ceilings():
    def c(x0, x1, z0, z1, y, col, mat, var):
        bit((x0 + x1) / 2, y - .04, (z0 + z1) / 2, x1 - x0, .08, z1 - z0, col, mat, var=var)
    W = [150, 142, 134]
    c(-25, 25, -40, 0, TOP, W, "WoodPlanks", "Hs_T_Ceiling")
    c(-38, -26, -70, 0, TOP, [208, 210, 206], "Plaster", "Hs_T_Room")
    c(-60, -39, -70, 0, TOP, [204, 206, 202], "Plaster", "Hs_T_Room")
    c(-25, 35, -65, -41, TOP, W, "WoodPlanks", "Hs_T_Ceiling")
    c(36, 72, -65, -35, TOP, W, "WoodPlanks", "Hs_T_Ceiling")
    c(-60, -26, -24, 0, 11, [200, 204, 202], "Plaster", "Hs_T_Room")
    c(-37, -26, -46, -25, 11, [186, 190, 188], "Plaster", "Hs_T_Room")
    for z in (-4, -12, -20.5, -28.5, -36.5):  # hall: beams over the short way, on the columns
        for x in (-15, 5):
            put("Beam20", x, TOP - .06, z, 0, (1, 1.1, 1.1), solid=False)
        put("Beam10", 20, TOP - .06, z, 0, (1, 1.2, 1.3), solid=False)
    for x in range(-20, 34, 9):  # long room
        put("Beam20", x, TOP - .06, -53, 90, (1.2, 1, 1), solid=False)
    for x in (42, 50, 58, 66):
        put("Beam20", x, TOP - .06, -50, 90, (1.5, 1, 1), solid=False)
    for z in (-6, -12, -18):  # kitchen
        put("Beam20", -43, 10.96, z, 0, (1.7, .7, .8), solid=False)


def kitchen():
    window(-56, 0, 180, 3, "WindowWood")
    window(-36, 0, 180, 3, "WindowWood")
    window(-60, -14, 90, 3, "WindowWood")
    put("CurtainShortOpen", -56, 3, 0, 180, solid=False)
    put("CurtainShortOpen", -36, 3, 0, 180, solid=False)
    along("x", -24, 1, -60, -26, 2.9, 5.2, .06, [214, 220, 222], "Marble", [(-60, -54.5), (-52.8, -45.2)], var="Hs_T_Talavera")
    along("z", -60, 1, -24, 0, 2.9, 5.2, .06, [214, 220, 222], "Marble", var="Hs_T_Talavera", holes=[(-16.2, -11.8), (-24, -22)])
    for z in (-8.5, -11.5, -14.5, -17.5, -20.5):
        put("KitchenBase" if z != -11.5 else "KitchenSink", -60, 0, z, 90, (1 if z != -11.5 else 3 / 3.6, 1, 1), open={"DoorL": .5} if z == -17.5 else None)
    bit(-58.75, 2.98, -14.5, 2.5, .16, 15.1, [196, 200, 200], "Marble", var="Hs_T_FloorCheck", solid=True)
    for z in (-6.6, -19.6, -22.6):
        put("KitchenWall", -60, 4.9, z if z != -22.6 else -22.6, 90, solid=False, open={"DoorR": .8} if z == -19.6 else None)
    put("KitchenBase", -43.5, 0, -24, 0)
    put("KitchenSink", -40, 0, -24, 0)
    put("KitchenDrawers", -37.3, 0, -24, 0)
    put("Stove", -34.6, 0, -22.8, 0)
    put("KitchenBase", -31.9, 0, -24, 0)
    put("Fridge", -46.6, 0, -24, 0, open={"Door": .22})
    put("Hutch", -51, 0, -22.8, 0)
    # the block in the middle: two rows of cupboards back to back under one stone
    for z in (-14.5, -11.5):
        put("KitchenBase", -52, 0, z, 90, (1, 1, .66), solid=False)
        put("KitchenBase", -52, 0, z, -90, (1, 1, .66), solid=False)
    bit(-52, 1.5, -13, 3, 3, 6.1, CHALK, "Wood", tr=1, solid=True)
    bit(-52, 2.99, -13, 3.5, .2, 6.6, [186, 192, 194], "Marble", var="Hs_T_FloorCheck", solid=True)
    put("TableKitchen", -44, 0, -12, 90)
    for x, z, yaw in ((-41, -11, -80), (-44, -16.4, 10), (-47.2, -9.4, 60)):
        put("ChairKitchen", x, 0, z, yaw)
    put("Cupboard", -30, 0, -1.6, 180)
    # seventeen plates every evening, and one
    for i, (x, z, n) in enumerate(((-52.6, -11.4, 9), (-51.2, -11.2, 8))):
        for k in range(n):
            bit(x + (k * 7 % 3 - 1) * .02, 3.13 + k * .085, z + (k * 5 % 3 - 1) * .02, .05, 1.06 + (k % 2) * .04, 1.06 + (k % 2) * .04, [216, 220, 218], "Marble", rz=90, shape="Cylinder", q=2)
    put("CookingPot", -52, 3.09, -14.2, 20, 1.5, solid=False)
    put("Kettle", -34.8, 2.88, -23, 200, solid=False)
    put("BrassPot", -59, 3.07, -16.6, 0, solid=False)
    put("WaterTray", -59, 3.07, -8.6, 90, solid=False)
    put("LimeBowl", -44.2, 2.86, -10.6, 0, solid=False)
    put("Microwave", -58.9, 3.07, -20.4, 90, solid=False)
    put("Sq_CrateLimes", -30.6, 3.95, -1.6, 185, solid=False)
    put("Sq_CrateTomatoes", -33.4, 0, -1.6, 170, solid=False)
    put("Sq_CratesEmpty", -28.4, 0, -6.4, 85, solid=False)
    put("SaltSackA", -33.6, 1.18, -1.7, 80, .7, solid=False)
    put("WallPhone", -26, 5.4, -13, -90, solid=False)
    put("Radiator", -26, 0, -18.4, -90)
    for i, (x, y, z) in enumerate(((-44.6, 2.86, -13.2), (-43.4, 2.86, -13.7), (-55.2, 3.6, 2.7), (-31.2, 3.95, -2.2), (-59.2, 3.07, -14.4))):
        put("SodaBottle", x, y, z, i * 50, 1, solid=False, attr=dict(Kind="bottle"), id=f"kb{i + 1}", body=True)
    for i, x in enumerate((-56.6, -55.6, -54.4)):  # the hooks of the cooks: two aprons, one hook is empty
        bit(x, 5.6, -23.9, .1, .2, .2, STEEL, "Metal", q=3)
    # paper S1 beside the door: who still eats here
    along("x", 0, -1, -42.95, -41.85, 3.65, 5.15, .03, PAPER, "SmoothPlastic")
    for i in range(6):
        along("x", -.03, -1, -42.8, -42.8 + (.5 + i * 37 % 40 / 100), 4.86 - i * .19, 4.9 - i * .19, .01, [60, 60, 66], "SmoothPlastic", q=2)
    put("CurtainShortOpen", -60, 3, -14, 90, solid=False)
    # boot room: eight hooks, two coats still hang there
    along("z", -37, 1, -44, -34, 6, 6.6, .16, OLDWOOD, "Wood", [(-46, -41)])
    for i in range(6):
        bar((-36.8, 6.3, -40.2 + i * 1.2), (-36.4, 6.42, -40.2 + i * 1.2), .1, STEEL)
    for z, c, h in ((-39, [52, 60, 70], 4.2), (-36.6, [86, 84, 76], 3.8)):
        bit(-36.35, 6.1 - h / 2, z, .7, h, 1.5, c, "Fabric", q=2)
        bit(-36.3, 6.1 - h * .3, z - .95, .5, h * .55, .42, c, "Fabric", rx=-6, q=2)
        bit(-36.3, 6.1 - h * .3, z + .95, .5, h * .55, .42, c, "Fabric", rx=6, q=2)
    bit(-29, 1.5, -45, 5, .24, 1.5, WOOD2, "WoodPlanks", solid=True)
    for x in (-31.1, -26.9):
        bit(x, .7, -45, .25, 1.4, 1.3, WOOD2, "WoodPlanks", solid=True)
    for i in range(5):  # boots stand in a row, dry
        bit(-31 + i * .95, .35, -44.8, .36, .7, .4, BLACK, "Leather", q=2)
        bit(-31 + i * .95, .15, -44.45, .36, .3, .8, BLACK, "Leather", q=2)
    put("Drum", -27.4, 0, -27, solid=True)
    boxes_of(-35.6, 0, -27, (0, 0, 0, 10, 1.3), (.1, 1.47, -.1, 30, 1.1), (1.9, 0, .2, 80, 1.2))
    put("DoorMat", -31.5, 0, -28, 0, solid=False)


def cellar():
    put("Switchboard", -25, DEEP, -42, 0, hide=["LeverL", "LeverR", "NeedleL", "NeedleR", "LampOn", "LampOff"], solid=True)
    for x, z in ((-36.2, -27.6), (-13.9, -30)):
        put("Shelf", x, DEEP, z, 0 if x < -30 else 180, .55, solid=False)
    put("SaltPallet", -20.5, DEEP, -24.2)
    put("CrateStack", -15.4, DEEP, -24.2, 90)
    put("WorkBench", -29.6, DEEP, -23.2, 180, .68)
    put("InkCans", -28.6, DEEP + 2.3, -23.5, 200, .9, solid=False)
    put("It_RadioSet", -31, DEEP + 2.3, -23.4, 180, .8, solid=False)
    put("Hd_Cot", -35.6, DEEP, -33.4, 0, solid=True)  # the man at the switch slept here
    put("PaperRoll", -15.4, DEEP, -40.4, 0, .8, solid=True)
    # boiler
    x, z = -34.6, -39.2
    bit(x, DEEP + 3.6, z, 6, 3.6, 3.6, [96, 100, 100], "Metal", rz=90, shape="Cylinder", solid=True)
    for y in (1.2, 3.6, 6):
        bit(x, DEEP + y, z, .3, 3.8, 3.8, RUST, "CorrodedMetal", rz=90, shape="Cylinder")
    bit(x + 1.7, DEEP + 2, z + .4, .5, 1.5, 1.3, [54, 56, 58], "Metal")
    bit(x + 1.7, DEEP + 4.6, z + .4, .9, .7, .7, [206, 208, 200], "SmoothPlastic", shape="Cylinder", ry=0)
    for a in (-1, 1):
        bar((x + a, DEEP + 6.6, z), (x + a, -2.1, z), .42, RUST, "CorrodedMetal")
    # pipes and cables under the ceiling, all of them go to the board
    for z, t, c in ((-26.4, .5, RUST), (-27.2, .34, [112, 116, 116]), (-41.4, .4, RUST)):
        bar((-37, -2.6, z), (-13, -2.6, z), t, c, "CorrodedMetal")
        for x in (-33, -20):
            bit(x, -2.3, z, .2, .7, t + .2, STEEL, "Metal", q=2)
    for i in range(7):
        x = -27.2 + i * .74
        bar((x, DEEP + 8.8, -41.7), (x, -2.2, -41.7), .14, [(30, 32, 34), (74, 40, 36), (40, 52, 64)][i % 3], "SmoothPlastic")
    for i in range(5):
        cable((-26 + i * .5, -2.3, -41.4), (-13.2, -2.3 - i * .12, -39.6 + i * .3), .5, .12, n=4, q=2)
    put("UtilityBox", -20.4, DEEP + 2, -41.8, 0, .7, solid=False)
    put("Drum", -31, DEEP, -40.6)
    put("Drum", -29.3, DEEP, -41, 40)
    put("Hd_Can", -30.4, DEEP + 2.93, -40.5, 0, 1.3, solid=False)
    bit(-14.4, DEEP + 8.7, -37, .5, .5, 1.6, [46, 50, 50], "Metal")  # the little lamp over the way out has its own battery
    bit(-13.1, DEEP + 9.4, -37, .05, .9, 2.6, [60, 110, 84], "SmoothPlastic")
    for a, b in (((-55, 0), (-38, DEEP)), ((6, 0), (-12, DEEP))):  # hand rails
        z = -25.4 if a[0] < -40 else -34.4
        bar((a[0], a[1] + 3.2, z), (b[0], b[1] + 3.2, z), .16, STEEL)
        for k in (.1, .5, .9):
            bar((a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k + 3.2, z), (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k + 3, z + (.4 if a[0] < -40 else .4)), .12, STEEL, q=2)


def hall():
    put("StairStoneTurn", -13.04, 0, -7, 0, 6 / 7, solid=False, f="Houses")
    for x, z in ((-3.5, -28.5), (18.5, -28.5), (18.5, -8), (-3.5, -8)):  # two orders of columns, a band of stone between them
        put("VillaColumn", x, 0, z, 0, (1.15, 1.02, 1.15), solid=False, f="Houses", tint=(206, 190, 164))
        bit(x, 11.3, z, 2.9, 1.4, 2.9, [150, 152, 150], "Limestone")
        bit(x, 12.1, z, 3.3, .25, 3.3, [160, 162, 160], "Limestone")
        put("VillaColumn", x, UP + .2, z, 0, (1.05, 1, 1.05), solid=False, f="Houses", tint=(206, 190, 164))
    row("Balustrade", "x", -12.5, 5, -33.6, 0, 0, solid=False)
    put("Balustrade", -12.4, 0, -36.8, 90, (.62, 1, 1), solid=False)
    put("BalustradePost", -12.4, 0, -33.6, 0, solid=False)
    put("BalustradePost", 5.5, 0, -33.6, 0, solid=False)
    put("Balustrade", -25.7, UP, -33, 90, (.8, 1, 1), solid=False)
    for z in (-36.9, -29.1):
        bit(-25.7, UP + 1.75, z, 1, 3.5, .5, [150, 152, 150], "Limestone")
    put("RugSarape", 9, 0, -17, 0, (1.6, 1, 1.35), solid=False)
    # a table for twelve, laid for one
    put("LongTable", 9, .06, -17, 0, cover="HallCover2")
    put("DiningChair", 17.3, .06, -17, -90)
    put("PlaceSetting", 14.6, 2.93, -17, 90, solid=False)
    put("CoffeeSet", 11, 2.93, -16.4, 30, solid=False)
    put("BooksStack", 3, 2.93, -17.6, 25, solid=False)
    for i, x in enumerate((-10.6, -7.9, -5.2, -2.5, .2, 2.9)):  # eleven chairs stand with their backs to the rail, five of them upside down on the others
        put("DiningChair", x, 0, -31.7, (3, -4, 2, 5, -2, 4)[i])
        if i != 3:
            put("DiningChair", x, 3.32, -31.5, (178, 4, 175, 0, 5, 181)[i], solid=False, roll=180)
    put("GrandfatherClock", 24.1, 0, -24.6, -90, attr=dict(Noise="spot_clock"), name="TallClock")
    put("SofaLeather", 9, 0, -5, 180)
    put("PlasticCover", 9.2, -.1, -5, 178, (1.22, .86, .72), solid=False)  # it still wears the plastic of the shop
    put("MarbleConsole", 24, 0, -32.6, -90)
    put("MirrorRich", 25, 6.8, -32.6, -90, solid=False)
    put("VaseBlue", 24, 3.04, -31, 0, attr=dict(Kind="bottle"), id="vase1", solid=False, body=True)
    put("SampleFrameC", 23.8, 3.04, -33.6, -100, 1.2, solid=False)
    put("HallChair", -14.6, 0, -38.6, 0)
    put("CabinetRich", -23.2, 0, -27, 90, open={"DoorA": .5})
    put("CabinetRich", -22.6, 0, -2, 180)
    boxes_of(22.6, 0, -21.6, (0, 0, 0, 12, 1.7), (.1, 1.92, .1, 40, 1.4), (-2.2, 0, .5, 75, 1.4))
    put("FrameStack", 17.6, 0, -39.95, 0, solid=True)
    put("RugRunner", 21.6, .55, -38.9, 0, (.42, 6, .3), solid=False)  # a rolled rug
    for x, z, yaw in ((14, 0, 180), (25, -5, -90), (25, -15, -90)):
        put("CurtainTallOpen", x, 0, z, yaw, solid=False)
    for x in (-6, 4, 14):
        window(x, 0, 180)
    for z in (-5, -15, -25):
        window(25, z, -90)
    put("DoorBalcony", 14, 0, 1, 0, solid=False)
    for z in (-5, -15):
        put("DoorBalcony", 26, 0, z, 90, solid=False)
    pale("z", 25, -1, -37.4, 7.4, 2.4, 3.4)
    pale("x", 0, -1, 21.6, 7.6, 4, 3)
    pale("x", -40, 1, 10, 8, 4.6, 3.4)
    pale("z", -25, 1, -28, 9.4, 3.2, 4.2)
    put("SampleFrameB", 16.6, 7.6, -40, 0, 1.15, solid=False)
    put("PictureStorm", -20.4, 7.2, -40, 0, solid=False)
    for x, z, yaw in ((-1.6, 0, 180), (9.05, 0, 180), (25, -20, -90), (25, -28.8, -90), (-25, -38.9, 90), (-17, -40, 0), (8.6, -40, 0)):
        put("WallCandles", x, 6.6, z, yaw, solid=False, dark=True)
    put("DoorMat", 4, 0, -2.2, 0, 1.3, solid=False)


def upstairs():
    put("RugRunner", -32, UP + .02, -7.1, 90, (1.02, 1, 1.42), solid=False)
    for i in range(1, 5):
        put("RugRunner", -32, UP + .02, -7.1 - i * 13.9, 90, (1.0, 1, 1.42), solid=False)
    put("Commode", -27.1, UP, -12, -90)
    put("MirrorRich", -26, UP + 6.4, -12, -90, solid=False)
    put("Commode", -36.9, UP, -21.5, 90, open={"Drawer1": .6})
    put("Commode", -36.9, UP, -37, 90)
    put("SideTable", -27.8, UP, -42.6, 0)
    put("VaseClay", -27.8, UP + 2.79, -42.6, 0, solid=False, attr=dict(Kind="bottle"), id="vase2", body=True)
    put("MarbleConsole", -27, UP, -61.5, -90)
    put("MantelClock", -27, UP + 3.04, -61.5, -90, solid=False)
    put("SampleFrameC", -27, UP + 3.04, -63.4, -80, solid=False)
    put("HallChair", -36.6, UP, -58.6, 90)
    put("VaseBlue", -36.9, UP + 4.04, -37.6, 0, solid=False, attr=dict(Kind="bottle"), id="vase3", body=True)
    # frames with the picture of the store still in them, the same beach every time
    for z, a, dy in ((-24, "SampleFrameA", 0), (-18.4, "SampleFrameB", .3), (-35, "SampleFrameB", .1), (-40.6, "SampleFrameA", 0), (-44.2, "SampleFrameA", .5), (-60, "SampleFrameB", 0)):
        put(a, -38, UP + 5.8 + dy, z, 90, solid=False, name="SampleFrameA" if z == -24 else None)
    for z, a in ((-6, "SampleFrameB"), (-40.4, "SampleFrameA"), (-46.8 + 1.6, "SampleFrameA"), (-66, "SampleFrameB")):
        put(a, -26, UP + 5.8, z, -90, solid=False)
    put("FrameStack", -33.4, UP, -.1, 180, (.8, .8, .8), solid=False)
    pale("x", 0, -1, -30, UP + 6.4, 3.4, 4.4)
    put("PictureHorse", -32, UP + 6, -70, 0, solid=False)
    for z in (-3.6, -25.5, -46.3, -68.4):
        put("WallCandles", -26 if z not in (-25.5, -46.3) else -29, UP + 5.6, z, -90, solid=False, dark=True)
    # room 1: guests never came
    window(-56, 0, 180)
    window(-46, 0, 180, shut=1)
    window(-60, -10, 90)
    put("CurtainTallOpen", -56, UP, 0, 180, (.62, 1, 1), solid=False)
    put("Bed", -56, UP, -13, 90, hide=["Cover"])
    put("MattressPlastic", -55.7, UP + 1.35, -13, 90, (.98, 1, .94), solid=False)
    put("Nightstand", -59, UP, -8.2, 90)
    put("TableLamp", -59, UP + 2.05, -8.2, 90, solid=False, dark=True)
    put("Wardrobe", -42, UP, -1.6, 180, open={"DoorL": .6})
    put("ArmchairOld", -43, UP, -16, 30)
    put("PlasticCover", -43, UP - .05, -16, 30, (.68, 1.02, .6), solid=False)
    put("FrameStack", -52.5, UP, -19, 0, solid=True)
    boxes_of(-51.6, UP, -2.6, (0, 0, 0, 14, 1.6), (.2, 1.8, 0, 50, 1.3), (2.2, 0, .3, 80, 1.3))
    put("RugHousehold", -50, UP, -9.4, 90, solid=False)
    pale("x", -20 + 1, 1, -56, UP + 6, 3, 2.4)
    put("LightSwitch", -39, UP + 3.7, -6.8, -90, solid=False)
    # room 2: one card for every shop
    window(-60, -30, 90)
    put("CurtainTallOpen", -60, UP, -30, 90, (.62, 1, 1), solid=False)
    put("OfficeDesk", -52, UP, -31, 90, open={"Drawer1": .7})
    put("CardBox", -51.4, UP + 2.89, -31.6, 80, solid=False, name="CardBox")
    for i, (x, z, a) in enumerate(((-52.9, -29, 12), (-52.4, -34, -20), (-51.2, -33.7, 35), (-53, -33.1, 70), (-50.9, -29.4, 95))):
        put("CardsLoose", x, UP + 2.89 + i * .004, z, a, solid=False, hide=[f"Card{k}" for k in range(1, 7) if k != i + 1])
    put("ChairWood", -55, UP, -30.6, 90)
    put("BookShelf", -59.3, UP, -23, 90)
    put("BookShelf", -59.3, UP, -37, 90)
    put("SafeBig", -42, UP, -37.9, 0)
    put("Commode", -42.6, UP, -21.2, 180)
    put("LedgerFriday", -53.3, UP + 2.89, -31.4, 100, solid=False)
    put("It_Folder", -42.6, UP + 4.05, -21.3, 170, solid=False)
    put("BooksStack", -42, UP + 5, -37.6, 20, solid=False)
    put("RugHousehold", -49.6, UP, -29.6, 0, (1.4, 1, 1.5), solid=False)
    put("TrophySmall", -41.2, UP + 4.05, -21.2, 180, solid=False)
    # the town on the wall: one pin for every shop, threads, some already fell off
    along("x", -40, 1, -55.6, -46.4, UP + 4.6, UP + 10, .1, [148, 132, 108], "Fabric")
    along("x", -39.9, 1, -55, -47, UP + 5, UP + 9.6, .03, [196, 196, 182], "SmoothPlastic")
    for i in range(9):  # streets
        if i % 2:
            along("x", -39.87, 1, -55 + i * .84, -54.9 + i * .84, UP + 5, UP + 9.6, .01, [120, 124, 124], "SmoothPlastic", q=2)
        else:
            along("x", -39.87, 1, -55, -47, UP + 5.2 + i * .5, UP + 5.28 + i * .5, .01, [120, 124, 124], "SmoothPlastic", q=2)
    for i in range(12):
        bit(-54.4 + i * 2.7 % 7, UP + 5.4 + i * 1.7 % 3.8, -39.8, .2, .2, .2, [168, 52, 40] if i % 3 else [214, 214, 206], "SmoothPlastic", shape="Ball", q=2)
    # room 3: linen
    window(-60, -52.5, 90)
    for y in (.3, 2.4, 4.5, 6.6):
        bit(-43.2, UP + y, -56.9, 8, .16, 2, [196, 196, 188], "Wood", solid=y == 2.4)
    for x in (-47.1, -43.2, -39.3):
        bit(x, UP + 3.5, -56.9, .16, 7, 2, [196, 196, 188], "Wood", solid=True)
    for i in range(14):
        c = [[214, 216, 210], [196, 204, 208], [172, 186, 192]][i % 3]
        bit(-46.3 + (i * 1.7) % 6.6, UP + (.38, 2.48, 4.58)[i % 3] + .42, -56.9, 1.5, .8 - i % 2 * .22, 1.6, c, "Fabric", ry=i * 3 % 7 - 3, q=2)
    put("TableKitchen", -53.5, UP, -53, 0)
    put("IroningPress", -41.4, UP, -49.2, -90)
    for i, h in enumerate((.5, .36, .3)):
        bit(-54.4 + i * .1, UP + 2.86 + sum((.5, .36, .3)[:i]) + h / 2, -53, 2, h, 1.6, [[214, 216, 210], [190, 200, 206], [214, 216, 210]][i], "Fabric", ry=i * 4 - 3, q=2)
    put("Sq_WashLineSheets", -50, UP + 11.6, -48.4, 0, (.98, 1.4, 1), solid=False)
    boxes_of(-58.4, UP, -56.4, (0, 0, 0, 5, 1.4), (1.8, 0, -.1, 90, 1.2))
    # room 4: his own. One side of the bed is used
    window(-60, -64.5, 90)
    window(-50, -70, 0, shut=1)
    put("CurtainTallOpen", -60, UP, -64.5, 90, (.62, 1, 1), solid=False)
    put("Bed", -56, UP, -64.5, 90, hide=["Cover"])
    put("MattressPlastic", -55.7, UP + 1.35, -64.5, 90, (.98, 1, .94), solid=False)
    bit(-56.2, UP + 2.26, -66, 4.6, .16, 2.2, [112, 122, 128], "Fabric", ry=4)  # one blanket, folded, on one side
    bit(-58.6, UP + 2.4, -65.8, 1.3, .5, 1.9, [206, 208, 204], "Fabric", rz=8)
    put("Nightstand", -59, UP, -60.4, 90, open={"Drawer": .5})
    put("AlarmClock", -59.1, UP + 2.05, -60.5, 80, solid=False)
    bit(-58.65, UP + 2.07, -60.15, .5, .02, .76, PAPER, "SmoothPlastic", ry=66)
    put("Wardrobe", -43.4, UP, -69, 0, open={"DoorR": .7})
    put("HatStand", -51.4, UP, -60.2, 180, hide=["Hat"])
    put("SampleFrameB", -47.2 + 4.4, UP + 5.8, -59, 180, solid=False)
    put("RugSarape", -50.6, UP, -64.6, 90, (.62, 1, .8), solid=False)
    # way from the servants' stairs
    put("StairWood", -38, 0, -43.5, 90, (1.02, 1.2, 17 / 14.73), solid=False, f="Houses")


def longroom():
    """what he took from shops that could not pay. Every piece has a paper with a name. He never knew what to do with it"""
    y = UP
    put("CabinetRich", -18.6, y, -43.3, 180)
    put("ShopCounter", -4, y, -63.4, 0, (1.1, 1, 1.15))   # A CLOTH SHOP: its counter, its boxes, its linen dresser
    for x, a in ((-6.6, 8), (-4.9, -5), (-1.6, 14)):
        put("BoxShut", x, y + 3.2, -63.4, a, (1, .9, 1), solid=False)
    put("Hutch", 9.6, y, -62.8, 0, (.96, .93, 1.45))
    put("TypeCabinet", -7, y, -42.4, 180)                 # PRINT SHOP
    put("PaperReams", -7.6, y + 4.34, -42.4, 175, solid=False)
    put("SofaOld", 9.8, y, -55.4, 0)
    put("Sq_ScooterBox", 11, y, -45.4, 70, solid=True)    # the delivery scooter of the kitchen
    put("ImposingTable", -5, y, -53, 90, (1.33, .97, .82))
    put("MoneyCounter", -5, y + 3.2, -51, 80, solid=False)
    put("RadioGrey", -5.2, y + 3.2, -54.4, 70, solid=False)
    put("SteelDesk", 22, y, -52.6, 90, (1.29, .98, .9))
    put("TvOld", 22, y + 3.2, -54.4, 70, solid=False)     # SAL
    put("TvSmall", 22, y + 3.2, -51.2, 110, solid=False)
    put("Wardrobe", 25.6, y, -63.6, 0)
    put("Stove", 33.6, y, -63.6, 0)
    put("Sq_CafeTable", 19.6, y, -43, 20)                 # a cafe, folded up
    for i, (x, z, a, h) in enumerate(((17, -42.6, 170, 0), (22, -42.8, 190, 0))):
        put("Sq_CafeChair", x, y + h, z, a)
    put("Sq_CafeChair", 19.6, y + 4.6, -43, 40, solid=False, roll=180)
    put("Locker", 2.6, y, -42, 180)
    put("IroningPress", 16.4, y, -63.2, 0)
    for x, z, a in ((-23.4, -46.2, 0), (-23, -48.2, 3)):  # rolled rugs
        bar((x, y + .5, z - .8), (x + .3, y + .5, z + 3), .95, [84, 70, 66], "Fabric", solid=False)
    bar((-23.2, y + 1.3, -47.4), (-23, y + 1.3, -43.6), .9, [72, 86, 98], "Fabric")
    for x, yy, z, yaw, t in ((-18.6, y + 5, -45, 180, 4), (-4, y + 3.5, -61.75, 0, -6), (9.6, y + 5.4, -60.9, 0, 5), (-7, y + 3, -43.65, 180, 7), (9.4, y + 2.4, -53.6, 0, -4), (22, y + 2.2, -50, 90, 5), (25.6, y + 5, -62.3, 0, -5), (33.6, y + 2, -62.4, 0, 4), (2.6, y + 5, -43, 180, -3), (12.4, y + 3.2, -44.4, 160, 9), (-5, y + 2.4, -51.4, 90, -5), (16.4, y + 3.4, -61.7, 0, 6)):
        tag(x, yy, z, yaw, t)
    boxes_of(-12, y, -63, (0, 0, 0, 10, 1.6), (.2, 1.8, .1, 30, 1.3), (-2.4, 0, .1, 85, 1.5))
    boxes_of(30.4, y, -42.8, (0, 0, 0, 100, 1.7), (.1, 1.92, 0, 80, 1.4), (-2.6, 0, .2, 20, 1.4), (-2.4, 1.58, .1, 45, 1.2))
    # the paper on the long wall stops in the middle: ladder, rolls, a bucket
    along("x", -41, -1, -25, 3.6, y + .9, TOP, .04, [178, 190, 192], "Plaster", var="Hs_T_Wallpaper")
    for i, h in enumerate((9, 6.2)):
        along("x", -41, -1, 3.6 + i * 2.2, 5.8 + i * 2.2, TOP - h, TOP, .04, [178, 190, 192], "Plaster", var="Hs_T_Wallpaper")
    bit(6.9, TOP - 6.9, -41.5, 2.1, 1.5, .04, [150, 154, 150], "Plaster", rx=40)  # the last strip hangs down
    for a in (-.75, .75):
        bar((25.2 + a, y, -43.4), (25.2 + a, y + 10, -41.3), .2, WOOD2, "Wood")
    for i in range(8):
        k = (i + .7) / 8.4
        bar((24.5, y + 10 * k, -43.4 + 2.1 * k), (25.9, y + 10 * k, -43.4 + 2.1 * k), .14, WOOD2, "Wood")
    for i, (x, z) in enumerate(((6.6, -42), (7.3, -42.2), (6.8, -42.6))):
        bar((x, y + .2, z), (x + 1.9, y + .2, z + .25), .4, [186, 190, 184], "Plaster", q=2)
    for x in (-20, -10, 0, 10, 20, 30):
        window(x, -65, 0, shut=1 if x == 30 else 0)
        if x in (-20, 0, 20):
            put("CurtainSheer", x, UP, -65, 0, (.62, 1, 1), solid=False)
    window(30.5, -41, 180)
    for x, z, w, d, r in ((-8, -56, 4, 5, 20), (18, -47, 5, 4, -14)):
        bit(x, y + .015, z, w, .03, d, [196, 194, 182], "Fabric", ry=r)  # painter's sheets on the floor


def study():
    y = UP
    put("VargoDesk", 62, y, -51, -90)
    put("VargoChair", 66.2, y, -51, -90)
    put("VargoHat", 66.2, y + 5.14, -51, -90, solid=False, name="VargoHat")
    put("VargoPhone", 61.4, y + 2.86, -48.4, -90, solid=False, hide=["ScreenFriday"], name="VargoPhone")
    put("DeskLamp", 63.6, y + 2.84, -54.4, -120, solid=False, dark=True)
    put("It_Walkie", 63.4, y + 2.84, -48, 30, solid=False)
    put("BooksStack", 62.6, y + 2.84, -55.2, 10, .8, solid=False)
    put("RugSarape", 60, y, -51, 90, (1.35, 1, 1.5), solid=False)
    put("CowHide", 51, y + .03, -52.6, 15, solid=False)
    put("Fireplace", 51, y, -65, 0, (.92, .92, .92), hide=["Embers"])
    for x, a in ((48.9, "TrophyBrass"), (51, "MantelClock"), (53.2, "HorseFigure")):
        put(a, x, y + 5.72, -62.1, 0, solid=False)
    put("SofaLeather", 47.5, y, -46, 90)
    put("CoffeeTable", 51.4, y, -46, 90, (.8, 1, .9))
    put("WaterTray", 51.4, y + 1.83, -45.4, 60, .85, solid=False)
    put("ArmchairRich", 39, y, -62.6, 40)
    put("FloorLamp", 41.8, y, -63.4, 0, dark=True)
    put("CabinetRich", 38, y, -45, 90)
    put("TrophyBig", 38, y + 6.77, -45.8, 90, solid=False)
    put("BooksRow", 38, y + 6.77, -43.8, 90, solid=False)
    put("Pedestal", 41, y, -37, 0)
    put("HorseHead", 41, y + 1.87, -37, 150, solid=False)
    put("ArmchairWood", 69, y, -38.6, -45)
    put("SideTable", 57.5, y, -41, 0)
    put("PlantSmall", 57.2, y + 2.79, -41.3, 0, solid=False)
    put("It_Mug", 58.2, y + 2.79, -40.6, 80, solid=False)
    put("HallChair", 60, y, -62.4, 0, 1.03, solid=True)
    # he sits before the salt works: how it was before the house
    put("PictureSalt", 72, y + 7.4, -50.5, -90, solid=False)
    put("MarbleConsole", 71, y, -50.5, -90)
    put("BooksRow", 71.1, y + 3.04, -52, -90, solid=False)
    put("LedgerFriday", 71, y + 3.04, -49, -70, solid=False)
    put("BookShelf", 57.6, y, -64.3, 0)
    put("PictureRanch", 42, y + 6.6, -65, 0, .9, solid=False)
    put("PictureHarbour", 62.4, y + 7.4, -65, 0, solid=False)
    pale("z", 36, 1, -60.6, y + 6.6, 3, 4)
    put("SampleFrameA", 36, y + 6.2, -39, 90, solid=False)
    for x, z, yaw in ((36, -47.6, 90), (36, -58.4, 90), (72, -54.6, -90), (72, -46.4, -90)):
        put("WallCandles", x, y + 6.2, z, yaw, solid=False, dark=True)
    for z in (-58, -43):
        window(72, z, -90)
        put("CurtainTallOpen", 72, y, z, -90, (.66, 1, 1), solid=False)
    for x in (44, 64):
        window(x, -35, 180)
        put("CurtainTallOpen", x, y, -35, 180, (.66, 1, 1), solid=False)
    # closet: files, a cot, two hooks
    put("Cot", 62, y, -69.4, 0, solid=False)
    boxes_of(71.4, y, -71.6, (0, 0, 0, 8, 1.4), (0, 1.58, 0, 33, 1.2))
    # balcony
    for x in (44, 54, 64):
        put("VillaBalcony", x, y - .06, -34, 0, solid=False, f="Houses")
        row("Balustrade", "x", x - 5, x + 5, -21.5, y, 0, solid=False)
    for x in (38.5, 69.5):
        put("Balustrade", x, y, -27.6, 90, (1.14, 1, 1), solid=False)
        put("BalustradePost", x, y, -21.5, 0, solid=False)
    for x in (49, 59):
        put("BalustradePost", x, y, -21.5, 0, (.8, .84, .8), solid=False)
    for x in (40, 50, 58, 68):
        put("VillaColumn", x, 0, -23, 0, solid=False, f="Houses", tint=(206, 190, 164))
    for x in (39, 49, 59, 69):
        put("VillaCorbel", x, y - 1.1, -34, 0, solid=False)
    put("BougainvilleaSmall", 45.5, y + 3.4, -21.1, 0, solid=False)
    put("BougainvilleaSmall", 66.8, y + 3.4, -21.1, 0, (.8, .9, 1), solid=False)
    put("PlasticChair", 41, y, -31.8, 50, solid=False)
    put("Sq_PlanterRound", 67.6, y, -23.6, 0, .55, solid=False)


def lamps():
    """bodies of the lamps: they hang inside Lights.Lamp_<id>, Graphics makes their glass dark"""
    lamp = {l["id"]: l for l in L["lamps"]}

    def at(id, x, y, z, **o):
        lamp[id]["pos"] = [x, y, z]
        lamp[id].update(o)

    def body(id, name, x, y, z, yaw=0, s=1, **o):
        put(name, x, y, z, yaw, s, lamp=id, solid=o.pop("solid", False), **o)
        lamp[id]["finished"] = True
    k = 13 / 20.9
    body("Road1", "StreetLamp", 34 + 7.6 * k, 0, 27, -90, k)
    k = 15 / 20.9
    body("Road2", "StreetLamp", -14, 0, 91 - 7.6 * k, 0, k)
    at("Gate1", 10.45, 9, 59)
    body("Gate1", "WallLantern", 10.45, 8.5, 60.55, 180)
    at("Porch1", 4, 10.6, 3.4)
    body("Porch1", "WallLantern", -3.6, 7.6, 1.05, 0)
    body("Porch1", "WallLantern", 11.6, 7.6, 1.05, 0)
    at("Back1", -40.6, 8.6, 2.85, aim=[-.35, -1, .3])
    body("Back1", "BarnLamp", -40.6, 8.6, 2.85)
    at("Kit1", -48, 10.1, -12)
    body("Kit1", "CeilingLamp", -48, 10.95, -12, 0, 1.15, neon=["Bowl"])
    at("Kit2", -33, 10.1, -12)
    body("Kit2", "CeilingLamp", -33, 10.95, -12, 0, 1.15, neon=["Bowl"])
    at("Boot1", -31.5, 8.7, -36)
    body("Boot1", "CageBulb", -31.5, 10.95, -36)
    at("Down1", -57.5, 8.7, -28)
    body("Down1", "CageBulb", -57.5, 11, -28)
    at("Cell1", -25, -2.86, -36.5)
    body("Cell1", "TubeLampCeil", -25, -2.86, -36.5)
    at("Cell2", -31, -2.86, -25)
    body("Cell2", "TubeLampCeil", -31, -2.86, -25, 90)
    at("Cell3", -9, -3.2, -37)
    body("Cell3", "CageBulb", -9, -1, -37)
    at("Hall1", 9, 12.6, -17)
    body("Hall1", "ChandelierWheel", 9, 18, -17, 20, 1.15)
    bar((9, 18, -17), (9, TOP, -17), .12, BLACK, "Metal")
    at("Hall2", -20, 17.2, -9.6)
    body("Hall2", "LanternHall", -20, 19.8, -9.6, 0, 1.1)
    bar((-20, 19.8, -9.6), (-20, TOP, -9.6), .1, BLACK, "Metal")
    at("Hall3", 22.8, 5.2, -37.4)
    body("Hall3", "FloorLamp", 22.8, 0, -37.4, solid=True)
    for i, z in enumerate((-13, -36, -58), 1):
        body(f"Up{i}", "LanternHall", -32, TOP - .1, z)
    for i, z in enumerate((-10, -30, -52, -64), 1):
        at(f"Room{i}", -51, 23, z)
        body(f"Room{i}", "CeilingLamp", -51, TOP - .05, z, neon=["Bowl"])
    at("Card1", -52.6, UP + 5, -28.9)
    body("Card1", "DeskLamp", -53.3, UP + 2.88, -28, 200, 1.05)
    at("Study1", 54, 19.6, -50)
    body("Study1", "ChandelierWheel", 54, TOP - .8, -50, 0, .9)
    for i, (x, z) in enumerate(((-15.5, -56), (3, -47.6), (16.5, -58.8), (29, -47)), 1):
        a = 0 if i in (1, 3) else 180
        put("BatteryLamp", x, UP, z, a, hide=["GlassOn", "GlassOff"], id=f"L{i}")
        for g, kind in (("GlassOn", "show"), ("GlassOff", "hide")):
            mov(f"LampGlass{i}{'On' if kind == 'show' else 'Off'}", "BatteryLamp", [g], x, UP, z, a, kind, f"lamp{i}")
        lamp[f"L{i}"].update(pos=[x, UP + 6.4, z + (.9 if a == 0 else -.9)], finished=True, shadow=1 if i in (1, 2) else 2)
    lamp["ExitLamp"]["pos"] = [-14, DEEP + 8.2, -37]


# ===================================================================== what moves, as finished models
def mov(n, name, meshes, x, y, z, yaw, kind, flag, hinge=None, solid=None, **a):
    """meshes of a model that stands on x y z; hinge in its own space = the pivot"""
    model(name)
    L["moving"].append(dict(n=n, attr=dict(Kind=kind, Flag=flag, **a), pivot=[x, y, z], parts=[], fin=dict(m=name, only=meshes, at=[x, y, z], yaw=yaw, hinge=hinge or [0, 0, 0], solid=solid)))


def movers():
    leaf = {}
    for m in L["moving"]:
        if m["attr"].get("Kind") == "door":
            leaf[m["n"]] = m
    single = dict(KitchenDoor="DoorHacienda", CellarDoor="DoorWood", CellarExit="DoorSteel", KitchenBolt="DoorWood", ServiceDoor="DoorWhite", ClosetDoor="DoorWood")
    for n, base in single.items():
        m = leaf[n]
        size, (hx, hy, hz) = m["parts"][0]["size"], m["pivot"]
        cx, cz = m["parts"][0]["at"][0] - hx, m["parts"][0]["at"][2] - hz
        a = (1 if cx > 0 else -1, 0) if abs(cx) > abs(cz) else (0, 1 if cz > 0 else -1)
        sg = 1 if m["attr"]["Angle"] > 0 else -1
        nx, nz = a[1] * sg, -a[0] * sg  # where the leaf goes: up x a
        yaw = {(0, 1): 0, (1, 0): 90, (0, -1): 180, (-1, 0): -90}[(nx, nz)]
        name = base + ("R" if sg > 0 else "")
        at = [hx + nx * .5, hy, hz + nz * .5]
        put(name, *at, yaw, solid=False, only=["Frame"], f="Houses")
        s = -1 if sg > 0 else 1
        m["parts"], m["model"] = [], None
        m["pivot"] = at
        m["fin"] = dict(m=name, only=["Leaf", "Handle"], at=at, yaw=yaw, hinge=[0, 0, 0], solid=[s * 2.1, 3.7, -.12, 4.1, 7.3, .3])
        m["attr"]["Angle"] = 100 * sg
    for base, l, r, cx, cz, yaw, y in (("DoorDouble", "FrontDoorR", "FrontDoorL", 4, 0, 180, 0), ("DoorDouble", "LongDoorR", "LongDoorL", -25, -53, 90, UP), ("DoorDouble", "StudyDoorR", "StudyDoorL", 36, -53, 90, UP), ("DoorBalcony", "BalconyDoorL", "BalconyDoorR", 54, -34, 0, UP)):
        put(base, cx, y, cz, yaw, solid=False, only=["Frame"], f="Houses")
        for n, h, s in ((l, -3.8, 1), (r, 3.8, -1)):
            m = leaf[n]
            c = "L" if s == 1 else "R"
            m["parts"], m["model"] = [], None
            m["fin"] = dict(m=base, only=["Leaf" + c, "Handle" + c] + (["Glass" + c] if base == "DoorBalcony" else []), at=[cx, y, cz], yaw=yaw, hinge=[h, 0, 0], solid=[h + s * 1.9, 4.88, -.13, 3.78, 9.76, .3])
            q = math.radians(yaw)
            m["pivot"] = [round(cx + h * math.cos(q), 3), y, round(cz - h * math.sin(q), 3)]
            m["attr"]["Angle"] = -102 * s
    drop = {"GardenGateL", "GardenGateR", "GateChain", "leverL", "leverR", "Window"}
    L["moving"] = [m for m in L["moving"] if m["n"] not in drop and m["attr"].get("Kind") != "dark"]
    g = (4, 0, 62)
    mov("GardenGateL", "GardenGate", ["LeafL"], *g, 0, "swing", "gateCut", [-4.92, 0, 0], [-2.46, 4.7, 0, 4.86, 9, .3], Angle=96, Sound="gate_creak")
    mov("GardenGateR", "GardenGate", ["LeafR"], *g, 0, "swing", "gateCut", [4.92, 0, 0], [2.46, 4.7, 0, 4.86, 9, .3], Angle=-92, Sound="gate_creak")
    mov("GateChain", "GardenGate", ["Chain", "Lock"], *g, 0, "drop", "gateCut", [0, 3.7, 0], Fall=3.6, Gone=True, Thin=True, Sound="chain_fall")
    mov("GateChainCut", "GateChainCut", ["Chain", "Lock"], 4.3, .02, 63.2, 40, "show", "gateCut", Delay=.35, Thin=True)
    b = (-25, DEEP, -42)
    for n, x in (("leverL", -1.25), ("leverR", 1.25)):
        mov(n, "Switchboard", ["Lever" + n[-1].upper()], *b, 0, "lever", n, [x, 4.35, .88], Tilt=[142, 0, 0], Seconds=.35, Sound="lever_heavy")
        mov("Needle" + n[-1], "Switchboard", ["Needle" + n[-1].upper()], *b, 0, "lever", "dark_house", [-1.55 if x < 0 else 1.55, 7.3, .82], Tilt=[0, 0, 160], Seconds=.9)
    mov("SwitchLampOn", "Switchboard", ["LampOn"], *b, 0, "hide", "dark_house")
    mov("SwitchLampOff", "Switchboard", ["LampOff"], *b, 0, "show", "dark_house")
    # the balcony door: heavy curtain before, wet linen in the wind after it banged open
    mov("CurtainShut", "CurtainTallClosed", ["Rod", "WingL", "WingR"], 54, UP, -35, 180, "hide", "balconyOpen", Thin=True)
    mov("CurtainStorm", "CurtainBlownA", ["Rod", "WingL", "WingR"], 54, UP, -35, 180, "show", "balconyOpen", Thin=True)
    # Marco's card: on top when the box is read
    mov("Photo6", "It_Photo6", list(model("It_Photo6")["m"]), -51.6, UP + 2.93, -32.6, 100, "item", "photo6", Id="photo6", Thin=True)


def surfaces():
    """MaterialVariants of this map: name, base, studs, picture. Same names as in models/house"""
    d = json.loads((CH1 / "models/house/models.json").read_text())["surfaces"]
    return [[n, v["base"], v["studs"]] for n, v in d.items()] + [["M6G_Grass", "Grass", 24], ["M6G_Forest", "Ground", 15], ["M6G_Gravel", "Pebble", 13], ["M6G_Mud", "Mud", 14], ["M6G_Rock", "Rock", 17]]


def sounds():
    """places that sound: attribute Noise of a mark-like part (City finds them)"""
    S = []

    def s(n, x, y, z, **a):
        S.append(dict(n=n, at=[x, y, z], attr=dict(Noise=n, **a)))
    s("spot_roof", 14.5, HILL + 8.6, 168, Rain=True)
    s("spot_gutter", -51.2, 1, 1.6, Rain=True)
    s("spot_gutter", 19, 1, 1.6, Rain=True)
    s("spot_drain", 4, DITCH, 84, Rain=True)
    s("spot_trickle", 4, DITCH, 112, Rain=True)
    s("spot_fountain", 4, 2, 30)
    s("spot_chain", 4, 4, 62.4, Flag="!gateCut")
    s("spot_canvas", 20.4, 4, 29.6, Rain=True)
    s("spot_fridge", -46.6, 3, -22.6, Lamp="Kit1")
    s("drip", -59, 3.4, -11.5, Every=4)
    s("spot_mains", -25, DEEP + 5, -41, Lamp="Cell1", Loud=1.2)
    s("spot_tube", -31, -3, -25, Lamp="Cell2")
    s("drip", -34, DEEP + 1, -31, Every=6)
    s("wood_creak", -47, 7, -43.5, Every=17)
    s("wood_creak", -32, UP, -50, Every=21)
    s("shutter_knock", -46, UP + 5, 0, Every=13)
    s("shutter_knock", 30, UP + 5, -65, Every=9)
    s("spot_gutter", 54, UP, -21.4, Rain=True)
    s("spot_canvas", 44, UP + 5, -35, Rain=True, Loud=.5)
    s("spot_metal", -50, ROOF + 6, -34, Rain=True)
    return S


JOBS = {}  # joined models: name > { m = model, groups = { body: meshes }, turn }. join.py makes them
APART = {"RosaVan", "SafeBig", "BatteryLamp", "It_RifleCase", "CardBox", "CardsLoose", "VargoPhone", "GrandfatherClock"}


def join():
    """what stands still here and wears one picture becomes one mesh (join.py). Until its file is there the pieces stay"""
    groups = {}
    for p in PUT:
        look = USED[p["m"]]["m"]
        ms = [k for k in look if k not in p.get("hide", []) and ("only" not in p or k in p["only"])]
        if p["m"] in APART or p["m"] not in LIB or p.get("neon") or any(look[k].get("mat") == "Neon" for k in ms):
            continue
        g = {}
        for k in sorted(ms):
            g.setdefault(json.dumps(look[k], sort_keys=True), []).append(k)
        key = json.dumps([p["m"], sorted(ms), p.get("turn", {})], sort_keys=True)
        groups.setdefault(key, [p["m"], g, p.get("turn", {}), len(ms), []])[4].append(p)
    for key, (m, g, turn, n, list_) in sorted(groups.items()):
        if (n - len(g)) * len(list_) < 3:
            continue
        name = f"M6J_{m}_{hashlib.md5(key.encode()).hexdigest()[:4]}"
        bodies = {("Glass" if json.loads(k).get("mat") == "Glass" else "Body") + (str(i) if i else ""): (v, json.loads(k)) for i, (k, v) in enumerate(sorted(g.items()))}
        JOBS[name] = dict(m=m, groups={b: v for b, (v, _) in bodies.items()}, turn=turn)
        if name not in TABLE:
            continue
        USED[name] = {**USED[m], "m": {b: look for b, (_, look) in bodies.items()}, "hinge": {}}
        for p in list_:
            p["name"] = p.get("name") or m
            p["m"] = name
            for k in ("turn", "hide", "only"):
                p.pop(k, None)


# grey things of layout.py that are gone or whose body stays invisible
GONE = {"HedgeLadder", "ClippingsHeap", "WaterBasin", "GateMain", "GardenShed", "HallColumn"}
HIDDEN_BOX = {"GatePillar", "Balustrade", "OverlookRail", "HallColumn", "MarbleLanding", "MarbleUnder", "NewelPost", "RailMarbleLow", "BalconyRailS", "BalconyRailW", "BalconyRailE", "BalconyColumn", "BalconyBeam", "KitchenRoof", "CorridorRug", "ServantsTopX", "DitchLiningX"}
HIDDEN_WALLS = {"GardenS", "GardenW", "GardenE", "PatioWall", "PatioEast"}


def run(plan):
    global L
    L = plan
    for f in (hill, front, garden, trims, ceilings, kitchen, cellar, hall, upstairs, longroom, study, lamps, movers):
        f()
    for p in L["props"]:
        p["done"] = True
    for b in L["boxes"]:
        if b["n"] in HIDDEN_BOX or b["n"] in HIDDEN_WALLS or b["n"].startswith("ParapetS") or b["n"] in ("ParapetE2",) or b["look"] == "glass":
            b["see"] = False
    L["boxes"][:] = [b for b in L["boxes"] if not b.get("grey") and b["n"] != "SheepFence"] + [b for b in L["boxes"] if b["n"] == "SheepFence"]
    L["steps"][:] = [s for s in L["steps"] if s["n"] not in ("Marble", "Servants")]
    join()
    thin()
    for name in [n for n in USED if n not in {p["m"] for p in PUT} | {m["fin"]["m"] for m in L["moving"] if m.get("fin")}]:
        del USED[name]
    for m in USED.values():
        m.pop("hinge", None)
    L["put"], L["bits"], L["models"], L["mat"], L["hulls"], L["sounds"] = PUT, BITS, USED, surfaces(), HULLS, sounds()
