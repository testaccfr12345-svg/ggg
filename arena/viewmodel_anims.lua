local HttpService = game:GetService("HttpService")
local M = workspace.AKM_Viewmodel
local root = M.HumanoidRootPart
local gun = M.Gun
local J = { Gun = root.Gun, Mag = gun.Mag, LeftArm = gun.LeftArm, RightArm = gun.RightArm }
local anchorInv = gun.Anchor.CFrame:Inverse()
local leftRest = gun.LeftGrip.Position + Vector3.new(0.063, -0.132, 0.335)
local boltPos = gun.Bolt.Position
local magC0 = J.Mag.C0
local RSH = Vector3.new(1.1, -3.0, 0.3)
local LSH = Vector3.new(0.295, -1.015, -0.55)
local armLen = M.LeftArm.Size.Y
local R = math.rad

local function P(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.fromEulerAnglesYXZ(R(rx), R(ry), R(rz))
end
local function K(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(R(rx or 0), R(ry or 0), R(rz or 0))
end
local HIP = CFrame.new(0.42, -0.66, -0.95) * CFrame.Angles(R(3), R(8), R(-2))
local REST_MAG = CFrame.new()

local function armWorldCam(handCam, shoulderCam)
	local dir = (shoulderCam - handCam).Unit
	local right = Vector3.xAxis
	right = (right - dir * right:Dot(dir)).Unit
	return CFrame.fromMatrix(handCam + dir * (armLen / 2 - 0.12), right, -dir)
end

local function solve(key)
	local anchorPose = key.gun or HIP
	local gunCam = anchorPose * anchorInv
	local out = {}
	local tGun = J.Gun.C0:Inverse() * gunCam
	out.Gun = tGun
	local magOff = key.mag or REST_MAG
	local magGun = CFrame.new(magC0.Position) * magOff * (magC0 - magC0.Position)
	out.Mag = magC0:Inverse() * magGun
	local magPosGun = magGun.Position
	local handGun
	if key.hand == "mag" then
		handGun = magPosGun + Vector3.new(-0.02, -0.17, 0.02)
	elseif key.hand == "bolt" then
		handGun = boltPos + Vector3.new(0.06, 0.02, 0)
	elseif key.hand == "boltBack" then
		handGun = boltPos + Vector3.new(0.06, 0.02, 0.17)
	elseif typeof(key.hand) == "Vector3" then
		handGun = key.hand
	else
		handGun = leftRest
	end
	local lsh = LSH + (key.lsh or Vector3.zero)
	local leftCam = armWorldCam(gunCam:PointToWorldSpace(handGun), lsh)
	out.LeftArm = J.LeftArm.C0:Inverse() * (gunCam:Inverse() * leftCam)
	local rightHandGun = (CFrame.Angles(R(-15), 0, 0)).Position
	local rightCam = armWorldCam(gunCam:PointToWorldSpace(rightHandGun), RSH + (key.rsh or Vector3.zero))
	out.RightArm = J.RightArm.C0:Inverse() * (gunCam:Inverse() * rightCam)
	return out
end

local function enc(cf)
	local x, y, z = cf:ToEulerAnglesXYZ()
	local p = cf.Position
	local function r(v) return math.floor(v * 10000 + 0.5) / 10000 end
	return { r(p.X), r(p.Y), r(p.Z) }, { r(math.deg(x)), r(math.deg(y)), r(math.deg(z)) }
end

local T_UP = P(0.1, -0.7, -1.6, 45, 70, 0)
local function up(dx, dy, dz, rx, ry, rz)
	return P(0.1 + dx, -0.7 + dy, -1.6 + dz, 45 + rx, 70 + ry, rz)
end
local MAG_ROCK = K(0, -0.04, -0.03, -14)
local MAG_OUT = K(-0.04, -0.4, 0.04, -20, 0, 10)
local MAG_GONE = K(-0.5, -2.2, 0.6, -50, 0, 35)
local MAG_LOW = K(-0.22, -0.95, 0.22, -32, 0, 16)
local MAG_HOOK = K(0, -0.16, -0.07, -24)
local MAG_SEAT_OVR = K(0, 0.01, 0, 2)
local DOWN = Vector3.new(-0.6, -2.4, 0.7)

local INSERT = {
	{ f = 0, e = "Smooth" },
	{ f = 8, e = "EaseOut", gun = HIP * K(0.01, -0.02, 0.02, -2, 1, 1), hand = Vector3.new(leftRest.X - 0.02, leftRest.Y - 0.05, leftRest.Z) },
	{ f = 22, e = "EaseOut", gun = up(-0.01, 0.015, 0, 3, -2, -2), hand = "mag" },
	{ f = 28, e = "Smooth", gun = T_UP, hand = "mag" },
	{ f = 33, e = "Snappy", gun = up(0, 0.012, 0, 2.5, 0, -1.5), hand = "mag", mag = MAG_ROCK },
	{ f = 44, e = "EaseIn", gun = up(0.005, 0.02, 0, 3, 0.5, -1), hand = "mag", mag = MAG_OUT },
	{ f = 56, e = "Smooth", gun = up(0, 0.005, 0, 0.5, 0, 0), hand = "magGone", mag = MAG_GONE, lsh = Vector3.new(-0.4, -0.6, 0.3) },
	{ f = 70, e = "EaseOut", gun = up(-0.008, -0.006, 0, -1, 1, 1), hand = "magGone", mag = MAG_GONE, lsh = Vector3.new(-0.4, -0.6, 0.3) },
	{ f = 82, e = "Smooth", gun = up(-0.004, -0.004, 0, -0.5, 0, 0.5), hand = "mag", mag = MAG_LOW },
	{ f = 90, e = "EaseIn", gun = up(0, -0.008, 0, -1.2, 0, 0), hand = "mag", mag = MAG_HOOK },
	{ f = 94, e = "Snappy", gun = up(0, 0.025, 0.01, 4, -1, -2), hand = "mag", mag = MAG_SEAT_OVR },
	{ f = 99, e = "Smooth", gun = up(0, 0.008, 0, 1, 0, -0.5), hand = "mag", mag = REST_MAG },
}
for _, k in ipairs(INSERT) do
	if k.hand == "magGone" then k.hand = nil k.handGone = true end
end

local STYLE = {
	Smooth = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.InOut },
	EaseOut = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.Out },
	Snappy = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.Out },
	EaseIn = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.In },
	Linear = { Enum.PoseEasingStyle.Linear, Enum.PoseEasingDirection.In },
}
local saves = M:FindFirstChild("AnimSaves") or Instance.new("Folder")
saves.Name = "AnimSaves"
saves.Parent = M
local function build(name, tail, markers)
	local keys = {}
	for _, k in ipairs(INSERT) do table.insert(keys, k) end
	for _, k in ipairs(tail) do table.insert(keys, k) end
	local old = saves:FindFirstChild(name) if old then old:Destroy() end
	local kfs = Instance.new("KeyframeSequence")
	kfs.Name = name
	kfs.Loop = false
	kfs.Priority = Enum.AnimationPriority.Action
	for i, k in ipairs(keys) do
		local kk = table.clone(k)
		if kk.handGone then
			local magGun = CFrame.new(magC0.Position) * (kk.mag or REST_MAG) * (magC0 - magC0.Position)
			kk.hand = magGun.Position + Vector3.new(-0.02, -0.17, 0.02)
		end
		local s = solve(kk)
		local nextE = keys[i + 1] and keys[i + 1].e or "Smooth"
		local st = STYLE[nextE]
		local kf = Instance.new("Keyframe")
		kf.Time = k.f / 60
		local function pose(n, cf, parent)
			local p = Instance.new("Pose")
			p.Name = n
			p.CFrame = cf
			p.EasingStyle = st[1]
			p.EasingDirection = st[2]
			p.Weight = 1
			p.Parent = parent
			return p
		end
		local pr = pose("HumanoidRootPart", CFrame.new(), kf)
		local pg = pose("Gun", s.Gun, pr)
		pose("Mag", s.Mag, pg)
		pose("LeftArm", s.LeftArm, pg)
		pose("RightArm", s.RightArm, pg)
		for _, m in ipairs(markers) do
			if m[1] == k.f then
				local mk = Instance.new("KeyframeMarker")
				mk.Name = m[2]
				mk.Parent = kf
			end
		end
		kf.Parent = kfs
	end
	kfs.Parent = saves
	return #keys
