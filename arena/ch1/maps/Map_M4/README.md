# Map_M4: the parking garage (Mission 4), grey step
Everything comes from `make.py` (all numbers): it writes `layout.json`, `src/shared/Look/Map_M4.lua`, `top.png` and the tables below. `build/53_map_m4.lua` builds the map from `layout.json`. Never edit the made files. Names follow `story/script_m4.json`.
`y 0` = deck, `y 15` = street. You walk in towards +z, +x is on your left (the drawing shows it like that; orange = van, arm, grille). Pictures of the engine: `grey.jpg`.

![top view](top.png)

**Ceiling:** beams end at 10 (the finished pillar fits exactly), the slab between them hangs at 11.2. So the story's 12 for the eye and the kit's 10 for the builder: `BEAM`, `CEIL` in make.py.
**Way without words:** warm window in a dark front > key 2 > its light on the ramp > the big 2 on the far wall, her car under it > black car and green exit light on one line behind it.
**Lanes** (seen from her car towards the ramp): key 2 = middle, 8 = left, 5 = right, 11 = the stair. The number on the tag is the number on the floor.
**Pillars** 1 to 16 by columns: 1 to 4 along x -27, 5 to 8 along x -9, 9 to 12 along x 9, 13 to 16 along x 27, counted from the ramp.
**Second way round:** passage SERVICE behind the long wall, doors at z 36 to 41 and z 69 to 74. No dead end on the deck.

## How the mission drives it
|what|how|
|---|---|
|scene drop|`vehicle RosaVanOut van_stand` with put = true, player on DropStart; then `van_away`|
|booth|taking a key sets the flag of its own name (`key2` ..) and hides it. The small gate opens by itself with `key2` (flag `small_gate`); without it comes the event `nokey`|
|car key|`flag flash2 true`, 3 s later `false` (2, 5, 8, 11): headlights and lenses. Who is blind: area `BEAM2` has From Dir Reach Half for `Senses.dazzle(From, Dir, Reach, Half, 3)`. The car model has Key, Uses 2, Wait 12, Flash; its lenses have the Attachment `Beam`. Orange blinkers of the first presses are not built yet|
|her car|`car_light` = inside light, `car_open` = door. The cap lies on the passenger seat, not the driver's: only from there he sees the black car over it|
|early|use `wait` at pillar 6 (two dead tubes above it), M4_1 at Pillar9, M4_2 at Pillar12|
|4.3 dark|`fan_off` (sound; the blades need the wish Spin in CHANGES), `power main off`, `power row1 .. row4 off`, `grille true` (comes down, solid for bodies, bullets go through)|
|hat|walks Hat1 .. Hat8, `exit door` = flag `stair_door`; spare grille at the foot of the stair: `stair_gate`|
|hold|`power row1 .. row4 on` = 8 emergency tubes, `main` stays dead|
|rows|`power row1 off` (stair), row2, row3, row4 (her lane, last). FuseBox and StairDoor lie on the landing at street level behind the door: nobody can be hit there, the player cannot go in|
|van|`vehicle RosaVan van_in` (5.8 s), `barrier true` after about 2 s, `grille false` + `grille_torn true` after about 5 s (rolls up, bent pieces stay), doors `Drive.door("RosaVan", "RL", 108)` and `"RR"`. Then `vehicle RosaVan false`, `vehicle RosaVanOut van_out` (open its back doors in the same picture: `Drive.door(.., 108, 0.05)`), `ride on, car = RosaVanOut, seat = StandBack, stand = true`. Two models because Drive knows only forwards: the pivot of RosaVan is turned round. Area VANSTOP must be empty first|
|bullets|every tube breaks (`shotAt:R1A`, `broke:R1A`), seven other cars howl (Kind alarm)|

Tests: `walk_server.lua` + `walk_client.lua` (ways), `look_client.lua` (pictures), `van_client.lua` (van), started with tools/play.py.

