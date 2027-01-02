# Map_Hideout: Marco's shop between the missions (H1 to H6)

![from above](plan.png)

Right in the picture = +x, down = +z. Top the lane, then the shop, the street, at the bottom Sal. Studs, y up. The street has the numbers of Map_M1: road -0.6, sidewalks and floors 0, Marco's front at z -60, Sal's front at z 0.
**In the shop** the script and the film count from the middle of the roll door: +z street, +x right seen from the street. Map = shop + (18.05, 0, -60).

Everything stands in `data.py`. After a change: `python3 make.py` (layout.json, `src/shared/Look/Map_Hideout.lua`, plan.png, the tables here, a walk to every mark), then `tools/build.py OUT.rbxl --map Map_Hideout`. Build step: `build/51_map_hideout.lua`. `python3 see.py OUT.jpg [names]` draws it without the engine in half a minute (sun, lamps, shadows, all pictures; its light is not Roblox's), `--at x,y,z --look x,y,z --visit H4 --flags a,b --time h4_monday` from anywhere. Models that are not in the asset table yet are grey boxes of their size and turn into the model by themselves at the next build (`python3 make.py assets` puts them into the table).

## How the place works
- **From the street** he sees through the lifted door: left the wall of tool outlines with his guns under Marco's lamp, in the middle the burnt pickup under the hole its fire made in the ceiling, right the pillar with the calendar and behind it the bench. Sal's red DINER sign is the landmark outside, straight over the road.
- **The wall:** the painted outlines of Marco's tools, every tool gone. In them hang the real guns (`RS.GunShow`, build/24_men_guns.lua), list `GUNS` and `SHOW` in data.py; the USP hangs alone in the outline of the big wrench.
- **The bench stands free.** His side is the side of the wreck, hers the side of the wall with the board. The stool, her laptop, the radio stand on her side, the vise at its street end on his side. In H6 she sits on the stool, he on the crate across (`SeatYou`), behind her hang the board and the nineteen pictures.
- **Round the wreck** one can always walk: left past the tools to the cot, behind it past the six nails, right past the bench. Cot: from there one sees both doors.
- **The curb is an edge** until the flag `cross` is set: he does not cross the street before he has to (H5, H6). The ends of the street: barriers on the sidewalks, an edge over the road; cars go through.
- **The roll door** has one bent slat at eye height (mark `Slat`, cam `Window`): through the gap one sees the black window over the diner (`spyPhone`).
- **Lane:** he stands on the chalk line (mark `LaneShoot`), 24 studs to the plank with the five cans, sacks behind it.
- **The ladder** (flag `ladder`, from Tuesday of H4 on): he walks up from the west side to the platform (mark `SignYou`, 3.9 high), rails keep him on it. The bare bolt is the left end of the sign.

- **Light:** the sun stands over the street (Latitude 60), so by day the front is lit and the sun comes through the open roll door to the wreck. All times: `TIMES` in make.py.

## The visits
At the start of a visit set its flags: `for _, f in require(RS.Look.Map_Hideout).visits.H4 do` ... `{ "flag", f }`. Everything that is only there in some visits hangs on them. All other flags are set by the beats.
<!-- visits -->
|Visit|flags to set at the start|things that are only there then|
|---|---|---|
|H1|`H1` `v1` `v123`|BenchCanOpen, BenchCanFull1, Backpack|
|H2|`H2` `v123` `v2` `v23456`|PhoneTito, BenchCanOpen, BenchCanFull1, BackpackFloor, SaltSteps|
|H3|`H3` `v123` `v23456` `v3`|PhoneTito, BenchCanOpen, BenchCanFull1, BenchCanFull2, BackpackFloor|
|H4|`H4` `v23456` `v4` `v456`|CoatHers, PhoneTito, BackpackFloor|
|H5|`H5` `v23456` `v456` `v5` `v56`|CoatHers, PhoneTito, BackpackFloor|
|H6|`H6` `v23456` `v456` `v56` `v6`|CoatHers, PhoneTito, SeatCrate, BackpackFloor, NewsMine, NewsHers|
<!-- end -->

|Visit, beat|starts at|flags at the start besides|what he does: use > flag|who, where|
|---|---|---|---|---|
|H1_cart|`CART`|`shutter`, `photo1` if found|`cart` > cartIn · `order` > orderHung · `news` > newsHung · `calendar` > calendarHung · `gun_USP` > gun_USP (hangs in the outline of the big wrench) · `phone` · `cot`|-|
|H1_honk|`EVENING`|H1_cart's, `tool1`, `phoneAtCot`, `salLight`, `salBlinds`, `salCup`, shutter shut|`phoneCot` · `tool` (tool1 away), `tape` > tape1 · `shutter` · `van`|ROSA `VanSeat` · SPY `DinerWindow` (table at Sal's window)|
|H2_salt|`SALT`|shutter shut, lamp off, `case`, `canSpare`|`shutter` · `lamp` > lamp · `canDoor` > canAtDoor (canSpare away) · `pictures` > pictures1 to 4 one after the other · `tito` · `lamp` off · `slat`: spyPhone for a second · `cot`|SPY `WindowOver`: only `spyPhone`|
|H2_broom|`BROOM`|`tool2`, `case`, `salBlinds`, `salCup`|`shutter` · `tool`, `tape` > tape2 · `case` (case away) · `van`|SAL `SalCurb` > `SalCurb2` > `SalDoorIn`, you `CurbYou`|
|H3|`FRAME`|`frameThere`, `tool3`, shutter shut|`shutter` · `frame` (frameThere away) · `nail3` > photo3 · `notebook` > notebookPinned · `phone` · `clock` · `tool`, `tape` > tape3 · `van`|-|
|H4_stool|`STOOL`|`herThings`, `lamp`, `lampHers`, `newsElena`|`cap` > capOnHook · `newsElena` · she sits down: `StoolMarco`, up: `ElenaUp`, papers: herPapers|ELENA `ElenaLaptop`, radio: `ElenaRadio` and you `RadioYou`|
|H4_doors|`DOORS`|`shutter`, `vanBack`, `ladder`, `wrenchThere`, `wrenchTape`|`greaseL`, `greaseR` (marks `HingeL`, `HingeR`)|ROSA `VanBackSeat` · SAL `SalCurb`|
|H4_front|`FRONT`|`herThings`, `tool4`, `lamp`, `lampHers`|`front` > pinDoor or pinRoof (photo: frontHung) · `tool`, `tape` > tape4 · night: `NIGHT`, flag `night`, `stool` > stoolGiven · `van`|ELENA `ElenaBoard` > `ElenaLaptop`, sits on `ElenaStool`|
|H5_names|`NAMES`|`herThings`, `stoolGiven`, `ladder`, `wrenchThere`, `wrenchTape`, `money`, `names1` to 3 by bags, env_shoe env_laundry env_sal, `eightDrawer` or `eightLaptop`|`pay_shoe` `pay_laundry` `pay_sal` > paid_... · `drawer`|ELENA `ElenaBench` > `ElenaOut1` 2 3 · ROSA `RosaSill`|
|H5_vise|`VISE`|`herPhone`|`vise` twice > phoneInVise, viseShut · `photo4pin` > photo4Pinned|-|
|H5_counter|`COUNTER`|`cross`, `salLight`, `salClosed` (chairs on the tables), `salVisit`|`salDoor` > salDoor · `envelope` > envelopeDown · cansOut · bagPacked · `bag`|SAL `SalCounter`, under it `SalUnder`, you `CounterYou`|
|H5_bag|`BAG`|`tool5`, `salBlinds`, `lamp`|`shutter` · `bagDown` > bagOnBench · `food` > foodGiven, dentedYours, dentedHers · `tool`, `tape` > tape5 · `van`|ELENA `ElenaVise`, `ElenaBench` · SAL `SalBlinds`|
|H6_nut|`NUT`|`cross`, `herThings`, `lampHers`, `stoolGiven`, `phoneInVise`, `ladder`, `wrenchThere`, `wrenchTape`, `salLight`, `salBlinds`|`wrench` (wrenchTape away) · `nut`, `bolt` > nutOnSign (mark `SignYou`)|ROSA `VanSeat`|
|H6_say|`SAY`|`photo4OnBench`, newsHung and newsElena away|`shutterDown` · `seat` (mark `SeatYou`) · `light` · newsTurned|ELENA `ElenaStool` · FRIDAY `FridayFrom` > `Curb` > `CurbStep`, then camOff|
|after|`AFTER`|`photo5` `photo6` by what he found|`nail4` 5 6 > photo4 5 6 · `wrenchWall` > wrenchHung · `gun_DEAGLEGOLD` · `write` > crooked|-|

