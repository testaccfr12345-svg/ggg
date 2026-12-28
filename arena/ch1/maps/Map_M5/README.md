# Map_M5: the print shop of Elena and Daniel, now Vargo's money house (Mission 5)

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
|---|---|
|`wiped`|white paint gone, DANIEL & ELENA is seen|
|`backdoor`|back door open (set it after `pick:lock`)|
|`skylight`|roof window open|
|`door_corr door_press door_store`|the inner doors|
|`hack_cam1 hack_cam2`|cameras stand still (`hack:box`)|
|`press`|the press runs. While it is set a step in PRESSROOM is heard 0.35 as far|
|`safe`|safe open, `gun` `book` `envelope` `bag1..3` can be used|
|`dark_house`|**power cut**: all lamps of zone `house` out, the lever of the main switch falls. Say `power house off`. Hanging lamp (zone `lamp`), yard, street and three moon lamps stay|
|`alarm`|**alarm**: five red lamps (they have batteries: also in the dark)|
|`yarddoor`|bar down, steel door STAIRS to BACKYARD open|
|`short`|bar down, door COUNTING to PRESSROOM open|
|`door_paper`|men come out of PAPER|
|`door_west`|men come through the west door of the yard|

**Hanging lamp:** `Lights.Lamp_PL`, pivot = hook under the beam (8, 24.7, -43), 12 long, glass 6.7 over the floor, attribute `Swing` = 1.85 (to and fro). Turning the whole model round its pivot moves shade, glass and light together. The mission swings it (`M5_Data.lamp`).
**Van:** `Moving.Van`, stands at the start in the side street. `vanGate` = its place in the gate (back to the yard): put it at the END of that way while the film of the switch runs, do not drive it. `vanOut` = drive: side street up, left into the front street, past the white front on the driver's side. Seats: SeatD, SeatP, SeatBack, StandBack.
**After the wrong number:** Extra1 (from FRONT), Extra2 (from PAPER).

## Areas (folder Areas)
|Area|x|z|y|What|
|---|---|---|---|---|
|BACKYARD|-20 to 20|1 to 31|0 to 9|the yard, 40 x 30|
|GATE|21 to 46|8 to 56|0 to 9|side street with the van, start|
|PORCH|-4.5 to 9.5|1 to 6.5|6 to 14|in front of the back door and the name|
|ROOF|-22 to 20|-24 to 0|18 to 27|over COUNTING and STAIRS|
|COUNTING|-21 to 9|-24 to 0|6 to 16.5|30 x 24|
|CORRIDOR|-30 to -22|-69 to -19|6 to 16|8 x 50|
|FRONT|-21 to -13|-78 to -62|6 to 16|behind the corner: old shop hall, M5_4 comes from here|
|PRESSROOM|-20 to 20|-61 to -25|6 to 24|40 x 36 x 20. While the press runs a step is heard only 0.35 as far|
|LAMPLIGHT|0 to 17|-52 to -35|6 to 15|the free floor under the hanging lamp|
|STORE|-12 to 4|-78 to -62|6 to 16|16 x 16|
|PAPER|5 to 20|-78 to -62|6 to 16|closed paper room, men wait here|
|STAIRS|10 to 20|-24 to 0|0 to 16|10 x 24, down to BACKYARD|
|VANBACK|10.5 to 15.5|19.5 to 26.5|0 to 8|behind the open van, when it stands in the gate|

## Checkpoints
|Mark|x y z|looks at x z|What|
|---|---|---|---|
|NAIL|24.4 0 27.4|5 0|checkpoint 5.1, start: you got out of the van, gate and lit house in front|
|EYES|-23.6 6 -21.7|-26 -40|checkpoint 5.3: corridor, hidden from camera 1|
|SAFE|-4 6 -65|-4 -76|checkpoint 5.5: in STORE, safe in front|
|LAMP|-4 6 -58.6|8 -43|checkpoint 5.7: out of STORE with bag 1, press between you and the switch|
|BAG1|-7.6 6 -69|-4 -62|checkpoint 5.8, first bag: STORE, way out in front|
|BAG2|-7.6 6 -67|-4 -62|checkpoint 5.8, second bag|
|BAG3|-7.6 6 -71|-4 -62|checkpoint 5.8, third bag|
|RUN|11.6 0 23|24 23|checkpoint 5.9: at the open back doors of the van|

