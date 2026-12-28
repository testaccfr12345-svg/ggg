"""person.py: reads people/<WHO>/person.json and dresses the six straight R6 blocks (the law: see wear.py)"""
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
    "jeans": dict(cloth="denim", color=(62, 76, 104), style="jeans", thread=(150, 112, 66), loops=True, turnup=0.11),
    "trousers": dict(cloth="cotton", color=(74, 72, 70), style="trousers", loops=True),
    "work": dict(cloth="canvas", color=(86, 80, 66), style="work", loops=True, turnup=0.10),
    "track": dict(cloth="nylon", color=(40, 44, 56), style="track", loops=False),
    "shorts": dict(cloth="cotton", color=(112, 100, 82), style="shorts", loops=True, hem=0.06),
    "skirt": dict(cloth="cotton", color=(96, 62, 58), style="skirt", loops=False, hem=0.02),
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
        if d.get("like"):  # the same person in other clothes: everything not named here comes from there
            q = json.load(open(os.path.join(PEOPLE, d["like"], "person.json")))
            q.pop("build", None)
            for k, v in q.items():
                d.setdefault(k, v)
        self.woman = bool(d.get("woman"))
        self.seed = d.get("seed", sum(ord(c) * (i + 3) for i, c in enumerate(who)) % 9973)
        self.skin = tuple(d["skin"])
        self.pieces = {}  # name -> dict(block, grids)
        self.charts = {}
        self.catalogue_hair = None
        self.glow = {}  # pieces that shine by themselves: name -> colour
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
            while f"{c.name}{i}" in self.charts and self.charts[f"{c.name}{i}"] is not c:
                i += 1
            c.name = f"{c.name}{i}"
        self.charts[c.name] = c

    def add_pair(self, piece, grid):
        """for both arms or legs: grid is the LEFT one"""
        self.add(piece % "Left", grid)
        self.add(piece % "Right", grid.mirrored())

    # ------------------------------------------------ clothes
    def dress(self):
        d = self.d
        lay = [o.full(q) for q in d["wear"]]  # from inside to outside
        if lay[-1]["type"] == "dress" and "bottom" not in d:  # its lower half
            q = lay[-1]
            d["bottom"] = {"type": "skirt", "cloth": q["cloth"], "color": q["color"], "pattern": q.get("pattern"), "hem": q.get("skirt", -0.10)}
        out, rest = lay[-1], lay[:-1][::-1]
        self.belt_hidden, self.belt_gap = out["hem"] < -0.72, out.get("open") or 0.0
        if self.belt_hidden and self.belt_gap < 0.05:  # nobody can see it
            d = dict(d, belt=None)
        b = dict(BOTTOM[d["bottom"].get("type", "trousers")])
        b.update(d["bottom"])
        shoe = d.get("shoes", {"type": "boots"})
        hem = b.get("hem", -0.62)
        w.hips(self, b, d.get("belt"))
        self.leg_box = w.trousers(self, b, hem)
        w.shoes(self, shoe, hem)
        self.inner_z, self.inner_box = 0.51, None
        if out.get("apron"):  # an apron lies over a whole shirt
            rest[0] = dict(rest[0], close=None)  # its buttons lie under the bib
            self.outer = o.top(self, rest[0], rest[1:])
            o.top(self, out, rest)
            out, rest = rest[0], rest[1:]
        else:
            self.outer = o.top(self, out, rest)
        vee = out.get("vee")
        if vee is not None:
            gap = out.get("open") or 0
            wide = max(gap, out.get("vw", 0.25)) + 0.05
            low = max(out["hem"], -0.62) if gap > 0.03 else vee - 0.03
            under = rest[0] if rest else dict(type="skin", cloth="plain", color=self.skin)
            self.inner_box = o.inner_front(self, under, wide, low, self.outer, [(gap, -1), (gap, vee), (out.get("vw", 0.25), 1.05)])
            if rest:
                o.under_neck(self, under, self.outer)
        if out.get("sleeves") == "none" and rest:
            o.sleeves(self, rest[0])
        elif rest and out.get("cuffs_out", rest[0]["type"] in ("shirt", "blouse")) and out.get("sleeves", "long") == "long":
            o.shirt_cuff(self, rest[0])
        heads.hair(self, d.get("hair", {"style": "short"}))
        heads.beard_sides(self, d.get("face", {}))
        if d.get("hat"):
            heads.HATS[d["hat"]["type"]](self, d["hat"])
        for e in d.get("extras", []):
            extras.EXTRAS[e["type"]](self, e)
        f = os.path.join(self.dir, "extra.py")  # special pieces: def build(p)
        if os.path.exists(f):
            sp = importlib.util.spec_from_file_location("extra_" + self.who, f)
            m = importlib.util.module_from_spec(sp)
            sp.loader.exec_module(m)
            m.build(self)

    def hide(self):
        """blocks that are covered all round. arms (hands) and head stay visible in the colour of the skin"""
        bare = {"shorts", "skirt"} & {self.d["bottom"].get("type")} or self.d["bottom"].get("hem", -0.62) > -0.5
        return ["Torso"] + ([] if bare else ["Left Leg", "Right Leg"])
