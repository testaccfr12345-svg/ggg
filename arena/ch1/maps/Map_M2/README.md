# Map_M2: the salt warehouse at the docks (Mission 2, HIS GUNS)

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
|`DOCKROAD`|-30 .. 30|107.4 .. 130.8|0 .. 9|the road before the fence|
|`SALTYARD`|-40.5 .. 40.5|46.5 .. 105.6|0 .. 9|beat salt|
|`RAMP`|-26.5 .. -1.5|46.5 .. 66.8|0 .. 12|two boxes: the dock and the upper half of the belt, so both ways in count|
|`RAMP`|-31 .. -27|46 .. 68|5 .. 16|two boxes: the dock and the upper half of the belt, so both ways in count|
|`HALL`|-35 .. 35|-45 .. 44.8|4 .. 16.5|the whole floor, also the heap behind the hatch|
|`LOCKER`|21.4 .. 35|-44.9 .. -29.4|4 .. 12.5|the room|
|`STAIRS`|12.4 .. 22.9|-31 .. -14.2|4 .. 18|iron stairs with landing|
|`STAIRTOP`|6.7 .. 18.1|-35.9 .. -31|18 .. 27|before the office door (end of beat locker)|
|`GALLERY`|6.7 .. 11.3|-31 .. 37.6|18 .. 27|three boxes: catwalk C, S, W|
|`GALLERY`|-11.3 .. 6.7|33 .. 37.6|18 .. 27|three boxes: catwalk C, S, W|
|`GALLERY`|-11.3 .. -6.7|-20 .. 33|18 .. 27|three boxes: catwalk C, S, W|
|`OFFICE`|18.6 .. 35|-44.9 .. -31.5|18 .. 27|the room|
|`CAGE`|11.7 .. 35|19.2 .. 38.8|18 .. 27|the room|
|`LOOKOUT`|-11.3 .. -6.7|-20 .. 14|18 .. 27|north half of catwalk W: from here one sees the gate and the truck (start of scene night)|
|`GATE`|-7 .. 7|-45.9 .. -38|4 .. 14|inside of the gate|
|`QUAY`|-44 .. 58|-75.9 .. -46.6|4 .. 14|outside, up to the van|
|`VAN`|52 .. 61|-68 .. -51|4 .. 14|behind the back doors|
|`RADIO`|5 .. 23|-45 .. -14|4 .. 27|attribute Quiet 0.4: the nephew's radio covers steps on the iron stairs|
|`LANE1`|-31.3 .. -15.8|-20 .. 29|4 .. 16||
|`LANE2`|-7.5 .. 7.5|-20 .. 31|4 .. 16||
|`LANE3`|15.8 .. 31.3|-13 .. 31|4 .. 16||
|`BOARDS`|-10 .. 1|66 .. 107|0 .. 6|way 1 over the yard|
|`LOADER`|28 .. 40|52 .. 104|0 .. 9|way 2 behind the loader|

