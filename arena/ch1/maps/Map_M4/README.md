# Map_M4: the parking garage (Mission 4)
Everything comes from `make.py` (all numbers): it writes `layout.json`, `src/shared/Look/Map_M4.lua`, `top.png` and the tables below. `build/53_map_m4.lua` builds the map from `layout.json`. Never edit the made files.
`y 0` = deck, `y 15` = street. You walk in towards +z, +x is on your left (the drawing shows it like that, orange = van and barrier).

![top view](top.png)

**Ceiling:** beams end at 10 (the finished pillar fits exactly), the slab between them hangs at 11.2. So the story's 12 to the eye and the kit's 10 for the builder. Numbers `BEAM`, `CEIL` in make.py.
**Way without words:** warm booth in a black front > key with the 2 > its light on the ramp > the big 2 on the far wall, her car under it > black car and green exit light on one line behind it.
**Lanes:** a key lights a lane. 2 = lane B (from the back wall to the ramp), 5 = lane D, 8 = cross lane z 54, 11 = cross lane z 27. The number on the key is the number on the floor.
**Second way round:** passage SERVICE behind the wall with the green band, doors at z 36 to 41 and z 69 to 74; besides the four lanes and three cross lanes. Nothing on the deck is a dead end.

## How the mission drives it
|what|how|
|---|---|
|car key|`flag flash2 true`, 3 s later `false` (2, 5, 8, 11): headlights and lenses. Who is blind: area `BEAM2` has From Dir Reach Half for `Senses.dazzle(From, Dir, Reach, Half, 3)`; the car model has Key, Uses 2, Wait 12, Flash; lenses have the Attachment `Beam`|
|other keys|uses `key5 key8 key11` are always there. A taken key hides itself|
|4.3 dark|`flag fan_off true` (sound and blades), `power main off`, `power row1..row4 off`, at the first shot `power row1..4 on`: 8 emergency tubes. `main` stays dead|
|4.5 rows|`power row4 off`, row3, row2, row1: the dark comes from the stair towards the ramp, the way out is lit last|
|hat|`walk VARGO Hat1 .. Hat8`, `flag stair_door true` before Hat7, then `stair_door false` and `flag stair_gate true` (grille at the foot, nobody follows). Off again for the second wave|
|second wave|M4_7 M4_8 behind the stair door (`stair_door`), M4_9 M4_10 behind the service door (`service_door`), HEAVY M4_11 from the top of the ramp by HeavyIn, HeavyMid. First goals Push1 to Push8|
|early|M4_1 walks M4_1W1..4, M4_2 walks M4_2W1..6 (through SERVICE)|
|van|`vehicle RosaVan van_in`, `flag barrier true` 2.0 s later (its back end is at the arm then), doors: `Drive.door("RosaVan", "RL", 108)` and `"RR"`. Then `vehicle RosaVan false`, `vehicle RosaVanOut van_out`, `ride on car=RosaVanOut seat=StandBack stand=true`. Two models, because Drive knows only forwards: the pivot of RosaVan is turned round. Empty VANSTOP first|
|bullets|every tube breaks (`shotAt:R1A`, `broke:R1A`), five other cars howl (Kind alarm)|

Tests: `walk_server.lua`, `walk_client.lua` (ways), `look_client.lua` (pictures), started with tools/play.py.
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
|LANE_B|-27 -9|0 89|0 9|lane of key 2|
|LANE_D|9 27|20 97|0 9|lane of key 5|
|LANE_X3|-28 45|47 62|0 9|cross lane of key 8|
|LANE_X2|-28 28|24 32|0 9|cross lane of key 11|

