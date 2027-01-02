# Map_Church (M4, beat 4.9 `church`, scene 3 ELENA)
Made by `python3 maps/Map_Church/make.py` (writes layout.json, src/shared/Look/Map_Church.lua, top.png, this file). Build step: `build/55_map_church.lua`. Change numbers only in make.py, words of this page in readme.py.

![plan](top.png)

-z = altar, +x = right hand of the player who comes in. Floor of the church y 0, raised part y 1, porch -0.6, forecourt -2.4, road -3. Inside 40 wide, 80 long, 41 high under the ridge.

Names out of story/script_m4.json: `CHURCH`, `Row3`, `SideDoor`.
**The place.** A parish with one aisle: there was money for the arches on the right only, on the left flat pillars answer them. The big door has been shut for years, people use the small one at the side. Everything here costs a coin or was brought by somebody: the lamp on a coin box, the shelf with food people leave for people, the bucket under the leak. No figures, no crosses.
**The way.** Gate, small lit door and side aisle lie in one line: he sees the porch lamp from the first second. Inside the aisle leads to the coin lamp half way on the right and to the three rows of candles at its end, the moonlit nave stands behind the arches on his left.
**The scene.** Row4, Row3End, CoinBox have a free line to her face: no column, no bench. From Row6 he sees her head and shoulders over the backs of the pews (they are 3.4 high), the pillar with the box and the lamp in one picture. The candles are 36 studs away from her: when the lamp goes out the room stays readable, her face does not.

## How the mission drives it
| what | how |
|---|---|
| start | `map Map_Church, CHURCH` (he stands in the forecourt in the rain, the van behind him in the gate) |
| side door | flag `sideDoor`: open at `enter:PORCH`, shut again at `enter:AISLE` (it swings in to the wall and is solid while shut), open for Rosa at the end. Sounds door_open, door_shut |
| clack, dark | `power coin, off` (flag `dark_coin`), `power coin, on` = light. Lamps K1, K2 and the glowing glass go, a dark bulb stays |
| coins | they lie between her and the end of the pew, he sees them from the aisle. Flags `coin1`, `coin3` = this one is gone · `coinStraight` = the middle one is pushed into the line (0.5 s) |
| SEND COIN TAKE | choices of the scene. The uses `coin` and `folder` are there too if you want them as buttons of the place |
| folder, her phone | flags `folderTaken`, `phoneTaken`: not on the bench any more (she has it in her hands) |
| Elena | seat `Row3` (her back to him) · `Row3Side` = the same seat turned 45 degrees to the aisle (chest and legs together), her head does the rest to the lamp or to him · to the box: `ElenaStep` > `ElenaAtBox`, about four steps · at the end `ElenaStand`, out by `ElenaOut` |
| you | `Enter` > `Row6` > `Row4` > `Row3End` > `CoinBox` > `Folder` |
| Rosa | `SideDoor`: she stands on the porch (y -0.6), one foot goes on the step stone (top y 0, z 1.3 to 2.7) |
| van | model `Van` in Moving stands behind the gate from the start. Path vanArrive, vanLeave. Closed: nobody climbs in here |
| look led | marks `CamXTo` are the points of the 7 camera notes: CamRow6To (her back), CamBoxTo, CamWindowTo (tall window, for both dark parts), CamRow3To (her face), CamCoinsTo, CamSlotTo, CamDoorTo (Rosa) |
| rain | outside Graphics.rain; inside only the water on the panes and its shadows on the floor (beams of the map, they move by themselves) |

## Areas
|name|x|z|y|
|---|---|---|---|
|FORECOURT|-26 .. 21.3|11.2 .. 34|-2.4 .. 9|
|PORCH|11.6 .. 20.4|1.4 .. 11|-2.4 .. 9|
|CHURCH|-20 .. 20|-80 .. 0|0 .. 12|
|DOOR|13 .. 19|-6 .. 1.2|0 .. 9|
|AISLE|12.4 .. 20|-30.5 .. -6|0 .. 9|
|ROW3|1 .. 13|-45.8 .. -38.6|0 .. 9|
|SIDEALTAR|13 .. 20|-50 .. -37.5|0 .. 9|

