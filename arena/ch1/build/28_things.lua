-- ReplicatedStorage.Things.<name>: small things for a hand (PeopleAnim), the floor (Loot) and boxes that get lost (ActorAI). Model, pivot = where he holds it (its middle, if nothing else is said), only to look at
local V, CF, rad = Vector3.new, CFrame.new, math.rad
local box = K.folder(game:GetService("ReplicatedStorage"), "Things")
local LIST = { -- name = { model, options of K.prop, pivot (nil = the middle), turned about y }
	Phone = { "It_Phone" }, -- picture up, top to -z
	Torch = { "It_Torch" }, -- shines to +z
	Notebook = { "It_Notebook" },
	Laptop = { "It_Laptop", { pose = { Lid = 0 } } }, -- shut, under the arm
	Mug = { "It_Mug" },
	Keys = { "It_Keys" },
	Radio = { "It_Walkie" },
	Folder = { "It_Folder" },
	Envelope = { "It_Envelope" },
	Box = { "CartonA", { scale = 0.95 } },
	MoneyBag = { "MoneyBag", nil, V(0, 1.55, 0), 90 }, -- held by the straps, the bag hangs below, long side to the front
	Sack = { "SaltSackA", nil, nil, 90 },
}
local n = 0
for name, d in LIST do
	local o = d[2] or {}
	o.solid, o.near = false, true
	local m = K.prop(d[1], o)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Name == "Places" and #p:GetChildren() == 0 then
				p:Destroy()
			else
				p.CastShadow = p.Size.Magnitude > 1.2
			end
		end
	end
	local at = d[3]
	if not at then
		local lo, hi = V(1, 1, 1) * 1e4, V(1, 1, 1) * -1e4
		for _, p in m:GetDescendants() do
			if p:IsA("MeshPart") then
				local s = p.CFrame:VectorToWorldSpace(p.Size) / 2
				s = V(math.abs(s.X), math.abs(s.Y), math.abs(s.Z))
				lo, hi = lo:Min(p.Position - s), hi:Max(p.Position + s)
			end
		end
		at = (lo + hi) / 2
	end
	m.WorldPivot = CF(at) * CFrame.Angles(0, rad(d[4] or 0), 0)
	m.Name = name
	local old = box:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	m.Parent = box
	n += 1
end
K.say(n, "small things for the hand")
