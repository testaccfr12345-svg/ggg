# LOOK_GUIDE: the light of a map in ten minutes

One file per map, `src/shared/Look/<Map_X>.lua`, a table. The game finds it by the name of the map in the world. All words: head of `src/shared/LookKit.lua`; every one may be missing. Studs, colours 0..255.

```lua
return {
	day = false, rain = 0.6, wet = 1,
	look = { ClockTime = 10, Latitude = 75, Brightness = 0.3, Ambient = { 66, 75, 93 }, OutdoorAmbient = { 80, 92, 114 } }, -- the rest comes from M:look of your build step, then from a plain night or day
	lamps = { { id = "A1", kind = "barn", pos = { -5.2, 9.1, 15 }, color = { 255, 220, 178 }, brightness = 5, range = 28, angle = 118, aim = { 0.09, -1, 0.14 }, zone = "row1", shadow = 1, flicker = "no", lit = 13 } },
	zoneBoxes = { { "Alley", -7, 7, 0, 40 } }, -- where the eye is: name, x0, x1, z0, z1 (, y0, y1 when floors lie over each other)
	zones = { Alley = { "A1", "K1", "N1" } }, -- which lamps burn there, most important first (4, 6 or 9 of them)
	ground = { { "Alley", -7, 7, 0, 40, 0, "asphalt" } }, -- "dry" = no shine
	covers = { { "Awning", 9.5, 30.5, 0, 10.4, -60, -53 } }, -- no rain under it: name, x0, x1, y0, y1, z0, z1
	cams = { P1 = { pos = { 2, 4.5, -10 }, look = { 0, 6, 60 } } }, tour = { { "P1", true } },
}
```

## Ten minutes
1. Sky light and lamps first, everything else later. Every lamp of the list hangs in the map as `Lights.Lamp_<id>` (`M:lamp` does it).
2. One box per room or stretch of street, and for each the lamps one sees from there. Light goes through walls: a lamp behind a wall does not belong into the list of this room.
3. `python3 tests/look/offline.py Map_X` (seconds, no engine): which lamps burn at every camera (`*` = with shadow), lamps that hang elsewhere than the list says, flags, hours, power cuts.
4. One engine picture with `--normal` at the end.

## Flags the light obeys (word `flag` or `power`, attribute `F_..`)
`dark_<zone>` this circuit is out, `dark_all` every lamp with a wire (moon, candles, fire, headlights stay) · `broke_<id>` shot · `flag = "lamp1"` in a lamp: burns only while it is set, `"!lamp1"` until then · `time = h2_night`: another hour out of `times`. Write zones in the flag exactly as in the list. Tubes blink when the power comes back.

## Numbers that work (the engine's own formula, taken from Studio)
| | Brightness | Ambient | OutdoorAmbient | lamps |
|---|---|---|---|---|
| wet street, night | 0.3, ClockTime 10, Latitude 75 (a high sun as moon: at night hours a picture sky goes black) | 66,75,93 | 80,92,114 | barn 4 to 5, range 28 · street lamp 4.6, range 46, angle 92 · tube 1.3 to 2.8 · bulb 2, range 21 |
| dark house, storm | 0.3 to 0.9 | 58,66,84 up to 104,116,140 | a little more than Ambient | few, warm, shadow 1; moon through windows = kind `moon`, 2.6 to 4 |
| clear day | 2.4 to 2.7 | 74,75,80 | 100,103,110 | none. Bloom threshold 1.7 or more, else white things glow |

- **Light on a surface** = its colour x lamp colour x Brightness x cosine, full up to 0.71 of Range, then gone at Range. Longer range = bigger pool, not a brighter one.
- **Fog** grows with the fourth power of AtmoDensity. Seen at 100 studs: 0.30 = 8 %, 0.40 = 23 %, 0.50 = 46 %, 0.55 = 60 %, 0.60 = 73 %. Under 0.45 nobody sees fog.
- **Colour of night fog** is AtmoColor times the dark sky: 70,82,102 fades into black. Fog you want to see needs 170 to 255.
- AtmoHaze over 0 paints over the lower part of a sky picture.
- LOW has no shadows of sun and moon: `BrightnessLow`, `AmbientLow`, else we take a third (day: half) of the sun and 15 % more Ambient.

## Mistakes
- **Black holes:** Ambient under about 55,60,75. A dark floor (asphalt) then has nothing left. Lift Ambient, not Exposure.
- **Flat:** more Ambient and no lamps. Light must come from somewhere: one strong lamp, dark beside it, something light behind a man.
- **All orange:** every lamp warm. Warm = where people are, greenish tube = empty way, cold white = you can be seen, red = one sign only.
- **Light through the wall:** too many lamps in `zones`, or range too long.
- **Forgotten `lit`** (radius on the floor in which one is seen, 0 = nobody sees you by it) and **`day = true`** on a day map: the brains hide the player by them.
- Hands and guns have their own small light, day maps none. Nothing to do for you.
