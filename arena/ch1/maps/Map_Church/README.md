# Map_Church (M4, beat 4.9 `church`, scene 3 ELENA)
Made by `python3 maps/Map_Church/make.py` (writes layout.json, src/shared/Look/Map_Church.lua, top.png, this file). Build step: `build/55_map_church.lua`. Change numbers only in make.py, words of this page in readme.py.

![plan](top.png)

-z = altar, +x = right hand of the player who comes in. Floor of the church y 0, raised part y 1, porch -0.6, forecourt -2.4, road -3. Inside 40 wide, 80 long, 41 high under the ridge.

**The place.** A parish with one aisle: money was there for the arches on the right only, on the left flat pillars answer them. Everything here costs a coin or was brought by somebody: the lamp on a coin box, the shelf with food people leave for people, the bucket under the leak. No figures, no crosses.
**The way.** Forecourt (gate behind him, van in front of it) > stairs > porch > door > low and dark under the gallery (11 high) > the high nave. From `You1` he sees the one warm lamp through the arches and her back before it; from there the centre aisle goes over patches of moonlight.
**Why she sits there.** Row 3, outer end: the coin box stands beside the end of her pew, she reaches it without getting up, three coins lie ready. Behind her (seen from `YouTalk`) the candles stand left of her head and the lamp right of it. When the lamp goes out the candles are what is left.

## How the mission drives it
| what | how |
|---|---|
| start | `map Map_Church, CHURCH` (he stands at the gate in the rain, van behind him) |
| door | use `door` sets the flag `churchDoor` by itself, both leaves swing in and stay open (Rosa needs them open). Shut again: `flag churchDoor, false` |
| clack, dark | `power coin, off` (flag `dark_coin`), `power coin, on` = light. Works today: both lamps K1 K2 and the glowing glass go out, a dark bulb stays |
| coins | flag `coin1` = the first is gone, `coin3` = the third is gone, `coinStraight` = she pushes the middle one into the line (0.5 s) |
| COIN of the player | use `coin` at the box (from `YouCoin`), or a choice in the scene |
| folder | use `folder`: it is gone afterwards by itself |
| Elena | `sit` on mark `Elena` (pose sit_chair) · turned: same seat, mark `ElenaTurn` (45 degrees left, her head does the other 70: chest and legs stay together) · stands: `ElenaStand` · leaves: `ElenaAisle` or through the row to `ElenaOut`, `ElenaPorch` |
| Rosa | mark `Rosa`: on the porch, close to the step stone. One foot goes on it (top y 0, z 1.3 to 2.7), she is not lower than y -0.6. From `YouTalk` and `YouOut` she stands in the open door |
| van | model `Van` in Moving stands at the gate from the start. Drive.go("Van", "vanArrive") or "vanLeave". Closed: nobody climbs in here. The next part starts under black |
| cameras | mark `CamX` = the eye (its lower side), mark `CamXTo` = what it looks at: `{ "shot", "CamBack", "CamBackTo" }` |
| rain | Graphics.rain as everywhere, inside only the drops on the glass and their shadows on the floor (beams of the map, they move by themselves) |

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
|Row6|17.3, 0, -27.7|7, -42.1|shot 1, 2: he stops here behind her. Free line to her back, to the lamp and to the windows|
|Row4|15.2, 0, -37.4|7, -42.1|shot 4: first move nearer|
|Row3End|11.4, 0, -41.3|7, -42.1|shot 4, 5: end of her row, her face from the side|
|CoinBox|17.9, 0, -38|17.9, -60|at the box: his hand reaches the slot; her row is on his right|
|ElenaAtBox|16.9, 0, -38.2|17.3, -28|shot 3: she stands beside the box and looks at him in row 6, light on her whole face|
|Folder|14.4, 0, -41.8|9.6, -42.6|last shot: he takes the folder. From here he sees Rosa in the door too|
|Row3|7, 0, -42.22|7, -80|Elena's seat in the third row, her back to him · SEAT|
|Row3Side|7, 0, -42.22|16, -40.9|the same seat, sideways: her face to the lamp · SEAT|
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
|CamRow6|17.3, 4.5, -27.7|9.2, -42|shot 1: lamp, box and her back in one picture|
|CamWindow|17.3, 4.5, -27.7|-20, -43|shot 3, 5: in the dark the look goes to the tall window with the rain|
|CamBox|17.3, 4.5, -27.7|16.9, -38.2|shot 3: she stands at the box|
|CamRow4|15.2, 4.5, -37.4|7, -42.2|shot 4: first move|
|CamRow3|11.4, 4.5, -41.3|7, -42.2|shot 4: her face from the side|
|CamCoins|11.4, 4.4, -42.6|4.6, -42.2|shot 6: the coins on the seat|
|CamSlot|17.9, 4.5, -38|18.1, -39.8|shot 6: his hand at the slot|
|CamDoor|14.4, 4.5, -41.8|15.5, 3.4|shot 7: Rosa in the door against the wet street|

## Uses
|id|x, y, z|words|note|
|---|---|---|---|
|coin|18.1, 3.8, -39.8|Verb COIN, Again True, Reach 6.5|only if COIN is a button of the place and not a choice of the scene|
|folder|2.6, 1.62, -42.25|Verb TAKE, Label FOLDER, Reach 14|the same; the folder on the bench is gone afterwards by itself|

## Paths
|name|points|
|---|---|
|vanArrive|52, -3, 43 > 40, -3, 43 > 28, -3, 44 > 15.5, -3, 44.4 ({'Speed': 20, 'Stop': True})|
|vanLeave|15.5, -3, 44.4 > -8, -3, 43 > -34, -3, 43 > -52, -3, 43 ({'Speed': 22, 'Start': True})|

## Lamps (Lights.Lamp_<id>, zone = word of `power`)
|id|x, y, z|kind|zone|range|flicker|
|---|---|---|---|---|---|
|K1|17.4, 9.7, -37.3|barn|coin|32|no|
|K2|14.4, 6.6, -35.6|bulb|coin|18|no|
|C1|13.4, 4.9, -75.6|candle|candles|20|candle|
|C2|15.8, 5.2, -75.2|candle|candles|24|candle|
|C3|18.2, 4.9, -75.6|candle|candles|20|candle|
|A1|-4.4, 6.8, -69.2|candle|altar|22|candle|
|W1|-18.8, 18.7, -18|moon|moon|44|no|
|W2|-18.8, 18.7, -40|moon|moon|44|no|
|W3|-18.8, 18.7, -62|moon|moon|44|no|
|D1|16, 7.9, 4.6|bulb|porch|24|no|
|S1|20.5, 18.5, 49.8|cobra|street|46|no|

W1 to W3 are the moon in the windows, never switch them. 30 candles burn: places in Look.candles, for `Flames.candles`; until then small glowing flames of the map.

Moving things: DoorL DoorR (churchDoor), Coin1 Coin2 Coin3, Folder, Van. Rooms for the sound: church, awning (porch). Noise: drip in the bucket, spot_mains at K1, spot_gutter at the porch.
