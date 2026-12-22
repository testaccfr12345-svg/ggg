-- Offline Roblox simulator for the gun LocalScripts of THE HIT (runs in Lune, real CFrame/Vector3 math, fake clock).
-- usage: lune run sim.luau <scenario.json> <out.json>
-- scenario = { fps=60, dur=5, seed=1, jitter=0, scripts={"/abs/AKClient.client.lua", ...}, gun="AKM", events=[[t,"equip","AKM"],...], ammo=..., record="all" }
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local luau = require("@lune/luau")
local stdio = require("@lune/stdio")
local R = require("@lune/roblox")
local Vector3, Vector2, Color3 = R.Vector3, R.Vector2, R.Color3
local CFrame = setmetatable({ -- lune's own lookAt looks the wrong way, this one is like Roblox
	lookAt = function(at, to, up)
		local look = (to - at).Unit
		up = up or Vector3.new(0, 1, 0)
		local right = look:Cross(up)
		if right.Magnitude < 1e-4 then up = Vector3.new(1, 0, 0) right = look:Cross(up) end
		right = right.Unit
		return R.CFrame.fromMatrix(at, right, right:Cross(look), -look)
	end,
}, { __index = R.CFrame })
local realClock = os.clock
local T_START = realClock()

local HERE = process.env.GUNSIM or "."
local SC = serde.decode("json", fs.readFile(process.args[1]))
local OUT = process.args[2]

local now = 1000.0 -- game clock at start (never 0 so "-10" style defaults behave)
local T0 = now
local logs = {}
local function log(kind, ...)
	table.insert(logs, { math.floor((now - T0) * 1e5 + 0.5) / 1e5, kind, ... })
end

-- ===== deterministic random =====
local seed = SC.seed or 1
local rs = (seed * 7919 + 13) % 2147483647
local function rnd01()
	rs = (rs * 48271) % 2147483647
	return rs / 2147483647
end
local mathx = table.clone(math)
mathx.random = function(a, b)
	if a == nil then return rnd01() end
	if b == nil then a, b = 1, a end
	return a + math.floor(rnd01() * (b - a + 1))
end
mathx.randomseed = function() end

-- ===== scheduler =====
local queue = {}
local qn = 0
local function schedule(t, fn)
	qn += 1
	local e = { t = t, n = qn, fn = fn }
	table.insert(queue, e)
	return e
end
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		log("error", tostring(err))
		stdio.ewrite("THREAD ERROR " .. tostring(err) .. "\n")
	end
end
local taskx = {}
function taskx.spawn(fn, ...)
	local co = type(fn) == "thread" and fn or coroutine.create(fn)
	resume(co, ...)
	return co
end
function taskx.defer(fn, ...)
	local a = table.pack(...)
	local co = type(fn) == "thread" and fn or coroutine.create(fn)
	schedule(now, function() if coroutine.status(co) == "suspended" then resume(co, table.unpack(a, 1, a.n)) end end)
	return co
end
function taskx.delay(t, fn, ...)
	local a = table.pack(...)
	local co = coroutine.create(fn)
	schedule(now + (t or 0), function() if coroutine.status(co) == "suspended" then resume(co, table.unpack(a, 1, a.n)) end end)
	return co
end
function taskx.wait(t)
	local co = coroutine.running()
	local s = now
	schedule(now + math.max(t or 0, 1 / 240), function() resume(co) end)
	coroutine.yield()
	return now - s
end
function taskx.cancel(co) pcall(coroutine.close, co) end
local function runQueue()
	local guard = 0
	while true do
		local bi
		for i, e in queue do
			if e.t <= now + 1e-9 and (not bi or e.t < queue[bi].t or (e.t == queue[bi].t and e.n < queue[bi].n)) then bi = i end
		end
		if not bi then break end
		local e = table.remove(queue, bi)
		e.fn()
		guard += 1
		if guard > 10000 then error("scheduler loop") end
	end
end

-- ===== signals =====
local function Signal()
	local s = { c = {} }
	function s:Connect(fn)
		local c = { fn = fn, Connected = true }
		function c:Disconnect() c.Connected = false end
		table.insert(s.c, c)
		return c
	end
	s.ConnectParallel = s.Connect
	function s:Once(fn)
		local c
		c = s:Connect(function(...) c:Disconnect() fn(...) end)
		return c
	end
	function s:Wait()
		local co = coroutine.running()
		s:Once(function(...) resume(co, ...) end)
		return coroutine.yield()
	end
	function s:Fire(...)
		for _, c in table.clone(s.c) do
			if c.Connected then resume(coroutine.create(c.fn), ...) end
		end
	end
	return s
end

