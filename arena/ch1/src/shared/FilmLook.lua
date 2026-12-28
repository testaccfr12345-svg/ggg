-- THE HIT: the light of the film LIGHT (ReplicatedStorage.FilmLook): the air of every place (what Graphics.scene gets) and every lamp of every shot. Only numbers and small functions of the time.
-- Look.air[place] = table for Graphics.scene | Look.rain(T, place) | Look.fire(t) = the breath of the fire, about 1 | Look.swing(T) = angle of the lamp in degrees
-- Look.lamps[shot id] = { { name, kind = "point" | "spot", at, to, color, bright, range, angle, shadow = true, place = "room", now = function(lamp, t, T, seen) } ... }
--   places in shop space (room space for S26 S28 S29). now() may write lamp.at, lamp.to, lamp.b (brightness of this moment). seen = what the frame knows: torch = { at, to }, bulb, car, phone, camera
local V, rgb = Vector3.new, Color3.fromRGB
local sin, TAU = math.sin, 2 * math.pi
local Look = {}

local function E(t, a, b)
	local u = math.clamp((t - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

Look.swingFrom = 46.8 -- film second in which he pushes the lamp
function Look.swing(T)
	local s = T - Look.swingFrom
	return s > 0 and -15 * sin(TAU * s / 1.85) * math.exp(-0.05 * s) or 0
end
function Look.fire(t) -- a door full of fire breathes slowly and flickers a little
	return 1 + 0.22 * sin(TAU * 0.87 * t) + 0.12 * sin(TAU * 2.9 * t + 1) + 0.08 * sin(TAU * 6.1 * t + 2)
end

-- ===== the air
local DAY = {
	ClockTime = 9.4, GeographicLatitude = 86, -- this puts the sun low in front of the big door, direction (.29, .36, .89)
	Brightness = 3, ColorShift_Top = rgb(255, 236, 206), Ambient = rgb(64, 63, 66), OutdoorAmbient = rgb(190, 178, 160), EnvDiffuse = 0.35, EnvSpecular = 0.6, Exposure = 0.05,
	AtmoDensity = 0.30, AtmoOffset = 0, AtmoHaze = 1.6, AtmoGlare = 0.2, AtmoColor = rgb(255, 222, 178), AtmoDecay = rgb(212, 178, 140), AtmoStart = 0,
	CCContrast = 0.05, CCBrightness = 0, CCSaturation = 0.02, CCTint = rgb(255, 244, 228), BloomIntensity = 0.5, BloomSize = 24, BloomThreshold = 1.1,
}
local DUSK = {
	ClockTime = 10, GeographicLatitude = 75, Brightness = 0.6, ColorShift_Top = rgb(196, 210, 255), Ambient = rgb(72, 85, 111), OutdoorAmbient = rgb(84, 98, 128), EnvDiffuse = 0.2, EnvSpecular = 1, Exposure = 0.2,
	AtmoDensity = 0.32, AtmoOffset = 0, AtmoHaze = 1.4, AtmoGlare = 0, AtmoColor = rgb(110, 132, 176), AtmoDecay = rgb(70, 82, 112), AtmoStart = 20,
	CCContrast = 0.05, CCBrightness = 0, CCSaturation = 0, CCTint = rgb(232, 238, 255), BloomIntensity = 0.6, BloomSize = 28, BloomThreshold = 1,
}
local FIRE = {
	ClockTime = 10, GeographicLatitude = 75, Brightness = 0.3, ColorShift_Top = rgb(200, 214, 255), Ambient = rgb(50, 58, 76), OutdoorAmbient = rgb(62, 72, 92), EnvDiffuse = 0.2, EnvSpecular = 1, Exposure = 0.2,
	AtmoDensity = 0.42, AtmoOffset = 0, AtmoHaze = 2.2, AtmoGlare = 0, AtmoColor = rgb(38, 34, 38), AtmoDecay = rgb(46, 30, 24), AtmoStart = 30,
	CCContrast = 0.04, CCBrightness = 0, CCSaturation = 0.06, CCTint = rgb(255, 246, 238), BloomIntensity = 0.7, BloomSize = 30, BloomThreshold = 0.95,
}
local MORNING = {
	ClockTime = 12, GeographicLatitude = 40, Brightness = 1, ColorShift_Top = rgb(226, 234, 244), Ambient = rgb(106, 114, 125), OutdoorAmbient = rgb(128, 134, 146), EnvDiffuse = 0.4, EnvSpecular = 0.6, Exposure = 0,
	AtmoDensity = 0.46, AtmoOffset = 0, AtmoHaze = 2.4, AtmoGlare = 0, AtmoColor = rgb(170, 178, 188), AtmoDecay = rgb(140, 148, 160), AtmoStart = 10,
	CCContrast = 0, CCBrightness = 0, CCSaturation = -0.35, CCTint = rgb(240, 246, 255), BloomIntensity = 0.2, BloomSize = 20, BloomThreshold = 1.2,
}
local ASHES = table.clone(MORNING) -- the same morning, seen from the middle of the black shop
ASHES.Ambient, ASHES.OutdoorAmbient, ASHES.Brightness = rgb(30, 34, 41), rgb(60, 66, 76), 0.4
ASHES.CCSaturation, ASHES.AtmoDensity = -0.2, 0.2
local ROOM = {
	ClockTime = 10, GeographicLatitude = 75, Brightness = 0.2, ColorShift_Top = rgb(200, 214, 255), Ambient = rgb(50, 55, 70), OutdoorAmbient = rgb(50, 55, 70), EnvDiffuse = 0.1, EnvSpecular = 0.4, Exposure = 0.2,
	AtmoDensity = 0, AtmoOffset = 0, AtmoHaze = 0, AtmoGlare = 0, AtmoColor = rgb(40, 46, 60), AtmoDecay = rgb(30, 34, 46), AtmoStart = 0,
	CCContrast = 0.05, CCBrightness = 0, CCSaturation = -0.1, CCTint = rgb(226, 236, 255), BloomIntensity = 0.5, BloomSize = 26, BloomThreshold = 1,
}
Look.air = { day = DAY, dusk = DUSK, fire = FIRE, morning = MORNING, ashes = ASHES, room = ROOM } -- tonight and home: the light of the mission itself
function Look.rain(T) -- how hard it rains at a film second, nil = as the mission wants it
	if T < 70.25 then
		return 0
	elseif T < 73.45 then
		return 0.15 * E(T, 70.25, 73.45)
	elseif T < 92.75 then
		return 1
	elseif T < 120.55 then
		return 0
	end
	return nil
end

-- ===== the lamps
local BULB, WHITE = rgb(255, 206, 150), rgb(255, 244, 224)
local function lamp(o)
	return o
end
local function bulb(b, range, off) -- the work lamp on its cord, off = film second of the click
	return lamp({ name = "bulb", kind = "point", color = BULB, bright = b or 12, range = range or 18, shadow = true, now = function(l, _, T, seen)
		l.at = seen.bulb
		l.b = off and T >= off and 0 or l.bright
	end })
end
local function torch(b, range, angle)
	return lamp({ name = "torch", kind = "spot", color = WHITE, bright = b or 22, range = range or 26, angle = angle or 22, shadow = true, now = function(l, _, _, seen)
		l.b = seen.torch and l.bright or 0
		if seen.torch then
			l.at, l.to = seen.torch.at, seen.torch.to
		end
	end })
end
local function fill(b, range) -- so weak that nobody sees it: it only keeps the dark side of a face from being a black hole on a phone
	return lamp({ name = "fill", kind = "point", color = rgb(150, 170, 200), bright = b or 3, range = range or 12, now = function(l, _, _, seen)
		l.at = seen.camera * V(0, 0, 2)
	end })
end
local function fire(k)
	return lamp({ name = "fire1", kind = "spot", at = V(0, 4.2, -8), to = V(0, 2.5, 30), color = rgb(255, 120, 40), bright = 28 * (k or 1), range = 60, angle = 120, shadow = true, now = function(l, _, T)
		l.b = l.bright * Look.fire(T)
	end }), lamp({ name = "fire2", kind = "point", at = V(0, 3, 2), color = rgb(255, 140, 50), bright = 10 * (k or 1), range = 28, now = function(l, _, T)
		l.b = l.bright * Look.fire(T)
		l.at = V(0, 3 + 0.25 * (Look.fire(T) - 1), 2)
	end })
end
local function carLamps(b)
	return lamp({ name = "head", kind = "spot", color = WHITE, bright = b or 35, range = 45, angle = 50, now = function(l, _, _, seen)
		l.b = seen.carLit and l.bright or 0
		l.at, l.to = seen.car * V(0, 2, -8), seen.car * V(0, 0.2, -30)
	end }), lamp({ name = "tail", kind = "point", color = rgb(255, 30, 20), bright = 19, range = 20, now = function(l, _, _, seen)
		l.b = seen.carLit and l.bright or 0
		l.at = seen.car * V(0, 2.2, 8.6)
	end })
end
local function street(name, x, z, b) -- a street lamp of the map, burning in the film too
	return lamp({ name = name, kind = "spot", at = V(x, 20.6, z), to = V(x, 0, z), color = rgb(255, 206, 150), bright = b or 5, range = 46, angle = 92 })
end
local bounce = lamp({ name = "bounce", kind = "point", at = V(1, 3.55, -9.6), color = rgb(255, 238, 214), bright = 8, range = 7 }) -- the bright metal throws the torch back into his face
local cartBounce = lamp({ name = "cartBounce", kind = "point", at = V(-4.75, 3.35, -5.3), color = rgb(255, 226, 190), bright = 13, range = 9, now = function(l, t, T) -- the steel top of the cart throws the lamp up into his eyes
	l.b = (2 + l.bright * math.max(0, -Look.swing(T) / 15)) * E(t, 1.9, 2.6)
end })
local window = lamp({ name = "window", kind = "spot", at = V(3.2, 9.5, -16), to = V(-0.5, 1, 1), color = rgb(150, 175, 235), bright = 5, range = 46, angle = 60, shadow = true })
local neon = lamp({ name = "neon", kind = "point", at = V(6, 6, -14), color = rgb(255, 58, 44), bright = 4, range = 20 })
local function phone(b, range, from, to)
	return lamp({ name = "phone", kind = "point", color = rgb(170, 200, 255), bright = b, range = range, now = function(l, t, _, seen)
		l.at = seen.phone or l.at
		l.b = seen.phone and (not from or t >= from) and (not to or t < to) and l.bright or 0
	end })
end
local late = table.clone(bounce)
late.now = function(l, t)
	l.b = l.bright * E(t, 3.9, 4.4)
end
local f1, f2 = fire()
local h, r = carLamps()
Look.lamps = {
	S01 = {},
	S02 = { torch(), bulb(), bounce, fill(2) },
	S03 = { torch(16, 26, 30), bulb(), fill(2) },
	S04 = { bulb() },
	S05 = { bulb(), torch(20, 26, 26), fill(3) },
	S06 = { bulb(), fill() },
	S07 = { bulb(), fill(2) },
	S08 = { bulb() },
	S09 = { bulb(), fill(2) },
	S10 = { bulb() },
	S11 = { bulb(), fill() },
	S12 = { bulb(), fill() },
	S13 = { bulb(), fill() },
	S14 = { bulb(), cartBounce, fill() },
	S15 = { bulb(12, 18, 57.9), r },
	S16 = { torch(), bulb(), late, fill(2) },
	S17 = { bulb(16, 22), lamp({ name = "spill", kind = "spot", at = V(0, 6, -6), to = V(0, 2, 16), color = rgb(255, 196, 130), bright = 14, range = 40, angle = 100, shadow = true }), street("street1", 14, 21, 3) },
	S18 = { f1, f2, street("street1", 14, 21) },
	S19 = { f1, f2, street("street1", 14, 21) },
	S20 = { f1, f2, h, r, lamp({ name = "cabin", kind = "spot", color = rgb(255, 130, 46), bright = 11, range = 12, angle = 50, now = function(l, _, T, seen)
		l.at, l.to = seen.car * V(5.5, 4.4, 2), seen.car * V(-1, 3.7, 2.3)
		l.b = l.bright * Look.fire(T)
	end }) },
	S21 = { f1, f2, r, street("street1", -20, 21), street("street2", 50, 21) },
	S22 = { f1, f2 },
	S23 = {},
	S24 = { torch(36, 24, 20) },
	S25 = { torch(36, 24, 24) },
	S26 = { window, neon, lamp({ name = "paper", kind = "point", at = V(-4.6, 7.2, 1.4), color = rgb(255, 190, 120), bright = 12, range = 9 }), phone(18, 7, 3.9) },
	S28 = { phone(11, 7), neon },
	S29 = { window, neon, phone(11, 7, nil, 2.4) },
	S30 = { phone(7, 6) }, -- on top of the lamps of the street
	HOME = { bulb(15, 24) },
}
return Look