## Men and their rounds (mark = id of the man)
|Mark|x y z|looks at x z|What|
|---|---|---|---|
|M5_1|-10 0 21.6|-21 26|G, yard, his back to the gate, looks at the west door · Patrol=M5_1 M5_1_1 M5_1_2 M5_1_3|
|M5_1_1|-16.5 0 7.6|-4 8|round of M5_1: foot of the porch steps|
|M5_1_2|8.6 0 11|15 0|round of M5_1: under the porch lamp|
|M5_1_3|-3 0 21|-10 30|round of M5_1: skip|
|COUNTER_M|1.5 7.6 -20.4|1.5 -16|seat (middle of the seat) behind table A, faces the back door · Seat=yes|
|COUNTER_F|1.5 7.6 -5.1|1.5 -9|seat at table B, her back to the back door · Seat=yes|
|M5_2|-16.8 6 -20.8|-21 -9|S, between table A and the corridor door · Patrol=M5_2 M5_2_1 M5_2_2|
|M5_2_1|-4 6 -21.6|1 -17|round of M5_2: behind COUNTER_M|
|M5_2_2|-11.8 6 -21.4|-17 -10|round of M5_2: end of the rack, looks away|
|M5_3|-26 6 -58|-26 -30|G, corridor · Patrol=M5_3 M5_3_1|
|M5_3_1|-26 6 -34|-26 -24|round of M5_3: turns here, 5 studs before the reams that hide you|
|M5_4|-17 6 -73|-17 -78|G, in the hall behind the corner · Patrol=M5_4 M5_4_1 M5_4_2|
|M5_4_1|-24 6 -65.6|-26 -50|M5_4 comes round the corner|
|M5_4_2|-26 6 -51.5|-26 -40|M5_4 goes on to the press door|
|M5_5|11 6 -31|2 -44|S, pressroom, watches the press · Patrol=M5_5 M5_5_1 M5_5_2|
|M5_5_1|12.6 6 -55|12.6 -61|round of M5_5: north end|
|M5_5_2|2 6 -55.4|-10 -57|round of M5_5: at the store door|
|BIGMAN|7 6 -27.4|7 -25|at the main switch, back to you|
|M5_6|12.5 6 -66|12.5 -60|S, first bag, out of PAPER (door_paper)|
|M5_7|-28 0 26.2|-20 26.2|S, first bag, yard west door (door_west)|
|M5_8|-17 6 -67|-22 -66|S, second bag, round the corner of the corridor|
|M5_9|5 6 -11.4|0 -24|S, second bag, through COUNTING (short)|
|M5_10|12.5 6 -70|12.5 -60|HEAVY, third bag, out of PAPER|
|M5_11|-31 0 26.2|-20 26.2|HEAVY, third bag, yard west door|
|Extra1|-17 6 -75.4|-17 -62|S, if you say the wrong number (1 of 2)|
|Extra2|17 6 -66|12.5 -60|S, wrong number (2 of 2)|

## Other places
|Mark|x y z|looks at x z|What|
|---|---|---|---|
|Gate|18 0 23|5 0|first step into the yard|
|PipeFoot|18.6 0 4|19 0|where you climb (use pipe)|
|PipeTop|17.4 18 -3|-8 -12|roof end of the pipe: place him here|
|SkylightEdge|-3 18 -12|-8 -12|beside the skylight|
|SkylightDrop|-8 9.2 -12|1 -17|on the paper bale, if the drop is done with place|
|InsideDoor|5.2 6 -3|-17 -20|first step into COUNTING by the DOOR way|
|Press|1 6 -44|-5 -44|at the starter of the press|
|PressLook|3.4 6 -41|-19 -54|where she stops: turn and see nobody|
|SafeKneel|-4 6 -72.6|-4 -78|in front of the dial|
|PhoneStand|1.4 6 -70|4 -70|at the wall phone|
|Load|12.6 0 23|24 23|bag into the van|
|BigLamp|9.6 6 -40.6|-2 -54|he pushes the lamp here|
|Big4|4.6 6 -46|-3 -58|four studs from BigYou after the TAP TAP|
|BigYou|1.8 6 -49|8 -43|where you stand when the lamp swings|
|BigWalk1|3 6 -36|8 -43|round the lamp and the press, places he fights from|
|BigWalk2|13 6 -37|8 -43|round the lamp and the press, places he fights from|
|BigWalk3|14 6 -48.5|8 -43|round the lamp and the press, places he fights from|
|BigWalk4|1.5 6 -52|8 -43|round the lamp and the press, places he fights from|
|BigWalk5|-14 6 -56|8 -43|round the lamp and the press, places he fights from|
|BigWalk6|-11.8 6 -35|8 -43|round the lamp and the press, places he fights from|
|WestIn|-17.4 0 26.2|10 20|reinforcement: first place in the yard|
|PaperIn|12.5 6 -58|6 -44|reinforcement: first place in PRESSROOM|
|ShortIn|0.8 6 -27|0 -40|reinforcement: first place out of COUNTING|
|CorridorIn|-18.4 6 -53.8|-4 -58|reinforcement: first place out of the corridor|
|CoverYard1|3 0 18|3 0|cover: behind the bales|
|CoverYard2|-11.3 0 21|0 8|cover: behind the pallets|
|CoverPorch|6 6 4.6|8 23|cover: over the boards of the rail|
|CoverPress1|7.2 6 -59.7|8 -40|cover: behind pallet NE|
|CoverPress2|4.4 6 -27.2|4 -44|cover: behind the stone table|
|CoverPress3|17.6 6 -39.6|8 -52|cover: behind pallet E|
|CoverStairsTop|16.4 6 -22|15 -5|cover: head of the stairs|
|CoverStairsFoot|13.8 0 -2.5|15 -20|cover: foot of the stairs|
|Niche|-23.1 6 -42.4|-26 -56|stand still here when she stops talking: the lockers hide you from M5_4|
|RosaBags|13.2 0 18.2|14 4|Rosa beside the open back of the van while the bags come|
|ROSA|22.6 0 33.2|21 23|Rosa beside her van at the start, if she gets out|

