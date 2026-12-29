"""plan.py: draws plan.png (the map from above), writes the tables of README.md, walks from the first place to every mark. Called by make.py"""
import math, re
from collections import deque
from pathlib import Path
import data as D

HERE = Path(__file__).resolve().parent


# ---------------------------------------------------------------- the solid boxes of the map, as the build step makes them
def catalog():
    import json
    return json.loads((HERE.parents[1] / "build/data/catalog.json").read_text())


def _turn(at, yaw, b):  # box of a thing (middle, size) -> box of the map, for yaws of 90 degrees and the outline of the others
    a = math.radians(yaw)
    c, s = math.cos(a), math.sin(a)
    x, y, z, sx, sy, sz = b[:6]
    w, d = abs(sx * c) + abs(sz * s), abs(sx * s) + abs(sz * c)
    mx, mz = at[0] + x * c + z * s, at[2] - x * s + z * c
    return (mx - w / 2, mx + w / 2, at[1] + y - sy / 2, at[1] + y + sy / 2, mz - d / 2, mz + d / 2)


def boxes(visit, flags=()):
    """[(name, box, kind)] solid in this visit. kind: wall ground thing edge"""
    import make
    cat, (_, solid, _) = catalog(), make.looks()
    on = set(make.visits()[visit]) | set(flags)
    out = [(g[0], g[2], "ground") for g in D.GROUND]
    out += [(h[0], h[1], "house") for h in D.HOUSES]
    out += [(w[0], w[2], "wall") for w in [*D.SHOP, *D.SHOPOWN, *D.WALLS]]
    out += [(e[0], e[1], "edge") for e in D.EDGE]
    out += [(e[0], e[1], "edge") for e in D.EDGEFLAG if e[2]["Flag"] not in on]
    for m, i, at, yaw in D.THINGS:
        for b in cat[m].get("solid") or []:
            out.append((i, _turn(at, yaw if not isinstance(yaw, tuple) else 180, [*b["at"], *b["size"]]), "thing"))
    for t in D.THING:
        a = t.get("attr", {})
        kind, flag = a.get("Kind"), a.get("Flag")
        if t.get("v") and "v" + t["v"] not in on:
            continue
        there = {"show": flag in on, "hide": flag not in on, "door": flag not in on, "slide": True, "shutter": flag not in on, "car": flag in on, None: a.get("On") != "solid" or flag in on}.get(kind, True)
        if not there:
            continue
        if t.get("box"):
            out.append((t["name"], t["box"], "thing"))
            continue
        at, yaw = t.get("at", (0, 0, 0)), t.get("yaw", 0)
        if kind == "slide" and flag in on:
            if a.get("To"):
                continue  # its body is a box of its own
            if a.get("Move"):
                at = tuple(at[i] + a["Move"][i] for i in range(3))
        list_ = t["solid"] if "solid" in t else [[*b["at"], *b["size"]] for b in cat[t["model"]].get("solid") or []] if t.get("model") in cat else solid.get(t.get("model"), [])
        k = t.get("scale", 1)
        if t.get("hinge") and t["hinge"]["flag"] in on:
            list_ = [b for b in list_ if not b[7]]  # the leaf is out of the way, the frame stays
        for b in list_:
            out.append((t["name"], _turn(at, yaw, [v * k for v in b[:6]]), "thing"))
        if t.get("made") == "slats":
            out.append((t["name"], (at[0] - 6.55, at[0] + 6.55, 0, 8.6, at[2] - 0.15, at[2] + 0.15), "thing"))
        for r in t.get("ramp", []):  # as steps of 0.5
            n = 8
            for i in range(n):
                f0, f1 = i / n, (i + 1) / n
                x0, x1 = r[1] + (r[0] - r[1]) * f0, r[1] + (r[0] - r[1]) * f1
                out.append(("Ramp", (at[0] + min(x0, x1), at[0] + max(x0, x1), at[1], at[1] + r[2] + (r[3] - r[2]) * f1, at[2] + r[4], at[2] + r[5]), "thing"))
        for r in t.get("rail", []):
            out.append(("Rail", _turn(at, 0, r), "edge"))
    return out


