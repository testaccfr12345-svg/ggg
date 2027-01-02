#!/usr/bin/env python3
"""writes README.md out of layout.json: the tables are always true"""
import json, pathlib
H = pathlib.Path(__file__).resolve().parent
L = json.load(open(H / "layout.json"))
n = lambda v: f"{v:g}"
at = lambda p: " ".join(n(round(v, 1)) for v in p)
def attrs(a): return " ".join(f"{k}={'yes' if v is True else v}" for k, v in a.items())
o = ["""# Map_M5: the print shop of Elena and Daniel, now Vargo's money house (Mission 5)

State: **grey with final measures** (28 December). Names, places and flags stay; the look comes on top of them. Dry still night, Thursday 22:40.
Built by `build/55_map_m5.lua` out of `layout.json`. Change numbers only in `layout.py`, then

```
python3 maps/Map_M5/layout.py && python3 maps/Map_M5/walk.py && python3 maps/Map_M5/readme.py      # numbers, walking test, this page (walk.py --van = the van stands in the gate)
python3 tools/build.py OUT.rbxl --map Map_M5
```

![top view](top.png)

x+ = right when you stand in the yard and look at the house. The house is at -z. **Yard y 0, rooms and front street y 6, roof y 18.** The side street climbs from the yard to the white front.

## The way
Van in the side street > gate > BACKYARD. Two ways in:
- **DOOR**: steps, porch, name on the wall, nail, lock > COUNTING at its south-east corner, COUNTER_F has her back to you, the corridor door lies diagonal behind the rack.
- **ROOF**: `pipe` beside the gate (`place PipeTop`), over the roof, `skylight`, 9 studs down onto a paper bale (no fall damage: that begins at 16) in the middle of COUNTING. Way down again: `pipedown`.

COUNTING > CORRIDOR (box right behind the door, in the blind spot of both cameras; M5_3 walks towards you; M5_4 comes round the corner at the far end from FRONT when you are two thirds down) > sliding door > PRESSROOM (press in the middle, free floor of 17 x 17 under the hanging lamp east of it) > STORE.

**Three bags:** STORE > PRESSROOM (left or right round the press) > STAIRS > steel door (bar, from inside) > BACKYARD > van: 102 studs. Back with free hands: the same stairs, or porch > COUNTING > `short` door: 62 studs to the pressroom. Both together are a ring, so nobody can lock you in.
The van stands in the gate then and closes it: nobody comes in from the street, you do not get out.

## States: flags on the map
|Flag|What happens|
|---|---|"""]
for f, t in [("wiped", "white paint gone, DANIEL & ELENA is seen"), ("backdoor", "back door open (set it after `pick:lock`)"), ("skylight", "roof window open"), ("door_corr door_press door_store", "the inner doors"), ("hack_cam1 hack_cam2", "cameras stand still (`hack:box`)"), ("press", "the press runs. While it is set a step in PRESSROOM is heard 0.35 as far"), ("safe", "safe open, `gun` `book` `envelope` `bag1..3` can be used"), ("dark_house", "**power cut**: all lamps of zone `house` out, the lever of the main switch falls. Say `power house off`. Hanging lamp (zone `lamp`), yard, street and three moon lamps stay"), ("alarm", "**alarm**: five red lamps (they have batteries: also in the dark)"), ("yarddoor", "bar down, steel door STAIRS to BACKYARD open"), ("short", "bar down, door COUNTING to PRESSROOM open"), ("door_paper", "men come out of PAPER"), ("door_west", "men come through the west door of the yard")]:
    o.append(f"|`{f}`|{t}|")
o.append("""
**Hanging lamp:** `Lights.Lamp_PL`, pivot = hook under the beam (8, 24.7, -43), 12 long, glass 6.7 over the floor, attribute `Swing` = 1.85 (to and fro). Turning the whole model round its pivot moves shade, glass and light together. The mission swings it (`M5_Data.lamp`).
**Van:** `Moving.Van`, stands at the start in the side street. `vanGate` = its place in the gate (back to the yard): put it at the END of that way while the film of the switch runs, do not drive it. `vanOut` = drive: side street up, left into the front street, past the white front on the driver's side. Seats: SeatD, SeatP, SeatBack, StandBack.
**After the wrong number:** Extra1 (from FRONT), Extra2 (from PAPER).

## Areas (folder Areas)
|Area|x|z|y|What|
|---|---|---|---|---|""")
for a in L["areas"]:
    b = a["b"]; o.append(f"|{a['name']}|{n(b[0])} to {n(b[1])}|{n(b[4])} to {n(b[5])}|{n(b[2])} to {n(b[3])}|{a['what']}|")
