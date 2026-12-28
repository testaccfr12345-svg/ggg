"""Everything of Map_M4b that is seen: every piece of the street is ONE model with one mesh per picture set (about 15 instead of 60 parts), put together from the finished town, market, street and roof kits
(models/square), fronts and things of mission 1 and own steel. Numbers of the way, lamps and bullet walls: layout.json. Run:
  python3 arena/ch1/tools/seat.py --mb 900 -- /tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python arena/ch1/maps/Map_M4b/make_meshes.py [Market Rail Salt BendA BendB Head Span VanIn Ring Tower Things]
writes assets/files/M4b_<name>.fbx and puts them into the table of assets.
In a piece: begins at 0, runs along -z, x to the right (seen in driving direction). You see all of it from behind: what matters looks along -z or to the road."""
import json, math, random, sys
from pathlib import Path
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from shapes import CH1, Heap, assets, brick, curve, frame, letters, meshes, move, pose, size, turn  # noqa: E402

L = json.loads((HERE / "layout.json").read_text())
S = L["section"]
WALK, FOOT = S["walk"], S["walkHeight"]
UP = {"W": "Tn_WallUp", "U": "Tn_WindowUp", "u": "Tn_WindowUpB", "B": "Tn_Balcony"}
LOW = {"W": "Tn_Wall", "w": "Tn_Window", "D": "Tn_Door", "S": "Tn_Shop", "A": "Tn_Arcade"}
PANES = {"U": (0.14, 1.56, 2.77, 7.63), "u": (0.14, 1.56, 2.77, 7.63), "B": (0.14, 1.76, 0.47, 7.63)}
WARM, COOL = (0, 1, 4, 5, 6), (2, 3, 7)


