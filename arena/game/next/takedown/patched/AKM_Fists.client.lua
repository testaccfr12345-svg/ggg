local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("GunMotion"))
local Control = require(game:GetService("ReplicatedStorage"):WaitForChild("Control"))
local Arms = require(game:GetService("ReplicatedStorage"):WaitForChild("Arms")) -- Arms.rest: where my hands are, a takedown starts and ends exactly there

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local SKIN = Color3.fromRGB(234, 184, 146)
local SIZE = Vector3.new(0.348, 2.157, 0.361)
local HALF = SIZE.Y / 2
local V3, ZERO = Vector3.new, Vector3.zero

local function makeArm(name)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = SIZE
	p.Color = SKIN
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = "rbxasset://fonts/leftarm.mesh"
	m.Name = "Mesh"
	m.Scale = V3(SIZE.X, SIZE.Y / 2, SIZE.Z)
	m.Parent = p
	return p
end

local folder = Instance.new("Folder")
folder.Name = "AKM_Fists"

-- one hand = its own rest pose, its own breathing and its own timing, so left and right never move as twins
local function makeHand(name, fist, dir, roll, seed, first)
	local part = makeArm(name)
	part.Parent = folder
	dir = dir.Unit
	local right = (Vector3.xAxis - dir * dir.X).Unit
	local rest = CFrame.fromMatrix(fist + dir * HALF, right, dir) * CFrame.Angles(0, math.rad(roll), 0)
	return {
		part = part, shown = 1, fist = fist, rest = rest, elbow = fist + dir * (HALF * 2.4), first = first,
		life = Motion.life({ seed = seed, breathY = 0.011, breathRot = ZERO, driftRot = ZERO, drift = V3(0.006, 0.006, 0.006), lag = 0.13, lagMax = 0.05, lagPos = 0.9, strafeRoll = 0, carryRot = ZERO }),
		draw = Motion.draw(V3(fist.X > 0 and 0.05 or -0.05, -1.05, 0.16), ZERO, { y = { 0, 2.0, 0.68 }, x = { 0.03, 1.8, 0.8 }, z = { 0.05, 1.7, 0.66 } }),
	}
end
local R = makeHand("AKM_RightArm", V3(0.6, -0.62, -1.5), V3(0.42, -0.95, 1.15), -18, 11, 0)
local L = makeHand("AKM_LeftArm", V3(-0.56, -0.56, -1.62), V3(-0.45, -0.95, 1.1), 18, 23, 0.045)
folder.Parent = camera

local S = { bob = 0, bobA = 0, crouch = 0, hideAt = nil, ready = Motion.num(), near = 1, mine = true }
R.lift, L.lift = V3(0.06, 0.12, -0.14), V3(-0.04, 0.14, -0.16) -- somebody can be grabbed: the hands come up a little, without a word
R.roll, L.roll = -18, 18
local LOWER_T, LAG = 0.19, 0.035

local function raise(now)
	S.hideAt = nil
	if not folder.Parent then -- they are out of the picture: a fresh start from below, whatever the clock did in between
		R.draw:hide()
		L.draw:hide()
	end
	R.draw:up(now + R.first)
	L.draw:up(now + L.first)
end
local function lower(now)
	if not folder.Parent then -- out of the picture already: nothing to put down
		S.hideAt = now - 1
		return
	end
	S.hideAt = now
	R.draw:down(now, LOWER_T)
	L.draw:down(now + LAG, LOWER_T)
end
raise(os.clock())
player.CharacterAdded:Connect(function()
	R.draw:hide()
	L.draw:hide()
	if player:GetAttribute("Holding") then
		S.hideAt = os.clock() - 1
	else
		raise(os.clock())
	end
end)
player:GetAttributeChangedSignal("Holding"):Connect(function()
	if player:GetAttribute("Holding") then
		lower(os.clock())
	elseif Control.free("arms") then
		raise(os.clock())
	end
end)
Control.onChange(function(thing, who) -- a takedown is over. With bare hands they are simply there again, a gun that was put away comes back first
	if thing == "arms" and who == "play" and S.hideAt then
		task.delay(0.12, function()
			if Control.free("arms") and not player:GetAttribute("Holding") then
				raise(os.clock())
			end
		end)
	end
end)

local function bobAmp(v)
	if v <= 12 then
		return v / 12
	end
	return math.max(0.7, 1 - (v - 12) / 8 * 0.3)
end
local function stepRate(v)
	local st = v <= 6 and 1.4 * v / 6 or (v <= 12 and 1.4 + (v - 6) / 12 or 1.9 + (v - 12) * 0.1)
	return st * math.pi
end
RunService:BindToRenderStep("AKM_Fists", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	if not (hum and root and hum.Health > 0) or (S.hideAt and now - S.hideAt > LOWER_T + LAG) then
		folder.Parent = nil
		return
	end
	local mine = Control.free("arms")
	if mine and not S.mine then
		Arms.pose("play", nil, nil) -- the arms of the takedown go in the same frame in which these come
	end
	S.mine = mine
	folder.Parent = mine and camera or nil
	local cam = camera.CFrame
	local ready = Motion.spring(S.ready, mine and Arms.ready or 0, 2.4, 0.8, dt)
	local near = mine and Arms.near or 1
	S.near = math.min(near, S.near + (near - S.near) * (1 - math.exp(-dt * 16))) -- right behind his back: smaller and nearer, on the screen it is the same. Nearer at once, back slowly
	local vel = root.AssemblyLinearVelocity
	local planar = V3(vel.X, 0, vel.Z).Magnitude
	local moving = hum.FloorMaterial ~= Enum.Material.Air and planar > 1
	S.bobA += ((moving and bobAmp(planar) or 0) - S.bobA) * (1 - math.exp(-dt * 8))
	S.bob += dt * stepRate(planar)
	S.crouch += ((player:GetAttribute("Crouch") and 1 or 0) - S.crouch) * (1 - math.exp(-dt * 8))
	for i, h in ipairs({ R, L }) do
		local ph = S.bob - (i - 1) * 0.35 -- the left hand follows the step a moment later
		local step = V3(math.sin(ph) * 0.0025, (math.cos(2 * ph) - 1) * 0.5 * 0.013, 0) * S.bobA
		local p = h.life:step(dt, cam, root, hum, 1)
		local d = h.draw:step(now, dt)
		local fist = h.fist + p + step + d + V3(0, -0.06 * S.crouch, 0) + h.lift * ready
		local arm = Motion.arm(h.rest, -HALF, h.elbow, V3(d.X, d.Y * 0.35, d.Z) + p * 0.3 + h.lift * (0.5 * ready), fist)
		h.part.CFrame = cam * (arm.Rotation + arm.Position * S.near)
		if math.abs(h.shown - S.near) > 0.002 then
			h.shown = S.near
			h.part.Mesh.Scale = V3(SIZE.X, SIZE.Y / 2, SIZE.Z) * S.near
		end
		Arms.rest[i == 1 and "R" or "L"] = { arm * V3(0, -HALF, 0), arm * V3(0, HALF, 0), h.roll }
	end
end)