-- ===== instances =====
local PARTS = { Part = true, MeshPart = true, UnionOperation = true, WedgePart = true }
local JOINTS = { Motor6D = true, Weld = true, WeldConstraint = true, Motor = true }
local PARENT = { -- IsA chains we need
	Part = { "BasePart", "PVInstance", "FormFactorPart" }, MeshPart = { "BasePart", "PVInstance", "TriangleMeshPart" }, Model = { "PVInstance" }, Tool = { "BackpackItem", "Model", "PVInstance" },
	Motor6D = { "JointInstance", "Motor" }, Weld = { "JointInstance" }, WeldConstraint = {}, SpecialMesh = { "DataModelMesh", "FileMesh" }, Folder = {},
	LocalScript = { "BaseScript", "LuaSourceContainer" }, ModuleScript = { "LuaSourceContainer" },
}
local SIGNALS = {}
for w in string.gmatch("ChildAdded ChildRemoved DescendantAdded CharacterAdded CharacterRemoving Equipped Unequipped Activated Touched TouchEnded Heartbeat RenderStepped PreRender PreAnimation PreSimulation PostSimulation Stepped InputBegan InputEnded InputChanged JumpRequest Event StateChanged HealthChanged Died Destroying AncestryChanged Completed Ended OnClientEvent Jumping Running FreeFalling MoveToFinished WindowFocusReleased TouchTap", "%S+") do SIGNALS[w] = true end
local IMT = {}
local M = {}
local allParts = {}
local idc = 0
local function newInst(class, name)
	idc += 1
	local self = setmetatable({ _id = idc, ClassName = class, _p = { Name = name or class }, _ch = {}, _sig = {}, _attr = {}, _attrSig = {} }, IMT)
	local p = self._p
	if PARTS[class] then
		p.CFrame, p.Size, p.Transparency, p.LocalTransparencyModifier, p.Anchored = CFrame.new(), Vector3.new(4, 1, 2), 0, 0, false
		p.Color, p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = Color3.new(0.64, 0.64, 0.65), Vector3.zero, Vector3.zero
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.PivotOffset, p.Massless = true, true, true, true, CFrame.new(), false
		p.Mass = 1
	elseif class == "SpecialMesh" then
		p.Scale, p.Offset, p.VertexColor, p.MeshId, p.TextureId = Vector3.one, Vector3.zero, Vector3.one, "", ""
	elseif class == "Attachment" then
		p.CFrame = CFrame.new()
	elseif JOINTS[class] then
		p.C0, p.C1, p.Transform = CFrame.new(), CFrame.new(), CFrame.new()
	elseif class == "Model" or class == "Tool" then
		p.WorldPivot = CFrame.new()
		p._scale = 1
	elseif class == "Sound" then
		p.Volume, p.PlaybackSpeed, p.TimePosition, p.SoundId, p.TimeLength, p.IsPlaying = 0.5, 1, 0, "", 1, false
	elseif class == "Camera" then
		p.CFrame, p.FieldOfView, p.ViewportSize = CFrame.new(), 70, Vector2.new(896, 414)
	elseif class == "ParticleEmitter" or class == "Beam" or class == "Trail" then
		p.Enabled, p.Rate, p.TimeScale = true, 20, 1
	elseif class == "Humanoid" then
		p.Health, p.MaxHealth, p.WalkSpeed, p.JumpHeight, p.MoveDirection, p.CameraOffset = 100, 100, 12, 4.5, Vector3.zero, Vector3.zero
	elseif class == "PointLight" then
		p.Brightness, p.Range = 1, 8
	end
	return self
end
local function worldCF(part)
	local j = rawget(part, "_joint")
	local p = rawget(part, "_p")
	if p.Anchored or not j then return p.CFrame end
	local jp = rawget(j, "_p")
	local p0 = jp.Part0
	if not p0 or p0 == part then return p.CFrame end
	if j.ClassName == "WeldConstraint" then
		return worldCF(p0) * (jp._rel or CFrame.new())
	end
	return worldCF(p0) * jp.C0 * (jp.Transform or CFrame.new()) * jp.C1:Inverse()
end
local function sig(self, k)
	local s = rawget(self, "_sig")
	if not s[k] then s[k] = Signal() end
	return s[k]
end
IMT.__tostring = function(self) return rawget(self, "_p").Name end
IMT.__index = function(self, k)
	local m = M[k]
	if m then return m end
	local p = rawget(self, "_p")
	local cls = rawget(self, "ClassName")
	if PARTS[cls] then
		if k == "CFrame" then return worldCF(self) end
		if k == "Position" then return worldCF(self).Position end
		if k == "Rotation" or k == "Orientation" then local x, y, z = worldCF(self):ToOrientation() return Vector3.new(math.deg(x), math.deg(y), math.deg(z)) end
		if k == "Velocity" then return p.AssemblyLinearVelocity end
	elseif cls == "Attachment" then
		if k == "Position" then return p.CFrame.Position end
		if k == "WorldCFrame" or k == "WorldPosition" or k == "WorldAxis" then
			local par = p.Parent
			local w = (par and PARTS[par.ClassName]) and worldCF(par) * p.CFrame or p.CFrame
			return k == "WorldCFrame" and w or w.Position
		end
	end
	if k == "Parent" then return p.Parent end
	local v = p[k]
	if v ~= nil then return v end
	if SIGNALS[k] then return sig(self, k) end
	for _, c in rawget(self, "_ch") do if c.Name == k then return c end end
	return nil
end
local function detach(self)
	local p = rawget(self, "_p")
	local par = p.Parent
	if par then
		local ch = rawget(par, "_ch")
		local i = table.find(ch, self)
		if i then table.remove(ch, i) end
		p.Parent = nil
		if rawget(par, "_sig").ChildRemoved then sig(par, "ChildRemoved"):Fire(self) end
	end
end
IMT.__newindex = function(self, k, v)
	local p = rawget(self, "_p")
	local cls = rawget(self, "ClassName")
	if k == "Parent" then
		if p.Parent == v then return end
		if rawget(self, "_dead") and v then error("parent of destroyed " .. p.Name) end
		detach(self)
		if v then
			p.Parent = v
			table.insert(rawget(v, "_ch"), self)
			if rawget(v, "_sig").ChildAdded then sig(v, "ChildAdded"):Fire(self) end
		end
		return
	end
	if cls == "Attachment" then
		if k == "Position" then p.CFrame = CFrame.new(v) * p.CFrame.Rotation return end
		if k == "WorldPosition" then local w = self.WorldCFrame self.WorldCFrame = CFrame.new(v) * w.Rotation return end
		if k == "WorldCFrame" then p.CFrame = (p.Parent and PARTS[p.Parent.ClassName]) and worldCF(p.Parent):Inverse() * v or v return end
	end
	if PARTS[cls] then
		if k == "Position" then p.CFrame = CFrame.new(v) * worldCF(self).Rotation return end
		if k == "CFrame" then
			if rawget(self, "_joint") and not p.Anchored then log("warn", "CFrame set on jointed part " .. p.Name) end
			local x = v.X
			if x ~= x or v.Y ~= v.Y or v.Z ~= v.Z then log("error", "NaN CFrame on " .. p.Name) end
		end
	end
	if JOINTS[cls] then
		if k == "Part1" then
			if p.Part1 and rawget(p.Part1, "_joint") == self then rawset(p.Part1, "_joint", nil) end
			if v then
				if cls == "WeldConstraint" and p.Part0 then p._rel = worldCF(p.Part0):ToObjectSpace(worldCF(v)) end -- it keeps the parts as they are now
				rawset(v, "_joint", self)
			end
		end
		if k == "Transform" then
			local x = v.X
			if x ~= x or v.UpVector.X ~= v.UpVector.X then log("error", "NaN Transform on " .. p.Name) end
		end
	end
	if k == "Name" or k ~= nil then p[k] = v end
	if cls == "WeldConstraint" and p.Part0 and p.Part1 and not p._rel then p._rel = p.Part0.CFrame:ToObjectSpace(p.Part1.CFrame) end
	local s = rawget(self, "_sig")["prop_" .. tostring(k)]
	if s then s:Fire() end