class Piece(Heap):
    def __init__(s, name):
        super().__init__()
        s.name, d = name, L["pieces"][name]
        s.long, s.turn, s.R = d["length"], d["turn"], random.Random(name)

    def at(s, u, x=0, y=0, yaw=0):
        return pose(s.long, s.turn, u) @ move(x, y, 0) @ turn(yaw)

    def spot(s, u, x):
        m = s.at(u, x)
        return m[0, 3], m[2, 3]

    # ---- the ground
    def street(s, land=True):
        line = curve(s.long, s.turn)
        r, k, w, y = S["road"], S["kerb"], WALK, FOOT

        def ribbon(group, line, a, b, tile):
            at = lambda p, o: (p[0] + math.cos(p[2]) * o[0], o[1], p[1] - math.sin(p[2]) * o[0])
            wide = math.hypot(b[0] - a[0], b[1] - a[1])
            for p, q in zip(line, line[1:]):
                u0, u1 = a[0] / tile, a[0] / tile + wide / tile
                s.quad(group, [at(p, a), at(p, b), at(q, b), at(q, a)], [(u0, -p[3] / tile), (u1, -p[3] / tile), (u1, -q[3] / tile), (u0, -q[3] / tile)])

        ribbon("Road", line, (-r, -0.12), (0, 0), 14)
        ribbon("Road", line, (0, 0), (r, -0.12), 14)
        for side in (-1, 1):
            put = lambda g, a, b, t: ribbon(g, line, *(((side * a[0], a[1]), (side * b[0], b[1])) if side > 0 else ((side * b[0], b[1]), (side * a[0], a[1]))), t)
            rails = [(r, -0.12), (r, y - 0.06), (r + 0.06, y), (k, y), (w + 3.5, y + 0.06)]
            for a, b in zip(rails, rails[1:]):
                put("Walk", a, b, 6)
            if land:
                put("Land", (w + 3, -0.3), (S["land"], -0.3), 14)
            put("Paint", (r - 1.6, -0.065), (r - 1.2, -0.065), 6)
        fine = [(0, -i * 1.5, 0, i * 1.5) for i in range(round(s.long / 1.5) + 1)] if not s.turn else curve(s.long, s.turn, 1.5)
        for i in range(0, len(fine) - 4, 8):
            ribbon("Paint", fine[i + 2:i + 7], (-0.22, 0.04), (0.22, 0.04), 6)

    def wear(s, n=9):
        """oil, cracks, drains, lost paper on the road and at the kerb: it runs past under your feet"""
        R = s.R
        for i in range(n):
            u = (i + R.random()) * s.long / n
            kind = R.choice(("oil0", "oil1", "crack0", "crack1", "crack2", "soft", "grime1"))
            w, h = {"o": (R.uniform(4, 8), R.uniform(4, 7)), "c": (R.uniform(12, 18), 2.2), "s": (R.uniform(8, 14), 4), "g": (6, 6)}[kind[0]]
            s.region(kind, s.at(u, R.uniform(-11, 11), 0.02, R.uniform(60, 120) if kind[0] == "c" else R.uniform(0, 360)), w, h, 0.02, flat=True)
        for i in range(2):
            u = (i + 0.3 + 0.4 * R.random()) * s.long / 2
            s.put("Manhole", s.at(u, R.choice((-7, 6.4)), -0.12, R.uniform(0, 90)))
        for i in range(5):
            u, side = R.uniform(4, s.long - 4), R.choice((-1, 1))
            s.region(R.choice(("water", "closed", "piano", "room", "boxing1")), s.at(u, side * R.uniform(12.5, 21), 0.6 if False else 0, R.uniform(0, 360)) @ move(0, 0.56, 0), 0.8, 1.1, 0.0, flat=True) if R.random() < .5 else None

    # ---- houses
    def house(s, side, u0, u1, low, ups=("UuU",), wall="A", lit=0.3, back=0.0, y0=None, top="Tn_Parapet", deep=15, x=None, roof=()):
        """one house between u0 and u1. low = its ground floor, a letter for every 10 studs, ups = the floors above. Letters are read as you walk along the front with the road at your back turned: from left to right"""
        R = s.R
        y0 = FOOT if y0 is None else y0
        a, b = s.spot(u0, side * ((x or WALK) + back)), s.spot(u1, side * ((x or WALK) + back))
        if side > 0:
            a, b = b, a
        if s.turn and x is None:  # the middle of a straight front on a round street: nobody's nose may stand on the pavement
            mid, c = s.spot((u0 + u1) / 2, side * WALK), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
            f = frame(a, b, 0)
            out = (mid[0] - c[0]) * f[0, 2] + (mid[1] - c[1]) * f[2, 2]
            if out < 0:
                a, b = ((p[0] + f[0, 2] * out, p[1] + f[2, 2] * out) for p in (a, b))
        n, wide = len(low), math.dist(a, b)
        m = frame(a, b, y0)
        k = wide / (10 * n)
        off = (R.random(), R.random())
        floors = [low, *ups]

        def bay(name, i, y, sx=1):
            q = m @ move((i + 0.5) * 10 * k, y, 0) @ size(k * sx, 1, 1)
            for g, p, nn, uv in brick(name):
                if g == "Wall":  # one picture over the whole front, or the same hole in the plaster stands in every bay
                    h = p[:, :, 1] + y
                    uv = np.stack([(p[:, :, 0] * sx + i * 10 + p[:, :, 2]) / 13 + off[0], -h / 13 + off[1]], 2)
                    g = "Wall" + wall
                s.tri(g, p, nn, uv, q)

        for f, codes in enumerate(floors):
            y = f * 10
            for i, c in enumerate((codes * n)[:n]):
                bay((UP if f else LOW)[c], i, y)
                if c in PANES and f and R.random() < lit:
                    s.window(m @ move((i + 0.5) * 10 * k, y, 0) @ size(k), PANES[c])
                if f and c in "Uu" and R.random() < 0.45:
                    s.region(R.choice(("leak0", "leak1", "leak2")), m @ move((i + 0.5) * 10 * k + R.uniform(-1, 1), y + 0.6, 0), 2.6, 4.6, 0.02)
        high = 10 * len(floors)
        if top:
            for i in range(n):
                bay(top if R.random() < 0.8 or top != "Tn_Parapet" else "Tn_ParapetBroken", i, high)
        if len(floors) > 1 and R.random() < 0.6:
            for i in range(n):
                bay("Tn_Cornice", i, 10 - 0.6)
        full = high + (2.6 if top else 0)
        for x_, sx in ((0, -1), (wide, 1)):  # its two sides
            q = [(x_, 0, -deep), (x_, 0, 0), (x_, full, 0), (x_, full, -deep)]
            q = q if sx < 0 else [q[1], q[0], q[3], q[2]]
            s.quad("Back", q, [(p[2] / 10 * sx + off[0], -p[1] / 10) for p in q], m)
        s.quad("Back", [(0, high, 0), (wide, high, 0), (wide, high, -deep), (0, high, -deep)], [(0, 0), (wide / 10, 0), (wide / 10, deep / 10), (0, deep / 10)], m)
        s.region("foot", m @ move(wide / 2, 0.65, 0), wide, 1.7, 0.05)  # dirt where wall and pavement meet
        s.region("foot", m @ move(wide / 2, 0.05, 1.3) @ turn(180), wide, 2.8, 0.03, flat=True)
        for name, i, z in roof:
            s.put(name, m @ move(i * 10 * k, high, z) @ turn(R.choice((0, 90, 180)) + R.uniform(-8, 8)))
        return m, wide, high

    def window(s, m, pane):
        """somebody is still awake: both panes show halves of one room"""
        x0, x1, y0, y1 = pane
        c = s.R.choice(WARM if s.R.random() < 0.72 else COOL)
        u, v = (c % 4) / 4, (c // 4) / 2
        e = 0.004
        for a, b, p, q in ((-x1, -x0, u + e, u + 0.125), (x0, x1, u + 0.125, u + 0.25 - e)):
            s.quad("Lit", [(a, y0, -0.555), (b, y0, -0.555), (b, y1, -0.555), (a, y1, -0.555)], [(p, v + 0.49), (q, v + 0.49), (q, v + e), (p, v + e)], m)

    def gable(s, side, u, w, high, wall="Back"):
        """a wall that closes a gap between two houses"""
        a, b = s.spot(u - w / 2, side * (WALK + 9)), s.spot(u + w / 2, side * (WALK + 9))
        m = frame(*((b, a) if side > 0 else (a, b)), 0)
        s.quad(wall, [(0, 0, 0), (w, 0, 0), (w, high, 0), (0, high, 0)], [(0, 0), (w / 10, 0), (w / 10, -high / 10), (0, -high / 10)], m)

    # ---- things
    def lamps(s):
        for l in L["pieces"][s.name]["lamps"]:
            if l.get("post"):
                side = 1 if l["x"] > 0 else -1
                s.put("StreetLamp", s.at(l["u"], side * 18.4, FOOT, -90 * side))
                s.shade(l["u"], side * 18.4, 3)

    def shade(s, u, x, w, d=None, y=FOOT, yaw=0):
        s.region("blob", s.at(u, x, y + 0.05, yaw), w, d or w, 0.02, flat=True)

    def thing(s, name, u, x, yaw=0, y=FOOT, shade=None, k=1):
        s.put(name, s.at(u, x, y, yaw) @ size(k, k, k))
        if shade:
            s.region("blob", s.at(u, x, y + 0.06, yaw), shade[0], shade[1], 0.02, flat=True)

    def wires(s, us, y=(22, 27)):
        """the net of cables over a poor street: they never hang alone"""
        R = s.R
        for u in us:
            for _ in range(R.choice((2, 3))):
                a, b = s.spot(u + R.uniform(-5, 5), -WALK), s.spot(u + R.uniform(-12, 12), WALK)
                h = R.uniform(*y)
                s.sag((a[0], h, a[1]), (b[0], h + R.uniform(-3, 2), b[1]), R.uniform(0.8, 2.4), 0.06)

    def along(s, side, u0, u1, y, step=22):
        """cables from house to house along the fronts"""
        n = max(1, round((u1 - u0) / step))
        for i in range(n):
            a, b = s.spot(u0 + (u1 - u0) * i / n, side * (WALK - 0.3)), s.spot(u0 + (u1 - u0) * (i + 1) / n, side * (WALK - 0.3))
            for d in (0, 0.5):
                s.sag((a[0], y + d, a[1]), (b[0], y + d, b[1]), 0.5 + d, 0.05, 5)

    def sidestreet(s, u, side, walls="AB", lit=0.35):
        """an open side street 20 wide, seen a hundred studs deep: a hunter can shoot out of it"""
        q = s.at(u, side * WALK, 0, -90 * side)  # -z runs into the side street
        s.box("Road", q, -8.5, 8.5, -0.3, 0.1, -96, 8.5, 14, "yxXzZ")
        for x in (-1, 1):
            s.box("Walk", q, min(x * 8.5, x * 11), max(x * 8.5, x * 11), -0.3, FOOT, -96, 0, 6, "yzZ")
            for i, (low, up) in enumerate((("DwS", "UBu"), ("SwD", "uUU"))):
                w = [(x * 10.1, -2 - i * 32), (x * 10.1, -32 - i * 32)]
                a, b = [(q @ np.array([p[0], 0, p[1], 1]))[[0, 2]] for p in w]
                # a small own piece in the street's own directions
                s.row(tuple(b) if x > 0 else tuple(a), tuple(a) if x > 0 else tuple(b), low, up, walls[(i + (x > 0)) % len(walls)], lit)
        s.quad("Back", [(-14, 0, -94), (14, 0, -94), (14, 21, -94), (-14, 21, -94)], [(0, 0), (2.8, 0), (2.8, -2.1), (0, -2.1)], q)
        s.put("BarnLamp", q @ move(0, 14.5, -92.2))
        s.put("TrashBag", q @ move(9.6, FOOT, -14)); s.put("TrashBag", q @ move(9.9, FOOT, -16.2) @ turn(70))

    def row(s, a, b, low, up, wall, lit):
        """house on two free points"""
        n, wide = len(low), math.dist(a, b)
        m = frame(a, b, FOOT)
        k = wide / (10 * n)
        for f, codes in enumerate((low, up)):
            for i, c in enumerate(codes):
                q = m @ move((i + 0.5) * 10 * k, f * 10, 0) @ size(k)
                s.put((UP if f else LOW)[c], q, {"Wall": "Wall" + wall})
                if f and s.R.random() < lit:
                    s.window(q, PANES[c])
        for i in range(n):
            s.put("Tn_Parapet", m @ move((i + 0.5) * 10 * k, 20, 0) @ size(k), {"Wall": "Wall" + wall})

    def poster(s, m, names, y=4.6):
        x = 0
        for n in names:
            w = {"boxing1": 2.1, "boxing2": 2.1, "train": 2.1, "cat": 1.4, "room": 1.4, "piano": 1.4, "water": 2, "closed": 1.7, "volt": 1.1, "dump": 1.8}[n]
            h = {"b": 3, "t": 3, "c": 1.9, "r": 1.9, "p": 1.9, "w": 2.6, "v": 1.1, "d": 1.2}[n[0]] if n != "closed" else 1.25
            s.region(n, m @ move(x + w / 2, y + s.R.uniform(-0.3, 0.3), 0), w, h, 0.05, tilt=s.R.uniform(-4, 4))
            x += w + 0.25


def saltlines(s, u0, u1, xs, wide=0.5):
    """what the trucks lose: thin white traces along the lane"""
    for x in xs:
        u = u0
        while u < u1:
            l = s.R.uniform(9, 22)
            s.quad("Dust", [(p[0], 0.05 - abs(q) * 0.0075, p[1]) for p, q in ((s.spot(u, x - wide), x), (s.spot(u, x + wide), x), (s.spot(min(u + l, u1), x + wide), x), (s.spot(min(u + l, u1), x - wide), x))], [(0.1, 0), (0.9, 0), (0.9, 1), (0.1, 1)])
            u += l * s.R.uniform(0.8, 1.5)


# ===== MARKET: the square of this noon at night. Its flags hang wet, its stalls are tied up, its yellow awning is folded =====
def market():
    s = Piece("Market")
    s.street(); s.wear(10); s.lamps()
    s.house(-1, 0, 40, "SDwS", ["UuUu"], "A", roof=[("Rf_WaterTank", 1.1, -5)])
    m, w, h = s.house(-1, 40, 80, "AAAA", ["BUUB", "uUUu"], "C", 0.35, back=2, roof=[("Rf_DishSmall", 3.2, -2)])
    arcade(s, m, 40)
    m, _, _ = s.house(-1, 80, 112, "wDS", ["UBU"], "B")
    s.poster(m @ move(1.4, 0, 0.05), ["boxing1", "boxing2", "train"])
    m, w, h = s.house(-1, 112, 152, "SSDS", ["uBBu"], "A", 0.4, roof=[("Rf_Antenna", 3, -5)])
    awning(s, m, 2, 28)
    s.house(-1, 152, 180, "wDw", ["uuU"], "C")
    m, w, h = s.house(1, 0, 41, "SwDS", ["uUBu"], "B", 0.4, roof=[("Rf_DishSmall", 1, -2)])
    s.region("laundry", m @ move(35, 9.0, 0.45), 7.4, 1.05, 0.1)
    s.house(1, 41, 82, "DSSw", ["Uuuu"], "A")
    s.sidestreet(92, 1, "CA")
    s.house(1, 102, 142, "SDSS", ["BuuB"], "C", 0.35, roof=[("Rf_Antenna", 2, -6)])
    s.house(1, 142, 180, "wSDw", ["uUuu"], "B", roof=[("Rf_WaterTank", 1, -5)])
    for u, x, yaw in ((20, 21, -92), (33, 20.8, -86), (60, -20.6, 95), (74, 20.8, -93), (99, -20.8, 88), (128, 20.6, -85), (166, -20.7, 91)):
        s.thing("Sq_StallShut", u, x, yaw, shade=(11, 6.5))
    for u, x in ((26.5, 21.6), (67, -21.8), (106, -21.6), (134.5, 21.5)):
        s.thing("Sq_CratesEmpty", u, x, s.R.uniform(0, 180), shade=(4.4, 2.6))
    s.thing("Sq_Kiosk", 9, -20.2, 90, shade=(9, 9))
    s.thing("Sq_PlanterRound", 116, 20.4, 0, shade=(6, 6)); s.thing("Sq_TreeOrange", 152, 19.8, 40, shade=(3, 3)); s.thing("Sq_TreeOrange", 48, 19.8, 200, shade=(3, 3))
    for u, x in ((44, -22.6), (45.4, -22), (112, -22.9), (156, 22.8)):
        s.thing("TrashBag", u, x, s.R.uniform(0, 360), shade=(2.6, 2.6))
    s.thing("Dumpster", 176, 21.6, 90, shade=(8, 5))
    # flags of the last feast from side to side, and bulbs that nobody has switched on, only one row burns
    for i, (u, d) in enumerate(((52, 6), (84, -9), (118, 5), (147, -7), (171, 6))):
        a, b = s.spot(u - d, -WALK + 0.2), s.spot(u + d, WALK - 0.2)
        a, b = np.array((a[0], 17.6 + i % 2, a[1])), np.array((b[0], 17.2, b[1]))
        f = frame((a[0], a[2]), (b[0], b[2]), 0)
        for j in range(3):
            s.put("Sq_Flags16", move(*(a + (b - a) * (j + 0.5) / 3 - (0, 1.3 if j == 1 else 0.6, 0))) @ turn(math.degrees(math.atan2(f[0, 2], f[2, 2]))))
        s.sag(a, b, 1.9, 0.05)
    for u, on in ((62, True), (106, False), (160, True)):
        a, b = np.array((*s.spot(u, -WALK),)), np.array((*s.spot(u + 4, WALK),))
        bulbs(s, (a[0], 15.4, a[1]), (b[0], 15.4, b[1]), 2.0, 13, on)
    s.wires([12, 92, 132], (20, 24)); s.along(-1, 2, 178, 10.3); s.along(1, 104, 178, 10.2)
    # a worn crossing where they walk at noon
    for x in range(-13, 14, 4):
        s.region("dash", s.at(68, x + 0.6, 0.03, 90), 9, 2.2, 0.01, flat=True)
    s.region("oil0", s.at(118, -19, FOOT + 0.05, 20), 7, 6, 0.02, flat=True)
    s.write("M4b_Market")


def bulbs(s, a, b, drop, n, on=True, r=0.24):
    s.sag(a, b, drop, 0.04, 12)
    for i in range(1, n):
        t = i / n
        p = np.array(a) + (np.array(b) - a) * t - np.array([0, 4 * drop * t * (1 - t) + 0.35, 0])
        if s.R.random() < 0.12:
            continue
        g = "Bulb" if on and s.R.random() < 0.85 else "Dark"
        c = [p + (0, r, 0), p - (0, r, 0)] + [p + (r * math.cos(w), 0, r * math.sin(w)) for w in np.arange(5) * 2 * math.pi / 5]
        for k in range(5):
            i0, i1 = 2 + k, 2 + (k + 1) % 5
            for q in ((c[0], c[i1], c[i0]), (c[1], c[i0], c[i1])):
                q = np.array(q)
                nn = (q - p) / r
                s.tri(g, q[None], nn[None], np.zeros((1, 3, 2)))


def arcade(s, m, long):
    """the arches of the square: dark behind, with one lamp that somebody forgot"""
    s.quad("Back", [(0, 0, -8), (long, 0, -8), (long, 10, -8), (0, 10, -8)], [(0, 0), (long / 10, 0), (long / 10, -1), (0, -1)], m)
    s.quad("Walk", [(0, 0.02, 2), (long, 0.02, 2), (long, 0.02, -8), (0, 0.02, -8)], [(0, 0), (long / 6, 0), (long / 6, 1.6), (0, 1.6)], m)
    s.quad("Back", [(0, 9.9, -8), (long, 9.9, -8), (long, 9.9, 0), (0, 9.9, 0)], [(0, 0), (long / 10, 0), (long / 10, .8), (0, .8)], m)
    s.put("Sq_CafeTable", m @ move(15, 0, -4))
    s.put("Tn_Shop", m @ move(5, 0, -7.9), {"Wall": "WallC"}); s.put("Tn_Shop", m @ move(26, 0, -7.9), {"Wall": "WallC"})
    s.put("CageBulb", m @ move(20, 9.4, -4))


def awning(s, m, x0, x1):
    """the yellow awning of the shoe shop, rolled up for the night: the one thing here he knows"""
    n = 10
    ring = [(math.cos(w) * 0.62, math.sin(w) * 0.62) for w in np.arange(n) * 2 * math.pi / n]
    z, y = 1.3, 9.75
    steps = round((x1 - x0) / 1.3)
    for i in range(steps):
        a, b = x0 + (x1 - x0) * i / steps, x0 + (x1 - x0) * (i + 1) / steps
        g = "Yellow" if i % 2 else "Cream"
        fat = lambda q: 1 + 0.13 * math.sin(q * 1.7) + 0.05 * math.sin(q * 5)
        for k in range(n):
            p, q = ring[k], ring[(k + 1) % n]
            s.quad(g, [(a, y + p[0] * fat(a), z + p[1] * fat(a)), (b, y + p[0] * fat(b), z + p[1] * fat(b)), (b, y + q[0] * fat(b), z + q[1] * fat(b)), (a, y + q[0] * fat(a), z + q[1] * fat(a))][::-1], [(b / 4, k / 6), (b / 4, k / 6 + .16), (a / 4, k / 6 + .16), (a / 4, k / 6)][::-1], m)
        # the edge that hangs out of the roll, in points
        s.quad(g, [(a, y - 0.5, z + 0.55), (b, y - 0.5, z + 0.55), (b - 0.12, y - 1.55 - 0.18 * math.sin(i * 2.1), z + 0.5), (a + 0.12, y - 1.5 - 0.18 * math.sin(i * 2.1), z + 0.5)][::-1][::-1], [(0, 0), (.3, 0), (.3, .3), (0, .3)], m)
    for x in (x0 + 0.6, (x0 + x1) / 2, x1 - 0.6):
        s.beam("Steel", (x, 10.2, 0), (x, 9.8, 1.4), 0.14, m=m)
        s.beam("Steel", (x, 6.8, 0.1), (x, 9.6, 1.3), 0.12, m=m)
    for x in (x0 + 4, x1 - 7, x1 - 3):  # tied with a rope
        s.tube("Wire", [(x, y + math.cos(w) * .74, z + math.sin(w) * .74) for w in np.linspace(0, 2 * math.pi, 9)], 0.05, 3, m)
    s.region("shoe", m @ move((x0 + x1) / 2, 11.6, 0.0), 13, 1.8, 0.12)


# ===== RAIL: the freight line over the road, brick of mission 1 beside it =====
def rail():
    s = Piece("Rail")
    s.street(); s.wear(10); s.lamps()
    brickhouse(s, -1, 0, 51, "M_a2"); brickhouse(s, 1, 0, 51, "W_a2")
    s.house(-1, 51, 71, "SD", ["uU"], "B"); s.house(1, 51, 71, "wS", ["Uu"], "A")
    s.house(-1, 109, 139, "DSw", ["UuB"], "A", 0.4, roof=[("Rf_WaterTank", 1, -5)])
    s.house(-1, 139, 180, "SwDS", ["uUUu"], "C", roof=[("Rf_DishSmall", 2, -2)])
    s.house(1, 109, 132, "Sw", ["uB"], "B", 0.5)
    s.sidestreet(142, 1, "AB")
    s.house(1, 152, 180, "DwS", ["UuU"], "C")
    # abutments of block stone, a girder of riveted plates on each side, sleepers between, then the train
    for x in (-1, 1):
        a, b = sorted((x * 17.4, x * 25))
        s.box("Stone", s.at(90), a, b, 0, 15.2, -17, 17, 10, "yY")
        s.box("Conc", s.at(90), *sorted((x * 17.0, x * 25.4)), 14.1, 15.2, -17.5, 17.5, 10, "Y")
        s.box("Conc", s.at(90), *sorted((x * 17.0, x * 18)), 0.4, 1.6, -17.3, 17.3, 10, "y")
        s.box("Land", s.at(90), *sorted((x * 25, x * 99)), -0.3, 14.6, -15, 15, 14, "y")
        for u in (77, 84.3, 91.6, 99, 104.5):
            s.region(s.R.choice(("leak0", "leak1", "leak2", "leak3")), s.at(u, x * 17.4, 9.4, -90 * x), 4.2, 9, 0.04)
        s.region("dump", s.at(82, x * 17.4, 6, -90 * x), 4, 2.6, 0.06)
        s.region("rubble", s.at(97, x * 18.2, 0.55, 30), 5, 5, 0.03, flat=True)
        for u in (78, 90, 102):
            q = s.at(u, x * 17.35, 11.6, -90 * x)
            s.box("Dark", q, -2.3, 2.3, -0.35, 0.35, 0, 0.18, 3, "z")
            s.box("Tube", q, -2.05, 2.05, -0.12, 0.12, 0.2, 0.42, 3, "z")
            for k in np.linspace(-2, 2, 6):
                s.beam("Dark", (k, -0.35, 0.2), (k, 0.35, 0.55), 0.05, m=q)
        for u, y in ((90, 10.2), (90, 13)):
            s.tube("Steel", [s.at(u - 17, x * 17.25)[:3, 3] + (0, y, 0), s.at(u + 17, x * 17.25)[:3, 3] + (0, y, 0)], 0.16, 5)
    for z in (-17, 17):
        q = s.at(90) @ move(0, 0, z)
        s.box("Steel", q, -75, 75, 15.2, 19.6, -0.2, 0.2, 6)
        for y in (15.2, 19.6):
            s.box("Steel", q, -75, 75, y - 0.15, y + 0.15, -0.75, 0.75, 6)
        for x in range(-27, 28, 3):
            s.box("Steel", q, x - 0.1, x + 0.1, 15.3, 19.5, -0.55, 0.55, 6, "yY")
        s.region("clearance", q @ turn(0 if z > 0 else 180) @ move(-6, 17.4, 0.6), 15, 1.8, 0.1)
        for x in (-16, 1, 11, 20):
            s.region(s.R.choice(("grime0", "grime1", "grime2", "rubble")), q @ turn(0 if z > 0 else 180) @ move(x, 17.4, 0.21), 5, 4, 0.03)
    for i in range(-5, 6):  # under it: cross girders, black with soot
        s.box("Steel", s.at(90), -17.4, 17.4, 13.7, 15.2, i * 3.2 - 0.25, i * 3.2 + 0.25, 6, "Y")
    s.box("Back", s.at(90), -75, 75, 15.0, 15.4, -16.8, 16.8, 10, "xX")
    for i, x in enumerate((-58, -16, 26)):
        wagon(s, s.at(90) @ move(x, 16.6, 0), i)
    for u, x in ((74, -21.5), (107.5, 21.6), (109, 21)):
        s.thing("TrashBag", u, x, s.R.uniform(0, 360), shade=(2.6, 2.6))
    s.thing("Drum", 72.5, 21.8, 0, shade=(2.6, 2.6)); s.thing("RoadBarrier", 73, 18.9, 4, shade=(6, 2.6)); s.thing("CoveredCar", 34, 19.6, 180, y=0.45, shade=(9, 17)); s.thing("Dumpster", 60, -21.6, 90, shade=(8, 5))
    s.thing("CrateStack", 120, -22, 80, shade=(5, 4)); s.thing("Sq_BusStop", 166, -21, 90, shade=(12, 5))
    s.wires([26, 50, 128, 164]); s.along(-1, 2, 70, 21); s.along(1, 154, 178, 10.3)
    s.write("M4b_Rail")


def wagon(s, m, i):
    """freight cars that do not leave on a Sunday"""
    g = ("Rust", "Tin", "Rust")[i]
    s.box(g, m, -19.5, 19.5, 3.2, 12.6, -4.6, 4.6, 8)
    s.box("Steel", m, -20, 20, 2.4, 3.3, -4.2, 4.2, 6)
    for x in range(-19, 20, 3):
        for z in (-4.75, 4.75):
            s.box("Steel" if i % 2 else g, m, x - 0.14, x + 0.14, 3.2, 12.6, z - 0.14, z + 0.14, 5, "yY")
    s.box("Steel", m, -19.7, 19.7, 12.5, 12.9, -4.9, 4.9, 6, "y")
    for z in (-4.9, 4.9):
        s.box("Dark", m, -4, 4, 3.6, 12, z - 0.12, z + 0.12, 5)
    for x in (-14, -10.5, 10.5, 14):
        for z in (-2.6, 2.6):
            s.box("Dark", m, x - 1.3, x + 1.3, 0.1, 2.6, z - 0.3, z + 0.3, 5)


def brickhouse(s, side, u0, u1, name):
    """a finished front of mission 1 (its x runs over its width, foot at 0, looks to +z)"""
    parts = brick("House_" + name)
    allp = np.concatenate([p.reshape(-1, 3) for _, p, _, _ in parts])
    lo, hi = allp.min(0), allp.max(0)
    a, b = s.spot(u0, side * WALK), s.spot(u1, side * WALK)
    m = frame(*((b, a) if side > 0 else (a, b)), FOOT)
    wide = math.dist(a, b)
    flat = 0 if hi[0] - lo[0] > hi[2] - lo[2] else 2
    n = sum((nn * np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1)[:, None, None]).reshape(-1, 3).sum(0) for _, p, nn, _ in parts)
    look = math.degrees(math.atan2(n[0], n[2]))
    look = round(look / 90) * 90
    q = turn(-look)
    p2 = allp @ q[:3, :3].T
    lo, hi = p2.min(0), p2.max(0)
    wall = np.concatenate([p.reshape(-1, 3) for g, p, _, _ in parts if g.startswith(("HBrick", "HPlaster"))]) @ q[:3, :3].T
    z = np.percentile(wall[:, 2], 60)
    f = m @ size(wide / (hi[0] - lo[0]), 1, 1) @ move(-lo[0], -lo[1], -z) @ q
    s.put("House_" + name, f, skip=("HSoot",))
    high = hi[1] - lo[1]
    for x_, sx in ((0, -1), (wide, 1)):
        c = [(x_, 0, -15), (x_, 0, 0), (x_, high - 1, 0), (x_, high - 1, -15)]
        c = c if sx < 0 else [c[1], c[0], c[3], c[2]]
        s.quad("Back", c, [(v[2] / 10 * sx, -v[1] / 10) for v in c], m)
    s.region("foot", m @ move(wide / 2, 0.05, 1.6) @ turn(180), wide, 2.8, 0.03, flat=True)
    return m