Guns: use `gun_<NAME>` with the flag of the same name: set = hangs on the wall (word TAKE), not set = HANG. It is only offered while `own_<NAME>` is set. NAME = KNIFE USP USPSD AKM AWM UZI R870 DEAGLE M4A1 DEAGLEGOLD.
Time of day: `RS.Look.Map_Hideout.times`: h1_morning h1_evening h2_night h2_morning h3_evening h4_monday h4_tuesday h4_wednesday h4_night h4_thursday h5_afternoon h5_dusk h6_dawn after. Asked for with the flag `time` = name (job LOOK), under black. Skies: folder `Skies` of the map.

## Areas
<!-- areas -->
|Area|Box in the map: x · z|
|---|---|
|`STREET`|-40.5 to 44.6 · -60 to -0.2|
|`ROAD`|-40.5 to 44.6 · -44 to -16|
|`CURB_SHOP`|-10 to 34 · -49.5 to -44.4|
|`FRONT`|10 to 30 · -60 to -52|
|`SHOP`|10 to 30 · -86 to -61|
|`HOOKS`|10 to 15.1 · -63.4 to -61|
|`TOOLWALL`|10 to 16.2 · -74.8 to -65.6|
|`BENCH`|21.8 to 30 · -80 to -68.2|
|`COT`|10 to 16.6 · -86 to -79|
|`PHOTOWALL`|15.1 to 23.1 · -86 to -82.4|
|`LANE`|-31 to 31 · -99 to -87.3|
|`RANGE`|18 to 31 · -99 to -87.3|
|`CURB_SAL`|-36 to 4 · -15.6 to -0.2|
|`DINER`|-32.5 to -8.5 · 1 to 18.6|
|`COUNTER`|-24 to -14 · 4.6 to 8.8|
|`LADDER`|11.1 to 13.5 · -51.4 to -49.2|
<!-- end -->

