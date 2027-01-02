#!/usr/bin/env python3
"""readme.py : writes README.md out of layout.json (tables) and the words below. The mission builder works from it."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
L = json.loads((HERE / "layout.json").read_text())
n = lambda v: f"{v:g}"
MARKS = {
    "PlayerStart": "beside the van, passenger door in his back", "FENCE": "checkpoint, before the fence", "RAMP": "checkpoint, at the foot of the ramp, behind the last pallet", "LOCKER": "checkpoint, just inside the west door", "OFFICE": "checkpoint, top of the iron stairs, before the office door", "CAGE": "checkpoint, on the catwalk before cage door 1", "QUAY": "checkpoint, in the hall behind the west side of the gate", "HALLIN": "just inside the only door", "VAN": "behind the open back doors of the van",
    "VanSeat": "passenger seat of the parked van (scene van_in): he looks over the fence at the lamp of the door", "VanOut": "where he stands after OPEN", "FenceWalk1": "torch behind the fence in van_in: walks 1 > 2 (stops, turns to the van) > 3", "GOYO": "on the boards between heap 3 and 4, his back to you", "GOYO1": "his boards, 1 to 4: next one after four strokes", "M2_1": "leans at the loader, beside its lamp", "M2_1_1": "his round about heap 5: 1 to 6 and back, on salt", "M2_2": "under the lamp before the only door", "M2_2_1": "other end of the dock", "RampSwitch": "where he works on the switch, 4 s, back to the yard", "RampWait": "where you wait for him, behind the tall sack stack",
    "M2_3": "scene rifles: he and M2_5 stand together at the near end of lane 1 (seen from the door, 29 studs)", "M2_5": "scene rifles, face to face with M2_3", "M2_3_1": "lane 1 afterwards: 1 > 2 > 3 > 4 > 1, 33 studs there", "M2_5_1": "goes through the gap to lane 2: 1, then 2 > 3 > 4 > 5 and back", "M2_4": "lane 3 under the camera; round 1 > 2 (his lamp) > 3 and back, 30 studs", "LampWork1": "where a man stands under lamp lane1, lane2, lane3 (LampWork1 to 3)", "LampWorkStairs": "where M2_6 stands at the broken stair lamp: his back to the steps", "M2_6": "landing of the iron stairs (y 8); M2_6_1 = there, M2_6_2 = foot of the steps, six steps", "BeltTop": "second way in: top of the salt heap behind the hatch",
    "CONTA": "Seat. On the chair, back to both doors", "ContaStand": "beside the chair, on his feet", "ContaCase": "at the grey case on the floor (flag `case`: it lies open on the desk)", "ContaKnock": "at the thin wall, to knock and to go out by the nephew's door", "NEPHEW": "Seat. In his room", "NephewFeet": "right behind the thin door: his two feet stand in the light under it", "ScenePlayer": "best place for scene conta: opposite him, lamp between you, the light under the door behind him",
    "Leave1": "way of Conta and the nephew: 1 nephew's room > 2 top of the stairs > 3 landing > 4 foot > 5 > 6 > Pass1", "Lookout": "best view for scene night: open gate, truck, the light they cross", "Pass1": "Pass1 to 5: through the gate, past the two men, along the wall, away in the fog behind the van", "M2_7": "in the open gate beside the truck, looks at who comes out", "M2_8": "at the main switch, right of the gate", "M2_7In": "where they come to with the rifle up (M2_7In, M2_8In)",
    "M2_9": "behind the tail of the truck", "M2_10": "behind the front of the truck; M2_10_1 = water side", "M2_11": "comes along the wall; M2_11_1 = nearer", "M2_12": "at the pallets by the wall; M2_12_1 = second place", "CarOut1": "doors of the car (heldRing); M2_13, M2_14 = their cover", "M2_15": "memoRan: they come out of the hall behind you (M2_15, M2_16)", "CamVanBack": "film: in the van, looks back at the hall", "CamBlast": "film: 150 studs away, hall in the picture", "CamRed": "film: before the red light at the empty crossing",
}
AREAS = {
    "DOCKROAD": "the road before the fence", "SALTYARD": "beat salt", "RAMP": "two boxes: the dock and the upper half of the belt, so both ways in count", "HALL": "the whole floor, also the heap behind the hatch", "LOCKER": "the room", "STAIRS": "iron stairs with landing", "STAIRTOP": "before the office door (end of beat locker)", "GALLERY": "three boxes: catwalk C, S, W", "OFFICE": "the room", "CAGE": "the room", "LOOKOUT": "north half of catwalk W: from here one sees the gate and the truck (start of scene night)", "GATE": "inside of the gate", "QUAY": "outside, up to the van", "VAN": "behind the back doors",
    "RADIO": "attribute Quiet 0.4: the nephew's radio covers steps on the iron stairs", "LANE1": "", "LANE2": "", "LANE3": "", "BOARDS": "way 1 over the yard", "LOADER": "way 2 behind the loader",
}
FLAGS = [
    ("fence", "the cut wire swings open"), ("rampdoor", "the only door"), ("dark_ramp dark_lane1 dark_lane2 dark_lane3 dark_stairs", "`power ramp, off` ..: that lamp is out"), ("broke_<lamp>", "a lamp that was shot: ramp lane1 lane2 lane3 stairs"), ("lockerW lockerS", "doors of the locker room"), ("crate", "lid of crate 9 goes up"), ("office", "door of the office"), ("nephew nephewout", "thin door to the office, his door to the stairs"), ("put_down", "Tito's phone lies on the desk"), ("case", "the grey case stands open on the desk"),
    ("cage", "both cage doors AND the wire door at the foot of the far stairs"), ("charge1 charge2 charge3", "the charge sticks on the crate, red light"), ("gate", "the gate to the quay rolls up (shut until scene night, a strip of light lies under it)"), ("power_all", "the big lever goes down, six cold lamps under the roof"),
]
grey = lambda t: t["a"].get("Flag") or t["a"].get("Id") or ""
out = f"""# Map_M2: the salt warehouse at the docks (Mission 2, HIS GUNS)