## Marks (lower side = ground, looks along -Z of the part)
|name|x, y, z|looks to x, z|for|
|---|---|---|---|
|CHURCH|15.5, -2.4, 28|16, 0|checkpoint: he got out of the van, the small lit door is straight in front of him|
|YouPorch|16, -0.6, 5.4|16, -20|under the roof, before the side door|
|Enter|16, 0, -3.4|16, -60|inside, end of the side aisle: lamp half way on the right, candles at the far end, the moonlit nave through the arches|
|Row6|16.6, 0, -35.6|4.8, -42.1|shot 1, 2: he stops here behind her, between two columns. Free line to her back, to the lamp and to the windows|
|Row4|15.2, 0, -37.4|4.8, -42.1|shot 4: first move nearer|
|Row3End|11.4, 0, -41.3|4.8, -42.1|shot 4, 5: end of her row, her face from the side|
|CoinBox|17.9, 0, -38|17.9, -60|at the box: his hand reaches the slot; her row is on his right|
|ElenaAtBox|16.9, 0, -38.2|18.3, -29.4|shot 3: she stands beside the box and looks at him in row 6, light on her whole face|
|Folder|14.4, 0, -41.8|9.6, -42.6|last shot: he takes the folder. From here he sees Rosa in the door too|
|Row3|4.8, 0, -42.22|4.8, -80|Elena's seat in the third row, her back to him · SEAT|
|Row3Side|4.8, 0, -42.22|14.8, -52.2|the same seat, turned 45 degrees to the aisle: her head does the rest, to the lamp or to him · SEAT|
|ElenaStep|8.6, 0, -44|16, -40.9|out of her row, first of four steps to the box|
|ElenaStand|9.6, 0, -42.5|14.4, -41.8|she stands up and holds out the folder|
|ElenaOut|14.6, 0, -6|16, 6|goes out before him|
|SideDoor|15.4, -0.6, 3.4|14.4, -41.8|ROSA: outside, close to the step stone (top y 0, z 1.3 to 2.7): one foot goes on it, she never comes in. The wet street with the van is behind her|
|RosaCar|13, -2.4, 32|15.5, 20|beside the van|
|BigDoor|-4.4, 0, -3|-4.4, -60|the big door from inside, shut for years|
|Altar|-4.4, 1, -66|-4.4, -80|before the altar|
|Candles|15.8, 0, -74.4|15.8, -80|before the three rows of candles|
|Bench1|-9, -2.4, 31.4|-9, 20|seat in the forecourt · SEAT|
|VanDoor|15.5, -2.4, 36.8|16, 20|where he gets out|
|CamFacade|13.5, 2.1, 29.5|1, 0|arrival: the dark front, the small lit door|
|CamEnter|16, 4.5, -4|12.6, -40|first look inside|
|CamRow6|18.3, 4.5, -29.4|8.6, -42|shot 1: lamp, box and her back in one picture|
|CamWindow|18.3, 4.5, -29.4|-20, -43|shot 3, 5: in the dark the look goes to the tall window with the rain|
|CamBox|18.3, 4.5, -29.4|16.9, -38.2|shot 3: she stands at the box|
|CamRow4|15.2, 4.5, -37.4|4.8, -42.2|shot 4: first move|
|CamRow3|11.4, 4.5, -41.3|4.8, -42.2|shot 4: her face from the side|
|CamCoins|10.4, 4.5, -43.2|7.2, -42.1|shot 6: the coins on the seat|
|CamSlot|17.9, 4.5, -38|18.1, -39.8|shot 6: his hand at the slot|
|CamDoor|14.4, 4.5, -41.8|15.5, 3.4|shot 7: Rosa in the door against the wet street|

## Uses
|id|x, y, z|words|note|
|---|---|---|---|
|coin|18.1, 3.8, -39.8|Verb COIN, Again True, Reach 6.5|only if COIN is a button of the place and not a choice of the scene|
|folder|1.5, 1.62, -42.25|Verb TAKE, Label FOLDER, Reach 14|the same, with flag folderTaken|

## Paths
|name|points|
|---|---|
|vanArrive|52, -3, 43 > 40, -3, 43 > 28, -3, 44 > 15.5, -3, 44.4 ({'Speed': 20, 'Stop': True})|
|vanLeave|15.5, -3, 44.4 > -8, -3, 43 > -34, -3, 43 > -52, -3, 43 ({'Speed': 22, 'Start': True})|

## Lamps (Lights.Lamp_<id>, zone = word of `power`)
|id|x, y, z|kind|zone|range|flicker|
|---|---|---|---|---|---|
|K1|17.6, 9.45, -36.54|barn|coin|36|no|
|K2|14.4, 6.6, -35.6|bulb|coin|18|no|
|C1|13.4, 5.6, -75.9|candle|candles|18|candle|
|C2|15.8, 5.9, -75.4|candle|candles|26|candle|
|C3|18.2, 5.6, -75.9|candle|candles|18|candle|
|A1|-4.4, 6.8, -69.2|candle|altar|24|candle|
|N1|-17.2, 7.4, -13.2|candle|candles|24|candle|
|W1|-18.8, 18.7, -18|moon|moon|44|no|
|W2|-18.8, 18.7, -40|moon|moon|44|no|
|W3|-18.8, 18.7, -62|moon|moon|44|no|
|D1|16, 8, 2.5|bulb|porch|28|no|
|G1|11.2, 6.2, 32.6|bulb|porch|30|no|
|D2|15.4, 6.4, -0.9|bulb|porch|14|no|
|S1|20.5, 18.5, 49.8|cobra|street|50|no|

W1 to W3 are the moon in the windows, never switch them. 28 candles burn: places in Look.candles, for `Flames.candles`; until then small glowing flames of the map.

Moving things: SideDoor (sideDoor), Coin1 Coin2 Coin3, Folder, ElenaPhone, Van. Rooms for the sound: church, awning (porch). Noise: drip in the bucket, spot_mains at K1, spot_gutter at the porch.

## Test
Tested in Rustudio (28 Dec): path finding with a body 2 x 5 from the start to all 19 standing marks (bench and pew: the place in front of the seat), room and floor at each; side door shut = nobody gets in; the real body walked 27 goals (marks and corners) and ran and jumped 3 times against the borders, never stuck, never out; no hole in floor or roof. The flags dark_coin and sideDoor work through Props. Pictures from all scene places.
Not tested: the scene itself with real people, the van on its path, the sounds, Graphics with Look/Map_Church (Graphics reads only Map_M1 today, pictures were made with the lamps of the map all on), a phone.
How: `python3 tools/play.py PLACE --quick --secs 95 --server maps/Map_Church/walk_server.lua@2 --client maps/Map_Church/walk_client.lua@2`. Pictures: look_client.lua (write `local CAMS, MEN = "CamRow6;CamRow6+dark_coin", "Row3"` in front of it).
Known: pews, columns, arches, windows, altar, confession box, van, folder are simple shapes now. The finished models take their places by themselves when build/data/catalog.json and the asset table know them (names: ChurchPew ChurchColumn ChurchArch ChurchWindowA-C ChurchDoor ChurchAltar ConfessionBox FloorCandle RosaVan It_Folder It_Phone Sq_Bench Sq_TreeOrange). The moon comes from ClockTime 14.9, Latitude 40 (sun.json): do not change them, the light patches on the floor belong to it.
