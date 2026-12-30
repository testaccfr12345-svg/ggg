-- THE HIT: draws everybody who is not an armed man in his own states (StarterPlayerScripts): the people of the street, of the story, of the square, the actors of a scene.
-- How they move is worked out in PeopleLife, their faces in Face. The server (or Stage) only says what they do, with attributes on the model (bible 5):
--   Pose Act ActAt ActLen Gait Mood Hold LookAt ("you", WHO, name of a mark, Vector3) Seat (mark: middle of the seat, on the floor) Talk Aim AimAt Crouch · Car + Seat = sits in that seat of a car · BarkGroup BarkAt
-- Who is drawn: every model with the tag Person and everybody in workspace.Enemies, Crowd, StageCast. Not: Film = true (somebody else moves him, only his face lives), whom Grabbed gives to a duel or a takedown,
-- a man with a gun while SoldierMoves.mine says he is SoldierAnim's. Whoever had him before: I go on from where his blocks are.
-- What he holds is a Model in him with a joint `Grip` on one of his arms (RS.Things, RS.MenGuns, or plain blocks as long as there is none). A part with attachments HandR, HandL near him tells his hands exactly where to go.
-- Seats, tables, doors and walls are felt with rays, nobody has to say how high they are.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Tags = game:GetService("CollectionService")

local Life = require(RS:WaitForChild("PeopleLife"))
local Face = require(RS:WaitForChild("Face"))
local Fall = require(RS:WaitForChild("SoldierFall"))
local Moves = require(RS:WaitForChild("SoldierMoves"))
local Grabbed = require(RS:WaitForChild("Grabbed"))
local GunHit = require(RS:WaitForChild("GunHit"))
local Clock = require(RS:WaitForChild("Clock"))
local Places = require(RS:WaitForChild("Places"))
local Voice = require(RS:WaitForChild("Voice"))
local VoiceData = require(RS:WaitForChild("VoiceData"))
local Steps = require(RS:WaitForChild("Steps"))
local Drive = require(RS:WaitForChild("Drive"))
local Mix = require(RS:WaitForChild("Mix"))

local CF, V3, ZERO = CFrame.new, Vector3.new, Vector3.zero
local FLAT = V3(1, 0, 1)
local LIMBS = { torso = "Torso", head = "Head", ra = "Right Arm", la = "Left Arm", rl = "Right Leg", ll = "Left Leg" }
local SHORT = {}
for k, n in pairs(LIMBS) do
	SHORT[n] = k
end
local JOINTS = { root = "RootJoint", neck = "Neck", rs = "Right Shoulder", ls = "Left Shoulder", rh = "Right Hip", lh = "Left Hip" }
local BLEND = 0.28 -- seconds from where somebody else left him into his own life

local people, dead = {}, {} -- model -> row
local me = Players.LocalPlayer

-- ===== rays: what he stands on, sits on, leans on =====
local rays = RaycastParams.new()
rays.FilterType, rays.IgnoreWater = Enum.RaycastFilterType.Exclude, true
local raysAt = -9
local function fresh() -- who must not be hit: people, the player, what lies around
	local now = os.clock()
	if now - raysAt > 1 then
		raysAt = now
		local list = { workspace.CurrentCamera }
		for _, n in ipairs({ "Enemies", "Crowd", "StageCast", "Loose" }) do
			table.insert(list, workspace:FindFirstChild(n))
		end
		table.insert(list, me.Character)
		rays.FilterDescendantsInstances = list
	end
end
local function ray(from, way)
	fresh()
	return workspace:Raycast(from, way, rays)
end
local function ground(x, z, y) -- q.ground: height of the floor there
	local hit = ray(V3(x, y + 1.3, z), V3(0, -3.4, 0))
	if hit and hit.Position.Y > y + 1.05 then -- a crate or a wall beside him, no step: his foot does not climb on it
		return nil
	end
	return hit and hit.Position.Y
end