# ===== SALT: white heaps behind a fence, the belt, one cold lamp =====
def heap(s, u, x, w, d, h, seed):
    rng = np.random.default_rng(seed)
    n, rows, rings = 18, 7, []
    m = s.at(u, x, 0.1)
    for j in range(rows + 1):
        t = j / rows
        wob = 1 + 0.09 * np.sin(np.arange(n) * 2.1 + seed) * t + rng.uniform(-0.05, 0.05, n) * t
        a = np.arange(n) * 2 * math.pi / n
        rings.append(np.stack([np.cos(a) * w / 2 * t ** 0.92 * wob, np.full(n, h * (1 - t) ** 1.1) + (rng.uniform(-0.25, 0.25, n) if 0 < j < rows else 0) - (0.5 if j == rows else 0), np.sin(a) * d / 2 * t ** 0.92 * wob], 1))
    P = []
    for j in range(rows):
        for i in range(n):
            k = (i + 1) % n
            q = [rings[j][i], rings[j][k], rings[j + 1][k], rings[j + 1][i]]
            if j:
                P.append((q[0], q[1], q[2]))
            P.append((q[0], q[2], q[3]))
    P = np.array(P)
    s.tri("Salt", P, meshes.crease_normals(P, 60), P[:, :, [0, 2]] / 9 + P[:, :, 1:2] * (0.05, 0.02), m)