## Camera places (attributes At, LookAt, Fov)
|Mark|At|LookAt|Fov|What|
|---|---|---|---|---|
|CamStart|25 5 29|2 8 0|70|start: gate, lit porch, press windows over the roof|
|CamName|4.4 10.8 11.4|-3.6 9.4 1|60|the name under the paint|
|CamRoof|17 23 -3|-9 17 -14|70|roof, skylight, press windows|
|CamCounting|6.6 11 -1.4|-12 8 -19|70|COUNTING from the back door|
|CamCorridor|-24.6 10.6 -20.4|-26 9 -62|70|corridor|
|CamPress|-19 11 -54|8 9.5 -40|70|PRESSROOM from the corridor door|
|CamSwitch|4.6 10.6 -27.6|7.4 10.6 -25.2|45|film: the big hand on the switch|
|CamLamp|1.8 10.5 -51|10 9 -39|70|film: he pushes the lamp|
|CamStore|2.6 10.8 -63.2|-6 8 -76|70|STORE, safe|
|CamCalendar|-3.6 9.6 -72.4|1.2 10.4 -62|60|you turn: nobody, only the calendar|
|CamStairs|15.6 10.8 -23|14.6 1.5 4|70|down the stairs into the yard|
|CamVan|4 5 28|16 4 14|70|bags to the van|
|CamFront|-2 12 -101|-8 14 -79|70|white street front out of the van|