## Marks (the feet stand there, `look` = the point he looks at)
|Mark|x, y, z|look x, z|what|
|---|---|---|---|
|`PlayerStart`|2.6, 0, 118.5|-4, 60|beside the van, passenger door in his back|
|`FENCE`|-1.6, 0, 111.4|-6, 60|checkpoint, before the fence|
|`RAMP`|-12.4, 0, 69.4|-10, 46|checkpoint, at the foot of the ramp, behind the last pallet|
|`LOCKER`|23.2, 4, -35.6|30, -38|checkpoint, just inside the west door|
|`OFFICE`|9, 18, -34|17, -34|checkpoint, top of the iron stairs, before the office door|
|`CAGE`|9, 18, 27|20, 28|checkpoint, on the catwalk before cage door 1|
|`QUAY`|-3.4, 4, -41.6|6, -60|checkpoint, in the hall behind the west side of the gate|
|`HALLIN`|-10, 4, 42.3|-10, 20|just inside the only door|
|`VAN`|57, 4, -60|70, -60|behind the open back doors of the van|
|`VanSeat`|-1.4, 0, 126.9|-6, 60|passenger seat of the parked van (scene van_in): he looks over the fence at the lamp of the door|
|`VanOut`|2.4, 0, 126|-4, 60|where he stands after OPEN|
|`FenceWalk1`|24, 0, 104.4|0, 104.4|torch behind the fence in van_in: walks 1 > 2 (stops, turns to the van) > 3|
|`FenceWalk2`|1.5, 0, 104.4|-4, 122||
|`FenceWalk3`|-23, 0, 104.4|-40, 104||
|`GOYO`|-7.6, 0, 78.2|-5.4, 67|on the boards between heap 3 and 4, his back to you|
|`GOYO1`|-7.6, 0, 78.2|-5.4, 67|his boards, 1 to 4: next one after four strokes|
|`GOYO2`|-6.4, 0, 73.6|-5, 60||
|`GOYO3`|-5.4, 0, 69|-5, 50||
|`GOYO4`|-4.8, 0, 83.6|-8, 76||
|`M2_1`|21.4, 0, 84.4|8, 84|leans at the loader, beside its lamp|
|`M2_1_1`|21.4, 0, 84.4|8, 84|his round about heap 5: 1 to 6 and back, on salt|
|`M2_1_2`|16.4, 0, 73|20, 50||
|`M2_1_3`|12, 0, 60.5|4, 56||
|`M2_1_4`|20, 0, 49.6|40, 49||
|`M2_1_5`|33, 0, 60|34, 90||
|`M2_1_6`|24.4, 0, 68.2|16, 80||
|`M2_2`|-11.4, 4, 48.8|-9, 70|under the lamp before the only door|
|`M2_2_1`|-6.2, 4, 48.8|4, 70|other end of the dock|
|`RampSwitch`|-24.5, 0, 48.6|-24.5, 40|where he works on the switch, 4 s, back to the yard|
|`RampWait`|-24.4, 0, 60.4|-24.5, 48|where you wait for him, behind the tall sack stack|
|`M2_3`|-25.4, 4, 18|-22, 17|scene rifles: he and M2_5 stand together at the near end of lane 1 (seen from the door, 29 studs)|
|`M2_5`|-22.2, 4, 16.8|-25.4, 18|scene rifles, face to face with M2_3|
|`M2_3_1`|-23.8, 4, 15.5|-23.8, -20|lane 1 afterwards: 1 > 2 > 3 > 4 > 1, 33 studs there|
|`M2_3_2`|-22.8, 4, 1|-23.8, -20||
|`M2_3_3`|-24.8, 4, -16.5|-18, -30||
|`M2_3_4`|-23.4, 4, -2|-23.8, 30||
|`M2_5_1`|-11.8, 4, 6.3|0, 6.3|goes through the gap to lane 2: 1, then 2 > 3 > 4 > 5 and back|
|`M2_5_2`|-1.2, 4, 9|0, 30||
|`M2_5_3`|0.4, 4, 28.5|10, 40||
|`M2_5_4`|-0.6, 4, -4|0, -30||
|`M2_5_5`|0.2, 4, -17.5|6, -40||
|`M2_4`|23.6, 4, -13|24, 20|lane 3 under the camera; round 1 > 2 (his lamp) > 3 and back, 30 studs|
|`M2_4_1`|23.6, 4, -13|24, 20||
|`M2_4_2`|23.4, 4, 2|23, 40||
|`M2_4_3`|24, 4, 17|20, 45||
|`LampWork1`|-23.2, 4, 1.8|-23.6, -9|where a man stands under lamp lane1, lane2, lane3 (LampWork1 to 3)|
|`LampWork2`|-0.2, 4, -3.2|-0.6, -14||
|`LampWork3`|24, 4, -0.2|23.6, -11||
|`LampWorkStairs`|8.5, 4, -18|0, -17|where M2_6 stands at the broken stair lamp: his back to the steps|
|`M2_6`|15.2, 8, -17.1|24, -14|landing of the iron stairs (y 8); M2_6_1 = there, M2_6_2 = foot of the steps, six steps|
|`M2_6_1`|15.2, 8, -17.1|24, -14||
|`M2_6_2`|25, 4, -17.2|24, 0||
|`BeltTop`|-29, 11.2, 42.8|-26, 0|second way in: top of the salt heap behind the hatch|
|`CONTA`|23.9, 18, -37.2|40, -37.2|Seat. On the chair, back to both doors|
|`ContaStand`|24.4, 18, -40.6|30, -39|beside the chair, on his feet|
|`ContaCase`|26.4, 18, -41.8|26.6, -44|at the grey case on the floor (flag `case`: it lies open on the desk)|
|`ContaKnock`|20.3, 18, -41.8|17, -41.8|at the thin wall, to knock and to go out by the nephew's door|
|`NEPHEW`|15.6, 18, -43.2|14.9, -38|Seat. In his room|
|`NephewFeet`|16.8, 18, -41.8|19, -41.8|right behind the thin door: his two feet stand in the light under it|
|`ScenePlayer`|32, 18, -40.4|23.9, -37.4|best place for scene conta: opposite him, lamp between you, the light under the door behind him|
|`Leave1`|15.4, 18, -39.2|14.2, -30|way of Conta and the nephew: 1 nephew's room > 2 top of the stairs > 3 landing > 4 foot > 5 > 6 > Pass1|
|`Leave2`|14.8, 18, -33.7|15.2, -20||
|`Leave3`|15.2, 8, -17.1|24, -17.1||
|`Leave4`|25.4, 4, -17.2|25, -26||
|`Leave5`|18.6, 4, -26.5|0, -32||
|`Leave6`|5.6, 4, -31.6|0, -44||
|`Lookout`|-9, 18, -8|-1, -46|best view for scene night: open gate, truck, the light they cross|
|`Pass1`|1.6, 4, -39.5|-1, -50|Pass1 to 5: through the gate, past the two men, along the wall, away in the fog behind the van|
|`Pass2`|-1, 4, -47.6|0, -50||
|`Pass3`|6, 4, -49.8|40, -49.8||
|`Pass4`|28.4, 4, -51.6|60, -55||
|`Pass5`|62, 4, -54.4|90, -54.4||
|`Loud1`|-27, 4, -49.4|-27, -40||
|`Loud2`|-23.6, 4, -49|-27, -44||
|`LoudIn1`|-27, 4, -40.6|-10, -20||
|`LoudIn2`|-24.4, 4, -37.6|0, -20||
|`M2_7`|3.2, 4, -48.4|-2, -30|in the open gate beside the truck, looks at who comes out|
|`M2_8`|8.4, 4, -42.8|8.4, -50|at the main switch, right of the gate|
|`M2_7In`|-2.6, 4, -40.6|-6, -10|where they come to with the rifle up (M2_7In, M2_8In)|
|`M2_8In`|3.4, 4, -33.6|0, 0||
|`M2_9`|1.6, 4, -61.2|-2, -46|behind the tail of the truck|
|`M2_10`|28.2, 4, -58.6|0, -50|behind the front of the truck; M2_10_1 = water side|
|`M2_10_1`|21, 4, -66.4|0, -66||
|`M2_11`|40, 4, -48.6|0, -49|comes along the wall; M2_11_1 = nearer|
|`M2_11_1`|29.4, 4, -50.6|0, -49||
|`M2_12`|43.6, 4, -48.9|0, -50|at the pallets by the wall; M2_12_1 = second place|
|`M2_12_1`|41.4, 4, -54.4|0, -52||
|`CarOut1`|38.6, 4, -58.6|10, -56|doors of the car (heldRing); M2_13, M2_14 = their cover|
|`CarOut2`|38.6, 4, -65.4|10, -66||
|`M2_13`|36.6, 4, -61.4|0, -60||
|`M2_14`|36.4, 4, -67.6|0, -68||
|`M2_15`|5.6, 4, -23.6|0, -45|memoRan: they come out of the hall behind you (M2_15, M2_16)|
|`M2_16`|-3.4, 4, -16.5|0, -45||
|`CamVanBack`|62.5, 4.7, -60|0, -30|film: in the van, looks back at the hall|
|`CamBlast`|150, 4.7, -60|20, -30|film: 150 studs away, hall in the picture|
|`CamRed`|219, 4.9, -60|240, -60.5|film: before the red light at the empty crossing|

