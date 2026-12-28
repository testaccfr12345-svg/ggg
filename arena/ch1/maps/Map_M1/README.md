# Map_M1: the alley (Mission 1 FIRST STEP)

Night, light rain. You cross the street, go up the alley, come out in Vargo's yard, and walk the whole way back with the key.

![top view](top.png)

x+ is on your **left** when you walk into the alley (+z). Road -0.6, sidewalk, alley and yard 0, passage and balcony 4. All numbers are studs, feet on the ground.

## For the mission
- Marks, areas, uses, car paths stand in the map (folders `Marks` `Areas` `Uses` `Paths`). `Places` finds them by name. As long as `M1_Data.lua` has the same names, the data file wins: delete `boxes marks uses drives` there and the map is the only place to change.
- The way: street > `MOUTH` > Beto's alley > rope gate > `KNUCKLE` > **two ways**: steps and balcony (`ABOVE`, `LISTEN`, you hear Nuevo) or the dark arch (`GANGWAY`, `SHEET`, you come out behind the truck) > `YARD` > the same way back > `HOME` > `SHOP`.
- What you see from far, so that nobody needs a text: red DINER sign over the alley, warm lamp over the double door (knuckle), cold tubes up the steps, the fire in the yard, the crooked sign MARCO'S AUTO on the way home.
- Checked by `walk.py` and in the engine by `walkbot.lua` (43 marks walked, 15 ways of the men): every mark can be reached on foot, nobody gets over the shut gate or out of the map, nobody gets stuck, also with jumps. Tito's men walk in through the car gate (only you stop there).

## Flags the map knows
`rope` gate falls open, rope drops · `kerb` nobody steps on the road while the car passes · `windows` lit windows go dark one by one · `car` the rolling gate of the yard opens in 1.6 s and Tito's car stands in it, solid: set it when he drives up · `lock` the padlock falls · `shutter` rolls up to 7 (it follows your hands while you hold LIFT) · `light` lamp of the shop · `radio1` `radio2` · `knife` `ammo` the things are gone · `broke_<Id>` a lamp or thing is broken (Ids: the lamps below, `camera` `bin` `HollisPane` `HL` `HR` `bottle1..7` `CarW` `CarE` `CarYard` `Parked`).

## Areas
<!-- areas -->
|Area|x|z|what|
|---|---|---|---|
|ROAD|-90 to 90|-45 to -15|beat call|
|MOUTH|-7 to 7|-1 to 3|objective FIND THE KEY|
|BETO|-7 to 7|0 to 39|his ground: here his patience runs out|
|ROPE|-3.5 to 3.5|36.5 to 39.4||
|KNUCKLE|-7 to 27|40 to 62|beat lockup|
|LOCKUP|-5 to 12|60.5 to 78|Marco's tools|
|ABOVE|13 to 27|70 to 80|beat above|
|GANGWAY|47 to 57|54 to 64|beat gangway|
|SHEET|50.5 to 56.5|92 to 95|loose steel, loud|
|LISTEN|3 to 27|92 to 116|Nuevo's story|
|YARD|3 to 62.4|110.2 to 160|the talk with Nuevo|
|HOME|-60 to 62|-60 to -1|beat home, with the keys|
|SHOP|10.2 to 29.8|-86 to -61||
|END_W|-90 to -52|-60 to 0|wrong way|
|END_E|62 to 90|-60 to 0|wrong way|
<!-- end -->

