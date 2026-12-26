"""makes look_<gun>.lua from install.json + final_ids.json"""
import json
G='../gunlook/'; I=json.load(open(G+'final_ids.json'))
def lua(v): return '{ '+', '.join(repr(float(x)) for x in v)+' }'
T='''local SPEC, IDS, SKIN = { %s }, { "%s", "%s", "%s", "%s" }, "%s"
local got
local function find(path) local o = game for w in path:gmatch("[^%%.]+") do o = o:FindFirstChild(w) if not o then return nil end end return o end
local mesh, out = {}, {}
for _, path in ipairs({ %s }) do
	local T = find(path)
	if not T then out[#out + 1] = "NOT THERE " .. path continue end
	if T:GetAttribute("Look") == SKIN then out[#out + 1] = path .. " already" continue end
	if not got then
		got = game:GetService("InsertService"):LoadAsset(%s)
		local m = got:GetChildren()[1]
		if m:IsA("Model") then m:ScaleTo(0.01) end
		for _, p in ipairs(got:GetDescendants()) do if p:IsA("MeshPart") then mesh[p.Name] = p end end
	end
	local miss = {}
	for n, s in pairs(SPEC) do
		local old = T:FindFirstChild(n, true)
		if not mesh[s[9]] or not old or not old:IsA("BasePart") then miss[#miss + 1] = n end
	end
	if #miss > 0 then out[#out + 1] = "MISSING in " .. path .. ": " .. table.concat(miss, ",") continue end
	local store = game.ServerStorage:FindFirstChild("OldGunLooks") or Instance.new("Folder")
	store.Name = "OldGunLooks" store.Parent = game.ServerStorage
	local was = store:FindFirstChild(path) if not was then local keep = T:Clone() keep.Name = path keep.Parent = store end
	local n0, worst = 0, 0
	for n, s in pairs(SPEC) do
		local old, p = T:FindFirstChild(n, true), mesh[s[9]]:Clone()
		local k = old.Size.Magnitude / Vector3.new(s[4], s[5], s[6]).Magnitude
		local want = Vector3.new(s[1], s[2], s[3])
		worst = math.max(worst, (p.Size - want).Magnitude)
		p.Name, p.Size, p.CFrame = n, want * k, old.CFrame * CFrame.new(Vector3.new(unpack(s[7])) * k)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = old.Anchored, false, false, false, old.CastShadow, old.Massless
		p.Color, p.Material, p.Reflectance = Color3.fromHex(s[8]), Enum.Material.SmoothPlastic, 0
		p.Transparency = s[10]
		p.TextureID = "rbxassetid://" .. IDS[1]
		for _, c in ipairs(p:GetChildren()) do c:Destroy() end
		local a = Instance.new("SurfaceAppearance")
		a.ColorMap, a.NormalMap, a.RoughnessMap, a.MetalnessMap = "rbxassetid://" .. IDS[1], "rbxassetid://" .. IDS[2], "rbxassetid://" .. IDS[3], "rbxassetid://" .. IDS[4]
		a.Parent = p
		for _, c in ipairs(old:GetChildren()) do if not (c:IsA("SurfaceAppearance") or c:IsA("DataModelMesh") or c:IsA("Decal")) then c.Parent = p end end
		for _, w in ipairs(T:GetDescendants()) do
			if w:IsA("JointInstance") or w:IsA("WeldConstraint") then
				if w.Part0 == old then w.Part0 = p end
				if w.Part1 == old then w.Part1 = p end
			end
		end
		if T:IsA("Model") and T.PrimaryPart == old then T.PrimaryPart = p end
		for k2, v in pairs(old:GetAttributes()) do p:SetAttribute(k2, v) end
		p.Parent = old.Parent
		old:Destroy() n0 += 1
	end
	T:SetAttribute("Look", SKIN)
	out[#out + 1] = string.format("%%s: %%d parts, upload size off %%.4f", path, n0, worst)
end
if got then got:Destroy() end
return table.concat(out, " | ")
'''
for g,d,pre in(('AKM','others/AKM','HitLook_AKM'),('DesertEagle','others/DesertEagle','HitLook_DesertEagle'),('USP_Compact','others/USP_Compact','HitLook_USP_Compact'),('R870','others/R870','HitLook_R870'),('Uzi','others/Uzi','HitLook_Uzi'),('Gold','gold','HitDeagleGold2')):
    j=json.load(open(G+d+'/install.json')); models=j.get('models') or ['ReplicatedStorage.Guns.DesertEagle357_Gold']; S=[]
    for p in j['parts']:
        hide=1.0 if g=='AKM' and p['part'] in('P14','P16') else 0.0; col=p.get('Color') if isinstance(p.get('Color'),str) else 'ffffff'
        S.append('["%s"] = { %s, %s, %s, "%s", "%s", %s }'%(p['part'],', '.join(map(str,p['size'])),', '.join(map(str,p['old_part_size'])),'{ '+', '.join(map(str,p['offset'][:3]))+' }',col,p.get('same_mesh_as') or p['mesh'],hide))
    open('look_%s.lua'%g,'w').write(T%(', '.join(S),I[pre+'_C'],I[pre+'_N'],I[pre+'_R'],I[pre+'_M'],'final1',', '.join('"%s"'%m for m in models),I[pre]))
    print(g,len(S),models)
