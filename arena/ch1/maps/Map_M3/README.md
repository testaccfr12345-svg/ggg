# Map_M3: HIS EYES (grey map, 28 Dec 2026)

‼️ LEADER: read `ORDERS.md` beside this file first: the script has arrived, the spy belongs into the square, not on a roof beside you. Change the layout, then delete this line.

![top view](topview.png)

Right in the picture = +z (the way of the run), up = +x (east). Red line = the way of the spy. Yellow = his awning.
`layout.py` holds every measure. It writes `layout.json` (read by `build/53_map_m3.lua`), checks jumps and sight lines without the engine and draws the top view: change a number there, run it, build. Never edit `layout.json`.
`python3 tools/build.py OUT.rbxl --map Map_M3`. Looks: table `LOOK` at the top of the build step, one line per surface; every part also has the attribute `Look` = that name.

## The place in short
You stand on the LAUNDRY (40 high) and look to -z over the SQUARE. The three lookouts stand on FAR1 to 3 behind it, higher than your eye: the sky is behind them, never a person.
**The spy is not down in the square.** The fifth red cap stands on your side: on the roof next to yours (CORNER, 52 away), under the yellow awning, back to you, looking at the same square. To run he has to pass you, that gives him his 15 to 60 studs. His photo (`CamPhoto`) has the awning in its corner.
The way over the roofs needs no words: worn boards lie on every edge you jump from and land on. The next board is always in sight.

## Areas
|Area|Where (x, z, floor y)|For|
|---|---|---|
|LAUNDRY|-25..25, 0..40, 40|3.1 to 3.5. Gate in the east wall at z 13..25 = the way out|
|SQUARE|-66..54, -120..-30, 0|14 people, seen only|
|CORNER|42..66, -26..-2, 36|the spy, the awning|
|FAR1 FAR2 FAR3|centre (-114,-108,50) (-14,-206,56) (120,-124,52)|one man each, 150, 201, 164 away|
|RUN|26..70, 8..316|the whole chase|
|R1 .. R9|one box per roof|last one entered = where he comes back after a fall (`Back1`..`Back9`)|
|SHELL|28..68, 321..351, 30|fourth floor, open to -z|
|DOOR|inside SHELL at the stair door|UZI is in the room|
|YARD|26..82, 311..321, 0|sandbags, only seen|
|FALL|under all gaps, y 1..23|black, then `place Back<n>`|

Order of the roofs (the four of the story): pigeons R1 R2 · tin R3 R4 · cable R5 R6 · plank R7 R8 R9.

## Jumps
|Gap|From > to|Width|Down|Spare at full run|
|---|---|---|---|---|
|G1|LAUNDRY > R1|8|3|1.8|
|G2|R1 > R2|7|1|2.0|
|G3|R2 > R3 tin (rises 31 to 39)|9|5|1.5|
|G4|R3 > R4|10|6|0.8|
|G5|R4 upper deck > R5|8|2|1.4|
|cable|R5 hut (46) > R6 (39)|38|7|no jump|
|G6|R6 > R7|7|1|2.0|
|plank|R7 > R8, 2.4 wide|12|0|walk|
|G7|R8 > R9|7|0|1.6|
|G8|R9 > SHELL|10|8|1.4|

Walking speed (12) does not reach over any gap, he has to run.

## Marks
|Beat|Marks|
|---|---|
|3.1 3.2 3.3|`CASE` (start, checkpoint), `Nest` = `BELL` (checkpoint, rifle place, wall only 1.5 high here), `M3_1` `M3_2` `M3_3`, the third man walks `M3_3` to `M3_3b`, `BellHands`, `CamBell`|
|3.4|`SqStand1..4 SqPhone1 SqSit1 SqSit2 SqPairA1 A2 B1 B2 SqWalkA1..4 B1..5 C1..4` = 14 people for Crowd (prefix `Sq`), `SqExit1..5`, `SqHide1..3`, `ELENA` (extra), `SPY`. Attribute `Cap = "red"` on SqStand1, SqStand4, SqSit2, SqPairA2; `Cap = "print"` on SPY: five caps|
|3.5|`SpyTurns`, `CamPhoto`, `RUN` (checkpoint)|
|3.6|`Run1..Run28` with By, High, Stumble, Wait; `M3_4` (R4), `M3_5` (R5); only with flag bellMiss `M3_6` (R2), `M3_7` (R9); places behind cover `M3_4_Cover1` ..; `CableTop` `CableEnd`; `HALF` (checkpoint, R5); `Back1..Back9`|
|3.7|`SHELL` (checkpoint), `SpyHang` (feet 24.4, hand on the edge at y 30), `Hold`, `Pulled`, `SpyUp`, `SpySit`, `UZI`, `UziIn`, `SpyDoor`, `SpyGone`, `CapFalls`, `CamHold` `CamDoor` `CamYard`|
|3.8|-|

Marks with attribute `Camera` are points of an eye (the part itself looks along -Z), `Fov` = its angle. All others: lower side = ground.

## Uses
|Id|Word|Place|
|---|---|---|
|case|OPEN THE CASE (hold 0.8)|LAUNDRY table, behind the wall beside the nest|
|cable|CLIP ON THE STRAP|R5 hut|
|grab, pull|GRAB, PULL (hold 1.6)|broken edge|
|uzi|TAKE UZI|inside the stair door|
|book|READ HIS NOTEBOOK|where he sat|
|phone|ANSWER|SHELL|

## Flags the map knows
`edge` = the piece of floor under Run28 falls into the yard. `stairdoor` = the stair door opens inwards.

## Tests
See the end of this file.
