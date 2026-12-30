-- THE HIT: everything you see and hear of a man with a gun (StarterPlayerScripts). How he moves is worked out in SoldierLife, how he falls in SoldierFall, his fire is the player's own (GunFx).
-- The server only says (attributes): Gun, State, Aim, AimAt, Crouch, ReloadAt, ReloadLen, Light, Drawn, Dead, Disarmed, BarkGroup, BarkAt, Dazzled (until when headlights blind him), Tell (his watch glows), StrikeAt (a blow, Moves.STRIKE), Silent (no steps), Tap + TapAt (his ring on wood). What the player's bullets do to him comes from GunHit in the same frame, the server confirms it later.
-- Who draws him: a man is mine as long as Moves.mine(model) says so and nobody has him in Grabbed. While he acts (Act), sits (Seat) or has the gun in his belt PeopleAnim draws him; taking him over I blend from where his blocks are.
-- Men closer than 12 studs and the two nearest up to 18 are worked out in every picture, then in every second one, from 26 studs in every third, from 40 in every fourth; the pictures between are blended, so they run as smooth. Behind you in every fourth: his steps must be heard.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local Moves = require(RS:WaitForChild("SoldierMoves"))
local Fx = require(RS:WaitForChild("GunFx"))
local Sounds = require(RS:WaitForChild("GunSounds"))
local Foley = require(RS:WaitForChild("Foley"))
local Life = require(RS:WaitForChild("SoldierLife"))
local Fit = require(RS:WaitForChild("BodyFit"))
local Fall = require(RS:WaitForChild("SoldierFall"))
local GunHit = require(RS:WaitForChild("GunHit"))
local Steps = require(RS:WaitForChild("Steps"))
local Grabbed = require(RS:WaitForChild("Grabbed")) -- who draws a man right now: a takedown, a duel, or this script
local Clock = require(RS:WaitForChild("Clock"))
local Voice = require(RS:WaitForChild("Voice"))
local Mix = require(RS:WaitForChild("Mix"))
local Ids = require(RS:WaitForChild("Ids"))

local CF, V3, ZERO = CFrame.new, Vector3.new, Vector3.zero
local FLAT = V3(1, 0, 1)
local MAX_TWIST, MAX_PITCH = math.rad(90), math.rad(40)
local LIMBS = { torso = "Torso", head = "Head", ra = "Right Arm", la = "Left Arm", rl = "Right Leg", ll = "Left Leg" }
local SHORT = {}
for k, n in pairs(LIMBS) do
	SHORT[n] = k
end
local BODY_STAYS = 18.8 -- on a test ground: seconds until the body fades (the server takes it away at 20). In a mission it stays

local enemyRemote = RS:WaitForChild("EnemyRemote")
local folder = workspace:WaitForChild("Enemies")
local rigs, dead = {}, {}
local rays = RaycastParams.new()
rays.FilterType, rays.IgnoreWater = Enum.RaycastFilterType.Exclude, true

-- ===== the parts of a new man =====
local function thicker(m, torso) -- jacket and legs are equally thick blocks, a leg that goes up into him came out at his belly. Once, before the first frame
	if m:GetAttribute("Jacket") then
		return -- his model is thick enough by itself
	end
	m:SetAttribute("Jacket", true)
	for _, w in ipairs(m:GetDescendants()) do
		if w:IsA("Weld") and w.Part0 == torso and w.Part1 and not w.Part1:FindFirstChildOfClass("Motor6D") then
			local p, at = w.Part1, w.C0 * w.C1:Inverse()
			p.Size *= Moves.JACKET
			w.C0, w.C1 = CF(at.Position * Moves.JACKET) * at.Rotation, CFrame.identity
		end
	end
	torso.Size *= Moves.JACKET
end
local function find(m)
	local t, hrp, ra, hum = m:FindFirstChild("Torso"), m:FindFirstChild("HumanoidRootPart"), m:FindFirstChild("Right Arm"), m:FindFirstChildOfClass("Humanoid")
	local gun, G = Moves.gunOf(m), Moves.GUNS[m:GetAttribute("Gun")]
	local handle = gun and gun.PrimaryPart
	local grip = handle and handle:FindFirstChild("Grip")
	if not (t and hrp and ra and hum and grip and G and m:FindFirstChild("Head")) then
		return
	end
	local j = { rs = t:FindFirstChild("Right Shoulder"), ls = t:FindFirstChild("Left Shoulder"), rh = t:FindFirstChild("Right Hip"), lh = t:FindFirstChild("Left Hip"), neck = t:FindFirstChild("Neck"), root = hrp:FindFirstChild("RootJoint"), gun = grip }
	for _, n in ipairs({ "rs", "ls", "rh", "lh", "neck", "root" }) do
		if not j[n] then
			return
		end
	end
	local mag = gun:FindFirstChild("Mag") or gun:FindFirstChild("Magazine")
	if not mag and G.mag then -- an old model: the magazine is the part whose middle sits where the magazine belongs
		local near = 0.14
		for _, p in ipairs(gun:GetDescendants()) do
			if p:IsA("BasePart") and p ~= handle then
				local d = (grip.C1:PointToObjectSpace(handle.CFrame:PointToObjectSpace(p.Position)) - G.mag).Magnitude
				if d < near then
					mag, near = p, d
				end
			end
		end
	end
	thicker(m, t)
	local s = m:GetScale() -- the big man is 1.12. SoldierLife and SoldierFall know only men of the usual size: what goes in is made smaller, what comes out bigger
	if s ~= 1 then
		G = table.clone(G)
		G.tip, G.mag, G.port = G.tip * s, G.mag and G.mag * s, CF(G.port.Position * s) * G.port.Rotation
	end
	local tip = Instance.new("Attachment")
	tip.Name, tip.Position, tip.Parent = "BarrelEnd", grip.C1 * G.tip, handle
	local pump = gun:FindFirstChild("Pump")
	return {
		m = m, s = s, hrp = hrp, torso = t, hum = hum, j = j, gun = gun, G = G, handle = handle, mag = mag, tip = tip, back = nil, hold = grip.C1, -- hold: gun space -> space of the handle part
		magAt = mag and (handle.CFrame * grip.C1):ToObjectSpace(mag.CFrame),
		pump = pump and { part = pump, at = handle.CFrame:ToObjectSpace(pump.CFrame) },
		fx = Fx.other(G.fx, tip), life = Life.new(math.random(1, 1e6), G.kit),
		aimK = 0, crouchK = 0, twist = 0, pitch = 0, kick = 0, turn = 0, vel = ZERO, done = {}, shotAt = -9, acc = 0, slot = math.random(0, 11), from = {}, to = {}, part = 1, parts = 1, linked = false, a = m:GetAttributes(),
	}