State: **grey, all measures final.** Places, ways, covers, marks and uses do not move any more; the look comes on top of them. News: `CHANGES.md`.

![ground](plan.png)
![upstairs](plan_up.png)
![eight places](grey_8places.jpg)
(Drawn by `peek.py` without the engine from the newest layout: van, yard, hall door, lane 3, iron stairs, office, catwalk, gate.)

Numbers are studs, y up. You walk in along **-Z (north)**, +X (east) is on your right. **Feet stand on y 0 (road, yard), 4 (hall, quay), 8 (landings of both stairs), 18 (upstairs).** Everything is read out of the map by name (`Places`), nobody has to copy a number.

## The way
1. **DOCKROAD.** The van hides between two containers, nose to the fence. From the passenger seat: fence, grey hills, over them the lamp of the only door.
2. **SALTYARD**, three ways, all white salt (steps are heard, attribute `Noise` 1.33; boards 0; rubber belt 0.2):
   - *boards:* straight, past GOYO's back between heap 3 and 4 · *behind the loader:* dark, two boards are missing at (36, 0, 74) · *the belt:* west along heap 1, up the rubber belt, through the hatch, down the heap inside: no lamp and no man at the door, but everybody in the yard may see you on it while you stand upright.
3. **RAMP.** Lamp and man on the dock, the switch at its west end on the wall, 3 studs off the ground, a tall sack stack to wait behind.
4. **HALL.** Behind the door two pallets: from there you see all three lanes, nobody sees you, and at the far end, high up, the one lit window. Lane 1 (west) long, salt, moonlight. Lane 2 straight at the light under the gate. Lane 3 short: under the cage, then lamp, camera and man. Gaps between the racks are set off, crouched one looks through the lower shelves. All lanes end under the deck of the office: crate 9.
5. **LOCKER.** In by the west door (crate 9 stands before it), out by the south door: there are the iron stairs, M2_6 and the lamp, 20 studs, free line. When it breaks he walks round the landing to it, the steps are free behind him.
6. **Upstairs is a loop** 14 over the hall: iron stairs > office > catwalk > cage (over the door you came in by) > catwalk back north, the gate and the truck in front of you all the time > far stairs down to the gate. The wire door at their foot opens with Conta's key (flag `cage`), so nobody gets up there before.
7. **QUAY.** 60 studs from the gate to the back doors of the van, truck in the middle: 7 wide along the wall, 13 wide along the water.

Low cover is 3.2 high, tall over 5.5. The edges of the map are walls you see or `PlayerWall`; handrails, wire and fences are group `SeeThrough` (men and you stop, eyes and bullets go through).

