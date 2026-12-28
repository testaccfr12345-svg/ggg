# Map_M6: Vargo's mansion on the hill (Mission 6, night, storm)

![plan](plan.png)

**State: grey, measures final.** Names, places, marks, uses and flags stay; looks still change.
Plan in numbers: `layout.py` > `build/data/m6_layout.json` > `build/56_map_m6.lua` > `ServerStorage.Maps.Map_M6`. Light table: `src/shared/Look/Map_M6.lua` (made by layout.py too).
```
python3 layout.py                    after every change
python3 walk.py                      walking test without an engine: every mark, use, door in its order, both stairs, the shots from the hill
python3 plan.py                      plan.png and the tables at the end of this page
python3 tools/build.py /my/scratch/m6.rbxl --map Map_M6
```
Studs, y up. The player goes from z + (hill) to z - (house), west = x -. Heights: hill 30 · garden, hall, kitchen 0 · upper floor 12 · roof walk 25 · cellar -12 · ditch -6.5.

## The way
Hill (van, stone for the rifle) > four men fall, the storm throws the sheep gate open (`hillDone`) > cutting down beside the hill > rain ditch, under the road: **the unpaid men walk home over your head** > steps > chained garden gate > garden > kitchen door > cellar > switch: the electric lock lets go, the second cellar door swings open by itself > up into the middle of the dark hall > marble stairs (short, loud) or servants' stairs (behind the door in the north-west corner, quiet, through the boot room and the linen room) > corridor, the lamp on the desk with the cards still burns > long room > study > balcony over the garden he came through.
- Garden: the hedges are clipped low (3.2) until a ladder; from there on nobody was paid and they are 7 high. Clipped = cover to look over, wild = hidden.
- The kitchen and the hall are joined by a door bolted from the hall side (use `bolt`): a way back, no dead end.
- Hall loud: FLOOR1 comes down both stairs (marks `DownMarble`, `DownServants`); `DownWindow` = he shoots from the opening over the hall. Cover: `HallCover1` to `4`.

## Flags
|Flag|What happens|Who sets it|
|---|---|---|
|`hillDone`|sheep gate at the end of the hill swings open|mission, when M6_1 to M6_4 are down|
|`gateCut`|chain falls, garden gate opens|use `chain`|
|`kitchenOpen`|kitchen door|use `kitchen`, or the mission when NUEVO holds it|
|`cellarOpen`|door from the kitchen to the cellar stairs|use `cellar`|
|`leverL` `leverR`|one lever each goes down|uses `leverL` `leverR`|
|`dark_house`|every lamp of the house, garden and road gate goes out, lit windows die one after the other, the exit of the cellar opens, small green lamp over it|director word `power house off`, or use `switch` (one button for both levers, 1.5 s)|
|`serviceOpen` `boltOpen`|two doors of the hall|uses, open and shut again|
|`longOpen` `studyOpen`|double doors|uses `longdoor` `studydoor`|
|`lamp1` to `lamp4`|battery lamp burns|uses, hold 2 s|
|`closetOpen`|door in the study behind which M6_14 and M6_15 stand|mission, "Bring a light."|
|`balconyOpen`|balcony door bangs open|mission, phase 3|
|`frontOpen`|front door (never needed)|-|

Zone names of the lamps: `house` (dies), `road`, `battery`, `sky` (moonlight through the windows, always).

## Checkpoints = marks
`HILL` · `GARDEN` (before the chained gate) · `KITCHEN` (6.3 ends) · `SWITCH` · `HALLM` · `CARDS` · `LAMPS` · `STUDY` · `BALCONY`. The beat table saves at HILL, KITCHEN, SWITCH, CARDS, LAMPS, STUDY; the others are there if a run needs them.

