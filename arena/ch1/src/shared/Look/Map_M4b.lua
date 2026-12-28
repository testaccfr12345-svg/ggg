-- light and weather of Map_M4b (the ride), same form as AlleyData. The street moves, so its lamps are not here: StreetLoop hands five real lights from street lamp to street lamp and lays their shine on the wet road.
-- What stands still: the van with its small lamp, the road under it. Sky, haze and colours: `look` (the same numbers stand as attributes on the map, written from maps/Map_M4b/layout.json)
return {
	look = {
		ClockTime = 10, GeographicLatitude = 75, Brightness = 0.3, BrightnessLow = 0.1, ColorShift_Top = Color3.fromRGB(190, 206, 240), Ambient = Color3.fromRGB(60, 70, 88), AmbientLow = Color3.fromRGB(72, 84, 106), OutdoorAmbient = Color3.fromRGB(70, 82, 104),
		EnvDiffuse = 0.2, EnvSpecular = 1, Exposure = 0.25, AtmoDensity = 0.42, AtmoOffset = 0, AtmoHaze = 1.9, AtmoGlare = 0, AtmoColor = Color3.fromRGB(56, 66, 84), AtmoDecay = Color3.fromRGB(38, 46, 60), AtmoStart = 30,
		CCContrast = 0.05, CCBrightness = 0.01, CCSaturation = -0.04, CCTint = Color3.fromRGB(248, 251, 255), BloomIntensity = 0.5, BloomSize = 18, BloomThreshold = 1.2,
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
		{ id = "V1", kind = "bulb", pos = { 0, 7.9, 1.75 }, color = { 255, 218, 164 }, brightness = 0.9, range = 15, angle = 0, zone = "VAN", flicker = "no", aim = false, shadow = 0 },
	},
	cams = {
		Gunner = { pos = { 0, 6.85, 5.6 }, look = { 0, 3, 60 } },
		Bench = { pos = { -2, 6.6, 1.4 }, look = { 1, 4, 30 } },
	},
}