end
function M:IsA(c)
	if self.ClassName == c or c == "Instance" then return true end
	local par = PARENT[self.ClassName]
	if par and table.find(par, c) then return true end
	return false
end
function M:GetChildren() return table.clone(rawget(self, "_ch")) end
function M:GetDescendants()
	local out = {}
	local function rec(i) for _, c in rawget(i, "_ch") do table.insert(out, c) rec(c) end end
	rec(self)
	return out
end
function M:FindFirstChild(n, deep)
	for _, c in rawget(self, "_ch") do if c.Name == n then return c end end
	if deep then for _, c in M.GetDescendants(self) do if c.Name == n then return c end end end
	return nil
end
function M:WaitForChild(n)
	local c = M.FindFirstChild(self, n)
	if not c then
		log("warn", "WaitForChild missing " .. tostring(n) .. " in " .. rawget(self, "_p").Name)
		return nil
	end
	return c
end
function M:FindFirstChildOfClass(c) for _, x in rawget(self, "_ch") do if x.ClassName == c then return x end end return nil end
function M:FindFirstChildWhichIsA(c, deep)
	for _, x in (deep and M.GetDescendants(self) or rawget(self, "_ch")) do if M.IsA(x, c) then return x end end
	return nil
end
function M:FindFirstAncestorOfClass(c) local p = self.Parent while p do if p.ClassName == c then return p end p = p.Parent end return nil end
function M:FindFirstAncestor(n) local p = self.Parent while p do if p.Name == n then return p end p = p.Parent end return nil end
function M:IsDescendantOf(o) local p = self.Parent while p do if p == o then return true end p = p.Parent end return false end
function M:GetFullName() local s, p = self.Name, self.Parent while p do s = p.Name .. "." .. s p = p.Parent end return s end
function M:Destroy()
	if rawget(self, "_sig").Destroying then sig(self, "Destroying"):Fire() end
	for _, c in M.GetChildren(self) do M.Destroy(c) end
	if JOINTS[self.ClassName] then
		local p1 = rawget(self, "_p").Part1
		if p1 and rawget(p1, "_joint") == self then
			local cf = worldCF(p1)
			rawset(p1, "_joint", nil)
			rawget(p1, "_p").CFrame = cf
		end
	end
	detach(self)
	rawset(self, "_dead", true)
end
function M:ClearAllChildren() for _, c in M.GetChildren(self) do M.Destroy(c) end end
function M:Clone()
	local map = {}
	local function rec(i)
		local n = newInst(i.ClassName, i.Name)
		map[i] = n
		local np = rawget(n, "_p")
		for k, v in rawget(i, "_p") do if k ~= "Parent" then np[k] = v end end
		for k, v in rawget(i, "_attr") do rawget(n, "_attr")[k] = v end
		for _, c in rawget(i, "_ch") do local cc = rec(c) rawget(cc, "_p").Parent = n table.insert(rawget(n, "_ch"), cc) end
		return n
	end
	local r = rec(self)
	for _, n in map do
		local np = rawget(n, "_p")
		for k, v in np do
			if k ~= "Parent" and type(v) == "table" and map[v] then np[k] = map[v] end
		end
		if JOINTS[n.ClassName] then
			if np.Part1 and map then
				rawset(np.Part1, "_joint", n)
			end
		end
	end
	return r
end
function M:SetAttribute(k, v)
	local a = rawget(self, "_attr")
	if a[k] == v then return end
	a[k] = v
	if self.Name == "LocalPlayer" then log("attr", k, v == nil and "nil" or v) end
	local s = rawget(self, "_attrSig")[k]
	if s then s:Fire() end
end
function M:GetAttribute(k) return rawget(self, "_attr")[k] end
function M:GetAttributes() return table.clone(rawget(self, "_attr")) end
function M:GetAttributeChangedSignal(k) local s = rawget(self, "_attrSig") if not s[k] then s[k] = Signal() end return s[k] end
function M:GetPropertyChangedSignal(k) return sig(self, "prop_" .. k) end
function M:GetPivot()
	if PARTS[self.ClassName] then return self.CFrame * rawget(self, "_p").PivotOffset end
	local pp = rawget(self, "_p").PrimaryPart
	if pp then return pp.CFrame * rawget(pp, "_p").PivotOffset end
	return rawget(self, "_p").WorldPivot
end
function M:PivotTo(cf)
	local old = M.GetPivot(self)
	local d = cf * old:Inverse()
	if PARTS[self.ClassName] then self.CFrame = cf * rawget(self, "_p").PivotOffset:Inverse() return end
	for _, x in M.GetDescendants(self) do if PARTS[x.ClassName] and not rawget(x, "_joint") then rawget(x, "_p").CFrame = d * rawget(x, "_p").CFrame end end
	rawget(self, "_p").WorldPivot = cf
end
function M:GetScale() return rawget(self, "_p")._scale or 1 end
function M:ScaleTo(s)
	local p = rawget(self, "_p")
	local f = s / (p._scale or 1)
	p._scale = s
	local piv = M.GetPivot(self)
	for _, x in M.GetDescendants(self) do
		local xp = rawget(x, "_p")
		if PARTS[x.ClassName] then
			local r = piv:ToObjectSpace(xp.CFrame)
			xp.CFrame = piv * (CFrame.new(r.Position * f) * r.Rotation)
			xp.Size = xp.Size * f
		elseif x.ClassName == "SpecialMesh" then
			xp.Scale = xp.Scale * f
			xp.Offset = xp.Offset * f
		elseif x.ClassName == "Attachment" then
			xp.CFrame = CFrame.new(xp.CFrame.Position * f) * xp.CFrame.Rotation
		elseif JOINTS[x.ClassName] and xp.C0 then
			xp.C0 = CFrame.new(xp.C0.Position * f) * xp.C0.Rotation
			xp.C1 = CFrame.new(xp.C1.Position * f) * xp.C1.Rotation
		end
	end
end
function M:Play()
	if self.ClassName == "Sound" then
		rawget(self, "_p").IsPlaying = true
		log("sound", self.SoundId, self.Volume, self.PlaybackSpeed)
	end