# ---------------------------------------------------------------- walk: a body 2 wide and 5 high on a grid of half studs
STEP = 0.5


def reach(visit, start, flags=()):
    solid = [b for _, b, _ in boxes(visit, flags)]
    cell = {}
    for b in solid:
        for i in range(math.floor(b[0] / 8), math.floor(b[1] / 8) + 1):
            for k in range(math.floor(b[4] / 8), math.floor(b[5] / 8) + 1):
                cell.setdefault((i, k), []).append(b)
    R = 1.0

    def tops(x, z):  # floors under a body that stands here, with 5 studs of room over them
        near = [b for i in {math.floor((x - R) / 8), math.floor((x + R) / 8)} for k in {math.floor((z - R) / 8), math.floor((z + R) / 8)} for b in cell.get((i, k), [])]
        hit = []
        for b in near:
            dx, dz = max(b[0] - x, 0, x - b[1]), max(b[4] - z, 0, z - b[5])
            if dx * dx + dz * dz < (R - 0.02) ** 2:
                hit.append(b)
        under = {round(b[3], 2) for b in hit if b[0] <= x <= b[1] and b[4] <= z <= b[5] or b[3] < 5}
        return [y for y in under if y > -1.5 and not any(b[2] < y + 4.95 and b[3] > y + 1.3 for b in hit) and any(abs(b[3] - y) < 0.01 for b in hit)]

    memo = {}

    def floors(i, k):
        if (i, k) not in memo:
            memo[i, k] = tops(i * STEP, k * STEP)
        return memo[i, k]
    s = (round(start[0] / STEP), round(start[2] / STEP), start[1])
    seen, todo = {(s[0], s[1]): {s[2]}}, deque([s])
    while todo:
        i, k, y = todo.popleft()
        for di, dk in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            for t in floors(i + di, k + dk):
                if abs(t - y) <= 1.05 and t not in seen.setdefault((i + di, k + dk), set()):
                    seen[i + di, k + dk].add(t)
                    todo.append((i + di, k + dk, t))
    return seen


SITS = {"DinerWindow", "WindowOver", "VanSeat", "VanSeatYou", "VanBackSeat"}  # nobody walks there: they are put on their seat


def walk():
    """every mark must be reached: the shop with all doors open, in the visits with their own things"""
    bad = 0
    for visit, flags, only in (("H1", {"shutter", "backdoor", "cartIn", "van"}, None), ("H4", {"shutter", "backdoor", "cartIn", "vanBack", "ladder", "stoolGiven", "herThings"}, None), ("H5", {"shutter", "backdoor", "cartIn", "cross", "salDoor", "salClosed", "ladder", "stoolGiven", "van"}, None), ("H6", {"shutter", "backdoor", "cartIn", "ladder", "stoolGiven", "salDoor", "cross"}, None)):
        seen = reach(visit, D.M["CART"][0], flags)
        lost = []
        for n, (at, _, a) in D.M.items():
            if n in SITS:
                continue
            i, k = round(at[0] / STEP), round(at[2] / STEP)
            r = 2 if not a.get("Seat") else 5  # one stands within a stud of a mark, a seat is reached when one can stand beside it
            ok = any(abs(y - at[1]) < 0.75 for di in range(-r, r + 1) for dk in range(-r, r + 1) for y in seen.get((i + di, k + dk), ()))
            if not ok:
                lost.append(n)
        cells = sum(len(v) for v in seen.values())
        off = [(i * STEP, k * STEP) for (i, k) in seen if not (-42 < i * STEP < 46 and -100 < k * STEP < 20)]
        print("walk %s: %d places of %d reached, %d studs2, %s%s" % (visit, len(D.M) - len(SITS) - len(lost), len(D.M) - len(SITS), cells * STEP * STEP, "NOT: " + ", ".join(lost) if lost else "all", "  OUT OF THE MAP at %s" % off[:3] if off else ""))
        bad += len(lost) + len(off)
    return bad


