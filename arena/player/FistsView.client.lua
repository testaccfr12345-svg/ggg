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
folder.Name = "FistsView"
local armR, armL = makeArm("RightArm"), makeArm("LeftArm")
armR.Parent, armL.Parent = folder, folder
folder.Parent = camera

local S = { t = 0, bob = 0, bobA = 0, run = 0, crouch = 0, raise = 1, swX = 0, swY = 0, last = nil }

local function place(part, cf, base, extra)
	local fist = cf * CFrame.new(base.fist + extra)
	local dir = cf:VectorToWorldSpace(base.dir.Unit)
	local center = fist.Position + dir * (LEN / 2)
	local right = cf.RightVector
	right = (right - dir * right:Dot(dir)).Unit
	part.CFrame = CFrame.fromMatrix(center, right, dir) * CFrame.Angles(0, math.rad(base.roll), 0)
end

player.CharacterAdded:Connect(function() S.raise = 1 end)

RunService:BindToRenderStep("FistsView", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local show = hum and root and hum.Health > 0 and not player:GetAttribute("Holding")
	if not show then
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
	S.bobA += ((moving and math.min(planar / 16, 1.5) or 0) - S.bobA) * math.min(1, dt * 8)
	S.bob += dt * planar * 0.55
	S.run += (((sprint and moving) and 1 or 0) - S.run) * math.min(1, dt * 7)
	S.crouch += ((player:GetAttribute("Crouch") and 1 or 0) - S.crouch) * math.min(1, dt * 8)
	S.raise = math.max(0, S.raise - dt * 2.2)

	if S.last then
		local d = S.last:ToObjectSpace(cam)
		local rx, ry = d:ToEulerAnglesYXZ()
		S.swX = math.clamp(S.swX + ry * 0.35, -0.12, 0.12)
		S.swY = math.clamp(S.swY - rx * 0.35, -0.12, 0.12)
	end
	S.last = cam
	S.swX += (-S.swX) * math.min(1, dt * 9)
	S.swY += (-S.swY) * math.min(1, dt * 9)

	local breathe = math.sin(S.t * 1.7) * 0.012
	local a = S.bobA * (1 - S.run * 0.6)
	local bx = math.sin(S.bob) * 0.03 * a
	local by = -math.abs(math.cos(S.bob)) * 0.035 * a
	local pump = math.sin(S.bob * 1) * 0.28 * S.run
	local drop = -0.3 * S.run - 0.06 * S.crouch - 1.4 * (S.raise * S.raise)
	local common = Vector3.new(bx - S.swX, by + breathe + drop + S.swY, 0)
	place(armR, cam, POSE.R, common + Vector3.new(0, pump * 0.35, -pump))
	place(armL, cam, POSE.L, common + Vector3.new(0, -pump * 0.35, pump) + Vector3.new(0, math.sin(S.t * 1.7 + 1) * 0.006, 0))
end)