## Marks
<!-- marks -->
|Mark|feet x, y, z|looks at x, z|who, what|
|---|---|---|---|
|START|13.5, 0, -52|15, -60|you, the first picture: the lock is on your right, the alley behind you|
|CORNER|10.5, 0, -4|2, 12|you, beside the mouth of the alley, he can not see you there|
|KNIFE|0.8, 0, 12|-1, 30|you, after Beto|
|ROPE|0.5, 0, 42.5|8, 60|you, behind the gate|
|ABOVE|20, 4, 73|20, 110|you, top of the steps|
|GANGWAY|51, 0, 58|52, 110|you, dark way|
|PISTOL|21.8, 0, 142|63, 140|you, behind the first cover of the yard|
|KEYS|27.5, 0, 137|6.5, 124|you, on the way back|
|BETO|-4.8, 0, 16.2|6, -52|sits on his chair, looks at Marco's door|
|LOADER|3.5, 0, 74|3.5, 78|at the bench, his back to the door|
|NUEVO|34, 0, 144.5|16, 141|at the fire|
|TITO|66, 0, 134.4|34, 142|gets out on the driver's side|
|FLACO|66, 0, 145.6|34, 142|gets out on the other side|
|RAFA|69, 0, 145.6|34, 142|comes later, from the back seat|
|MEMO|14, 0, -8|0, 6|dropped in front of the alley, flashlight|
|BetoSeat|-4.8, 0, 16.2|6, -52|BETO sits 16 to 22 s, stabs the lid|
|BetoPhone|-0.6, 0, 21.8|-0.6, 34|BETO on the phone, his back to the street|
|DogDoor|4.4, 0, 24.8|7, 25|BETO bangs at the door|
|BetoStreet|-1, 0, 2|-14, -19|BETO looks after a car alarm|
|LoaderBench|3.5, 0, 74|3.5, 78|LOADER puts prices on tools, 9 s|
|LoaderPile|6, 0, 64.6|8, 58|LOADER looks out, 1.5 s|
|LoaderBoxes|8.1, 0, 67.2|9.4, 67.2|LOADER puts a box down|
|NuevoPost|34, 0, 144.5|16, 141|NUEVO practises with his gun|
|NuevoStory|20, 0, 133|16, 141|NUEVO tells his story, right under the balcony|
|NuevoFire|35.8, 0, 146.6|38, 149|NUEVO warms his hands|
|NuevoOut|54, 0, 44.5|30, 45|NUEVO goes home through the gangway, here he is out of sight|
|Memo1|2, 0, -3|0, 8|MEMO, round|
|Memo2|-1, 0, 9|-4, 17|MEMO, Beto's chair|
|Memo3|0.5, 0, 30|0, 40|MEMO|
|Memo4|3, 0, 46|8, 58|MEMO|
|Memo5|8, 0, 57|4, 72|MEMO looks into the lock-up|
|Memo6|19, 0, 59|20, 70|MEMO|
|Memo7|24, 0, 45.5|40, 45|MEMO looks into the dark arch|
|Memo8|9, 0, 50|19, 62|MEMO waits 16 to 20 s|
|Memo9|20, 4, 108|34, 146|MEMO on the balcony|
|Memo10|22, 0, 137|40, 146|MEMO in the yard, 20 s|
|MemoOut|42, 0, -9|60, -9|MEMO is gone when he gets here|
|CrewFire|40, 0, 143|34, 144|TITO, FLACO in the quiet version|
|YardDoor|6.5, 0, 126|34, 144|BETO, LOADER come here at the first shot|
|TitoCover|52.6, 0, 151.8|22, 142|TITO behind the cable drum|
|FlacoCover|61.1, 0, 130.6|22, 142|FLACO behind the covered car|
|YardPost1|56, 0, 147|30, 142|for more men: right of the gate|
|YardPost2|47.5, 0, 136.5|26, 140|for more men: behind the middle barrier|
|YardPost3|52, 0, 114|30, 118|for more men: they come through the gangway|
|YardPost4|59, 0, 120|40, 132|for more men: between truck and fence|
|ShopTouch|15, 0, -57.4|15, -61|you, hand on the shutter: TOUCH|
|ShopDoor|18.05, 0, -57.4|18.05, -61|you, in front of the lock: UNLOCK, LIFT|
|ShopLamp|15.6, 0, -63.6|14.65, -65.2|you, at the lamp: LIGHT|
|ShopPaper|15.2, 0, -71.4|17, -72|you, at the cabinet: READ|
|ShopStreet|17, 0, -62.6|18, -40|you, in his door, the last picture|
|Pass1|95, -0.6, -27|-95, -27|passing car, start|
|Pass2|-95, -0.6, -27|-120, -27|passing car, end|
|Far1|118, 0, 100|118, 172|headlights far away|
|Far2|118, 0, 172|118, 200|headlights far away, end|
|Lot1|91, 0, 44|90, 122|Tito's car comes out of the dark lane|
|Lot2|90, 0, 122|76, 140|Tito's car|
|Lot3|76, 0, 140|60, 140|Tito's car|
|CarStop|69.05, 0, 140|30, 140|Tito's car stands, nose at x 61.4|
|Target1|0, 4, 2|0, 20|the alley|
|Target2|0, 4, 39.5|0, 60|the rope|
|Target3|35, 3, 146|35, 160|Nuevo's fire|
|Target4|61, 3, 134.4|70, 134.4|Tito|
|Target5|18.05, 1.2, -60.4|18.05, -70|the lock|
<!-- end -->