def salt():
    s = Piece("Salt")
    s.street(); s.wear(8); s.lamps()
    s.sidestreet(24, -1, "BA")
    s.house(-1, 0, 14, "S", ["u"], "A"); s.house(-1, 34, 54, "wD", ["Uu"], "C", 0.5)
    m = brickhouse(s, 1, 0, 52, "M_a2")
    s.region("loading", m @ move(26, 11.2, 1.0), 14, 2, 0.1)
    s.house(1, 140, 180, "SDwS", ["uUUu"], "B", roof=[("Rf_WaterTank", 3, -5)])
    for side, a, b in ((-1, 54, 180), (1, 52, 140)):  # fence: posts, two rails, wire, a foot of concrete, barbed wire
        x, n = side * 24.7, round((b - a) / 10)
        for i in range(n + 1):
            s.beam("Steel", *[s.at(a + (b - a) * i / n, x)[:3, 3] + (0, y, 0) for y in (0.3, 9.6)], 0.28)
            if i < n:
                p, q = (np.array(s.at(a + (b - a) * j / n, x)[:3, 3]) for j in (i, i + 1))
                for y in (1.3, 8.7):
                    s.tube("Steel", [p + (0, y, 0), q + (0, y, 0)], 0.07, 4)
                for y in (9.2, 9.6):
                    s.sag(p + (0, y, 0), q + (0, y, 0), 0.12, 0.03, 3)
                k = 10 / 5
                for r in (0, 1):
                    c = [p + (0, 1.3, 0), q + (0, 1.3, 0), q + (0, 8.7, 0), p + (0, 8.7, 0)]
                    s.quad("Fence", c if r else [c[1], c[0], c[3], c[2]], [(0, 7.4 / 5), (k, 7.4 / 5), (k, 0), (0, 0)] if r else [(k, 7.4 / 5), (0, 7.4 / 5), (0, 0), (k, 0)])
        s.box("Conc", s.at((a + b) / 2, x), -0.35, 0.35, 0, 1.3, -(b - a) / 2, (b - a) / 2, 10, "y")
        s.region("dump", s.at(a + 25, x, 5, -90 * side), 3.4, 2.2, 0.1); s.region("volt", s.at(a + 65, x, 5, -90 * side), 1.8, 1.8, 0.1)
    heap(s, 78, -58, 50, 44, 19, 1); heap(s, 122, -50, 38, 34, 13, 5); heap(s, 160, -60, 48, 42, 17, 9); heap(s, 82, 48, 36, 34, 12, 3); heap(s, 116, 56, 46, 40, 16, 7)
    # it has run under the fence, and out with the wheels
    for u, side in ((70, -1), (98, -1), (128, 1), (150, -1), (74, 1)):
        s.quad("Dust", [s.at(u + a, side * x, 0.57)[:3, 3] for a, x in ((-6, 24.4), (6, 24.4), (5, 19), (-5, 19))][::side], [(0, 0), (1, 0), (1, 1), (0, 1)])
        s.thing("SaltSpill", u, side * 23.6, s.R.uniform(0, 360), k=1.3)
    saltlines(s, 40, 178, (-9.5, -5, 4.6, 9.2))
    # the belt: a lattice arm that throws it on the first heap
    a, b = np.array(s.at(84, -84)[:3, 3]) + (0, 3, 0), np.array(s.at(76, -52)[:3, 3]) + (0, 24, 0)
    d = (b - a) / 11
    for o in ((0, 0, -1.3), (0, 0, 1.3), (0, 2.2, -1.3), (0, 2.2, 1.3)):
        s.beam("Steel", a + o, b + o, 0.35)
    for i in range(11):
        for z in (-1.3, 1.3):
            s.beam("Steel", a + d * i + (0, 0 if i % 2 else 2.2, z), a + d * (i + 1) + (0, 2.2 if i % 2 else 0, z), 0.2, ends=False)
    s.beam("Dark", a + (0, 1.0, 0), b + (0, 1.0, 0), 2, 0.25)
    for t in (0.45, 0.8):
        p = a + (b - a) * t
        for z in (-1.4, 1.4):
            s.beam("Steel", p + (0, 0, z), (p[0] + z, 0, p[2] + z * 2), 0.4)
    for u, x, w, h, l in ((110, -96, 24, 21, 110), (96, 92, 22, 17, 80)):  # long tin sheds
        q = s.at(u, x)
        s.box("Tin", q, -w / 2, w / 2, 0, h, -l / 2, l / 2, 9, "yY")
        for r in (-1, 1):
            c = [(r * (w / 2 + 1), h - 0.4, -l / 2 - 1), (r * (w / 2 + 1), h - 0.4, l / 2 + 1), (0, h + 5, l / 2 + 1), (0, h + 5, -l / 2 - 1)]
            s.quad("Tin", c if r < 0 else c[::-1], [(0, 0), (l / 9, 0), (l / 9, 1.4), (0, 1.4)], q)
    s.put("FloodMast", s.at(96, -27.5, 0, 90)); s.put("ContClosed", s.at(104, 31, 0, 88)); s.put("ContClosed", s.at(103, 31.5, 8.6, 92))
    s.thing("RoadBarrier", 57, -19.5, 90, shade=(2.6, 6)); s.thing("RoadBarrier", 63, -19.9, 84, shade=(2.6, 6)); s.thing("CoveredCar", 130, 19.7, 178, y=0.45, shade=(9, 17)); s.thing("SaltPallet", 90, 21.8, 12, shade=(6, 5)); s.thing("SaltPallet", 95.4, 21.4, -8, shade=(6, 5))
    s.wires([8, 46, 158]); s.along(1, 142, 178, 10.3)
    s.write("M4b_Salt")