# ---------------------------------------------------------------- can he take, hang, push every thing when the story wants it? (rules of src/shared/Use.lua: near enough to his eyes, nothing in between)
INSIDE = "shutter cartIn"
WHEN = [  # starts at, visit, flags, uses that must work then
    ("CART", "H1", "shutter", "cart phone"),
    ("CART", "H1", INSIDE, "order news calendar gun_USP gun_KNIFE lamp backdoor cot photo1 phone"),
    ("CART", "H1", INSIDE + " backdoor", "cans backdoor"),
    ("EVENING", "H1", "cartIn", "phoneCot tool tape shutter"),
    ("BROOM", "H2", INSIDE + " van case", "van tool tape case"),
    ("SALT", "H2", "cartIn", "shutter"),
    ("SALT", "H2", INSIDE + " case", "lamp canTake canDoor pictures tito cot photo2 gun_UZI gun_R870"),
    ("BROOM", "H2", "cartIn", "slat shutter"),
    ("FRAME", "H3", INSIDE + " frameThere", "frame nail3 notebook phone clock tool tape photo3 gun_AKM gun_AWM"),
    ("STOOL", "H4", INSIDE + " herThings", "cap newsElena"),
    ("DOORS", "H4", INSIDE + " vanBack ladder wrenchThere", "greaseL greaseR"),
    ("FRONT", "H4", INSIDE + " herThings", "front tool tape stool gun_USPSD gun_M4A1 gun_DEAGLE"),
    ("NAMES", "H5", INSIDE + " herThings stoolGiven ladder", "pay_shoe pay_laundry pay_sal drawer"),
    ("VISE", "H5", INSIDE + " herThings stoolGiven ladder herPhone", "vise photo4pin photo4"),
    ("COUNTER", "H5", "cartIn cross ladder salClosed", "salDoor"),
    ("COUNTER", "H5", "cartIn cross ladder salClosed salDoor", "envelope bag"),
    ("BAG", "H5", "cartIn cross ladder", "shutter"),
    ("BAG", "H5", INSIDE + " cross ladder stoolGiven herThings", "bagDown food tool tape"),
    ("NUT", "H6", INSIDE + " cross ladder wrenchThere van stoolGiven", "wrench nut bolt"),
    ("SAY", "H6", INSIDE + " ladder stoolGiven herThings", "shutterDown seat light"),
    ("AFTER", "H6", INSIDE + " stoolGiven ladder", "nail4 nail5 nail6 wrenchWall write gun_DEAGLEGOLD photo5 photo6"),
]


def uses():
    bad, done, seen = [], set(), {}
    for start, visit, flags, names in WHEN:
        fl = frozenset(flags.split())
        key = (start, visit, fl)
        cells = seen.setdefault(key, reach(visit, D.M[start][0], fl))
        solid = [b for _, b, k in boxes(visit, fl) if k != "edge"]
        for n in names.split():
            done.add(n)
            (x, y, z), w = D.USES[n]
            far = w.get("Reach", 6) - 0.3
            best = None
            for (i, k), ys in cells.items():
                for f in ys:
                    e = (i * STEP, f + 4.5, k * STEP)
                    d = math.dist(e, (x, y, z))
                    if d > far or best and d >= best[0] or d < 1.6:
                        continue
                    if not any(_cut(e, (x, y, z), b, d) for b in solid):
                        best = (d, e)
            if not best:
                bad.append("%s from %s in %s" % (n, start, visit))
    miss = [n for n in D.USES if n not in done]
    print("uses: %d checked, %s%s" % (len(done), "all can be done" if not bad else "NOT: " + ", ".join(bad), "  never asked: " + " ".join(miss) if miss else ""))
    return len(bad)


def _cut(a, b, box, far):
    """does the box stand between the eye a and the thing b, more than 1.1 studs before it?"""
    t0, t1 = 0.0, 1.0
    for i, (lo, hi) in enumerate(((box[0], box[1]), (box[2], box[3]), (box[4], box[5]))):
        d = b[i] - a[i]
        if abs(d) < 1e-9:
            if not lo <= a[i] <= hi:
                return False
            continue
        u, v = (lo - a[i]) / d, (hi - a[i]) / d
        t0, t1 = max(t0, min(u, v)), min(t1, max(u, v))
    return t0 < t1 and t0 * far <= far - 1.1


