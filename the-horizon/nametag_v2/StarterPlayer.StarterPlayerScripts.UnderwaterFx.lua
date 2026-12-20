-- UnderwaterFx: ONE client script (LocalScript in StarterPlayer > StarterPlayerScripts) - how it looks with the camera
-- under the water. (2026-11-22)
--
--   * fog: you can't see far - everything fades smoothly into one water colour with distance (mostly gone by about
--     25 studs, all gone by about 45; thicker deep down and at night)
--   * the picture turns sea-green and soft, and darker and bluer the deeper you go (colour grade, a touch of blur,
--     exposure down with depth) - near-black and deep blue far down, and darker still at night
--   * no sun / moon glow through the water, no sun rays
--   * the water itself turns murky (Terrain.WaterTransparency down to WATER_MURK x normal, on this player's screen only - 0 was too close, 2026-11-22), so you can't
--     see far through it or up through the surface - like a lower view distance under water, without touching the
--     player's graphics settings (2026-11-22); back to normal coming up
--   * floating specks drifting in the water round you
--   * bubbles from your head: a breath every few seconds, a burst as you go under
--   * a dark vignette closing in from the edges, stronger the deeper you are
-- It all blends in / out over a moment going under and coming up, and above water everything is as it was.
--
-- The fog is drawn: FOG_SLICES thin sheets of the water's colour stacked in front of the camera, from FOG_NEAR to
-- FOG_FAR studs away, always facing it and turning with it, each one big enough to fill the whole screen - so no
-- edge of any of them is ever on screen (2026-11-22, user: the earlier rings of panels round you showed rings where
-- they met; Roblox's own distance fog hardly shows under its water). Something far off is behind more sheets than
-- something near, so it fades smoothly into the water's colour; each sheet hides only a little, so there are no steps.
-- (Roblox's own distance fog isn't used: it ends at a set distance, which showed as a line across flat ground -
-- 2026-11-22.) Coming up, the sky and the exposure are put back as they were.
--
-- TEX: the uploaded textures (made by "UnderwaterFx textures/make.js": a bubble, a soft speck, a vignette)

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local TEX = {
	bubble = "rbxassetid://113954557556806",
	speck = "rbxassetid://72619922944578",
	vignette = "rbxassetid://114253340374061",
}
-- the colour of the water near the surface and deep down (the picture is tinted toward it)
local TINT_SHALLOW, TINT_DEEP = Color3.fromRGB(150, 225, 218), Color3.fromRGB(62, 128, 160)
-- the fog's colour shallow / deep / at night
local FOG_SHALLOW, FOG_DEEP, FOG_NIGHT = Color3.fromRGB(22, 78, 84), Color3.fromRGB(6, 24, 34), Color3.fromRGB(3, 10, 18)
-- the drawn fog: how many sheets, from / to how far (studs), how much is left visible at FOG_FAR (in shallow water by
-- day; deeper / at night each sheet hides more: x DEEP_THICK fully deep, x NIGHT_THICK at night)
-- (80 sheets: each adds only ~4% fog, so a creature passing through them shows no bands on its body - 24 showed
-- them, 2026-11-22)
-- (thicker 2026-11-22, user could still see creatures far off: ~1/3 left at 15 studs, ~10% at 25, ~1% by 45)
-- (2026-12-02, frame-rate drop under water: 80 full-screen see-through sheets were 80 layers blended over every
-- pixel each frame. Now 32, spaced so each takes an equal share of the fade (see FOG_HIDE) - the same biggest step
-- per sheet, ~3%, as the 80 evenly spread ones - so still no bands, at 2.5x less drawing.)
-- (2026-12-05, user: "when i go in water i lag i get massive drop frames": 32 was still 32 full-screen layers over every
-- pixel. Now 16 - each ~6% of the fade)
local TOUCH_ONLY = game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").KeyboardEnabled
local FOG_SLICES, FOG_NEAR, FOG_FAR, FOG_LEFT = TOUCH_ONLY and 24 or 32, 5, 45, 0.01
-- the sheets stop at the water's surface, fading out over CUT_SOFT studs just under it
-- (0.3: swimming, the camera is only a stud or two under - a 2-stud fade took the fog away from almost everything
-- you looked at, 2026-11-22)
local CUT_SOFT = 0.3
local DEEP_THICK, NIGHT_THICK = 1.9, 1.5
local FOG_HIDE = {}
do
	-- (what gets through to distance r: exp(-(r - FOG_NEAR) / S); each sheet hides the drop since the one before)
	local S = (FOG_FAR - FOG_NEAR) / math.log(1 / FOG_LEFT)
	-- (each sheet lowers what gets through by the same amount, 1 / FOG_SLICES of the whole fade: close together near
	-- the camera, where the fog thickens fastest, further apart far off)
	local before = 1
	for i = 1, FOG_SLICES do
		local through = 1 - (1 - FOG_LEFT) * i / FOG_SLICES
		local r = FOG_NEAR + S * math.log(1 / through)
		FOG_HIDE[i] = { r, 1 - through / before }
		before = through
	end
	for i = 1, FOG_SLICES do
		FOG_HIDE[i][3] = 1 - FOG_HIDE[math.min(i, FOG_SLICES - 1)][1] / FOG_HIDE[math.min(i + 1, FOG_SLICES)][1]
	end
end
-- the water's see-through under water, x its normal (0 = fully murky)
local WATER_MURK = 0.15
-- studs down to the darkest; exposure there (on top of the normal), and the extra at night
local DARK_DEPTH, EXPOSURE_DEEP, EXPOSURE_NIGHT = 70, -1.6, -0.7
-- specks drifting in the water (per second, at full)
local SPECKS = 45
-- a breath of bubbles every BREATH s (random in the range)
local BREATH = { 6, 11 }
-- how long a breath's bubbles may live, starting `d` studs under the surface: till the fastest of them gets there - so
-- none goes on up out of the water (it starts at up to 3.5 studs/s, rises 4 studs/s/s, drag 0.8; stepped 1/30 s)
local function bubbleLife(d)
	local v, x, t = 3.5, 0, 0
	while x < d and t < 3.5 do
		v += (4 - v * 0.8 * math.log(2)) / 30
		x += v / 30
		t += 1 / 30
	end
	return NumberRange.new(math.max(0.2, t * 0.75), math.max(0.25, t))
end
-- fully under at FULL_DEPTH studs below the surface; how fast it follows (s)
local FULL_DEPTH, EASE = 0.5, 0.15

local Terrain = workspace.Terrain
local rng = Random.new()

-- ---- the water: how far below the surface a point is (0 = not in water)
local surfaceRay = RaycastParams.new()
surfaceRay.FilterType = Enum.RaycastFilterType.Include
surfaceRay.FilterDescendantsInstances = { Terrain }
surfaceRay.IgnoreWater = false
-- (2026-12-06, user: "fix all of them ... no lag ... same results") the terrain never changes while the game runs: a
-- 4-stud cell's water / not water is read once and kept - only where the terrain is surely loaded (within the streaming
-- minimum radius of you, the game not paused for streaming); anywhere else it's read every time, as before
local depthCells = shared.DepthAtCells or { n = 0 }
shared.DepthAtCells = depthCells
local function surelyLoaded(at)
	local me = game:GetService("Players").LocalPlayer
	local root = me and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and not me.GameplayPaused and (at - root.Position).Magnitude < 48
end
local function depthAt(p)
	local region = Region3.new(p - Vector3.new(0.1, 0.1, 0.1), p + Vector3.new(0.1, 0.1, 0.1)):ExpandToGrid(4)
	local key = region.CFrame.Position
	local near = surelyLoaded(key)
	local water = if near then depthCells[key] else nil
	if water == nil then
		water = Terrain:ReadVoxels(region, 4)[1][1][1] == Enum.Material.Water
		if near then
			if depthCells.n > 20000 then
				table.clear(depthCells)
				depthCells.n = 0
			end
			depthCells[key] = water
			depthCells.n += 1
		end
	end
	if not water then
		return 0
	end
	local hit = workspace:Raycast(p + Vector3.new(0, 80, 0), Vector3.new(0, -80, 0), surfaceRay)
	if hit and hit.Material == Enum.Material.Water and hit.Position.Y > p.Y then
		return hit.Position.Y - p.Y
	end
	-- (rock above - a sea cave, an overhang, an arch: the ray from above met the rock, not the water, and the effects went
	-- off under it - 2026-11-26. Up through the terrain from here instead: water up to air - the surface is where the
	-- water ends; water up to rock - a flooded cave, under water all the same, to the rock)
	local column = Region3.new(p - Vector3.new(0.1, 0.1, 0.1), p + Vector3.new(0.1, 80, 0.1)):ExpandToGrid(4)
	local cm, co = Terrain:ReadVoxels(column, 4)
	local base = column.CFrame.Position.Y - column.Size.Y / 2
	local ceiling
	for j = 2, #cm[1] do
		local m = cm[1][j][1]
		if m == Enum.Material.Air then
			if cm[1][j - 1][1] == Enum.Material.Water then
				return math.max(0, base + (j - 2) * 4 + 4 * co[1][j - 1][1] - p.Y) -- (the top of the last water cell)
			end
			return math.max((ceiling or p.Y) - p.Y, FULL_DEPTH * 2) -- (rock up to air: under a cave roof)
		elseif m ~= Enum.Material.Water then
			ceiling = ceiling or base + (j - 1) * 4
		end
	end
	return 80 -- (water - and rock - all the way up)
end

-- ---- everything is made once, in the background a moment after you join, then only switched on / off
local fx, building
local function build()
	building = true
	local fx = {}
	fx.grade = Instance.new("ColorCorrectionEffect")
	fx.grade.Name = "UnderwaterFx_Grade"
	fx.grade.Enabled = false
	fx.grade.Parent = Lighting
	fx.blur = Instance.new("BlurEffect")
	fx.blur.Name = "UnderwaterFx_Blur"
	fx.blur.Size = 0
	fx.blur.Enabled = false
	fx.blur.Parent = Lighting
	task.wait()

	local folder = Instance.new("Folder")
	folder.Name = "UnderwaterFx"
	folder.Parent = workspace
	-- specks: they appear on a ball of water 18 studs round the camera and drift slowly (never right at the camera,
	-- where one would show as a big soft white blob)
	local box = Instance.new("Part")
	box.Name = "UnderwaterFx_Specks"
	box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch = true, false, false, false
	box.Transparency = 1
	box.Shape = Enum.PartType.Ball
	box.Size = Vector3.new(36, 36, 36)
	box.Parent = folder
	local sp = Instance.new("ParticleEmitter")
	sp.Name = "Specks"
	sp.Texture = TEX.speck
	sp.Shape = Enum.ParticleEmitterShape.Sphere
	sp.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	sp.Rate = 0
	sp.Lifetime = NumberRange.new(5, 9)
	sp.Speed = NumberRange.new(0.1, 0.4)
	sp.SpreadAngle = Vector2.new(180, 180)
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 0.09) })
	sp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.35), NumberSequenceKeypoint.new(0.75, 0.45), NumberSequenceKeypoint.new(1, 1) })
	sp.Color = ColorSequence.new(Color3.fromRGB(205, 238, 232))
	sp.LightEmission = 0.2
	sp.LightInfluence = 0.6
	sp.Drag = 1
	sp.Acceleration = Vector3.new(0, -0.04, 0)
	sp.RotSpeed = NumberRange.new(-20, 20)
	sp.Parent = box
	fx.box, fx.specks = box, sp
	task.wait()
	local host = Instance.new("Part")
	host.Name = "UnderwaterFx_Fog"
	host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.CastShadow = true, false, false, false, false
	host.Transparency = 1
	host.Size = Vector3.new(0.1, 0.1, 0.1)
	host.CFrame = CFrame.new(0, -50000, 0)
	host.Parent = folder
	fx.fogHost, fx.fog = host, {}
	for i, slice in ipairs(FOG_HIDE) do
		local r = slice[1]
		local function point(y)
			local a = Instance.new("Attachment")
			a.CFrame = CFrame.fromMatrix(Vector3.new(0, y, -r), -Vector3.yAxis, Vector3.xAxis, Vector3.zAxis)
			a.Parent = host
			return a
		end
		local function sheet(a0, a1)
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.Width0, b.Width1 = 5 * r, 5 * r
			b.FaceCamera = false
			b.Segments = 1
			b.LightEmission, b.LightInfluence = 0, 0
			b.Color = ColorSequence.new(FOG_SHALLOW)
			b.Transparency = NumberSequence.new(1)
			b.Enabled = false
			b.Parent = host
			return b
		end
		local top, mid, bottom = point(2.5 * r), point(2.5 * r), point(-2.5 * r)
		fx.fog[i] = { top = top, mid = mid, main = sheet(mid, bottom), edge = sheet(top, mid), half = 2.5 * r, tr = 1 }
	end
	task.wait()
	-- bubbles: from an attachment in front of the head
	local ba = Instance.new("Attachment")
	ba.Name = "UnderwaterFx_Bubbles"
	ba.Parent = Terrain
	local bu = Instance.new("ParticleEmitter")
	bu.Name = "Bubbles"
	bu.Texture = TEX.bubble
	bu.Rate = 0
	bu.Lifetime = NumberRange.new(2.2, 3.5)
	bu.Speed = NumberRange.new(1.5, 3.5)
	bu.SpreadAngle = Vector2.new(25, 25)
	bu.EmissionDirection = Enum.NormalId.Top
	bu.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05, 0.02), NumberSequenceKeypoint.new(1, 0.14, 0.05) })
	bu.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) })
	bu.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
	bu.LightEmission = 0.3
	bu.Acceleration = Vector3.new(0, 4, 0)
	bu.Drag = 0.8
	bu.RotSpeed = NumberRange.new(-90, 90)
	bu.Rotation = NumberRange.new(0, 360)
	bu.Parent = ba
	fx.bubbleAt, fx.bubbles = ba, bu
	-- vignette
	local gui = Instance.new("ScreenGui")
	gui.Name = "UnderwaterFxGui"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -10
	gui.Enabled = false
	local img = Instance.new("ImageLabel")
	img.Name = "Vignette"
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = TEX.vignette
	img.ImageColor3 = Color3.fromRGB(2, 16, 22)
	img.ImageTransparency = 1
	img.Parent = gui
	local player = Players.LocalPlayer
	gui.Parent = player and player:FindFirstChildOfClass("PlayerGui") or nil
	fx.gui, fx.vignette = gui, img
	return fx