# ===== BEND A: on the outside of the turn the old cinema. It has been shut since a Friday =====
def cinema(s, u, x):
    q = s.at(u, x, 0, -90)  # looks to the road; its x runs against the way
    s.quad("Walk", [(-46, 0.46, 12), (46, 0.46, 12), (46, 0.46, -1), (-46, 0.46, -1)], [(0, 0), (15, 0), (15, 2), (0, 2)], q)
    wall = lambda x0, x1, y0, y1, z: s.quad("WallA", [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [(x0 / 13, -y0 / 13), (x1 / 13, -y0 / 13), (x1 / 13, -y1 / 13), (x0 / 13, -y1 / 13)], q)
    # stepped front like a stage curtain: the middle is highest
    for a, b, h, z in ((-39, -25, 26, 0), (-25, -13, 32, 1.2), (-13, 13, 40, 2.4), (13, 25, 32, 1.2), (25, 39, 26, 0)):
        s.box("WallA", q, a, b, 0.4, h, z - 14, z, 13, "yz")
        s.box("Conc", q, a - 0.3, b + 0.3, h, h + 0.9, z - 0.8, z + 0.5, 10)
        s.box("Conc", q, a, b, 0.4, 3.2, z, z + 0.25, 10, "yz")
    for k in range(-5, 6):  # ribs in the middle field
        s.box("Conc", q, k * 2.1 - 0.35, k * 2.1 + 0.35, 17, 38, 2.4, 3.3, 10, "yz")
    # marquee: a box over the doors, bulbs under it, white boards with the letters of the last show
    s.box("Rust", q, -21, 21, 11.2, 16.4, 0.5, 11, 6)
    s.box("Cream", q, -19.6, 19.6, 12.1, 15.6, 11, 11.12, 5, "z")
    for x_ in (-21, 21):
        s.box("Cream", q, x_ - 0.12 * (x_ < 0), x_ + 0.12 * (x_ > 0), 12.1, 15.6, 2.2, 10.2, 5)
    for y in (11.5, 16.1):
        s.box("Neon", q, -20.8, 20.8, y - 0.11, y + 0.11, 11.1, 11.32, 5) if y < 12 else None
    letters(s, "Dark", "LAST SHOW", q @ move(-17.6, 13.95, 11.12), 1.25, 0.1, gap=1.6, skip=(3,))
    letters(s, "Dark", "FRIDAY 23", q @ move(-17.6, 12.45, 11.12), 1.05, 0.1, gap=1.6)
    for i in range(12):
        for z in (4, 7.4):
            if s.R.random() < 0.8:
                s.box("Bulb" if s.R.random() < 0.3 else "Dark", q, i * 3.2 - 17.8, i * 3.2 - 17.4, 10.9, 11.25, z, z + 0.4, 3, "Y")
    # the blade: C I N E, the N has been dead for years
    s.box("Rust", q, -26.4, -25.2, 14, 37, 1.2, 7.4, 6)
    for i, c in enumerate("CINE"):
        for side in (0, 1):
            m = q @ move(-26.5 if side else -25.1, 31.6 - i * 5.2, 2.6 if side else 6.2) @ turn(-90 if side else 90)
            letters(s, "Dark" if c == "N" else "Neon", c, m, 4.0, 0.25)
    # doors with chains, old posters in their cases
    for i in range(5):
        x_ = (i - 2) * 6.4
        s.box("Dark", q, x_ - 2.7, x_ + 2.7, 0.5, 8.9, 2.45, 2.6, 5, "zy")
        for d in (-1.3, 1.3):
            s.quad("HGlassDark", [(x_ + d - 1.1, 2.6, 2.63), (x_ + d + 1.1, 2.6, 2.63), (x_ + d + 1.1, 8.3, 2.63), (x_ + d - 1.1, 8.3, 2.63)], [(0.26, 0.48), (0.49, 0.48), (0.49, 0.02), (0.26, 0.02)], q)
            s.box("Steel", q, x_ + d - 1.2, x_ + d + 1.2, 1, 1.9, 2.6, 2.66, 5, "z")
        s.sag((x_ - 0.7, 4.4, 2.8), (x_ + 0.7, 4.4, 2.8), 0.5, 0.06, 4, m=q)
    for x_, n in ((-31, "train"), (31, "boxing1"), (-36, "boxing2"), (36, "train")):
        s.box("Dark", q, x_ - 1.9, x_ + 1.9, 4, 9.3, 0, 0.3, 5, "z"); s.region(n, q @ move(x_, 6.6, 0.3), 3, 4.3, 0.03, tilt=s.R.uniform(-2, 2))
    s.region("closed", q @ move(6.4, 6, 2.7), 2.2, 1.6, 0.02, tilt=4)
    for x_ in range(-36, 38, 8):
        s.region(s.R.choice(("leak0", "leak1", "leak3")), q @ move(x_ + s.R.uniform(-2, 2), 19 + s.R.uniform(-2, 3), {True: 2.42, False: 1.23}[abs(x_) < 13] if abs(x_) < 25 else 0.03), 5, 11, 0.02)
    s.region("foot", q @ move(0, 0.5, 4) @ turn(180), 78, 5, 0.03, flat=True)


def benda():
    s = Piece("BendA")
    s.street(); s.wear(9); s.lamps()
    low, up = ("SDw", "DwS", "wSD", "SwS", "DSw"), ("uUB", "UuU", "BUu", "UUu", "uBU")
    for i in range(6):  # inside of the turn
        a = 28 * i
        s.house(-1, a, a + 28, low[i % 5][: 3 if i in (0, 5) else 2], [up[i % 5][: 3 if i in (0, 5) else 2]], "ACB"[i % 3], 0.3, roof=[("Rf_WaterTank", 1, -5)] if i % 2 else [("Rf_DishSmall", 0.6, -2)])
    s.house(1, 0, 34, "SDSw", ["UuBu"], "B", 0.35); s.house(1, 132, 168, "wDSS", ["uUUB"], "C", 0.35, roof=[("Rf_Antenna", 2, -5)])
    cinema(s, 84, 30)
    s.thing("Sq_Bench", 60, 20.4, -78, shade=(7, 3.4)); s.thing("Sq_TreeOrange", 52, 21, 10, shade=(3, 3)); s.thing("Sq_TreeOrange", 117, 21, 80, shade=(3, 3)); s.thing("TrashCan", 66, 21.5, 0, shade=(3, 3)); s.thing("CoveredCar", 148, 19.6, 176, y=0.45, shade=(9, 17))
    for u in (30, 74, 130):
        s.thing("TrashBag", u, -22.6, u * 9, shade=(2.6, 2.6))
    s.wires([14, 44, 150]); s.along(-1, 2, 166, 10.3, 14)
    for x in range(-13, 14, 4):
        s.region("dash", s.at(84, x + 0.6, 0.03, 90), 9, 2.2, 0.01, flat=True)
    s.write("M4b_BendA")


# ===== BEND B: the houses climb the hill =====
def bendb():
    s = Piece("BendB")
    R = s.R
    s.street(); s.wear(9); s.lamps()
    for i in range(6):
        a = 28 * i
        s.house(1, a, a + 28, ("DSw", "Sw", "wD", "DS", "Sw", "wSD")[i], [("UuB", "uU", "Bu", "UU", "uB", "uUu")[i]], "BAC"[i % 3], 0.35, roof=[("Rf_DishSmall", 0.6, -2)] if i % 2 else [("Rf_WaterTank", 1, -5)])
    s.house(-1, 0, 34, "SwDS", ["UuUB"], "A", 0.4); s.house(-1, 134, 168, "DSwS", ["uUBu"], "B", 0.4)
    # wall of block stone, stairs up through the middle, then three rows of small houses, each on the shoulders of the one below
    for i in range(10):
        a, b = s.spot(34 + i * 10, -WALK - 1), s.spot(44 + i * 10, -WALK - 1)
        m, w = frame(a, b, 0), math.dist(a, b)
        s.quad("Stone", [(0, 0, 0), (w, 0, 0), (w, 7, 0), (0, 7, 0)], [(i, 0), (i + w / 10, 0), (i + w / 10, -.7), (i, -.7)], m)
        s.box("Conc", m, -0.1, w + 0.1, 7, 7.6, -1, 0.3, 10)
        s.region(R.choice(("leak0", "leak1", "leak2")), m @ move(w * R.random(), 4.4, 0), 3, 4.4, 0.03)
    for row, (x, y, n) in enumerate(((-33, 7, 5), (-46, 17.5, 5), (-60, 29, 6), (-75, 41, 6))):
        wide = 128 / n
        for i in range(n):
            u0, u1 = 20 + i * wide, 20 + (i + 1) * wide - R.uniform(1.5, 5)
            two = R.random() < 0.4
            s.house(-1, u0, u1, R.choice(("wD", "Dw", "wW", "DW")), [R.choice(("uU", "Uu", "uW"))] if two else [], "ABC"[(i + row) % 3], 0.5, y0=y + R.uniform(-1.5, 1), x=-x + R.uniform(-1.5, 1.5), deep=13, top=R.choice(("Tn_ParapetLow", "Tn_Parapet", "Tn_ParapetLow")), roof=[(R.choice(("Rf_WaterTank", "Rf_DishSmall", "Rf_Antenna", "Rf_WaterTank")), 0.8, -5)] if R.random() < 0.7 else [])
            if not two:  # lower houses have a lit window too: drawn on the shutter they would lie, so it is the lamp over the door
                m = s.at((u0 + u1) / 2, x + 0.3, y + 8.4)
                s.box("Bulb", m, 0, 0.5, 0, 0.5, -0.25, 0.25, 3)
            if i and R.random() < 0.6:
                p, q = s.at(u0 - 3, x + 1, y + 9)[:3, 3], s.at(u0 + 9, x + 14, y - 1)[:3, 3]
                s.sag(p, q, 1.2, 0.05)
        # the ground each row stands on
        for i in range(8):
            a, b = 16 + i * 17, 16 + (i + 1) * 17
            s.quad("Stone", [(*s.spot(a, x + 1.5), y), (*s.spot(b, x + 1.5), y), (*s.spot(b, x + 1.5), y - 11), (*s.spot(a, x + 1.5), y - 11)] if False else [(p[0], h, p[1]) for p, h in ((s.spot(a, x + 1.5), y - 11), (s.spot(b, x + 1.5), y - 11), (s.spot(b, x + 1.5), y + .3), (s.spot(a, x + 1.5), y + .3))], [(i, 0), (i + 1.7, 0), (i + 1.7, -1.1), (i, -1.1)])
    for i in range(14):  # stairs
        s.box("Conc", s.at(84, -WALK - 1), -0.9 * i - 0.9, -0.9 * i, 0, 0.55 * (i + 1), -3, 3, 10, "yx")
    s.put("BarnLamp", s.at(84, -WALK - 0.4, 9.5, 90))
    s.thing("CoveredCar", 60, 19.6, 176, y=0.45, shade=(9, 17)); s.thing("Sq_BusStop", 112, 20.6, -88, shade=(12, 5)); s.thing("Dumpster", 128, -21.6, 88, shade=(8, 5)); s.thing("TrashBag", 122, -22, 30, shade=(2.6, 2.6)); s.thing("CrateStack", 40, 21.8, -80, shade=(5, 4))
    s.wires([30, 70, 110, 150]); s.along(1, 2, 166, 10.3, 14)
    s.write("M4b_BendB")


# ===== the bridge =====
def truss(s, long, x=18.5, top=21.0, gaps=()):
    n = round(long / 18)
    rivets = lambda p, w, h: s.box("Steel", p, -w / 2, w / 2, -h / 2, h / 2, -0.62, 0.62, 6)
    for k in (-1, 1):
        a = k * x
        s.beam("Steel", (a, top, 0), (a, top, -long), 1.1, 1.5, ends=False); s.beam("Steel", (a, 0.9, 0), (a, 0.9, -long), 1.0, 1.4, ends=False)
        for y in (top + 0.8, top - 0.8, 1.65):
            s.beam("Steel", (a, y, 0), (a, y, -long), 1.7, 0.16, ends=False)
        for i in range(n):
            z = -18 * i - 9
            for d in (-0.42, 0.42):  # verticals of two channels with lattice between
                s.beam("Steel", (a, 1.5, z + d), (a, top - 0.7, z + d), 0.7, 0.16, ends=False)
            for j in range(7):
                s.beam("Steel", (a, 2 + j * 2.6, z - 0.42 * (-1) ** j), (a, 4.6 + j * 2.6, z + 0.42 * (-1) ** j), 0.5, 0.1, ends=False)
            p, q = (1.2, top - 0.6) if i % 2 else (top - 0.6, 1.2)
            s.beam("Steel", (a, p, z + 9), (a, (p + q) / 2, z), 0.6, 0.5, ends=False); s.beam("Steel", (a, (p + q) / 2, z), (a, q, z - 9), 0.6, 0.5, ends=False)
            rivets(move(a, top - 1.6, z) @ turn(90) @ move(0, 0, 0), 3.4, 2.4); rivets(move(a, 2.4, z) @ turn(90), 3.4, 2.2); rivets(move(a, 10.9, z) @ turn(90), 2.2, 2.6)
            if k > 0 and i not in gaps:
                s.beam("Steel", (-x, top, z), (x, top, z), 0.8, 1.7, ends=False)
                for y in (0.85, -0.85):
                    s.beam("Steel", (-x, top + y, z), (x, top + y, z), 1.3, 0.14, ends=False)
                for c in (-1, 1):
                    s.beam("Steel", (c * x, top - 6, z), (c * (x - 6), top - 0.6, z), 0.45, 0.6, ends=False)
                    s.beam("Steel", (c * (x - 3), top - 3.3, z), (c * (x - 3), top - 0.6, z), 0.3, ends=False)
                c = 1 if i % 2 else -1
                s.beam("Steel", (c * x, top, z + 9), (-c * x, top, z - 9), 0.35, 0.35, ends=False)


def deck(s, long):
    r = S["road"]
    for k in (-1, 1):
        p = [(k * r, -0.12), (0, 0)]
        p = p if k < 0 else p[::-1]
        s.quad("Road", [(p[0][0], p[0][1], 0), (p[1][0], p[1][1], 0), (p[1][0], p[1][1], -long), (p[0][0], p[0][1], -long)], [(p[0][0] / 14, 0), (p[1][0] / 14, 0), (p[1][0] / 14, -long / 14), (p[0][0] / 14, -long / 14)])
        s.box("Conc", np.eye(4), *sorted((k * r, k * (r + 4.4))), -2.2, 0.6, -long, 0, 10, "zZ")
        s.quad("Paint", [(k * (r - 1.6) - 0.2, -0.065, 0), (k * (r - 1.6) + 0.2, -0.065, 0), (k * (r - 1.6) + 0.2, -0.065, -long), (k * (r - 1.6) - 0.2, -0.065, -long)], [(0, 0), (.1, 0), (.1, 9), (0, 9)])
        a = k * (r + 0.5)
        for y, t in ((4.0, 0.26), (2.9, 0.16), (1.9, 0.16)):
            s.beam("Steel", (a, y, 0), (a, y, -long), t, ends=False)
        for i in range(round(long / 6)):
            s.beam("Steel", (a, 0.5, -6 * i - 3), (a, 4, -6 * i - 3), 0.2, 0.3, ends=False)
        s.tube("Rust", [(k * (r + 3.6), 1.1, 0), (k * (r + 3.6), 1.1, -long)], 0.4, 6)
    s.box("Steel", np.eye(4), -r, r, -3.4, -0.3, -long, 0, 6, "zZY")
    for i in range(round(long / 12)):
        u = 12 * i + 4
        s.quad("Paint", [(-0.22, 0.03, -u), (0.22, 0.03, -u), (0.22, 0.03, -u - 6), (-0.22, 0.03, -u - 6)], [(0, 0), (.1, 0), (.1, 1), (0, 1)])
    for i in range(round(long / 36)):  # steel joints of the deck: the van jumps over them
        z = -36 * i - 18
        s.box("Steel", np.eye(4), -r, r, -0.2, 0.05, z - 0.3, z + 0.3, 6, "y")
        s.region("soft", s.at(-z, -5, 0.02, 0), 14, 3, 0.02, flat=True)


def cage(s, u):
    m = move(0, 18.9, -u)
    s.box("Dark", m, -1.1, 1.1, 0.1, 0.7, -1.1, 1.1, 5); s.box("ColdLamp", m, -0.8, 0.8, -0.35, 0.1, -0.8, 0.8, 5, "Y")
    for a in (-0.9, 0, 0.9):
        s.beam("Dark", (a, -0.55, -0.9), (a, -0.55, 0.9), 0.07, m=m); s.beam("Dark", (-0.9, -0.55, a), (0.9, -0.55, a), 0.07, m=m)
    s.beam("Dark", (0, 0.7, 0), (0, 1.6, 0), 0.2, m=m)


def pier(s, u, light=None):
    s.box("Stone", s.at(u), -21, 21, -17, -5.5, -4, 4, 10, "y"); s.box("Conc", s.at(u), -22.5, 22.5, -5.5, -3.4, -5, 5, 10)
    s.box("Salt", s.at(u), -21.15, 21.15, -15, -13.4, -4.15, 4.15, 9, "yY")  # a white line where the sea dries


def span():
    """1: plain. 2: the lift. In its two towers hang the weights, between them sits the man who lifts it, his window is the last light. 3: the salt barge below. 4: plain, one lamp dead"""
    for i in range(1, 5):
        s = Piece(f"Span{i}")
        deck(s, 180)
        truss(s, 180, gaps=(4, 5) if i == 2 else ())
        for l in L["pieces"][s.name]["lamps"]:
            cage(s, l["u"])
        pier(s, 18); pier(s, 162)
        s.wear(4) if i % 2 else None
        for u in (30, 100):
            s.region("rubble", s.at(u, 14, 0, 0), 4, 4, 0.03, flat=True)
        if i == 2:
            lift(s)
        if i == 3:
            barge(s, 84, 62)
            s.region("dash", s.at(90, 14.6, 0, 90), 10, 2, 0.05, flat=True)
        for k in (-1, 1):  # cable along the rail with a small lamp here and there
            for j in range(10):
                s.sag((k * 17.8, 6.2, -18 * j), (k * 17.8, 6.2, -18 * j - 18), 0.7, 0.06, 4)
        saltlines(s, 4, 176, (-9.5, 9.2)) if i in (1, 3) else None
        s.write(f"M4b_Span{i}")


def lift(s):
    for u in (54, 126):  # two towers over the road
        for x in (-1, 1):
            for dz in (-5, 5):
                s.beam("Steel", (x * 19.5, -3, -u + dz), (x * 18.6, 66, -u + dz * 0.6), 1.7, ends=False)
            for j in range(9):
                y0, y1 = -2 + 7.4 * j, 5.4 + 7.4 * j
                w0, w1 = (5 - 2 * (y / 66) for y in (max(y0, 0), y1))
                c = 1 if j % 2 else -1
                s.beam("Steel", (x * 19.2, y0, -u + c * w0), (x * 19.1, y1, -u - c * w1), 0.6, ends=False); s.beam("Steel", (x * 19.1, y1, -u - w1), (x * 19.1, y1, -u + w1), 0.6, ends=False)
        for j, y in enumerate((26, 38, 50, 63)):
            for dz in (-4, 4):
                d = dz * (1 - 0.35 * y / 66)
                s.beam("Steel", (-19, y, -u + d), (19, y, -u + d), 0.9, 1.4, ends=False)
                if j < 3:
                    s.beam("Steel", (-19, y, -u + d), (0, y + 12, -u + d), 0.5, ends=False); s.beam("Steel", (19, y, -u + d), (0, y + 12, -u + d), 0.5, ends=False)
        s.box("Conc", s.at(u), -13, 13, 29, 37.5, -2.4, 2.4, 10)  # the weight: forty tons over your head
        for z, yaw in ((2.4, 0), (-2.4, 180)):
            q = s.at(u) @ move(0, 33, z) @ turn(yaw)
            letters(s, "Paint", "61 T", q @ move(-7.4, -2.2, 0), 4.4, 0.06, gap=1.5)
            for x in (-10, -4, 5, 11):
                s.region(s.R.choice(("leak0", "leak1", "leak2", "leak3")), q @ move(x, 0, 0), 4, 8, 0.05)
        for x in (-11.5, -9.5, 9.5, 11.5):
            s.tube("Wire", [(x, 37.5, -u), (x, 64, -u)], 0.16, 4)
        for x in (-10.5, 10.5):  # wheels
            for r in (2.4,):
                s.tube("Rust", [(x, 65 + r * math.cos(w), -u + r * math.sin(w)) for w in np.linspace(0, 2 * math.pi, 13)], 0.35, 4)
        s.box("Tin", s.at(u), -20, 20, 67.5, 70, -4, 4, 9)
        s.box("RedLamp", s.at(u), -0.6, 0.6, 70, 71.2, -0.6, 0.6, 3)
    # the cabin on the middle: glass all round, one lamp, a chair pushed back
    q = s.at(90, 0, 23)
    s.box("Tin", q, -9, 9, 0, 3.2, -5, 5, 9, "y"); s.box("Steel", q, -9.6, 9.6, -0.5, 0, -5.6, 5.6, 6)
    s.box("Tin", q, -10, 10, 8.6, 9.3, -6, 6, 9)
    s.quad("Back", [(-9, 3.2, 0), (9, 3.2, 0), (9, 8.6, 0), (-9, 8.6, 0)], [(0, 0), (1.8, 0), (1.8, -.5), (0, -.5)], q)
    for x in np.linspace(-9, 9, 6):
        for z in (-5, 5):
            s.box("Steel", q, x - 0.16, x + 0.16, 3.2, 8.6, z - 0.16, z + 0.16, 6)
    for z in (-1.7, 1.7, -5, 5):
        for x in (-9, 9):
            s.box("Steel", q, x - 0.16, x + 0.16, 3.2, 8.6, z - 0.16, z + 0.16, 6)
    s.box("Bulb", q, 2.4, 3.6, 7.9, 8.4, -2.4, -2.0, 3); s.box("Bulb", q, 2.4, 3.6, 7.9, 8.4, 2.0, 2.4, 3)
    for z, yaw in ((-4.9, 180), (4.9, 0)):
        s.quad("Cabin", [(-8.8, 3.3, 0), (8.8, 3.3, 0), (8.8, 8.5, 0), (-8.8, 8.5, 0)], [(0.0, .99), (1, .99), (1, .01), (0.0, .01)], q @ move(0, 0, z) @ turn(yaw))
    for x in (-9.6, 9.6):
        for z in (-5.6, 5.6):
            s.beam("Steel", (x, 0, z), (x, 3, z), 0.14, m=q)
    for i in range(12):
        s.box("Steel", s.at(97, 19.3), -1.2, 1.2, 1 + i * 1.9, 1.15 + i * 1.9, -i * 1.0, 1.2 - i * 1.0, 6)


def barge(s, u, x):
    """a flat ship full of salt that waits for the morning"""
    q = s.at(u, x, -14.6, 14)
    p = [(-10, 26), (10, 26), (12, 20), (12, -20), (8, -29), (-8, -29), (-12, -20), (-12, 20)]
    for a, b in zip(p, p[1:] + p[:1]):
        c = [(b[0], -1, b[1]), (a[0], -1, a[1]), (a[0] * 1.03, 3.4, a[1] * 1.03), (b[0] * 1.03, 3.4, b[1] * 1.03)]
        w = math.dist(a, b)
        s.quad("Rust", c[::-1] if False else c, [(0, 0), (w / 8, 0), (w / 8, -.5), (0, -.5)], q)
        s.quad("Rust", [c[1], c[0], c[3], c[2]], [(0, 0), (w / 8, 0), (w / 8, -.5), (0, -.5)], q)
    s.quad("Steel", [(-11.5, 2.6, 26), (11.5, 2.6, 26), (11.5, 2.6, -28), (-11.5, 2.6, -28)], [(0, 0), (4, 0), (4, 9), (0, 9)], q)
    h = Heap(); h.name = "x"; h.R = s.R
    h.at = lambda *_: np.eye(4)
    heap(h, 0, 0, 20, 34, 8.5, 4)
    for r in h.g["Salt"]:
        s.tri("Salt", *r, q @ move(0, 2.4, -7))
    s.box("Tin", q, -5, 5, 2.6, 10, 15, 24, 9, "y"); s.box("Steel", q, -6, 6, 10, 10.5, 14, 25, 6)
    s.quad("Cabin", [(-4, 6, 14.95), (4, 6, 14.95), (4, 9, 14.95), (-4, 9, 14.95)][::-1], [(0, 0), (.4, 0), (.4, .9), (0, .9)], q)
    s.beam("Steel", (0, 10, 22), (0, 19, 22), 0.4, m=q); s.box("ColdLamp", q, -0.5, 0.5, 19, 20, 21.5, 22.5, 3); s.box("RedLamp", q, -12.6, -12, 4, 4.7, 18, 18.7, 3)


def head():
    s = Piece("Head")
    s.street(); s.wear(3); s.lamps()
    s.house(-1, 0, 26, "wDS", ["UuU"], "B", 0.4); s.house(1, 0, 26, "SDw", ["uBu"], "A", 0.4, roof=[("Rf_WaterTank", 1, -5)])
    for x in (-1, 1):  # gate of the bridge: stone feet, a steel portal, a lamp on each side
        q = s.at(47, x * 21.6)
        s.box("Stone", q, -4.4, 4.4, -14, 19, -7, 7, 10, "y"); s.box("Conc", q, -5, 5, 19, 20.4, -7.6, 7.6, 10); s.box("Conc", q, -4.9, 4.9, 0, 2, -7.5, 7.5, 10, "y")
        s.box("Stone", q, -3.2, 3.2, 20.4, 27, -5.4, 5.4, 10); s.box("Conc", q, -3.9, 3.9, 27, 28, -6, 6, 10)
        for z, yaw in ((7.05, 0), (-7.05, 180)):
            s.region("leak1", q @ move(0, 13, z) @ turn(yaw), 6, 11, 0.02); s.region("foot", q @ move(0, 1.2, z) @ turn(yaw), 9, 3, 0.03)
        s.put("BarnLamp", s.at(38.0, x * 21.6, 13))
        s.box("Stone", s.at(58), *sorted((x * 16, x * 95)), -15, 0.4, -2, 2, 10, "y")
        s.box("Conc", s.at(58), *sorted((x * 24, x * 95)), 0.4, 3.4, -1, 0, 10)
        s.box("Conc", s.at(38), *sorted((x * 26, x * 95)), -0.3, 0.1, -20, 12, 10, "y")
    for z in (-3, 3):
        s.beam("Steel", (-19, 24, -47 + z), (19, 24, -47 + z), 1.2, 2.2, ends=False); s.beam("Steel", (-19, 19.6, -47 + z), (19, 19.6, -47 + z), 0.9, 1.2, ends=False)
        for i in range(8):
            c = 1 if i % 2 else -1
            s.beam("Steel", (-17 + i * 4.25, 21.8 - c * 2, -47 + z), (-12.75 + i * 4.25, 21.8 + c * 2, -47 + z), 0.4, ends=False)
    for z, yaw in ((3.8, 0), (-3.8, 180)):
        s.region("clearance", s.at(47) @ move(0, 21.8, z) @ turn(yaw), 15, 1.8, 0.2)
    s.box("Conc", s.at(59), -16, 16, -15, -0.4, -1, 1, 10)
    for u, x in ((31, 20.4), (33, -20.2)):
        s.thing("RoadBarrier", u, x, 90, shade=(2.6, 6))
    s.wires([14])
    s.write("M4b_Head")


# ===== what stands round everything: the city far away. It turns with the street, so the end of the road is never empty =====
def ring():
    s = Heap()
    R = random.Random(4)
    far = 440
    a = 0.0
    while a < 360:
        hill = max(0, math.cos(math.radians(a - 60))) ** 2 * 46 + max(0, math.cos(math.radians(a - 235))) ** 4 * 30
        w = R.uniform(1.6, 4.6)
        r = far + R.uniform(-22, 22)
        base = hill * R.uniform(0.6, 1)
        h = base + R.uniform(12, 30) + (26 if R.random() < 0.05 else 0)
        m = turn(-a) @ move(0, 0, -r)
        x = r * math.tan(math.radians(w / 2)) * 1.1
        s.quad("City", [(-x, -20, 0), (x, -20, 0), (x, h, 0), (-x, h, 0)], [(0, 0)] * 4, m)
        if R.random() < 0.3:
            s.quad("City", [(-x * .3, h, 0), (-x * .1, h, 0), (-x * .1, h + 4, 0), (-x * .3, h + 4, 0)], [(0, 0)] * 4, m)
        for _ in range(R.choice((0, 1, 1, 2, 3))):
            px, py, k = R.uniform(-x * .8, x * .8), R.uniform(max(4, base * .5), h - 3), R.uniform(0.9, 1.5)
            g = R.choice(("CityWarm", "CityWarm", "CityCool"))
            s.quad(g, [(px - k, py, .5), (px + k, py, .5), (px + k, py + 1.5 * k, .5), (px - k, py + 1.5 * k, .5)], [(0, 0)] * 4, m)
        a += w * R.uniform(0.75, 0.98)
    for a, h in ((52, 104), (71, 118), (238, 86)):  # masts on the hills
        m = turn(-a) @ move(0, 0, -far + 26)
        for x in (-1.6, 1.6):
            s.quad("City", [(x * 1.6 - .3, 20, 0), (x * 1.6 + .3, 20, 0), (.25, h, 0), (-.25, h, 0)], [(0, 0)] * 4, m)
        for y in (h, h * 0.8):
            s.quad("CityRed", [(-1.1, y, .4), (1.1, y, .4), (1.1, y + 2.2, .4), (-1.1, y + 2.2, .4)], [(0, 0)] * 4, m)
    s.write("M4b_Ring")
    # the same lights as long smears on the water, only seen from the bridge
    s = Heap()
    R = random.Random(8)
    for i in range(46):
        a = i * 360 / 46 + R.uniform(-3, 3)
        if min(a % 180, 180 - a % 180) < 7:
            continue
        m = turn(-a)
        w, r0, r1 = R.uniform(1.2, 2.6), R.uniform(70, 150), R.uniform(330, 410)
        s.quad(R.choice(("ShineWarm", "ShineWarm", "ShineCool")), [(-w * .5, 0, -r0), (w * .5, 0, -r0), (w * 2.2, 0, -r1), (-w * 2.2, 0, -r1)], [(0.2, 1), (.8, 1), (.8, 0), (.2, 0)], m)
    s.write("M4b_Shine")
    s = Heap()  # the water itself: 1200 x 1200, cut fine enough for its picture
    n, w = 8, 150
    for i in range(-n // 2, n // 2):
        for j in range(-n // 2, n // 2):
            x, z = i * w, j * w
            s.quad("Water", [(x, 0, z + w), (x + w, 0, z + w), (x + w, 0, z), (x, 0, z)], [(0, 3), (3, 3), (3, 0), (0, 0)])
    s.write("M4b_Water")


# ===== the inside of the van: the shape of models/docks, new pictures that stay sharp in front of the eye, and what lies in it =====
def vanin():
    p = [q for q in meshes.read_fbx(CH1 / "models/docks/RosaVan.fbx") if q["name"] == "Cargo"][0]
    P, N = p["pos"], p["nrm"]
    _, ix = np.unique(np.round(P.reshape(-1, 3), 3), axis=0, return_inverse=True)
    ix = ix.reshape(-1, 3)
    up = list(range(ix.max() + 1))

    def root(a):
        while up[a] != a:
            up[a] = up[up[a]]
            a = up[a]
        return a
    for t in ix:
        a = root(t[0])
        up[root(t[1])] = a
        up[root(t[2])] = a
    comp = np.array([root(t[0]) for t in ix])
    s = Heap()
    R = random.Random(2)
    for c in np.unique(comp):
        q, n = P[comp == c], N[comp == c]
        lo, hi = q.reshape(-1, 3).min(0), q.reshape(-1, 3).max(0)
        d = hi - lo
        face = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
        area = np.linalg.norm(face, axis=1).sum() / 2
        if hi[2] < -2.36 and lo[2] < -2.36:  # the side of the wall that looks into the cab stays as it was
            s.tri("Old", q, n, p["uv"][comp == c])
            continue
        if area > 60 and lo[1] < 2.4 and hi[1] < 2.4:
            g, tile = "Floor", 5.2
        elif area > 30 or (d[2] < 0.02 and area > 8):
            g, tile = "Skin", 7
        elif abs(d[1] - 2.61) < 0.02 or abs(d[1] - 2.06) < 0.02 and d[0] < 0.2:
            g, tile = "Ply", 5
        elif abs(d[2] - 0.34) < 0.02:
            g, tile = "Rib", 7
        elif 3.7 < lo[1] < 4 and d[0] > 0.6 and d[2] > 4:
            g, tile = "Bench", 5
        elif lo[1] > 3.9 and hi[1] < 4.5 and d[2] > 1.4:
            g, tile = "Cloth", 3
        elif lo[0] > 1.7 and hi[1] < 3.05 and d[2] < 1.4:
            g, tile = "Box", 4
        elif d[2] < 0.3 and d[0] < 0.1 and d[1] > 1.2:
            g, tile = "Strap", 2
        elif d[2] > 9 or abs(d[2] - 4.13) < 0.05 or abs(d[2] - 4.43) < 0.02:
            g, tile = "Metal", 3
        else:
            g, tile = "Metal", 4
        off = np.array([R.random(), R.random()])
        k = np.abs(face).argmax(1)
        uv = np.zeros((len(q), 3, 2))
        for i, (a, b) in enumerate(((2, 1), (2, 0), (0, 1))):  # planks run to the back doors
            uv[k == i] = q[k == i][:, :, [a, b]] / tile * (1, -1) + off
        s.tri(g, q, n, uv)
    side = lambda y: np.interp(y, (2.35, 4, 6.2, 7.5, 7.98), (3.21, 3.27, 3.22, 3.04, 2.86))
    screw = lambda m, r=0.05: [s.tri("Metal", [[(0, 0, .03), (r * math.cos(a), r * math.sin(a), 0), (r * math.cos(a + 1.05), r * math.sin(a + 1.05), 0)]], [[(0, 0, 1)] * 3], np.zeros((1, 3, 2)), m) for a in np.arange(6) * 1.0472]
    wall = lambda k, y, z, o=0.0: move(k * (side(y) - o), y, z) @ turn(-90 * k)
    for k, rows in ((-1, ((-2.24, .66, 2.40), (.70, 3.66, 2.40), (3.70, 6.90, 2.95), (6.94, 8.40, 2.40))), (1, ((2.50, 3.66, 2.40), (3.70, 6.90, 2.95), (6.94, 8.40, 2.40)))):
        for a, b, y0 in rows:
            for z in np.linspace(a + 0.15, b - 0.15, 4 if b - a > 2 else 2):
                for y in (y0 + 0.2, 4.86):
                    screw(wall(k, y, z, 0.16))
        for z in ((-1.95, -.6, .75, 2.1, 3.45, 4.8, 6.15, 7.5) if k < 0 else (-1.95, 2.72, 4.05, 5.4, 6.75, 8.05)):
            for y in (5.25, 6.1, 6.95, 7.6):
                screw(wall(k, y, z, 0.2) @ turn(0, -6 if y > 6.5 else 0), 0.045)
            s.region(R.choice(("leak1", "leak3", "leak2")), wall(k, 5.9, z + 0.3, 0.075) @ turn(0, -3), 0.7, 1.9, 0.01)
    # rail along the wall with holes for the straps
    for k in (-1, 1):
        s.box("Metal", np.eye(4), *sorted((k * 3.13, k * 3.06)), 5.62, 5.86, -2.2 if k < 0 else 2.5, 8.35, 3)
        for z in np.arange(-2 if k < 0 else 2.7, 8.3, 0.34):
            s.box("Black", np.eye(4), *sorted((k * 3.055, k * 3.05)), 5.69, 5.79, z, z + 0.17, 3, "yYzZ")
    # light of the lamp ends in the corners, shoes and salt on the floor, soot over the doors, hands around the frame
    for k in (-1, 1):
        s.region("foot", wall(k, 7.7, 3.1, 0.11) @ turn(0, 0, 180), 10.8, 0.7, 0.02); s.region("foot", move(k * 2.6, 2.36, 3.1) @ turn(-90 * k), 10.8, 1.2, 0.01, flat=True)
        s.region("grime2", wall(k, 6.7, 7.2, 0.075), 1.6, 1.8, 0.012); s.region("grime3", wall(k, 6.3, 1.2, 0.075), 1.3, 1.6, 0.012)
        s.region("scratch", move(k * 2.86, 5.3, 8.565) @ turn(180), 0.5, 2.2, 0.012); s.region("grime0", move(k * 2.8, 4.6, 8.565) @ turn(180), 0.7, 1.6, 0.013)
    s.region("soot", move(0.4, 7.86, 8.565) @ turn(180), 3.4, 0.7, 0.012); s.region("soft", move(0, 2.36, 6) @ turn(90), 4, 2.6, 0.012, flat=True); s.region("scratch", move(-0.6, 2.36, 4.2), 2, 2.4, 0.012, flat=True)
    dust = lambda x, z, w, l, yaw: s.quad("Dust", [(-w / 2, 0.02, l / 2), (w / 2, 0.02, l / 2), (w / 2, 0.02, -l / 2), (-w / 2, 0.02, -l / 2)], [(0, 1), (1, 1), (1, 0), (0, 0)], move(x, 2.36, z) @ turn(yaw))
    for a in ((1.2, 1.9, 2.6, 3.4, 10), (-0.9, -0.6, 2.4, 3, 40), (0.2, 4.6, 1.2, 5.4, 4), (-1.3, 6.4, 1.1, 3.4, -5), (1.5, 6.6, 1, 3, 8)):
        dust(*a)
    s.put("SaltSpill", move(1.35, 2.36, 1.75) @ turn(30) @ size(0.8, 0.7, 0.8)); s.put("SaltSpill", move(-0.9, 2.36, -1.2) @ turn(200) @ size(0.7, 0.8, 0.7))
    for n, x, y, z, yaw in (("SaltSackA", -0.75, 2.36, -1.55, 4), ("SaltSackB", 1.2, 2.36, -1.6, -7), ("SaltSackC", -0.65, 2.85, -1.58, 183), ("SaltSackA", 1.15, 2.85, -1.55, 12)):
        s.put(n, move(x, y, z) @ turn(yaw))
    # it was a laundry's van: the rail for the clothes is still there
    s.tube("Metal", [(-2.15, 7.75, -2.2), (-2.15, 7.75, 3.4)], 0.06, 7)
    for z in (-1.9, 0.6, 3.1):
        s.tube("Metal", [(-2.15, 7.75, z), (-2.15, 8.05, z)], 0.04, 5)
    # wire of the lamp, handle over the doors, a bundle of belts on its hook
    s.tube("Black", [(0, 8.3, 2.3), (0.3, 8.26, 3), (1.2, 8.2, 3.6), (2.5, 7.98, 4), (2.95, 7.3, 4.1), (3.05, 5.9, 4.05)], 0.035, 5)
    s.tube("Metal", [(-1.1, 7.98, 8.45), (-1.1, 7.8, 8.3), (1.1, 7.8, 8.3), (1.1, 7.98, 8.45)], 0.07, 7)
    for i, x in enumerate((2.92, 2.84, 2.95)):
        s.tube("Strap", [(x, 5.74 - 0.1 * abs(t) * 0, 7.45 + 0.05 * i), (x - 0.12, 5.2, 7.3 - 0.05 * i), (x - 0.1, 4.75 - 0.12 * i, 7.45), (x - 0.12, 5.2, 7.62 + 0.04 * i), (x, 5.74, 7.47)] if (t := 0) == 0 else [], 0.05, 4)
    s.write("M4b_VanIn")
    # inside of both doors: a pressed frame, the rod of the lock, a pocket with papers. Closed they stand at z 8.7 and look along -z. Names end like the doors: StreetLoop turns them with them
    for k, tag in ((-1, "RL"), (1, "RR")):
        s = Heap()
        m = move(k * 1.38, 0, 8.44) @ turn(180)
        for x in (-1.12, 1.12):
            s.box("Metal", m, x - 0.07, x + 0.07, 2.5, 7.3, 0, 0.07, 3, "z")
        s.tube("Metal", [(-0.0, 2.3, 0.1), (0.0, 3.6, 0.1)], 0.05, 6, m); s.box("Metal", m, -0.22, 0.22, 3.45, 3.95, 0, 0.14, 3, "z"); s.box("Metal", m, -0.09, 0.75, 3.66, 3.76, 0.14, 0.2, 3)
        for x in (-1.12, 1.12):
            for y in np.linspace(2.7, 7.1, 7):
                screw(m @ move(x, y, 0.07), 0.04)
        s.region("grime1", m @ move(0.3 * k, 3.4, -0.02), 1.5, 1.5, 0.012); s.region("scratch", m @ move(-0.4, 3.0, -0.02), 1.4, 1.0, 0.012)
        if k > 0:
            s.region("water", m @ move(-0.35, 5.6, -0.03), 1.0, 1.3, 0.02, tilt=3); s.region("room", m @ move(0.6, 5.3, -0.03), 0.7, 0.95, 0.02, tilt=-5)
        for g in list(s.g):
            s.g[g + tag] = s.g.pop(g)
        s.write("M4b_Door" + tag)
    # white overalls on the old rail: they swing out when Rosa throws the wheel round
    s = Heap()
    for i, (z, y0) in enumerate(((-1.5, 4.5), (-1.05, 4.7), (-0.55, 4.45), (0.0, 4.65))):
        g = "Coat%d" % (i + 1)
        s.tube(g, [(-2.15, 7.62, z), (-2.15, 7.5, z), (-2.6, 7.25, z)], 0.025, 4); s.tube(g, [(-2.15, 7.5, z), (-1.7, 7.25, z)], 0.025, 4)
        rows = [(7.32, 0.12, 0.05), (7.2, 0.5, 0.13), (6.6, 0.44, 0.15), (5.8, 0.4, 0.13), (5.2, 0.42, 0.12), (y0, 0.46, 0.1)]
        rings = []
        for j, (y, w, d) in enumerate(rows):
            rings.append([(-2.15 + w * math.cos(a) * (1 + 0.05 * math.sin(i + j * 2)), y, z + d * math.sin(a) * (1 + 0.5 * math.sin(a * 3 + i + j * .7) * (j > 1))) for a in np.arange(12) * 2 * math.pi / 12])
        T, U = [], []
        for A, B, v0, v1 in zip(rings, rings[1:], np.arange(5) / 3, np.arange(1, 6) / 3):
            for a in range(12):
                b = (a + 1) % 12
                T += [(A[a], A[b], B[b]), (A[a], B[b], B[a])]
                U += [((a / 6, v0), (a / 6 + .17, v0), (a / 6 + .17, v1)), ((a / 6, v0), (a / 6 + .17, v1), (a / 6, v1))]
        T = np.array(T)
        mid = np.array((-2.15, 6, z))
        nn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        if (nn * (T.mean(1) - mid)).sum() < 0:
            T, U = T[:, ::-1], np.array(U)[:, ::-1]
        s.tri(g, T, meshes.crease_normals(T, 70), np.array(U))
        for k in (-1, 1):
            s.tube(g, [(-2.15 + k * 0.42, 7.15, z), (-2.15 + k * 0.6, 6.5, z + 0.05), (-2.15 + k * 0.58, 5.75, z - 0.03)], 0.13, 6)
    s.write("M4b_Coats")


def tower():
    """arrival: through the wet glass the church with its bell. Same stone and lime as Map_Church"""
    s = Heap()
    q = move(9, 0, -128)
    s.box("Lime", q, -7, 7, 0, 34, -7, 7, 13, "yY"); s.box("Stone", q, -7.5, 7.5, 0, 4, -7.5, 7.5, 10, "yY")
    for y in (17, 34):
        s.box("Stone", q, -7.7, 7.7, y, y + 1.2, -7.7, 7.7, 10)
    for x in (-5.4, 5.4):
        for z in (-5.4, 5.4):
            s.box("Lime", q, x - 1.5, x + 1.5, 35.2, 45, z - 1.5, z + 1.5, 13)
    s.box("Lime", q, -7, 7, 45, 48, -7, 7, 13); s.box("Stone", q, -7.7, 7.7, 48, 49, -7.7, 7.7, 10)
    s.box("Back", q, -6, 6, 35.3, 35.5, -6, 6, 10)
    [s.box("Dark", q, -r, r, y, y + 0.7, -r, r, 5) for r, y in ((1.7, 39.6), (1.45, 40.2), (1.15, 40.8), (1.0, 41.4), (0.8, 42), (0.5, 42.6))]; s.beam("Dark", (-5, 44, 0), (5, 44, 0), 0.6, m=q); s.box("Bulb", q, -0.4, 0.4, 44, 44.8, 1.9, 2.4, 3)
    for k in range(4):
        m = q @ turn(90 * k)
        s.tri("Tile", [[(-7.7, 49, 7.7), (7.7, 49, 7.7), (0, 58, 0)]], [[(0, .65, .76)] * 3], [[(0, 0), (1.7, 0), (.85, -1.3)]], m)
    s.box("Steel", q, -0.12, 0.12, 58, 62, -0.12, 0.12, 5); s.box("Steel", q, -1.1, 1.1, 60.4, 60.65, -0.12, 0.12, 5)
    n = move(-13, 0, -142)
    s.box("Lime", n, -15, 15, 0, 26, -14, 14, 13, "yY"); s.box("Stone", n, -15.5, 15.5, 0, 3.6, -14.5, 14.5, 10, "yY")
    s.tri("Lime", [[(-15, 26, 14), (15, 26, 14), (0, 37, 14)]], [[(0, 0, 1)] * 3], [[(0, 0), (2.3, 0), (1.15, -.9)]], n)
    for k in (-1, 1):
        c = [(k * 16, 25.4, 15), (k * 16, 25.4, -15), (0, 37.4, -15), (0, 37.4, 15)]
        s.quad("Tile", c if k > 0 else c[::-1], [(0, 0), (3.3, 0), (3.3, 2.2), (0, 2.2)], n)
    s.box("Bench", n, -3.2, 3.2, 0.4, 10, 14, 14.2, 5, "z"); s.box("Stone", n, -4.2, -3.2, 0, 11, 14, 14.9, 10); s.box("Stone", n, 3.2, 4.2, 0, 11, 14, 14.9, 10); s.box("Stone", n, -4.4, 4.4, 10, 11.4, 14, 15, 10)
    for x in (-9.5, 9.5):
        s.box("Cabin", n, x - 1.2, x + 1.2, 11, 18, 14, 14.12, 5, "z"); s.box("Stone", n, x - 1.8, x + 1.8, 10.2, 11, 14, 14.7, 10); s.beam("Dark", (x, 11, 14.2), (x, 18, 14.2), 0.16, m=n); s.beam("Dark", (x - 1.2, 14.4, 14.2), (x + 1.2, 14.4, 14.2), 0.16, m=n)
    s.put("BarnLamp", n @ move(0, 14, 15.9))
    s.write("M4b_Tower")


JOBS = dict(Market=market, Rail=rail, Salt=salt, BendA=benda, BendB=bendb, Head=head, Span=span, Ring=ring, VanIn=vanin, Tower=tower)
if __name__ == "__main__":
    made = []
    old = Heap.write
    Heap.write = lambda s, name, *a: made.append(old(s, name, *a))
    for n in sys.argv[1:] or JOBS:
        JOBS[n]()
    print("\n".join(assets.add(made))[:0] or f"{len(made)} models in the table")