<!-- AUTO -->
## Areas
|id|x|z|y|what|
|---|---|---|---|---|
|STREET|-46 30|-112 -96|14 24|sidewalk|
|BOOTH|-14 0|-88 -76|15 24|the booth|
|RAMPDOWN|-28 -8|-70 0|-1 24|ramp: the phone has no bars from here|
|DECK|-45 45|0 110|-1 11|the whole deck|
|CAR|-24 -10|88 106|0 9|around her car|
|HATCAR|-8 14|97 110|0 9|around the black car|
|STAIR|33 45|84 110|0 16|exit stair|
|SERVICE|46 56|19 77|0 10|passage behind the wall|
|VANSTOP|-27 -14|-8 20|0 9|where the van stands: he must be out of here when it comes|
|MIDDLE|-9 9|24 66|0 9|the middle of the deck|
|LANE_LEFT|-39 -28|20 100|0 9|left lane, key 8|
|LANE_MID|-27 -9|0 89|0 9|middle lane, her car, key 2|
|LANE_RIGHT|9 27|20 97|0 9|right lane, key 5|
|CORNER6|-16 -8|40 47|0 9|dark corner at pillar 6|

## Marks
|name|x y z|what|
|---|---|---|
|BOOTH|-7 15 -99|checkpoint: on the sidewalk, the dark booth in front|
|DropStart|-18.6 15 -104.4|scene drop: he stands at her side window|
|RampTop|-14 14.4 -110|Rosa: middle of her van while it waits (path van_stand)|
|CAP|-13 0 99.4|checkpoint: beside her open door, black car in view|
|HOLD|-14 0 106.5|checkpoint: behind her car|
|ROWS|-4 0 71|checkpoint: behind the low wall in the middle|
|VAN|-20.5 0 47.5|checkpoint: behind the barrier, 35 studs of clear way to the van|
|KeyBoard|-11.6 15 -78.4|he stands here at the key board, the window to the ramp is right beside it|
|BoothWindow|-9.4 15 -77.6|here he sees the light on the ramp when he presses|
|SmallGate|-26.1 15 -85|before the small gate beside the arm|
|Corner6|-11.4 0 43.2|dark corner at pillar 6: HOLD to WAIT|
|CapUse|-13.2 0 98.6|he takes the cap here|
|Pillar9|12 0 17|M4_1, his back to the ramp|
|Pillar12|12.2 0 91.5|M4_2, his back to the ramp|
|Pillar14|24 0 44|M4_5|
|Pillar15|24 0 71|M4_6|
|LaneLeft|-33 0 60|M4_3|
|LaneRight|18 0 55|M4_4|
|StairFoot|31 0 88|SPY, eyes on the floor|
|SpyOut|36.3 0 86.5|he is gone behind the first steps|
|EndWall1|28 0 103|M4_6 along the end wall|
|EndWall2|-4 0 99.5|M4_6 comes from behind|
|Near1|-24 0 66|where the men in the middle stand in flash 2, 3, 4|
|Near2|-20 0 52|where the men in the middle stand in flash 2, 3, 4|
|Near3|-16 0 34|where the men in the middle stand in flash 2, 3, 4|
|FuseBox|43 15 77|M4_7 at the fuse box behind the stair wall, nobody can hit him there|
|StairDoor|39 15 81|inside the stair door: M4_8 .. M4_11 come from here|
|StairDoor1|35.5 15 81.5|three more places behind the stair door|
|StairDoor2|42 15 81.5|three more places behind the stair door|
|StairDoor3|35.5 15 77.6|three more places behind the stair door|
|StairDoor4|42 15 77.6|three more places behind the stair door|
|SvcIn1|49 0 9|spare: a man can also come through the service door|
|SvcIn2|53 0 9|spare: the same|
|Service1|51 0 72|round through the service passage|
|Service2|48.4 0 45|round through the service passage|
|Service3|48.4 0 38.5|round through the service passage|
|Service4|32 0 38.5|round through the service passage|
|Push1|36.2 0 87|where the second wave goes first|
|Push2|28 0 80|where the second wave goes first|
|Push3|31 0 62|where the second wave goes first|
|Push4|30 0 36|where the second wave goes first|
|Push5|18 0 28|where the second wave goes first|
|Push6|-18 0 6|where the second wave goes first|
|Push7|-18 0 30|where the second wave goes first|
|Push8|2 0 30|where the second wave goes first|
|Hide1|-20 0 88|good cover of the player, for bots and film|
|Hide2|-10 0 71|good cover of the player, for bots and film|
|Hide3|4 0 94|good cover of the player, for bots and film|
|Hide4|4 0 44|good cover of the player, for bots and film|
|Hide5|-24 0 28|good cover of the player, for bots and film|
|Hide6|25 0 52|good cover of the player, for bots and film|
|Hide7|28 0 98|good cover of the player, for bots and film|
|Hide8|-24.6 0 82|good cover of the player, for bots and film|
|Hide9|-34 0 85|good cover of the player, for bots and film|
|BlackCarRear|3.7 0.9 104.8|VARGO sits here, back seat, behind the window that is open a finger|
|BlackCarFront|1.3 0.9 107.2|BODYGUARD at the wheel|
|Hat1|4.2 0 101.2|the hat walks: car, stair, door|
|Hat2|14 0 99.5|the hat walks: car, stair, door|
|Hat3|30 0 91|the hat walks: car, stair, door|
|Hat4|36.3 0 88.5|the hat walks: car, stair, door|
|Hat5|36.3 7.5 104.8|the hat walks: car, stair, door|
|Hat6|42.4 7.5 106.5|the hat walks: car, stair, door|
|Hat7|42.4 15 89|the hat walks: car, stair, door|
|Hat8|39 15 80|the hat walks: car, stair, door|
|VanStop|-21 0 3|middle of the standing van, Rosa is in it|
|VanJump|-20.6 0 16.5|he kicks and jumps in here|
|VanRide|-21 2.4 7|he stands in the van, looks back at the deck (floor of the van)|
|Rosa|-19.4 3.1 -1.6|Rosa at the wheel while the van stands|
|CamStreet|-6 17.2 -104|camera: the warm booth in the black front|
|CamStreet2|-8 19.5 -99|camera: along the street|
|CamBooth|-3 19.5 -86|camera: key board and window|
|CamRamp|-11 11.5 -40|camera: down the ramp, the 2 at the end|
|CamDeck|-18 4.5 4|camera: first look into the deck|
|CamCap|-13.2 4.5 98.8|camera: cap on the seat|
|CamHat|-12.6 4.5 98.5|camera: black car, stair, exit light|
|CamVan1|-26.4 16.6 -92.5|camera: film van 1: outside at the booth, low|
|CamVan2|-26.8 12 -34|camera: film van 2: on the ramp from the wall|
|CamVan3|-15.5 5.2 30|camera: film van 3: over his shoulder, grille and van|
|CamVan4|-19.5 3.6 20|camera: film van 4: the back doors, close|
|CamVan5|-21 7 6|camera: film van 5: inside, looking back (rides along: StandBack)|
|CamLaneA|-33 4.5 94|camera: left lane, light of car 8|
|CamCross|26 4.5 54|camera: across the middle|
|CamLaneD|18 4.5 90|camera: lane D, light of car 5|
|CamStair|38 11.9 107|camera: from the landing over the deck|
|CamService|49 4.5 22|camera: service passage|