## Beats and what they need
|Beat|Marks, men|Uses|
|---|---|---|
|6.1|start = `PlayerStart`; `RosaVan` beside the van; men who go home: spawn on `HomeA1` to `HomeA6` (two for every bag), walk `Home2` .. `Home8`, take them away there|`van`|
|6.2|`Sniper`; M6_1 to M6_4, rounds `RoofA1..` `RoofB1..` `RoofC1..` `RoofD1..`; 161 to 202 studs|`rifle`|
|6.3|M6_5, M6_6 at the front door, rounds `GardenA1..5` `GardenB1..5`; `NUEVO`, holds the door from `NuevoHold`; `M6_5S` = the Soldier when Nuevo is dead|`chain` `kitchen` `cellar`|
|6.4|`SWITCH`|`leverL` + `leverR`, or `switch`|
|6.5|M6_7 (`HallA1..6`), M6_8 (`HallB1..4`), M6_9 (`HallC1..4`), M6_10 stands at the foot of the marble stairs|`service` `bolt` `table`|
|6.6|M6_11 (`FloorA1..3`), M6_12 (`FloorB1..6`, two rooms), M6_13 (`FloorC1..5`, two rooms); carpet = quiet floor|`cards`, `photo6`, `longdoor`|
|6.7|`BODYGUARD`, hides at `Dark1` to `Dark6`; each lies within 16 studs (the light on the floor) of a lamp: when the fourth burns no dark place is left; you stand at `Lamp1..4`, back to him|`lamp1` to `lamp4`, `studydoor`|
|6.8|`VARGO`; `Sit1` to `Sit5` (Pose sit_chair, Height = seat), `Stand1` to `Stand5`; M6_14, M6_15 behind `closetOpen`, stop at `LightIn1` `LightIn2`; balcony: `VargoBalcony` `VargoWalk1` `VargoWalk2`, back in: `VargoHome1` `VargoHome2` `VargoChair`|-|
|6.9|`SceneYou`, `RosaIn`, `RosaChair`, `VargoChair`|`hand` `phone`|

Papers: `S1` sheet inside, beside the kitchen door · `S2` slip under the alarm clock on his night table (ROOM4) · `photo6` Marco's card beside the box (needs `cardsRead`). Captions look at `SeeClock` `SeeFrames` `SeeBed` `SeeHat`. The van has the seats `SeatD` and `SeatP`.
Film places: `CamHill` `CamRoad` `CamGate` `CamHouse` `CamSwitch` `CamHall` `CamLong` `CamStudy` `CamStudyBack` `CamBalcony` (the eye stands 4.5 over the mark). Car path `drive`: the road in both directions.

## For the builders of models
Everything in `props` of the layout is an exact place: name of the model, pivot = middle of the foot, yaw, size. The house front is cut for the bays of `models/m6` (10 wide, 12 high): middles at x -56 -46 -36 -26 -16 -6 4 14, the rest up to x 26 is plain wall; real holes: 4 x 8 above at -56 -46 -6 4 14, 8 x 10 below at 4 (front door) and 14, 4.5 x 7.5 at -46 (kitchen). East side of the hall: bays at z -5 -15 -25. Study: 8 x 10 at x 54, 4 x 8 at 44 and 64.
Wished and not made by anybody yet: ShopCounter, BarberChair, GunRackEmpty, RolledRugs (shop things with paper tags for the long room), HedgeLadder, ClippingsHeap, WaterBasin, GateMain (bars, 13 wide), GardenShed, Boiler, CoatRow, ShoeBench, LinenShelf, HatStand, RoofTank, RoofHatch, PatioTree.

## All areas
|Area|x|z|y|
|---|---|---|---|
|HILL|-25 .. 25|150 .. 190|30 .. 42|
|CUT|-34 .. 0|131 .. 190|-6.5 .. 42|
|DITCH|0 .. 8|62 .. 140|-6.5 .. 6|
|GARDEN|-61 .. 28|1 .. 61|0 .. 14|
|KITCHEN|-60 .. -26|-24 .. 0|0 .. 12|
|CELLARWAY|-60 .. -38|-31 .. -25|-12 .. 12|
|CELLAR|-37 .. -13|-42 .. -22|-12 .. -2|
|HALLM|-25 .. 25|-40 .. 0|-0.5 .. 12|
|BOOTROOM|-37 .. -26|-46 .. -25|0 .. 12|
|FLOOR1|-38 .. -26|-70 .. 0|12 .. 24|
|ROOM1|-60 .. -39|-19 .. 0|12 .. 24|
|ROOM2|-60 .. -39|-40 .. -20|12 .. 24|
|ROOM3|-60 .. -39|-58 .. -47|12 .. 24|
|ROOM4|-60 .. -39|-70 .. -59|12 .. 24|
|LONGROOM|-25 .. 35|-65 .. -41|12 .. 24|
|STUDY|36 .. 72|-65 .. -35|12 .. 24|
|BALCONY|39 .. 69|-34 .. -22|12 .. 24|
|SERVANTS|-60 .. -38|-46 .. -41|0 .. 24|
|CELLARUP|-12 .. 6|-40 .. -34|-12 .. 4|
|STAIRS|-25 .. -10|-22 .. -7|0 .. 24|
|CLOSET|60 .. 73|-73 .. -66|12 .. 24|
|SwitchHum|-37 .. -13|-42 .. -22|-12 .. -2|