## Uses (folder Uses, event `use:<id>`)
|Id|at|Attributes|What|
|---|---|---|---|
|wipe|-1.6 9.4 1.3|Verb=WIPE Hold=2.5 Flag=wiped Reach=6|wipes the paint away, DANIEL & ELENA|
|nail|2.5 10.2 1.2|Verb=TOUCH Label=THE NAIL|the nail where the key hung|
|lock|3.5 9.3 1|Verb=PICK Label=THE LOCK Need=!backdoor|back door, three pins (DOOR way). Then: flag backdoor|
|pipe|19 3.6 1.8|Verb=CLIMB Hold=0.8 Reach=6|ROOF way: then place PipeTop|
|pipedown|18.8 19.6 -0.6|Verb=CLIMB DOWN Hold=0.8 Again=yes|back down: then place PipeFoot|
|skylight|-5.4 19 -12|Verb=OPEN Label=SKYLIGHT Hold=0.8 Flag=skylight|opens it, the paper bale lies 9 studs under it|
|machine|1.6 9.3 -16.4|Verb=READ Label=THE MACHINE|counting machine: 214,300|
|friday|-19.2 10 -9|Verb=READ Label=ENVELOPES|envelopes by shop name, eight say PRINT SHOP|
|corridordoor|-21.2 9.4 -20|Verb=OPEN VerbOn=CLOSE Flag=door_corr Toggle=yes|COUNTING to CORRIDOR|
|box|-22.5 9.8 -25.8|Verb=HACK Label=CAMERA BOX|camera box, 12 s. Then flags hack_cam1, hack_cam2|
|pressdoor|-22.4 9.6 -51.6|Verb=SLIDE Flag=door_press|CORRIDOR to PRESSROOM, slides|
|press|-1.6 9.4 -44|Verb=START Label=THE PRESS Flag=press|starts the press: flag press|
|sheet|0.2 6.5 -47.6|Verb=READ Label=A SHEET Need=press|the last sheet, without ink, in front of the press|
|boxes|-19.3 7 -6.4|Verb=LOOK Label=BOXES|500 new envelopes in boxes under the shelf|
|storedoor|-2.3 9.4 -61.2|Verb=OPEN Flag=door_store|PRESSROOM to STORE|
|safenote|-2.8 10.1 -74.4|Verb=READ Label=A NOTE|NEW NUMBER AFTER EVERY CLOSING|
|dial|-4.1 9.4 -74.1|Verb=OPEN Label=THE SAFE Need=!safe|the safe. Then flag safe|
|calendar|1.3 10.7 -62.4|Verb=LOOK Label=CALENDAR|the empty Friday, the 30th|
|gun|-4 8.3 -74.9|Verb=TAKE Label=PISTOL Need=safe|black Desert Eagle, card: 20 years. Thank you.|
|book|-3.2 7.3 -74.9|Verb=READ Label=HIS BOOK Need=safe|Vargo's book|
|envelope|-4.9 7.3 -74.9|Verb=TOUCH Label=THUMBPRINT Need=safe|the garage's envelope, Marco's thumbprint|
|phone|3.6 10 -70|Verb=PICK UP Label=PHONE|wall phone|
|bag1|-9.8 9.2 -71.8|Verb=TAKE Label=BAG Need=safe|bag 1|
|bag2|-9.8 9.2 -69.3|Verb=TAKE Label=BAG Need=safe|bag 2|
|bag3|-9.8 9.2 -66.8|Verb=TAKE Label=BAG Need=safe|bag 3|
|bar|15 3.4 -0.6|Verb=LIFT Label=THE BAR Hold=0.7 Flag=yarddoor|bar of the steel door, from inside: flag yarddoor|
|short|0.8 9.4 -25.6|Verb=LIFT Label=THE BAR Hold=0.7 Flag=short|bar of the short door PRESSROOM to COUNTING: flag short, opens the loop|
|load|15.2 3.4 23|Verb=LOAD Label=BAG Again=yes|bag into the van (it stands in the gate)|
|van|14.8 4.4 24.6|Verb=GET IN|get in, drive|

## Guard cameras
|Id|at|Attributes|
|---|---|---|
|cam1|-23.2 15 -44|Sweep=26 Turn=13 Wait=1.6 Sees=30 Half=22 Group=house|
|cam2|-26 15 -68.5|Sweep=24 Turn=13 Wait=1.6 Start=0.5 Sees=34 Half=22 Group=house|

## Moving things
|Name|Pivot|Attributes|
|---|---|---|
|BackDoor|7.5 6 0.5|Kind=door Flag=backdoor Seconds=1.0 Sound=door_open SoundShut=door_shut|
|YardDoor|17.4 0 0.5|Kind=door Flag=yarddoor Seconds=1.3 Sound=door_steel|
|CorridorDoor|-21.5 6 -23.9|Kind=door Flag=door_corr Sound=door_open SoundShut=door_shut|
|StoreDoor|-6.2 6 -61.5|Kind=door Flag=door_store Sound=door_steel|
|ShortDoor|-1.5 6 -24.5|Kind=door Flag=short Sound=door_steel|
|PaperDoor|10 6 -61.5|Kind=door Flag=door_paper Sound=door_steel|
|WestDoor|-20.5 0 24|Kind=door Flag=door_west Sound=door_steel|
|PressDoor|-21 6 -53.8|Kind=slide Flag=door_press Seconds=1.4 Sound=door_slide|
|Skylight|-10.6 18.7 -12|Kind=door Flag=skylight Seconds=1.2 Sound=window_open|
|SafeDoor|-2.3 6 -74.5|Kind=door Flag=safe Seconds=1.6 Sound=safe_open|
|MainSwitch|7 10 -25.7|Kind=lever Flag=dark_house Seconds=0.3 Sound=switch_main Thin=yes|
|PaintOver|-3.6 8 1|Kind=hide Flag=wiped Thin=yes|
|Bar|15 3.4 -0.3|Kind=drop Flag=yarddoor Fall=3.2 Thin=yes Sound=wood_drop|
|ShortBar|0.8 9.4 -25.3|Kind=drop Flag=short Fall=3.2 Thin=yes Sound=wood_drop|
|Bag1|-10.5 8.4 -71.8|Kind=item Id=bag1 Thin=yes|
|Bag2|-10.5 8.4 -69.3|Kind=item Id=bag2 Thin=yes|
|Bag3|-10.5 8.4 -66.8|Kind=item Id=bag3 Thin=yes|
|Book|-3.2 7.1 -75.4|Kind=item Id=book Thin=yes|
|GarageEnvelope|-4.9 7.1 -75.4|Kind=item Id=envelope Thin=yes|
|PistolCase|-4 8.1 -75.4|Kind=item Id=gun Thin=yes|
|AlarmLamp1|12 15.6 -25.6|Kind=show Flag=alarm Thin=yes|
|AlarmLamp2|-19.6 15 -48|Kind=show Flag=alarm Thin=yes|
|AlarmLamp3|15 14.4 -19.5|Kind=show Flag=alarm Thin=yes|
|AlarmLamp4|1 10 1.4|Kind=show Flag=alarm Thin=yes|
|AlarmLamp5|-26 15.6 -34|Kind=show Flag=alarm Thin=yes|
|PressLamp|8 24.7 -43|Swing=1.85 Thin=yes|