end
local function gone(m)
	local r = rigs[m] or dead[m]
	if r then
		r.fx:gone()
		if r.newMag then
			r.newMag:Destroy()
		end
		if r.lamp then
			r.lamp:gone()
		end
	end
	rigs[m], dead[m] = nil, nil
end
local onAttribute
local function track(m)
	if rigs[m] or dead[m] or not m:IsA("Model") then
		return
	end
	task.spawn(function()
		for _ = 1, 60 do
			if m:GetAttribute("Gun") or m:GetAttribute("Kind") == nil then
				local r = find(m)
				if r then
					rigs[m] = r
					m.AttributeChanged:Connect(function(name)
						r.a[name] = m:GetAttribute(name)
						onAttribute(r, name)
					end)
					onAttribute(r, "Light")
					return
				end
			else
				return -- somebody without a gun: not mine
			end
			task.wait(0.1)
			if not m.Parent then
				return
			end
		end
	end)
end

-- ===== loose things: magazines and the gun of somebody who died =====
local litter = {} -- { thing, until when }
local function litterAt(x, stay)
	table.insert(litter, { x, os.clock() + stay })
	if #litter > 24 then
		local old = table.remove(litter, 1)
		old[1]:Destroy()
	end
end
local function sweepUp(cam) -- they go when nobody looks
	local now = os.clock()
	for i = #litter, 1, -1 do
		local l = litter[i]
		if now > l[2] then
			local p = l[1]:IsA("Model") and l[1].PrimaryPart or l[1]
			local d = p and p.Parent and p.Position - cam.CFrame.Position
			if not d or d:Dot(cam.CFrame.LookVector) < 0.5 * d.Magnitude or d.Magnitude > 70 or now > l[2] + 40 then
				l[1]:Destroy()
				table.remove(litter, i)
			end
		end
	end
end
local function hide(p, on)
	p.LocalTransparencyModifier = on and 1 or 0
end
local function showGun(r, on)
	if r.gunHidden == not on then
		return
	end
	r.gunHidden = not on
	for _, d in ipairs(r.gun:GetDescendants()) do
		if d:IsA("BasePart") then
			hide(d, not on)
		end
	end
end
local function loose(p, vel, spin, noise)
	p.Anchored, p.CanCollide, p.CanTouch, p.Massless = false, true, noise ~= nil, false
	p.LocalTransparencyModifier = 0
	pcall(function()
		p.CollisionGroup = "GunDebris"
	end)
	p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = vel, spin
	if noise then
		Sounds.lands(p, noise, folder)
	end
end
local FLOOR = { rifle = "mag_floor_rifle", pistol = "mag_floor_pistol", uzi = "mag_floor_uzi" }
local function bareMag(r)
	local p = r.mag:Clone()
	for _, d in ipairs(p:GetDescendants()) do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") or d:IsA("Attachment") then
			d:Destroy()
		end
	end
	p.Name = "Mag"
	return p
end
local function endReload(r) -- finished or cut short: one magazine, in the gun
	if r.newMag then
		r.newMag:Destroy()
		r.newMag = nil
	end
	if r.mag and not r.gunHidden then
		hide(r.mag, false)
	end
	r.reload = nil
end
local function oldMag(r) -- the old one is knocked or falls out
	if r.mag then
		local R = Moves.RELOADS[r.G.kit]
		local p = bareMag(r)
		p.CFrame = r.mag.CFrame
		p.Parent = workspace
		local g = (r.handle.CFrame * r.hold).Rotation
		loose(p, g * R.throw + Vector3.yAxis * 1.5 + r.hrp.AssemblyLinearVelocity, g.RightVector * 9 + Vector3.yAxis * (math.random() * 8 - 4), FLOOR[r.G.kit])
		litterAt(p, 12)
		hide(r.mag, true)
	end
end

-- ===== flashlight: a hand lamp taped under the barrel. What it lights is worked out by the server (Senses.beam) along the same line =====
local Graphics -- the light of the map belongs to it, a lamp that comes and goes is its guest
task.spawn(function()
	local g = RS:WaitForChild("Graphics", 10)
	local ok, mod = pcall(function()
		return g and require(g)
	end)
	Graphics = ok and mod or nil
end)
local Lamp = {}
Lamp.__index = Lamp
local LENS = Color3.fromRGB(228, 236, 255)
local function plain(props)
	local p = Instance.new("Part")
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end
local function newLamp(r)
	local rifle = r.G.kit ~= "pistol"
	local body = plain({ Name = "Torch", Shape = Enum.PartType.Cylinder, Size = V3(0.62, 0.19, 0.19), Color = Color3.fromRGB(24, 24, 26), Material = Enum.Material.Metal })
	local lens = plain({ Name = "Lens", Shape = Enum.PartType.Cylinder, Size = V3(0.03, 0.17, 0.17), Color = LENS, Material = Enum.Material.Neon })
	local at = V3(r.G.tip.X, r.G.tip.Y - (rifle and 0.27 or 0.24) * r.s, r.G.tip.Z * (rifle and 0.62 or 0.75)) -- gun space
	local turn = CFrame.Angles(0, math.rad(90), 0) -- a cylinder lies along its x
	for i, p in ipairs({ body, lens }) do
		local w = Instance.new("Weld")
		p.Parent, w.Parent = r.gun, p
		w.C0, w.Part0, w.Part1 = r.hold * CF(at + V3(0, 0, i == 2 and -0.32 or 0)) * turn, r.handle, p
	end
	local a = Instance.new("Attachment")
	a.Name, a.CFrame, a.Parent = "LampAt", r.hold * CF(at + V3(0, 0, -0.36)), r.handle
	local far = Instance.new("Attachment")
	far.Name, far.CFrame, far.Parent = "LampFar", a.CFrame * CF(0, 0, -13), r.handle
	local light = Instance.new("SpotLight")
	light.Face, light.Range, light.Angle, light.Brightness, light.Color, light.Shadows, light.Enabled = Enum.NormalId.Front, 46, 46, 0, LENS, false, false
	light:SetAttribute("B0", 7)
	light.Parent = a
	local cone = Instance.new("Beam")
	cone.Texture, cone.Attachment0, cone.Attachment1 = Ids.Cone or "", a, far
	cone.FaceCamera, cone.LightEmission, cone.LightInfluence, cone.TextureMode, cone.TextureLength, cone.TextureSpeed = true, 1, 0, Enum.TextureMode.Stretch, 1, 0
	cone.Width0, cone.Width1, cone.Segments, cone.Color, cone.Transparency = 0.25, 8.5, 6, ColorSequence.new(LENS), NumberSequence.new(0.90)
	cone.Parent = a
	local board = Instance.new("BillboardGui")
	board.Size, board.LightInfluence, board.Adornee, board.MaxDistance = UDim2.fromScale(0.6, 0.6), 0, a, 200
	local glow = Instance.new("ImageLabel")
	glow.Size, glow.BackgroundTransparency, glow.Image, glow.ImageColor3 = UDim2.fromScale(1, 1), 1, Ids.Glow or "", LENS
	glow.Parent = board
	board.Parent = a
	return setmetatable({ r = r, a = a, far = far, light = light, cone = cone, board = board, glow = glow, parts = { body, lens }, on = false, id = "torch" .. tostring(r.slot) .. tostring(math.random(1e6)) }, Lamp)