## Marks
Yellow in the picture = checkpoints and starts (capital letters), names of the script where it has some.
<!-- marks -->
|Mark|x, y, z in the map|in the shop x, z|looks at|
|---|---|---|---|
|`CART`|19.6, 0, -52.4|1.6, 7.6|16.4, -64|
|`EVENING`|15.1, 0, -80|-3, -20|16.1, -66|
|`SALT`|18.4, 0, -55.8|0.4, 4.2|18.1, -64|
|`BROOM`|15.1, 0, -80|-3, -20|16.1, -66|
|`FRAME`|18.4, 0, -55.8|0.4, 4.2|18.1, -64|
|`STOOL`|15.1, 0, -80|-3, -20|22.1, -74|
|`DOORS`|18.6, 0, -55.2|0.6, 4.8|18.6, -48|
|`FRONT`|22.9, 0, -72.4|4.9, -12.4|29.1, -72.4|
|`NIGHT`|15.1, 0, -80|-3, -20|26.1, -75.5|
|`NAMES`|22.9, 0, -73.6|4.9, -13.6|29.1, -73.6|
|`VISE`|22.8, 0, -70.2|4.7, -10.2|26.1, -70.2|
|`COUNTER`|18.4, 0, -57.6|0.3, 2.4|-18, 0|
|`BAG`|-21.5, 0, -2.6||18, -60|
|`NUT`|19.4, 0, -47.6||12.2, -52.6|
|`EndYou`|24.6, 0, -49.6|6.6, 10.4|24.6, -42|
|`EndRosa`|23.2, 0, -44.9||24.4, -49.6|
|`EndElena0`|20, 0, -57.4|1.9, 2.6|24, -48|
|`EndElena1`|28.2, 0, -46.6||25, -49.4|
|`EndElena2`|34.6, 0, -44.2||34, -40|
|`EndRosa2`|17.6, 0, -43.4||16, -38|
|`SAY`|18.6, 0, -56.6|0.6, 3.4|22.1, -70|
|`AFTER`|17.4, 0, -63|-0.6, -3|22.1, -74|
|`CartPush`|17.6, 0, -53.6|-0.4, 6.4|16.9, -58|
|`CartTop`|14.7, 0, -61.9|-3.4, -1.9|14.7, -64.4|
|`Hook`|13.2, 0, -62.4|-4.8, -2.4|10.1, -62.4|
|`GunWall`|14.2, 0, -68.4|-3.9, -8.4|10.1, -68.4|
|`WrenchWall`|13.7, 0, -73.6|-4.4, -13.6|10.1, -73.6|
|`Calendar`|22.4, 0, -65.9|4.4, -5.9|25.6, -65.9|
|`BoardYou`|28.1, 0, -71.7|10, -11.7|29.9, -71.7|
|`PicturesYou`|27.9, 0, -78.5|9.9, -18.5|29.9, -78.5|
|`BenchYou`|22.9, 0, -73.6|4.9, -13.6|29.1, -73.6|
|`Lamp`|16.1, 0, -66.6|-2, -6.6|14.7, -65.2|
|`Slat`|15.7, 0, -62|-2.4, -2|-11.9, 0|
|`CotYou`|14.8, 0, -81.4|-3.2, -21.4|11.7, -82.4|
|`ClockYou`|14.7, 0, -78.2|-3.4, -18.2|12.1, -78.4|
|`PhotoWall`|18.8, 0, -84.1|0.7, -24.1|18.8, -86|
|`BackDoorYou`|25.4, 0, -83|7.4, -23|26.2, -87|
|`SeatYou` (seat 1.63 high)|23.1, 0, -75|5, -15|28.4, -75.7|
|`ShutterIn`|13.4, 0, -62.6|-4.6, -2.6|11.7, -61|
|`LaneDoor`|26.6, 0, -90.4||12, -93|
|`LaneShoot`|21, 0, -93.2||-3, -93.2|
|`CurbYou`|3.5, 0, -46.4||-9.5, -13.4|
|`VanDoor`|21.8, 0, -46.6||21.8, -40|
|`HingeL`|15.6, 0, -52.9|-2.5, 7.1|16, -50.6|
|`HingeR`|21.6, 0, -52.9|3.6, 7.1|21.2, -50.6|
|`SalDoorOut`|-21.5, 0, -2.6||-21.5, 4|
|`CounterYou`|-18.6, 0, 7||-18.6, 12.6|
|`LadderFoot`|6.2, 0, -50.3||12, -50.3|
|`SignYou`|12.4, 3.9, -50.2|-5.7, 9.8|12.2, -52.6|
|`SalCounter`|-18.6, 0, 12.9||-18.6, 7|
|`SalUnder`|-17.4, 0, 12.4||-17.4, 7|
|`SalBlinds`|-18.1, 0, 2.6||-14, -20|
|`SalCurb`|-9.5, 0, -13.4||-3, -13.8|
|`SalCurb2`|-3.6, 0, -13.5||3.5, -46|
|`SalDoorIn`|-21.5, 0, 3.4||-21.5, -3|
|`DinerWindow` (seat 1.62 high)|-15.8, 0, 3.6||-10, 3.6|
|`WindowOver`|-14.5, 10.2, 2.2||15, -60|
|`VanSeat` (seat)|22.4, 2.8, -38||0, -38|
|`VanSeatYou` (seat)|22.4, 2.8, -41.2||0, -41.2|
|`VanBackSeat` (seat)|17, 3.2, -37.9||17, 0|
|`RosaSill`|19.2, 0, -59.2|1.2, 0.8|19.2, -66|
|`ElenaLaptop`|28.4, 0, -76.4|10.3, -16.4|25.1, -76.7|
|`ElenaStool` (seat 1.72 high)|28.4, 0, -75.9|10.3, -15.9|23.1, -75.1|
|`StoolMarco` (seat 1.72 high)|28.4, 0, -71.2|10.3, -11.2|25.1, -71.2|
|`ElenaUp`|28.4, 0, -73|10.3, -13|25.1, -73|
|`ElenaBench`|28.4, 0, -73.6|10.3, -13.6|25.1, -73.6|
|`ElenaBoard`|28.2, 0, -71.2|10.2, -11.2|29.9, -71.4|
|`ElenaRadio`|22.8, 0, -68.2|4.7, -8.2|20.2, -67.4|
|`RadioYou`|20.2, 0, -67.4|2.2, -7.4|22.8, -68.2|
|`ElenaOut1`|28.4, 0, -67.8|10.4, -7.8|27.1, -63|
|`ElenaOut2`|23.6, 0, -64.2|5.6, -4.2|21.1, -58|
|`ElenaOut3`|19.9, 0, -56.8|1.8, 3.2|19.9, -48|
|`ElenaVise`|28.4, 0, -70.6|10.3, -10.6|25.1, -70.2|
|`FridayFrom`|22.4, 0, -1.4||20.6, -14|
|`Curb`|20.9, 0, -14.2||18.6, -60|
|`CurbStep`|20.6, -0.6, -17.4||18.6, -60|
<!-- end -->

