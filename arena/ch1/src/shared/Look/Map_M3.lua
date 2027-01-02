-- Look of Map_M3 (HIS EYES): Sunday 11:45 in autumn, bright and windy, after a night of rain. Same keys as AlleyData, and two more: `look` (Lighting, air, colours) and the wind (start, step, stop, gust).
-- The sun stands half over the right shoulder of the man on the LAUNDRY who looks to the square (-z): the three lookouts and the house fronts have the light, every edge has a crisp shadow to one side.
-- The wind blows the way the spy runs (+z): sheets, dust and paper all point the way to go.
local rgb = Color3.fromRGB
local Look = {}
Look.day = true -- bright noon: the brains see everywhere, no place counts as dark
Look.rain = 0

Look.look = {
	ClockTime = 9.95, -- not the hour of the story: these two numbers put the sun at 50 degrees, south by east, where make/sky.py painted it
	GeographicLatitude = 50.6,
	Brightness = 2.7,
	BrightnessLow = 1.3, -- LOW has no shadows: less sun, more sky, else it is flat and white
	ColorShift_Top = rgb(26, 18, 4),
	Ambient = rgb(74, 75, 80),
	AmbientLow = rgb(128, 132, 138),
	OutdoorAmbient = rgb(100, 103, 110),
	EnvDiffuse = 0.5,
	EnvSpecular = 0.7,
	Exposure = 0.04,
	AtmoDensity = 0.33, -- fades a house at 200 studs by a sixth into the sky behind it
	AtmoOffset = 0.15,
	AtmoHaze = 0, -- must stay 0: any haze paints over the sky below the horizon and the painted city is gone. Its air is in the picture
	AtmoGlare = 0,
	AtmoColor = rgb(196, 208, 216),
	AtmoDecay = rgb(140, 160, 180),
	AtmoStart = 60,
	CCContrast = 0.1,
	CCBrightness = 0,
	CCSaturation = -0.04,
	CCTint = rgb(255, 254, 250),
	BloomIntensity = 0.15,
	BloomSize = 14,
	BloomThreshold = 1.9, -- only the sun on glass and tin, never a white sheet
}
Look.sun = Vector3.new(0.455, 0.766, 0.455)
Look.rain = 0

-- the rest of the form: no lamp burns, nothing is wet. Studs
Look.zones, Look.zoneBoxes, Look.lamps, Look.glints = { Day = {} }, { { "Day", -400, 400, -400, 500 } }, {}, {}
Look.ground, Look.ramps, Look.covers, Look.curtains = {}, {}, {}, {}
Look.runoff, Look.drips, Look.streams, Look.puddles, Look.steam = {}, {}, {}, {}, {}
Look.cams = {
	NEST = { pos = { 0, 44.5, 3 }, look = { -4, 30, -110 } },
	SHEETS = { pos = { -4, 44.5, 37 }, look = { 2, 43, 0 } },
	RUN = { pos = { 56, 41.5, 14 }, look = { 50, 38, 90 } },
	SHELL = { pos = { 48, 34.5, 344 }, look = { 50, 30, 250 } },
}
Look.tour = { { "NEST", true }, { "SHEETS", true }, { "RUN", true }, { "SHELL", false } }

----------------------------------------------------------------- wind
-- A gust is a wave that travels over the roofs: first the sheet behind you fills, then the next one. No two things move at the same moment.
-- What moves carries the attribute Gust (Wind belongs to Props: a number there):
--   "sheet"  a cloth of M3_Cloth (belly = its depth). Hangs on the upper edge
--   "swing"  a part or Model that swings around its pivot (put it where it hangs): flags on a string, a rope end, a bulb. Attribute Sway = degrees (6)
-- Plain parts with the attribute Cloth (grey map) swing like a board.
Look.wind = { dir = Vector3.new(0.4, 0, 0.917), speed = 30, air = 11 } -- air = studs/s for particles (workspace.GlobalWind)
local DIR, SPEED = Look.wind.dir, Look.wind.speed
local NEAR, FAR = 95, 230 -- every picture, every third picture, not at all