## All uses
|Use|Place|Attributes|
|---|---|---|
|lamp1|-15.5, 16, -56|Verb LIGHT, Hold 2, Flag lamp1, Reach 6|
|lamp2|3, 16, -47.6|Verb LIGHT, Hold 2, Flag lamp2, Reach 6|
|lamp3|16.5, 16, -58.8|Verb LIGHT, Hold 2, Flag lamp3, Reach 6|
|lamp4|29, 16, -47|Verb LIGHT, Hold 2, Flag lamp4, Reach 6|
|rifle|9.6, 31, 165.6|Verb TAKE, Label RIFLE, Reach 7|
|van|10.6, 33.4, 170|Verb LOOK|
|chain|4, 3.6, 62.4|Verb CUT, Hold 0.9, Flag gateCut, Reach 6|
|kitchen|-44.6, 3.4, 0.9|Verb OPEN, Flag kitchenOpen, Reach 6|
|cellar|-56, 3.4, -24|Verb OPEN, Flag cellarOpen, Reach 6|
|switch|-25, -7.2, -39.8|Verb LIGHTS OFF, Hold 1.5, Flag dark_house, Reach 6|
|leverL|-26.2, -7, -40|Verb HOLD, Hold 1.5, Flag leverL, Reach 6|
|leverR|-23.8, -7, -40|Verb HOLD, Hold 1.5, Flag leverR, Reach 6|
|service|-25, 3.4, -36.4|Verb OPEN, VerbOn CLOSE, Flag serviceOpen, Toggle True, Reach 6, Always True|
|bolt|-25, 3.8, -6.6|Verb OPEN, VerbOn CLOSE, Flag boltOpen, Toggle True, Reach 6, Always True|
|table|14.6, 3.1, -17|Verb LOOK, Reach 6|
|cards|-50.8, 15.6, -31.6|Verb SEARCH, Label CARDS, Reach 6|
|longdoor|-26, 15.6, -53|Verb OPEN, Flag longOpen, Reach 6|
|studydoor|35, 15.6, -53|Verb OPEN, Flag studyOpen, Reach 6|
|hand|63.6, 15.4, -51|Verb HOLD OUT, Reach 9|
|phone|61.4, 15.6, -48.4|Verb ANSWER, Reach 9|
|S1|-42.4, 4.4, -0.4|Verb READ|
|S2|-59, 14.4, -60.4|Verb READ|
|photo6|-51.6, 15.4, -32.6|Verb TAKE, Photo photo6, Need cardsRead, Reach 6|