## Uses
<!-- uses -->
|Use|Word|where|more|
|---|---|---|---|
|`shutter`|LIFT (hold 1.2 s)|18.1, 1.6, -60.8|Flag shutter · Reach 7|
|`backdoor`|OPEN|25.2, 3.5, -85.8|VerbOn CLOSE · Flag backdoor · Toggle True · Reach 6.5 · Need !on_canDoor|
|`lamp`|LIGHT|14.7, 5.4, -65.2|VerbOn LIGHT OFF · Flag lamp · Toggle True · Reach 6.5|
|`gun_AWM`|HANG|10.4, 7.3, -67|VerbOn TAKE · Flag gun_AWM · Toggle True · Need own_AWM · Reach 6|
|`gun_AKM`|HANG|10.4, 6.4, -66.2|VerbOn TAKE · Flag gun_AKM · Toggle True · Need own_AKM · Reach 6|
|`gun_M4A1`|HANG|10.4, 6.4, -69.5|VerbOn TAKE · Flag gun_M4A1 · Toggle True · Need own_M4A1 · Reach 6|
|`gun_R870`|HANG|10.4, 5.5, -66.2|VerbOn TAKE · Flag gun_R870 · Toggle True · Need own_R870 · Reach 6|
|`gun_UZI`|HANG|10.4, 5.5, -69.7|VerbOn TAKE · Flag gun_UZI · Toggle True · Need own_UZI · Reach 6|
|`gun_USPSD`|HANG|10.4, 4.5, -65.8|VerbOn TAKE · Flag gun_USPSD · Toggle True · Need own_USPSD · Reach 6|
|`gun_KNIFE`|HANG|10.4, 4.5, -67.5|VerbOn TAKE · Flag gun_KNIFE · Toggle True · Need own_KNIFE · Reach 6|
|`gun_DEAGLE`|HANG|10.4, 4.5, -69|VerbOn TAKE · Flag gun_DEAGLE · Toggle True · Need own_DEAGLE · Reach 6|
|`gun_DEAGLEGOLD`|HANG|10.4, 4.5, -70.5|VerbOn TAKE · Flag gun_DEAGLEGOLD · Toggle True · Need own_DEAGLEGOLD · Reach 6|
|`gun_USP`|HANG|10.4, 5.5, -73.8|VerbOn TAKE · Flag gun_USP · Toggle True · Need own_USP,!on_wrenchWall · Reach 6|
|`photo1`|TAKE PHOTO|15.3, 5.4, -85.8|Photo True · Need photo1 · Again True · Always True · Reach 5|
|`photo2`|TAKE PHOTO|16.7, 5.4, -85.8|Photo True · Need photo2 · Again True · Always True · Reach 5|
|`photo3`|TAKE PHOTO|18.1, 5.4, -85.8|Photo True · Need photo3 · Again True · Always True · Reach 5|
|`photo4`|TAKE PHOTO|19.4, 5.4, -85.8|Photo True · Need photo4 · Again True · Always True · Reach 5|
|`photo5`|TAKE PHOTO|20.8, 5.4, -85.8|Photo True · Need photo5 · Again True · Always True · Reach 5|
|`photo6`|TAKE PHOTO|22.1, 5.4, -85.8|Photo True · Need photo6 · Again True · Always True · Reach 5|
|`phone`|READ PHONE|25.1, 3.4, -72|Again True|
|`tito`|READ TITO'S PHONE|25.8, 3.4, -70.9|Again True|
|`cans`|SET UP CANS|21, 2.6, -93.2|Again True|
|`cot`|SLEEP (hold 0.8 s)|12.8, 2, -82.4||
|`tool`|TAKE|14.7, 3.4, -64.4|Reach 6.5|
|`tape`|PEEL (hold 0.8 s)|14.7, 3.5, -64.4|Reach 6.5 · Again True|
|`van`|GET IN|21.8, 3.4, -44.2|Reach 7 · Need van|
|`cart`|PUSH (hold 3.2 s)|17.4, 3.2, -55.8|Flag cartIn · Reach 7|
|`order`|HANG WORK ORDER|29.8, 5.3, -74.4|Reach 6.5|
|`news`|HANG NEWSPAPER|29.8, 7.4, -73.1|Reach 6.5|
|`calendar`|HANG CALENDAR|25.6, 5.4, -65.9||
|`phoneCot`|READ PHONE|13.8, 1.7, -84.9||
|`case`|TAKE CASE|12.4, 2.2, -81.9||
|`canTake`|TAKE RED CAN|26.6, 3.5, -73.2|Reach 6.5|
|`canDoor`|PUT CAN AT THE DOOR|26.6, 3, -85.6|Reach 7|
|`pictures`|PIN NINETEEN PICTURES (hold 6 s)|29.8, 5.6, -78.5||
|`slat`|LOOK|15.1, 4.5, -60.9|Reach 4|
|`frame`|TAKE PICTURE|25.4, 3.6, -74.6||
|`nail3`|HANG PICTURE|18.1, 5.6, -85.8||
|`notebook`|PIN NOTEBOOK|29.8, 5.6, -78.5||
|`clock`|SET CLOCK|12.4, 2.6, -78.4||
|`cap`|HANG CAP|10.3, 5.5, -62.9||
|`newsElena`|READ NEWSPAPER|29.8, 7.4, -71.6|Paper news_elena · Again True · Reach 6.5|
|`greaseL`|GREASE (hold 1.4 s)|15.9, 4.4, -50.5||
|`greaseR`|GREASE (hold 1.4 s)|21.3, 4.4, -50.5||
|`front`|PIN|29.8, 5, -71.4|Reach 6.5|
|`stool`|PUSH (hold 1.2 s)|28.4, 1.8, -71.2|Flag stoolGiven · Need night|
|`pay_shoe`|PUT SHOE MAN|25.2, 3.4, -72.9|Reach 6|
|`pay_laundry`|PUT LAUNDRY|25.2, 3.4, -74|Reach 6|
|`pay_sal`|PUT SAL|25.2, 3.4, -75.1|Reach 6|
|`drawer`|OPEN DRAWER|24.6, 2.6, -76.9|Flag drawerOpen · Need eightDrawer|
|`vise`|HOLD (hold 1.6 s)|24.2, 3.8, -70.2|Again True|
|`photo4pin`|PIN PHOTO|25.6, 4, -65.8||
|`salDoor`|OPEN|-22.6, 3.6, -0.1|Flag salDoor · Need salVisit · Reach 7|
|`envelope`|PUT DOWN ENVELOPE|-18.6, 3.7, 9.2||
|`bag`|TAKE FOOD|-19.6, 4.2, 9.4||
|`bagDown`|PUT DOWN FOOD|25.1, 3.4, -73||
|`food`|PUT FOOD|26.4, 3.5, -74.6|Reach 6.5|
|`wrench`|PEEL (hold 0.8 s)|12.9, 4.1, -49.7|Reach 6.5|
|`nut`|TAKE NUT|12.2, 10.6, -52.1|Reach 8|
|`bolt`|HOLD (hold 4.5 s)|12.2, 10.6, -52.1|Reach 8|
|`shutterDown`|PULL DOWN (hold 1 s)|11.8, 4.6, -61.3||
|`seat`|SIT|23.1, 1.7, -75||
|`light`|LIGHT|25.4, 3.4, -74.9|Reach 8|
|`nail4`|HANG PHOTO|19.4, 5.6, -85.8||
|`nail5`|HANG PHOTO|20.8, 5.6, -85.8||
|`nail6`|HANG PHOTO|22.1, 5.6, -85.8||
|`wrenchWall`|HANG HIS WRENCH|10.4, 5.3, -73.8||
|`write`|WRITE|15.3, 4.2, -85.8||
<!-- end -->

