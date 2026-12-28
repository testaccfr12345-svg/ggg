# Map_M3: HIS EYES (grey map after ORDERS.md, longer run since 22:22, 28 Dec 2026)

‼️ LEADER, SAVE MODE: read the last chapter of ORDERS.md now (one simple look pass, no polish rounds). Delete this line then.
## NEW for the mission: the run is longer (28 Dec, 22:22)
Up to the cable everything is as it was. Behind it lies a loop: 783 studs in all, 10 gaps + cable + plank.
1. `Run1..Run51` (was 26). Run1 to Run18 stand where they stood. `Call` is still on Run9. Take the last number from the map.
2. **R1 to R12** (was R9), `Back1..Back12`. The cable still lands on R6. **M3.lua counts only `for n = 1, 9`: please 12**, else a fall on R10 to R12 puts him back to R9.
3. Marks of the run can have the attribute **`Sets` = name of a flag**: set it when he reaches the mark (`reached:SPY:Run<n>`). Four of them: `doorshut1 doorshut2 doorshut3` (people pull their doors shut in front of him, Run21 22 23), `shedflap` (Run42: he pulls the post away, the tin falls and shuts the middle). **Take all four away when the beat `run` begins again.** If they are never set nobody is stuck.
4. Please `hub().order("SPY", "escape", from, { near = 30, speed = 23 })`: tried, he stays 13 to 58 studs ahead of a normal player. Without it you run past him.
5. "More than 70 behind for 6 s": a clumsy player (6 falls) is 81 to 100 behind for about 5 s on the cable. Please 90, or do not count while he hangs on the strap.
6. Nobody new has to be placed. No new checkpoint: from CABLE on it is 27 s without a mistake. If you want one: `Back9`.
7. `bellMiss`, SHELL, YARD, DOOR, all cameras, all uses, LAUNDRY, SQUARE, FAR: unchanged.

**Times, real controller in the engine (cable counted as 3.2 s):** perfect 41.2 s · normal (0.3 s at every turn, 2 falls) 55.9 s · clumsy (0.45 s, 6 falls) 69.9 s. The two men come on top. The spy alone, you 24 behind him: 50.3 s, never longer than 0.4 s behind something.

## The four new places (pictures: `grey_loop.jpg`)
|Where|What|Why here|
|---|---|---|
|R7 (roof 38, corridor 28)|Roof door that stands open, stairs down, a corridor over the lane and round a corner, out of a window. Sheets hang inside, three doors are pulled shut one after the other, sun falls through an air shaft on the corner|It rained in the night, so the whole floor has its washing inside. Nobody wants to have seen anything|
|R8 (28, tiles up to 42)|He turns back along the next street. On the left lie the roofs you came over, straight on the sheets of LAUNDRY. At the end a chair that looks at LAUNDRY, 11 strokes on the wall|HIS EYES: he runs through his own post|
|R9 (40)|Bath tubs with beans, over them or round them. Then a table laid for the whole house: over the table and off its end across the gap, or along its sides|Sunday, ten past twelve, they are not back from church|
|R10 (38)|Sheds right across the roof. He pulls the post away, the tin shuts the middle: right over the low shed (a board leads up), left through the washing. Both work, both are as long|Roofs in this quarter are patched with a sheet and a stick|

![top view](topview.png)

Right in the picture = +z (the way of the run), up = +x. Red line = the way of the spy, yellow = his awning. Places: `grey_8places.jpg` (old, still true), `grey_loop.jpg` (new).
`layout.py` holds every measure, writes `layout.json` (read by `build/53_map_m3.lua`), checks jumps and sight lines without the engine and draws the top view. Change a number there, run it, build. Never edit `layout.json`.
Build: `python3 tools/build.py OUT.rbxl --map Map_M3`. Looks: table `LOOK` at the top of the build step, every part has the attribute `Look` = its name there. Sheets have `Cloth`, the bell has `Bell`: the final look moves them.

The way over the roofs needs no words: a board of worn wood lies on every edge you jump from and land on, and the bare fifth-floor posts of the SHELL stand over the roofs from the start of the run.

## Areas
|Area|x, z, floor y|For|
|---|---|---|
|LAUNDRY|-25..25, 0..40, 40|beats 3.1 to 3.5. Way out: opening in the east wall, z 11..25|
|SQUARE|-66..54, -120..-30, 0|only seen|
|FAR1 bank · FAR2 hotel · FAR3 theater|middle (-121,-115,50) · (-15,-190,56) · (148,-158,54)|man 161 · 186 · 202 to 224 away, sky behind each|
|RUN|26..70, 8..316 and 70..140, 102..304|the whole chase|
|R1 .. R12|one per roof (R7 and R8 have two boxes)|R1 R2 pigeons, R3 R4 tin, R5 R6 cable, R7 corridor, R8 back, R9 table, R10 sheds, R11 plank, R12 last roof. The last one he entered = `Back<n>` after a fall|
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
|G7|R8 (42) > R9, to +x|8|2|6 lower|
|G8|R9 > R10, from the table 5 down|7|2|6 lower|
|G9|R10 > R11, to -x|7|0|6 lower|
|plank|R11 > R12, to -x, 2.4 wide|12|0|6 lower|
|G10|R12 > SHELL|10|8|3 lower|

Every walkway has stairs up to the NEXT roof (about 1.2 s of climbing, 2 to 3 s with the fall). No fall onto them hurts (worked out: at most 15.5 studs, 16 are free).

