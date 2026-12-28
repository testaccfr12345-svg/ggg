-- THE HIT: grabbing a man from behind (StarterPlayerScripts). Bare hands or a gun: choke. The knife in the hand: the cut, which is never shown.
-- The prompt, is there room, the picture, both my arms, his body, letting go. The poses come from Takedown (maths) and TakedownKeys, the server decides (TakedownServer).
-- Who can be grabbed: a living man with six blocks in workspace.Enemies who does not hunt me yet. Never: attributes NoGrab, Spare, Crouch, Dead, or somebody else draws him (Grabbed).
-- What he holds: everything with a joint `Grip` on one of his arms. Rifle and shotgun swing to his chest on their sling, the rest falls (a copy in workspace.Loose), if he gets loose he has it back.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")

local Control = require(RS:WaitForChild("Control"))
local Arms = require(RS:WaitForChild("Arms"))
local Grabbed = require(RS:WaitForChild("Grabbed"))
local Rules = require(RS:WaitForChild("GameRules"))
local Take = require(RS:WaitForChild("Takedown"))
local Motion = require(RS:WaitForChild("GunMotion"))
local Sound = require(RS:WaitForChild("MoveSounds"))
local KnifeModel = require(RS:WaitForChild("KnifeModel"))
local Use = require(RS:WaitForChild("Use"))
require(RS:WaitForChild("AimHelp")) -- it works by itself from now on
local remote = RS:WaitForChild("TakedownRemote")

local player = Players.LocalPlayer
local folder = workspace:WaitForChild("Enemies")
local CF, V3, FLAT, UP, ZERO = CFrame.new, Vector3.new, Vector3.new(1, 0, 1), Vector3.yAxis, Vector3.zero
local smooth = Motion.smooth

local REACH, BEHIND, CONE = 4.5, math.cos(math.rad(110)), math.cos(math.rad(45)) -- how near, how far behind him, how far beside the middle of the picture
local HIGH = 3.4 -- so much higher or lower he may stand on the same stairs (without stairs: one stud, a kerb)
local GRACE = 1.0 -- seconds in which he already knows and it still works
local GUN_AWAY = 0.14 -- a gun is still going down: the lunge waits, or one would see four arms
local HUNTS = { alert = true, warn = true, combat = true }
local THINGS = { "camera", "look", "move", "act", "arms", "hud" }
local LIMBS = { torso = "Torso", head = "Head", ra = "Right Arm", la = "Left Arm", rl = "Right Leg", ll = "Left Leg" }
local JOINTS = { head = "Neck", ra = "Right Shoulder", la = "Left Shoulder", rl = "Right Hip", ll = "Left Hip" }
local STAND = { torso = CFrame.identity, head = CF(0, 1.5, 0), ra = CF(1.5, 0, 0), la = CF(-1.5, 0, 0), rl = CF(0.5, -2, 0), ll = CF(-0.5, -2, 0) }
local SLING = CF(0.50, -0.38, -0.80, 0.1104, -0.4182, 0.9016, 0, 0.9072, 0.4208, -0.9939, -0.0465, 0.1002) -- his rifle hangs across his belly when his hand opens, muzzle down to his left: from behind one does not see it

local job -- the takedown that runs
local count = 0 -- how many so far in this game
local men = folder:GetChildren() -- kept up to date, so nothing has to be collected every frame
folder.ChildAdded:Connect(function(m)
	table.insert(men, m)
end)

local function me()
	local c = player.Character
	local root, hum = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	return c, root, hum
end
local function yawOf(v)
	return math.atan2(-v.X, -v.Z)