`Cams` = 14 camera eyes P01 to P14 as parts with the full CFrame (also `RS.Look.Map_M1.cams`).

## Uses
<!-- uses -->
|Use|place|word|what one sees|
|---|---|---|---|
|S1|26.4, 0.4, -58.4|READ A CARD|card in a plastic sleeve between the candles|
|S2|-6.8, 4.2, 20.6|READ CARDBOARD|Beto's tally on the wall|
|S3|-3.4, 3.2, 71|READ A BOOK|Marco's book on the red cart|
|S4|41.98, 4.6, 110.5|READ A LIST|clipboard on the wall behind the truck|
|S5|-3.2, 4.4, 57.6|READ A PHOTO|on the burnt shelves in the skip: jump up|
|knife|-1.9, 2.4, 16.1|TAKE|stuck in the lid of Beto's crate|
|rope|0.4, 4, 39.5|CUT, hold 0.9 s, needs Knife|knot of the gate|
|radio1|11, 4.4, 70|STOP RADIO|Marco's red radio on the shelf|
|radio2|35, 1.7, 154|STOP RADIO|grey radio on two crates under the tin roof|
|ammo|17.4, 3.6, 141.8|TAKE 24 ROUNDS, needs USP Compact|open box beside the bottles|
|touch|15, 3.4, -60.5|TOUCH|wet slats of the shutter, beside the lock: the first thing the game lets you do|
|lock|18.05, 1, -60.4|UNLOCK, hold 0.8 s, needs keys|new padlock|
|shutter|18.05, 1.2, -60.5|LIFT, hold 1.2 s, needs lock|roll door|
|light|14.65, 5.9, -65.2|LIGHT, needs shutter|cord of the lamp|
|WO|17, 3.6, -72|READ WORK ORDER, needs light|clipboard in the open drawer of a burnt steel cabinet|
<!-- end -->

Things of fallen men (pistol, keys, thread) lie where `Loot` puts them, not here.

## What moves
<!-- moving -->
|Thing|flag|what it does|
|---|---|---|
|WingL|rope|Kind swing, Angle 100, Fade 2.4, Wave 3.1, Sound gate_creak, Slam fence|
|WingR|rope|Kind swing, Angle -80, Fade 1.9, Wave 2.6, Delay 0.25, Slam fence|
|RopeA|rope|Kind drop, Fall 3.9, Thin True|
|RopeB|rope|Kind drop, Fall 3.9, Delay 0.06, Thin True|
|RollGate|car|Kind slide, Move (0, 0, -15.9), Seconds 1.6, Sound gate_roll, Slam fence|
|LockDoorL|-|stands open|
|LockDoorR|-|stands open|
|DogDoor|-|Kind dog, Id dog, Noise 45, Shake 1.2, Reach 9|
|StreetCamera|-|Kind camera, Id camera, Follow True|
|TrashCan|-|Kind bin, Id bin, Slam trip|
|Shutter|shutter|Kind shutter, Open 7, Top 8.6, Grip 0.47, Seconds 1.7, Sound shutter_up|
|Lock|lock|Kind drop, Fall 1.05, Delay 0.35, Thin True, Sound lock_open|
|Knife|-|Kind item, Id knife|
|Ammo|-|Kind item, Id ammo|
|Radio1|-|Kind radio, Id radio1|
|Radio2|-|Kind radio, Id radio2|
|TitosCar|car|Kind car, Path tito|
|PassingCar|-|Kind car, Path pass|
|Kerb|kerb|On solid|
|CarBody|car|On solid, Surface True, Slam wall|
|ShutterBody|shutter|On open, Surface True, Slam metal|
|WingLOpen|rope|On solid, Slam fence|
|WingROpen|rope|On solid, Slam fence|
<!-- end -->