## Lamps (Lights.Lamp_<id>, same list in RS.Look.Map_M5)
|Id|at|Zone|What|
|---|---|---|---|
|Y1|15 9.4 2.6|yard|BarnLampTube|
|Y2|5.2 15.4 2.6|yard|BarnLamp|
|Y3|24 19 38|street|StreetLamp|
|Y4|-19 8.6 26.2|yard|CageBulb|
|C1|1.5 14.6 -17.2|house|TubeLampCeil|
|C2|1.5 14.6 -8.2|house|TubeLampCeil|
|C3|-17.5 14.8 -20|house|CageBulb|
|K1|-26 15.4 -32.5|house|TubeLampCeil|
|K2|-26 15.4 -47|house|TubeLampCeil|
|K3|-25 15.4 -64|house|TubeLampCeil|
|PL|8 12.6 -43|lamp|hanging lamp, swings|
|P1|-4 15 -59.6|house|TubeLampWall|
|P2|15 15 -26.6|house|TubeLampWall|
|P3|-5.5 21 -44|house|BarnLamp|
|P4|-17.6 15 -53.8|house|TubeLampWall|
|T1|-4 15 -69|house|CageBulb|
|S1|15 15.6 -13|house|TubeLampCeil|
|H1|-17 15 -70|house|TubeLampCeil|
|N1|13 15 -68|house|TubeLampCeil|
|F1|-8 26 -89|street|StreetLamp|
|F2|-72 26 -89|street|StreetLamp|
|F3|30 25 -89|street|StreetLamp|
|M1|0 25.8 -50.5|moon|moon through the north light|
|M2|0 25.8 -35.5|moon|moon through the north light|
|M3|-8 17.6 -12|moon|moon through the skylight|

## Where the finished models go
Every grey thing in Props carries the attribute `Model` (for example `m5:PressOld`): size and direction of its box are the place. Fixed points of models/m5: PressOld (-5, 6, -44) front to +x · LampPress hook (8, 24.7, -43) · Skylight middle of the hole (-8, 18, -12) · NameWall foot (-3.6, 7.2, 1) front +z · MainSwitch (7, 10.2, -25) front -z · CameraBox (-22, 10.2, -25.8) front -x · WallPhone (4, 10.3, -70) front -x · CalendarFriday (1.3, 10.7, -62) front -z · ShopFrontWhite foot (-11, 6.35, -79) front -z · DrainPipe foot (19.05, 0, 1) · beams upper side y 26 at z -34 -43 -52.

## Open
1. Hanging lamp: the map only hangs it up. `M5_Data.lamp` of the mission swings `Lights.Lamp_PL` round its pivot (its places: marks BigLamp, BigWalk1..6).
   The script lets Rosa back the van up to the iron door. Here it stands in the gate, 18 studs from that door, so that BACKYARD is part of the way with the bags (STORY_FINAL).
2. `CLIMB` has no movement of its own: use `place PipeTop` / `place PipeFoot`.
3. The press does not move, the van has shut back doors for the eye (they do not collide, `Drive.door(car, "RL", 108)` opens them).
4. Graphics asks zones only by x and z: on the roof it takes the lamps of COUNTING and STAIRS (they hold what is seen from there).
5. Look: grey. `grey.jpg` = the 8 pictures of the grey state.
