# Map_M3: HIS EYES (grey map after ORDERS.md, 28 Dec 2026)

![top view](topview.png)

Right in the picture = +z (the way of the run), up = +x. Red line = the way of the spy, yellow = his awning. Eight places: `grey_8places.jpg`.
`layout.py` holds every measure, writes `layout.json` (read by `build/53_map_m3.lua`), checks jumps and sight lines without the engine and draws the top view. Change a number there, run it, build. Never edit `layout.json`.
Build: `python3 tools/build.py OUT.rbxl --map Map_M3`. Looks: table `LOOK` at the top of the build step, every part has the attribute `Look` = its name there. Sheets have `Cloth`, the bell has `Bell`: the final look moves them.

The way over the roofs needs no words: a board of worn wood lies on every edge you jump from and land on, and the bare fifth-floor posts of the SHELL stand over the roofs from the start of the run.

## Areas
|Area|x, z, floor y|For|
|---|---|---|
|LAUNDRY|-25..25, 0..40, 40|beats 3.1 to 3.5. Way out: opening in the east wall, z 11..25|
|SQUARE|-66..54, -120..-30, 0|only seen|
|FAR1 bank · FAR2 hotel · FAR3 theater|middle (-121,-115,50) · (-15,-190,56) · (148,-158,54)|man 161 · 186 · 202 to 224 away, sky behind each|
|RUN|26..70, 8..316|the whole chase|
|R1 .. R9|one per roof|R1 R2 pigeons, R3 R4 tin, R5 R6 cable, R7 R8 R9 plank. The last one he entered = `Back<n>` after a fall|
|SHELL|28..68, 321..351, 30|open to -z, stair door in the east wall|
|DOOR|60..68, 322..331, 30|UZI is in the room|
|YARD|26..82, 311..321, 0|sandbags, only seen|
|FALL|under everything, y 1..23|only the last net: black, `place Back<n>`|

## Gaps (run speed 20, jump 4.5; walking does not reach)
|Gap|From > to|Wide|Down|Missed: way back up|
|---|---|---|---|---|
|G1|LAUNDRY > R1|8|3|iron walkway 7 lower|
|G2|R1 > R2|7|1|6 lower|
|G3|R2 > R3, tin rises 31 to 39|9|5|5 lower|
|G4|R3 > R4|10|6|5 lower|
|G5|R4 upper deck > R5|8|2|6 lower|
|cable|R5 hut (46) > R6 (39)|38|7|none, he hangs on the strap|
|G6|R6 > R7|7|1|6 lower|
|plank|R7 > R8, 2.4 wide|12|0|6 lower|
|G7|R8 > R9|7|0|6 lower|
|G8|R9 > SHELL|10|8|3 lower|

Every walkway has stairs up to the NEXT roof (about 1.2 s of climbing, 2 to 3 s with the fall). No fall onto them hurts (worked out: at most 15.5 studs, 16 are free).

## Marks (lower side = ground, look along -Z; with attribute `Camera` = an eye, `Fov` = its angle)
|Beat|Marks|
|---|---|
|Checkpoints|`CASE` (= PlayerStart, stair door) `BELL` `RUN` `CABLE` (R6, behind the cable) `SHELL` `END`|
|case, three, bell|`Nest` (= BELL; the wall is 1.5 high here, else 3.2) · `M3_1` (crate, Seat 1.5) · `M3_2` (stands where the T of HOTEL fell down), `M3_2_Sit` · `M3_3` <-> `M3_3b` (32 long = 3.6 studs/s for 9 s) · `BellHands` · `CamBell`|
|caps|`SPY` (side to you, under the awning) `ELENA` `MarcoFrame` `CAP_PHONE` `CAP_WAIT` `CAP_LIST CAP_LIST2` `CAP_BOX CAP_BOX2` `STALL` `PIGEONS` `BUYER` `SWEEPER` `STOP` `BENCH BENCH2` `WALKER` `TABLE` · the same places for Crowd (prefix `Sq`, attributes Who Body Cap Seat): `SqPhone1 2 SqStand1..4 SqSit1..4 SqWalkA1..2 B1..2 C1..7` = 13 people, with ELENA 14 · `SqExit1..5` `SqHide1..3` · `CamStall` `CamSpy`|
|seen|`SpyTurns` `CamPhoto` (his picture, awning in the upper corner) `SpyIn` (gone through the door)|
|run|`SpyBorn` (in the stair hut of R1) `SpyOut` · `Run1..Run26` (By, High, Stumble, Wait; `Call` on Run9 = he phones, end of the tin roof) · `M3_4 M3_5` pigeon loft · with bellMiss `M3_6` end of the tin roof, `M3_7` behind the chimney · `M3_4_Cover1` .. · `CableTop` `CableEnd` · `Back1..9`|
|hold|`SpyHang` (feet 24.4, hand on the edge at y 30) `Hold` `Pulled` `SpyUp` `SpySit` (at the pillar) `SpyDoor` `SpyGone` `UZI` `UziIn` `CapFalls` · `CamHold` `CamDoor` `CamYard`|

## Uses
`case` OPEN (hold 0.8) · `glass` `rifle` TAKE · `posts` READ (M3_POSTS) · `cable` CLIP ON · `grab` · `pull` (hold 1.2) · `uzi` TAKE · `book` READ (M3_BOOK, at the edge) · `phone` ANSWER

## Flags
`spydoor` stair hut on R1 · `awningdoor` door under the awning · `edge` the floor under Run26 breaks off · `stairdoor` UZI's door · `capDown` the red cap lies on the sandbags (take the flag away again: it is gone)

## Still open
- **The player on the cable:** the director has no word for it (line in CHANGES.md). Cable from (55.3,53.4,185.2) to (43,46.8,234.5), feet about 6.5 below, 38 wide, about 2.6 s.
- **The run is shorter than 70 s:** a perfect runner needs 22 s with the cable, the spy 29 s without his call. The call, the two men and mistakes must fill the rest; the sizes of the story allow no longer way.
- `CapFalls` and `Hold` were placed by eye and pictures, the scene itself was never played.

## Tests (`tests/`, engine, all passed 28 Dec)
- `player.lua` (play.py --client, 330 s, --quick): the real controller makes all 8 jumps when he presses 0.4 to 2.6 studs before the edge, 2 studs left and right of the middle; at 3.4 only G3, G4, G5 can miss. All 9 walkways bring him up. He walks the whole way and to every place he needs; the cable is only a put.
- `marks.lua` (--server): every mark on ground with room for a man (the 4 ROOM lines about TinRoof are the slope itself), no line from the nest to a lookout, the spy or anybody in the square is blocked.
- `spy.lua` (copy into tests/actors, run.py): the real spy runs Run1 to Run26 and never falls.
- Not tested: a phone, frame rate on a phone, the crowd, the mission, men shooting.