-- ===== things in his hands =====
local NAMES = { -- where they may lie in RS.Things
	phone = { "Phone", "It_Phone" }, handset = { "Handset" }, light = { "Torch", "It_Torch" }, box = { "Box", "CardboardBox" }, bag = { "MoneyBag", "Bag" }, knife = { "Knife" }, laptop = { "Laptop", "It_Laptop" },
	book = { "Notebook", "It_Notebook" }, paper = { "Paper", "It_Letter" }, cup = { "Mug", "It_Mug" }, key = { "Keys", "It_Keys" }, radio = { "Radio" }, coin = { "Coin" }, photo = { "Photo" }, broom = { "Broom" }, umbrella = { "Umbrella" }, sack = { "Sack", "SaltSackA" }, shovel = { "Shovel" },
}
local DARK, STEEL, WOOD, CARD, CLOTH, WHITE = Color3.fromRGB(26, 27, 30), Color3.fromRGB(128, 130, 134), Color3.fromRGB(104, 74, 48), Color3.fromRGB(150, 116, 78), Color3.fromRGB(44, 50, 42), Color3.fromRGB(214, 208, 196)
local M = Enum.Material
local BLOCKS = { -- plain stand-ins: size, place, colour, material, shape
	phone = { { V3(0.36, 0.055, 0.74), ZERO, DARK, M.SmoothPlastic }, { V3(0.32, 0.01, 0.64), V3(0, 0.03, 0), Color3.fromRGB(150, 190, 220), M.Neon, "Glass" } },
	handset = { { V3(0.17, 0.10, 0.80), V3(0, -0.02, 0), DARK, M.SmoothPlastic }, { V3(0.19, 0.14, 0.20), V3(0, 0.05, -0.30), DARK, M.SmoothPlastic }, { V3(0.19, 0.14, 0.20), V3(0, 0.05, 0.30), DARK, M.SmoothPlastic } },
	light = { { V3(0.20, 0.20, 0.56), ZERO, DARK, M.Metal }, { V3(0.24, 0.24, 0.12), V3(0, 0, 0.30), DARK, M.Metal }, { V3(0.19, 0.19, 0.02), V3(0, 0, 0.365), Color3.fromRGB(255, 246, 224), M.Neon, "Lens" } },
	box = { { V3(1.62, 1.25, 1.35), ZERO, CARD, M.Cardboard } },
	bag = { { V3(0.80, 0.82, 1.70), V3(0, -0.80, 0), CLOTH, M.Fabric }, { V3(0.08, 0.42, 0.08), V3(0, -0.20, -0.30), CLOTH, M.Fabric }, { V3(0.08, 0.42, 0.08), V3(0, -0.20, 0.30), CLOTH, M.Fabric }, { V3(0.08, 0.08, 0.66), V3(0, -0.02, 0), CLOTH, M.Fabric } },
	knife = { { V3(0.024, 0.60, 0.13), V3(0, 0.60, 0), STEEL, M.Metal }, { V3(0.09, 0.48, 0.14), V3(0, 0.05, 0), WOOD, M.Wood } },
	laptop = { { V3(1.24, 0.08, 0.86), ZERO, DARK, M.SmoothPlastic } },
	book = { { V3(0.62, 0.10, 0.84), ZERO, Color3.fromRGB(58, 44, 36), M.SmoothPlastic }, { V3(0.58, 0.06, 0.80), V3(0.02, 0.03, 0), WHITE, M.SmoothPlastic } },
	paper = { { V3(0.62, 0.012, 0.86), ZERO, WHITE, M.SmoothPlastic } },
	photo = { { V3(0.62, 0.012, 0.48), ZERO, WHITE, M.SmoothPlastic }, { V3(0.54, 0.004, 0.40), V3(0, 0.008, 0), Color3.fromRGB(112, 98, 84), M.SmoothPlastic } },
	hat = { { V3(0.86, 0.36, 0.86), ZERO, DARK, M.Fabric } },
	cup = { { V3(0.30, 0.26, 0.26), ZERO, WHITE, M.SmoothPlastic, nil, true } },
	key = { { V3(0.05, 0.03, 0.26), ZERO, STEEL, M.Metal }, { V3(0.16, 0.03, 0.14), V3(0, 0, 0.16), STEEL, M.Metal } },
	radio = { { V3(0.26, 0.62, 0.16), ZERO, DARK, M.SmoothPlastic }, { V3(0.05, 0.40, 0.05), V3(0.08, 0.48, 0), DARK, M.SmoothPlastic } },
	coin = { { V3(0.03, 0.14, 0.14), ZERO, STEEL, M.Metal, nil, true } },
	shell = { { V3(0.42, 0.16, 0.16), ZERO, Color3.fromRGB(226, 176, 62), M.Metal, nil, true }, { V3(0.04, 0.19, 0.19), V3(-0.2, 0, 0), Color3.fromRGB(200, 150, 48), M.Metal, nil, true } },
	broom = { { V3(0.10, 4.30, 0.10), V3(0, -0.50, 0), WOOD, M.Wood }, { V3(1.20, 0.34, 0.24), V3(0, -2.80, 0), DARK, M.Fabric } },
	sack = { { V3(0.95, 0.62, 1.90), ZERO, Color3.fromRGB(188, 180, 160), M.Fabric } },
	shovel = { { V3(0.10, 3.60, 0.10), V3(0, -0.20, 0), WOOD, M.Wood }, { V3(0.80, 1.00, 0.10), V3(0, -2.40, 0), STEEL, M.Metal } },
	umbrella = { { V3(0.07, 4.10, 0.07), V3(0, 1.60, 0), DARK, M.Metal }, { V3(3.4, 0.10, 3.4), V3(0, 3.50, 0), DARK, M.Fabric }, { V3(2.0, 0.24, 2.0), V3(0, 3.64, 0), DARK, M.Fabric } },
}
local LONG = { rifle = true, shotgun = true, uzi = true } -- both hands at it
local GUNS = { pistol = "USP", lightpistol = "USP", rifle = "AKM", shotgun = "R870", uzi = "UZI" }
local OWN = { VARGO = { pistol = "DEAGLE_GOLD" }, ROSA = { pistol = "DEAGLE_GOLD" }, BODYGUARD = { pistol = "DEAGLE" } } -- whose pistol is another one
local KIND = { AKM = "rifle", R870 = "shotgun", UZI = "uzi", USP = "pistol", DEAGLE = "pistol", DEAGLE_GOLD = "pistol" } -- attribute Gun -> how he holds it