def rows(title, pick, extra=True):
    o.append(f"\n## {title}\n|Mark|x y z|looks at x z|What|\n|---|---|---|---|")
    for m in L["marks"]:
        if pick(m):
            a = {k: v for k, v in m["attr"].items() if k not in ("At", "LookAt", "Fov")}
            o.append(f"|{m['name']}|{at(m['at'])}|{at(m['look'])}|{m['what']}{' · ' + attrs(a) if a else ''}|")
man = lambda m: m["name"].startswith("M5_") or m["name"] in ("COUNTER_M", "COUNTER_F", "BIGMAN", "Extra1", "Extra2")
rows("Checkpoints", lambda m: "checkpoint" in m["what"])
rows("Men and their rounds (mark = id of the man)", man)
rows("Other places", lambda m: not man(m) and "checkpoint" not in m["what"] and not m["name"].startswith("Cam"))
o.append("\n## Camera places (attributes At, LookAt, Fov)\n|Mark|At|LookAt|Fov|What|\n|---|---|---|---|---|")
for m in L["marks"]:
    if m["name"].startswith("Cam"): o.append(f"|{m['name']}|{at(m['attr']['At'])}|{at(m['attr']['LookAt'])}|{m['attr']['Fov']}|{m['what'][8:]}|")
o.append("\n## Uses (folder Uses, event `use:<id>`)\n|Id|at|Attributes|What|\n|---|---|---|---|")
for u in L["uses"]: o.append(f"|{u['name']}|{at(u['at'])}|{attrs(u['attr'])}|{u['what']}|")
o.append("\n## Guard cameras\n|Id|at|Attributes|\n|---|---|---|")
for c in L["cameras"]: o.append(f"|{c['id']}|{at(c['at'])}|{attrs(c['attr'])}|")
o.append("\n## Moving things\n|Name|Pivot|Attributes|\n|---|---|---|")
for m in L["moving"]:
    if m["attr"] or m.get("lamp"): o.append(f"|{m['name']}|{at(m['pivot'])}|{attrs(m['attr'])}|")
o.append("\n## Lamps (Lights.Lamp_<id>, same list in RS.Look.Map_M5)\n|Id|at|Zone|What|\n|---|---|---|---|")
for l in L["lamps"]: o.append(f"|{l['id']}|{at(l['pos'])}|{l['zone']}|{l['kind']}|")
o.append("""
## Where the finished models go
Every grey thing in Props carries the attribute `Model` (for example `m5:PressOld`): size and direction of its box are the place. Fixed points of models/m5: PressOld (-5, 6, -44) front to +x · LampPress hook (8, 24.7, -43) · Skylight middle of the hole (-8, 18, -12) · NameWall foot (-3.6, 7.2, 1) front +z · MainSwitch (7, 10.2, -25) front -z · CameraBox (-22, 10.2, -25.8) front -x · WallPhone (4, 10.3, -70) front -x · CalendarFriday (1.3, 10.7, -62) front -z · ShopFrontWhite foot (-11, 6.35, -79) front -z · DrainPipe foot (19.05, 0, 1) · beams upper side y 26 at z -34 -43 -52.
""")
o.append("""## Open
1. Hanging lamp: the map only hangs it up. `M5_Data.lamp` of the mission swings `Lights.Lamp_PL` round its pivot (its places: marks BigLamp, BigWalk1..6).
   The script lets Rosa back the van up to the iron door. Here it stands in the gate, 18 studs from that door, so that BACKYARD is part of the way with the bags (STORY_FINAL).
2. `CLIMB` has no movement of its own: use `place PipeTop` / `place PipeFoot`.
3. The press does not move, the van has shut back doors for the eye (they do not collide, `Drive.door(car, "RL", 108)` opens them).
4. Graphics asks zones only by x and z: on the roof it takes the lamps of COUNTING and STAIRS (they hold what is seen from there).
5. Look: grey. `grey.jpg` = the 8 pictures of the grey state.
""")
(H / "README.md").write_text("\n".join(o))