# ---------------------------------------------------------------- picture
def plan():
    from PIL import Image, ImageDraw, ImageFont
    font = lambda n: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", n)
    flags = {"cartIn", "van", "ladder", "backdoor"}
    allb = boxes("H4", flags)

    def draw(x0, x1, z0, z1, k, size, names, title):
        W, H = int((x1 - x0) * k), int((z1 - z0) * k)
        im = Image.new("RGB", (W, H + 26), (24, 25, 27))
        d = ImageDraw.Draw(im)
        P = lambda x, z: ((x - x0) * k, 26 + (z - z0) * k)  # a true view from above: +x right, +z down
        R = lambda b, **o: d.rectangle([P(b[0], b[4]), P(b[1], b[5])], **o)
        col = {"Road": (44, 46, 50), "WalkNear": (74, 76, 80), "WalkFar": (74, 76, 80), "Alley1": (50, 52, 56), "ShopFloor": (104, 96, 88), "DinerFloor": (112, 116, 104), "Lane": (82, 80, 76)}
        for n, b, kind in allb:
            if kind == "ground" and n in col:
                R(b, fill=col[n])
        for n, b, kind in allb:
            if kind == "house" and b[2] < 5:
                R(b, fill=(38, 38, 42), outline=(58, 58, 62))
        for n, b, kind in sorted(allb, key=lambda t: t[1][3]):
            if kind == "wall" and b[2] < 4 and b[3] > 1:
                R(b, fill=(168, 160, 148))
            elif kind == "thing" and b[3] > 0.5:
                R(b, fill=(120, 92, 66) if b[3] < 3.4 else (92, 72, 56), outline=(30, 28, 26))
            elif kind == "edge":
                R(b, fill=(216, 69, 42))
        f1, f2 = font(size), font(size + 2)
        for n, l in D.AREAS.items():
            for b in l:
                R(b, outline=(96, 170, 190))
        for n, l in D.AREAS.items():
            if n in names:
                b = l[0]
                x, y = P((b[0] + b[1]) / 2, (b[4] + b[5]) / 2)
                d.text((x, y), n, font=f2, fill=(150, 214, 230), anchor="mm")
        for n, (p, a) in D.PATHS.items():
            d.line([P(q[0], q[2]) for q in p], fill=(200, 180, 90), width=2)
        for n, (at, look, a) in D.M.items():
            x, y = P(at[0], at[2])
            if not (0 <= x <= W and 26 <= y <= H + 26):
                continue
            ang = math.atan2(look[1] - at[2], look[0] - at[0])
            c = (244, 200, 80) if n.isupper() else (120, 220, 130) if n in ("SalCounter", "SalUnder", "SalBlinds", "SalCurb", "SalCurb2", "SalDoorIn", "DinerWindow", "WindowOver", "RosaSill", "Curb", "CurbStep", "FridayFrom", "StoolMarco", "RadioYou") or n.startswith(("Elena", "Van")) else (240, 240, 240)
            d.line([(x, y), (x + math.cos(ang) * size * 1.1, y + math.sin(ang) * size * 1.1)], fill=c, width=2)
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=c)
            if k > 12:
                d.text((x + 5, y + 3), n, font=f1, fill=c)
        for n, (at, w) in D.USES.items():
            x, y = P(at[0], at[2])
            if 0 <= x <= W and 26 <= y <= H + 26:
                d.rectangle([x - 2, y - 2, x + 2, y + 2], outline=(232, 90, 60))
        d.text((8, 5), title, font=font(11 if k < 12 else 14), fill=(230, 228, 222))
        return im
    a = draw(-58, 58, -102, 24, 7, 9, ("STREET", "DINER", "LANE", "SHOP"), "Map_Hideout from above. Right = +x, down = +z. Top: the lane, the shop. Bottom: Sal. Yellow = starts, white = you, green = the others, red = edges, squares = uses")
    b = draw(8.5, 31.5, -88.5, -58, 30, 11, (), "the shop (H4, wreck, bench, cot)")
    W = a.width + b.width + 10
    im = Image.new("RGB", (W, max(a.height, b.height)), (12, 12, 13))
    im.paste(a, (0, 0))
    im.paste(b, (a.width + 10, 0))
    im = im.convert("P", palette=Image.ADAPTIVE, colors=64)
    im.save(HERE / "plan.png", optimize=True)
    print("plan.png", im.size, (HERE / "plan.png").stat().st_size // 1024, "kB")


# ---------------------------------------------------------------- tables
def readme():
    f = HERE / "README.md"
    if not f.exists():
        return
    import make
    t = f.read_text()
    num = lambda v: ("%g" % round(v, 1))
    shop = lambda p: "%s, %s" % (num(p[0] - D.OX), num(p[2] - D.OZ)) if 9 < p[0] < 31 and -88 < p[2] < -48 else ""
    tab = {}
    rows = ["|Area|Box in the map: x · z|", "|---|---|"]
    for n, l in D.AREAS.items():
        rows.append("|`%s`|%s|" % (n, " and ".join("%s to %s · %s to %s" % tuple(num(v) for v in (b[0], b[1], b[4], b[5])) for b in l)))
    tab["areas"] = rows
    rows = ["|Mark|x, y, z in the map|in the shop x, z|looks at|", "|---|---|---|---|"]
    for n, (at, look, a) in D.M.items():
        rows.append("|`%s`%s|%s|%s|%s|" % (n, " (seat %g high)" % a["Height"] if a.get("Height") else " (seat)" if a.get("Seat") else "", ", ".join(num(v) for v in at), shop(at), ", ".join(num(v) for v in look)))
    tab["marks"] = rows
    rows = ["|Use|Word|where|more|", "|---|---|---|---|"]
    for n, (at, w) in D.USES.items():
        rest = " · ".join("%s %s" % (k, v) for k, v in w.items() if k not in ("Verb", "Label", "Hold"))
        rows.append("|`%s`|%s%s%s|%s|%s|" % (n, w["Verb"], " " + w["Label"] if w.get("Label") else "", " (hold %g s)" % w["Hold"] if w.get("Hold") else "", ", ".join(num(v) for v in at), rest))
    tab["uses"] = rows
    flags = {}
    for e in D.THING:
        a = e.get("attr", {})
        if a.get("Flag"):
            flags.setdefault(a["Flag"].lstrip("-!"), []).append("%s (%s)" % (e["name"], a.get("Kind") or a.get("On") or "sound"))
        for k in e.get("split", {}):
            if k != "never":
                flags.setdefault(k, []).append(e["name"] + " (show)")
    for l in D.LAMPS:
        if l[11]:
            flags.setdefault(l[11], []).append("lamp " + l[0])
    for e in D.EDGEFLAG:
        flags.setdefault(e[2]["Flag"], []).append("edge " + e[0] + " (goes away)")
    rows = ["|Flag|what it does|", "|---|---|"] + ["|`%s`|%s|" % (k, ", ".join(v)) for k, v in sorted(flags.items()) if not re.fullmatch(r"v\d+", k)]
    tab["flags"] = rows
    vis = make.visits()
    rows = ["|Visit|flags to set at the start|things that are only there then|", "|---|---|---|"]
    for v, l in vis.items():
        rows.append("|%s|%s|%s|" % (v, " ".join("`%s`" % x for x in l), ", ".join(e["name"] for e in D.THING if e.get("v") and v[1] in e["v"])))
    tab["visits"] = rows
    tab["looks"] = ["|Look|at|reach|cone|", "|---|---|---|---|"] + ["|`%s`|%s|%d|%d|" % (n, ", ".join(num(v) for v in at), r, c) for n, (at, r, c) in D.LOOKS.items()]
    tab["cams"] = ["|Cam|eye|looks at|", "|---|---|---|"] + ["|`%s`|%s|%s|" % (n, ", ".join(num(v) for v in a), ", ".join(num(v) for v in b)) for n, (a, b) in D.CAMS.items()]
    for k, r in tab.items():
        t = re.sub(r"(<!-- %s -->\n).*?(<!-- end -->)" % k, lambda m: m[1] + "\n".join(r) + "\n" + m[2], t, flags=re.S)
    f.write_text(t)
    print("README.md", len(t) // 1024, "kB")
