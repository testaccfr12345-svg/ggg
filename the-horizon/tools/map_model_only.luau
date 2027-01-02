local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local src, out = "../out/HorizonMap.rbxm", "HorizonMap_Model.rbxm"
local function find(o, n, c) for _, d in o:GetDescendants() do if d.Name == n and d.ClassName == c then return d end end end
local F = roblox.deserializeModel(fs.readFile(src))[1]
local rig, tool = find(F, "MapRig", "Model"), find(F, "Map", "Tool")
local A, B = rig:Clone(), tool:Clone()
A.Parent = nil B.Parent = nil
fs.writeFile(out, roblox.serializeModel({ A, B }))
local R = roblox.deserializeModel(fs.readFile(out))
local PROPS = { "Size", "InitialSize", "MeshId", "MeshContent", "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap", "ColorMapContent", "NormalMapContent", "RoughnessMapContent", "AlphaMode", "Anchored", "CanCollide", "CastShadow", "Transparency", "Color", "Material", "CFrame", "Grip", "CanBeDropped", "RequiresHandle", "ToolTip", "HasSkinnedMesh", "HasJointOffset", "DoubleSided" }
local function get(o, p) local ok, v = pcall(function() return o[p] end) return ok and tostring(v) or "-" end
local bad, n = 0, 0
local function cmp(a, b, path)
	n += 1
	if a.ClassName ~= b.ClassName or a.Name ~= b.Name then bad += 1 print("DIFF", path, a.ClassName, b.ClassName) return end
	for _, p in PROPS do if get(a, p) ~= get(b, p) then bad += 1 print("DIFF", path, p, get(a, p), get(b, p)) end end
	local x, y = a:GetChildren(), b:GetChildren()
	if #x ~= #y then bad += 1 print("COUNT", path, #x, #y) return end
	for i = 1, #x do cmp(x[i], y[i], path .. "/" .. x[i].Name) end
end
cmp(rig, R[1], "MapRig") cmp(tool, R[2], "Map")
local scripts = 0
for _, r in R do for _, d in r:GetDescendants() do if string.find(d.ClassName, "Script") then scripts += 1 end end end
print("objects", n, "different", bad, "scripts", scripts, "top", R[1].Name, R[1].ClassName, R[2].Name, R[2].ClassName)
for _, r in R do for _, d in r:GetDescendants() do if d.ClassName == "MeshPart" or d.ClassName == "SurfaceAppearance" then print(r.Name, d.ClassName, "mesh", get(d, "MeshId"), "size", get(d, "Size"), "C", get(d, "ColorMap"), get(d, "ColorMapContent"), "N", get(d, "NormalMap"), get(d, "NormalMapContent"), "R", get(d, "RoughnessMap"), get(d, "RoughnessMapContent"), "shadow", get(d, "CastShadow")) end end end