## Rounds (length on the ground, seconds at 3 studs/s without stops)
|Man|marks|studs|s|what|
|---|---|---|---|---|
|M2_1|M2_1_1 > M2_1_2 > M2_1_3 > M2_1_4 > M2_1_5 > M2_1_6 > M2_1_1|84|28|round heap 5; before it 14 s at the loader|
|M2_3|M2_3_1 > M2_3_2 > M2_3_3 > M2_3_4 > M2_3_1|64|21|lane 1 there and back|
|M2_5|M2_5_2 > M2_5_3 > M2_5_4 > M2_5_5 > M2_5_2|92|31|lane 2; stands at M2_5_3 or M2_5_5, back to lane 1|
|M2_4|M2_4_1 > M2_4_2 > M2_4_3 > M2_4_2 > M2_4_1|60|20|lane 3; stands under his lamp at M2_4_2|
|M2_6|M2_6_1 > M2_6_2 > M2_6_1|21|7|landing, foot, landing|
|Conta, nephew|Leave1 > Leave2 > Leave3 > Leave4 > Leave5 > Leave6 > Pass1 > Pass2 > Pass3 > Pass4 > Pass5|142|47|from the thin door into the fog|

## Uses (verbs are a first try, data of the mission wins)
|Use|x, y, z|attributes|
|---|---|---|
|`vandooropen`|0.9, 5.4, 126.4|Verb OPEN · Reach 6|
|`sticker`|-2.6, 6, 124.3|Verb LOOK · Reach 5 · Seated True|
|`fence`|-1.8, 3.4, 107|Verb CUT · Hold 1.5 · Flag fence · Reach 6|
|`switch`|-24.5, 4.2, 46.7|Verb PRESS · Again True · Reach 6|
|`rampdoor`|-8.4, 7.4, 45.9|Verb OPEN · Flag rampdoor · Toggle True · VerbOn CLOSE · Reach 6|
|`cord1`|-22.82, 9, 3|Verb PULL · Again True · Reach 4.5|
|`cord2`|0.18, 9, -2|Verb PULL · Again True · Reach 4.5|
|`cord3`|24.38, 9, 1|Verb PULL · Again True · Reach 4.5|
|`crate`|12.8, 6.1, -38.3|Verb OPEN · Hold 1.0 · Flag crate · Reach 6.5|
|`lockerW`|20.8, 7.4, -34.2|Verb OPEN · Flag lockerW · Toggle True · VerbOn CLOSE|
|`lockerS`|24.2, 7.4, -28.9|Verb OPEN · Flag lockerS · Toggle True · VerbOn CLOSE|
|`pistol`|33, 8, -36.8|Verb TAKE · Reach 6|
|`boots`|20.5, 9, -39.6|Verb READ · Reach 6|
|`office`|18.2, 21.4, -35.2|Verb OPEN · Flag office · Reach 6|
|`put_down`|27.6, 21.12, -39|Verb PUT DOWN · Reach 7|
|`receiver`|28.8, 21.32, -39.4|Verb HOLD · Reach 7|
|`envelope`|29, 21.12, -36.8|Verb TAKE · Label ENVELOPE · Reach 7|
|`list`|27.4, 21.02, -37.2|Verb READ · Reach 7|
|`cage`|11.4, 21.4, 24.2|Verb OPEN · Flag cage · Reach 6.5|
|`charge1`|21.6, 19.9, 23.8|Verb HOLD · Hold 1.5 · Reach 6|
|`charge2`|30.4, 19.9, 28|Verb HOLD · Hold 1.5 · Reach 6|
|`charge3`|24.2, 19.9, 34|Verb HOLD · Hold 1.5 · Reach 6|
|`ak`|30.2, 20.6, 20.6|Verb TAKE · Reach 6.5|
|`climb`|59.8, 8, -60|Verb CLIMB IN · Reach 7|
|`pulldoor`|60.6, 9, -60|Verb PULL · Hold 1.4 · Reach 8|