## Flags
<!-- flags -->
|Flag|what it does|
|---|---|
|`bagOnBench`|BenchBag (show)|
|`bagPacked`|SalBag (show)|
|`calendarHung`|Calendar (show)|
|`camOff`|CamLight (dark)|
|`canAtDoor`|CanDoor (show)|
|`canSpare`|CanSpare (show)|
|`cansOut`|SalCans (show)|
|`capOnHook`|Cap (show)|
|`cartIn`|Cart (slide), CartBody (solid)|
|`case`|Case (show)|
|`crooked`|Crooked (show)|
|`cross`|SignGlow (show), edge Curb (goes away)|
|`dentedHers`|CanDentedHers (show)|
|`dentedYours`|CanDentedYours (show)|
|`drawerOpen`|Drawer (slide)|
|`eightDrawer`|EightDrawer (show)|
|`eightLaptop`|EightLaptop (show)|
|`env_laundry`|Envelope_laundry (show)|
|`env_sal`|Envelope_sal (show)|
|`env_shoe`|Envelope_shoe (show)|
|`envelopeDown`|SalEnvelope (show)|
|`foodGiven`|FoodHers (show)|
|`frameThere`|Frame (show), CanFrame (show)|
|`frontHung`|Board (show)|
|`gun_AKM`|Gun_AKM (show)|
|`gun_AWM`|Gun_AWM (show)|
|`gun_DEAGLE`|Gun_DEAGLE (show)|
|`gun_DEAGLEGOLD`|Gun_DEAGLEGOLD (show)|
|`gun_KNIFE`|Gun_KNIFE (show)|
|`gun_M4A1`|Gun_M4A1 (show)|
|`gun_R870`|Gun_R870 (show)|
|`gun_USP`|Gun_USP (show)|
|`gun_USPSD`|Gun_USPSD (show)|
|`gun_UZI`|Gun_UZI (show)|
|`herPapers`|Papers (show)|
|`herPhone`|PhoneHers (show)|
|`herThings`|Laptop (show), LaptopGlow (show), Radio (show), LampHers (show)|
|`ladder`|Ladder (show)|
|`lamp`|lamp L1, lamp L2|
|`lampHers`|lamp L3|
|`listHung`|Board (show)|
|`money`|Money1 (show), Money2 (show)|
|`names1`|Names1 (show)|
|`names2`|Names2 (show)|
|`names3`|Names3 (show)|
|`newsElena`|NewsElena (show)|
|`newsHung`|Board (show)|
|`newsTurned`|NewsMine (slide), NewsHers (slide)|
|`notebookPinned`|Notebook (show)|
|`nutOnSign`|SignNut (show), SignNoise (sound)|
|`orderHung`|Board (show)|
|`paid_laundry`|Cash_laundry (show)|
|`paid_sal`|Cash_sal (show)|
|`paid_shoe`|Cash_shoe (show)|
|`phoneAtCot`|PhoneYours (hide), PhoneCot (show)|
|`phoneInVise`|PhoneVise (show)|
|`photo1`|Photo1 (show)|
|`photo2`|Photo2 (show)|
|`photo3`|Photo3 (show)|
|`photo4`|Photo4 (show)|
|`photo4OnBench`|Photo4Bench (show)|
|`photo4Pinned`|Photo4Pinned (show)|
|`photo5`|Photo5 (show)|
|`photo6`|Photo6 (show)|
|`pictures1`|Pictures1 (show)|
|`pictures2`|Pictures2 (show)|
|`pictures3`|Pictures3 (show)|
|`pictures4`|Pictures4 (show)|
|`pinDoor`|PinDoor (show)|
|`pinRoof`|PinRoof (show)|
|`pistolOnBench`|WrenchBench (show)|
|`salBlinds`|SalBlindDownW (hide), SalBlindUpW (show), SalBlindDownE (hide), SalBlindUpE (show)|
|`salClosed`|SalChairEL (hide), SalChairUpEL (show), SalChairER (hide), SalChairUpER (show), SalChairWL (hide), SalChairUpWL (show), SalChairWR (hide), SalChairUpWR (show)|
|`salCup`|SalCup (show)|
|`salLight`|lamp D1, lamp D2|
|`shutter`|Shutter (shutter)|
|`spyPhone`|SpyPhone (show)|
|`stoolGiven`|Stool (slide)|
|`tape1`|Tape1 (show)|
|`tape2`|Tape2 (show)|
|`tape3`|Tape3 (show)|
|`tape4`|Tape4 (show)|
|`tape5`|Tape5 (show)|
|`tool1`|ToolCutters (show)|
|`tool2`|ToolStrap (show)|
|`tool3`|ToolTorch (show)|
|`tool4`|ToolScope (show)|
|`tool5`|ToolPliers (show)|
|`van`|Van (car)|
|`vanBack`|VanBack (show)|
|`viseShut`|ViseLever (lever)|
|`wrenchHung`|WrenchHung (show)|
|`wrenchTape`|WrenchTape (show)|
|`wrenchThere`|Wrench (show)|
<!-- end -->