end
function Lamp:guest(on, shadow) -- only the nearest ones really throw light
	if self.on == on and self.shadow == shadow then
		return
	end
	self.on, self.shadow = on, shadow
	if Graphics and Graphics.guest then
		Graphics.guest(self.id, on and { self.light } or nil, { shadow = shadow })
	else
		self.light.Enabled, self.light.Brightness, self.light.Shadows = on, on and 7 or 0, on and shadow
	end
end
function Lamp:step(eye) -- the glare: the more it looks into your face, the bigger
	local at = self.a.WorldCFrame
	local d = eye - at.Position
	local dist = d.Magnitude
	local k = math.max(0, at.LookVector:Dot(d / math.max(dist, 0.1)))
	k = k ^ 14
	local s = 0.5 + k * (1.6 + dist * 0.035)
	self.board.Size = UDim2.fromScale(s, s)
	self.glow.ImageTransparency = 0.55 - 0.45 * k
end
function Lamp:gone()
	self:guest(false)
	for _, x in ipairs({ self.a, self.far, self.parts[1], self.parts[2] }) do
		x:Destroy()
	end
end
-- the watch of the bodyguard: it glows green for the 0.8 s before he strikes (range 16: he stands behind you, the green has to lie on your hands). A part called Dial in his model, else a small one at his left wrist
local GREEN = Color3.fromRGB(96, 255, 140)
local function watch(r, on)
	local w = r.watch
	if on and not w then
		local dial = r.m:FindFirstChild("Dial", true)
		if not (dial and dial:IsA("BasePart")) then
			dial = plain({ Name = "Dial", Size = V3(0.05, 0.24, 0.24), Color = GREEN, Material = Enum.Material.Neon, Transparency = 1 })
			local weld = Instance.new("Weld")
			dial.Parent, weld.Parent = r.m, dial
			weld.C0, weld.Part0, weld.Part1 = CF(-0.54 * r.s, -0.62 * r.s, 0), r.m["Left Arm"], dial
		end
		local board = Instance.new("BillboardGui")
		board.Size, board.LightInfluence, board.Adornee, board.MaxDistance, board.Enabled = UDim2.fromScale(1.5, 1.5), 0, dial, 160, false
		local glow = Instance.new("ImageLabel")
		glow.Size, glow.BackgroundTransparency, glow.Image, glow.ImageColor3, glow.Parent = UDim2.fromScale(1, 1), 1, Ids.Glow or "", GREEN, board
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color, light.Shadows, light.Enabled, light.Parent = 16, 3, GREEN, false, false, dial
		board.Parent = dial
		w = { dial = dial, board = board, light = light, mat = dial.Material, color = dial.Color, clear = dial.Transparency }
		r.watch = w
	end
	if w then
		w.board.Enabled, w.light.Enabled = on, on
		w.dial.Material, w.dial.Color, w.dial.Transparency = on and Enum.Material.Neon or w.mat, on and GREEN or w.color, on and 0 or w.clear
	end
end
local function tap(r) -- the ring on wood, and the dust that jumps: whoever plays without sound sees it
	local d = r.dust
	if not d then
		d = Instance.new("Attachment")
		d.Name, d.Position, d.Parent = "TapAt", V3(0.9, -0.4, -1.3), r.hrp
		local e = Instance.new("ParticleEmitter")
		e.Enabled, e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = false, "rbxasset://textures/particles/smoke_main.dds", 0, NumberRange.new(0.35, 0.6), NumberRange.new(1.6, 3), Vector2.new(50, 50)
		e.Size, e.Transparency = NumberSequence.new(0.12, 0.5), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.Acceleration, e.Drag, e.LightInfluence, e.EmissionDirection, e.Parent = ColorSequence.new(Color3.fromRGB(196, 184, 160)), V3(0, -5, 0), 2, 0.5, Enum.NormalId.Top, d
		r.dust, d = e, e
	end
	d:Emit(r.a.Tap == 3 and 12 or 7)
	Mix.at(r.hrp, "ring_tap", { near = 14, far = 140 })
end
local function lamps(eye) -- twice a second: who is near, and whose lamps burn for real
	local list = {}
	for _, r in pairs(rigs) do
		r.far = (r.hrp.Position - eye).Magnitude
		table.insert(list, r)
	end
	table.sort(list, function(a, b)
		return a.far < b.far
	end)
	for i, r in ipairs(list) do
		r.rank = i
	end
	list = {}
	for _, r in pairs(rigs) do
		if r.lamp then
			table.insert(list, { r.lamp, r.far })
		end
	end
	table.sort(list, function(a, b)
		return a[2] < b[2]
	end)
	for i, l in ipairs(list) do
		if i > 2 or l[2] > 110 then
			l[1]:guest(false)
		end
	end
	for i, l in ipairs(list) do
		if i <= 2 and l[2] <= 110 then
			l[1]:guest(true, i == 1)
		end
	end
end

-- ===== dying =====
-- He falls here, in the frame the bullet arrives (SoldierFall). The body stays where the server anchored it, only the picture falls.
local function world(from, to)
	local hit = workspace:Raycast(from, to - from, rays)
	if hit then
		return hit.Position, hit.Normal
	end
	return nil, nil