end
local function wrap(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end

-- ===== what is around him =====
local rays, solid = RaycastParams.new(), OverlapParams.new()
rays.FilterType, rays.IgnoreWater, rays.RespectCanCollide = Enum.RaycastFilterType.Exclude, true, true
solid.FilterType, solid.RespectCanCollide, solid.MaxParts = Enum.RaycastFilterType.Exclude, true, 1
local function leaveOut(c)
	local list = { folder, workspace.CurrentCamera, workspace:FindFirstChild("Loose") or folder, c } -- no hole in the list, also when I have no body right now
	rays.FilterDescendantsInstances, solid.FilterDescendantsInstances = list, list
end
-- boxes seen from the ground under him, he looks to -z: x0 x1 y0 y1 z0 z1
local ROOM = {
	stand = { -1.75, 1.75, 2.4, 4.4, -1.3, 1.0 },
	eye = { -1.5, 0.25, 2.5, 5.0, 2.0, 3.75 },
	choke = { -2.9, 2.9, 0.4, 2.3, -2.25, 2.95 },
	knife = { -2.9, 2.9, 0.4, 2.3, -1.9, 2.9 },
	core = { -1.75, 1.75, 0.4, 2.3, -1.2, 1.6 },
}
local NARROW, HEAD = 4.3, 2.53 -- from wall to wall there is never less, a door is 4.5. So far from the middle his head ends when he lies across
local SHIFTS = { { 0, 0 }, { 0.6, 0 }, { -0.6, 0 }, { 0, 0.6 }, { 0, -0.6 }, { 1.2, 0 }, { -1.2, 0 }, { 0, 1.2 }, { 0.8, 0.8 }, { -0.8, 0.8 }, { 0.8, -0.8 }, { -0.8, -0.8 } }
local others = {} -- where the other men stand
local function free(H, b, side, dx, dz, y0, deep, tilt) -- y0 = from this height on, deep = the wall behind me: nobody needs room in it, tilt = the box lies on stairs
	local x0, x1 = b[1], b[2]
	if side < 0 then
		x0, x1 = -x1, -x0
	end
	x0, x1 = x0 + dx, x1 + dx
	local z0, z1 = b[5] + dz, math.min(b[6] + dz, deep or 99)
	y0 = math.max(b[3], y0 or 0)
	for _, p in ipairs(others) do
		local q = H:PointToObjectSpace(p)
		if q.X > x0 - 0.7 and q.X < x1 + 0.7 and q.Z > z0 - 0.7 and q.Z < z1 + 0.7 then
			return false
		end
	end
	return #workspace:GetPartBoundsInBox((tilt and H * tilt or H) * CF((x0 + x1) / 2, (y0 + b[4]) / 2, (z0 + z1) / 2), V3(x1 - x0, b[4] - y0, z1 - z0), solid) == 0
end
local function way(H, from, dir, long)
	local a = H * from
	local hit = workspace:Raycast(a, H:VectorToWorldSpace(dir) * long, rays)
	return hit and hit.Distance or long
end
local function wide(H, dir) -- to the next wall on this side, low and at his arms. 99 = none
	local d = math.min(way(H, V3(0, 0.8, 0), dir, 5), way(H, V3(0, 2.6, 0), dir, 5))
	return d < 5 and d or 99
end
-- stairs or a ramp between us? Returns how much the ground rises per stud (x, 0, z seen from H) and the height under him. nil = flat, or one single edge
local function climb(H, top, deep)
	local function low(x, z)
		local p = H * V3(x, 0, z)
		local hit = workspace:Raycast(V3(p.X, top, p.Z), V3(0, -deep, 0), rays)
		return hit and hit.Position.Y or -1e3
	end
	local h, jump = {}, 0
	for z = -1, 4 do
		h[z] = low(0, z)
		if z > -1 then
			jump = math.max(jump, math.abs(h[z] - h[z - 1]))
		end
	end
	local all = math.abs(h[4] - h[-1])
	local slope = V3((low(1.2, 0.5) - low(-1.2, 0.5)) / 2.4, 0, (h[2] - h[-1]) / 3)
	if jump > 1.15 or slope.Magnitude > 1.1 or math.max(all, slope.Magnitude * 3) < 0.6 or all > 0.3 and jump > 0.75 * all then
		return nil
	end
	return slope, h[0]
end
-- can it be done here, and how: nil = no, else { origin, yaw, turn, side, shift, room, pull, slide, step, slope }
local function fits(kind, root, his, much)
	local floor = root.Position.Y - 3
	local at = his.Position + his.AssemblyLinearVelocity * FLAT * 0.10 -- he walks: where he is when my hand arrives
	local yaw = yawOf(his.CFrame.LookVector)
	local d = (his.Position - root.Position) * FLAT
	local aside = d.Magnitude > 0.1 and wrap(yawOf(d) - yaw) or 0
	if much < 0.6 and math.abs(aside) > 0.8 then -- then my view would have to turn too far
		return nil
	end
	local turn = aside * much -- I come from the side: he is pulled round to me
	local H = CF(at.X, floor, at.Z) * CFrame.Angles(0, yaw + turn, 0)
	local high = his.Position.Y - root.Position.Y
	local slope, under = climb(H, math.max(his.Position.Y, root.Position.Y) + 0.5, 6.5 + math.abs(high))
	if slope then -- on stairs his step is the floor of everything, I come to him
		floor = under
		H += V3(0, floor - H.Y, 0)
	elseif math.abs(high) > 1 then
		return nil
	end
	local tilt = slope and slope.Magnitude > 0.02 and CFrame.fromAxisAngle(V3(-slope.Z, 0, slope.X).Unit, math.atan(slope.Magnitude)) or nil
	local lean = tilt and H * tilt or H
	-- a wall behind me: my back meets it, a very near one pushes both of us forward
	local D = 9
	for _, y in ipairs({ 1.5, 3, 4.4 }) do
		D = math.min(D, way(lean, V3(0, y, 0), Vector3.zAxis, 5))
	end
	if D < (slope and 3.02 or 2.4) then
		return nil
	end
	local slide = math.max(0, 3.02 - D)
	H *= CF(0, 0, -slide)
	D += slide
	local step = slope and 0 or math.clamp(high, -1, 1)
	local kerb = slope and 0.6 or step > 0.05 and step + 0.15 or 0 -- he stands on a kerb: that is no wall, he is laid over its edge
	if not free(H, ROOM.stand, 1, 0, 0) then
		return nil
	end
	local first = H:PointToObjectSpace(root.Position).X > 0 and -1 or 1 -- the side I come from
	local sides = kind == "choke" and { first, -first } or { -1 } -- the eye is on the left of him, in the knife kill on the right
	for i = #sides, 1, -1 do
		if not free(H, ROOM.eye, sides[i], 0, 0, slope and slope.Z * ROOM.eye[6] + 0.3, D - 0.3) then
			table.remove(sides, i)
		end
	end
	if #sides == 0 then
		return nil
	end
	local plan = { origin = CF(at.X, floor, at.Z), yaw = yaw, turn = turn, slide = slide, side = 1, shift = ZERO, pull = math.clamp((D - 3.02) / 0.82, 0, 1), step = step, slope = slope }
	-- walls near him: arms and legs stop there and slide into the body
	local x0, x1, z0, z1 = wide(lean, -Vector3.xAxis), wide(lean, Vector3.xAxis), wide(lean, -Vector3.zAxis), wide(lean, Vector3.zAxis)
	if x0 + x1 < NARROW then
		return nil
	elseif math.min(x0, x1, z0, z1) < 99 then
		plan.room = { -x0, x1, -z0, z1 }
	end
	for _, s in ipairs(SHIFTS) do
		for _, side in ipairs(sides) do
			if free(H, ROOM[kind], 1, s[1], s[2], kerb, D - 0.1, tilt) then
				plan.side, plan.shift = kind == "choke" and side or 1, V3(s[1], 0, s[2])
				return plan
			end
		end
	end
	if not free(H, ROOM.core, 1, 0, 0, kerb, nil, tilt) then
		return nil
	end
	plan.side = kind == "choke" and sides[1] or 1 -- narrow: his chest and his head have their place, his knees are bent
	local toward = kind == "choke" and plan.side or -1 -- the side his head comes to lie on
	plan.shift = V3(-toward * math.clamp(HEAD - (toward > 0 and x1 or x0), 0, 0.9), 0, 0)
	return plan
end
local function look(m, kind, root, his)
	leaveOut(player.Character)
	table.clear(others)
	for _, o in ipairs(men) do
		local r = o ~= m and o:FindFirstChild("HumanoidRootPart")
		local h = r and o:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 and (r.Position - his.Position).Magnitude < 9 then
			others[#others + 1] = r.Position
		end
	end
	return fits(kind, root, his, 0.6) or fits(kind, root, his, 0.3) or fits(kind, root, his, 0) -- close to a bench there is no room to pull him round: then I come round to him
end

-- ===== is there somebody =====
local since = {} -- model -> { his state, when it began }
local function late(m) -- he knows already, or half
	local s = since[m]
	return s ~= nil and (s[1] == "suspicious" or s[1] == "curious" or HUNTS[s[1]] == true)
end
local function kindNow(c)
	local tool = c:FindFirstChildOfClass("Tool")
	if tool and tool.Name == "Knife" and Rules.KnifeKill ~= "off" then
		return "knife", tool
	end
	return Rules.Choke ~= "off" and "choke" or nil, tool
end
local function near(m, now, c, root, hum) -- everything but the room. Returns how far he is
	local his = m:FindFirstChild("HumanoidRootPart")
	local d = his and his.Position - root.Position or ZERO
	local flat = d * FLAT
	local far = flat.Magnitude
	if far > REACH or far < 0.1 or math.abs(d.Y) > HIGH then
		return nil
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 or not m:FindFirstChild("Torso") or m:GetAttribute("Dead") or m:GetAttribute("Crouch") or m:GetAttribute("NoGrab") or m:GetAttribute("Spare") or Grabbed.who(m) then
		return nil
	end
	local s = since[m]
	if HUNTS[s[1]] and now - s[2] > GRACE then
		return nil
	end
	local eye = workspace.CurrentCamera.CFrame
	local view = eye.LookVector * FLAT
	if his.CFrame.LookVector:Dot(-flat / far) > BEHIND or view.Magnitude < 0.1 or view.Unit:Dot(flat / far) < CONE then
		return nil
	end
	leaveOut(c)
	for _, p in ipairs({ his.Position + UP * 1.1, his.Position }) do
		if workspace:Raycast(eye.Position, p - eye.Position, rays) then
			return nil
		end
	end
	return far
end

-- ===== the prompt =====
local press -- further down
local REAL = debug.info(Use.add, "l") > 12 -- the module Use is there, not only the promise of it
local handle, on -- the prompt that is shown, and for whom
local plain -- the old round button
local function show(q) -- q = { model, kind } or nil
	if not REAL then
		plain(q and q.kind)
		return
	end
	local m, kind = q and q.model, q and q.kind
	if on and (on.model ~= m or on.kind ~= kind) then
		handle:remove()
		handle, on = nil, nil
	end
	if q and not on then
		local mine = { model = m, kind = kind }
		on = mine
		handle = Use.add("take", {
			part = m.Torso, verb = kind == "knife" and "KNIFE" or "GRAB", reach = REACH + 2, cone = 60, rank = 12,
			test = function()
				return on == mine
			end,
			press = function()
				press()
			end,
		})
	end
end
if not REAL then
	local WHITE, DARK = Color3.fromRGB(233, 230, 225), Color3.fromRGB(28, 32, 28)
	local function new(class, parent, props)
		local o = Instance.new(class)
		for k, v in pairs(props) do
			o[k] = v
		end
		o.Parent = parent
		return o
	end
	local touch = UIS.TouchEnabled
	local D = touch and 68 or 58
	local gui = new("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "TakedownPrompt", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 6, Enabled = false })
	local FONT = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
	local button = new("TextButton", gui, {
		Name = "Grab", Text = "", AutoButtonColor = false, Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(D, D), BorderSizePixel = 0,
		Position = touch and UDim2.new(1, -236, 1, -204) or UDim2.new(0.5, 0, 0.72, 0), BackgroundColor3 = DARK, BackgroundTransparency = 0.35,
	})
	new("UICorner", button, { CornerRadius = UDim.new(0.5, 0) })
	new("UIStroke", button, { Color = Color3.new(1, 1, 1), Transparency = 0.1, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local word = new("TextLabel", button, { Name = "Word", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = FONT, TextSize = touch and 15 or 13, TextColor3 = WHITE, Text = "GRAB" })
	local shown = nil
	plain = function(kind)
		if shown ~= kind then
			shown = kind
			gui.Enabled = kind ~= nil
			word.Text = kind == "knife" and "KNIFE" or "GRAB"
		end
	end
	button.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			press()
		end
	end)
	UIS.InputBegan:Connect(function(i, typed)
		if not typed and i.KeyCode == Enum.KeyCode.E then
			press()
		end
	end)
end

local cand, room = nil, { at = -9 } -- the man who could be grabbed now; the last look at the room around him
local told = -9
local function seek(now)
	local c, root, hum = me()
	for _, m in ipairs(men) do
		local s, st = since[m], m:GetAttribute("State")
		if not s then
			since[m] = { st, -99 } -- how long he is like that nobody knows: long
		elseif s[1] ~= st then
			if not (HUNTS[s[1]] and HUNTS[st]) then -- alert becomes combat: he knows since the first of the two
				s[2] = now
			end
			s[1] = st
		end
	end
	local kind = root and hum and hum.Health > 0 and not job and hum.FloorMaterial ~= Enum.Material.Air and Control.free("act") and Control.free("camera") and kindNow(c) or nil
	local best, far
	local sneaks = false -- crouched, a few steps behind somebody: the server hears of it before I am so near that he would feel me
	if kind then
		for _, m in ipairs(men) do
			local his = m:FindFirstChild("HumanoidRootPart")
			local way = his and (his.Position - root.Position) * FLAT or ZERO
			if way.Magnitude > 0.1 and way.Magnitude < 7.5 and player:GetAttribute("Crouch") and his.CFrame.LookVector:Dot(-way.Unit) < BEHIND then
				sneaks = true
			end
			local d = near(m, now, c, root, hum)
			if d and (not far or d < far) then
				best, far = m, d
			end
		end
	end
	if best then
		if room.model ~= best or room.kind ~= kind or now - room.at > 0.2 then -- five times a second is enough
			room = { model = best, kind = kind, at = now, plan = look(best, kind, root, best.HumanoidRootPart) }
		end
		if room.plan then
			cand = { model = best, kind = kind, at = now }
		end
	end
	if cand and now - cand.at > 0.12 then -- it does not flicker
		cand = nil
	end
	show(cand)
	Arms.ready = cand and 1 or 0 -- the hands come up
	Arms.near = best and math.clamp((far - 0.65) / 1.85, 0.45, 1) or 1 -- right behind his back: hands smaller and nearer to the eye, or they would be inside of him
	if (cand or sneaks) and now - told > 0.35 then
		told = now
		remote:FireServer("behind")
	end
end
folder.ChildRemoved:Connect(function(m)
	since[m] = nil
	local i = table.find(men, m)
	if i then
		table.remove(men, i)
	end
end)

-- ===== the picture =====
local lampPart = Instance.new("Part")
lampPart.Name, lampPart.Size, lampPart.Transparency, lampPart.Anchored = "TakedownLight", V3(0.1, 0.1, 0.1), 1, true
lampPart.CanCollide, lampPart.CanQuery, lampPart.CanTouch, lampPart.CastShadow = false, false, false, false
local lamp = Instance.new("PointLight") -- black hair in a black alley: just enough to see where his head is
lamp.Range, lamp.Color, lamp.Shadows, lamp.Brightness, lamp.Parent = 7, Color3.fromRGB(200, 212, 232), false, 0, lampPart
local knife
local function hold(j) -- the space of the moment: he is pulled round to me, and forward when a wall is behind me
	local t = j.run and j.run:clock(j.time) or 0
	local p = j.plan
	j.H = p.origin * CFrame.Angles(0, p.yaw + p.turn * smooth((t - 0.24) / 0.30), 0) * CF(0, 0, -p.slide * smooth((t - 0.25) / 0.35))
	return j.H
end
local function groundOf(j) -- height of the ground over the floor of the hold space. Asked once per half stud, between them it runs smoothly
	local seenAt, o = {}, j.plan.origin.Position
	local rise = j.plan.slope and j.H:VectorToWorldSpace(j.plan.slope) or ZERO
	local function cell(x, z)
		local key = x * 4096 + z
		local y = seenAt[key]
		if not y then
			local plain = (x / 2 - o.X) * rise.X + (z / 2 - o.Z) * rise.Z -- what it would be on even stairs
			local hit = workspace:Raycast(V3(x / 2, o.Y + plain + 2.2, z / 2), V3(0, -3.6, 0), rays)
			y = plain + (hit and math.clamp(hit.Position.Y - o.Y - plain, -1.2, 1.2) or 0)
			seenAt[key] = y
		end
		return y
	end
	return function(x, z)
		local w = j.H * V3(x, 0, z)
		local a, b = w.X * 2, w.Z * 2
		local i, k = math.floor(a), math.floor(b)
		a, b = a - i, b - k
		return (cell(i, k) * (1 - a) + cell(i + 1, k) * a) * (1 - b) + (cell(i, k + 1) * (1 - a) + cell(i + 1, k + 1) * a) * b
	end
end
local function body(j, get) -- his six blocks (world) into his joints
	local T = get.torso
	local inv = T:Inverse()
	j.joints.torso.C0 = j.his.CFrame:Inverse() * T
	for k in pairs(JOINTS) do
		j.joints[k].C0 = inv * get[k]
	end
	j.last = get
end

-- ----- what he holds. Every thing in a hand has a joint `Grip` on that arm -----
local LONG = 2.4 -- studs: longer things hang on a strap, shorter ones fall
local function thingsOf(m) -- { grip, thing (Model or part), long }
	local list = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d.Name == "Grip" and d:IsA("JointInstance") and d.Part0 and d.Part1 and (d.Part0.Name == "Right Arm" or d.Part0.Name == "Left Arm") then
			local thing = d.Part1
			while thing.Parent ~= m and thing.Parent do
				thing = thing.Parent
			end
			local size = thing:IsA("Model") and thing:GetExtentsSize() or thing:IsA("BasePart") and thing.Size or ZERO
			list[#list + 1] = { grip = d, arm = d.Part0, hand = d.Part0.Name == "Right Arm" and "ra" or "la", thing = thing, long = math.max(size.X, size.Y, size.Z) > LONG }
		end
	end
	return list
end
local function hide(thing, on)
	for _, d in ipairs(thing:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = on and 1 or 0
		end
	end
	if thing:IsA("BasePart") then
		thing.LocalTransparencyModifier = on and 1 or 0
	end
end
local function falls(j, q) -- his hand opens: a copy drops, the thing itself is only hidden, so he has it again if he gets loose
	local copy = q.thing:Clone()
	local list = copy:GetDescendants()
	table.insert(list, copy)
	local heavy
	for _, d in ipairs(list) do
		if d:IsA("JointInstance") and not (d.Part0 and d.Part1 and d.Part0:IsDescendantOf(copy) and d.Part1:IsDescendantOf(copy)) or d:IsA("Light") or d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanTouch, d.CanQuery, d.Massless, d.LocalTransparencyModifier = false, false, false, false, 0
			d.CanCollide = d.Transparency < 1 or d == (copy:IsA("Model") and copy.PrimaryPart)
			pcall(function()
				d.CollisionGroup = "GunDebris"
			end)
			heavy = heavy or d
		end
	end
	hide(q.thing, true)
	if not heavy then
		copy:Destroy()
		return
	end
	copy.Name = "Dropped"
	copy.Parent = workspace:FindFirstChild("Loose") or workspace
	q.copy = copy
	heavy = copy:IsA("Model") and copy.PrimaryPart or heavy
	heavy.AssemblyLinearVelocity = j.H:VectorToWorldSpace(V3(q.hand == "ra" and 1.6 or -1.6, 0.5, -1.2)) -- beside him, away from my feet
	heavy.AssemblyAngularVelocity = V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 7
	Debris:AddItem(copy, 12)
end
local function open(j) -- both hands open: rifles on the strap, everything else on the ground
	for _, q in ipairs(j.things) do
		if q.grip.Parent and q.thing.Parent then
			if q.long and not j.sling then
				local gun = j.last[q.hand] * q.grip.C0
				q.grip.Part0 = j.model.Torso
				j.sling = { grip = q.grip, arm = q.arm, hand = q.hand, from = j.last.torso:Inverse() * gun, t = 0 }
				q.grip.C0 = j.sling.from -- in the same picture, or the rifle jumps to the side for one
			else
				falls(j, q)
			end
		end
	end
end
local function again(j, blocks) -- he got loose: he has his things back. blocks = where he is now, nil = the hand just gets it
	for _, q in ipairs(j.things) do
		if q.copy then
			q.copy:Destroy()
			q.copy = nil
			if q.thing.Parent then
				hide(q.thing, false)
			end
		end
	end
	local s = j.sling
	if s and s.grip.Parent and s.arm.Parent then -- at the place where it hangs: who draws him brings it up from there
		local gun = s.grip.C0
		s.grip.Part0 = s.arm
		if blocks then
			s.grip.C0 = blocks[s.hand]:Inverse() * (blocks.torso * gun)
		end
	end
	j.sling = nil
end

local EFFORTS = { { "twist", 0.80, 1 }, { "sag", 1.24, 0.9 }, { "buck", 1.78, 0.6 } }
local function effortsOf(kind, mild, known)
	local p = {}
	if known then
		p[1] = { "late", 0.04, 1, kind == "knife" and -1 or 1 }
	end
	if kind == "knife" then
		return p
	elseif mild then
		p[#p + 1] = { "twist", 0.70, 0.7, 1 }
		return p
	end
	local rare = count > 3 and math.random() < 1 / 6 -- once in a while his hand comes for my face
	for _, e in ipairs(EFFORTS) do
		local name, much = e[1], e[3]
		if rare and name == "sag" then
			name, much = "reach", 0.45
		end
		p[#p + 1] = { name, e[2] + (math.random() * 2 - 1) * 0.04, much, name ~= "buck" and math.random() < 0.5 and -1 or 1 }
	end
	if known then
		p[#p + 1] = { "sag", 2.22, 0.6, 1 }
	end
	return p
end

-- ----- my side: taking everything, giving it back -----
local function leave(j) -- everything of mine back to the player: legs under the eye, view, hands. His body may still be on its way down
	if j.left then
		return
	end
	j.left = true
	for _, c in ipairs(j.wires) do
		c:Disconnect()
	end
	lampPart.Parent = nil
	local c, root, hum = me()
	local blend = 0.15
	local dir = (j.eye or workspace.CurrentCamera.CFrame).LookVector
	if root and root == j.root then
		if j.eye and hum.Health > 0 then
			leaveOut(c)
			local flat = dir * FLAT
			flat = flat.Magnitude > 0.05 and flat.Unit or root.CFrame.LookVector
			local from = j.start.Position
			local to = j.eye.Position + flat * 0.5
			local floor = workspace:Raycast(V3(to.X, j.eye.Position.Y, to.Z), V3(0, -8, 0), rays)
			to = V3(to.X, floor and floor.Position.Y + 3 or from.Y, to.Z)
			if math.abs(to.Y - from.Y) > (j.plan.slope and HIGH or 1.5) then
				to = V3(to.X, from.Y, to.Z)
			end
			local back = (from - to) * FLAT
			for i = 0, math.ceil(back.Magnitude / 0.3) do -- no room there: back toward where I came from until there is
				local p = back.Magnitude > 0.01 and to + back.Unit * math.min(i * 0.3, back.Magnitude) or to
				if #workspace:GetPartBoundsInBox(CF(p) + UP * 0.2, V3(1.6, 4, 1.2), solid) == 0 or i * 0.3 >= back.Magnitude then
					blend = i * 0.3 > 0.5 and 0.35 or blend
					to = p
					break
				end
			end
			root.CFrame = CFrame.lookAt(to, to + flat)
		end
		root.AssemblyLinearVelocity = ZERO
		root.Anchored = false
	end
	if UIS.TouchEnabled or not j.crouched then
		player:SetAttribute("Crouch", false) -- a thumb that still lies on CROUCH says so again at once (HitHUD)
	end
	local flat = dir * FLAT
	flat = flat.Magnitude > 0.05 and flat.Unit or Vector3.zAxis
	if j.token.alive then
		local pitch = math.rad(j.broke and math.deg(math.asin(math.clamp(dir.Y, -1, 1))) or -12)
		j.token:free({ look = flat * math.cos(pitch) + UP * math.sin(pitch), blend = j.broke and 0.25 or blend })
	end
end

-- ----- letting him go -----
local function letGo(j, refused) -- I was shot, or it did not count: my arms fly off, he stumbles away and turns on me
	if j.phase == "off" or j.phase == "wait" then
		if j.phase == "wait" then
			j.broke = true
			leave(j)
			job = nil
		end
		return
	end
	j.phase, j.u, j.broke, j.offEye = "off", 0, true, j.eye
	local T = j.last.torso
	local H = j.H
	local out = H.LookVector
	leaveOut(player.Character)
	local place
	if refused then
		place = j.his.CFrame
	else
		local hit = workspace:Raycast(V3(T.X, H.Y + 2.2, T.Z), out * 3.2, rays)
		local at = V3(T.X, H.Y, T.Z) + out * math.clamp((hit and hit.Distance or 3.2) - 1, 0, 2.2)
		local floor = workspace:Raycast(at + UP * 2.2, V3(0, -4, 0), rays)
		place = CFrame.lookAt(ZERO, out) + V3(at.X, (floor and floor.Position.Y or H.Y) + 3, at.Z)
		remote:FireServer("free", j.model, place)
	end
	j.place, j.from = place, j.last
	Sound.play("cloth_struggle", nil, 0.6)
	if not j.token.alive then
		leave(j)
	end
end
local function lost(j) -- somebody more important took my view (a new character, a menu)
	if j.phase == "wait" then
		j.broke = true
		remote:FireServer("free", j.model)
		leave(j)
		job = nil
	elseif j.phase == "play" and j.t < j.run.K.last then
		letGo(j)
	else
		leave(j) -- he is gone already: his body goes down alone
	end
end

-- ----- the start -----
local function begin(j) -- the hands are free: from here on the table runs
	local m = j.model
	local _, root = me()
	if not root or not m.Parent or not Grabbed.take(m, "takedown") then
		remote:FireServer("free", m)
		leave(j)
		job = nil
		return
	end
	j.plan = look(m, j.kind, root, j.his) or j.plan
	j.time, j.t, j.phase = 0, 0, "play"
	local H = hold(j)
	j.start = root.CFrame
	local eye = workspace.CurrentCamera.CFrame
	j.from0 = H:ToObjectSpace(eye)
	local from = {}
	j.last = {}
	for k, n in pairs(LIMBS) do
		j.last[k] = m[n].CFrame
		from[k] = H:ToObjectSpace(m[n].CFrame)
	end
	local mild = Rules[j.kind == "knife" and "KnifeKill" or "Choke"] == "mild"
	j.mild = mild
	local far = (j.from0.Position - V3(0, 4.5, 2.05)).Magnitude
	j.run = Take.new({
		kind = j.kind, style = mild and 1 or 2, side = j.plan.side, idle = j.gun and "down" or Arms.rest, rush = math.clamp(far / 8 + 0.16, 0.22, 0.44),
		step = j.plan.step, slope = j.plan.slope, pull = j.plan.pull, shift = j.plan.shift, room = j.plan.room, ground = groundOf(j), from = from, seed = math.random(1, 1e4),
		calm = 0.4 + 0.6 * Control.shake, plan = effortsOf(j.kind, mild, j.known), struggle = j.kind == "choke" and (mild and 0.62 or j.known and 1.75) or nil,
	})
	-- what happens when (seconds of the table)
	local run, list = j.run, {}
	local function at(t, fn)
		list[#list + 1] = { run:lasts(t), fn }
	end
	local function sound(t, name, mine, loud)
		list[#list + 1] = { Sound.before(name, run:lasts(t)), function()
			Sound.play(name, not mine and j.his or nil, loud)
		end }
	end
	local function scuff(t)
		at(t, function()
			Sound.scuff(j.his)
		end)
	end
	at(0.30, function()
		open(j)
	end)
	if j.kind == "choke" then
		sound(0.25, "cloth_grab", true, 0.75)
		sound(0.45, "leather_creak", false, 0.2)
		if j.plan.pull < 1 then
			sound(0.50, "fight_block", true, 0.8)
		end
		for _, t in ipairs({ 0.56, 0.68, 0.96, 1.20 }) do
			scuff(t)
		end
		sound(0.61, "cloth_grab", false, 0.35)
		sound(0.72, "cloth_struggle", false, 0.3)
		sound(1.50, "leather_creak", false, 0.2)
		for _, e in ipairs(run.plan) do -- the efforts run on real seconds
			if e[1] ~= "late" then
				local t = e[2] + run.rush - run.K.rush
				list[#list + 1] = { t + 0.05, function()
					Sound.play("cloth_struggle", nil, 0.25 + 0.2 * e[3])
				end }
			end
		end
		sound(2.74, "fight_fall", false, 0.35)
		sound(3.20, "fight_fall", false, 0.5)
		scuff(3.22)
		at(3.34, function()
			j.ends = true
		end)
	else
		sound(0.23, "cloth_grab", true, 0.75)
		sound(0.30, "knife_out", true, 0.25)
		scuff(0.50)
		scuff(0.60)
		sound(0.575, "knife_pull", true, 0.45)
		sound(1.18, "fight_fall", false, 0.35)
		sound(1.62, "fight_fall", false, 0.5)
		scuff(1.64)
		at(1.75, function()
			j.ends = true
		end)
	end
	table.sort(list, function(a, b)
		return a[1] < b[1]
	end)
	j.list, j.next = list, 1
	lampPart.Parent = workspace.CurrentCamera
end
local function advance(j, dt) -- one frame of the table. An hour in another app is one frame
	j.time += math.min(dt, 0.1)
	local H = hold(j)
	j.r = j.run:at(j.time, j.from0)
	j.t = j.run:clock(j.time)
	j.eye = H * j.r.eye
end
local function fail(j, err) -- a mistake in the middle of it: everything goes back to the player and to him at once, nobody stays stuck
	warn("Takedown", err)
	pcall(leave, j)
	if j.root.Parent then
		j.root.Anchored = false
	end
	pcall(again, j)
	if j.token.alive then
		j.token:free()
	end
	job = nil
	remote:FireServer("free", j.model)
	Grabbed.give(j.model, "takedown")
end
local function view(dt)
	local j = job
	if not j then
		return nil
	elseif j.phase == "wait" then -- the gun goes down
		j.wait -= dt
		if j.wait > 0 then
			return j.first * CFrame.Angles(math.rad(-2 * smooth(1 - j.wait / GUN_AWAY)), 0, 0), 70
		end
		begin(j)
		if job ~= j then
			return nil
		end
	end
	if j.phase == "play" then
		advance(j, dt)
		return j.eye, 70
	end
	local u = math.clamp(j.u / 0.15, 0, 1)
	return j.offEye * CF(0, 0, 0.25 * smooth(u)) * CFrame.Angles(math.rad(3 * math.sin(math.pi * u)), 0, 0), 70 -- thrown back a little
end
local function cam(dt) -- Control asks for my view while it is mine
	local j = job
	local ok, cf, fov = xpcall(view, debug.traceback, dt)
	if not ok then
		fail(j, cf)
		return nil
	end
	return cf, fov
end
press = function()
	local c, root, hum = me()
	local now = os.clock()
	local q = cand
	if job or not q or now - q.at > 0.12 or not root or hum.Health <= 0 or not q.model.Parent then
		return
	end
	local kind, tool = kindNow(c)
	if kind ~= q.kind then
		return
	end
	local m = q.model
	local torso, his = m:FindFirstChild("Torso"), m:FindFirstChild("HumanoidRootPart")
	local joints = { torso = his and his:FindFirstChild("RootJoint") }
	for k, n in pairs(JOINTS) do
		joints[k] = torso and torso:FindFirstChild(n)
		if not joints[k] then
			return
		end
	end
	if not joints.torso then
		return
	end
	local j = { model = m, kind = kind, his = his, root = root, joints = joints, things = thingsOf(m), plan = room.plan, phase = "wait", wires = {}, wait = 0, t = 0,
		first = workspace.CurrentCamera.CFrame, start = root.CFrame, known = late(m), close = Arms.near, crouched = player:GetAttribute("Crouch") == true, gun = tool ~= nil and kind ~= "knife" }
	j.token = Control.take("takedown", THINGS, { tag = kind, cam = cam, keep = kind == "knife", noStick = true, longest = 9, lost = function()
		if job == j then
			lost(j)
		end
	end })
	if not j.token then
		return
	end
	job = j
	count += 1
	if j.gun then
		j.wait = GUN_AWAY
	end
	show(nil)
	cand, Arms.ready, Arms.near = nil, 0, 1
	root.AssemblyLinearVelocity = ZERO
	root.Anchored = true
	remote:FireServer("start", m, kind)
	player:SetAttribute("Sprint", false)
	local health = hum.Health
	table.insert(j.wires, hum.HealthChanged:Connect(function(h) -- shot: it breaks off, until he is gone. The knife is too quick for that
		local less = h < health
		health = h
		if job ~= j or not less then
			return
		elseif h <= 0 then
			lost(j)
		elseif j.kind == "choke" and (j.phase == "wait" or j.phase == "play" and j.t < j.run.K.last) then
			if j.phase == "wait" then
				remote:FireServer("free", m)
			end
			letGo(j)
		end
	end))
end
remote.OnClientEvent:Connect(function(what, m)
	if what == "no" and job and job.model == m then
		letGo(job, true)
	end
end)
-- ===== every frame =====
local opts = {}
local function drawMine(j) -- my arms and the knife, after the view is set
	if j.left or not j.token:has("arms") then
		return
	end
	local r, H, eye = j.r, j.H, j.eye
	local s = r.size.X / Arms.SIZE.X
	local k = (s - 1) / 0.8 -- 0 = my own hands, 1 = big and on him
	local rest = j.run.idle
	local close = 1 - (1 - (j.close or 1)) * (1 - smooth(j.time / 0.08)) -- right behind him the hands were drawn smaller
	local function arm(cf, h)
		cf = H * cf * CFrame.Angles(0, math.rad((rest[h][3] or 0) * (1 - k)), 0)
		return cf.Rotation + eye.Position:Lerp(cf.Position, close)
	end
	opts.scale = s * close
	opts.extra = r.fore and H * r.fore or nil
	opts.extraLength = r.fore and r.foreSize.Y or nil
	Arms.pose("takedown", arm(r.myR, "R"), arm(r.myL, "L"), opts)
	if r.knife then
		knife = knife or KnifeModel.new()
		local cf = H * r.knife
		knife:show(cf.Rotation + eye.Position:Lerp(cf.Position, close), r.knifeScale * close, workspace.CurrentCamera)
	end
	lamp.Brightness = 0.15 * k
	lampPart.CFrame = CF(j.last.torso * V3(1.2 * (j.kind == "choke" and j.plan.side or 1), 1.4, 0.5))
	j.arms = { arm(r.myR, "R"), arm(r.myL, "L"), s }
end
local function swing(j, dt) -- the rifle on its strap
	local s = j.sling
	if s then
		s.t += dt
		local u = smooth(s.t / 0.28)
		s.grip.C0 = s.from:Lerp(SLING * s.grip.C1, u) * CFrame.Angles(0, 0, 0.22 * math.exp(-3 * s.t) * math.sin(s.t * 10) * u)
	end
end
local function stepPlay(j, dt)
	if j.left then -- my view is mine again: he goes down alone
		advance(j, dt)
	end
	local H, r = j.H, j.r
	local now = {}
	for k in pairs(LIMBS) do
		now[k] = H * r[k]
	end
	body(j, now)
	swing(j, dt)
	drawMine(j)
	while j.list[j.next] and j.time >= j.list[j.next][1] do
		j.list[j.next][2]()
		j.next += 1
		if job ~= j then
			return
		end
	end
	if j.ends then
		j.ends = nil
		remote:FireServer("end", j.model, j.kind, V3(now.torso.X, now.torso.Y - 0.5, now.torso.Z))
	end
	if j.time > j.run:lasts(j.run.K.free) - 0.4 and not j.left then -- my last pose is the crouch: from there he gets up by himself
		player:SetAttribute("Crouch", true)
	end
	if j.time >= j.run:lasts(j.run.K.free) then
		leave(j)
		local last = j.run:at(j.run:lasts(j.run.K.length), j.from0) -- exactly at rest
		for k in pairs(LIMBS) do
			now[k] = H * last[k]
		end
		body(j, now)
		job = nil
		Grabbed.give(j.model, "takedown", j.kind, { mild = j.mild })
	end
end
local function stepOff(j, dt)
	j.u += dt
	local u = j.u
	-- my arms fly off
	if not j.left and j.token:has("arms") and j.arms then
		local k = smooth(u / 0.15)
		local rest, eye = j.run.idle, cam(0)
		local s = j.arms[3] + (1 - j.arms[3]) * k
		local function home(h, from)
			local q = rest[h]
			return from:Lerp(eye * Arms.block(q[1], q[2], 1, q[3]), k)
		end
		opts.scale, opts.extra, opts.extraLength = s, nil, nil
		Arms.pose("takedown", home("R", j.arms[1]), home("L", j.arms[2]), opts)
		lamp.Brightness *= 0.8
	end
	if u >= 0.15 then
		leave(j)
	end
	-- he: from how I had him into standing, two steps away from me
	local k = smooth(u / 0.35)
	local T = j.from.torso:Lerp(j.place * CFrame.Angles(math.rad(-14 * math.sin(math.pi * math.min(1, u / 0.35))), 0, 0), k)
	local inv = j.from.torso:Inverse()
	local now = { torso = T }
	for n in pairs(JOINTS) do
		now[n] = T * (inv * j.from[n]):Lerp(STAND[n], k)
	end
	body(j, now)
	swing(j, dt)
	if u > 0.35 and ((j.his.Position - j.place.Position).Magnitude < 0.6 or u > 1.2) then -- the server has put him there
		job = nil
		again(j, now)
		Grabbed.give(j.model, "takedown")
	end
end
RunService:BindToRenderStep("TakedownView", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local j = job
	if not j then
		if knife then -- one frame later than the arms: by now my own one is in the picture again
			knife:hide()
		end
		seek(os.clock())
		return
	elseif not j.model.Parent or not j.his.Parent then -- he was taken out of the world
		leave(j)
		job = nil
	elseif j.phase == "off" or j.phase == "play" and j.r then
		local ok, err = xpcall(j.phase == "off" and stepOff or stepPlay, debug.traceback, j, math.min(dt, 0.1))
		if not ok then
			fail(j, err)
		end
	end
end)
