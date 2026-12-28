-- BuildKit: what every build step has as K (edit mode only, it is gone before the place is saved)
local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local K = { ids = {}, used = {} } -- used = the names this step asked for (build.py keeps the result as long as they stay the same)
local lines, meshes, models, byId = {}, {}, {}, {}

function K.start(ids) -- the table assets/ids.json
	K.ids = ids
	for name, e in ids do
		byId[e.id] = name
	end
end

function K.say(...)
	local t = table.pack(...)
	for i = 1, t.n do
		t[i] = tostring(t[i])
	end
	table.insert(lines, table.concat(t, " "))
end

function K.lines() -- what the step said, build.py reads it
	local t = lines
	lines = {}
	return t
end

-- ===== assets: always by name
function K.name(what) -- a name, or the number of something the table knows
	if type(what) == "number" then
		what = byId[what] or error("no name for asset " .. what, 3)
	end
	if not K.ids[what] then
		error("assets/ids.json has no '" .. tostring(what) .. "' (tools/assets.py add FILE)", 3)
	end
	K.used[what] = true
	return what
end

function K.has(name)
	K.used[name] = true
	return K.ids[name] ~= nil
end

function K.id(name)
	return K.ids[K.name(name)].id
end

function K.url(name)
	return "rbxassetid://" .. string.format("%d", K.id(name))
end

function K.data(file) -- a json file of the manifest line, decoded
	local text = _G.BUILD_DATA and _G.BUILD_DATA[file]
	if not text then
		error("no data '" .. file .. "': write it into the line of this step in build/manifest.txt", 2)
	end
	return HttpService:JSONDecode(text)
end

-- ===== instances
function K.new(class, parent, props)
	local o = Instance.new(class)
	for k, v in props or {} do
		o[k] = v
	end
	o.Parent = parent
	return o
end

function K.fresh(parent, class, name, props) -- a new one, the old one with this name goes
	local old = parent:FindFirstChild(name)
	while old do
		old:Destroy()
		old = parent:FindFirstChild(name)
	end
	props = props or {}
	props.Name = name
	return K.new(class, parent, props)
end

function K.folder(parent, name, class) -- the one that is there, or a new one
	return parent:FindFirstChild(name) or K.new(class or "Folder", parent, { Name = name })
end

function K.off(p) -- only to look at
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	return p
end

function K.weld(a, b)
	return K.new("WeldConstraint", a, { Name = "Weld", Part0 = a, Part1 = b })
end

-- ===== meshes
local function part(name, fidelity)
	K.used[name] = true
	local key = name .. (fidelity or "")
	if not meshes[key] then
		local e = K.ids[name]
		if e.kind ~= "mesh" then
			error(name .. " is a " .. e.kind .. ", not a mesh", 3)
		end
		local p = AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. string.format("%d", e.id)), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity[fidelity or "Automatic"],
		})
		p.Name = e.mesh or name
		if e.size then
			p.Size = Vector3.new(e.size[1], e.size[2], e.size[3])
		end
		p.Anchored, p.Color, p.Material = true, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		meshes[key] = K.off(p)
	end
	return meshes[key]:Clone()
end

function K.mesh(name, props, fidelity) -- one MeshPart in its real size, anchored, collides with nothing. fidelity "Precise" for things right in front of the eye
	local p = part(K.name(name), fidelity)
	for k, v in props or {} do
		p[k] = v
	end
	return p
end

function K.model(name, fidelity) -- Model with every mesh of the file on its place, pivot = 0 of the file
	name = K.name(name)
	local e = K.ids[name]
	if e.kind ~= "model" or not e.meshes then
		error(name .. " is not a model with meshes", 2)
	end
	local key = name .. (fidelity or "")
	if not models[key] then
		local m = Instance.new("Model")
		m.Name = name
		for _, n in e.meshes do
			local d = K.ids[name .. "/" .. n]
			local p = part(name .. "/" .. n, fidelity)
			p.CFrame = CFrame.new(d.at[1], d.at[2], d.at[3])
			p.Parent = m
		end
		m.WorldPivot = CFrame.new()
		models[key] = m
	end
	return models[key]:Clone()
end

function K.skin(p, set, o) -- pictures set_C (colour) set_N (normal) set_R (roughness) set_M (metal), what is there. o = { alpha = true, color = Color3 }
	o = o or {}
	p.TextureID = K.url(set .. "_C") -- shows when the SurfaceAppearance can not
	local old = p:FindFirstChildOfClass("SurfaceAppearance")
	if old then
		old:Destroy()
	end
	local a = Instance.new("SurfaceAppearance")
	a.ColorMap = K.url(set .. "_C")
	for map, letter in { NormalMap = "_N", RoughnessMap = "_R", MetalnessMap = "_M" } do
		if K.has(set .. letter) then
			a[map] = K.url(set .. letter)
		end
	end
	if o.alpha then
		a.AlphaMode = Enum.AlphaMode.Transparency
	end
	if o.color then
		a.Color = o.color
	end
	a.Parent = p
	return a
end

-- ===== a tree out of a dump (arena/guns/sim/rigs/rigs.json: rows, numbers in p p0 p1 prim = row numbers)
function K.rig(rows, parent, each) -- each(instance, row) before it gets its parent
	local list = {}
	local cf = function(t) return CFrame.new(table.unpack(t)) end
	local v3 = function(t) return Vector3.new(t[1], t[2], t[3]) end
	for i, e in rows do
		local o
		if e.c == "MeshPart" then
			local id = tonumber(string.match(e.mid, "%d+"))
			o = K.mesh(K.name(id), nil, "Precise")
		else
			o = Instance.new(e.c)
		end
		o.Name = e.n
		if e.s then
			o.Size, o.CFrame, o.Transparency = v3(e.s), cf(e.cf), e.t
			o.Color, o.Material = Color3.new(e.col[1], e.col[2], e.col[3]), Enum.Material[e.mat]
			o.PivotOffset = cf(e.pc)
			o.TopSurface, o.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			if e.shape and e.shape ~= "Block" then
				o.Shape = Enum.PartType[e.shape]
			end
		elseif e.c == "SpecialMesh" then
			o.MeshType, o.MeshId, o.TextureId = Enum.MeshType[e.mt], e.mid, e.tex
			o.Scale, o.Offset, o.VertexColor = v3(e.sc), v3(e.off), v3(e.vc)
		elseif e.c == "Attachment" then
			o.CFrame = cf(e.cf)
		elseif e.c0 then
			o.C0, o.C1 = cf(e.c0), cf(e.c1)
		end
		if each then
			each(o, e)
		end
		list[i] = o
	end
	for i, e in rows do
		local o = list[i]
		if e.p0 and e.p0 > 0 then
			o.Part0 = list[e.p0]
		end
		if e.p1 and e.p1 > 0 then
			o.Part1 = list[e.p1]
		end
		if e.p > 0 then
			o.Parent = list[e.p]
		end
	end
	for i, e in rows do
		if e.c == "Model" then
			if e.prim > 0 then
				list[i].PrimaryPart = list[e.prim]
			else
				list[i].WorldPivot = cf(e.piv)
			end
		end
	end
	list[1].Parent = parent
	return list[1], list
end

local mapkit = script:FindFirstChild("MapKit") -- K.map, K.finished
if mapkit then
	require(mapkit)(K)
end

return K
