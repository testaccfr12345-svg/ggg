-- MapKit: tools for map steps. local M = K.map("Map_M2") gives an empty map, M:done() puts it into ServerStorage.Maps. Example: 50_map_m1.lua
-- Studs, y up, ground of a street about 0. A man is 5 high, ways at least 4.5 wide, low cover 3.2 high.
-- Numbers of a box are always x0, x1, y0, y1, z0, z1.
return function(K)
	local SS, Tags = game:GetService("ServerStorage"), game:GetService("CollectionService")
	local V, CF = Vector3.new, CFrame.new
	local UP = Vector3.yAxis
	local Map = {}
	Map.__index = Map

	local function rgb(c)
		return if typeof(c) == "Color3" then c else Color3.fromRGB(c[1], c[2], c[3])
	end
	local function place(cf) -- Vector3, CFrame, { x, y, z } or the 12 numbers of a CFrame
		if typeof(cf) == "Vector3" then
			return CF(cf)
		end
		return if typeof(cf) == "CFrame" then cf else CF(table.unpack(cf))
	end

	function K.map(name)
		local map = Instance.new("Model")
		map.Name = name
		local F = {}
		for _, n in { "Ground", "Buildings", "Props", "Lights", "Bounds", "Fx", "Houses", "Things" } do
			F[n] = K.new("Folder", map, { Name = n })
		end
		return setmetatable({ map = map, F = F, meshes = 0 }, Map)
	end

	-- one plain part. o = any properties (CanCollide, Transparency, Name, MaterialVariant ...)
	function Map:part(size, cf, color, material, folder, o)
		local p = Instance.new("Part")
		p.Anchored, p.CanTouch, p.CastShadow = true, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color = size, place(cf), rgb(color)
		p.Material = if typeof(material) == "string" then Enum.Material[material] else material or Enum.Material.SmoothPlastic
		for k, v in o or {} do
			p[k] = v
		end
		p.Parent = if typeof(folder) == "string" then self.F[folder] else folder or self.F.Props
		return p
	end

	-- a box you see and touch: floor, wall. look = { Material, MaterialVariant, color or nil }
	function Map:box(x0, x1, y0, y1, z0, z1, look, folder, name, o)
		local p = self:part(V(x1 - x0, y1 - y0, z1 - z0), V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), look[3] or { 255, 255, 255 }, look[1], folder or "Ground", o)
		p.Name, p.MaterialVariant = name or "Box", look[2] or ""
		if p.Parent == self.F.Buildings then
			p:SetAttribute("Surface", true)
		end
		return p
	end

	-- stairs: steps to look at, an invisible ramp to walk on. zLow = the end with y0
	function Map:stairs(x0, x1, zLow, zHigh, y0, y1, steps, look)
		local d, h = (zHigh - zLow) / steps, (y1 - y0) / steps
		for i = 0, steps - 1 do
			local a = zLow + d * i
			self:box(x0, x1, y0 + h * i, y0 + h * (i + 1), math.min(a, zHigh), math.max(a, zHigh), look, "Ground", "Step", { CanCollide = false, CanQuery = false })
		end
		local w = K.new("WedgePart", nil, { Name = "Ramp", Anchored = true, Transparency = 1, Material = Enum.Material.Concrete, CanTouch = false, CastShadow = false })
		w.Size = V(x1 - x0, y1 - y0, math.abs(zHigh - zLow))
		w.CFrame = CF((x0 + x1) / 2, (y0 + y1) / 2, (zLow + zHigh) / 2) * (if zHigh > zLow then CF() else CFrame.Angles(0, math.pi, 0))
		w.Parent = self.F.Ground
		return w
	end

	-- the invisible body of a house: feet, bullets and eyes stop here, the front (a finished model) stands on its face. Attribute Surface = it counts as a wall although you do not see it
	function Map:house(x0, x1, y0, y1, z0, z1, material, name)
		local p = self:part(V(x1 - x0, y1 - y0, z1 - z0), V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), { 84, 80, 76 }, material, "Buildings", { Transparency = 1 })
		p.Name = name or "House"
		p:SetAttribute("Surface", true)
		p:SetAttribute("House", true)
		return p
	end

	-- a wall only the player feels: group PlayerWall, bullets, eyes and soldiers go through
	function Map:wall(x0, x1, y0, y1, z0, z1)
		local p = self:part(V(math.max(x1 - x0, 0.3), y1 - y0, math.max(z1 - z0, 0.3)), V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), { 16, 18, 21 }, "SmoothPlastic", "Bounds", { Transparency = 1, CanQuery = false })
		p.Name, p.CollisionGroup = "PlayerWall", "PlayerWall"
		return p
	end

	-- a round bar from a to b
	function Map:bar(a, b, thick, color, material, folder, o)
		local p = self:part(V((b - a).Magnitude, thick, thick), CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.99 then Vector3.zAxis else UP) * CFrame.Angles(0, math.pi / 2, 0), color, material, folder or "Props", o or { CanCollide = false, CanQuery = false })
		p.Shape = Enum.PartType.Cylinder
		return p
	end

	-- a lamp the look modules know (Graphics, Flicker, Shine, Rain): Lights.Lamp_<id>. angle 0 = light to all sides. aim = direction. Its body is a finished model with the same id (M:put)
	function Map:lamp(id, at, color, bright, range, angle, aim, zone, flicker, shadow)
		local h = K.new("Model", nil, { Name = "Lamp_" .. id })
		local host = self:part(V(0.2, 0.2, 0.2), at, color, "SmoothPlastic", h, { CanCollide = false, CanQuery = false, Transparency = 1, Name = "Source" })
		local a = K.new("Attachment", nil, { Name = "Light" })
		if aim then
			a.CFrame = CFrame.lookAt(Vector3.zero, aim, if math.abs(aim.Unit.Y) > 0.99 then Vector3.zAxis else UP)
		end
		a.Parent = host
		local l = Instance.new(if angle > 0 then "SpotLight" else "PointLight")
		l.Brightness, l.Range, l.Color, l.Shadows = bright, math.min(range, 60), rgb(color), shadow == 1
		if angle > 0 then
			l.Angle, l.Face = angle, Enum.NormalId.Front
		end
		for k, v in { Id = id, B0 = bright, Zone = zone or "", Flicker = flicker or "no", Shadow = shadow or 0 } do
			l:SetAttribute(k, v)
		end
		l.Parent = a
		h:SetAttribute("Id", id)
		h.Parent = self.F.Lights
		return h
	end

	-- the look of a finished model: build/data/catalog.json { model = { meshes = { mesh = { set = pictures, mat, col, tr, alpha, neon, order } }, solid = boxes you bump into, solidMat, solidGroup, attr, tag, shadow, double } }
	local shown, catalog = {}, nil
	function K.finished(name)
		catalog = catalog or K.data("catalog.json")
		if not shown[name] then
			local d = catalog[name] or error("build/data/catalog.json has no '" .. tostring(name) .. "'", 3)
			local m = K.model(name)
			for _, p in m:GetChildren() do
				local s = d.meshes[p.Name]
				if not s then
					p:Destroy()
					continue
				end
				p.CastShadow = d.shadow == true
				p.DoubleSided = d.double == true
				p.CanCollide, p.CanQuery = d.touch == true, d.touch == true
				if s.neon then
					p.Material, p.Color = Enum.Material.Neon, rgb(s.neon)
					p:SetAttribute("LitOrder", s.order or 0)
				elseif s.set then
					p.Material = Enum.Material[s.mat or "Concrete"]
					local a = K.skin(p, s.set, { alpha = s.alpha })
					if string.find(p.Name, "Brick") then
						a.Color = Color3.fromRGB(186, 196, 206) -- old wet brick, not orange
					end
					if s.alpha then
						p.Transparency = s.tr or 0.02
					end
				else -- glass, wires, glowing parts, the old kit
					p.Material, p.Color, p.Transparency = Enum.Material[s.mat or "SmoothPlastic"], rgb(s.col or { 255, 255, 255 }), s.tr or 0
					p.MaterialVariant = s.variant or ""
				end
				if s.letter then
					p:SetAttribute("Letter", s.letter)
				end
			end
			for _, b in d.solid or {} do
				local w = K.new("Part", nil, { Name = "Solid", Anchored = true, Transparency = 1, CanTouch = false, CastShadow = false, Material = Enum.Material[d.solidMat or "Metal"], Color = Color3.fromRGB(70, 72, 74) })
				w.Size, w.CFrame = V(table.unpack(b.size)), CF(table.unpack(b.at)) * CFrame.Angles(0, math.rad(b.yaw or 0), 0)
				w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				if d.solidGroup then
					w.CollisionGroup = d.solidGroup
				end
				w:SetAttribute("Surface", true)
				w:SetAttribute("Solid", true)
				w.Parent = m
			end
			if d.dark then -- the dark room behind the windows of a front
				local w = K.off(K.new("Part", nil, { Name = "Dark", Anchored = true, Color = rgb(d.dark.col), Material = Enum.Material.SmoothPlastic }))
				w.Size, w.CFrame = V(table.unpack(d.dark.size)), CF(table.unpack(d.dark.at))
				w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				w.Parent = m
			end
			for k, v in d.attr or {} do
				m:SetAttribute(k, v)
			end
			if d.tag then
				Tags:AddTag(m, d.tag) -- Q2 = from MEDIUM on, Q3 = only HIGH
			end
			if d.attr and d.attr.Kind then
				Tags:AddTag(m, "Prop")
			end
			m.WorldPivot = CF()
			shown[name] = m
		end
		return shown[name]:Clone()
	end

	-- a finished model on its place. o = { id = "S1" (attribute Place; the lamp with this id takes the model as its body), scale = 1, yaw = degrees, folder = "Things", name = }
	function Map:put(name, cf, o)
		o = o or {}
		local m = K.finished(name)
		if o.scale and o.scale ~= 1 then
			m:ScaleTo(o.scale)
		end
		m:PivotTo(place(cf) * CFrame.Angles(0, math.rad(o.yaw or 0), 0))
		m.Name = o.name or (string.gsub(name, "^House_", ""))
		if o.id then
			m:SetAttribute("Place", o.id)
		end
		local kind = m:GetAttribute("Kind")
		local lamp = o.id and self.F.Lights:FindFirstChild("Lamp_" .. (if name == "DinerSign" then "N1" else o.id))
		if lamp and kind and kind ~= "bottle" then
			m:SetAttribute("Finished", true)
			m.Parent = lamp
		else
			m.Parent = self.F[o.folder or "Things"]
		end
		for _, p in m:GetChildren() do
			self.meshes += if p:IsA("MeshPart") then 1 else 0
		end
		return m
	end

	-- a model of any set (K.prop, see propkit.lua) on its place: M:prop("DoorWood", { 12, 0, -4 }, { yaw = 90, flag = "door1" }). o = all of K.prop, and yaw, folder = "Props", name =
	function Map:prop(name, cf, o)
		o = o or {}
		local m = K.prop(name, o)
		m:PivotTo(place(cf) * CFrame.Angles(0, math.rad(o.yaw or 0), 0))
		m.Name = o.name or name
		local lamp = o.id and self.F.Lights and self.F.Lights:FindFirstChild("Lamp_" .. o.id) -- the lamp with this id takes it as its body, like Map:put
		m.Parent = lamp or (if typeof(o.folder) == "string" then self.F[o.folder] else o.folder) or self.F.Props
		for _, p in m:GetDescendants() do
			self.meshes += if p:IsA("MeshPart") then 1 else 0
		end
		return m
	end

	-- list = { { model =, at = { x, y, z }, yaw =, or cf = 12 numbers, id =, scale =, in = folder } }, for example out of a json file
	function Map:places(list)
		for _, p in list do
			self:put(p.model, p.cf or p.at, { yaw = p.yaw, id = p.id, scale = p.scale, folder = p["in"] })
		end
	end

	-- where the player stands at the beginning, and the point he looks at
	function Map:start(at, look)
		return self:part(V(4, 0.2, 4), CFrame.lookAt(at, V(look.X, at.Y, look.Z)), { 16, 18, 21 }, "SmoothPlastic", self.map, { Name = "PlayerStart", CanCollide = false, CanQuery = false, Transparency = 1 })
	end

	-- light, air and colour of the map: MapLoader and Graphics read these attributes. All names: 50_map_m1.lua
	function Map:look(t)
		for k, v in t do
			self.map:SetAttribute(k, v)
		end
	end

	function Map:sky(side, up, down)
		return K.new("Sky", self.map, { SkyboxBk = K.url(side), SkyboxFt = K.url(side), SkyboxLf = K.url(side), SkyboxRt = K.url(side), SkyboxUp = K.url(up), SkyboxDn = K.url(down), CelestialBodiesShown = false, StarCount = 0 })
	end

	-- plain materials get their picture (the Hit* variants of 10_materials.lua)
	local PLAIN = { Asphalt = "HitRoad", Brick = "HitBrickB", Wood = "HitWood", CorrodedMetal = "HitRust", WoodPlanks = "HitCrate", Cardboard = "HitCardboard", Concrete = "HitConcrete", Metal = "HitMetal", Plastic = "HitPlastic", Fabric = "HitFabric" }
	function Map:done()
		local parts = 0
		for _, p in self.map:GetDescendants() do
			if p:IsA("BasePart") then
				parts += 1
				if p.MaterialVariant == "" and PLAIN[p.Material.Name] and not p:IsA("MeshPart") then
					p.MaterialVariant = PLAIN[p.Material.Name]
				end
			end
		end
		local maps = K.folder(SS, "Maps")
		local old = maps:FindFirstChild(self.map.Name)
		if old then
			old:Destroy()
		end
		self.map.Parent = maps
		K.say(string.format("%s: %d parts, %d of them finished meshes", self.map.Name, parts, self.meshes))
		return self.map
	end
end