## Marks
|name|x y z|what|
|---|---|---|
|BOOTH|-3 15 -100|checkpoint: on the sidewalk, the warm window in front|
|CAP|-12.8 0 98.5|checkpoint: beside her open window|
|HOLD|-14 0 106.5|checkpoint: behind her car|
|ROWS|-4 0 63|checkpoint: behind the low wall in the middle|
|VAN|-18 0 24|checkpoint: in sight of the ramp|
|KeyBoard|-11.6 15 -78.4|he stands here at the key board, the window to the ramp is right beside it|
|BoothWindow|-9.4 15 -77.6|here he sees the light on the ramp when he presses|
|CapUse|-13 0 97.4|he takes the cap here|
|M4_1|-20 0 66|beat 4.3: in lane B|
|M4_2|-13 0 50|beat 4.3: in lane B|
|M4_3|-31 0 86.5|beat 4.3: between the low wall and the cars|
|M4_4|1 0 84|beat 4.3: in the middle, behind the low wall|
|M4_5|13 0 88|beat 4.3: in lane D|
|M4_6|20 0 70|beat 4.3: in lane D|
|SPY|30 0 90.5|by the stair, eyes on the floor|
|SpyOut|24 0 104|he backs into the corner when it starts|
|M4_1W1|-36 0 28|flag early: M4_1 walks to his place|
|M4_1W2|-24 0 45|flag early: M4_1 walks to his place|
|M4_1W3|-30 0 67|flag early: M4_1 walks to his place|
|M4_1W4|-20 0 66|flag early: M4_1 walks to his place|
|M4_2W1|51 0 72|flag early: M4_2 comes through the service passage|
|M4_2W2|48.4 0 45|flag early: M4_2 comes through the service passage|
|M4_2W3|48.4 0 38.5|flag early: M4_2 comes through the service passage|
|M4_2W4|32 0 38.5|flag early: M4_2 comes through the service passage|
|M4_2W5|15 0 47|flag early: M4_2 comes through the service passage|
|M4_2W6|-13 0 50|flag early: M4_2 comes through the service passage|
|M4_7|37 15 79|second wave, behind the stair door|
|M4_8|42 15 79|second wave, behind the stair door|
|M4_9|49 0 9|second wave, behind the service door|
|M4_10|53 0 9|second wave, behind the service door|
|M4_11|-21 15 -80|HEAVY: comes down the ramp, slowly|
|HeavyIn|-20 0 -6|he is seen here first, dark in front of the ramp|
|HeavyMid|-18 0 25|he says his line here|
|Push1|36.2 0 87|where the second wave goes first|
|Push2|28 0 78|where the second wave goes first|
|Push3|30 0 58|where the second wave goes first|
|Push4|30 0 36|where the second wave goes first|
|Push5|18 0 28|where the second wave goes first|
|Push6|-18 0 6|where the second wave goes first|
|Push7|-18 0 30|where the second wave goes first|
|Push8|2 0 30|where the second wave goes first|
|Hide1|-20 0 88|good cover of the player, for bots and film|
|Hide2|-10 0 71|good cover of the player, for bots and film|
|Hide3|4 0 90|good cover of the player, for bots and film|
|Hide4|4 0 44|good cover of the player, for bots and film|
|Hide5|-24 0 28|good cover of the player, for bots and film|
|Hide6|25 0 52|good cover of the player, for bots and film|
|Hide7|30 0 90|good cover of the player, for bots and film|
|Hide8|-24.6 0 82|good cover of the player, for bots and film|
|HatSeat|3.7 0.9 104.8|VARGO sits here, back seat, behind the window that is open a finger|
|Hat1|4.2 0 101.2|the hat walks: car, stair, door|
|Hat2|14 0 99.5|the hat walks: car, stair, door|
|Hat3|30 0 91|the hat walks: car, stair, door|
|Hat4|36.3 0 88.5|the hat walks: car, stair, door|
|Hat5|36.3 7.5 104.8|the hat walks: car, stair, door|
|Hat6|42.4 7.5 106.5|the hat walks: car, stair, door|
|Hat7|42.4 15 89|the hat walks: car, stair, door|
|Hat8|39 15 80|the hat walks: car, stair, door|
|VanJump|-20.6 0 16.5|he runs here and jumps in|
|VanRide|-21 2.4 7|he stands in the van, looks back at the deck (floor of the van)|
|Rosa|-23 2.6 -7|Rosa at the wheel while the van stands|
|CamStreet|-6 17.2 -104|camera: the warm booth in the black front|
|CamStreet2|-8 19.5 -99|camera: along the street|
|CamBooth|-3 19.5 -86|camera: key board and window|
|CamRamp|-11 11.5 -40|camera: down the ramp, the 2 at the end|
|CamDeck|-18 4.5 4|camera: first look into the deck|
|CamCap|-12.6 4.5 96.5|camera: cap on the seat|
|CamHat|-12.6 4.5 98.5|camera: black car, stair, exit light|
|CamVan1|-9.4 19.2 -92|camera: film: barrier breaks|
|CamVan2|-12 3 20|camera: film: the van comes down backwards|
|CamVan3|-26 8.8 24|camera: film: doors open, stop|
|CamCross|26 4.5 57|camera: cross lane 8|
|CamLaneD|18 4.5 90|camera: lane D, light of car 5|
|CamStair|38 11.9 107|camera: from the landing over the deck|
|CamService|49 4.5 22|camera: service passage|

## Uses
|id|x y z|word|what|
|---|---|---|---|
|key2|-12.4 20.3 -77|TAKE CAR KEY|key with the tag 2, car HerCar|
|key5|-13.1 20.3 -77|TAKE KEY 5|key with the tag 5, car Car5|
|key8|-12.4 19.4 -77|TAKE KEY 8|key with the tag 8, car Car8|
|key11|-13.1 19.4 -77|TAKE KEY 11|key with the tag 11, car Car11|
|cap|-16.4 3 96.6|TAKE THE CAP|Marco's cap on the seat, through the open window|
|ticket|-16.9 3.4 92.2|READ PARKING TICKET|parking ticket behind the windscreen: paid until 24:00|
|van|-21 4.4 12.6|KICK THE DOOR|KICK the door, jump in|

## Paths
|name|points|what|
|---|---|---|
|van_in|9|RosaVan, backwards: street, barrier (point 4), ramp, stands|
|van_out|9|RosaVanOut, forwards: up and away|

## Lamps
|zone (power / flag)|ids|
|---|---|
|row1|R1A R1B|
|main|M1A M1B M1C M2A M2B M2C M3A M3B M3C M4A M4B M4C|
|row2|R2A R2B|
|row3|R3A R3B|
|row4|R4A R4B TW|
|booth|B1|
|entrance|H1 H2|
|ramp|P1 P2 P3|
|street|S1|
|exit|EX|
|stair|T1|
|service|V1 V2|
|car|C2|
|flash2|HL2|
|flash5|HL5|
|flash8|HL8|
|flash11|HL11|
<!-- /AUTO -->