## All marks (place, looks to x z)
`HILL` 6.5, 30, 172 > 0, 100 · `Sniper` 0, 30, 155 > 0, -28 · `VanDoor` 9, 30, 170 > 14, 170 · `RosaVan` 8, 30, 177 > 4, 160 · `HillWatch` -8, 30, 154.5 > 10, 100 · `CutTop` -29, 30, 183 > -29, 150 · `CutLow` -29, 9.1, 136 > 0, 136 · `Ditch` 4, -6.5, 128 > 4, 90 · `UnderRoad` 4, -6.5, 100 > 4, 70 · `GARDEN` 4, 0, 65 > 4, 0 · `KITCHEN` -46, 0, -4 > -52, -20 · `SWITCH` -25, -12, -37.6 > -25, -45 · `HALLM` 9.5, 0, -37 > 9, -17 · `CARDS` -29, 12, -19 > -32, -40 · `LAMPS` -21.5, 12, -53 > 10, -53 · `STUDY` 38.6, 12, -53 > 62, -51 · `BALCONY` 54, 12, -32 > 54, -20 · `M6_1` -34, 25, -8 > -30, 60 · `M6_2` 2, 25, -6 > 4, 60 · `M6_3` 17, 25, -24 > 40, 60 · `M6_4` 54, 25, -40 > 30, 60 · `RoofA1` -34, 25, -8 > -54, -8 · `RoofA2` -54, 25, -8 > -54, -24 · `RoofA3` -54, 25, -24 > -42, -10 · `RoofA4` -42, 25, -10 > -34, -8 · `RoofB1` 2, 25, -6 > -16, -6 · `RoofB2` -16, 25, -6 > 20, -6 · `RoofB3` 20, 25, -6 > 2, -6 · `RoofC1` 17, 25, -24 > -14, -24 · `RoofC2` -14, 25, -24 > -14, -38 · `RoofC3` -14, 25, -38 > 4, -30 · `RoofC4` 4, 25, -30 > 17, -24 · `RoofD1` 54, 25, -40 > 68, -40 · `RoofD2` 68, 25, -40 > 42, -40 · `RoofD3` 42, 25, -40 > 54, -40 · `M6_5` 1.6, 0, 4.6 > 6, 3.4 · `M6_6` 5.6, 0, 3.8 > 1, 4.6 · `GardenA1` 1.6, 0, 9.4 > -22, 8.6 · `GardenA2` -22, 0, 8.6 > -22, 18 · `GardenA3` -22, 0, 18 > -3, 18.4 · `GardenA4` -3, 0, 18.4 > -1.5, 29 · `GardenA5` -1.5, 0, 29 > 1.6, 9.4 · `GardenB1` 5.6, 0, 9.4 > 25.4, 9 · `GardenB2` 25.4, 0, 9 > 25.4, 41 · `GardenB3` 25.4, 0, 41 > 9, 42 · `GardenB4` 9, 0, 42 > 9.8, 18 · `GardenB5` 9.8, 0, 18 > 5.6, 9.4 · `NUEVO` -42.4, 0, 3.6 > -40, 12 · `NuevoHold` -42.8, 0, 2.4 > -46, 3 · `M6_5S` -42.4, 0, 3.6 > -40, 12 · `GardenHide1` -57, 0, 42 > -50, 10 · `GardenHide2` -30, 0, 43 > -30, 0 · `M6_7` 21.5, 0, -34 > 10, -36 · `M6_8` -20.5, 0, -31 > 0, -30 · `M6_9` 6, 0, -11.6 > 20, -30 · `M6_10` -6.4, 0, -10 > 6, -36 · `HallA1` 21.5, 0, -34 > 21.5, -10 · `HallA2` 21.5, 0, -10 > 20, -2.8 · `HallA3` 20, 0, -2.8 > 3, -2.6 · `HallA4` 3, 0, -2.6 > 2.4, -22 · `HallA5` 2.4, 0, -22 > 14.5, -24 · `HallA6` 14.5, 0, -24 > 21.5, -34 · `HallB1` -20.5, 0, -31 > -11, -28.6 · `HallB2` -11, 0, -28.6 > -6, -25.6 · `HallB3` -6, 0, -25.6 > -19, -25.6 · `HallB4` -19, 0, -25.6 > -20.5, -31 · `HallC1` 6, 0, -11.6 > 16, -11.6 · `HallC2` 16, 0, -11.6 > 16, -23 · `HallC3` 16, 0, -23 > 0, -23 · `HallC4` 0, 0, -23 > 6, -11.6 · `M6_11` -32, 12, -31 > -32, -10 · `M6_12` -46, 12, -26 > -52, -31 · `M6_13` -32, 12, -61 > -32, -40 · `FloorA1` -32, 12, -31 > -32, -6 · `FloorA2` -32, 12, -6 > -32, -40 · `FloorA3` -32, 12, -40 > -32, -31 · `FloorB1` -46, 12, -26 > -47.6, -17 · `FloorB2` -47.6, 12, -17 > -41.4, -9.6 · `FloorB3` -41.4, 12, -9.6 > -33, -10 · `FloorB4` -33, 12, -10 > -33, -29 · `FloorB5` -33, 12, -29 > -41.4, -29.6 · `FloorB6` -41.4, 12, -29.6 > -46, -26 · `FloorC1` -32, 12, -61 > -41.6, -64.6 · `FloorC2` -41.6, 12, -64.6 > -48.6, -54.8 · `FloorC3` -48.6, 12, -54.8 > -41.6, -52.6 · `FloorC4` -41.6, 12, -52.6 > -32, -52 · `FloorC5` -32, 12, -52 > -32, -61 · `DownMarble` -29, 12, -19 > -20, -19 · `DownServants` -57.5, 12, -43.5 > -50, -43.5 · `DownWindow` -28, 12, -32 > -10, -30 · `HallCover1` 18.5, 0, -31 > -20, -20 · `HallCover2` 9, 0, -20.6 > -20, -10 · `HallCover3` 9, 0, -2 > -20, -20 · `HallCover4` -0.6, 0, -28.5 > -20, -20 · `BODYGUARD` -22.6, 12, -63 > -10, -55 · `Dark1` -22.6, 12, -63 > 5, -53 · `Dark2` -14, 12, -43 > 5, -53 · `Dark3` 6, 12, -63 > 5, -53 · `Dark4` 14.6, 12, -42.6 > 5, -53 · `Dark5` 21, 12, -63 > 5, -53 · `Dark6` 33, 12, -43 > 5, -53 · `Lamp1` -12.9, 12, -56 > -15.5, -56 · `Lamp2` 0.4, 12, -47.6 > 3, -47.6 · `Lamp3` 19.1, 12, -58.8 > 16.5, -58.8 · `Lamp4` 26.4, 12, -47 > 29, -47 · `VARGO` 60, 12, -59.6 > 45, -52 · `VargoChair` 66.2, 12, -51 > 50, -51 · `Sit1` 60, 12, -62.4 > 50, -50 · `Sit2` 39, 12, -62.6 > 48, -52 · `Sit3` 47.5, 12, -46 > 60, -47 · `Sit4` 69, 12, -38.6 > 55, -48 · `Sit5` 66.2, 12, -51 > 50, -51 · `Stand1` 58, 12, -59 > 45, -50 · `Stand2` 43.4, 12, -60 > 55, -50 · `Stand3` 52, 12, -46 > 40, -53 · `Stand4` 65, 12, -40.4 > 50, -50 · `Stand5` 66.4, 12, -57.6 > 50, -52 · `M6_14` 64, 12, -70 > 68, -66 · `M6_15` 69, 12, -70.4 > 68, -66 · `LightIn1` 68, 12, -62.6 > 50, -50 · `LightIn2` 61.4, 12, -58.4 > 50, -48 · `VargoBalcony` 66, 12, -28 > 54, -28 · `VargoWalk1` 60, 12, -28 > 50, -28 · `VargoWalk2` 54, 12, -28.6 > 45, -28 · `VargoHome1` 54, 12, -37.6 > 60, -44 · `VargoHome2` 64.4, 12, -44.4 > 66, -51 · `SceneYou` 57.6, 12, -51 > 66, -51 · `RosaIn` 38.4, 12, -53 > 62, -51 · `RosaChair` 63.6, 12, -57.6 > 66.2, -51 · `Home1` 33, 0.1, 27 > 52, 27 · `Home2` 52, 0.1, 28 > 52, 60 · `Home3` 52, 0.1, 60 > 52, 92 · `Home4` 50, 3, 98 > 0, 100 · `Home5` 4, 3, 100 > -40, 100 · `Home6` -40, 3, 100 > -80, 100 · `Home7` -84, 3, 101 > -110, 104 · `Home8` -104, 3, 103 > -110, 104 · `HomeA1` 33, 0.1, 24.5 > 52, 28 · `HomeA2` 35.4, 0.1, 24.5 > 52, 28 · `HomeA3` 33, 0.1, 27.5 > 52, 28 · `HomeA4` 35.4, 0.1, 27.5 > 52, 28 · `HomeA5` 33, 0.1, 30.5 > 52, 28 · `HomeA6` 35.4, 0.1, 30.5 > 52, 28 · `SeeClock` 24, 3.2, -24.6 > 25, -24.6 · `SeeFrames` -39, 14.6, -24 > -38, -24 · `SeeBed` -55.9, 11.2, -64.5 > -54.9, -64.5 · `SeeHat` 66.2, 14.4, -51 > 67.2, -51 · `CamHill` -12, 30, 158 > 30, 0 · `CamRoad` 12, 3, 104 > 52, 40 · `CamGate` -3, 0, 56 > 4, 61 · `CamSwitch` -29.5, -12, -36 > -25, -41 · `CamHall` 22, 0, -3 > -11, -20 · `CamLong` -23, 12, -53 > 35, -53 · `CamStudy` 40, 12, -41 > 64, -51 · `CamStudyBack` 70.4, 12, -58.6 > 50, -50 · `CamBalcony` 41, 12, -24 > 66, -28 · `CamHouse` 4, 0, 57.6 > 4, 0