function Look.gust(p, t) -- 0 calm .. 1 strong at this place now
	local s = t - (p.X * DIR.X + p.Z * DIR.Z) / SPEED
	local v = 0.5 + 0.7 * math.noise(s * 0.31, 3.7) + 0.38 * math.noise(s * 0.93, 11.2) + 0.16 * math.noise(s * 2.9, p.X * 0.07, p.Z * 0.07)
	return math.clamp(v, 0, 1)
end

local things, parts, places = {}, {}, {}
local count, before = 0, nil

local function hang(p) -- upper edge, turned so that the belly goes with the wind
	local size = p.Size
	local flat = not p:GetAttribute("Gust")
	local edge = p.CFrame * CFrame.new(0, size.Y / 2, if flat then 0 else -size.Z / 2)
	if (edge.ZVector:Dot(DIR)) < 0 then
		edge *= CFrame.Angles(0, math.pi, 0)
	end
	return { part = p, edge = edge, at = edge.Position, half = size.Y / 2, size = size, belly = if flat then 0 else size.Z, wrote = size.Z, share = math.abs(edge.ZVector:Dot(DIR)) * 0.6 + 0.4 }
end

function Look.start(map)
	Look.stop()
	for _, i in map:GetDescendants() do
		local kind = i:GetAttribute("Gust")
		if i:IsA("BasePart") and (kind == "sheet" or kind == nil and i:GetAttribute("Cloth")) then
			table.insert(things, hang(i))
		elseif kind == "swing" and i:IsA("PVInstance") then
			local home = i:GetPivot()
			table.insert(things, { model = i, home = home, at = home.Position, axis = home:VectorToObjectSpace(Vector3.yAxis:Cross(DIR)), sway = math.rad(i:GetAttribute("Sway") or 6) })
		end
	end
	before = workspace.GlobalWind
	workspace.GlobalWind = DIR * Look.wind.air
end

function Look.step(t, eye, level) -- once per picture. level = 0 .. 3 of Graphics
	count += 1
	table.clear(parts)
	table.clear(places)
	for n, w in things do
		local far = (w.at - eye).Magnitude
		if far > FAR or (far > NEAR or level <= 1) and (count + n) % 3 ~= 0 then
			continue
		end
		local g = Look.gust(w.at, t)
		if w.model then
			w.model:PivotTo(w.home * CFrame.fromAxisAngle(w.axis, w.sway * (0.25 + g + 0.3 * math.sin(t * (2.1 + n % 5 * 0.23) + n))))
			continue
		end
		local k = g * w.share
		local deep = w.belly
		if deep > 0 then -- the belly fills
			deep *= 0.16 + 1.2 * k + 0.07 * math.sin(t * 5.3 + n * 1.7) * k
			if math.abs(deep - w.wrote) > 0.012 then
				w.wrote = deep
				w.part.Size = Vector3.new(w.size.X, w.size.Y, deep)
			else
				deep = w.wrote
			end
		end
		local lift = 0.03 + 0.5 * k * k + 0.03 * math.sin(t * 3.1 + n * 2.3) * (0.3 + k)
		table.insert(parts, w.part)
		table.insert(places, w.edge * CFrame.Angles(-lift, 0.03 * math.sin(t * 1.3 + n) * k, 0) * CFrame.new(0, -w.half, deep / 2))
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Look.stop()
	for _, w in things do
		if w.model then
			if w.model.Parent then
				w.model:PivotTo(w.home)
			end
		elseif w.part.Parent then
			w.part.Size = w.size
			w.part.CFrame = w.edge * CFrame.new(0, -w.half, w.belly / 2)
		end
	end
	table.clear(things)
	if before then
		workspace.GlobalWind = before
		before = nil
	end
end

return Look
