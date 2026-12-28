-- everything that stops a body, a bullet or an eye in the finished map
local map = game:GetService("ServerStorage").Maps:FindFirstChild("Map_M1") or workspace:FindFirstChild("Map_M1")
local out = {}
local function flagOf(p)
	local x = p
	while x and x ~= map do
		if x:GetAttribute("Flag") then return x:GetAttribute("Flag"), x:GetAttribute("Kind") or x:GetAttribute("On") or "" end
		x = x.Parent
	end
	return "", ""
end
for _, p in map:GetDescendants() do
	if p:IsA("BasePart") and (p.CanCollide or p.CanQuery) then
		local f, k = flagOf(p)
		local x, y, z, a, b, c, d, e, g, h, i, j = p.CFrame:GetComponents()
		table.insert(out, table.concat({ p.Name, p.Parent.Name, p.ClassName, p.CanCollide and 1 or 0, p.CanQuery and 1 or 0, p.CollisionGroup, f, k, p:GetAttribute("Surface") and 1 or 0, p.Transparency, p.Material.Name,
			string.format("%.4f %.4f %.4f %.4f %.4f %.4f", x, y, z, p.Size.X, p.Size.Y, p.Size.Z), string.format("%.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f", a, b, c, d, e, g, h, i, j) }, "|"))
	end
end
for _, l in out do K.say("DUMP " .. l) end