## Looks and cameras
For `data.looks`:
<!-- looks -->
|Look|at|reach|cone|
|---|---|---|---|
|`square`|14.7, 0.3, -64.4|20|14|
|`hook`|10.3, 5.6, -62.9|14|9|
|`case`|11.7, 2, -81.9|14|14|
|`clock`|12.4, 2.5, -78.4|12|10|
|`ladder`|12.3, 2.6, -50.3|22|14|
|`friday30`|25.6, 5.1, -65.9|10|8|
|`window`|-14.5, 13.4, 0|90|7|
<!-- end -->
Folder `Cams`: a part each, its CFrame is the camera.
<!-- cams -->
|Cam|eye|looks at|
|---|---|---|
|`Shop`|19.6, 4.5, -52.4|17.4, 3.8, -72|
|`Window`|15.4, 4.5, -62|-14.5, 13.4, 0|
|`Twenty`|-14.5, 13.6, -0.9|18.4, 3.4, -57|
|`Calendar`|22.6, 5, -65.4|25.6, 5.2, -65.9|
|`GunWall`|15.4, 4.6, -68.4|10.1, 5.2, -68.4|
|`Board`|27.2, 4.6, -71.7|29.9, 5.8, -71.7|
|`Bench`|22.2, 4.6, -69|26.4, 3.4, -74.4|
|`Vise`|22.9, 4.7, -69.7|24.6, 3.8, -70.2|
|`Say`|23.1, 3.6, -75|28.4, 4.1, -75.9|
|`Counter`|-18.6, 4.5, 7|-18.6, 4.4, 13|
|`Street`|18.6, 4.3, -21.8|18.6, 6.6, -60|
|`StreetFar`|18.6, 4.3, -1|18.6, 6.4, -60|
|`Sign`|12.4, 8.4, -50.2|12.2, 10.7, -52.5|
|`Lane`|25.6, 4.5, -91.6|-10, 3.4, -93.6|
<!-- end -->