## Flags the map answers to
|Flag|what happens|
|---|---|
|`fence`|the cut wire swings open|
|`rampdoor`|the only door|
|`dark_ramp` `dark_lane1` `dark_lane2` `dark_lane3` `dark_stairs`|`power ramp, off` ..: that lamp is out|
|`broke_<lamp>`|a lamp that was shot: ramp lane1 lane2 lane3 stairs|
|`lockerW` `lockerS`|doors of the locker room|
|`crate`|lid of crate 9 goes up|
|`office`|door of the office|
|`nephew` `nephewout`|thin door to the office, his door to the stairs|
|`put_down`|Tito's phone lies on the desk|
|`case`|the grey case stands open on the desk|
|`cage`|both cage doors AND the wire door at the foot of the far stairs|
|`charge1` `charge2` `charge3`|the charge sticks on the crate, red light|
|`gate`|the gate to the quay rolls up (shut until scene night, a strip of light lies under it)|
|`power_all`|the big lever goes down, six cold lamps under the roof|

Items that go away when their use was used: `pistol` `ak` `envelope`. Vehicle `Van` (parts as `Drive` wants them, back doors `DoorRL` `DoorRR`). Guard camera `lane3cam` (group hall).

## Lamps
|Lamp|zone|x, y, z|seen within|flag|
|---|---|---|---|---|
|`ramp`|ramp|-10, 12.4, 49|10.5||
|`lane1`|lane1|-23.6, 14.9, 3|10.5||
|`lane2`|lane2|-0.6, 14.9, -2|10.5||
|`lane3`|lane3|23.6, 14.9, 1|10.5||
|`stairs`|stairs|8.9, 15.3, -17.4|11.5||
|`locker`|locker|28, 12.6, -37|9||
|`desk`|office|28.25, 22.32, -34.95|6||
|`office`|office|25.5, 26.6, -38|10||
|`nephew`|nephew|14.2, 26.4, -40.6|0||
|`cage`|cage|23, 26.4, 29|11||
|`loader`|loader|23.6, 8.8, 76.6|-||
|`road`|road|-26, 20.9, 111|18||
|`quay1`|quay|-9, 22, -46.6|20||
|`quay2`|quay|34, 22, -46.6|20||
|`truck`|truck|3.4, 8.4, -57.6|8||
|`big1`|big|-23.6, 26.8, 20|17|power_all|
|`big2`|big|0, 26.8, 12|17|power_all|
|`big3`|big|-23.6, 26.8, -14|17|power_all|
|`big4`|big|0, 26.8, -13|17|power_all|
|`big5`|big|0, 26.8, -35|17|power_all|
|`big6`|big|24, 26.8, -14|17|power_all|
|`moon1`|moon|-23.5, 31.087, 14|0||
|`moon2`|moon|-23.5, 31.087, -17|0||
|`moon3`|moon|-5, 33.695, 21|0||
|`moon4`|moon|4.6, 33.751, -36|0||

## Ways of vehicles (folder Paths)
- `vanleave`: (-3, 0, 130.6) > (-3, 0, 122) > (1.5, 0, 115.6) > (11, 0, 113.4) > (40, 0, 113.4) > (118, 0, 113.4)
- `vanwait`: (150, 4, -60) > (140, 4, -60)
- `vanquay`: (40, 4, -60) > (69.4, 4, -60)
- `vanout`: (69.4, 4, -60) > (90, 4, -60) > (130, 4, -60.5) > (180, 4, -61) > (224, 4, -61)
- `carin`: (190, 4, -66) > (120, 4, -67) > (88, 4, -68) > (60, 4, -66.6) > (45, 4, -64)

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
