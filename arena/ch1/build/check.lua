-- the last look before the place is saved: what is in it, which assets it names, what is missing. build.py compares the numbers with the table
local HttpService = game:GetService("HttpService")
local problems, ids, count, hash = {}, {}, {}, 5381
local NEED = { -- without these the scripts wait for ever or stop
	"ReplicatedStorage.GunRemote", "ReplicatedStorage.StartChapter", "ReplicatedStorage.Guns.AKM.Handle", "ReplicatedStorage.Guns.USP_Compact.Slide",
	"ReplicatedStorage.Guns.DesertEagle357.Slide", "ReplicatedStorage.Guns.DesertEagle357_Gold.Slide", "ReplicatedStorage.AKM_Viewmodel.Gun.Muzzle",
	"ReplicatedStorage.R870_Viewmodel.Gun.Pump", "ReplicatedStorage.Uzi_Viewmodel.Gun.Mag", "ReplicatedStorage.Suppressors.SIG SRD.Part",
	"ReplicatedStorage.R870_Arms.Shell", "ReplicatedStorage.GunFX.Casing762", "ReplicatedStorage.Things.Knife", "ServerStorage.Tools.AKM", "ServerStorage.Maps",
}
for _, path in NEED do
	local o = game
	for _, w in string.split(path, ".") do
		o = if o == game then game:GetService(w) else o:FindFirstChild(w)
		if not o then
			table.insert(problems, "missing " .. path)
			break
		end
	end
end
local CONTENT = {
	MeshPart = { "MeshId", "TextureID" }, SpecialMesh = { "MeshId", "TextureId" }, Decal = { "Texture" }, Texture = { "Texture" }, Sound = { "SoundId" },
	SurfaceAppearance = { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" }, MaterialVariant = { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" },
	ImageLabel = { "Image" }, ImageButton = { "Image" }, ParticleEmitter = { "Texture" }, Beam = { "Texture" }, Trail = { "Texture" },
	Sky = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }, Animation = { "AnimationId" },
}
local function add(text)
	for i = 1, #text do
		hash = (hash * 33 + string.byte(text, i)) % 4294967296
	end
end
local function look(o, depth)
	local c = o.ClassName
	count[c] = (count[c] or 0) + 1
	add(depth .. c .. o.Name)
	if CONTENT[c] then
		for _, k in CONTENT[c] do
			local v = tostring(o[k])
			if v ~= "" then
				add(v)
				local id = string.match(v, "^rbxassetid://(%d+)$") or string.match(v, "^https?://www%.roblox%.com/asset/%?id=(%d+)$")
				if id then
					ids[id] = ids[id] or o:GetFullName()
				elseif not string.find(v, "^rbxasset://") then
					table.insert(problems, o:GetFullName() .. "." .. k .. " = " .. string.sub(v, 1, 80))
				end
			end
		end
	end
	if o:IsA("BasePart") then
		add(tostring(o.CFrame) .. tostring(o.Size) .. tostring(o.Color))
		if o:IsA("MeshPart") and o.MeshSize.Magnitude == 0 then
			table.insert(problems, o:GetFullName() .. " has no mesh")
		end
	elseif o:IsA("LuaSourceContainer") then
		add(o.Source)
	end
	for _, x in o:GetChildren() do
		if x.Name ~= "BuildKit" or depth > 1 then
			look(x, depth + 1)
		end
	end
end
for _, s in { "Workspace", "Lighting", "MaterialService", "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPack", "StarterPlayer", "SoundService" } do
	look(game:GetService(s), 0)
end
local parts, all = 0, 0
for c, n in count do
	all += n
end
for _, s in { game } do
	for _, d in s:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
end
local text = string.format("%d instances, %d parts (%d MeshParts), %d scripts, %d assets named", all, parts, count.MeshPart or 0,
	(count.ModuleScript or 0) + (count.LocalScript or 0) + (count.Script or 0), (function() local n = 0 for _ in ids do n += 1 end return n end)())
return HttpService:JSONEncode({ problems = problems, ids = ids, text = text, print = string.format("%08x", hash) })