end
function M:Stop() rawget(self, "_p").IsPlaying = false end
function M:Pause() end
local FXR = {}
local FXE, FXN, FXS = {}, 0, {} -- particles for the picture tool: every Emit with all settings, live emitters per frame
local function kp(q, f) local o = {} for _, k in q.Keypoints do table.insert(o, f and { k.Time, k.Value.R, k.Value.G, k.Value.B } or { k.Time, k.Value }) end return o end
function M:Emit(n)
	log("emit", self.Texture or self.Name, n)
	if not SC.fx then return end
	local id = FXE[self]
	if not id then FXN += 1 id = FXN FXE[self] = id end
	local function g(k, d) local v = self[k] if v == nil then return d end return v end
	local e = { id = id, t = now - T0, n = n, tex = g("Texture", ""), life = { self.Lifetime.Min, self.Lifetime.Max }, speed = { g("Speed", R.NumberRange.new(0)).Min, g("Speed", R.NumberRange.new(0)).Max }, spread = g("SpreadAngle", R.Vector2.new(0, 0)).X, drag = g("Drag", 0), le = g("LightEmission", 0), li = g("LightInfluence", 1), lock = g("LockedToPart", false), dir = g("EmissionDirection", R.Enum.NormalId.Top).Name, orient = g("Orientation", R.Enum.ParticleOrientation.FacingCamera).Name, grid = g("FlipbookLayout", R.Enum.ParticleFlipbookLayout.None).Name, rnd = g("FlipbookStartRandom", false), z = g("ZOffset", 0), bright = g("Brightness", 1) }
	local a, w, q = g("Acceleration", Vector3.zero), g("Rotation", R.NumberRange.new(0)), g("RotSpeed", R.NumberRange.new(0))
	e.acc, e.rot, e.rs = { a.X, a.Y, a.Z }, { w.Min, w.Max }, { q.Min, q.Max }
	e.color = self.Color and kp(self.Color, true) or nil
	e.squash = self.Squash and self.Squash.Keypoints[1].Value or 0
	local c = self.Parent.WorldCFrame or worldCF(self.Parent)
	e.cf = { c:GetComponents() }
	table.insert(FXS, e)
	FXE["until" .. id] = { self, now + self.Lifetime.Max }
end
function M:Clear() local id = FXE[self] if id then FXE["until" .. id] = nil table.insert(FXS, { id = id, t = now - T0, clear = true }) end end
function M:Fire(...) sig(self, "Event"):Fire(...) end
function M:FireServer(...)
	local a = { ... }
	log("remote", tostring(a[1]))
end
local GROUND
local function boxHit(p, o, d) -- ray against a turned box: how far along the ray (0..1) and which side
	local cf, z = p.CFrame, p.Size
	local lo, ld = cf:PointToObjectSpace(o), cf:VectorToObjectSpace(d)
	local t0, t1, n = 0, 1, nil
	for i, c in { { lo.X, ld.X, z.X, cf.RightVector }, { lo.Y, ld.Y, z.Y, cf.UpVector }, { lo.Z, ld.Z, z.Z, -cf.LookVector } } do
		local h = c[3] / 2
		if math.abs(c[2]) < 1e-9 then
			if math.abs(c[1]) > h then return nil end
		else
			local u, v, g = (-h - c[1]) / c[2], (h - c[1]) / c[2], -1
			if u > v then u, v, g = v, u, 1 end
			if u > t0 then t0, n = u, c[4] * g end
			t1 = math.min(t1, v)
			if t0 > t1 then return nil end
		end
	end
	if n then return t0, n end
end
local function solidHit(ws, o, d, params) -- SC.solid: everything lying around and everybody standing there can be hit, like in Roblox (CanQuery = false does not help while CanCollide = true)
	local skip, best, bt, bn = params and params.FilterDescendantsInstances or {}, nil, 1, nil
	for _, p in ws:GetDescendants() do
		if p:IsA("BasePart") and p.Size and (p.CanQuery ~= false or p.CanCollide) then
			local out = false
			for _, f in skip do
				if f and (p == f or p:IsDescendantOf(f)) then out = true break end
			end
			if not out then
				local t, n = boxHit(p, o, d)
				if t and t < bt then best, bt, bn = p, t, n end
			end
		end
	end
	if best then return { Instance = best, Position = o + d * bt, Normal = bn, Material = best.Material or R.Enum.Material.SmoothPlastic, Distance = d.Magnitude * bt } end
end
function M:Raycast(o, d, params)
	local r = M.RaycastWorld(self, o, d)
	if SC.solid then
		local b = solidHit(self, o, d, params)
		if b and (not r or b.Distance < (r.Position - o).Magnitude) then return b end
	end
	return r
end
function M:RaycastWorld(o, d)
	if SC.rays and d.Magnitude > 100 then log("ray", { o.X, o.Y, o.Z }, { d.X, d.Y, d.Z }) end
	if SC.room then -- { walls (studs), roof (studs or 0), open sides (number of the 8 directions without a wall) }
		local u = d.Unit
		local k = u.Y > 0.9 and SC.room[2] or u.Y > -0.5 and math.floor((math.atan2(u.X, -u.Z) / (math.pi / 4)) % 8 + 0.5) % 8 >= (SC.room[3] or 0) and SC.room[1] or 0
		if k > 0 and k < d.Magnitude then return { Instance = { Name = "Room", Transparency = 0, Anchored = true, Color = Color3.fromRGB(120, 120, 120), IsA = function(_, c) return c == "BasePart" end, FindFirstAncestorOfClass = function() return nil end }, Position = o + u * k, Normal = -u, Material = R.Enum.Material.Concrete, Distance = k } end
	end
	if SC.wall and d.Z < 0 and o.Z > -SC.wall and o.Z + d.Z < -SC.wall then
		GROUND = GROUND or { Name = "Wall", Transparency = 0, Anchored = true, CanCollide = true, Size = Vector3.new(4, 12, 1), CFrame = CFrame.new(0, 0, -SC.wall), Color = Color3.fromRGB(table.unpack(SC.wallColor or { 150, 146, 138 })), IsA = function(_, c) return c == "BasePart" end, FindFirstAncestorOfClass = function() return nil end, IsDescendantOf = function() return false end }
		return { Instance = GROUND, Position = o + d * ((-SC.wall - o.Z) / d.Z), Normal = Vector3.new(0, 0, 1), Material = R.Enum.Material[SC.material or "Concrete"], Distance = d.Magnitude * ((-SC.wall - o.Z) / d.Z) }
	end
	if not SC.ground or d.Y >= 0 then return nil end
	local t = (SC.floorY or 0) - o.Y
	if t > 0 or t < d.Y then return nil end
	GROUND = GROUND or { Name = "Floor", Transparency = 0, Anchored = true, Size = Vector3.new(400, 1, 400), CFrame = CFrame.new(0, (SC.floorY or 0) - 0.5, 0), CanCollide = true, Color = Color3.fromRGB(110, 108, 104), IsA = function(_, c) return c == "BasePart" end, FindFirstAncestorOfClass = function() return nil end, IsDescendantOf = function() return false end }
	return { Instance = GROUND, Position = o + d * (t / d.Y), Normal = Vector3.new(0, 1, 0), Material = R.Enum.Material[SC.material or "Concrete"], Distance = t }
