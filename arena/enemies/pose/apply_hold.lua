-- Gives the soldier in the place the hold from SoldierAnim (idle pose) and the gun its size.
-- Run in edit mode after build_soldier_v3.lua or after changing POSE. Works on ServerStorage.Enemies.Soldier and workspace.SoldierPreview.
-- The numbers are read from the script itself, so there is only one place to change them. GUN_SCALE, WHICH ("idle" or "aim"), ONLY (list of models) and SRC can be set as locals in front (photos).
local GUN_SCALE = GUN_SCALE or 0.902
local WHICH = WHICH or "idle"
local CF = CFrame.new
local src = SRC or game.StarterPlayer.StarterPlayerScripts.SoldierAnim.Source
local function read(block, name)
	local s = block:match("[%s]" .. name .. " = CF%(([^)]*)%)")
	local n = {}
	for v in s:gmatch("[^,%s]+") do
		n[#n + 1] = tonumber(v)
	end
	return CF(table.unpack(n))
end
local block = src:match("\n\t" .. WHICH .. " = (%b{})")
local P = {}
for _, n in ipairs({ "rs", "ls", "neck", "root", "gun" }) do
	P[n] = read(block, n)
end
local HIP_R, HIP_L = read("\n" .. src:match("local HIP_R[^\n]*"):sub(6), "HIP_R"), read("\n" .. src:match("local HIP_L[^\n]*"):sub(6), "HIP_L")

local function apply(m)
	local hrp, t = m.HumanoidRootPart, m.Torso
	local ak = m.AKM
	local handle = ak.PrimaryPart
	-- the gun: loosen its parts, scale, fasten again
	if math.abs(ak:GetScale() - GUN_SCALE) > 1e-4 then
		for _, w in ipairs(ak:GetDescendants()) do
			if w:IsA("WeldConstraint") then
				w:Destroy()
			end
		end
		ak:ScaleTo(GUN_SCALE)
		for _, p in ipairs(ak:GetDescendants()) do
			if p:IsA("BasePart") and p ~= handle then
				local w = Instance.new("WeldConstraint")
				w.Part0 = handle
				w.Part1 = p
				w.Parent = p
			end
		end
	end
	local grip
	for _, w in ipairs(handle:GetChildren()) do
		if w:IsA("Weld") and w.Part0 == m["Right Arm"] then
			grip = w
		end
	end
	local inv = P.root:Inverse()
	local joints = {
		{ hrp.RootJoint, P.root },
		{ t.Neck, P.neck },
		{ t["Right Shoulder"], P.rs },
		{ t["Left Shoulder"], P.ls },
		{ t["Right Hip"], inv * HIP_R },
		{ t["Left Hip"], inv * HIP_L },
	}
	for _, j in ipairs(joints) do
		j[1].C0, j[1].C1 = j[2], CFrame.identity
		j[1].Part1.CFrame = j[1].Part0.CFrame * j[2]
	end
	-- clothes and hair follow their part
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Weld") and d ~= grip and d.Part0 and d.Part1 and not d:IsDescendantOf(ak) then
			d.Part1.CFrame = d.Part0.CFrame * d.C0 * d.C1:Inverse()
		end
	end
	grip.C0, grip.C1 = P.gun, CFrame.identity
	local to = m["Right Arm"].CFrame * P.gun
	ak:PivotTo(to * handle.CFrame:ToObjectSpace(ak:GetPivot()))
	local worst = 0
	for _, w in ipairs(m:GetDescendants()) do
		if w:IsA("JointInstance") and w.Part0 and w.Part1 then
			worst = math.max(worst, ((w.Part0.CFrame * w.C0).Position - (w.Part1.CFrame * w.C1).Position).Magnitude)
		end
	end
	local tip = m:FindFirstChild("MuzzleTip", true)
	return string.format("%s: gun %.3f, joints off by %.4f, muzzle %.2f studs from the grip", m:GetFullName(), ak:GetScale(), worst, tip and (tip.WorldPosition - handle.Position).Magnitude or -1)
end
local out = {}
for _, m in ipairs(ONLY or { game.ServerStorage.Enemies.Soldier, workspace.SoldierPreview }) do
	out[#out + 1] = apply(m)
end
return table.concat(out, "\n")
