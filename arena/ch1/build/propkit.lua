-- PropKit: K.prop(name, o) = a finished model of any set (models/*/models.json, film/sets/models.json), ready to stand in a map. tools/models.py reads the four ways the sets write
-- their models.json and gives one form (_G.BUILD_PROPS). `python3 tools/models.py list` = all names, `show OUT.jpg NAME` = a picture out of the engine.
--
--   local door = K.prop("DoorWood", { flag = "door1" })      -> Model, its pivot = 0,0,0 of the file (hinge, foot, wall plate: see `pivot` in models.json)
--   door:PivotTo(CFrame.new(12, 0, -4)) door.Parent = M.F.Props          or in one line: M:prop("DoorWood", { 12, 0, -4 }, { yaw = 90, flag = "door1" })
-- o, all optional:
--   skin  = "Blue"               one of the skins of the model, or the name of another picture set for all of it, or { set = other set }
--   pose  = { Leaf = 1 }         how far every hinge is open: 0 shut .. 1 open (more than 1.5 or less than 0 = degrees, slides: studs). Or the name of a pose of models.json ("half")
--   solid = false                no invisible boxes: he walks through, bullets fly through
--   near  = true                 finest shape, for things right in front of the eye
--   scale = 1.2
--   flag  = "door1"              the first hinge (or { Lever = "power", Door = "door1" }) moves with this flag of the mission: Props.client draws it, Maps makes it solid or open
--   id    = "S1"                 name in the events shotAt:<id> broke:<id>. Lamps, cameras, radios, windows then break
--   light = true                 also makes the real lamps (else there are only the places: attachments with the numbers as attributes. In a map take M:lamp, Graphics knows those)
--   sound = "door_open"          Sound of the first hinge
-- What comes out:
--   MeshParts by their name, anchored, touch nothing. Part `Solid` = invisible boxes: they stop men, bullets and eyes, Material and attribute Surface = what it is made of
--   A hinge = a Model with the name of its mesh, pivot IN the hinge, attributes Hinge, Kind door | slide | lever, Open = CFrame of the way that is left (what Props wants, only Flag is missing), hinges inside of hinges
--   Wheels, fans: pivot in the axle, attributes Spin (degrees a second) SpinAxis · curtains, chains: Wind or Swing (degrees to each side) SwingAxis, pivot where it hangs
--   A vehicle (tag vehicle) stays flat, the way Drive wants it: DoorFL .. with the pivot in the hinge, WinFL .., SideDoor with Slide, attachments SeatDriver ..
--   Attachments: spots of models.json by their name (sit1, keeper, gun_AWM ..), lamps with Lamp = true, Lens of a camera
local HttpService = game:GetService("HttpService")
local Tags = game:GetService("CollectionService")
return function(K)
	local V, CF, rad = Vector3.new, CFrame.new, math.rad
	local MAPS = { C = "ColorMap", N = "NormalMap", R = "RoughnessMap", M = "MetalnessMap" }
	local props
	local ready = {}
	local missing = {}
	local function rgb(c)
		return Color3.fromRGB(c[1], c[2], c[3])
	end
	local function v3(t, k)
		return V(t[1] * k, t[2] * k, t[3] * k)
	end
	local function clear(folder, name)
		local x = folder:FindFirstChild(name)
		if x then
			x:Destroy()
		end
	end

	-- all numbers of a model (size, hole, spots, hinges ..), for a step that wants to measure before it builds
	function K.about(name)
		props = props or HttpService:JSONDecode(_G.BUILD_PROPS or "{}")
		local p = props[name]
		if not p then
			local near = {}
			for n in props do
				if string.find(string.lower(n), string.lower(string.sub(name, 1, 5)), 1, true) then
					table.insert(near, n)
				end
			end
			table.sort(near)
			error("no finished model '" .. tostring(name) .. "'" .. (if #near > 0 then ". Near: " .. table.concat(near, " ", 1, math.min(#near, 8)) else " (tools/models.py list)"), 3)
		end
		if p.twice then
			error("two sets have a model '" .. name .. "': " .. table.concat(p.twice, " and ") .. ". One of them needs another name", 3)
		end
		K.used["prop:" .. name] = true
		return p
	end

	local function dress(p, e, d, skin)
		local set = e.set and (skin and skin[e.set] or e.set)
		p.DoubleSided = e.alpha == true or d.attr.DoubleSided == true or math.min(e.size[1], e.size[2], e.size[3]) < 0.03
		if set then
			local s = d.pics[set]
			if not s then -- a set of another family: by its name in the table
				s = {}
				for letter in MAPS do
					if K.has(set .. "_" .. letter) then
						s[letter] = set .. "_" .. letter
					end
				end
			end
			p.Material = Enum.Material[d.mat]
			local a = Instance.new("SurfaceAppearance")
			for letter, map in MAPS do
				local n = s[letter]
				if n and K.has(n) then
					a[map] = K.url(n)
					if letter == "C" then
						p.TextureID = K.url(n) -- shows when the SurfaceAppearance can not
					end
				elseif n and not missing[n] then
					missing[n] = true
					K.say("!! " .. d.where .. "/" .. d.name .. ": picture " .. n .. " is not there (tools/models.py register)")
				end
			end
			if e.alpha then
				a.AlphaMode = Enum.AlphaMode.Transparency
				p.Transparency = e.tr or 0.02
			elseif e.tr then
				p.Transparency = e.tr
			end
			if e.tint then
				a.Color = rgb(e.tint)
			end
			if e.glow and s.C and K.has(s.C) then -- a screen: its own picture shines
				pcall(function()
					a.EmissiveMaskContent = Content.fromUri(K.url(s.C))
					a.EmissiveStrength = 1.2 * e.glow
				end)
				p:SetAttribute("Glow", e.glow)
			end
			a.Parent = p
		else
			p.Color, p.Material, p.Transparency = rgb(e.col), Enum.Material[e.mat], e.tr or 0
			p.Reflectance = e.shine or 0
		end
	end

	local function turn(h, f, k) -- the way of a hinge from the state of the file to `f` (0 shut .. 1 open, or degrees / studs)
		if h.kind == "slide" then
			if f > 1.5 or f < 0 then
				return CF(v3(h.move, 1).Unit * f)
			end
			return CF(v3(h.move, k) * f)
		end
		if h.kind == "scale" then
			return CF()
		end
		local a, b = h.from or 0, h.to or h.speed or 0
		return CFrame.fromAxisAngle(V(h.axis[1], h.axis[2], h.axis[3]), rad(if f > 1.5 or f < 0 then f else a + (b - a) * f))
	end
	local function rest(h) -- how far open it is the way the file stands
		if h.kind == "slide" or h.kind == "scale" then
			return 0
		end
		return if h.to == h.from then 0 else math.clamp((0 - h.from) / (h.to - h.from), 0, 1)
	end

	-- the model as the file has it, in groups that turn together
	local function build(name, d, o, skin)
		local k = o.scale or 1
		local m = Instance.new("Model")
		m.Name = name
		local car = table.find(d.tags, "vehicle") ~= nil
		local fidelity = if o.near then "Precise" else nil
		local hinge, home, group = {}, {}, {} -- mesh -> its own hinge · mesh -> hinge that takes it along · hinge mesh -> Model
		for _, h in d.hinges do
			hinge[h.mesh] = h
		end
		for _, h in d.hinges do
			for _, n in h.with do
				if not home[n] or #hinge[home[n]].with > #h.with then
					home[n] = h.mesh
				end
			end
		end
		local function folder(mesh) -- the Model a mesh lies in
			local at = if hinge[mesh] and not car then mesh else home[mesh]
			if car or not at then
				return m
			end
			if not group[at] then
				local h = hinge[at]
				if (h.kind == "spin" or h.kind == "wind" or h.kind == "swing" or h.kind == "scale") and #h.with == 0 then
					return if home[at] then folder(home[at]) else m -- one part alone: its own pivot does it
				end
				local g = Instance.new("Model")
				g.Name = at
				g:SetAttribute("Hinge", at)
				group[at] = g
				g.Parent = if home[at] then folder(home[at]) else m
			end
			return group[at]
		end
		for n, e in d.meshes do
			local id = name .. "/" .. n
			if not K.has(id) then
				error(d.where .. "/" .. name .. " is not in the table of assets: python3 tools/models.py register " .. name, 4)
			end
			local p = K.mesh(id, nil, fidelity)
			p.Name = n
			p.Size, p.CFrame = v3(e.size, k), CF(v3(e.at, k))
			dress(p, e, d, skin)
			local a, b, c = p.Size.X, p.Size.Y, p.Size.Z
			local most, least = math.max(a, b, c), math.min(a, b, c)
			local mid = a + b + c - most - least
			p.CastShadow = d.castShadow ~= false and most >= 2.2 and mid >= 0.9 and not e.alpha and (e.tr or 0) < 0.2 and e.mat ~= "Neon" and e.mat ~= "Glass"
			local breaks = d.breaks[n]
			if breaks then
				p:SetAttribute("Breaks", breaks)
				p:SetAttribute("Kind", breaks)
				if o.id then
					p:SetAttribute("Id", o.id)
				end
			end
			p.Parent = folder(n)
		end
		if o.solid ~= false then
			local see = table.find(d.tags, "seethrough") ~= nil
			for _, b in d.solid do
				local w = K.new("Part", nil, { Name = "Solid", Anchored = true, Transparency = if o.see then 0.45 else 1, CanTouch = false, CastShadow = false, Material = Enum.Material[d.mat], Color = if o.see then Color3.fromRGB(255, 60, 160) else Color3.fromRGB(96, 92, 86) })
				w.Size = v3(b.size, k)
				w.CFrame = CF(v3(b.at, k)) * CFrame.Angles(0, rad(b.yaw or 0), 0) * CFrame.Angles(rad(b.pitch or 0), 0, 0)
				w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				w:SetAttribute("Surface", d.made)
				w:SetAttribute("Solid", true)
				if b.pane then -- a window: only he stops there, the glass itself stops the bullet
					w.CollisionGroup, w.CanQuery = "PlayerWall", false
				elseif b.through or see then
					w.CollisionGroup = "SeeThrough"
				end
				w.Parent = if b.mesh then folder(b.mesh) else m
			end
		end
		-- pivots
		for mesh, h in hinge do
			local at = CF(v3(h.at, k))
			local g = group[mesh]
			local x = g or (car and m or folder(mesh)):FindFirstChild(mesh)
			if not x then
				continue
			end
			if g then
				local eye
				for _, l in d.lamps do
					if l.view then
						eye = V(l.dir[1], 0, l.dir[3])
					end
				end
				g.WorldPivot = if eye and d.made == "camera" and eye.Magnitude > 0.1 then CFrame.lookAt(at.Position, at.Position + eye) else at -- a camera looks along -Z of its pivot
			elseif x:IsA("BasePart") then
				x.PivotOffset = x.CFrame:ToObjectSpace(at)
			end
			if h.step then
				x:SetAttribute("Step", h.step)
			end
			if h.kind == "spin" then
				x:SetAttribute("Spin", h.speed)
				x:SetAttribute("SpinAxis", V(h.axis[1], h.axis[2], h.axis[3]))
			elseif h.kind == "wind" or h.kind == "swing" then
				x:SetAttribute(if h.kind == "wind" then "Wind" else "Swing", math.max(math.abs(h.from), math.abs(h.to)))
				x:SetAttribute("SwingAxis", V(h.axis[1], h.axis[2], h.axis[3]))
			elseif car and h.kind == "slide" then
				x:SetAttribute("Slide", v3(h.move, k))
				x:SetAttribute("Door", (string.gsub(mesh, "Door", "")))
			end
		end
		if car then
			for _, h in d.hinges do -- the window goes along with its door
				local which = string.match(h.mesh, "^Door([FR][LR])$")
				for _, n in h.with do
					local w = which and m:FindFirstChild(n)
					if w then
						w.Name = "Win" .. which
					end
				end
			end
		end
		-- places
		local host
		local function place(n, at, dir, inside)
			local f = inside and (group[home[inside] or inside]) or m
			local p = f:FindFirstChild("Places")
			if not p then
				p = K.new("Part", nil, { Name = "Places", Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = V(0.05, 0.05, 0.05), CFrame = CF() })
				p.Parent = f
			end
			host = p
			local a = K.new("Attachment", nil, { Name = n })
			a.CFrame = if dir then CFrame.lookAt(v3(at, k), v3(at, k) + dir, if math.abs(dir.Unit.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis) else CF(v3(at, k))
			a.Parent = p
			return a
		end
		for n, at in d.spots or {} do
			if type(at) == "table" and type(at[1]) == "number" then
				place(n, at)
			end
		end
		for n, at in d.seats or {} do
			if type(at) == "table" and type(at[1]) == "number" then
				place("Seat" .. n, at)
			end
		end
		for _, l in d.lamps do
			local dir = l.dir and V(l.dir[1], l.dir[2], l.dir[3])
			local a = place(if o.light and not l.view then "Light" else l.name, l.at, dir, l.mesh)
			if l.view then
				continue
			end
			a:SetAttribute("Lamp", true)
			a:SetAttribute("Range", l.range * k)
			a:SetAttribute("Angle", l.angle)
			a:SetAttribute("Bright", l.bright)
			a:SetAttribute("Color", rgb(l.color))
			if l.when then
				a:SetAttribute("When", l.when)
			end
			if o.light then
				local x = Instance.new(if l.angle > 0 then "SpotLight" else "PointLight")
				x.Color, x.Range, x.Brightness, x.Shadows = rgb(l.color), math.min(60, l.range * k), l.bright, false
				if l.angle > 0 then
					x.Angle, x.Face = l.angle, Enum.NormalId.Front
				end
				for key, v in { Id = o.id or name, B0 = l.bright, Zone = "", Flicker = l.flicker or "no", Shadow = 0 } do
					x:SetAttribute(key, v)
				end
				x.Parent = a
			end
		end
		for key, v in d.attr do
			m:SetAttribute(key, v)
		end
		m:SetAttribute("Made", d.made)
		for _, t in d.tags do
			if t == "Q2" or t == "Q3" or t == "Prop" then
				Tags:AddTag(m, t)
			end
		end
		m.WorldPivot = CF()
		return m
	end

	function K.prop(name, o)
		o = o or {}
		local d = K.about(name)
		local skin = o.skin
		if type(skin) == "string" then
			skin = d.skins and d.skins[skin]
			if not skin then -- another picture set for all of it
				skin = {}
				for _, e in d.meshes do
					if e.set then
						skin[e.set] = o.skin
					end
				end
				if not (d.pics[o.skin] or K.has(o.skin .. "_C")) then
					local list = {}
					for s in d.skins or {} do
						table.insert(list, s)
					end
					error(name .. " has no skin '" .. o.skin .. "'" .. (if #list > 0 then ", only " .. table.concat(list, ", ") else ""), 2)
				end
			end
		end
		local key = table.concat({ name, if type(o.skin) == "table" then HttpService:JSONEncode(o.skin) else o.skin or "", tostring(o.near), tostring(o.scale), tostring(o.solid), tostring(o.light), tostring(o.see), o.id or "" }, "|")
		if not ready[key] then
			ready[key] = build(name, d, o, skin)
		end
		local m = ready[key]:Clone()
		local k = o.scale or 1
		local pose = o.pose or {}
		if type(pose) == "string" then
			pose = d.poses and d.poses[pose] or error(name .. " has no pose '" .. tostring(o.pose) .. "'", 2)
		end
		for n in pose do
			local known = false
			for _, h in d.hinges do
				known = known or h.mesh == n
			end
			if not known then
				error(name .. " has no hinge '" .. n .. "'", 2)
			end
		end
		local car = table.find(d.tags, "vehicle") ~= nil
		local first = true
		for _, h in d.hinges do
			local f = pose[h.mesh]
			local now = f or rest(h)
			local x
			for _, g in m:GetDescendants() do
				if g:GetAttribute("Hinge") == h.mesh or g.Name == h.mesh and g:IsA("BasePart") and not (g.Parent and g.Parent:GetAttribute("Hinge") == h.mesh) then
					x = g
					break
				end
			end
			if not x then
				continue
			end
			local spins = h.kind == "spin" or h.kind == "wind" or h.kind == "swing" or h.kind == "scale"
			if h.kind == "scale" then -- a curtain: pushed together round its point
				local s = V(h.to[1], h.to[2], h.to[3])
				local c = x:GetPivot().Position
				x:SetAttribute("OpenScale", s)
				if f then
					s = V(1, 1, 1):Lerp(s, f)
					for _, p in if x:IsA("Model") then x:GetDescendants() else { x } do
						if p:IsA("BasePart") then
							p.Size, p.CFrame = p.Size * s, CF(c + (p.Position - c) * s)
						end
					end
				end
				continue
			end
			local pivot = x:GetPivot()
			local frame = CF(pivot.Position) -- axes of the model, not of the pivot
			if f then
				local way = frame * turn(h, f, k) * frame:Inverse()
				if car then -- flat: what goes along is moved by hand
					for _, n in { h.mesh, table.unpack(h.with) } do
						local p = m:FindFirstChild(n) or m:FindFirstChild((string.gsub(h.mesh, "Door", "Win")))
						if p then
							p.CFrame = way * p.CFrame
						end
					end
				elseif x:IsA("Model") then
					x:PivotTo(way * pivot)
				else
					x.CFrame = way * x.CFrame
				end
			end
			if not spins and not car then
				local goal = if now > 0.5 and (h.kind == "slide" or now <= 1.5) then 0 else 1 -- the other end of its way
				local left = if h.kind == "slide"
					then CF(v3(h.move, k) * (goal - (if now > 1.5 or now < 0 then 0 else now)))
					else turn(h, goal, k) * turn(h, now, k):Inverse()
				local own = x:GetPivot().Rotation
				x:SetAttribute("Open", own:Inverse() * left * own)
				x:SetAttribute("Kind", if h.kind == "slide" then "slide" elseif h.small then "lever" else "door")
				local flag = if type(o.flag) == "table" then o.flag[h.mesh] elseif first then o.flag else nil
				if flag then
					x:SetAttribute("Flag", flag)
				end
				if first and o.sound then
					x:SetAttribute("Sound", o.sound)
				end
				first = false
			end
		end
		if o.id then
			m:SetAttribute("Id", o.id)
			local kind = if d.made == "camera" or d.made == "radio" then d.made elseif #d.lamps > 0 and table.find(d.tags, "breakable") then "lamp" else nil
			if kind == "camera" then
				m:SetAttribute("GuardCamera", o.id)
			end
			if kind then
				m:SetAttribute("Kind", kind)
			end
		end
		return m
	end
end
