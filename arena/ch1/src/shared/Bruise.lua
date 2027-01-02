-- THE HIT: what my fists leave in his face (ReplicatedStorage.Bruise, client, called by Duel). Owner, 29 Dec 2026: "add a lil blood to his face so it doesn't feel like nothing happens".
--   Bruise.hit(model, name, strong)     a clean blow to the head: name = "jab" "cross" "hookL" "hookR" "heavy"
-- Small on purpose: swollen spots, one cut over the eye, a thin line under the nose. Made of plain parts, nothing is uploaded. GameRules.Blood = false: only the bruises.
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Bruise = {}
local rules = RS:FindFirstChild("GameRules")
local BLOOD = not (rules and require(rules).Blood == false)

local R = 0.6 -- the round head, studs from its middle
local SPOT, RED = Color3.fromRGB(122, 44, 52), Color3.fromRGB(116, 12, 14)
-- side of the face (his left = +1), degrees around the head, height, size, colour, how clear, blood
local MARKS = {
	eyeL = { 27, 0.05, Vector3.new(0.27, 0.13, 0.03), SPOT, 0.45 },
	eyeR = { -27, 0.05, Vector3.new(0.27, 0.13, 0.03), SPOT, 0.45 },
	cheekL = { 38, -0.13, Vector3.new(0.25, 0.2, 0.05), SPOT, 0.4 },
	cheekR = { -38, -0.13, Vector3.new(0.25, 0.2, 0.05), SPOT, 0.4 },
	nose = { 4, -0.12, Vector3.new(0.045, 0.17, 0.03), RED, 0.05, true },
	cut = { -22, 0.33, Vector3.new(0.17, 0.035, 0.035), RED, 0.05, true },
	drip = { -29, 0.2, Vector3.new(0.035, 0.24, 0.028), RED, 0.1, true },
	lip = { 11, -0.3, Vector3.new(0.12, 0.035, 0.035), RED, 0.05, true },
}
local ORDER = { "cheek", "nose", "eye", "cut", "lip", "drip", "cheek", "eye" } -- one more with every clean blow. cheek and eye: on the side the blow came from
local count = setmetatable({}, { __mode = "k" })

local function put(head, name)
	if head:FindFirstChild("Mark_" .. name) then
		return
	end
	local m = MARKS[name]
	if m[6] and not BLOOD then
		return
	end
	local k = head.Size.Y / 1.2
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = "Mark_" .. name, m[3] * k, m[4], Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.Transparency = 1
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = p
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = head, p
	w.C0 = CFrame.Angles(0, math.rad(m[1]), 0) * CFrame.new(0, m[2] * k, -R * k)
	w.Parent = p
	p.Parent = head
	TweenService:Create(p, TweenInfo.new(m[6] and 0.12 or 0.5), { Transparency = m[5] }):Play()
end
function Bruise.hit(model, name, strong)
	local head = model and model:FindFirstChild("Head")
	if not head then
		return
	end
	local left = name == "cross" or name == "hookR" or name == "heavy" -- my right hand meets his left side
	for _ = 1, strong and 2 or 1 do
		local n = (count[model] or 0) + 1
		count[model] = n
		local mark = ORDER[(n - 1) % #ORDER + 1]
		if mark == "cheek" or mark == "eye" then
			mark ..= left and "L" or "R"
		end
		put(head, mark)
	end
end
return Bruise