end
local function solid() -- what stops a falling body
	rays.FilterDescendantsInstances = { folder, workspace.CurrentCamera, Players.LocalPlayer.Character, workspace:FindFirstChild("Loose") or folder, workspace:FindFirstChild("Crowd") or folder }
	rays.RespectCanCollide = true
end
-- X for the eyes and a dead mouth: small black strips glued to the front of his head
local FACE = {
	{ -0.20, 0.10, 45, 0.27, 0.05 }, { -0.20, 0.10, -45, 0.27, 0.05 }, { 0.20, 0.10, 45, 0.27, 0.05 }, { 0.20, 0.10, -45, 0.27, 0.05 }, { -0.05, -0.245, 9, 0.13, 0.045 }, { 0.055, -0.247, -13, 0.12, 0.045 },
}
local SHUT = { { -0.20, 0.07, 5, 0.20, 0.04 }, { 0.20, 0.07, -5, 0.20, 0.04 }, { 0, -0.25, 0, 0.17, 0.035 } } -- grabbed from behind: eyes shut, a straight mouth
local Face
pcall(function()
	Face = require(RS:WaitForChild("Face", 5))
end)
local function deadFace(r, shut)
	r.face = {}
	if r.m:GetAttribute("Face") then -- a painted face has its own shut eyes
		if Face then
			Face.auto(r.m, false)
			Face.set(r.m, "shut", "rest")
		end
		return
	end
	local head = r.m.Head
	local decal = head:FindFirstChildOfClass("Decal")
	if decal then
		decal.LocalTransparencyModifier = 1
	end
	for i, f in ipairs(shut and SHUT or FACE) do
		local p, w = plain({ Size = V3(f[4], f[5], 0.02), Color = Color3.fromRGB(16, 12, 12), Material = Enum.Material.SmoothPlastic }), Instance.new("Weld")
		p.Parent, w.Parent = r.m, p
		w.C0 = CFrame.Angles(0, -math.asin(f[1] / 0.63), 0) * CF(0, f[2] * r.s, -0.632 * r.s) * CFrame.Angles(0, 0, math.rad(f[3])) -- the front of the head is round
		w.Part0, w.Part1 = head, p
		r.face[i] = p
	end
end
-- the gun of a man who is down can be taken (user, 2026-12-29: "cant pick up other guns"). The rounds of a gun he has already come by themselves when he walks over it (event rounds:WHO)
local TOOL = { AKM = "AKM", UZI = "Mini Uzi", R870 = "Remington 870", USP = "USP Compact", DEAGLE = "Desert Eagle" }
local drops = 0
local function has(name)
	local me = Players.LocalPlayer
	local bag, body = me:FindFirstChild("Backpack"), me.Character
	return bag and bag:FindFirstChild(name) or body and body:FindFirstChild(name)
end
local function takeable(r, g)
	local tool = TOOL[r.m:GetAttribute("Gun") or ""]
	if not tool or not workspace:GetAttribute("Mission") then
		return
	end
	local Use = require(RS:WaitForChild("Use"))
	drops += 1
	local sign
	sign = Use.add("drop" .. drops % 24, { part = g.PrimaryPart, verb = "TAKE", label = string.upper(tool), reach = 6.5, rank = 9, thing = g, test = function()
		return g.Parent ~= nil and not has(tool) and (g.PrimaryPart.AssemblyLinearVelocity.Magnitude < 1)
	end, press = function()
		sign:remove()
		RS.Mission:FireServer("gun", r.m)
		g:Destroy()
		task.delay(0.15, function() -- into his hand
			for _ = 1, 20 do
				if has(tool) then
					require(RS.Control).hand(tool)
					return
				end
				task.wait(0.05)
			end
		end)
	end })
	g.Destroying:Once(function()
		sign:remove()
	end)
end
local function clear(g) -- it never stays under, in or behind a body (user, 2026-12-30)
	local Loot = require(RS:WaitForChild("Loot"))
	task.delay(1, function()
		while g.Parent and g.PrimaryPart do
			local p = g.PrimaryPart
			if p.AssemblyLinearVelocity.Magnitude < 1 and Loot.covered(p.Position - V3(0, 0.1, 0), 0.7) then
				local at = Loot.free(p.Position, 1.2)
				if at then
					local look = p.CFrame.LookVector * FLAT
					look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
					local from, to = g:GetPivot(), CFrame.lookAt(at + V3(0, 0.14, 0), at + V3(0, 0.14, 0) + look) * CFrame.Angles(0, 0, math.rad(90)) -- flat on its side
					for _, d in ipairs(g:GetDescendants()) do
						if d:IsA("BasePart") then
							d.Anchored = true
						end
					end
					for i = 1, 8 do
						if g.Parent then
							g:PivotTo(from:Lerp(to, i / 8))
						end
						task.wait()
					end
				end
			end
			task.wait(0.6)
		end
	end)