end
local function startBuild()
	if not building then
		task.spawn(function()
			fx = build()
		end)
	end
end
task.delay(2, startBuild)

local under, dark, light = 0, 0, 1
local GOGGLES = { fog = 0.4, blur = 0, murk = 0.45, vignette = 0.5, ease = 0.4, clear = 0 }
local saved -- what was there above water: exposure, the sun / moon, sun rays
local nextBreath, headWasUnder = 0, false
local clock = 0
local active = false

local function setActive(on)
	active = on
	fx.grade.Enabled, fx.blur.Enabled = on, on and not TOUCH_ONLY
	fx.gui.Enabled = on
	if not fx.gui.Parent then
		local player = Players.LocalPlayer
		fx.gui.Parent = player and player:FindFirstChildOfClass("PlayerGui") or nil
	end
	fx.specks.Rate = 0
	fx.specks.Enabled = on
	if not on then
		for _, s in ipairs(fx.fog) do
			s.main.Enabled, s.edge.Enabled = false, false
		end
	end
	fx.fogLevel = nil
	if on then
		local sky = Lighting:FindFirstChildOfClass("Sky")
		local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")
		saved = {
			exposure = Lighting.ExposureCompensation,
			waterSeeThrough = Terrain.WaterTransparency,
			sky = sky,
			bodies = sky and sky.CelestialBodiesShown,
			rays = rays,
			raysOn = rays and rays.Enabled,
		}
		-- (no sun / moon glowing through the water)
		if sky then
			sky.CelestialBodiesShown = false
		end
		if rays then
			rays.Enabled = false
		end
	elseif saved then
		Lighting.ExposureCompensation = saved.exposure
		Terrain.WaterTransparency = saved.waterSeeThrough
		if saved.sky and saved.sky.Parent then
			saved.sky.CelestialBodiesShown = saved.bodies
		end
		if saved.rays and saved.rays.Parent then
			saved.rays.Enabled = saved.raysOn
		end
		saved = nil
	end