## Uses
|id|x y z|word|what|
|---|---|---|---|
|key2|-11.4 20.4 -77|TAKE KEY 2|key with the tag 2, car HerCar|
|key5|-12.7 20.4 -77|TAKE KEY 5|key with the tag 5, car Car5|
|key8|-11.4 19.3 -77|TAKE KEY 8|key with the tag 8, car Car8|
|key11|-12.7 19.3 -77|TAKE KEY 11|key with the tag 11, car Car11|
|gate|-26.1 18 -82|OPEN |the small gate beside the arm|
|wait|-10.6 3 42.6|WAIT |dark corner at pillar 6|
|cap|-16.4 3 96.6|TAKE THE CAP|Marco's cap on the seat|
|ticket|-16.9 3.4 92.2|READ THE TICKET|parking ticket under the wiper|
|van|-21 3.4 12.6|KICK |KICK the low corner of the doors, twice|

## Paths
|name|points|what|
|---|---|---|
|van_in|9|RosaVan, backwards: street, barrier (point 4), ramp, stands|
|van_out|9|RosaVanOut, forwards: up and away|
|van_stand|2|RosaVanOut stands at the ramp top (put = true)|
|van_away|6|RosaVanOut drives round the corner|

## Lamps
|zone (power / flag)|ids|
|---|---|
|row1|R1A R1B|
|row2|R2A R2B|
|row3|R3A R3B|
|row4|R4A R4B|
|main|M0 M1 M2 M3 M4 M5 M6 M7 M8 M9|
|two|TW|
|booth|B1|
|entrance|H1 H2|
|ramp|P1 P2 P3|
|street|S1 S3 S4|
|exit|EX|
|stair|T1|
|service|V1 V2|
|car|C2|
|flash2|HL2|
|flash5|HL5|
|flash8|HL8|
|flash11|HL11|
<!-- /AUTO -->
