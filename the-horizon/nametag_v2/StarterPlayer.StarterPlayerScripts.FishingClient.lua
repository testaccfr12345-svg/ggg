-- FishingClient (LocalScript, StarterPlayerScripts) - 2026-12-01 (user: "I added a fishing rod - when I shoot it at the
-- water this UI shows ... make it clean").
-- The Fishing Rod on this screen:
--   click            - cast where you aim (first person: the crosshair; third person: the mouse), up to REACH studs;
--                      the hook flies out on an arc from where it hangs, the line paying out behind it
--   in the water     - it sits just under the surface; a fish bites after a few seconds (FishingServer decides when):
--                      the hook is yanked down and the catch starts - HorizonFishingUI (keep the fish in the bar, A / D)
--   caught           - the fish comes out of the water on the hook to you, then it's in the bag ("Clownfish 1x" ...)
--   got away / click while waiting / the rod put away - the line comes back in
--   on land          - the hook lands there and is wound back in
-- The user's own line and hook (on the rod: Tool parts "Line" / "Hook", the same on the first-person rod) show while
-- the hook is home; while it's out they hide and the hook copy + a line from the tip are drawn here - for every player
-- holding a rod (FishingServer passes the casts on). The first-person rod is posed by FishingRodPose (shared.Fishing).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local event = ReplicatedStorage:WaitForChild("FishingEvent")
local Look = require(ReplicatedStorage:WaitForChild("ViewModelLook"))
local Pose = require(ReplicatedStorage:WaitForChild("FishingRodPose"))
local hookTemplate = ReplicatedStorage:WaitForChild("FishingHook")
local Items = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items"))

local C = {
	REACH = 60, -- (studs from the head)
	MIN_CAST = 6,
	FLY_SPEED = 34, -- (studs/s along the ground; the arc's top is ARC x the distance up)
	ARC = 0.22,
	SINK = 0.15, -- (the hook sits this far under the surface)
	BOB = 0.04,
	DIP = 0.55, -- (a bite pulls it this far under)
	REEL_BACK = 0.45, -- (s: the line wound back in)
	CATCH_FLY = 0.55, -- (s: a caught fish out of the water to the tip)
	CATCH_SHOW = 0.7, -- (s: it hangs there)
	PULL_IN = 0.55, -- (how far in toward you the fish is drawn as the bar fills)
	SIDE = 2.2, -- (studs: the fish's run left / right with the bar)
	LINE = Color3.fromRGB(255, 255, 255),
	LINE_PX = 1.5,
	FIGHT_SPEED = 3,
	MAX_LINE = 75,
	SOUNDS = {
		cast = { 9114452629, 0.5 }, -- (the line zipping off the reel)
		plop = { 9117942768, 0.7 }, -- (the bobber landing)
		bite = { 9117941618, 0.8 }, -- (the bite: a splash)
		reel = { 9114454019, 0.45 }, -- (winding in - looped while fighting the fish)
		catch = { 9117940486, 0.8 }, -- (the fish out of the water)
	},
}

-- ---------------------------------------------------------------- drawing: one line per player holding a rod (while out)
local fx = Instance.new("Folder")
fx.Name = "FishingLines"
fx.Parent = workspace

local lines = {} -- [player] = line

local function newSound(key, parent)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. C.SOUNDS[key][1]
	s.Volume = C.SOUNDS[key][2]
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 6
	s.RollOffMaxDistance = 80
	s.Parent = parent
	return s
end

local function heldRod(p)
	local character = p.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("IsFishingRod") then
		return tool
	end
	return nil
end

local function axisAt(p, x)
	local z = x:Cross(Vector3.yAxis)
	if z.Magnitude < 1e-3 then
		z = x:Cross(Vector3.xAxis)
	end
	z = z.Unit
	return CFrame.fromMatrix(p, x, z:Cross(x), z)
end

local function makeLine(p)
	local bobber = hookTemplate:Clone()
	for _, d in ipairs(bobber:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.CastShadow = true, false, false, false, false
			d.LocalTransparencyModifier = 1
		end
	end
	local float = bobber.PrimaryPart
	local start = Instance.new("Part")
	start.Name = "LineStart"
	start.Size = Vector3.new(0.05, 0.05, 0.05)
	start.Transparency = 1
	start.Anchored, start.CanCollide, start.CanTouch, start.CanQuery = true, false, false, false
	local a0 = Instance.new("Attachment")
	a0.Parent = start
	local rope = Instance.new("Beam")
	rope.Attachment0, rope.Attachment1 = a0, float:FindFirstChild("Line")
	rope.Enabled = false
	rope.Color = ColorSequence.new(C.LINE)
	rope.Transparency = NumberSequence.new(0)
	rope.LightInfluence = 0
	rope.FaceCamera = true
	rope.Segments = 24
	rope.Parent = start
	local folder = Instance.new("Folder")
	folder.Name = p.Name
	start.Parent = folder
	bobber.Parent = folder
	folder.Parent = fx
	local line = {
		folder = folder,
		bobber = bobber,
		float = float,
		start = start,
		rope = rope,
		state = "idle",
		since = os.clock(),
		pos = nil, -- (where the hook is)
		sounds = {},
	}
	for key in pairs(C.SOUNDS) do
		line.sounds[key] = newSound(key, float)
	end
	line.sounds.reel.Looped = true
	lines[p] = line
	return line
end

local function dropLine(p)
	local line = lines[p]
	if line then
		lines[p] = nil
		line.folder:Destroy()
	end
end

local SPLASH = { LIFT = workspace.Terrain.WaterWaveSize * 0.7 + 0.04 }
SPLASH.part = Instance.new("Part")
SPLASH.part.Name = "Splash"
SPLASH.part.Anchored, SPLASH.part.CanCollide, SPLASH.part.CanQuery, SPLASH.part.CanTouch = true, false, false, false
SPLASH.part.Transparency = 1
SPLASH.part.Size = Vector3.one * 0.2
SPLASH.part.Parent = fx
function SPLASH.seq(...)
	local keys = {}
	for _, k in ipairs({ ... }) do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2], k[3] or 0))
	end
	return NumberSequence.new(keys)
end
function SPLASH.make(props, lace)
	local att = Instance.new("Attachment")
	att.Parent = SPLASH.part
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.EmissionDirection = Enum.NormalId.Front
	e.LightEmission = 0.15
	if lace then
		e.Texture = "rbxassetid://126067312778918"
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		e.FlipbookFramerate = NumberRange.new(0)
		e.FlipbookStartRandom = true
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		e.EmissionDirection = Enum.NormalId.Top
		e.Speed = NumberRange.new(0.01)
		e.SpreadAngle = Vector2.zero
		e.Rotation = NumberRange.new(0, 360)
		e.LightEmission = 0.1
	end
	for k, v in pairs(props) do
		e[k] = v
	end
	e:SetAttribute("Speed", e.Speed)
	e.Parent = att
	return e
end
SPLASH.jet = SPLASH.make({
	Color = ColorSequence.new(Color3.fromRGB(240, 247, 252)),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Squash = NumberSequence.new(-2),
	Size = SPLASH.seq({ 0, 0.16 }, { 1, 0.06 }),
	Transparency = SPLASH.seq({ 0, 0 }, { 0.7, 0.15 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.35, 0.6),
	Speed = NumberRange.new(4, 8),
	SpreadAngle = Vector2.new(30, 30),
	Acceleration = Vector3.new(0, -60, 0),
	Drag = 0.3,
	ZOffset = 0.25,
})
SPLASH.drop = SPLASH.make({
	Color = ColorSequence.new(Color3.new(1, 1, 1)),
	Size = SPLASH.seq({ 0, 0.1, 0.03 }, { 1, 0.06 }),
	Transparency = SPLASH.seq({ 0, 0 }, { 0.8, 0.2 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.45, 0.75),
	Speed = NumberRange.new(3, 7),
	SpreadAngle = Vector2.new(50, 50),
	Acceleration = Vector3.new(0, -50, 0),
	Drag = 0.4,
	ZOffset = 0.2,
})
SPLASH.foam = SPLASH.make({
	Color = ColorSequence.new(Color3.fromRGB(245, 250, 252)),
	Size = SPLASH.seq({ 0, 0.5, 0.12 }, { 1, 1.7, 0.3 }),
	Transparency = SPLASH.seq({ 0, 0.1 }, { 0.5, 0.4 }, { 1, 1 }),
	Lifetime = NumberRange.new(1, 1.5),
	ZOffset = 0.35,
}, true)
SPLASH.boil = SPLASH.make({
	Color = ColorSequence.new(Color3.fromRGB(248, 252, 255)),
	LightEmission = 0.05,
	Size = SPLASH.seq({ 0, 0.4, 0.1 }, { 1, 1, 0.2 }),
	Transparency = SPLASH.seq({ 0, 0.3 }, { 0.25, 0.4 }, { 0.7, 0.78 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.5, 0.9),
	ZOffset = 0.35,
}, true)
SPLASH.drip = SPLASH.make({
	Color = ColorSequence.new(Color3.new(1, 1, 1)),
	EmissionDirection = Enum.NormalId.Bottom,
	Size = SPLASH.seq({ 0, 0.06, 0.02 }, { 1, 0.04 }),
	Transparency = SPLASH.seq({ 0, 0.05 }, { 0.8, 0.2 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.3, 0.5),
	Speed = NumberRange.new(0.5, 1.5),
	SpreadAngle = Vector2.new(25, 25),
	Acceleration = Vector3.new(0, -40, 0),
	Drag = 0.3,
})
function SPLASH.emit(e, cf, n, scale)
	if n >= 1 then
		local base = e:GetAttribute("Speed")
		e.Speed = NumberRange.new(base.Min * (scale or 1), base.Max * (scale or 1))
		e.Parent.WorldCFrame = cf
		e:Emit(n)
	end
end
function SPLASH.at(at, jets, drops, foam, boil, scale)
	local level = CFrame.new(at + Vector3.new(0, SPLASH.LIFT, 0))
	local low = CFrame.lookAt(at + Vector3.new(0, 0.1, 0), at + Vector3.new(0, 1.1, 0))
	SPLASH.emit(SPLASH.foam, level, foam)
	SPLASH.emit(SPLASH.boil, level, boil)
	SPLASH.emit(SPLASH.jet, low, jets, scale)
	SPLASH.emit(SPLASH.drop, low, drops, scale)
end

local function setState(line, state)
	line.state = state
	line.since = os.clock()
	if state == "idle" and line.sounds and line.sounds.reel then
		line.sounds.reel:Stop()
	end
end

-- (the rod's tip, where the line leaves it: first person - the first-person rod at its real place in the world)
local tipParams = RaycastParams.new()
tipParams.FilterType = Enum.RaycastFilterType.Exclude
tipParams.IgnoreWater = true
local function tipOf(p)
	if p == player and shared.FishingVMTip and shared.FishingVMTip.Parent then
		local cam = workspace.CurrentCamera
		local eye = cam.CFrame.Position
		local at = eye + (shared.FishingVMTip.WorldPosition - eye) / Look.VM_SCALE
		tipParams.FilterDescendantsInstances = { fx, cam, player.Character }
		local block = workspace:Raycast(eye, at - eye, tipParams)
		if block then
			at = block.Position + (eye - block.Position).Unit * 0.25
		end
		return at
	end
	local tool = heldRod(p)
	local handle = tool and tool:FindFirstChild("Handle")
	local tip = handle and handle:FindFirstChild("Tip")
	return tip and tip.WorldPosition or nil
end

-- (where the hook hangs on the rod - it leaves from here and comes back here)
local function homeOf(p)
	if p == player and shared.FishingVMHook and shared.FishingVMHook.Parent then
		local cam = workspace.CurrentCamera
		local eye = cam.CFrame.Position
		local at = eye + (shared.FishingVMHook.Position - eye) / Look.VM_SCALE
		tipParams.FilterDescendantsInstances = { fx, cam, player.Character }
		local block = workspace:Raycast(eye, at - eye, tipParams)
		if block then
			at = block.Position + (eye - block.Position).Unit * 0.25
		end
		return at
	end
	local tool = heldRod(p)
	local hook = tool and tool:FindFirstChild("Hook")
	return hook and hook.Position or nil
end

-- (the user's line + hook on the rod in the hand: shown while the hook is home; on this screen in first person the
-- first-person rod shows them - FishingRodPose)
local function showOnRod(p, show)
	local tool = heldRod(p)
	local handle = tool and tool:FindFirstChild("Handle")
	if p == player and (shared.FishingVMTip or handle and handle.LocalTransparencyModifier >= 1) then
		show = false
	end
	for _, n in ipairs({ "Line", "Hook" }) do
		local part = tool and tool:FindFirstChild(n)
		if part then
			part.LocalTransparencyModifier = show and 0 or 1
		end
	end
end

-- ---------------------------------------------------------------- this player's fishing
local mine = { state = "idle", since = os.clock() } -- (shared.Fishing: FishingRodPose reads it)
shared.Fishing = mine
local stopUI
local function setMine(state)
	if mine.state == "wait" and state ~= "wait" and state ~= "fight" and stopUI then
		stopUI()
	end
	mine.state = state
	mine.since = os.clock()
end

local function fishingUI()
	local gui = player.PlayerGui:FindFirstChild("HorizonFishing")
	return gui
end

local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude
castParams.IgnoreWater = false
local function castFilter()
	local list = { fx, workspace.CurrentCamera }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	castParams.FilterDescendantsInstances = list
end

-- (where a cast lands: the first thing along the aim - water or ground - within reach; past reach, it drops down at
-- the end of the reach)
local function aimPoint()
	local cam = workspace.CurrentCamera
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not (cam and head) then
		return nil
	end
	local first = shared.FishingVMTip ~= nil
	-- (2026-12-04, user: "center the cursor for the mobile players in middle so the cursor cant move") a phone / tablet (touch, no mouse): the middle of the screen, like first person
	local at = (first or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)) and cam.ViewportSize / 2 or UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(at.X, at.Y)
	castFilter()
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, castParams)
	if hit and (hit.Position - head.Position).Magnitude <= C.REACH then
		return hit.Position, hit.Material == Enum.Material.Water
	end
	-- (aimed further / at the sky: as far as it goes, straight down from there)
	local flat = Vector3.new(ray.Direction.X, 0, ray.Direction.Z)
	if flat.Magnitude < 0.05 then
		return nil
	end
	local far = head.Position + flat.Unit * (C.REACH - 2)
	local down = workspace:Raycast(far + Vector3.new(0, 20, 0), Vector3.new(0, -120, 0), castParams)
	if down then
		return down.Position, down.Material == Enum.Material.Water
	end
	return nil
end

local function startFlight(line, from, to)
	line.from, line.to = from, to
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z).Magnitude
	line.flyTime = math.clamp(d / C.FLY_SPEED, 0.35, 1.6)
	line.arc = d * C.ARC + 1.2
	setState(line, "fly")
	line.sounds.cast:Play()
end

local function cast(tool)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if not (humanoid and head and humanoid.Health > 0) or character:GetAttribute("Ragdolled") == true or humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		return
	end
	for _, id in pairs(Items.FISH_ITEM) do
		if shared.InvRoom and not shared.InvRoom(id, 1) then
			local inv = player.PlayerGui:FindFirstChild("HorizonInventoryUI")
			local toast = inv and inv:FindFirstChild("ShowToast")
			if toast then
				toast:Fire(Items.FISH_ITEM["Raw Fish"], "Backpack is full")
			end
			return
		end
	end
	local point, water = aimPoint()
	if not point or (point - head.Position).Magnitude < C.MIN_CAST then
		return
	end
	local line = lines[player] or makeLine(player)
	setMine("cast")
	mine.point, mine.water = point, water
	line.water = water
	line.waitingRelease = true
	line.target = point
	-- (the line goes as the rod whips forward)
	task.delay(Pose.RELEASE, function()
		if lines[player] ~= line or mine.state ~= "cast" or heldRod(player) ~= tool then
			return
		end
		line.waitingRelease = false
		local from = homeOf(player) or tipOf(player) or head.Position
		startFlight(line, from, point)
	end)
	event:FireServer("cast", point)
end

stopUI = function()
	local gui = fishingUI()
	local stop = gui and gui:FindFirstChild("Cancel")
	if stop then
		stop:Fire()
	end
end

local function startWaitUI()
	local gui = fishingUI()
	local start = gui and gui:FindFirstChild("StartWaiting")
	if start then
		start:Fire()
	end
end

-- the line back in (got away, a click while waiting, put away)
local function reelBack(line, slack)
	if line.state == "idle" or line.state == "back" then
		return
	end
	if (line.state == "wait" or line.state == "fight") and line.pos and line.to then
		SPLASH.at(Vector3.new(line.pos.X, line.to.Y, line.pos.Z), 2, 4, 0, 1)
		line.dripUntil = os.clock() + 0.35
	end
	line.backFrom = line.pos
	line.sounds.reel:Stop()
	setState(line, "back")
	line.slack = slack
end

local function onActivated(tool)
	if mine.state == "idle" then
		cast(tool)
	elseif mine.state == "wait" then
		local line = lines[player]
		if line then
			reelBack(line)
		end
		setMine("idle")
		event:FireServer("reel")
	end
end

local rodConn = {}
local function watchCharacter(character)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and child:GetAttribute("IsFishingRod") then
			rodConn[child] = child.Activated:Connect(function()
				onActivated(child)
			end)
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if rodConn[child] then
			rodConn[child]:Disconnect()
			rodConn[child] = nil
		end
		if child:IsA("Tool") and child:GetAttribute("IsFishingRod") then
			if mine.state ~= "idle" then
				event:FireServer("reel")
			end
			if mine.state == "fight" then
				stopUI()
			end
			setMine("idle")
			dropLine(player)
		end
	end)
end
player.CharacterAdded:Connect(function(character)
	setMine("idle")
	dropLine(player)
	watchCharacter(character)
end)
if player.Character then
	watchCharacter(player.Character)
end

-- the catch ends (HorizonFishingUI's FishingEnded)
local endedConn
local function hookUI()
	local gui = fishingUI()
	local ended = gui and gui:FindFirstChild("FishingResult")
	if ended and (not endedConn or not endedConn.Connected) then
		endedConn = ended.Event:Connect(function(caught)
			if mine.state ~= "fight" then
				return
			end
			event:FireServer("result", caught == true)
			local line = lines[player]
			if line then
				line.sounds.reel:Stop()
			end
			if caught then
				setMine("landing") -- (waiting for the server: what it is)
			else
				setMine("lost")
				if line then
					reelBack(line, true)
				end
				task.delay(Pose.LOST.time, function()
					if mine.state == "lost" then
						setMine("idle")
					end
				end)
			end
		end)
	end
end

-- (the catch's UI: where the fish is on the bar, whether it's in the bar, how full - read off HorizonFishingUI)
local function readUI()
	local gui = fishingUI()
	local bar = gui and gui:FindFirstChild("Bar", true)
	local fill = bar and bar:FindFirstChild("Fill")
	local x = 0.5 + math.sin(os.clock() * 1.3) * 0.3
	if not fill then
		return x, true, 0
	end
	return x, true, fill.Size.X.Scale
end

-- (the caught fish on the hook: a copy of that kind's fish)
local function fishModel(name)
	for _, m in ipairs(workspace:GetChildren()) do
		if m.Name == "SKM_Fish" and m:GetAttribute("FishName") == name then -- (nil: a plain one)
			local mesh = m:FindFirstChildWhichIsA("MeshPart")
			if mesh then
				local c = mesh:Clone()
				for _, k in ipairs(c:GetChildren()) do
					if not k:IsA("SurfaceAppearance") then
						k:Destroy()
					end
				end
				c.Anchored, c.CanCollide, c.CanTouch, c.CanQuery = true, false, false, false
				return c
			end
		end
	end
	return nil
end

event.OnClientEvent:Connect(function(action, p, a, b)
	if action == "bite" then
		-- (to this player only: p = how hard it fights)
		if mine.state ~= "wait" then
			return
		end
		local line = lines[player]
		hookUI()
		setMine("fight")
		if line then
			setState(line, "fight")
			line.sounds.bite:Play()
			line.sounds.reel:Play()
			SPLASH.at(line.to, 8, 12, 1, 2, 1.6)
		end
		local gui = fishingUI()
		local setCatch = gui and gui:FindFirstChild("SetCatch")
		local bite = gui and gui:FindFirstChild("Bite")
		if setCatch then
			local name = type(a) == "string" and a or "Raw Fish"
			setCatch:Fire(name, Items.looseIcon(name))
		end
		if bite then
			bite:Fire()
		end
		return
	end
	if typeof(p) ~= "Instance" or not p:IsA("Player") then
		return
	end
	if action == "cast" then
		if p == player then
			-- (the server's word on the water - on land it comes back in once it's down)
			local line = lines[player]
			if line and b == false then
				line.water = false
				if line.state == "wait" then
					reelBack(line)
					setMine("idle")
				end
			end
			if b == true and mine.state == "cast" then
				mine.water = true
			end
			return
		end
		local line = lines[p] or makeLine(p)
		line.water = b == true
		local from = homeOf(p) or tipOf(p)
		if from and typeof(a) == "Vector3" then
			startFlight(line, from, a)
		end
	elseif action == "bit" then
		local line = lines[p]
		if p ~= player and line and line.state == "wait" then
			setState(line, "fight")
			line.sounds.bite:Play()
			SPLASH.at(line.to, 8, 12, 1, 2, 1.6)
			line.sounds.reel:Play()
		end
	elseif action == "caught" then
		local line = lines[p]
		if line then
			line.sounds.reel:Stop()
			line.sounds.catch:Play()
			if line.fish then
				line.fish:Destroy()
			end
			line.fish = fishModel(type(a) == "string" and a ~= "Raw Fish" and a or nil)
			if line.fish then
				line.fish.Parent = line.folder
			end
			if line.pos and line.to then
				SPLASH.at(Vector3.new(line.pos.X, line.to.Y, line.pos.Z), 12, 16, 2, 2, 2)
			end
			line.dripUntil = os.clock() + C.CATCH_FLY + C.CATCH_SHOW
			line.backFrom = line.pos
			setState(line, "catch")
		end
		if p == player then
			setMine("caught")
			task.delay(Pose.CAUGHT.time, function()
				if mine.state == "caught" then
					setMine("idle")
				end
			end)
		end
	elseif action == "reel" then
		local line = lines[p]
		if line and a == "swim" then
			setState(line, "idle")
		elseif line then
			reelBack(line, a == "lost")
		end
		if p == player and mine.state ~= "idle" and mine.state ~= "cast" then
			if mine.state == "fight" then
				stopUI()
			end
			setMine("idle")
		end
	end
end)

-- ---------------------------------------------------------------- every frame: the lines
RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local now = os.clock()
	local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local myHead = player.Character and player.Character:FindFirstChild("Head")
	local wet = myHum and myHum:GetState() == Enum.HumanoidStateType.Swimming
	local far = myHead and mine.point and (mine.state == "wait" or mine.state == "fight") and (myHead.Position - mine.point).Magnitude > C.MAX_LINE
	if (wet or far) and (mine.state == "cast" or mine.state == "wait" or mine.state == "fight") then
		local was = mine.state
		setMine("idle")
		if was == "fight" then
			stopUI()
		end
		if lines[player] and wet then
			setState(lines[player], "idle")
		elseif lines[player] then
			reelBack(lines[player], was == "fight")
		end
		event:FireServer("reel", wet and "swim" or nil)
	end
	local fishing = heldRod(player) ~= nil and (mine.state ~= "idle" or (lines[player] ~= nil and lines[player].state ~= "idle"))
	if fishing ~= (player:GetAttribute("FishingOut") == true) then
		player:SetAttribute("FishingOut", fishing or nil)
		UserInputService.MouseIconEnabled = not fishing
	end
	if fishing and UserInputService.MouseIconEnabled then
		UserInputService.MouseIconEnabled = false
	end
	-- (everyone holding a rod has a line; nobody holding one - gone)
	for _, p in ipairs(Players:GetPlayers()) do
		if heldRod(p) then
			if not lines[p] then
				makeLine(p)
			end
		elseif lines[p] then
			dropLine(p)
		end
	end
	mine.reeling = 0
	mine.hookHome = not lines[player] or lines[player].state == "idle"
	for p, line in pairs(lines) do
		if not p.Parent then
			dropLine(p)
			continue
		end
		local tip = tipOf(p)
		if not tip then
			continue
		end
		local home = homeOf(p) or tip
		local t = now - line.since
		local state = line.state
		local pos = line.pos or home
		local slackLen = 0
		if state == "idle" then
			pos = home
		elseif state == "fly" then
			local k = math.min(1, t / line.flyTime)
			pos = line.from:Lerp(line.to, k) + Vector3.new(0, 4 * line.arc * k * (1 - k), 0)
			slackLen = 0.3
			if k >= 1 then
				line.pos = line.to
				if line.water ~= false then
					line.sounds.plop:Play()
					SPLASH.at(line.to, 4, 6, 1, 1, 1.3)
					line.surface = line.to.Y - C.SINK
					setState(line, "wait")
					if p == player and mine.state == "cast" then
						setMine("wait")
						startWaitUI()
					end
				else
					setState(line, "ground")
				end
			end
		elseif state == "ground" then
			pos = line.to
			if t > 0.45 then
				reelBack(line)
				if p == player then
					setMine("idle")
				end
			end
		elseif state == "wait" then
			pos = Vector3.new(line.to.X, line.surface + math.sin(now * 2.3) * C.BOB, line.to.Z)
			slackLen = 0.6 + (tip - pos).Magnitude * 0.04
			-- (no word from the server for a long while - the cast wasn't taken: wound back in)
			if p == player and t > 40 then
				reelBack(line)
				setMine("idle")
				event:FireServer("reel")
			end
		elseif state == "fight" then
			-- (under the water, running left / right with the fish on the bar, drawn in as the bar fills)
			local x, inside, fill = 0.5, true, 0.25
			if p == player then
				x, inside, fill = readUI()
				mine.fishX, mine.inside = x, inside
				mine.reeling = inside and 1 or 0.35
			else
				x = 0.5 + math.sin(now * 1.3) * 0.3
			end
			local toTip = Vector3.new(tip.X - line.to.X, 0, tip.Z - line.to.Z)
			local side = toTip.Magnitude > 0.1 and toTip.Unit:Cross(Vector3.yAxis) or Vector3.xAxis
			local base = line.to:Lerp(Vector3.new(tip.X, line.to.Y, tip.Z), math.clamp(fill, 0, 1) * C.PULL_IN)
			local dip = math.min(1, t / 0.12) * C.DIP
			local want = Vector3.new(base.X, line.surface - dip, base.Z) + side * (x - 0.5) * 2 * C.SIDE
			local nextPos = pos:Lerp(want, math.min(1, dt * 6))
			local flat = Vector3.new(nextPos.X - pos.X, 0, nextPos.Z - pos.Z)
			if flat.Magnitude > dt * C.FIGHT_SPEED then
				nextPos -= flat - flat.Unit * dt * C.FIGHT_SPEED
			end
			pos = nextPos + Vector3.new(0, math.sin(now * 17) * 0.03, 0)
			if t > 0.3 and now >= (line.thrash or 0) then
				line.thrash = now + 0.15 + math.random() * 0.3
				SPLASH.at(Vector3.new(pos.X, line.to.Y, pos.Z), math.random(2, 5), math.random(3, 7), math.random() < 0.3 and 1 or 0, 1, 1 + math.random() * 0.6)
			end
		elseif state == "back" then
			local k = math.min(1, t / C.REEL_BACK)
			local from = line.backFrom or pos
			pos = from:Lerp(home, k * k * (3 - 2 * k)) + Vector3.new(0, math.sin(math.pi * k) * 1.2, 0)
			slackLen = line.slack and (1 - k) * 1.5 or 0.2
			if p == player and mine.state ~= "cast" then
				mine.reeling = 1
			end
			if k >= 1 then
				setState(line, "idle")
			end
		elseif state == "catch" then
			-- (out of the water on an arc to just under the tip; hangs there; then into the bag)
			local k = math.min(1, t / C.CATCH_FLY)
			local from = line.backFrom or pos
			pos = from:Lerp(home, k * k * (3 - 2 * k)) + Vector3.new(0, math.sin(math.pi * k) * 2.5, 0)
			if t > C.CATCH_FLY + C.CATCH_SHOW then
				if line.fish then
					line.fish:Destroy()
					line.fish = nil
				end
				setState(line, "idle")
			end
		end
		line.pos = pos
		if line.dripUntil and now < line.dripUntil and now >= (line.drip or 0) then
			line.drip = now + 0.06
			SPLASH.emit(SPLASH.drip, CFrame.new(pos - Vector3.new(0, line.float.Size.Y * 0.5 + (line.fish and line.fish.Size.Y or 0), 0)), 1)
		end
		-- home: the user's line + hook on the rod; out: the hook copy and the line from the tip
		local out = line.state ~= "idle"
		showOnRod(p, not out)
		line.float.LocalTransparencyModifier = out and 0 or 1
		line.rope.Enabled = out
		line.bobber:PivotTo(CFrame.new(pos))
		if line.fish then
			local hang = pos - Vector3.new(0, line.float.Size.Y * 0.5 + line.fish.Size.Y * 0.5, 0)
			line.fish.CFrame = CFrame.new(hang) * CFrame.Angles(math.rad(90), now * 2 % (math.pi * 2), 0)
		end
		line.start.CFrame = CFrame.new(tip)
		local sag = line.sag or slackLen
		line.sag = sag + (slackLen - sag) * math.min(1, dt * (slackLen < sag and 10 or 2.5))
		if out then
			local a1 = line.rope.Attachment1
			local v = a1.WorldPosition - tip
			local drop = Vector3.new(0, -4 / 3 * math.sqrt(3 * v.Magnitude * line.sag / 8), 0)
			local floor = math.min(tip.Y, a1.WorldPosition.Y)
			if (line.state == "wait" or line.state == "fight") and line.to then
				floor = math.max(floor, line.to.Y + 0.1)
			end
			local p1, p2 = tip + v / 3 + drop, tip + v * 2 / 3 + drop
			p1 = Vector3.new(p1.X, math.max(p1.Y, floor), p1.Z)
			p2 = Vector3.new(p2.X, math.max(p2.Y, floor), p2.Z)
			local c0, c1 = p1 - tip, a1.WorldPosition - p2
			if c0.Magnitude > 1e-3 and c1.Magnitude > 1e-3 then
				line.rope.Attachment0.WorldCFrame = axisAt(tip, c0.Unit)
				a1.WorldCFrame = axisAt(a1.WorldPosition, c1.Unit)
				line.rope.CurveSize0, line.rope.CurveSize1 = c0.Magnitude, c1.Magnitude
			end
			local cam = workspace.CurrentCamera
			local px = 2 * math.tan(math.rad(cam.FieldOfView) / 2) / cam.ViewportSize.Y * C.LINE_PX
			line.rope.Width0 = (tip - cam.CFrame.Position).Magnitude * px
			line.rope.Width1 = (a1.WorldPosition - cam.CFrame.Position).Magnitude * px
		end
	end
end)
