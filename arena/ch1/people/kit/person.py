"""person.py: reads people/<WHO>/person.json and dresses the six blocks"""
import importlib.util
import json
import os
import numpy as np
from core import Chart, Grid
import cloth as cl
import wear as w
import outfits as o
import heads
import extras

HERE = os.path.dirname(os.path.abspath(__file__))
PEOPLE = os.environ.get("KIT_PEOPLE", os.path.dirname(HERE))
BLOCKS = {"Torso": (0, 0, 0), "Head": (0, 1.5, 0), "Left Arm": (-1.5, 0, 0), "Right Arm": (1.5, 0, 0), "Left Leg": (-0.5, -2, 0), "Right Leg": (0.5, -2, 0)}
BOTTOM = {
    "jeans": dict(cloth="denim", color=(62, 76, 104), style="jeans", thread=(150, 112, 66), loops=True),
    "trousers": dict(cloth="cotton", color=(74, 72, 70), style="trousers", loops=True),
    "work": dict(cloth="canvas", color=(86, 80, 66), style="work", loops=True),
    "track": dict(cloth="nylon", color=(40, 44, 56), style="plain", loops=False),
}


def block_of(piece):
    n = piece.split("_")[1] if "_" in piece else piece
    for b in ("LeftArm", "RightArm", "LeftLeg", "RightLeg"):
        if n == b:
            return b.replace("Arm", " Arm").replace("Leg", " Leg")
    return "Torso" if n == "Torso" else "Head"


class Person:
    def __init__(self, who, d=None):
        self.who = who
        self.dir = os.path.join(PEOPLE, who)
        self.d = d or json.load(open(os.path.join(self.dir, "person.json")))
        d = self.d
        self.woman = bool(d.get("woman"))
        self.seed = d.get("seed", sum(ord(c) * (i + 3) for i, c in enumerate(who)) % 9973)
        self.skin = tuple(d["skin"])
        self.lift = 0.0
        self.arm_k = d.get("arm", 1.0)
        self.body = w.BODY["f" if self.woman else "m"]
        k = dict(self.body.k)
        y = self.body.y
        big = d.get("belly", 0.0)  # studs that his belly comes forward
        if big:
            k["belly"] = big * np.exp(-(((y + 0.25) / 0.42) ** 2))
        wide = d.get("wide", 0.0)
        k["hx"], k["hz"] = k["hx"] + wide * 0.5, k["hz"] + wide
        self.body = w.Prof(y, **k)
        self.front_prof = self.body
        self.pieces = {}  # name -> dict(block, grids)
        self.charts = {}
        self.long_sleeves = True
        self.dress()

    # ------------------------------------------------ bookkeeping
    def chart(self, name, wd, h, paint, weight=1.0):
        """a small chart that several pieces share"""
        if name not in self.charts:
            self.charts[name] = Chart(name, wd, h, paint, weight)
        return self.charts[name]

    def add(self, piece, grid, block=None):
        q = self.pieces.setdefault(piece, dict(block=block or block_of(piece), grids=[]))
        q["grids"].append(grid)
        c = grid.chart
        if c.name in self.charts and self.charts[c.name] is not c:  # the same name twice: number it
            i = 2
            while f"{c.name}{i}" in self.charts:
                i += 1
            c.name = f"{c.name}{i}"
        self.charts[c.name] = c

    def add_pair(self, piece, grid):
        """for both arms or legs: grid is the LEFT one"""
        self.add(piece % "Left", grid)
        self.add(piece % "Right", grid.mirrored())

    def front_z(self, y):
        return np.array([self.front_prof.front(0.32, float(q))[2] for q in np.atleast_1d(y)])

    # ------------------------------------------------ clothes
    def dress(self):
        d = self.d
        lay = [o.full(q) for q in d["wear"]]  # from inside to outside
        out, rest = lay[-1], lay[:-1][::-1]
        self.front_prof = self.body.grow(out["off"])
        self.belt_hidden = out["hem"] < -0.75
        b = dict(BOTTOM[d["bottom"].get("type", "trousers")])
        b.update(d["bottom"])
        shoe = d.get("shoes", {"type": "boots"})
        self.long_sleeves = out.get("sleeves", "long") == "long" or (out.get("sleeves") == "none" and rest and rest[0].get("sleeves", "long") == "long")
        o.top(self, out, rest)
        opened = out.get("vee") is not None
        if out["type"] in ("shirt", "blouse", "polo") and out["vee"] < 0.85:
            under = rest[0] if rest else dict(type="skin", cloth="plain", color=self.skin)
            w.inner_front(self, under, 0.34, out["vee"] - 0.16, 0.012, "inner", 0.9, False)
            if rest:
                w.under(self, under)
        elif opened:
            op = out.get("open") or 0
            under = rest[0] if rest else dict(type="skin", cloth="plain", color=self.skin)
            wide = max(op, out.get("vw", 0.25)) + 0.20
            low = -0.70 if op > 0.03 else out["vee"] - 0.16
            if under["type"] == "skin":
                w.inner_front(self, under, wide, low, 0.02, "inner", 0.9, False)
            else:
                w.inner_front(self, under, wide, low)
                w.under(self, under, out["vee"] - 0.02 if op < 0.03 else -9)
        if out.get("sleeves") == "none" and rest:
            w.sleeves(self, rest[0])
        elif rest and out.get("cuffs_out") and rest[0]["type"] in ("shirt", "blouse"):
            w.cuff_ring(self, rest[0], -0.80, -0.66, 0.012, "undercuff", lambda x: (cl.cloth(x, rest[0]["cloth"], rest[0]["color"]), cl.hem(x, 0.03, w.thread(rest[0]["color"]), 0.006, 0.05))[1])
        w.hips(self, b, d.get("belt"))
        hem = b.get("hem", -0.66)
        w.trousers(self, b, hem)
        w.shoes(self, shoe, hem)
        w.hands(self, self.skin)
        heads.hair(self, d.get("hair", {"style": "short"}))
        if d.get("hat"):
            heads.HATS[d["hat"]["type"]](self, d["hat"])
        for e in d.get("extras", []):
            extras.EXTRAS[e["type"]](self, e)
        f = os.path.join(self.dir, "extra.py")  # special pieces: def build(p, kit)
        if os.path.exists(f):
            sp = importlib.util.spec_from_file_location("extra_" + self.who, f)
            m = importlib.util.module_from_spec(sp)
            sp.loader.exec_module(m)
            m.build(self)

    def hide(self):
        """blocks that nobody may see: they are covered all round, so no skin can ever look through a fold"""
        return ["Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"]