end
local function dropGun(r, push) -- the gun leaves his hands: a copy that really falls
	if r.gunHidden then
		return
	end
	local g = r.gun:Clone()
	for _, d in ipairs(g:GetDescendants()) do
		if d:IsA("Attachment") or d:IsA("Beam") or d:IsA("Light") or d:IsA("ParticleEmitter") or d.Name == "Torch" or d.Name == "Lens" or (d:IsA("JointInstance") and not (d.Part1 and d.Part1:IsDescendantOf(g) and d.Part0 and d.Part0:IsDescendantOf(g))) then
			d:Destroy()
		end
	end
	showGun(r, false)
	for _, d in ipairs(g:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanTouch, d.CanCollide, d.LocalTransparencyModifier = false, false, d.Size.Magnitude > 0.7, 0
			pcall(function()
				d.CollisionGroup = "GunDebris"
			end)
		end
	end
	g.Name = "DroppedGun"
	g.Parent = workspace
	r.drop = g
	local aside = Vector3.yAxis:Cross(push) * (math.random() < 0.5 and 1 or -1) -- beside him, not under him
	loose(g.PrimaryPart, aside * (4.5 + math.random() * 2) + push * 1.5 + r.vel + V3(0, 3, 0), V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 9, nil)
	Foley.drops(g, r.G.kit ~= "pistol")
	litterAt(g, 60)
	takeable(r, g)
	clear(g)
end
local function real(r, cf) -- out of the space of a man of the usual size (around the spot under his feet) into the world, and back
	return r.s == 1 and cf or CF(r.spot + (cf.Position - r.spot) * r.s) * cf.Rotation
end
local function usual(r, cf)
	return r.s == 1 and cf or CF(r.spot + (cf.Position - r.spot) / r.s) * cf.Rotation
end
local function showFall(r) -- the falling blocks, written into the joints
	local p, j = r.fall.parts, r.j
	if r.s ~= 1 then
		p = {}
		for k in pairs(LIMBS) do
			p[k] = real(r, r.fall.parts[k])
		end
	end
	local inv = p.torso:Inverse()
	j.root.C0 = r.hrp.CFrame:Inverse() * p.torso
	j.neck.C0, j.rs.C0, j.ls.C0, j.rh.C0, j.lh.C0 = inv * p.head, inv * p.ra, inv * p.la, inv * p.rl, inv * p.ll
end
local function blocks(r)
	local parts = {}
	r.spot = r.hrp.Position - V3(0, 3 * r.s, 0)
	for k, n in pairs(LIMBS) do
		parts[k] = usual(r, r.m[n].CFrame)
	end
	return parts
end
local function worldOf(r) -- what a falling body feels
	if r.s == 1 then
		return world
	end
	return function(from, to)
		local at, normal = world(r.spot + (from - r.spot) * r.s, r.spot + (to - r.spot) * r.s)
		return at and r.spot + (at - r.spot) / r.s, normal
	end
end
local function noLamp(r)
	if r.lamp then
		r.lamp:gone()
		r.lamp = nil
	end
end
local function die(r, hit)
	if r.newMag then -- it falls out of his hand
		local p = r.newMag
		r.newMag = nil
		p.Parent = workspace
		loose(p, V3(0, 2, 0) + r.vel, V3(6, 0, 0), FLOOR[r.G.kit])
		litterAt(p, 12)
	end
	endReload(r)
	noLamp(r)
	if r.watch then
		watch(r, false)
	end
	r.fx:gone()
	solid()
	if not hit then -- not a bullet of the player: he goes down away from whoever did it
		local from = r.m:GetAttribute("HitFrom")
		local d = typeof(from) == "Vector3" and (r.torso.Position - from) * FLAT or -r.hrp.CFrame.LookVector
		d = d.Magnitude > 0.1 and d.Unit or -r.hrp.CFrame.LookVector
		hit = { part = "torso", point = r.torso.Position - d * 0.5, dir = d, power = 1 }
	end
	local parts = blocks(r)
	if r.s ~= 1 then
		hit = table.clone(hit)
		hit.point = r.spot + (hit.point - r.spot) / r.s
	end
	r.fall, r.fellAt, r.rest = Fall.new(parts, r.vel / r.s, hit, worldOf(r), math.random(1, 1e6)), os.clock(), false
	deadFace(r)
	dropGun(r, (hit.dir * FLAT).Magnitude > 0.1 and (hit.dir * FLAT).Unit or Vector3.zAxis)
	rigs[r.m], dead[r.m] = nil, r
end
-- a takedown laid him down: he lies exactly like that. No fall, nothing under him, the gun stays with him
local function keep(r, mild)
	solid()
	endReload(r)
	noLamp(r)
	r.fx:gone()
	local parts = blocks(r)
	r.fall, r.fellAt, r.rest, r.kept, r.chest = { parts = parts }, os.clock(), true, mild and "sleeps" or "lies", parts.torso
	deadFace(r, true)
	rigs[r.m], dead[r.m] = nil, r
end
local function stepDead(r, now, dt)
	local t = now - r.fellAt
	if r.kept == "sleeps" then -- he only sleeps: he breathes
		r.fall.parts.torso = r.chest + V3(0, 0.018 * math.sin(t * 2 * math.pi * 0.23), 0)
		showFall(r)
	elseif r.hrp.CFrame ~= r.rootAt then -- the root comes late from the server: the body does not follow it
		r.rootAt = r.hrp.CFrame
		showFall(r)
	end
	if not r.torso.CanQuery then -- the server switches it off: bullets must still find the body
		for _, n in pairs(LIMBS) do
			r.m[n].CanQuery = true
		end
	end
	if not r.rest then
		r.rest = r.fall:step(math.min(dt, 1 / 20))
		showFall(r)
		if r.fall.landed and r.thud ~= r.fall then -- his weight on the ground, in the same picture
			r.thud = r.fall
			Foley.body(r.torso)
		end
	end
	if t > BODY_STAYS and not workspace:GetAttribute("Mission") then
		local k = math.clamp((t - BODY_STAYS) / 0.9, 0, 1)
		for _, d in ipairs(r.m:GetDescendants()) do
			if d:IsA("BasePart") and (r.kept or not d:IsDescendantOf(r.gun)) then
				d.LocalTransparencyModifier = k
			end
		end
	elseif t > 1.5 and not r.a.Dead and r.hum.Health > 0 and not r.kept then -- the server counted differently: he lives
		for _, f in ipairs(r.face) do
			f:Destroy()
		end
		local decal = r.m.Head:FindFirstChildOfClass("Decal")
		if decal then
			decal.LocalTransparencyModifier = 0
		end
		if Face and r.m:GetAttribute("Face") then
			Face.set(r.m, "open", "rest")
			Face.auto(r.m, true)
		end
		showGun(r, true)
		if r.drop then
			r.drop:Destroy()
			r.drop = nil
		end
		GunHit.alive(r.m)
		if r.j.gun.Part0 ~= r.m["Right Arm"] then -- it hangs in front of his chest: back to his hand, from where it is
			local gun, ra = r.handle.CFrame, r.m["Right Arm"]
			r.j.gun.Part0, r.j.gun.C0 = ra, ra.CFrame:Inverse() * gun * r.j.gun.C1
		end
		Grabbed.give(r.m, "keep") -- or nobody would draw him any more
		r.fall, r.fx, r.away = nil, Fx.other(r.G.fx, r.tip), true
		dead[r.m], rigs[r.m] = nil, r
	end
end
GunHit.Felt:Connect(function(m, part, point, dir, power, kills, lies)
	local r = rigs[m] or dead[m]
	if not r then
		return
	end
	if r.fall then
		if r.kept then -- the first bullet into a man who was laid down: from now on his weight does the rest
			r.kept = nil
			r.fall = Fall.new(r.fall.parts, ZERO, { limp = true, part = SHORT[part] or "torso", point = r.spot + (point - r.spot) / r.s, dir = dir, power = 0 }, worldOf(r), math.random(1, 1e6))
		end
		r.fall:hit(SHORT[part] or "torso", r.spot + (point - r.spot) / r.s, dir, power)
		r.rest = false
	elseif kills and not r.a.Floor then -- Floor: one bullet does not end him, only the server knows
		die(r, { part = SHORT[part] or "torso", point = point, dir = dir, power = power })
	elseif not lies or r.a.Floor then
		r.life:flinch(part, r.hrp.CFrame:VectorToObjectSpace(dir), kills and power * 1.8 or power)
	end
end)

function onAttribute(r, name)
	if name == "BarkAt" then
		if r.a.BarkGroup == "hush" then -- he breaks off
			Voice.stop(r.m)
		elseif r.a.BarkGroup and not r.fall then
			Voice.bark(r.m, r.a.BarkGroup, r.a.BarkGroup == "down" and r.a.BarkName or nil)
		end
	elseif name == "Light" then
		if r.a.Light and not r.lamp and not r.fall then
			r.lamp = newLamp(r)
		elseif not r.a.Light then
			noLamp(r)
		end
	elseif name == "Disarmed" and r.a.Disarmed and not r.fall then
		dropGun(r, r.hrp.CFrame.LookVector)
	elseif name == "Tell" and not r.fall then
		watch(r, r.a.Tell == true)
	elseif name == "StrikeAt" and r.a.StrikeAt and not r.fall then
		local at = r.a.StrikeAt
		Mix.at(r.hrp, "cloth_grab", { loud = 0.8 })
		task.delay(Moves.STRIKE.contact - 0.08, function()
			if r.a.StrikeAt == at and not r.fall then
				Mix.at(r.hrp, "fight_swing")
			end
		end)
	elseif name == "TapAt" and r.a.TapAt and not r.fall then
		tap(r)
	end
end
for _, m in ipairs(folder:GetChildren()) do
	track(m)
end
folder.ChildAdded:Connect(track)
folder.ChildRemoved:Connect(gone)
Grabbed.changed:Connect(function(m, who, _, _, more)
	if who == "keep" and rigs[m] then
		keep(rigs[m], more and more.mild)
	end
end)

-- ===== every frame =====
local function yawOf(v)
	return math.atan2(-v.X, -v.Z)
end
local function wrap(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end
local q = {} -- what SoldierLife is asked, one table for all
local function stepReload(r) -- the clock of the server, stretched to its length. Sounds and things that fall out by it
	local a, R = r.a, Moves.RELOADS[r.G.kit]
	local started = a.ReloadAt
	local t
	if type(started) == "number" then
		local long = a.ReloadLen or R.length
		t = Clock.now() - started
		if not R.shells then
			t *= R.length / long
			long = R.length
		end
		if t < 0 or t >= long then
			t = nil
		end
	end
	if t then
		if r.reload ~= started then
			endReload(r)
			r.reload, r.done = started, {}
		end
		for i, s in ipairs(R.steps) do
			local at, n = s[1], i
			if R.shells and s.every then -- one after the other, as many as the server puts in
				local k = math.floor((t - R.first) / R.shells)
				at, n = R.first + k * R.shells + s[1], i + 100 * k
				if k < 0 or R.first + (k + 1) * R.shells > (a.ReloadLen or 0) + 0.1 then
					at = 1e9
				end
			end
			if t >= at and not r.done[n] then
				r.done[n] = true
				if t - at < 0.3 then
					if s[2] == "mag" then
						oldMag(r)
					else
						Sounds.at(r.handle, s[2], 1, 6, 60)
					end
				end
			end
		end
	elseif r.reload then
		endReload(r)
	end
	return t
end
local JOINTS = { "root", "neck", "rs", "ls", "rh", "lh", "gun" }
local function between(r) -- a picture between two poses: he moves on from r.from to r.to in r.parts equal pieces
	if r.part >= r.parts then
		return
	end
	r.part += 1
	if r.parts == 4 and r.part % 2 == 1 then -- far away every second picture is enough
		return
	end
	local j, to, from, k = r.j, r.to, r.from, r.part / r.parts
	for _, n in ipairs(JOINTS) do
		j[n].C0 = k == 1 and to[n] or from[n]:Lerp(to[n], k)
	end
end
local function stepAlive(r, dt, parts) -- parts: he is worked out in every so many pictures, between() draws the others
	local a = r.a
	if r.away then -- he got loose, or he has stopped acting: from where the blocks are now back into his own life
		r.away, r.back, r.yaw, r.linked = nil, { t = 0 }, nil, false
		for n, jt in pairs(r.j) do
			r.back[n] = jt.C0
		end
		if r.lastAt and (r.lastAt.Position - r.hrp.Position).Magnitude < 4 then -- whoever had him moved his root part too: the chest starts where it was seen
			r.back.root = r.hrp.CFrame:ToObjectSpace(r.lastAt)
		end
		r.lastAt, r.weight = nil, nil
		r.back.held = r.back.rs * r.back.gun -- the gun in front of his chest: it comes up on the short way, whatever his arm does
		r.life:arrive()
		showGun(r, not a.Disarmed)
	end
	local blind = a.Dazzled ~= nil and Clock.now() < a.Dazzled -- headlights: the gun sinks, he looks away
	local aiming = a.Aim == true and not blind
	r.aimK += ((aiming and 1 or 0) - r.aimK) * (1 - math.exp(-9 * dt))
	r.crouchK += ((a.Crouch == true and 1 or 0) - r.crouchK) * (1 - math.exp(-8 * dt))

	-- head, arms and gun turn to the target, the chest stays straight; when he steps around they stay on the target
	local here = r.hrp.CFrame
	local yaw = yawOf(here.LookVector)
	local turned = wrap(yaw - (r.yaw or yaw))
	r.yaw = yaw
	r.turn += (turned / math.max(dt, 1e-3) - r.turn) * (1 - math.exp(-12 * dt))
	r.twist = math.clamp(wrap(r.twist - turned), -MAX_TWIST, MAX_TWIST)
	local tw, pt = 0, 0
	local at = a.AimAt
	if at then
		local d = at - (here.Position + V3(0, (1.4 - 1.0 * r.crouchK) * r.s, 0))
		local flat = V3(d.X, 0, d.Z)
		if flat.Magnitude > 0.5 then
			tw = math.clamp(wrap(yawOf(flat) - yaw), -MAX_TWIST, MAX_TWIST)
			pt = math.clamp(math.atan2(d.Y, flat.Magnitude), -MAX_PITCH, MAX_PITCH)
		end
	end
	if blind then
		tw, pt = math.clamp(tw + 0.65, -MAX_TWIST, MAX_TWIST), -0.45
	end
	local blow = a.StrikeAt and Clock.now() - a.StrikeAt -- the gun goes up beside his ear and comes down on you
	if blow and (blow < 0 or blow > Moves.STRIKE.length + 0.1) then
		blow = nil
	end
	local ease = 1 - math.exp(-(aiming and 11 or 5) * dt)
	r.twist += (tw - r.twist) * ease
	r.pitch += (pt - r.pitch) * ease
	r.vel = r.hrp.AssemblyLinearVelocity * FLAT
	r.kick = math.max(0, r.kick - math.min(dt, 1 / 60) * 14)
	local t = stepReload(r)

	local state = a.State or "calm"
	if state == "curious" then -- first he only listens, then he goes there like a man who searches
		r.went = r.went or r.vel.Magnitude > 1.5
		state = r.went and "search" or "suspicious"
	else
		r.went = nil
		state = state == "flee" and "combat" or state
	end
	local s = r.s
	local spot = s == 1 and here or CF(here.Position / s) * here.Rotation
	q.vel, q.turn, q.state, q.aim, q.twist, q.pitch, q.crouch, q.reload, q.kick = here:VectorToObjectSpace(r.vel) / s, r.turn, state, r.aimK, r.twist, r.pitch, r.crouchK, t, r.kick
	q.strike = blow
	q.long, q.at, q.mark, q.ready, q.pump = a.ReloadLen, spot, aiming and at and here:PointToObjectSpace(at) / s or nil, a.Light == true or a.Wary == true or blind, os.clock() - r.shotAt
	local J = r.life:step(dt, q)
	r.kick = math.max(0, r.kick - math.max(dt - 1 / 60, 0) * 14) -- far men are worked out seldom: the blow of a shot must still be seen
	if s ~= 1 then
		local big = r.big or {}
		r.big = big
		for _, n in ipairs(JOINTS) do
			big[n] = CF(J[n].Position * s) * J[n].Rotation
		end
		big.foot, big.newMag = J.foot, J.newMag and CF(J.newMag.Position * s) * J.newMag.Rotation
		J = big
	end
	if J.foot and not a.Silent then
		Steps.npc(r.hrp, r.vel.Magnitude)
	end
	local b, k = r.back, 1
	if b then
		b.t += dt / 0.25
		k = b.t * b.t * (3 - 2 * b.t)
		r.back = b.t < 1 and b or nil
	end
	b = r.back
	local j = r.j
	do -- weight, and nobody goes through himself. The gun goes with the right arm
		local mem = r.weight or {}
		r.weight = mem
		local fast = J.hurry and 14 or 9
		local neck, rs, ls = Fit.calm(mem, "neck", J.neck, dt, fast), Fit.calm(mem, "rs", J.rs, dt, fast), Fit.calm(mem, "ls", J.ls, dt, fast)
		J.neck, J.rs, J.ls = Fit.fit(neck, rs, ls, r.s or 1, mem, dt, r.G.kit ~= "pistol")
	end
	if b then
		for n, jt in pairs(j) do
			jt.C0 = b[n]:Lerp(J[n], k)
		end
		j.gun.C0 = j.rs.C0:Inverse() * b.held:Lerp(J.rs * J.gun, k)
	elseif parts > 1 and r.linked then
		local from, to = r.to, r.from -- where he was going to is where he starts now
		r.from, r.to, r.part, r.parts = from, to, 0, parts
		for _, n in ipairs(JOINTS) do
			to[n] = J[n]
		end
		between(r)
	else
		j.root.C0, j.neck.C0, j.rs.C0, j.ls.C0, j.rh.C0, j.lh.C0, j.gun.C0 = J.root, J.neck, J.rs, J.ls, J.rh, J.lh, J.gun
		r.linked, r.part, r.parts = parts > 1, 1, 1
		if parts > 1 then
			for _, n in ipairs(JOINTS) do
				r.to[n] = J[n]
			end
		end
	end
	if b then
		r.linked, r.part, r.parts = false, 1, 1
	end
	if r.mag then
		if J.newMag then
			if not r.newMag then
				r.newMag = bareMag(r)
				r.newMag.Anchored, r.newMag.CanCollide, r.newMag.CanQuery, r.newMag.CanTouch = true, false, false, false
				r.newMag.Parent = workspace.CurrentCamera
				hide(r.newMag, false)
			end
			r.newMag.CFrame = here * J.root * J.newMag * CF(-r.G.mag) * r.magAt
		elseif r.newMag then -- it is in
			r.newMag:Destroy()
			r.newMag = nil
			hide(r.mag, false)
		end
	end
	r.fx.port = here * J.root * J.rs * J.gun * r.G.port
	r.fx.vel = r.vel
end
local function pumping(r) -- the fore-end goes back and forth after a shot of the 870
	local p = r.pump
	local k = Moves.pump(os.clock() - r.shotAt)
	if k > 0 or p.was then
		p.was = k > 0
		local w = p.weld
		if not w then -- its weld may hold it fast: from now on one that can move
			for _, d in ipairs(r.gun:GetDescendants()) do
				if d:IsA("WeldConstraint") and (d.Part0 == p.part or d.Part1 == p.part) then
					d:Destroy()
				end
			end
			w = Instance.new("Motor6D")
			w.Name, w.Parent = "PumpAt", p.part
			w.Part0, w.Part1 = r.handle, p.part
			p.weld = w
		end
		w.C0 = p.at * CF(0, 0, 0.55 * k)
	end
end

local tracers, shown = {}, 0 -- a few parts that fly again and again
local function tracer(from, to)
	local dir = to - from
	local len = dir.Magnitude
	if len < 4 then
		return
	end
	local tr
	for _, x in ipairs(tracers) do
		if not x.on then
			tr = x
			break
		end
	end
	if not tr then
		if #tracers >= 10 then
			return
		end
		local p = plain({ Name = "Tracer", Anchored = true, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 205, 140), Transparency = 0.35, Size = V3(0.05, 0.05, 6) })
		tr = { p = p }
		table.insert(tracers, tr)
	end
	tr.on, tr.from, tr.dir, tr.len, tr.t = true, from, dir / len, len, 0
	local seg = math.min(6, len * 0.4)
	if tr.seg ~= seg then
		tr.seg = seg
		tr.p.Size = V3(0.05, 0.05, seg)
	end
	tr.p.CFrame = CFrame.lookAt(from + tr.dir * seg * 0.5, to)
	tr.p.Parent = workspace
	shown += 1
end
local function stepTracers(dt)
	for _, x in ipairs(tracers) do
		if x.on then
			x.t += dt * 900
			if x.t >= x.len then
				x.on = false
				x.p.Parent = nil
				shown -= 1
			else
				local head = x.from + x.dir * math.min(x.len, x.t + x.seg)
				x.p.CFrame = CFrame.lookAt(head - x.dir * x.seg * 0.5, head)
			end
		end
	end
end

local frame, slow = 0, 0
local TAN35 = math.tan(math.rad(35))
local FULL, SLOW = { 1, 2, 3, 4, 4 }, { 1, 1, 2, 2, 3 } -- near, up to 26 studs, up to 40, far, out of the picture: worked out in every so many pictures (SLOW: a phone that makes only 30 a second)
local pace = 1 / 60
local due = { {}, {}, {}, {}, {} }
local Still = require(game:GetService("ReplicatedStorage"):WaitForChild("Control"))
RunService:BindToRenderStep("ArmedMen", 198, function(dt)
	if Still.still() then -- the pause: nobody even breathes
		return
	end
	debug.profilebegin("Men draw") -- (MicroProfiler, tests/brains/run.py cost)
	local cam = workspace.CurrentCamera
	local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
	local zoom = math.tan(math.rad(cam.FieldOfView / 2)) / TAN35 -- through a scope the far ones are near
	local size = cam.ViewportSize
	local edge = math.cos(math.min(1.5, math.atan(zoom * TAN35 * math.sqrt(1 + (size.X / math.max(size.Y, 1)) ^ 2)) + 0.12)) -- the corner of the picture
	frame += 1
	pace += (dt - pace) * 0.05
	local every = pace > 0.024 and SLOW or FULL
	for m, r in pairs(rigs) do
		r.acc += dt
		if not m.Parent then
			gone(m)
		elseif Grabbed.who(m) then -- somebody else draws him
			if not r.away then
				r.away = true
				endReload(r)
			end
		elseif r.a.Dead then
			die(r, nil)
		elseif r.a.Act ~= nil or r.a.Seat ~= nil or r.a.Drawn == false then -- (Moves.mine)
			if not r.away then
				r.away = true
				endReload(r)
			end
			showGun(r, r.a.Drawn ~= false and not r.a.Disarmed)
		elseif r.a.State == "beaten" then
			r.away = true
		else
			local d = r.hrp.Position - eye
			local dist = d.Magnitude
			local far = dist * zoom
			if far < 380 then
				local seen = dist < 9 or d:Dot(look) > edge * dist
				local n = not seen and 5 or far > 40 and 4 or far > 26 and 3 or (far > 18 or (r.rank or 1) > 2 and far > 12) and 2 or 1
				if (frame + r.slot) % every[n] == 0 or r.acc > 0.12 then
					table.insert(due[n], r)
				elseif seen then
					between(r)
				end
			end
		end
	end
	for n = 1, 5 do -- those of one kind share their dt, SoldierLife works its springs out once for it
		local list = due[n]
		if #list > 0 then
			local step = n == 1 and dt or nil
			for i, r in ipairs(list) do
				step = step or r.acc
				local mine = math.abs(r.acc - step) < 0.004 and step or r.acc
				r.acc = 0
				stepAlive(r, math.min(mine, 0.2), n < 5 and every[n] or 1)
				if r.pump then
					pumping(r)
				end
				list[i] = nil
			end
		end
	end
	for _, r in pairs(rigs) do
		if r.lamp then
			r.lamp:step(eye)
		end
	end
	local now = os.clock()
	for m, r in pairs(dead) do
		if m.Parent then
			stepDead(r, now, dt)
		else
			dead[m] = nil
		end
	end
	if shown > 0 then
		stepTracers(dt)
	end
	slow += dt
	if slow > 0.5 then
		slow = 0
		lamps(eye)
		sweepUp(cam)
	end
	debug.profileend()
end)

-- ===== shots =====
local spots, spotAt = {}, 0 -- places where shots sound
local function mark(to, normal, inst, from)
	if typeof(normal) == "Vector3" and inst and inst:IsA("BasePart") and not inst:IsDescendantOf(folder) and not Players:GetPlayerFromCharacter(inst:FindFirstAncestorOfClass("Model")) then
		Fx.hit({ Instance = inst, Normal = normal, Position = to, Material = inst.Material })
		local struck = RS:FindFirstChild("Struck") -- bottles, lamps, sheets of steel answer to his bullets like to yours (Props)
		if struck then
			struck:Fire(inst, "bullet", to, (to - from).Unit)
		end
	end
end
enemyRemote.OnClientEvent:Connect(function(kind, m, a, to, normal, inst, more)
	if kind ~= "shot" or typeof(m) ~= "Instance" then
		return
	end
	local r = rigs[m]
	local G = r and r.G or Moves.GUNS[m:GetAttribute("Gun")] or Moves.GUNS.AKM
	local from = r and r.tip.WorldPosition or a
	if r then
		r.kick = math.min(1.4, r.kick + (G.kick or 1))
		r.shotAt = os.clock()
		r.fx:shot()
	end
	spotAt = spotAt % 12 + 1
	local sp = spots[spotAt]
	if not sp or not sp.Parent then
		sp = Instance.new("Attachment")
		sp.Parent = workspace.Terrain
		spots[spotAt] = sp
	end
	sp.WorldPosition = from
	Sounds.at(sp, G.shot, 1, G.near, G.far)
	if G.tail then
		Sounds.at(sp, G.tail, 0.8, G.near * 2, G.far)
	end
	if r and r.pump then
		for _, s in ipairs(Moves.PUMP) do
			task.delay(s[1], function()
				if rigs[m] == r then
					Sounds.at(r.handle, s[2], 1, 7, 90)
				end
			end)
		end
	end
	tracer(from, to)
	if not (inst and Players:GetPlayerFromCharacter(inst:FindFirstAncestorOfClass("Model"))) then
		Foley.near(from, to)
	end
	mark(to, normal, inst, from)
	for _, h in ipairs(more or {}) do
		mark(h[1], h[2], h[3], from)
	end
end)
RunService:BindToRenderStep("ArmedSeen", Enum.RenderPriority.Last.Value - 1, function() -- where the chest of a man is whom somebody else draws, after everybody has drawn
	for _, r in pairs(rigs) do
		if r.away then
			r.lastAt = r.torso.CFrame
			r.acc = 0 -- (else the first picture he is ours again is a fifth of a second long, and the blend is over before anybody saw it)
		end
	end
end)