## Tests
- `python3 make.py walk uses` (20 s, no engine): a body of 2 x 5 from the first place to every mark in four visits; every use in the beat it is for: near enough to his eyes and nothing in between, by the rules of `Use.lua` (list `WHEN` in plan.py).
- `python3 tests/world.py maps Map_Hideout` (1 s, no engine): what Props, Maps and Places would stumble over. That "nothing follows" the flags `backdoor` and `salDoor` is no mistake: the hinges come out of the door models.
- `tools/play.py PLACE --quick --secs 112 --server maps/Map_Hideout/walk_server.lua@1 --client maps/Map_Hideout/walk_client.lua@1`: the path finder of the engine to every mark, then the real body walks through shop, lane, street, Sal and up the ladder and down, looks at every use (`--secs 170`: then he also runs and jumps against the borders).
- `python3 see.py x --count` (40 s, no engine): triangles in 16 views, things behind walls counted too. Now 25 to 133 k, only out of Sal's window to the open shop 174 k (`salout`): the look must not add there, `House_Far_a` 12 k and the sedan 11 k are the first to make lighter.
- In H1 to H4 the marks behind the curb and at Sal's cannot be reached: that is the edge he does not cross before the flag `cross`.

## State
Grey version with final measures: rooms, bodies, marks, uses, everything that moves. Next: the look (light per time of day, surfaces, small things, the lane, Sal's room, ends of the street).
