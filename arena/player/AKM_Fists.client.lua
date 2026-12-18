local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local SKIN = Color3.fromRGB(234, 184, 146)
local SIZE = Vector3.new(0.348, 2.157, 0.361)
local LEN = SIZE.Y

local POSE = {
	R = { fist = Vector3.new(0.6, -0.62, -1.5), dir = Vector3.new(0.42, -0.95, 1.15), roll = -18 },
	L = { fist = Vector3.new(-0.56, -0.56, -1.62), dir = Vector3.new(-0.45, -0.95, 1.1), roll = 18 },
}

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
	m.Scale = Vector3.new(SIZE.X, SIZE.Y / 2, SIZE.Z)
	m.Parent = p
	return p
end

local folder = Instance.new("Folder")
folder.Name = "AKM_Fists"
local armR, armL = makeArm("AKM_RightArm"), makeArm("AKM_LeftArm")
armR.Parent, armL.Parent = folder, folder
folder.Parent = camera

local S = { t = 0, bob = 0, bobA = 0, run = 0, crouch = 0, swX = 0, swY = 0, sX = 0, sY = 0, last = nil, jy = 0, jv = 0, air = false, fall = 0, hideAt = nil, showAt = os.clock(), from = 1, out = 1 }
local LOWER_T, RAISE_T, LAG = 0.17, 0.32, 0.035

local function place(part, cf, base, extra)
	local fist = cf * CFrame.new(base.fist + extra)
	local dir = cf:VectorToWorldSpace(base.dir.Unit)
	local center = fist.Position + dir * (LEN / 2)
	local right = cf.RightVector
	right = (right - dir * right:Dot(dir)).Unit
	part.CFrame = CFrame.fromMatrix(center, right, dir) * CFrame.Angles(0, math.rad(base.roll), 0)
end

player.CharacterAdded:Connect(function()
	S.from = 1
	if player:GetAttribute("Holding") then
		S.hideAt = os.clock() - 1
	else
		S.hideAt, S.showAt = nil, os.clock()
	end
end)
player:GetAttributeChangedSignal("Holding"):Connect(function()
	S.from = S.out
	if player:GetAttribute("Holding") then
		S.hideAt = os.clock()
	else
		S.hideAt, S.showAt = nil, os.clock()
		S.from = math.min(S.from, 0.6)
	end
end)

local function outAmount(now, lag)
	if S.hideAt then
		local u = math.clamp((now - S.hideAt - lag) / LOWER_T, 0, 1)
		return S.from + (1 - S.from) * u * u
	end
	local u = math.clamp((now - S.showAt - lag) / RAISE_T, 0, 1)
	return S.from * (1 - u) * (1 - u)
end
local function outCF(cam, o)
	return cam * CFrame.new(0.05 * o, -1.05 * o, 0.12 * o) * CFrame.Angles(math.rad(-22 * o), 0, math.rad(-6 * o))
end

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
	local outR, outL = outAmount(now, 0), outAmount(now, LAG)
	S.out = outR
	if not (hum and root and hum.Health > 0) or (S.hideAt and math.min(outR, outL) >= 1) then
		folder.Parent = nil
		return
	end
	folder.Parent = camera
	local cam = camera.CFrame
	S.t += dt

	local vel = root.AssemblyLinearVelocity
	local planar = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	local moving = grounded and planar > 1
	local sprint = c:GetAttribute("Sprinting") == true or hum.WalkSpeed >= 22
	S.bobA += ((moving and bobAmp(planar) or 0) - S.bobA) * math.min(1, dt * 8)
	S.bob += dt * stepRate(planar)
	S.run += (((sprint and moving) and 1 or 0) - S.run) * math.min(1, dt * 7)
	S.crouch += ((player:GetAttribute("Crouch") and 1 or 0) - S.crouch) * math.min(1, dt * 8)

	if not grounded then
		S.air = true
		S.fall = math.max(S.fall, -vel.Y)
	elseif S.air then
		S.air = false
		S.jv -= math.clamp(S.fall / 40, 0.25, 1.6) * 0.4
		S.fall = 0
	end
	local jt = grounded and 0 or math.clamp(-vel.Y * 0.0015, -0.022, 0.03)
	S.jv += ((jt - S.jy) * 140 - S.jv * 13) * math.min(dt, 1 / 30)
	S.jy += S.jv * math.min(dt, 1 / 30)

	if S.last then
		local d = S.last:ToObjectSpace(cam)
		local rx, ry = d:ToEulerAnglesYXZ()
		S.swX = math.clamp(S.swX + ry * 0.12, -0.05, 0.05)
		S.swY = math.clamp(S.swY - rx * 0.12, -0.05, 0.05)
	end
	S.last = cam
	S.swX += (-S.swX) * math.min(1, dt * 6)
	S.swY += (-S.swY) * math.min(1, dt * 6)
	S.sX += (S.swX - S.sX) * math.min(1, dt * 10)
	S.sY += (S.swY - S.sY) * math.min(1, dt * 10)

	local breathe = math.sin(S.t * 1.7) * 0.012
	local a = S.bobA
	local bx = math.sin(S.bob) * 0.0025 * a
	local by = (math.cos(2 * S.bob) - 1) * 0.5 * 0.013 * a
	local drop = -0.18 * S.run - 0.06 * S.crouch
	local common = Vector3.new(bx - S.sX, by + breathe + drop + S.sY + S.jy, 0.12 * S.run - S.jy * 0.4)
	place(armR, outCF(cam, outR), POSE.R, common)
	place(armL, outCF(cam, outL), POSE.L, common + Vector3.new(0, math.sin(S.t * 1.7 + 1) * 0.006, 0))
end)
