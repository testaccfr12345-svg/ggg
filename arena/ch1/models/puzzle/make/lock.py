#!/usr/bin/env python3
"""lock.py: the door lock cut open, as layers for Puzzle.pick. python lock.py [small] [body3 body4 body5 key driver spring nail tool]
The picture shows 10.24 x 5.12 units, 0 in the middle. SHEAR = the line where the lock opens, PINS = places of the bores along x. He opens it with the nail the key once hung on."""
from scene import *

SHEAR, TOP, FOOT = .42, 1.92, -1.16        # line between the plug and the house, roof of the spring rooms, where the tips of the pins hang
R = .27                                    # radius of a pin
PLUG = (-.62, 1.04)                        # middle and radius of the part that turns
X0, X1 = -3.45, 3.75                       # ends of the plug
PINS = {3: (-1.75, .10, 1.95), 4: (-2.05, -.65, .75, 2.15), 5: (-2.3, -1.15, 0, 1.15, 2.3)}
small = "small" in sys.argv
want = [a for a in sys.argv[1:] if a != "small"]
go = lambda n: not want or n in want
SPP = 12 if small else 40
SIZE = (512, 256) if small else (2048, 1024)


def lamps(k=1.0):
    light(-5.5, 5.2, 7.5, 2.6, 5200 * k, (1, .93, .82), (0, .2, 0))       # his small torch, above on the left
    light(6.5, 1.5, 6.0, 2.2, 700 * k, (.70, .82, 1), (0, 0, 0))         # night from the yard
    light(0, -5, 5, 3, 260 * k, (1, .9, .8), (0, 0, 0))


def mats():
    return dict(
        brass=metal("brass", (176, 132, 66), .30, scratch=.55, grime=.75, dirt=(30, 20, 10), bump=.30),
        sawn=metal("sawn", (196, 154, 88), .27, scratch=.95, grime=.35, dirt=(44, 30, 16), bump=.5, scale=1.6, brushed=.4),
        plug=metal("plug", (208, 168, 100), .25, scratch=.85, grime=.40, dirt=(44, 30, 16), bump=.45, scale=1.5, brushed=.4),
        steel=metal("steel", (150, 152, 152), .27, scratch=.6, grime=.7, dirt=(24, 20, 16)),
        dark=plain("dark", (9, 8, 7), .85),
        door=metal("door", (120, 122, 120), .42, (120, 118, 110), scratch=.55, grime=.8, dirt=(14, 13, 12), paint=(34, 42, 40), rust=.55, bump=.6, scale=.6),
        pinbrass=metal("pinbrass", (210, 160, 78), .22, scratch=.45, grime=.35, dirt=(40, 26, 12), scale=2.2),
        pinsteel=metal("pinsteel", (176, 178, 178), .20, scratch=.45, grime=.35, dirt=(30, 26, 22), scale=2.2))


def body(n):
    start(.045); M = mats(); eye(0, 0, 10.24, *SIZE); lamps()
    cy, r = PLUG
    # the door, cut open around the lock
    d = prism("door", rrect(16, 9, .1), -2.2, .55, M["door"], 0)
    hole = prism("h", rrect(8.6, 4.5, .22, .12, .12), -1.7, 1.2, M["dark"], 0)
    cut(d, hole)
    lip = prism("lip", rrect(8.62, 4.52, .22, .12, .12), .40, .56, M["steel"], 0)
    cut(lip, prism("h2", rrect(8.36, 4.26, .16, .12, .12), 0, 1.2, M["dark"], 0))
    box("back", (-5, -3, -1.75), (5, 3, -1.6), M["dark"], 0)
    # house of the lock: a round body with a block for the springs, sawn through the middle (z 0)
    ho = prism("house", rrect(7.6, 4.0, .16, .15, .16), -1.35, 0, M["sawn"], .03)
    tools = [lathe("t", [(0, -9), (r + .012, -9), (r + .012, 9), (0, 9)], M["dark"], "x", (0, cy, 0), 64)]
    for x in PINS[n]:
        tools.append(lathe("t", [(0, SHEAR - .4), (R + .035, SHEAR - .4), (R + .035, TOP), (R * .5, TOP + .06), (0, TOP + .06)], M["dark"], "y", (x, 0, 0), 40))
    cut(ho, *tools)
    ho.data.materials.clear(); ho.data.materials.append(M["sawn"])
    for i in range(3):                                                      # two pins that hold the house together, a small screw
        lathe("rivet", [(0, .03), (.10, .03), (.13, 0), (.13, -.1)], M["steel"], "z", ((-3.25, 3.55, 3.55)[i], (1.78, 1.78, -1.55)[i], .0), 20)
    # the part that turns: half a round bar with the key way and the bores
    pl = lathe("plug", [(0, X0 - .35), (r - .05, X0 - .35), (r, X0 - .30), (r, X1), (0, X1)], M["plug"], "x", (0, cy, 0), 72)
    cut(pl, box("front", (-9, -9, 0), (9, 9, 9), M["dark"], 0))
    tools = [box("way", (X0 - 1, -1.42, -.20), (X1 - .35, -.62, 1), M["dark"], .02), box("way2", (X0 - 1, -1.18, -.34), (X1 - .35, -.98, 1), M["dark"], .02)]
    for x in PINS[n]:
        tools.append(lathe("t", [(0, -.95), (R + .035, -.95), (R + .035, 2), (0, 2)], M["dark"], "y", (x, 0, 0), 40))
    for t in tools:
        cut(pl, t)
    # a hair of dark between the two: the line that has to be free
    box("gap", (X0 - .3, SHEAR - .012, -.05), (X1, SHEAR + .012, .004), M["dark"], 0)
    # face of the lock at the left: ring and the edge of the door
    ring = lathe("ring", [(r + .03, -.02), (r + .42, -.02), (r + .42, .20), (r + .30, .34), (r + .10, .36), (r + .03, .30), (r + .03, -.02)], M["steel"], "x", (X0 - .62, cy, 0), 72)
    cut(ring, box("front", (-9, -9, 0), (9, 9, 9), M["dark"], 0))
    shoot(f"lock_body{n}.png", SPP)