local function quiet(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
end
local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1, w.Parent = a, b, b
end
local function clean(x)
	for _, d in ipairs(x:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
end
local function whole(g, body) -- one thing that hangs on `body`
	for _, p in ipairs(g:GetDescendants()) do
		if p:IsA("BasePart") then
			quiet(p)
			if p ~= body then
				weld(body, p)
			end
		end
	end
end
local function gunModel(name) -- like SoldierAI gives them out: the light one for men, or the old one. Second: its grip seen from the part that carries it
	local G = Moves.GUNS[name]
	local box, old = RS:FindFirstChild("MenGuns"), RS:FindFirstChild("Guns")
	local light = box and box:FindFirstChild(name)
	local from = light or old and old:FindFirstChild(G.old)
	if not from then
		return nil
	end
	local g = from:Clone()
	clean(g)
	local body = g.PrimaryPart
	if not body then
		body = Instance.new("Part")
		body.Size, body.Transparency, body.CFrame, body.Parent = V3(0.1, 0.1, 0.1), 1, g:GetPivot(), g
		g.PrimaryPart = body
	end
	g:ScaleTo(G.scale * g:GetScale())
	whole(g, body)
	return g, CF(light and ZERO or G.at * G.scale)
end
local function thingModel(name, r) -- its own middle is its place
	local box = RS:FindFirstChild("Things")
	local own = name == "hat" and r.m:FindFirstChild("Hat") -- the one on his head: it is in his hand now
	local from = own and own:IsA("BasePart") and own or nil
	r.ownHat = from
	for _, n in ipairs(NAMES[name] or {}) do
		from = from or box and box:FindFirstChild(n)
	end
	local g = Instance.new("Model")
	local body = Instance.new("Part")
	body.Name, body.Size, body.Transparency, body.CFrame, body.Parent = "Middle", V3(0.05, 0.05, 0.05), 1, CF(), g
	quiet(body)
	g.PrimaryPart = body
	if from then
		local x = from:Clone()
		clean(x)
		if x:IsA("BasePart") then
			x.LocalTransparencyModifier = 0
			x.CFrame = CF()
			x:PivotTo(CF())
		else
			x:PivotTo(CF())
		end
		x.Parent = g
	else
		for _, b in ipairs(BLOCKS[name] or BLOCKS.phone) do
			local p = Instance.new("Part")
			p.Size, p.CFrame, p.Color, p.Material, p.Name = b[1], CF(b[2]), b[3], b[4], b[5] or "Block"
			if b[6] then
				p.Shape = Enum.PartType.Cylinder
				p.CFrame *= CFrame.Angles(0, 0, math.rad(90))
			end
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.CastShadow = b[1].Magnitude > 0.5
			p.Parent = g
		end
	end
	whole(g, body)
	return g, CF()
end
local Graphics -- the light belongs to it, a torch is its guest
task.spawn(function()
	local g = RS:WaitForChild("Graphics", 10)
	local ok, mod = pcall(function()
		return g and require(g)
	end)
	Graphics = ok and mod or nil
end)
local function torch(r, at) -- the light of a torch in the hand
	local a = Instance.new("Attachment")
	a.CFrame, a.Parent = at, r.held.PrimaryPart
	local l = Instance.new("SpotLight")
	l.Face, l.Range, l.Angle, l.Brightness, l.Color, l.Shadows = Enum.NormalId.Front, 44, 48, 6, Color3.fromRGB(255, 244, 222), false
	l:SetAttribute("B0", 6)
	l.Enabled = false
	l.Parent = a
	r.torch, r.torchId = l, "torch" .. tostring(math.random(1, 1e9))
	if Graphics and Graphics.guest then
		Graphics.guest(r.torchId, { l }, { shadow = false })
	else
		l.Enabled = true
	end
end
local function visible(r, on)
	if r.seen ~= on then
		r.seen = on
		for _, p in ipairs(r.held:GetDescendants()) do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = on and 0 or 1
			end
		end
		if r.ownHat then
			r.ownHat.LocalTransparencyModifier = (on or r.bare) and 1 or 0
		end
		if r.torch and not (Graphics and Graphics.guest) then
			r.torch.Enabled = on
		end
	end
end
local function drop(r) -- his hands are empty again
	if r.torch and Graphics and Graphics.guest then
		Graphics.guest(r.torchId, nil)
	end
	if r.held and r.held ~= r.ownGun then
		r.held:Destroy()
	end
	if r.newMag then
		r.newMag:Destroy()
	end
	if r.ownHat then -- on his head again, or it lies somewhere (Hold = "none" after hat_off)
		r.ownHat.LocalTransparencyModifier = r.bare and 1 or 0
	end
	r.held, r.grip, r.heldName, r.torch, r.seen, r.newMag, r.ownHat = nil, nil, nil, nil, nil, nil, nil
end
local function give(r, name, arm) -- a new thing on this arm
	drop(r)
	r.heldName = name
	local gun = GUNS[name]
	local own = gun and Moves.gunOf(r.m)
	if own then -- a man with a gun of his own (SoldierAI): it is in his hand already
		local body = own.PrimaryPart
		r.held, r.ownGun, r.grip = own, own, body and body:FindFirstChild("Grip")
		r.G = Moves.GUNS[r.a.Gun]
		return
	end
	local g, c1
	if gun then
		local kind = r.a.Gun or OWN[r.who] and OWN[r.who][name] or gun
		g, c1 = gunModel(kind)
		r.G = Moves.GUNS[kind]
		if not g then -- better nothing than something else
			return
		end
	else
		g, c1 = thingModel(name, r)
	end
	g.Name = "Held"
	local body, block = g.PrimaryPart, arm == "l" and r.m["Left Arm"] or r.m["Right Arm"]
	local grip = Instance.new("Motor6D")
	grip.Name, grip.Part0, grip.Part1, grip.C1, grip.Parent = "Grip", block, body, c1, body
	g.Parent = r.m
	r.held, r.grip, r.c1 = g, grip, c1
	if name == "light" then
		torch(r, CF(0, 0, 0.36) * CFrame.Angles(0, math.pi, 0))
	elseif name == "lightpistol" then
		torch(r, c1 * CF(-0.30, 0.10, -0.60))
	end
end

-- a man with a gun who takes a phone, a torch or somebody's hand: rifle and shotgun hang on his back meanwhile, the Uzi at his side, the pistol is in the belt (not seen). Seen from the chest
local function lying(at, look, up)
	local right = look:Cross(up).Unit
	return CFrame.fromMatrix(at, right, right:Cross(look).Unit, -look.Unit)
end
local SLING = {
	rifle = lying(V3(-0.30, 0.42, 0.74), V3(0.52, -0.85, 0.04), V3(0.85, 0.52, 0)), shotgun = lying(V3(-0.30, 0.42, 0.74), V3(0.52, -0.85, 0.04), V3(0.85, 0.52, 0)),
	uzi = lying(V3(1.02, -0.42, -0.62), V3(0.05, -0.99, -0.10), V3(0, -0.10, 0.99)),
}
local function sling(r, J, dt) -- his own gun, while something else is in his right hand. Back in the hand it comes on the short way
	local own = r.a.Gun and Moves.gunOf(r.m)
	local body = own and own.PrimaryPart
	local grip = body and body:FindFirstChild("Grip")
	if not grip then
		return
	end
	local kind = KIND[r.a.Gun]
	local away = J.thing ~= nil and r.held ~= own and SLING[kind]
	if away then
		away = J.rs:Inverse() * away
		if not r.slung then
			r.slung, r.slingT = true, 0
		end
	elseif r.slung then
		r.slung, r.slingT = nil, 0
	end
	local goal = away or r.held == own and J.grip
	if not goal then
		return
	end
	if r.slingT then
		r.slingT += dt
		local k = r.slingT / 0.45
		if k >= 1 then
			r.slingT = nil
		else
			goal = grip.C0:Lerp(goal, 1 - math.exp(-9 * dt * (1 + 2 * k)))
		end
	end
	grip.C0 = goal
end

local Fit = require(RS:WaitForChild("BodyFit"))
local WEIGHT = { "neck", "rs", "ls" }
-- ===== a scene that was acted by a real person: attributes Clip = name of the recording in CutData2, ClipAt = when it began, ClipSpace = where he stands =====
local recordings
local function recorded(r, a, dt)
	if not recordings then
		local ok, D = pcall(function()
			return require(RS.CutData2)
		end)
		recordings = {}
		if ok then
			local E = game:GetService("EncodingService")
			recordings = require(RS.CutCore).actors(D.tracks, E:DecompressBuffer(E:Base64Decode(buffer.fromstring(D.data)), Enum.CompressionAlgorithm.Zstd))
		end
	end
	local track = a.Clip and recordings[a.Clip] and recordings[a.Clip].actor
	local c = r.clip
	if not c then
		if not track then
			return
		end
		c = { w = a.ClipCut and 1 or 0, pose = table.create(6) }
		r.clip = c
	end
	c.w = math.clamp(c.w + (track and dt or -dt) / 0.35, 0, 1)
	if track then
		c.track, c.space, c.at = track, a.ClipSpace, a.ClipAt or 0
	end
	if c.w <= 0 or not c.space then
		r.clip = nil
		return
	end
	local t = math.clamp(Clock.now() - c.at, c.track.first / 30, (c.track.first + #c.track.frames - 1.01) / 30)
	if not require(RS.CutCore).pose(c.track, t, c.pose) then
		return
	end
	local k = c.w * c.w * (3 - 2 * c.w)
	local p, j = c.pose, r.j
	local inv = p[1]:Inverse()
	j.root.C0 = j.root.C0:Lerp(r.hrp.CFrame:Inverse() * c.space * p[1], k)
	for i, n in { "neck", "rs", "ls", "rh", "lh" } do
		j[n].C0 = j[n].C0:Lerp(inv * p[i + 1], k)
	end
end

-- ===== one more person =====
local function thicker(m, torso) -- jacket and legs are equally thick blocks: a bent leg came out at his belly (see SoldierAnim, one of us does it, once)
	if m:GetAttribute("Jacket") then
		return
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
	local t, hrp, head = m:FindFirstChild("Torso"), m:FindFirstChild("HumanoidRootPart"), m:FindFirstChild("Head")
	if not (t and hrp and head) then
		return nil
	end
	local j = {}
	for k, n in pairs(JOINTS) do
		j[k] = (k == "root" and hrp or t):FindFirstChild(n)
		if not j[k] then
			return nil
		end
	end
	for _, n in pairs(LIMBS) do
		if not m:FindFirstChild(n) then
			return nil
		end
	end
	thicker(m, t)
	local a = m:GetAttributes()
	return {
		m = m, hrp = hrp, torso = t, head = head, hum = m:FindFirstChildOfClass("Humanoid"), j = j, a = a, who = a.Who or m.Name, life = Life.new(m), scale = m:GetScale(),
		q = { ground = ground }, talk = {}, acc = 0, slot = math.random(0, 11), new = true, contacts = 0, measureAt = 0,
	}
end
local function gone(m)
	local r = people[m] or dead[m]
	if r then
		if r.torch and Graphics and Graphics.guest then
			Graphics.guest(r.torchId, nil)
		end
		if r.newMag then
			r.newMag:Destroy()
		end
		if r.link then
			r.link:Disconnect()
		end
		Face.gone(m)
	end
	people[m], dead[m] = nil, nil
end
local waiting = setmetatable({}, { __mode = "k" })
local function track(m)
	if people[m] or dead[m] or waiting[m] or not m:IsA("Model") or not m:IsDescendantOf(workspace) then
		return
	end
	waiting[m] = true
	task.spawn(function()
		for _ = 1, 80 do -- his parts come one after the other
			local r = find(m)
			if r then
				people[m] = r
				r.link = m.AttributeChanged:Connect(function(name)
					local v = m:GetAttribute(name)
					r.a[name] = v
					if name == "Pose" then -- was it said after the act?
						r.newer = true
					elseif name == "Act" or name == "ActAt" then
						r.newer = false
					end
					if name == "BarkAt" and v and r.a.BarkGroup and not r.a.Gun then
						Voice.bark(m, r.a.BarkGroup)
					elseif name == "Who" then
						r.who = v
					end
				end)
				if not r.a.Film then
					Face.auto(m, true)
				end
				break
			end
			task.wait(0.1)
			if not m.Parent then
				break
			end
		end
		waiting[m] = nil
	end)
end
local function watch(folder)
	for _, m in ipairs(folder:GetChildren()) do
		track(m)
	end
	folder.ChildAdded:Connect(track)
	folder.ChildRemoved:Connect(function(m)
		task.defer(function()
			if not m:IsDescendantOf(workspace) then
				gone(m)
			end
		end)
	end)
end
local FOLDERS = { Enemies = true, Crowd = true, StageCast = true }
for _, f in ipairs(workspace:GetChildren()) do
	if FOLDERS[f.Name] then
		watch(f)
	end
end
workspace.ChildAdded:Connect(function(f)
	if FOLDERS[f.Name] and f:IsA("Folder") then
		watch(f)
	end
end)
for _, m in ipairs(Tags:GetTagged("Person")) do
	track(m)
end
Tags:GetInstanceAddedSignal("Person"):Connect(track)
Tags:GetInstanceRemovedSignal("Person"):Connect(function(m)
	if not m:IsDescendantOf(workspace) then
		gone(m)
	end
end)

-- ===== where he looks =====
local function headOf(m)
	local h = m and m:FindFirstChild("Head")
	return h and h.Position
end
local eyes = nil -- where the player's eyes are, once a frame
local function person(who, near) -- in a scene the copies stand in for the real ones
	local cast = near.Parent
	return cast and cast.Name == "StageCast" and cast:FindFirstChild(who) or Places.man(who)
end
local function lookAt(r, now)
	local at = r.a.LookAt
	if at == nil or at == "" then
		return nil
	elseif typeof(at) == "Vector3" then
		return at
	elseif at == "you" then
		return eyes
	elseif type(at) ~= "string" then
		return nil
	end
	if r.lookName ~= at or now > r.lookNew then -- who or what is that? Asked twice a second
		r.lookName, r.lookNew = at, now + 0.5
		local m = person(at, r.m)
		r.lookMan = m and m ~= r.m and m:FindFirstChild("Head") or nil
		if not r.lookMan then
			local cf = Places.mark(at)
			if cf then
				r.lookSpot = cf.Position + V3(0, 4, 0)
			else
				local x = Places.thing(at)
				r.lookSpot = x and x:IsA("PVInstance") and x:GetPivot().Position or nil
			end
		end
	end
	return r.lookMan and r.lookMan.Parent and r.lookMan.Position or r.lookSpot
end

-- ===== talking: the loud words of a line =====
local beatsOf = {}
local function beats(id)
	local b = beatsOf[id]
	if b == nil then
		local d = VoiceData[id]
		local s = type(d) == "table" and d.mouth
		b = false
		if s and #s > 3 then
			b = {}
			local last = -1
			for i = 2, #s - 1 do
				local v = string.byte(s, i)
				if v >= 52 and v > string.byte(s, i - 1) and v >= string.byte(s, i + 1) and (i - 1) / 12 - last > 0.32 then -- louder than 4 of 9 and louder than what is beside it
					last = (i - 1) / 12
					table.insert(b, last)
				end
			end
		end
		beatsOf[id] = b
	end
	return b or nil
end
local speakers, nSpeakers = {}, 0 -- who speaks in this frame: place of his head, his model
local function hears(r) -- somebody near him speaks, and not he himself
	local best, near = nil, 17
	local here = r.hrp.Position
	for i = 1, nSpeakers do
		local s = speakers[i]
		if s.m ~= r.m then
			local d = (s.at - here).Magnitude
			if d < near then
				best, near = s.at, d
			end
		end
	end
	return best
end

-- ===== what is in front of him, behind him, under him =====
local USES = {} -- pose or act -> which of it he touches
local function touches(list, name)
	local key = name and list[name]
	if not key then
		return nil
	end
	local u = USES[key]
	if u == nil then
		u = false
		local function see(spot)
			if type(spot) == "table" and (spot.sp == "t" or spot.sp == "d") then
				u = u or {}
				u[spot.sp] = true
			end
		end
		for _, side in ipairs({ key.r or false, key.l or false }) do
			if type(side) == "table" then
				see(side)
				for _, k in ipairs(side) do
					see(k[2])
				end
			end
		end
		for _, side in ipairs(key.sit and { key.sit.r or false, key.sit.l or false } or {}) do
			see(side)
		end
		if key.wall then
			u = u or {}
			u.back = true
		end
		USES[key] = u
	end
	return u or nil
end
local LOW = { take = true, put = true } -- these also reach down to the floor
local FEEL = { { 0.62, -1.55 }, { -0.62, -1.55 }, { 0, -1.95 }, { 0, -1.30 }, { 0, -1.72 } } -- where a table, a bench or a rail may be
local function measure(r, at)
	local q, s, floor = r.q, r.scale, at.Position.Y - 3 * r.scale
	local a, b = touches(Life.ACTS, r.a.Act), touches(Life.POSES, r.a.Pose)
	q.table, q.door, q.back, q.touch = nil, nil, nil, nil
	if a and a.t or b and b.t then
		local best
		for _, p in ipairs(FEEL) do
			local hit = ray(at * V3(p[1] * s, 1.5 * s, p[2] * s), V3(0, -4.7 * s, 0))
			local h = hit and hit.Normal.Y > 0.7 and hit.Position.Y - floor or -1
			if h > 0.25 and h < 4 and (not best or h > best) then
				best = h
			end
		end
		if best and best > 1.6 or LOW[r.a.Act] then
			q.table = (floor + (best or 0)) / s
		end
	end
	if a and a.d or b and b.d then
		local hit = ray(at * V3(0.4 * s, 0.4 * s, 0), at.LookVector * 3.6 * s)
		q.door = hit and math.max(1, (hit.Position - at.Position):Dot(at.LookVector)) / s or nil
	end
	if b and b.back then
		local hit = ray(at * V3(0, 0.8 * s, 0), at.LookVector * -2.6 * s)
		q.back = hit and (at.Position - hit.Position):Dot(at.LookVector) / s or nil
	end
end
local function seatOf(r, name) -- the mark is on the floor in the middle of the seat, how high it is a ray says
	if r.seatName ~= name then
		r.seatName = name
		local cf = Places.mark(name)
		if cf then
			local h = 1.6
			local hit = ray((cf * CF(0, 2.7, -0.15)).Position, V3(0, -2.9, 0))
			local up = hit and hit.Position.Y - cf.Position.Y
			if up and up > 0.7 and up < 2.5 then
				h = up
			end
			r.seatAt = cf * CF(0, h, 0)
		else
			r.seatAt = nil
		end
	end
	return r.seatAt
end

-- ===== sounds: the moment his hand touches it =====
local TOUCH = { -- act -> sounds of its contacts (Mix keeps silent about names it does not know)
	tap = { "ring_tap", "ring_tap", "ring_tap" }, tap2 = { "ring_tap", "ring_tap" }, knock = { "knock_door", "knock_door" }, bang = { "bang_door", "bang_door" }, take = { "cloth_grab" }, put = { "prop_box" }, pick_up = { "cloth_grab" },
	push_table = { "hand_wood", "table_push" }, open_door = { "door_handle", "door_open" }, stab = { "knife_wood" }, prices = { "cloth_grab", "hand_wood" }, draw = { "pistol_out", "pistol_in" }, draw_pistol = { "pistol_out" }, put_away = { "pistol_in" },
	answer = { "handset_up" }, put_down = { "handset_down" }, open_case = { "case_click", "case_open" }, press = { "switch_click" }, pull_cord = { "cord_click" }, hand_over = { "cloth_grab" }, clip = { "clip_click" }, grab_wrist = { "cloth_grab" },
}

-- ===== dying: he falls here, in the frame the bullet arrives =====
local function world(from, to)
	local hit = workspace:Raycast(from, to - from, rays)
	if hit then
		return hit.Position, hit.Normal
	end
	return nil, nil
end
local function blocks(r)
	local parts = {}
	for k, n in pairs(LIMBS) do
		parts[k] = r.m[n].CFrame
	end
	return parts
end
local function showFall(r)
	local p, j = r.fall.parts, r.j
	local inv = p.torso:Inverse()
	j.root.C0 = r.hrp.CFrame:Inverse() * p.torso
	j.neck.C0, j.rs.C0, j.ls.C0, j.rh.C0, j.lh.C0 = inv * p.head, inv * p.ra, inv * p.la, inv * p.rl, inv * p.ll
end
local function die(r, hit)
	raysAt = -9
	fresh()
	if not hit then
		local d = -r.hrp.CFrame.LookVector
		local from = r.a.HitFrom
		if typeof(from) == "Vector3" and ((r.torso.Position - from) * FLAT).Magnitude > 0.1 then
			d = ((r.torso.Position - from) * FLAT).Unit
		end
		hit = { part = "torso", point = r.torso.Position - d * 0.5, dir = d, power = 1 }
	end
	r.fall, r.fellAt, r.rest, r.kept = Fall.new(blocks(r), r.vel or ZERO, hit, world, math.random(1, 1e6)), os.clock(), false, nil
	Face.auto(r.m, false)
	Face.set(r.m, "shut", "rest")
	drop(r)
	people[r.m], dead[r.m] = nil, r
end
local function keep(r, mild) -- a takedown or fists laid him down: he lies exactly like that
	local parts = blocks(r)
	r.fall, r.fellAt, r.rest, r.kept, r.chest = { parts = parts }, os.clock(), true, mild and "sleeps" or "lies", parts.torso
	Face.auto(r.m, false)
	Face.set(r.m, "shut", "rest")
	people[r.m], dead[r.m] = nil, r
end
local function stepDead(r, now, dt)
	if r.kept == "sleeps" then
		r.fall.parts.torso = r.chest + V3(0, 0.018 * math.sin((now - r.fellAt) * 2 * math.pi * 0.23), 0)
		showFall(r)
	elseif r.hrp.CFrame ~= r.rootAt then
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
		if r.fall.landed and r.thud ~= r.fall then
			r.thud = r.fall
			Mix.at(r.torso or r.hrp, "fight_fall", { loud = 0.9 })
		end
		showFall(r)
	end
	if now - r.fellAt > 1.5 and not r.a.Dead and not r.kept and r.hum and r.hum.Health > 0 then -- the server counted differently: he lives
		GunHit.alive(r.m)
		Face.set(r.m, "open", "rest")
		Face.auto(r.m, true)
		r.fall, r.away = nil, true
		dead[r.m], people[r.m] = nil, r
	end
end
GunHit.Felt:Connect(function(m, part, point, dir, power, kills, lies)
	local r = people[m] or dead[m]
	if not r then
		return
	elseif r.a.Gun then -- his fall is shown by SoldierAnim
		if kills then
			r.mute = os.clock() + 1.6
		elseif not lies then
			r.life:push(r.hrp.CFrame:VectorToObjectSpace(dir), power)
		end
	elseif r.fall then
		if r.kept then
			r.kept = nil
			r.fall = Fall.new(r.fall.parts, ZERO, { limp = true, part = SHORT[part] or "torso", point = point, dir = dir, power = 0 }, world, math.random(1, 1e6))
		end
		r.fall:hit(SHORT[part] or "torso", point, dir, power)
		r.rest = false
	elseif kills and not r.a.Floor and not r.a.Spare then
		die(r, { part = SHORT[part] or "torso", point = point, dir = dir, power = power })
	elseif not lies then
		r.life:push(r.hrp.CFrame:VectorToObjectSpace(dir), power)
	end
end)
Grabbed.changed:Connect(function(m, who, _, _, more)
	local r = people[m]
	if who == "keep" and r and not r.a.Gun then
		keep(r, more and more.mild)
	end
end)
local shots = RS:FindFirstChild("EnemyRemote")
if shots then
	shots.OnClientEvent:Connect(function(kind, m)
		local r = kind == "shot" and typeof(m) == "Instance" and people[m]
		if r then
			r.kick = 1
		end
	end)
end

-- ===== every frame =====
local function magazine(r, J, root) -- while he reloads: a new one in his left hand
	local G = r.G
	local new = J.newMag and G and G.mag
	if new and not r.newMag then
		local from = r.held and (r.held:FindFirstChild("Mag") or r.held:FindFirstChild("Magazine"))
		if from and from:IsA("BasePart") then
			r.magAt = (r.grip.Part1.CFrame * r.grip.C1):ToObjectSpace(from.CFrame)
			r.newMag, r.oldMag = from:Clone(), from
			clean(r.newMag)
			r.newMag.Anchored, r.newMag.CanCollide, r.newMag.Parent = true, false, workspace.CurrentCamera
			from.LocalTransparencyModifier = 1
		end
	elseif not new and r.newMag then
		r.newMag:Destroy()
		r.newMag = nil
		if r.oldMag and r.oldMag.Parent then
			r.oldMag.LocalTransparencyModifier = 0
		end
	end
	if r.newMag and new then
		r.newMag.CFrame = root * J.newMag * CF(-G.mag) * r.magAt
	end
end
local unknown = {}
local function step(r, dt, now)
	local a, q, s, life = r.a, r.q, r.scale, r.life
	local at = r.hrp.CFrame
	local moved = at
	-- in a car: his root part stays where it was parked, he is drawn in the seat
	local car = a.Car
	local ride
	if car then
		if r.carName ~= car or not (r.car and r.car.Parent) and now > (r.carNew or 0) then
			local x = Places.thing(car)
			r.carName, r.carNew, r.car, r.carSeat = car, now + 0.5, x and x:IsA("Model") and x or nil, nil
		end
		local model = r.car
		if model then
			ride = Drive.pivot(model) or model:GetPivot()
			if r.carSeat ~= a.Seat then
				r.carSeat, r.carRel = a.Seat, Drive.seat(model, a.Seat)
				local wheel = model:FindFirstChild("SteeringWheel", true) or model:FindFirstChild("Wheel_Steer", true)
				r.wheel = wheel and wheel:IsA("PVInstance") and wheel or nil
			end
			at = ride * r.carRel * CF(0, 1.5 * s, 0)
			q.seat = ride * r.carRel
			q.wheel = r.wheel and r.wheel:GetPivot() or nil
		end
	else
		q.seat, q.wheel = a.Seat and seatOf(r, a.Seat) or nil, nil
	end
	-- what he does
	local pose = a.Pose
	if a.Crouch == true and not a.Gun and (pose == nil or pose == "stand") then
		pose = "crouch"
	end
	if pose and Life.POSES[pose] and Life.POSES[pose].kind == "seat" then
		r.sit = pose
	end
	q.sit = r.sit
	if car and not (pose and Life.POSES[pose] and Life.POSES[pose].kind == "seat") then
		q.sit = "sit_car"
	end
	q.pose, q.act, q.actLen, q.gait, q.mood = pose, a.Act, a.ActLen, a.Gait, a.Mood
	q.actT, q.newer = a.Act and math.max(0, now - (a.ActAt or now)) or nil, r.newer
	q.hold = a.Hold or r.bare and "hat" or nil
	if a.Gun and (q.hold == nil or q.hold == "none") and a.Drawn ~= false and not a.Disarmed then
		q.hold = KIND[a.Gun]
	end
	local look = lookAt(r, now)
	-- his own voice, or somebody else's
	local id, t, len = Voice.speaking(r.m)
	if id then
		local k = r.talk
		if k.id ~= id then
			k.id, k.beats = id, beats(id)
		end
		k.t, k.len, k.loud = t, len, Voice.loud(r.m)
		q.talk = k
	else
		q.talk = nil
		r.talk.id = nil
	end
	local hear = nSpeakers > 0 and not id and hears(r) or nil
	local aim = a.Aim == true and typeof(a.AimAt) == "Vector3"
	q.aim, q.aimAt = aim and 1 or nil, aim and a.AimAt or nil
	q.reload, q.reloadLen = nil, a.ReloadLen
	if type(a.ReloadAt) == "number" then
		local u = (now - a.ReloadAt) / (a.ReloadLen or 2.4)
		q.reload = u >= 0 and u < 1 and u or nil
	end
	r.kick = math.max(0, (r.kick or 0) - dt * 12)
	q.kick = r.kick
	-- the world is made for a man of six studs: who is taller lives in a smaller one
	q.at, q.ride, q.look, q.hear = at, ride, look or aim and a.AimAt or nil, hear
	if s ~= 1 then
		local k = 1 / s
		q.at = at.Rotation + at.Position * k
		q.ride = ride and ride.Rotation + ride.Position * k
		q.look, q.hear, q.aimAt = q.look and q.look * k, hear and hear * k, q.aimAt and q.aimAt * k
		q.seat = q.seat and q.seat.Rotation + q.seat.Position * k
		q.wheel = q.wheel and q.wheel.Rotation + q.wheel.Position * k
		q.ground = nil
	else
		q.ground = r.close and not ride and ground or nil
	end
	-- a new thing to touch, or he has come to it now
	if a.Act ~= r.doing or a.Pose ~= r.posture or a.ActAt ~= r.since then
		r.doing, r.posture, r.since, r.measured = a.Act, a.Pose, a.ActAt, nil
		if a.Act and not Life.ACTS[a.Act] and not Life.POSES[a.Act] and not unknown[a.Act] then
			unknown[a.Act] = true
			warn("[People] nobody knows the act " .. tostring(a.Act))
		end
	end
	if r.measured == nil or r.measured ~= true and now > r.measureAt and (at.Position - r.measured).Magnitude > 0.05 then
		r.measureAt = now + 0.35
		if touches(Life.ACTS, a.Act) or touches(Life.POSES, pose) then
			measure(r, at)
			r.measured = at.Position
		else
			q.table, q.door, q.back = nil, nil, nil
			r.measured = true
		end
	end

	local J = life:step(dt, q)

	-- the blocks
	local root = J.root
	if s ~= 1 then
		root = root.Rotation + root.Position * s
	end
	if car then
		root = moved:ToObjectSpace(at) * root
	end
	local j = r.j
	local b = r.back
	if b then
		b.t += dt / BLEND
		local k = math.min(1, b.t)
		k = k * k * (3 - 2 * k)
		for n, jt in pairs(j) do
			local c = n == "root" and root or J[n]
			if s ~= 1 and n ~= "root" then
				c = c.Rotation + c.Position * s
			end
			jt.C0 = b[n]:Lerp(c, k)
		end
		if b.t >= 1 then
			r.back = nil
		end
	elseif s ~= 1 then
		j.root.C0 = root
		for n, jt in pairs(j) do
			if n ~= "root" then
				local c = J[n]
				jt.C0 = c.Rotation + c.Position * s
			end
		end
	else
		j.root.C0, j.neck.C0, j.rs.C0, j.ls.C0, j.rh.C0, j.lh.C0 = root, J.neck, J.rs, J.ls, J.rh, J.lh
	end
	do -- weight, and nobody goes through himself
		local fast = a.Act and 11 or 7
		local mem = r.weight or {}
		r.weight = mem
		if r.new then
			table.clear(mem)
		end
		for _, n in WEIGHT do
			j[n].C0 = Fit.calm(mem, n, j[n].C0, dt, fast)
		end
		if a.Clip or r.clip then
			recorded(r, a, dt)
			for _, n in WEIGHT do
				mem[n] = j[n].C0
			end
		end
		j.neck.C0, j.rs.C0, j.ls.C0 = Fit.fit(j.neck.C0, j.rs.C0, j.ls.C0, s, mem, dt, LONG[J.thing or ""])
	end
	-- what he holds
	local name = J.thing
	if name ~= r.heldName then
		if name and not (name == "box" and J.seen == false) then
			give(r, name, J.gripArm)
		elseif not name then
			drop(r)
		end
	end
	if a.Gun then
		sling(r, J, dt)
	end
	if r.held and r.grip then
		if r.grip.Parent then
			if r.held ~= r.ownGun then -- his own one: sling, and SoldierAnim says whether it is seen
				r.grip.C0 = s == 1 and J.grip or J.grip.Rotation + J.grip.Position * s
				if r.clip and GUNS[name] then -- a recorded arm: the barrel goes on where the arm ends
					r.grip.C0 = r.grip.C0:Lerp((GUNS[name] == "USP" and CF(0, -0.73, -0.36) or CF(0, -1.02, -0.06)) * CFrame.Angles(-math.pi / 2, 0, 0), math.min(1, r.clip.w * 1.5))
				end
				visible(r, J.seen ~= false)
			end
			magazine(r, J, moved * root)
		else
			r.held, r.grip, r.heldName = nil, nil, nil -- somebody took it out of his hand
		end
	end
	-- a foot, a hand, the eyelids
	if J.foot and r.close then
		local f = J.foot == "r" and life.r or life.l
		Steps.at(at * V3(f.x * s, (f.y - 3) * s, f.z * s), 1, r.m)
	end
	if J.contact and r.close then
		local list = TOUCH[J.act]
		if list and list[J.contact] then
			Mix.at(r.m["Right Arm"], list[J.contact])
		end
	end
	if J.contact and a.Act == "hat_off" then
		r.bare = true
	elseif J.contact and a.Act == "hat_on" then
		r.bare = nil
	end
	if J.blink then
		Face.blink(r.m)
	end
	local stiff = pose == "sit_still"
	if stiff ~= (r.stiff or false) then -- he does not blink any more
		r.stiff = stiff
		Face.auto(r.m, not stiff)
		if stiff then
			Face.set(r.m, "narrow", "rest")
		end
	end
	r.vel = (at.Position - (r.was or at.Position)) / math.max(dt, 1e-3)
	r.was = at.Position
end

local function speaks(m, at)
	nSpeakers += 1
	local s = speakers[nSpeakers] or {}
	speakers[nSpeakers] = s
	s.m, s.at = m, at
end
local TAN35 = math.tan(math.rad(35))
local EVERY = { 1, 2, 3, 4 } -- near, further, far, out of the picture: worked out in every 1st, 2nd .. picture
local frame = 0
local Still = require(game:GetService("ReplicatedStorage"):WaitForChild("Control"))
RunService:BindToRenderStep("People", Enum.RenderPriority.Camera.Value - 1, function(dt)
	if Still.still() then -- the pause: nobody even breathes
		return
	end
	local cam = workspace.CurrentCamera
	local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
	local zoom = math.tan(math.rad(cam.FieldOfView / 2)) / TAN35 -- through a glass the far ones are near
	local size = cam.ViewportSize
	local edge = math.cos(math.min(1.5, math.atan(zoom * TAN35 * math.sqrt(1 + (size.X / math.max(size.Y, 1)) ^ 2)) + 0.12))
	local now = Clock.now()
	local clock = os.clock()
	eyes = headOf(me.Character) or eye
	-- who speaks right now
	nSpeakers = 0
	if Voice.speaking("YOU") then
		speaks(me.Character, eyes)
	end
	for m, r in pairs(people) do
		if r.head.Parent and Voice.speaking(m) then
			speaks(m, r.head.Position)
		end
	end
	frame += 1
	for m, r in pairs(people) do
		local a = r.a
		r.acc += dt
		if not m.Parent then
			gone(m)
		elseif a.Film or Grabbed.who(m) or a.Gun and Moves.mine(m) or a.Gun and (a.Dead or r.mute and clock < r.mute) or a.State == "beaten" and not a.Gun then -- somebody else has him
			if not r.away then
				r.away = true
				if a.Gun and r.held then
					drop(r)
				end
			end
		elseif a.Dead then
			die(r, nil)
		else
			local d = r.hrp.Position - eye
			if a.Car then
				d = r.torso.Position - eye
			end
			local dist = d.Magnitude
			local far = dist * zoom
			if far < 420 then
				local seen = dist < 9 or d:Dot(look) > edge * dist
				r.close = far < 70
				local n = not seen and 4 or far > 130 and 3 or far > 55 and 2 or 1
				if (frame + r.slot) % EVERY[n] == 0 or r.acc > 0.11 or r.new or r.away then
					if r.away or r.new then
						if r.away then -- from where his blocks are now
							local b = { t = 0 }
							for k, jt in pairs(r.j) do
								b[k] = jt.C0
							end
							if r.lastAt and (r.lastAt.Position - r.hrp.Position).Magnitude < 4 then -- whoever had him moved his root part too: the chest starts where it was seen, not where the server has him
								b.root = r.hrp.CFrame:ToObjectSpace(r.lastAt)
							end
							r.lastAt, r.weight = nil, nil -- (the arms start from there, not from where they were before)
							r.back = b
							r.life:arrives()
						end
						r.away, r.new, r.measured = nil, nil, nil
					end
					local long = r.acc
					r.acc = 0
					step(r, math.min(long, 0.2), now)
				end
			end
		end
	end
	for m, r in pairs(dead) do
		if m.Parent then
			stepDead(r, clock, dt)
		else
			gone(m)
		end
	end
end)
RunService:BindToRenderStep("PeopleSeen", Enum.RenderPriority.Last.Value - 1, function() -- where the chest of a man is whom somebody else draws, after everybody has drawn
	for _, r in pairs(people) do
		if r.away then
			r.lastAt = r.torso.CFrame
			r.acc = 0 -- (else the first picture he is ours again is a fifth of a second long, and the blend is over before anybody saw it)
		end
	end
end)