end
function M:Spherecast() return nil end
function M:GetServerTimeNow() return now end
function M:GetMaterialColor() return Color3.new(0.5, 0.5, 0.5) end
function M:BulkMoveTo(parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end
function M:WorldToViewportPoint(pos)
	local cf = self.CFrame
	local o = cf:PointToObjectSpace(pos)
	local vp = self.ViewportSize
	local t = math.tan(math.rad(self.FieldOfView) / 2)
	local z = -o.Z
	if z <= 0 then return Vector3.new(0, 0, z), false end
	local x, y = 0.5 + 0.5 * (o.X / z) / (t * vp.X / vp.Y), 0.5 - 0.5 * (o.Y / z) / t
	return Vector3.new(x * vp.X, y * vp.Y, z), x > 0 and x < 1 and y > 0 and y < 1
end
M.WorldToScreenPoint = M.WorldToViewportPoint
function M:GetState() return rawget(self, "_p")._state end
function M:GetPlayers() return { M.FindFirstChildOfClass(self, "Player") } end
function M:SetCoreGuiEnabled() end
function M:PreloadAsync() end
function M:IsKeyDown() return false end
function M:GetMouseDelta() return Vector2.zero end
function M:SetMemoryCategory() end

-- ===== services =====
local game = newInst("DataModel", "game")
local services = {}
local function service(n)
	if not services[n] then
		local s = newInst(n, n)
		services[n] = s
		rawget(s, "_p").Parent = game
		table.insert(rawget(game, "_ch"), s)
	end
	return services[n]
end
function M:GetService(n) return service(n) end
function M:FindService(n) return service(n) end
local workspace = service("Workspace")
local RS = service("ReplicatedStorage")
local Players = service("Players")
local RunService = service("RunService")
local UIS = service("UserInputService")
service("SoundService")
service("Lighting")
local camera = newInst("Camera", "Camera")
camera.Parent = workspace
workspace.CurrentCamera = camera
local terrain = newInst("Folder", "Terrain")
terrain.Parent = workspace
workspace.Terrain = terrain
workspace.Gravity = 196.2

local binds = {}
local bindN = 0
rawset(RunService, "BindToRenderStep", function(_, name, prio, fn) bindN += 1 table.insert(binds, { name = name, prio = type(prio) == "number" and prio or prio.Value, fn = fn, n = bindN }) table.sort(binds, function(a, b) if a.prio ~= b.prio then return a.prio < b.prio end return a.n < b.n end) end)
rawset(RunService, "UnbindFromRenderStep", function(_, name) for i = #binds, 1, -1 do if binds[i].name == name then table.remove(binds, i) end end end)
rawset(RunService, "IsStudio", function() return true end)
rawset(RunService, "IsClient", function() return true end)
rawset(RunService, "IsRunning", function() return true end)
local Debris = service("Debris")
rawset(Debris, "AddItem", function(_, i, t) schedule(now + (t or 10), function() if not rawget(i, "_dead") then M.Destroy(i) end end) end)
local TweenService = service("TweenService")
rawset(TweenService, "Create", function(_, inst, info, props)
	local t = { Completed = Signal() }
	function t:Play()
		schedule(now + (info and info.Time or 0), function()
			if not rawget(inst, "_dead") then for k, v in props do inst[k] = v end end
			t.Completed:Fire()
		end)
	end
	function t:Cancel() end
	return t
end)

-- ===== rigs exported from the place =====
local rigs = serde.decode("json", fs.readFile(HERE .. "/rigs/rigs.json"))
local function cfOf(t) return CFrame.new(table.unpack(t)) end
local function v3(t) return Vector3.new(t[1], t[2], t[3]) end
local SKIP = { Pose = true, Keyframe = true, KeyframeSequence = true, KeyframeMarker = true, NumberPose = true }
local function buildRig(rows)
	local list = {}
	for i, e in rows do
		if not SKIP[e.c] then
			local o = newInst(e.c, e.n)
			local p = rawget(o, "_p")
			if e.s then
				p.CFrame, p.Size, p.Color, p.Transparency = cfOf(e.cf), v3(e.s), Color3.new(e.col[1], e.col[2], e.col[3]), e.t
				p.PivotOffset = cfOf(e.pc)
				p.Material = e.mat
				if e.mid then p.MeshId, p.MeshSize = e.mid, v3(e.ms) end
			elseif e.c == "SpecialMesh" then
				p.MeshType, p.MeshId, p.Scale, p.Offset, p.VertexColor, p.TextureId = e.mt, e.mid, v3(e.sc), v3(e.off), v3(e.vc), e.tex
			elseif e.c == "Attachment" then
				p.CFrame = cfOf(e.cf)
			elseif e.c0 then
				p.C0, p.C1 = cfOf(e.c0), cfOf(e.c1)
			elseif e.piv then
				p.WorldPivot = cfOf(e.piv)
				p._scale = e.scale or 1
			end
			list[i] = o
		end
	end
	for i, e in rows do
		local o = list[i]
		if o then
			local p = rawget(o, "_p")
			if e.p0 and e.p0 > 0 then p.Part0 = list[e.p0] end
			if e.p1 and e.p1 > 0 then p.Part1 = list[e.p1] rawset(list[e.p1], "_joint", o) end
			if o.ClassName == "WeldConstraint" and p.Part0 and p.Part1 then p._rel = rawget(p.Part0, "_p").CFrame:ToObjectSpace(rawget(p.Part1, "_p").CFrame) end
			if e.prim and e.prim > 0 then p.PrimaryPart = list[e.prim] end
			local par = list[e.p]
			if par then p.Parent = par table.insert(rawget(par, "_ch"), o) end
		end
	end
	return list[1]
end
for name, rows in rigs do
	buildRig(rows).Parent = RS
end
local remote = newInst("RemoteEvent", "GunRemote")
remote.Parent = RS
newInst("RemoteEvent", "PlayerStance").Parent = RS

-- ===== modules =====
local env
local modCache = {}
local function compile(src, name)
	return luau.load(src, { debugName = name, environment = env, injectGlobals = false })
end
local GUNS = SC.gunsDir or "/home/user/ggg/arena/guns"
local function addModule(name, path)
	local m = newInst("ModuleScript", name)
	m.Source = fs.readFile(path) -- read here: file reads yield to Lune and must never happen inside a script thread
	m.Parent = RS
end
local mods = SC.modules or {}
local base = { GunConfig = GUNS .. "/GunConfig.lua", R870_AnimData = GUNS .. "/R870_AnimData.lua" }
for k, v in base do if mods[k] == nil then mods[k] = v end end
if mods.GunFx and mods.Crosshair == nil then mods.Crosshair = "/home/user/ggg/arena/player/Crosshair.lua" end
for k, v in mods do if fs.isFile(v) then addModule(k, v) end end

-- ===== player =====
local player = newInst("Player", "LocalPlayer")
player.Parent = Players
Players.LocalPlayer = player
player.UserId = 1
local backpack = newInst("Backpack", "Backpack")
backpack.Parent = player
local pgui = newInst("PlayerGui", "PlayerGui")
pgui.Parent = player
local hud = newInst("ScreenGui", "HitHUD")
hud.Parent = pgui
for _, n in { "FireDown", "FireUp", "ReloadPressed", "InspectPressed" } do newInst("BindableEvent", n).Parent = hud end
local char = newInst("Model", "Char")
local hrp = newInst("Part", "HumanoidRootPart")
hrp.Size = Vector3.new(2, 2, 1)
hrp.Anchored = true
hrp.Parent = char
local hum = newInst("Humanoid", "Humanoid")
hum.Parent = char
hum._state = "Running"
char.Parent = workspace
player.Character = char
for _, n in SC.tools or { "USP Compact", "USP Compact SD", "Desert Eagle", "Gold Desert Eagle", "AKM", "Mini Uzi", "Remington 870" } do
	newInst("Tool", n).Parent = backpack
end

-- ===== environment =====
local EnumX = R.Enum
local G = {}
env = {
	game = game, workspace = workspace, script = newInst("LocalScript", "Script"), Enum = EnumX, _G = G, shared = {},
	CFrame = CFrame, Vector3 = Vector3, Vector2 = Vector2, Color3 = Color3, UDim2 = R.UDim2, UDim = R.UDim, NumberRange = R.NumberRange, NumberSequence = R.NumberSequence, NumberSequenceKeypoint = R.NumberSequenceKeypoint,
	ColorSequence = R.ColorSequence, ColorSequenceKeypoint = R.ColorSequenceKeypoint, BrickColor = R.BrickColor, Rect = R.Rect, Region3 = R.Region3, Ray = R.Ray, PhysicalProperties = R.PhysicalProperties,
	RaycastParams = { new = function() return {} end }, OverlapParams = { new = function() return {} end },
	TweenInfo = { new = function(t, ...) return { Time = t or 1 } end },
	Instance = { new = function(c, parent) local i = newInst(c) if parent then i.Parent = parent end return i end },
	math = mathx, string = string, table = table, bit32 = bit32, buffer = buffer, utf8 = utf8, coroutine = coroutine, vector = vector,
	os = { clock = function() return now end, time = function() return math.floor(now) end, date = os.date, difftime = os.difftime },
	task = taskx, tick = function() return now end, time = function() return now - T0 end, elapsedTime = function() return now - T0 end,
	wait = taskx.wait, delay = taskx.delay, spawn = taskx.spawn,
	print = function(...) local a = {} for i, v in { ... } do a[i] = tostring(v) end log("print", table.concat(a, " ")) end,
	warn = function(...) local a = {} for i, v in { ... } do a[i] = tostring(v) end log("warn", table.concat(a, " ")) end,
	pairs = pairs, ipairs = ipairs, next = next, type = type, typeof = typeof, tostring = tostring, tonumber = tonumber, pcall = pcall, xpcall = xpcall, error = error, assert = assert, select = select, unpack = table.unpack,
	setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset, rawequal = rawequal, rawlen = rawlen, newproxy = newproxy, _VERSION = _VERSION,
}
env.require = function(m)
	if modCache[m] ~= nil then return modCache[m] end
	local f = compile(m.Source, m.Name)
	local r = f()
	modCache[m] = r
	return r
end

-- ===== player motion + default first person camera =====
local pos, vel = Vector3.new(0, 0, 0), Vector3.zero
local wish, speed = Vector3.zero, 12 -- wish = local (x right, z forward) direction
local vy, onGround = 0, true
local yawRate, pitchRate = 0, 0
local lookTweens = {}
hrp.CFrame = CFrame.new(pos)
camera.CFrame = CFrame.new(0, 1.5, 0)
local HEAD = Vector3.new(0, 1.5, 0)
local function lookAngles(lv)
	return math.atan2(-lv.X, -lv.Z), math.asin(math.clamp(lv.Y, -1, 1))
end
local function playerStep(dt)
	local yaw = lookAngles(camera.CFrame.LookVector)
	local flat = CFrame.Angles(0, yaw, 0)
	local target = Vector3.zero
	if wish.Magnitude > 0 then target = flat:VectorToWorldSpace(Vector3.new(wish.X, 0, -wish.Z)).Unit * speed end
	hum.MoveDirection = wish.Magnitude > 0 and target.Unit or Vector3.zero
	local k = 1 - math.exp(-dt / (onGround and 0.06 or 0.4))
	vel = vel:Lerp(target, k)
	if not onGround then
		vy -= 196.2 * dt
		local y = pos.Y + vy * dt
		if vy < 0 and hum:GetState() ~= EnumX.HumanoidStateType.Freefall then hum._state = EnumX.HumanoidStateType.Freefall hum.StateChanged:Fire(EnumX.HumanoidStateType.Jumping, hum._state) end
		if y <= 0 then
			y = 0
			onGround = true
			hum._state = EnumX.HumanoidStateType.Landed
			hum.StateChanged:Fire(EnumX.HumanoidStateType.Freefall, EnumX.HumanoidStateType.Landed)
			log("land", vy)
			vy = 0
		end
		pos = Vector3.new(pos.X, y, pos.Z)
	else
		hum._state = EnumX.HumanoidStateType.Running
	end
	pos = pos + vel * dt
	hum.FloorMaterial = onGround and EnumX.Material.Concrete or EnumX.Material.Air
	hrp.CFrame = CFrame.new(pos) * flat
	hrp.AssemblyLinearVelocity = Vector3.new(vel.X, vy, vel.Z)
end
hum._state = EnumX.HumanoidStateType.Running
hum.FloorMaterial = EnumX.Material.Concrete

-- ===== load the scripts =====
for _, path in SC.scripts do
	local f = compile(fs.readFile(path), string.match(path, "([^/]+)$"))
	taskx.spawn(f)
end

-- ===== recording =====
local ids, statics, frames = {}, {}, {}
local function r5(x) return math.floor(x * 1e5 + 0.5) / 1e5 end
local function comps(cf)
	local t = { cf:GetComponents() }
	for i = 1, 12 do t[i] = r5(t[i]) end
	return t
end
local function partInfo(p)
	local i = { name = p.Name, size = { r5(p.Size.X), r5(p.Size.Y), r5(p.Size.Z) }, col = { r5(p.Color.R), r5(p.Color.G), r5(p.Color.B) }, mat = tostring(p.Material) }
	local sm = M.FindFirstChildOfClass(p, "SpecialMesh")
	if sm then
		i.mesh, i.scale, i.off = sm.MeshId, { sm.Scale.X, sm.Scale.Y, sm.Scale.Z }, { sm.Offset.X, sm.Offset.Y, sm.Offset.Z }
	elseif p.ClassName == "MeshPart" then
		i.mesh, i.msize = p.MeshId, { p.MeshSize.X, p.MeshSize.Y, p.MeshSize.Z }
	end
	local top = p.Parent
	while top and top.Parent and top.Parent ~= camera and top.Parent ~= workspace do top = top.Parent end
	i.group = top and top.Name or ""
	return i
end
local function record(dt)
	local cam = camera.CFrame
	local inv = cam:Inverse()
	local list, hidden = {}, {}
	local function add(p, world)
		local t = p.Transparency + p.LocalTransparencyModifier
		local hid = t >= 0.98
		if hid and p.Name ~= "Gun" and p.Name ~= "Muzzle" and p.Name ~= "Magazine" and p.Name ~= "Mag" and p.Name ~= "LeftArm" then return end
		if not ids[p] then
			table.insert(statics, partInfo(p))
			ids[p] = #statics
			statics[#statics].world = world or nil
		end
		table.insert(hid and hidden or list, { ids[p], comps(inv * worldCF(p)) })
	end
	for _, x in M.GetDescendants(camera) do if PARTS[x.ClassName] then add(x) end end
	for _, x in rawget(workspace, "_ch") do
		if PARTS[x.ClassName] and not x.Anchored then
			add(x, true)
			for _, y in rawget(x, "_ch") do if PARTS[y.ClassName] then add(y, true) end end
		end
	end
	local f = { t = r5(now - T0), dt = r5(dt), cam = comps(cam), parts = list, hid = hidden, v = { r5(vel.X), r5(vy), r5(vel.Z) } }
	if SC.fx then
		f.fx = {}
		for _, x in M.GetDescendants(camera) do
			if x.ClassName == "ParticleEmitter" and (x.Rate or 0) > 0 then
				local acc = (FXR[x] or 0) + x.Rate * dt
				while acc >= 1 do acc -= 1 x:Emit(1) end
				FXR[x] = acc
			end
		end
		for id = 1, FXN do
			local u = FXE["until" .. id]
			if u and u[2] >= now - 0.05 then local c = u[1].Parent.WorldCFrame or worldCF(u[1].Parent) table.insert(f.fx, { id = id, cf = { c:GetComponents() }, size = kp(u[1].Size), tr = u[1].Transparency and kp(u[1].Transparency) or { { 0, 0 }, { 1, 0 } } }) end
		end
		for _, x in M.GetDescendants(camera) do
			if x.ClassName == "PointLight" and (x.Brightness or 0) > 0 then local c = x.Parent.WorldCFrame or worldCF(x.Parent) f.light = { x.Brightness, x.Range, c.X, c.Y, c.Z } end
			if x.ClassName == "Beam" and x.Enabled then local a, b = x.Attachment0.WorldCFrame, x.Attachment1.WorldCFrame f.beam = { x.Texture, x.Width0, x.Width1, a.X, a.Y, a.Z, b.X, b.Y, b.Z } end
		end
	end
	if SC.probe then
		local ok, r = pcall(SC._probe, G)
		if ok then f.probe = r elseif not SC.PROBE_ERR then SC.PROBE_ERR = true print('PROBE ' .. tostring(r)) end
	end
	if SC.wallMove then local m = SC.wallMove local u = math.clamp((now - m[3]) / m[4], 0, 1) SC.wall = m[1] + (m[2] - m[1]) * u end
	f.wall = SC.wall
	table.insert(frames, f)
end
if SC.probe then
	SC._probe = compile("local G = ... " .. SC.probe, "probe")
end

-- ===== events =====
local current = nil
local handlers = {}
function handlers.equip(name)
	if current then handlers.unequip() end
	local tool = backpack:FindFirstChild(name)
	if not tool then log("error", "no tool " .. tostring(name)) return end
	tool.Parent = char
	current = tool
	tool.Equipped:Fire()
end
function handlers.unequip()
	if not current then return end
	local tool = current
	current = nil
	tool.Parent = backpack
	tool.Unequipped:Fire()
end
function handlers.fire_down() hud.FireDown:Fire() end
function handlers.fire_up() hud.FireUp:Fire() end
function handlers.tap() hud.FireDown:Fire() taskx.delay(0.05, function() hud.FireUp:Fire() end) end
function handlers.reload() hud.ReloadPressed:Fire() end
function handlers.inspect() hud.InspectPressed:Fire() end
function handlers.move(x, z, spd) wish = Vector3.new(x or 0, 0, z or 0) if spd then speed = spd end end
function handlers.speed(s) speed = s hum.WalkSpeed = s end
function handlers.sprint(on) player:SetAttribute("Sprint", on) speed = on and 20 or 12 hum.WalkSpeed = speed end
function handlers.crouch(on) player:SetAttribute("Crouch", on) speed = on and 6 or 12 hum.WalkSpeed = speed end
function handlers.jump() if onGround then onGround = false vy = math.sqrt(2 * 196.2 * 4.5) hum._state = EnumX.HumanoidStateType.Jumping hum.StateChanged:Fire(EnumX.HumanoidStateType.Running, hum._state) end end
function handlers.look(yawDeg, pitchDeg, dur) table.insert(lookTweens, { t0 = now, d = dur or 0.2, y = math.rad(yawDeg), p = math.rad(pitchDeg or 0), done = 0 }) end
function handlers.lookrate(y, p) yawRate, pitchRate = math.rad(y), math.rad(p or 0) end
function handlers.attr(k, v) player:SetAttribute(k, v) end
function handlers.die() hum.Health = 0 end
function handlers.enemy(...) sig(game:GetService("ReplicatedStorage"):FindFirstChild("EnemyRemote"), "OnClientEvent"):Fire(...) end
function handlers.enemyshot(x, y, z) sig(game:GetService("ReplicatedStorage"):FindFirstChild("EnemyRemote"), "OnClientEvent"):Fire("shot", workspace.Enemies:FindFirstChild("Soldier"), Vector3.new(0, 1.5, -12), Vector3.new(x, y, z)) end
function handlers.wall(to, dur) SC.wallMove = { SC.wall or 30, to, now, dur or 0.001 } SC.wall = SC.wall or 30 end -- a wall in front of the player glides to this distance
function handlers.respawn()
	hum.Health = 100
	player.CharacterAdded:Fire(char)
end
function handlers.lua(src) compile("local G, player, hum = ... " .. src, "evt")(G, player, hum) end

local PROF = {}
local events = SC.events or {}
table.sort(events, function(a, b) return a[1] < b[1] end)
local ei = 1
local fps = SC.fps or 60
local n = 0
local maxT = SC.dur or 3
local stepErr = {}
while now - T0 < maxT do
	n += 1
	local dt = 1 / fps
	if SC.jitter and SC.jitter > 0 then dt = dt * (1 + (rnd01() * 2 - 1) * SC.jitter) end
	if SC.hitches then for _, h in SC.hitches do if now - T0 <= h[1] and now - T0 + dt > h[1] then dt = h[2] end end end
	now += dt
	while events[ei] and events[ei][1] <= now - T0 + 1e-9 do
		local e = events[ei]
		ei += 1
		log("event", e[2], e[3] == nil and "" or tostring(e[3]))
		local h = handlers[e[2]]
		if not h then error("unknown event " .. tostring(e[2])) end
		h(e[3], e[4], e[5], e[6])
	end
	playerStep(dt)
	-- loose parts: simple ballistics (casings, dropped magazines)
	for _, x in rawget(workspace, "_ch") do
		if PARTS[x.ClassName] and not rawget(x, "_p").Anchored then
			local p = rawget(x, "_p")
			local pull = 196.2
			for _, k in rawget(x, "_ch") do if k.ClassName == "VectorForce" and k.Force then pull -= k.Force.Y / (p.Mass or 1) end end
			p.AssemblyLinearVelocity = p.AssemblyLinearVelocity - Vector3.new(0, pull * dt, 0)
			local w = p.AssemblyAngularVelocity
			local a = w.Magnitude * dt
			local rot = p.CFrame.Rotation
			if a > 1e-6 then rot = CFrame.fromAxisAngle(w.Unit, a) * rot end
			p.CFrame = CFrame.new(p.CFrame.Position + p.AssemblyLinearVelocity * dt) * rot
		end
	end
	runQueue()
	-- default camera (reads its own look back, like Roblox)
	local yaw, pitch = lookAngles(camera.CFrame.LookVector)
	yaw += yawRate * dt
	pitch += pitchRate * dt
	for i = #lookTweens, 1, -1 do
		local l = lookTweens[i]
		local u = math.clamp((now - l.t0) / l.d, 0, 1)
		local s = u * u * (3 - 2 * u)
		yaw += l.y * (s - l.done)
		pitch += l.p * (s - l.done)
		l.done = s
		if u >= 1 then table.remove(lookTweens, i) end
	end
	pitch = math.clamp(pitch, math.rad(-80), math.rad(80))
	local camDone = false
	local function camStep()
		camDone = true
		camera.CFrame = CFrame.new(pos + HEAD + hum.CameraOffset) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	end
	for _, b in table.clone(binds) do
		if not camDone and b.prio > 200 then camStep() end
		local co = coroutine.create(b.fn)
		local c0, m0 = realClock(), SC.profile and gcinfo() or 0
		local ok, err = coroutine.resume(co, dt)
		if SC.profile then
			local pr = PROF[b.name] or { t = 0, n = 0, kb = 0 }
			PROF[b.name] = pr
			pr.t += realClock() - c0
			pr.n += 1
			pr.kb += math.max(0, gcinfo() - m0)
		end
		if not ok then
			if not stepErr[err] then
				stepErr[err] = true
				log("error", b.name .. ": " .. tostring(err))
				stdio.ewrite("STEP ERROR " .. b.name .. ": " .. tostring(err) .. "\n" .. debug.traceback(co) .. "\n")
			end
		end
	end
	if not camDone then camStep() end
	rawget(RunService, "_sig").RenderStepped = rawget(RunService, "_sig").RenderStepped or Signal()
	sig(RunService, "RenderStepped"):Fire(dt)
	sig(RunService, "PreRender"):Fire(dt)
	if not SC.profile then record(dt) end
	sig(RunService, "Heartbeat"):Fire(dt)
end
fs.writeFile(OUT, serde.encode("json", { scenario = SC.name or "", gun = SC.gun, fps = fps, statics = statics, frames = frames, logs = logs, fx = SC.fx and FXS or nil }))
if SC.profile then for n, p in PROF do print(string.format("PROF %s %.1f us/frame %.2f KB/frame", n, p.t / p.n * 1e6, p.kb / p.n)) end end
local errs = 0
for _, l in logs do if l[2] == "error" then errs += 1 end end
print(string.format("sim ok: %d frames, %d parts, %d errors, %.2fs", #frames, #statics, errs, realClock() - T_START))
