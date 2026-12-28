# LOOK_GUIDE: the light of a map in ten minutes

One file per map: `src/shared/Look/<Map_X>.lua`, a table. The game reads it by the name of the map in the world, nothing else has to be told to anybody. All words: head of `src/shared/LookKit.lua` (every key may be missing). Studs, colours 0..255.

```lua
return {
	look = { Brightness = 0.3, Ambient = { 66, 75, 93 }, OutdoorAmbient = { 80, 92, 114 } }, -- sky light, air, colours. What you leave out comes from a good night (or day)
	rain = 0.6, wet = 1,
	lamps = { { id = "A1", kind = "barn", pos = { -5.2, 9.1, 15 }, color = { 255, 220, 178 }, brightness = 5, range = 28, angle = 118, aim = { 0.09, -1, 0.14 }, zone = "row1", shadow = 1, flicker = "no", lit = 13 } },
	zoneBoxes = { { "Alley", -7, 7, 0, 40 } },
	zones = { Alley = { "A1", "K1", "N1" } },
	ground = { { "Alley", -7, 7, 0, 40, 0, "asphalt" } },
	covers = { { "Awning", 9.5, 30.5, 0, 10.4, -60, -53 } },
}
```