end

RunService.PreRender:Connect(function(dt)
	clock += dt
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local cpos = camera.CFrame.Position
	local depth = depthAt(cpos)
	local want = math.clamp(depth / FULL_DEPTH, 0, 1)
	under = want > under and want or under + (want - under) * (1 - math.exp(-dt / EASE))
	if want == 0 and under < 0.003 then
		under = 0
	end
	-- (above water and nothing left on: nothing to do)
	if under == 0 then
		if active then
			setActive(false)
		end
		return
	end
	if not fx then
		startBuild()
		return
	end
	if not active then
		setActive(true)
	end
	-- how dark: depth, and the sun (low sun / night: darker)
	dark += (math.clamp(depth / DARK_DEPTH, 0, 1) - dark) * (1 - math.exp(-dt / 0.6))
	local sun = Lighting:GetSunDirection()
	light += (math.clamp((sun.Y - 0.02) * 4, 0, 1) - light) * (1 - math.exp(-dt / 1))
	local u = under
	local night = 1 - light
	local wearer = Players.LocalPlayer and Players.LocalPlayer.Character
	GOGGLES.clear += ((wearer and wearer:GetAttribute("ClearWater") and 1 or 0) - GOGGLES.clear) * (1 - math.exp(-dt / GOGGLES.ease))
	local clear = GOGGLES.clear

	-- the fog's colour: sea-green near the surface, dark blue deep down and at night
	local fogColor = FOG_SHALLOW:Lerp(FOG_DEEP, dark):Lerp(FOG_NIGHT, night * 0.8)

	-- the drawn fog: the sheets in front of the camera, facing it, each frame; how much each hides only re-set when the
	-- fog level / colour has changed a little
	-- (each sheet kept upright - its "up" the world's up as seen from the camera - so the water's surface crosses it
	-- level, and it fades out softly over CUT_SOFT studs just under the surface: nothing of it above the water, where
	-- it would be seen through the surface in another shade - 2026-11-22)
	local camCF = camera.CFrame
	local look = camCF.LookVector
	local up = Vector3.yAxis - look * look.Y
	up = up.Magnitude > 0.05 and up.Unit or camCF.UpVector
	local right = up:Cross(-look).Unit
	local surfaceY = cpos.Y + depth
	fx.fogHost.CFrame = CFrame.fromMatrix(cpos, right, up, -look)
	for i, slice in ipairs(FOG_HIDE) do
		local s = fx.fog[i]
		local r = slice[1]
		local half = s.half
		local below = surfaceY - (cpos.Y + look.Y * r)
		local soft = math.max(depth * slice[3], CUT_SOFT)
		local slope = math.max(up.Y, 0.0001)
		local y0 = math.clamp(below / slope, -half, half)
		local y1 = math.clamp((below - soft) / slope, -half, half)
		s.f0 = math.clamp((below - y0 * up.Y) / soft, 0, 1)
		s.f1 = math.clamp((below - y1 * up.Y) / soft, 0, 1)
		if not s.y0 or math.abs(y0 - s.y0) > 0.03 or math.abs(y1 - s.y1) > 0.03 then
			s.y0, s.y1 = y0, y1
			s.top.Position = Vector3.new(0, y0, -r)
			s.mid.Position = Vector3.new(0, y1, -r)
		end
	end
	local thick = (1 + (DEEP_THICK - 1) * dark) * (1 + (NIGHT_THICK - 1) * night) * (1 + (GOGGLES.fog - 1) * clear)
	local color = fogColor
	local level = u * thick
	local last = fx.fogColor
	local recolor = not last or math.abs(last.R - color.R) + math.abs(last.G - color.G) + math.abs(last.B - color.B) > 0.01
	if recolor or not fx.fogLevel or math.abs(level - fx.fogLevel) > 0.01 then
		fx.fogLevel = level
		if recolor then
			fx.fogColor = color
		end
		for i, slice in ipairs(FOG_HIDE) do
			local s = fx.fog[i]
			s.tr = 1 - (1 - (1 - slice[2]) ^ thick) * u
			s.main.Transparency = NumberSequence.new(s.tr)
			if recolor then
				s.main.Color = ColorSequence.new(color)
				s.edge.Color = ColorSequence.new(color)
			end
		end
	end

	-- (a sheet that's all above the surface, or shows nothing, isn't drawn at all - near the surface looking up,
	-- most of them)
	for _, s in ipairs(fx.fog) do
		local seen = s.tr < 0.995
		local main = seen and s.y1 > -s.half + 0.01
		if s.main.Enabled ~= main then
			s.main.Enabled = main
		end
		local edge = seen and s.y0 > s.y1 + 0.01 and (s.f0 > 0.002 or s.f1 > 0.002)
		if edge then
			local a, b = 1 - s.f0 * (1 - s.tr), 1 - s.f1 * (1 - s.tr)
			if not s.a or math.abs(a - s.a) > 0.004 or math.abs(b - s.b) > 0.004 then
				s.a, s.b = a, b
				s.edge.Transparency = NumberSequence.new(a, b)
			end
		end
		if s.edge.Enabled ~= edge then
			s.edge.Enabled = edge
		end
	end

	-- colour grade, blur, exposure, vignette
	local tint = TINT_SHALLOW:Lerp(TINT_DEEP, dark):Lerp(Color3.fromRGB(40, 70, 105), night * 0.6)
	fx.grade.TintColor = Color3.new(1, 1, 1):Lerp(tint, u)
	fx.grade.Saturation = -0.15 * u
	fx.grade.Contrast = (0.1 + 0.08 * dark) * u
	fx.grade.Brightness = -0.1 * dark * u
	fx.blur.Size = (1 + 1.5 * dark) * u * (1 + (GOGGLES.blur - 1) * clear)
	local exposure = saved.exposure + (-0.25 + EXPOSURE_DEEP * dark + EXPOSURE_NIGHT * night) * u
	if math.abs(Lighting.ExposureCompensation - exposure) > 0.005 then -- (2026-12-05: not re-set every frame)
		Lighting.ExposureCompensation = exposure
	end
	-- (the water murky: only set when it's changed a little)
	local seeThrough = saved.waterSeeThrough * (1 - (1 - (WATER_MURK + (GOGGLES.murk - WATER_MURK) * clear)) * u)
	if math.abs(Terrain.WaterTransparency - seeThrough) > (u < 1 and 0.06 or 0.001) then
		Terrain.WaterTransparency = seeThrough
	end
	fx.vignette.ImageTransparency = 1 - (0.35 + 0.5 * dark) * u * (1 + (GOGGLES.vignette - 1) * clear)

	-- specks round the camera
	fx.box.CFrame = CFrame.new(cpos)
	fx.specks.Rate = SPECKS * u

	-- bubbles from the head (in front of the face - further out in first person, so they don't start on the lens)
	local player = Players.LocalPlayer
	local char = player and player.Character
	local head = char and char:FindFirstChild("Head")
	local alive = char and char:FindFirstChildOfClass("Humanoid")
	alive = alive and alive.Health > 0
	if head and alive then
		local hd = depthAt(head.Position)
		local headUnder = hd > 0.3
		local firstPerson = (cpos - head.Position).Magnitude < 1.5
		fx.bubbleAt.WorldPosition = head.Position + head.CFrame.LookVector * (firstPerson and 2.5 or 0.6) + Vector3.new(0, firstPerson and 0.8 or 0.1, 0)
		-- (they rise only to the surface: none from a spot nearly at it, and they live just long enough to get there -
		-- 2026-11-29, user: they went on up out of the sea)
		local due = headUnder and (clock >= nextBreath or not headWasUnder)
		local emitDepth = due and depthAt(fx.bubbleAt.WorldPosition) or 0
		if emitDepth > 0.6 then
			fx.bubbles.Lifetime = bubbleLife(emitDepth)
		end
		if headUnder and not headWasUnder then
			if emitDepth > 0.6 then
				fx.bubbles:Emit(rng:NextInteger(8, 12))
			end
			nextBreath = clock + rng:NextNumber(BREATH[1], BREATH[2])
		elseif headUnder and clock >= nextBreath then
			if emitDepth > 0.6 then
				fx.bubbles:Emit(rng:NextInteger(3, 6))
			end
			nextBreath = clock + rng:NextNumber(BREATH[1], BREATH[2])
		end
		headWasUnder = headUnder
	end
end)

-- (2026-12-05, user video 07_31_08: "i can see the whole sea from the top while swimming if i look at some point theres no
-- effects") swimming, the camera rode right at the sea's surface: a hair above it the near edge of the screen dipped under
-- the water - you saw the sea from below, clear to the bottom - while this script (and Roblox) still took the camera as
-- above it. The camera is kept out of that band: SURF_UP studs over the surface or SURF_DOWN under it (fully under, the
-- effects all on). It keeps the side it was on until it goes clearly through to the other.
local SURF_UP, SURF_DOWN = 0.4, 0.6
local surfSide = 1
RunService:BindToRenderStep("UnderwaterFxSurface", Enum.RenderPriority.Camera.Value + 1, function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local cf = camera.CFrame
	local p = cf.Position
	local hit = workspace:Raycast(p + Vector3.new(0, 3, 0), Vector3.new(0, -6, 0), surfaceRay)
	if not hit or hit.Material ~= Enum.Material.Water then
		return
	end
	local d = p.Y - hit.Position.Y
	if d >= SURF_UP then
		surfSide = 1
	elseif d <= -SURF_DOWN then
		surfSide = -1
	else
		camera.CFrame = cf + Vector3.new(0, (surfSide > 0 and SURF_UP or -SURF_DOWN) - d, 0)
	end
end)

local FLOAT = { HEAD_UP = 0.8, RANGE = 2.5, GAIN = 5, MAX_V = 6, DIVE_LOOK = -0.35 }
RunService.PreSimulation:Connect(function()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local head = character and character:FindFirstChild("Head")
	if FLOAT.hold and FLOAT.hold.Parent ~= root then
		FLOAT.hold:Destroy()
		FLOAT.hold = nil
	end
	local lift
	if humanoid and root and head and humanoid.Health > 0 and humanoid:GetState() == Enum.HumanoidStateType.Swimming and not humanoid.Jump and character:GetAttribute("Ragdolled") ~= true then
		local hit = workspace:Raycast(head.Position + Vector3.new(0, FLOAT.RANGE, 0), Vector3.new(0, -FLOAT.RANGE - 3, 0), surfaceRay)
		local look = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector.Y or 0
		if hit and hit.Material == Enum.Material.Water and not (humanoid.MoveDirection.Magnitude > 0.1 and look < FLOAT.DIVE_LOOK) then
			lift = math.clamp((hit.Position.Y + FLOAT.HEAD_UP - head.Position.Y) * FLOAT.GAIN, -FLOAT.MAX_V, FLOAT.MAX_V)
		end
	end
	if lift and not FLOAT.hold then
		local a = Instance.new("Attachment")
		a.Name = "SwimFloat"
		a.Parent = root
		local v = Instance.new("LinearVelocity")
		v.Attachment0 = a
		v.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
		v.LineDirection = Vector3.yAxis
		v.RelativeTo = Enum.ActuatorRelativeTo.World
		v.MaxForce = root.AssemblyMass * workspace.Gravity * 3
		v.Parent = a
		FLOAT.hold = a
	end
	if FLOAT.hold then
		local v = FLOAT.hold:FindFirstChildOfClass("LinearVelocity")
		v.Enabled = lift ~= nil
		v.LineVelocity = lift or 0
	end
end)