## Marks (lower side = ground, look along -Z; with attribute `Camera` = an eye, `Fov` = its angle)
|Beat|Marks|
|---|---|
|Checkpoints|`CASE` (= PlayerStart, stair door) `BELL` `RUN` `CABLE` (R6, behind the cable) `SHELL` `END`|
|case, three, bell|`Nest` (= BELL; the wall is 1.5 high here, else 3.2) · `M3_1` (crate, Seat 1.5) · `M3_2` (stands where the T of HOTEL fell down), `M3_2_Sit` · `M3_3` <-> `M3_3b` (32 long = 3.6 studs/s for 9 s) · `BellHands` · `CamBell`|
|caps|`SPY` (side to you, under the awning) `ELENA` `MarcoFrame` `CAP_PHONE` `CAP_WAIT` `CAP_LIST CAP_LIST2` `CAP_BOX CAP_BOX2` `STALL` `PIGEONS` `BUYER` `SWEEPER` `STOP` `BENCH BENCH2` `WALKER` `TABLE` · the same places for Crowd (prefix `Sq`, attributes Who Body Cap Seat): `SqPhone1 2 SqStand1..4 SqSit1..4 SqWalkA1..2 B1..2 C1..7` = 13 people, with ELENA 14 · `SqExit1..5` `SqHide1..3` · `CamStall` `CamSpy`|
|seen|`SpyTurns` `CamPhoto` (his picture, awning in the upper corner) `SpyIn` (gone through the door)|
|run|`SpyBorn` (in the stair hut of R1) `SpyOut` · `Run1..Run51` (By, High, Stumble, Wait, Sets; `Call` on Run9 = he phones, end of the tin roof) · `M3_4 M3_5` pigeon loft · with bellMiss `M3_6` end of the tin roof, `M3_7` behind the chimney · `M3_4_Cover1` .. · `CableTop` `CableEnd` · `Back1..12`|
|hold|`SpyHang` (feet 24.4, hand on the edge at y 30) `Hold` `Pulled` `SpyUp` `SpySit` (at the pillar) `SpyDoor` `SpyGone` `UZI` `UziIn` `CapFalls` · `CamHold` `CamDoor` `CamYard`|

## Uses
`case` OPEN (hold 0.8) · `glass` `rifle` TAKE · `posts` READ (M3_POSTS) · `cable` CLIP ON · `grab` · `pull` (hold 1.2) · `uzi` TAKE · `book` READ (M3_BOOK, at the edge) · `phone` ANSWER

## Flags
`doorshut1..3` `shedflap` (see above) · `spydoor` stair hut on R1 · `awningdoor` door under the awning · `edge` the floor under Run26 breaks off · `stairdoor` UZI's door · `capDown` the red cap lies on the sandbags (take the flag away again: it is gone)

## Still open
- **The player on the cable:** the director has no word for it (line in CHANGES.md). Cable from (55.3,53.4,185.2) to (43,46.8,234.5), feet about 6.5 below, 38 wide, about 2.6 s.
- A bot without any mistake passes the spy on the tin roof and is 20 to 55 ahead of him until SHELL (it was so before the loop too): he brakes at every corner. Line in CHANGES.md for ACTORS.
- The corridor has no lamp yet, only the light of door, shaft and window: dark but readable. For the look.
- `CapFalls` and `Hold` were placed by eye and pictures, the scene itself was never played.

## Tests (`tests/`, engine, all passed 28 Dec, 22:20)
Place: `tools/build.py A.rbxl --map Map_M3`.
- `player.lua` with `flags.lua` (play.py A.rbxl --quick --client player.lua --server flags.lua --secs 500; `shared.only = "jumps" | "run" | "way"` in front = one part, 70 to 300 s): all 10 jumps, 0.4 to 2.6 studs before the edge, 2 studs left and right (at 3.4 only G3, G4, G5 can miss). All 11 walkways bring him up in 1.0 to 1.5 s. The three times above. Both ways round the tin, round the garden, along the table, the window without a jump. Four short cuts that must stay shut are shut. The cable is only a put.
- `chase.py A.rbxl normal` (or perfect, clumsy): the real spy runs in front of the real controller, prints how far you are behind.
- `marks.lua` (--server): ground and room under every mark (the 4 ROOM lines about TinRoof are the slope itself), nothing hides a lookout or the square from the nest.
- `spy.lua` (copy into tests/actors, run.py): the real spy runs Run1 to Run51, never falls, how long he is hidden.
- Not tested: a phone, its frame rate, the crowd, the mission on the new way, men shooting, the look of the tin and the doors while they move in a real chase.

## The look (LOOK step, 28 Dec, 22:55, one pass)
`make/dress.py` (+ `dress_city.py dress_square.py dress_roofs.py`, tools `lib.py`) reads `layout.json`, writes `dress.json` and the corners of `M3_Dress.fbx`: 553 merged meshes, one per picture set and quarter of 130 studs. After every change of `layout.py`:
1. `python make/dress.py WORK` (numpy, pillow, scipy; exit code 3 = it made lighter models, run it again) 2. `BL/python make/fbx.py WORK/dress.npz WORK/M3_Dress.fbx` (Blender's python) 3. `tools/assets.py add WORK/M3_Dress.fbx` 4. build. All four, else the step stops with "do not fit".
- `hide` = boxes of layout.json that stay as invisible bodies, a finished model stands in their place. `solids` = more bodies. Marks, areas, uses, flags, names: unchanged. `Run9` has `Stop = 4`, `Hold = "phone"`.
- What hangs in the wind has the attribute `Gust` ("sheet", "swing"). Not `Wind`: Props wants a number there.
- Things that tell: strokes for paid Fridays at the shop doors (one shop stopped at 7), iron glasses over the square that look at LAUNDRY, two cups at the bus stop, at the list chair and at his post on R8, one place at the table of R9 that is not laid.
