-- light and weather of Map_M4b (the ride), same form as AlleyData. The street moves, so its lamps are not here: StreetLoop hands five real lights from street lamp to street lamp and lays their shine on the wet road.
-- What stands still: the van with its small lamp, the road under it. Sky, haze and colours: `look` (the same numbers stand as attributes on the map, written from maps/Map_M4b/layout.json)
return {
	look = {
		ClockTime = 10, GeographicLatitude = 75, Brightness = 0.55, BrightnessLow = 0.2, ColorShift_Top = Color3.fromRGB(190, 206, 240), Ambient = Color3.fromRGB(74, 84, 102), AmbientLow = Color3.fromRGB(86, 98, 120), OutdoorAmbient = Color3.fromRGB(88, 102, 126),
		EnvDiffuse = 0.25, EnvSpecular = 1, Exposure = 0.45, AtmoDensity = 0.3, AtmoOffset = 0, AtmoHaze = 1.5, AtmoGlare = 0, AtmoColor = Color3.fromRGB(62, 74, 94), AtmoDecay = Color3.fromRGB(42, 52, 68), AtmoStart = 30,
		CCContrast = 0.07, CCBrightness = 0.015, CCSaturation = 0.02, CCTint = Color3.fromRGB(250, 252, 255), BloomIntensity = 0.6, BloomSize = 20, BloomThreshold = 1.1,
	},
	tour = { { "Gunner", true }, { "Bench", false } },
	ramps = {},
	ground = {
		{ "Van", -3.2, 3.2, -9, 8.9, 2.35, "dry" },
		{ "Road", -16, 16, -120, 330, 0, "asphalt" },
	},
	zoneBoxes = { { "VAN", -400, 400, -400, 400 } },
	zones = { VAN = { "V1" } },
	runoff = {},
	glints = {},
	covers = { { "Van", -3.3, 3.3, 2.2, 8.5, -9, 8.9 } }, -- it never rains inside
	curtains = { { "Van", -3, 3, 2.4, 8, 9, 9 } }, -- but behind the open doors one sees it fall
	drips = {},
	streams = {},
	steam = {},
	puddles = {},
	lamps = {
		{ id = "V1", kind = "bulb", pos = { 0, 7.3, 2.9 }, color = { 255, 222, 178 }, brightness = 1, range = 18, angle = 0, zone = "VAN", flicker = "no", aim = false, shadow = 0 },
	},
	cams = {
		Gunner = { pos = { 0, 6.85, 5.6 }, look = { 0, 3, 60 } },
		Bench = { pos = { -2, 6.6, 1.4 }, look = { 1, 4, 30 } },
	},
}