end

local tactical = build("ReloadTactical", {
	{ f = 106, e = "Smooth", gun = up(0.01, -0.01, 0, -2, 2, 2), hand = Vector3.new(leftRest.X - 0.05, leftRest.Y - 0.1, leftRest.Z + 0.1) },
	{ f = 120, e = "EaseOut", gun = HIP * K(0, 0.012, 0, 1.5, -0.5, -0.5) },
	{ f = 128, e = "Smooth", gun = HIP * K(0, -0.004, 0, -0.4, 0, 0) },
	{ f = 134, e = "Smooth" },
}, { { 33, "MagOut" }, { 94, "MagIn" }, { 99, "Refill" } })

local B_RACK = P(0, -0.8, -1.15, 25, 5, 70)
local empty = build("ReloadEmpty", {
	{ f = 108, e = "Smooth", gun = P(0.02, -0.78, -1.2, 27, 6, 66), hand = Vector3.new(boltPos.X + 0.1, boltPos.Y + 0.1, boltPos.Z - 0.15), lsh = Vector3.new(0.3, 0.4, 0) },
	{ f = 118, e = "EaseOut", gun = B_RACK, hand = "bolt", lsh = Vector3.new(0.3, 0.4, 0) },
	{ f = 122, e = "EaseIn", gun = P(0, -0.8, -1.15, 25.5, 5, 70.5), hand = "bolt", lsh = Vector3.new(0.3, 0.4, 0) },
	{ f = 127, e = "Snappy", gun = P(0.01, -0.78, -1.1, 22, 5, 73), hand = "boltBack", lsh = Vector3.new(0.3, 0.4, 0.1) },
	{ f = 131, e = "Snappy", gun = P(-0.01, -0.82, -1.22, 30, 5, 66), hand = Vector3.new(boltPos.X + 0.12, boltPos.Y + 0.12, boltPos.Z + 0.12), lsh = Vector3.new(0.3, 0.4, 0) },
	{ f = 136, e = "Smooth", gun = P(0, -0.8, -1.17, 26, 5, 69), hand = Vector3.new(boltPos.X + 0.18, boltPos.Y + 0.2, boltPos.Z + 0.05), lsh = Vector3.new(0.3, 0.4, 0) },
	{ f = 150, e = "Smooth", gun = P(0.05, -0.62, -1.4, 52, 20, 18), hand = Vector3.new(leftRest.X - 0.05, leftRest.Y - 0.15, leftRest.Z + 0.15) },
	{ f = 164, e = "EaseOut", gun = HIP * K(0, 0.012, 0, 1.5, -0.5, -0.5) },
	{ f = 172, e = "Smooth", gun = HIP * K(0, -0.004, 0, -0.4, 0, 0) },
	{ f = 178, e = "Smooth" },
}, { { 33, "MagOut" }, { 94, "MagIn" }, { 99, "Refill" }, { 122, "BoltPull" }, { 127, "BoltRelease" } })

return "anims", tactical, empty