def part(name, make, box_, px):
    """a loose piece on clear ground: box_ = (x0, y0, x1, y1), px = pixels for one unit"""
    if not go(name):
        return
    start(.10); M = mats(); lamps(1.05); make(M)
    x0, y0, x1, y1 = box_
    k = px / (4 if small else 1)
    eye((x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, round((x1 - x0) * k), round((y1 - y0) * k))
    shoot(f"lock_{name}.png", SPP + 8, clear=True)


def nail(M):
    """10 cm of wire nail, head on the left, the tip bent up; origin = its tip"""
    st = metal("nail", (128, 124, 116), .38, scratch=.5, grime=.8, dirt=(30, 18, 10), rust=.8, bump=.9, scale=1.4)
    pts = [(-8.2, -.10, 0), (-7.9, -.10, 0), (-4, -.12, 0), (-1.2, -.13, 0), (-.72, -.12, 0), (-.42, -.07, 0), (-.20, .04, 0), (-.06, .17, 0), (0, .25, 0)]
    tube("wire", pts, [.115, .115, .115, .115, .113, .105, .085, .055, .02], st, 20)
    lathe("head", [(0, -.06), (.30, -.06), (.34, -.03), (.34, .03), (.28, .08), (.115, .16)], st, "x", (-8.25, -.10, 0), 32)
    for i in range(5):
        lathe("groove", [(.112, -.012), (.125, 0), (.112, .012)], st, "x", (-7.75 + i * .13, -.10, 0), 24)


def tool(M):
    """the thin blade of a feeler gauge, bent: it keeps the lock under tension. origin = the bend"""
    s = metal("blade", (158, 160, 158), .24, scratch=.7, grime=.5, scale=1.6)
    prism("a", [(-.02, -.14), (1.5, -.14), (1.5, .02), (-.02, .02)], -.05, .05, s, .012)
    prism("b", [(-.17, .02), (.0, .02), (.02, -.14), (.02, -3.6), (-.02, -3.72), (-.15, -3.72), (-.19, -3.6), (-.19, -.02)], -.05, .05, s, .012)


if __name__ == "__main__":
    for n in (3, 4, 5):
        if go(f"body{n}"):
            body(n)
    # lower pin: pointed, brass; its full length is cut from above in the game (longest 1.62)
    part("key", lambda M: lathe("p", [(0, 0), (R * .28, .02), (R * .95, .26), (R, .31), (R, 1.60), (R * .93, 1.63), (0, 1.63)], M["pinbrass"], "y", (0, 0, 0), 48), (-.32, -.04, .32, 1.68), 300)
    # upper pin with a waist: the kind that gives a false click
    part("driver", lambda M: lathe("p", [(0, 0), (R * .93, .0), (R, .03), (R, .74), (R * .93, .77), (0, .77)], M["pinsteel"], "y", (0, 0, 0), 48), (-.32, -.03, .32, .80), 300)
    part("spring", lambda M: tube("s", [(R * .80 * math.cos(2 * math.pi * 6.0 * i / 220), .03 + 1.14 * i / 220, R * .80 * math.sin(2 * math.pi * 6.0 * i / 220)) for i in range(221)], .038, M["pinsteel"], 10), (-.32, 0, .32, 1.2), 300)
    part("nail", nail, (-8.7, -.6, .12, .4), 110)
    part("tool", tool, (-.35, -3.85, 1.6, .15), 110)