## Lamps
"Seen in" = within so many studs of it a man sees you (0 = nobody sees you by it). Broken = dark.
<!-- lamps -->
|Lamp|place|seen in|
|---|---|---|
|S1 cobra|-26, 20.9, -21|22 studs|
|S2 cobra|32, 20.9, -39|22 studs|
|S3 cobra|70, 20.9, -21|22 studs|
|N1 neon|-4.4, 15, 0.4|8 studs|
|A1 barn|-5.2, 9.1, 15|13 studs|
|A2 barn|5.2, 9.3, 25|11 studs|
|K1 barn|8, 10.1, 58.2|14 studs|
|K2 tube|25.6, 8.9, 55|10 studs|
|L1 bulb|3.5, 8.6, 70|12 studs|
|P1 tube|20, 14.2, 79|10 studs|
|P2 tube|20, 14.2, 90|10 studs|
|G1 barn|48.8, 8.9, 75|9 studs|
|G2 shop|55.4, 7.4, 66|7 studs|
|B1 barn|35, 10.9, 111.8|11 studs|
|E1 barn|8, 13.1, 111.8|11 studs|
|Y1 barn|53, 11.9, 158.2|11 studs|
|Y2 flood|85, 31, 150|0 studs|
|F1 fire|38, 4.4, 149|17 studs|
|W1 tube|33, 10.6, -1.4|10 studs|
|H1 shop|40, 7, -65|8 studs|
|C1 candle|26.6, 1.3, -57.6|0 studs|
|M1 bulb|14.65, 6.55, -65.2|0 studs|
<!-- end -->

## Marco's shop
Inside x 10 to 30, z -86 to -60, 10 high, roll door x 11.5 to 24.6. The look is `RS.Sets.ShopBurnt` (job STAGE), put in at `CFrame.new(18.05, 0, -60)`; floor, walls and ceiling one bumps into are the map's own. The work order lies in the pulled out top drawer of a burnt steel cabinet beside the pickup: steel kept it.

## Build
```
python3 make.py                       after every change in data.py: writes layout.json, src/shared/Look/Map_M1.lua and the tables above
python3 ../../tools/build.py OUT.rbxl --map Map_M1
```
`data.py` = every place and number, with a word why · `build/50_map_m1.lua` = builds the map out of `layout.json` · `papers.py` = gives the old notices and the laundry's painted name their places on today's walls (new meshes `M1_Papers_Street` `M1_Papers_Yard` `M1_Paint_Street`).

Looking and checking without the engine (each of them runs the real build step in the simulated world of `tests/world.py`):
```
python3 dump.py D.txt                 all bodies one can bump into, 1 s; the next three read it
python3 walk.py D.txt                 is every mark reached? over the gate, out of the map, stuck? on foot and with jumps
python3 room.py D.txt                 is there room for a takedown at the places of the men
python3 top.py D.txt                  top.png
python3 view.py OUT.jpg EYE LOOK [W H] [day|night] [rope,car,shutter]     a picture in seconds: places, sizes, holes (no wet shine, no glow)
python3 float.py                      which things hang in the air
```
In the engine: `walkbot.lua` + `walkbot_server.lua` walk through all marks with Roblox's own path finding (see the head of the file).
