-- only for film tests: simple block people for everybody of the film who is not in RS.People yet
local RS = game:GetService("ReplicatedStorage")
local people = K.folder(RS, "People")
local V, CF = Vector3.new, CFrame.new
local function c(r, g, b) return Color3.fromRGB(r, g, b) end
local LOOK = { -- skin, top, legs, boots, sleeve length
	MARCO = { c(210, 158, 122), c(58, 78, 102), c(58, 78, 102), c(64, 46, 34), 0.95 }, VARGO = { c(150, 102, 72), c(34, 32, 34), c(98, 98, 104), c(30, 26, 26), 1.62, c(238, 234, 224) },
	BIGMAN = { c(168, 118, 88), c(30, 29, 31), c(48, 48, 50), c(26, 24, 24), 1.7 }, BODYGUARD = { c(176, 124, 90), c(30, 30, 34), c(44, 44, 50), c(74, 46, 30), 1.05 }, YOU = { c(234, 184, 146), c(44, 46, 52), c(52, 66, 104), c(40, 34, 32), 0.95 },
	ELENA = { c(196, 148, 118), c(66, 66, 72), c(40, 40, 46), c(32, 28, 28), 1.7 },
}
for who, l in LOOK do
	if not people:FindFirstChild(who) then
		local m = Instance.new("Model")
		m.Name = who
		local function p(name, size, cf, color, to)
			local x = Instance.new("Part")
			x.Name, x.Size, x.CFrame, x.Color, x.Material = name, size, cf, color, Enum.Material.SmoothPlastic
			x.TopSurface, x.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			x.CanCollide = false
			x.Parent = m
			if to then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1, w.Parent = to, x, x
			end
			return x
		end
		p("HumanoidRootPart", V(2, 2, 1), CF(0, 3, 0), l[1]).Transparency = 1
		local torso = p("Torso", V(2, 2, 1), CF(0, 3, 0), l[2])
		local head = p("Head", V(1.2, 1.2, 1.2), CF(0, 4.5, 0), l[1])
		head.Shape = Enum.PartType.Cylinder
		head.CFrame = CF(0, 4.5, 0)
		local mesh = Instance.new("SpecialMesh") mesh.MeshType = Enum.MeshType.Head mesh.Scale = V(1.25, 1.25, 1.25) mesh.Parent = head
		head.Size, head.Shape = V(2, 1, 1), Enum.PartType.Block
		for _, s in { { "Right Arm", 1.5 }, { "Left Arm", -1.5 } } do
			local a = p(s[1], V(1, 2, 1), CF(s[2], 3, 0), l[1])
			p("Sleeve", V(1.06, l[5], 1.06), CF(s[2], 4.02 - l[5] / 2, 0), l[6] or l[2], a)
		end
		for _, s in { { "Right Leg", 0.5 }, { "Left Leg", -0.5 } } do
			local a = p(s[1], V(1, 2, 1), CF(s[2], 1, 0), l[3])
			p("Boot", V(1.05, 0.5, 1.1), CF(s[2], 0.26, -0.03), l[4], a)
		end
		if who == "VARGO" or who == "BODYGUARD" then
			local col = who == "VARGO" and c(222, 204, 164) or c(28, 28, 30)
			local a = p("Brim", V(0.06, 2.1, 2.1), CF(0, 4.9, 0) * CFrame.Angles(0, 0, math.rad(90)), col, head) a.Shape = Enum.PartType.Cylinder
			local b = p("Crown", V(0.5, 1.2, 1.2), CF(0, 5.15, 0) * CFrame.Angles(0, 0, math.rad(90)), col, head) b.Shape = Enum.PartType.Cylinder
		elseif who == "MARCO" or who == "BIGMAN" then
			local b = p("Cap", V(0.42, 1.28, 1.28), CF(0, 5.0, 0) * CFrame.Angles(0, 0, math.rad(90)), who == "MARCO" and c(150, 48, 38) or c(30, 30, 32), head) b.Shape = Enum.PartType.Cylinder
		else
			local b = p("Hair", V(0.34, 1.26, 1.26), CF(0, 5.0, 0) * CFrame.Angles(0, 0, math.rad(90)), c(44, 36, 32), head) b.Shape = Enum.PartType.Cylinder
			local h = p("HoodUp", V(1.4, 1.35, 1.35), CF(0, 4.6, 0.12), l[2], head) h.Transparency = 1
		end
		m.PrimaryPart = head
		m.Parent = people
		K.say("stand-in " .. who)
	end
end
