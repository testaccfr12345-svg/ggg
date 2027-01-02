-- all gun models as they were in the place: viewmodels, RS.Guns, shells, silencers (a dump of the place, chapter 4 of the notes)
local RS = game:GetService("ReplicatedStorage")
local rigs = K.data("rigs.json")
for _, name in { "GunFX", "Guns", "R870_Arms", "Suppressors", "AKM_Viewmodel", "R870_Viewmodel", "Uzi_Viewmodel" } do
	local old = RS:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local view, flying = string.find(name, "_Viewmodel") ~= nil, name == "GunFX"
	K.rig(rigs[name], RS, function(o, e)
		if o:IsA("BasePart") then
			K.off(o)
			o.Anchored = not flying and (not view or o.Name == "HumanoidRootPart")
			o.Massless = view
		end
	end)
end
for _, p in RS.Guns.DesertEagle357_Gold:GetDescendants() do
	if p:IsA("BasePart") then
		p.Reflectance = 0.25
	end
end