## Areas
|Area|x|z|y|what|
|---|---|---|---|---|
"""
for a in L["areas"]: b = a["b"]; out += f"|`{a['n']}`|{n(b[0])} .. {n(b[1])}|{n(b[4])} .. {n(b[5])}|{n(b[2])} .. {n(b[3])}|{AREAS.get(a['n'], '')}|\n"
out += "\n## Marks (the feet stand there, `look` = the point he looks at)\n|Mark|x, y, z|look x, z|what|\n|---|---|---|---|\n"
for m in L["marks"]: out += f"|`{m['n']}`|{', '.join(map(n, m['at']))}|{', '.join(map(n, m['look']))}|{MARKS.get(m['n'], '')}|\n"
ROUNDS = [("M2_1", "M2_1_1 M2_1_2 M2_1_3 M2_1_4 M2_1_5 M2_1_6 M2_1_1", "round heap 5; before it 14 s at the loader"), ("M2_3", "M2_3_1 M2_3_2 M2_3_3 M2_3_4 M2_3_1", "lane 1 there and back"), ("M2_5", "M2_5_2 M2_5_3 M2_5_4 M2_5_5 M2_5_2", "lane 2; stands at M2_5_3 or M2_5_5, back to lane 1"), ("M2_4", "M2_4_1 M2_4_2 M2_4_3 M2_4_2 M2_4_1", "lane 3; stands under his lamp at M2_4_2"),
          ("M2_6", "M2_6_1 M2_6_2 M2_6_1", "landing, foot, landing"), ("Conta, nephew", "Leave1 Leave2 Leave3 Leave4 Leave5 Leave6 Pass1 Pass2 Pass3 Pass4 Pass5", "from the thin door into the fog")]
where = {m["n"]: m["at"] for m in L["marks"]}
out += "\n## Rounds (length on the ground, seconds at 3 studs/s without stops)\n|Man|marks|studs|s|what|\n|---|---|---|---|---|\n"
for who, way, what in ROUNDS: w = way.split(); d = sum(sum((p - q) ** 2 for p, q in zip(where[a], where[b])) ** .5 for a, b in zip(w, w[1:])); out += f"|{who}|{' > '.join(w)}|{d:.0f}|{d / 3:.0f}|{what}|\n"
out += "\n## Uses (verbs are a first try, data of the mission wins)\n|Use|x, y, z|attributes|\n|---|---|---|\n"
for u in L["uses"]: out += f"|`{u['n']}`|{', '.join(map(n, u['at']))}|{' · '.join(f'{k} {v}' for k, v in u['a'].items())}|\n"
out += "\n## Flags the map answers to\n|Flag|what happens|\n|---|---|\n" + "".join(f"|{' '.join('`' + f + '`' for f in k.split())}|{v}|\n" for k, v in FLAGS)
out += "\nItems that go away when their use was used: `pistol` `ak` `envelope`. Vehicle `Van` (parts as `Drive` wants them, back doors `DoorRL` `DoorRR`). Guard camera `lane3cam` (group hall).\n"
out += "\n## Lamps\n|Lamp|zone|x, y, z|seen within|flag|\n|---|---|---|---|---|\n"
for l in L["lamps"]: out += f"|`{l['id']}`|{l['zone']}|{', '.join(map(n, l['pos']))}|{'-' if l['lit'] is None else n(l['lit'])}|{l['flag'] or ''}|\n"
out += "\n## Ways of vehicles (folder Paths)\n" + "".join(f"- `{k}`: {' > '.join('(' + ', '.join(map(n, p)) + ')' for p in v['p'])}\n" for k, v in L["paths"].items())
out += """
`vanleave`: Rosa drives away without lights once you are through the fence. `vanquay`: puts the van to its place at the end of the quay (black or fog, `Drive.put`). `vanout`: away from the hall to the empty crossing with the red light at x 234. `carin`: the car of `heldRing`, stops behind the truck.

## Tested (28 Dec, Rustudio, newest layout)
- Path finder of the engine: 88 of 92 places at full width (1.0 story people, 1.6 armed men). The other four: `CONTA` is a chair behind his desk; `RampSwitch`, `M2_6`, `M2_6_1` lie behind steps of 40 degrees, there the engine wants radius 1.0 and the brain of the men falls back to it.
- The real body walked fence > yard > dock > hall > lockers > iron stairs > office > cage > far stairs > gate > van in 71 s without a stop, then the belt with its hatch and the way behind the loader, then ran and jumped nine times against edges and rails: 0 faults, 0 errors.
- `tests/world.py maps Map_M2`: 0 to look at. `tests/look/offline.py Map_M2`: all good.
- Pictures of the newest layout out of the engine are missing (no free seat for an hour), three of the first version were taken there: hall, yard, lane 3.
- Not tested: the mission itself, men in a fight here, doors seen from the client while they turn, a phone.

## How to build it again
```
python3 maps/Map_M2/layout.py     every place and number > layout.json
python3 maps/Map_M2/walk.py       a man of 2 x 5 walks to every mark, use and area (--eyes: who sees you first)
python3 maps/Map_M2/peek.py OUT.png P4_hallin P9_lookout     pictures without an engine, seconds (names: cams in layout.json)
python3 tools/play.py PLACE --quick --secs 300 --server maps/Map_M2/walk_server.lua@2 --client maps/Map_M2/walk_client.lua@2     the bots
python3 maps/Map_M2/plan.py       plan.png, plan_up.png          python3 maps/Map_M2/readme.py    this file
python3 tools/build.py OUT.rbxl --map Map_M2                     build step: build/52_map_m2.lua
```
"""
(HERE / "README.md").write_text(out)
print("README.md", len(out) // 1024, "kB; marks without words:", [m["n"] for m in L["marks"] if m["n"] not in MARKS and not m["n"][-1].isdigit()])
