-- A tiny Roblox out of plain Luau: only what the director, the hub, MissionClient, Props and the bots need. Time is simulated: a whole mission takes a second or two.
-- Strict where the real engine is strict (names of attributes, tables in remotes, dead instances). Everything lies in one world: server and client share it, remotes take LAG seconds.
-- tests/world.py puts the sources behind this text. What it can not prove: physics, looks, order of messages against properties. For that there is tests/run.py
local rawtypeof = typeof
local NOW, T0 = 1000, 1000
local LOG = {}
local function log(kind, ...) local w = {} for i = 1, select("#", ...) do w[i] = tostring((select(i, ...))) end table.insert(LOG, string.format("%7.1f %s %s", NOW - T0, kind, table.concat(w, " "))) end
local _G = {}
local os = { clock = function() return NOW end, time = function() return 1766000000 + math.floor(NOW) end }
local print = function(...) log("print", ...) end
local warn = function(...) log("WARN", ...) end
-- ===== threads
local queue, qn = {}, 0
local function schedule(t, fn) qn += 1 table.insert(queue, { t = t, n = qn, fn = fn }) end
local function resume(co, ...) local ok, err = coroutine.resume(co, ...) if not ok then log("ERROR", err, debug.traceback(co)) end end
local task = {}
function task.spawn(f, ...) local co = type(f) == "thread" and f or coroutine.create(f) resume(co, ...) return co end
function task.defer(f, ...) local a, co = table.pack(...), type(f) == "thread" and f or coroutine.create(f) schedule(NOW, function() resume(co, table.unpack(a, 1, a.n)) end) return co end
function task.delay(t, f, ...) local a, co = table.pack(...), coroutine.create(f) schedule(NOW + math.max(t or 0, 0), function() resume(co, table.unpack(a, 1, a.n)) end) return co end
function task.wait(t) local co, from = coroutine.running(), NOW schedule(NOW + math.max(t or 0, 0.001), function() resume(co, NOW - from) end) return coroutine.yield() end
function task.cancel() end
local function Signal() local s = { list = {} } function s:Connect(fn) local c = { on = true, fn = fn, Connected = true } function c:Disconnect() c.on, c.Connected = false, false local i = table.find(s.list, c) if i then table.remove(s.list, i) end end table.insert(s.list, c) return c end
	function s:Once(fn) local c c = s:Connect(function(...) c:Disconnect() fn(...) end) return c end
	function s:Wait() local co = coroutine.running() s:Once(function(...) resume(co, ...) end) return coroutine.yield() end
	function s:Fire(...) for _, c in table.clone(s.list) do if c.on then task.spawn(c.fn, ...) end end end return s end
-- ===== Vector3, CFrame
local V3 = {} local Vector3 = {}
local function v3(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3) end
local function dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
local function cross(a, b) return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
local VM = { Dot = dot, Cross = cross, Lerp = function(a, b, u) return a + (b - a) * u end, Abs = function(a) return v3(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) end,
	Max = function(a, b) return v3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end, Min = function(a, b) return v3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end }
V3.__index = function(v, k) if k == "Magnitude" then return math.sqrt(dot(v, v)) elseif k == "Unit" then local m = math.sqrt(dot(v, v)) return v3(v.X / m, v.Y / m, v.Z / m) elseif VM[k] then return VM[k] end error("Vector3 has no " .. tostring(k)) end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end V3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3.__mul = function(a, b) if type(a) == "number" then return v3(a * b.X, a * b.Y, a * b.Z) elseif type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
V3.__div = function(a, b) return v3(a.X / b, a.Y / b, a.Z / b) end V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end V3.__tostring = function(a) return string.format("%.2f, %.2f, %.2f", a.X, a.Y, a.Z) end
Vector3.new, Vector3.zero, Vector3.one, Vector3.xAxis, Vector3.yAxis, Vector3.zAxis = v3, v3(0, 0, 0), v3(1, 1, 1), v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
local V2 = {} V2.__index = V2 local Vector2 = { new = function(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, V2) end }
local CF = {} local CFrame = {} -- p = place, r u b = right, up, back
local function mk(p, r, u, b) return setmetatable({ p = p, r = r, u = u, b = b }, CF) end
local function rot(c, v) return c.r * v.X + c.u * v.Y + c.b * v.Z end
local function unrot(c, v) return v3(dot(v, c.r), dot(v, c.u), dot(v, c.b)) end
local CM = {}
function CM.PointToObjectSpace(c, v) return unrot(c, v - c.p) end function CM.PointToWorldSpace(c, v) return rot(c, v) + c.p end
function CM.VectorToWorldSpace(c, v) return rot(c, v) end function CM.VectorToObjectSpace(c, v) return unrot(c, v) end
function CM.Inverse(c) local r, u, b = v3(c.r.X, c.u.X, c.b.X), v3(c.r.Y, c.u.Y, c.b.Y), v3(c.r.Z, c.u.Z, c.b.Z) local i = mk(v3(0, 0, 0), r, u, b) i.p = -rot(i, c.p) return i end
function CM.ToObjectSpace(c, d) return c:Inverse() * d end function CM.ToWorldSpace(c, d) return c * d end
function CM.Lerp(a, b, u) local r, up = a.r:Lerp(b.r, u), a.u:Lerp(b.u, u) if r.Magnitude < 0.01 or up.Magnitude < 0.01 then r, up = b.r, b.u end r = r.Unit local k = cross(r, up).Unit return mk(a.p:Lerp(b.p, u), r, cross(k, r), k) end
function CM.GetComponents(c) return c.p.X, c.p.Y, c.p.Z, c.r.X, c.u.X, c.b.X, c.r.Y, c.u.Y, c.b.Y, c.r.Z, c.u.Z, c.b.Z end
CF.__index = function(c, k) if CM[k] then return CM[k] elseif k == "Position" then return c.p elseif k == "LookVector" then return -c.b elseif k == "RightVector" then return c.r elseif k == "UpVector" then return c.u elseif k == "Rotation" then return mk(v3(0, 0, 0), c.r, c.u, c.b) elseif k == "X" or k == "Y" or k == "Z" then return c.p[k] end error("CFrame has no " .. tostring(k)) end
CF.__mul = function(a, b) if getmetatable(b) == V3 then return rot(a, b) + a.p end return mk(rot(a, b.p) + a.p, rot(a, b.r), rot(a, b.u), rot(a, b.b)) end
CF.__add = function(a, b) return mk(a.p + b, a.r, a.u, a.b) end CF.__sub = function(a, b) return mk(a.p - b, a.r, a.u, a.b) end CF.__tostring = function(c) return "CFrame " .. tostring(c.p) end
CF.__eq = function(a, b) return a.p == b.p and a.r == b.r and a.u == b.u end
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
function CFrame.new(a, b, c, ...) if type(a) == "number" then if ... then local r00, r01, r02, r10, r11, r12, r20, r21, r22 = ... return mk(v3(a, b, c), v3(r00, r10, r20), v3(r01, r11, r21), v3(r02, r12, r22)) end return mk(v3(a, b, c), X, Y, Z) elseif a and b then return CFrame.lookAt(a, b) end return mk(a or v3(0, 0, 0), X, Y, Z) end
function CFrame.lookAt(a, b, up) local k = (a - b).Unit local r = cross(up or Y, k) if r.Magnitude < 1e-4 then r = X end r = r.Unit return mk(a, r, cross(k, r), k) end
function CFrame.fromAxisAngle(ax, t) ax = ax.Unit local c, s = math.cos(t), math.sin(t) local function f(v) return v * c + cross(ax, v) * s + ax * (dot(ax, v) * (1 - c)) end return mk(v3(0, 0, 0), f(X), f(Y), f(Z)) end
function CFrame.Angles(x, y, z) return CFrame.fromAxisAngle(X, x) * CFrame.fromAxisAngle(Y, y) * CFrame.fromAxisAngle(Z, z) end CFrame.fromEulerAnglesXYZ = CFrame.Angles
CFrame.identity = CFrame.new()
function CFrame.fromMatrix(p, r, u, b) return mk(p, r, u, b or cross(r, u).Unit) end CFrame.fromOrientation = function(x, y, z) return CFrame.Angles(0, y, 0) * CFrame.Angles(x, 0, 0) * CFrame.Angles(0, 0, z) end CFrame.fromEulerAnglesYXZ = CFrame.fromOrientation
local C3 = {} C3.__index = { Lerp = function(a, b, u) return setmetatable({ R = a.R + (b.R - a.R) * u, G = a.G + (b.G - a.G) * u, B = a.B + (b.B - a.B) * u }, C3) end }
local Color3 = { new = function(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C3) end } Color3.fromRGB = function(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
local UDim2 = { new = function() return {} end, fromOffset = function() return {} end, fromScale = function() return {} end } local UDim = { new = function() return {} end }
local Enum = setmetatable({}, { __index = function(t, k) local e = setmetatable({}, { __index = function(_, n) if k == "RenderPriority" then return { Value = 200 } end local i = setmetatable({ Name = n }, { __tostring = function() return "Enum." .. k .. "." .. n end }) return i end }) rawset(t, k, e) return e end })
do local cache = {} local old = Enum Enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, n) local key = k .. "." .. n cache[key] = cache[key] or old[k][n] return cache[key] end }) end }) end
-- ===== instances
local MT, Inst = {}, {}
local SIGNALS = {} for s in string.gmatch("ChildAdded ChildRemoved DescendantAdded DescendantRemoving Destroying AncestryChanged OnServerEvent OnClientEvent Event PlayerAdded PlayerRemoving CharacterAdded Heartbeat RenderStepped PreRender Stepped Died HealthChanged StateChanged AttributeChanged Equipped Unequipped MenuOpened MenuClosed WindowFocusReleased WindowFocused InputBegan InputEnded InputChanged Touched Changed", "%S+") do SIGNALS[s] = true end
local KNOWN = { PrimaryPart = 1, Character = 1, Parent = 1, CollisionGroup = 1, LocalTransparencyModifier = 1 } -- nil is an answer for these
local PARTS = { Part = 1, MeshPart = 1, WedgePart = 1, SpawnLocation = 1 }
local LIGHTS = { PointLight = 1, SpotLight = 1, SurfaceLight = 1 }
local function make(class, name) return setmetatable({ _p = { class = class, name = name or class, attrs = {}, kids = {}, sig = {}, props = {}, attrsig = {}, propsig = {} } }, MT) end
local function typeof(x) local m = type(x) == "table" and getmetatable(x) if m == MT then return "Instance" elseif m == V3 then return "Vector3" elseif m == V2 then return "Vector2" elseif m == CF then return "CFrame" elseif m == C3 then return "Color3" end return rawtypeof(x) end
local realtype = type
local type = function(x) local t = typeof(x) if t == "Instance" or t == "CFrame" or t == "Color3" then return "userdata" elseif t == "Vector3" or t == "Vector2" then return "vector" end return realtype(x) end
local function sig(self, k) local p = self._p p.sig[k] = p.sig[k] or Signal() return p.sig[k] end
local BASE = function(s) return PARTS[s._p.class] ~= nil end
MT.__tostring = function(s) return rawget(s, "_p").name end
MT.__index = function(self, k) local p = rawget(self, "_p") if k == "Name" then return p.name elseif k == "ClassName" then return p.class elseif k == "Parent" then return p.parent elseif Inst[k] then return Inst[k] elseif SIGNALS[k] then return sig(self, k) elseif p.props[k] ~= nil then return p.props[k] end
	if k == "Position" and p.props.CFrame then return p.props.CFrame.Position end
	if k == "WorldPosition" and p.props.WorldPosition == nil and p.class == "Attachment" then return p.parent and p.parent.Position or v3(0, 0, 0) end
	if k == "WorldCFrame" and p.class == "Attachment" then return (p.parent and p.parent.CFrame or CFrame.new()) * (p.props.CFrame or CFrame.new()) end
	for _, c in p.kids do if c._p.name == k then return c end end
	if KNOWN[k] then return nil end
	error(k .. " is not a valid member of " .. p.class .. " \"" .. p.name .. "\"", 2) end
local function unparent(self) local p = self._p local old = p.parent if old then local i = table.find(old._p.kids, self) if i then table.remove(old._p.kids, i) end p.parent = nil if old._p.sig.ChildRemoved then old._p.sig.ChildRemoved:Fire(self) end end end
MT.__newindex = function(self, k, v) local p = rawget(self, "_p") if k == "Name" then p.name = v elseif k == "Parent" then if p.dead and v then error("The Parent property of " .. p.name .. " is locked", 2) end if p.parent == v then return end unparent(self) if v then p.parent = v table.insert(v._p.kids, self) if v._p.sig.ChildAdded then v._p.sig.ChildAdded:Fire(self) end end if p.sig.AncestryChanged then p.sig.AncestryChanged:Fire(self, v) end
	elseif k == "Health" then local n = math.clamp(v, 0, p.props.MaxHealth or 100) local was = p.props.Health p.props.Health = n if was ~= n then sig(self, "HealthChanged"):Fire(n) if n <= 0 and not (p.props.noDeath) then sig(self, "Died"):Fire() end end
	else if k == "Position" then k, v = "CFrame", mk(v, X, Y, Z) end local was = p.props[k] p.props[k] = v if p.propsig[k] and was ~= v then p.propsig[k]:Fire() end end end
local ALLOWED = { string = 1, number = 1, boolean = 1, Vector3 = 1, Vector2 = 1, CFrame = 1, Color3 = 1, ["nil"] = 1 }
function Inst:SetAttribute(k, v) if realtype(k) ~= "string" or #k > 100 or #k == 0 or not string.match(k, "^[%w_%.%-/]+$") then error("SetAttribute: '" .. tostring(k) .. "' is not a valid attribute name", 2) end if not ALLOWED[typeof(v)] then error("SetAttribute: " .. typeof(v) .. " is not a supported attribute type", 2) end if v ~= v then error("NaN in " .. k, 2) end
	local p = self._p local old = p.attrs[k] p.attrs[k] = v if old ~= v then if p.attrsig[k] then p.attrsig[k]:Fire() end if p.sig.AttributeChanged then p.sig.AttributeChanged:Fire(k) end end end
function Inst:GetAttribute(k) if k == nil then error("GetAttribute without a name", 2) end return self._p.attrs[k] end
function Inst:GetAttributes() return table.clone(self._p.attrs) end
function Inst:GetAttributeChangedSignal(k) local p = self._p p.attrsig[k] = p.attrsig[k] or Signal() return p.attrsig[k] end
function Inst:GetPropertyChangedSignal(k) local p = self._p p.propsig[k] = p.propsig[k] or Signal() return p.propsig[k] end
function Inst:GetChildren() return table.clone(self._p.kids) end
function Inst:GetDescendants() local o = {} local function go(x) for _, c in x._p.kids do table.insert(o, c) go(c) end end go(self) return o end
function Inst:FindFirstChild(n, deep) if n == nil then error("FindFirstChild without a name", 2) end for _, c in self._p.kids do if c._p.name == n then return c end end if deep then for _, c in self._p.kids do local x = c:FindFirstChild(n, true) if x then return x end end end return nil end
function Inst:FindFirstChildOfClass(n) for _, c in self._p.kids do if c._p.class == n then return c end end return nil end
function Inst:FindFirstChildWhichIsA(n, deep) for _, c in deep and self:GetDescendants() or self._p.kids do if c:IsA(n) then return c end end return nil end
function Inst:FindFirstAncestorOfClass(n) local x = self._p.parent while x do if x._p.class == n then return x end x = x._p.parent end return nil end
function Inst:WaitForChild(n, limit) local e = NOW + (limit or 1e9) local warned = NOW + 5 while true do local c = self:FindFirstChild(n) if c then return c end if NOW >= e then return nil end if NOW > warned and not limit then warned = 1e18 warn("Infinite yield possible on WaitForChild(" .. n .. ") of " .. self.Name) end task.wait(0.05) end end
function Inst:IsA(c) local k = self._p.class return k == c or c == "Instance" or c == "BasePart" and PARTS[k] ~= nil or c == "Light" and LIGHTS[k] ~= nil or c == "LuaSourceContainer" and string.find(k, "Script") ~= nil end
function Inst:IsDescendantOf(a) local x = self._p.parent while x do if x == a then return true end x = x._p.parent end return false end
function Inst:GetFullName() local s, x = self._p.name, self._p.parent while x do s, x = x._p.name .. "." .. s, x._p.parent end return s end
function Inst:ClearAllChildren() for _, c in table.clone(self._p.kids) do c:Destroy() end end
function Inst:Destroy() local p = self._p if p.dead then return end if p.sig.Destroying then p.sig.Destroying:Fire() end p.dead = true unparent(self) for _, c in table.clone(p.kids) do c:Destroy() end end
function Inst:Clone() local p = self._p local c = make(p.class, p.name) c._p.attrs, c._p.props = table.clone(p.attrs), table.clone(p.props) for _, k in p.kids do k:Clone().Parent = c end return c end
local function main(m) local p = m._p return p.props.PrimaryPart or nil end
local function straight(c) local r = c.r.Unit local k = cross(r, c.u).Unit return mk(c.p, r, cross(k, r), k) end -- small errors of a turned frame would grow with every step
function Inst:GetPivot() if BASE(self) then local o = self._p.props.PivotOffset return o and self.CFrame * o or self.CFrame end local m = main(self) if m then return m.CFrame end return self._p.props.WorldPivot or (self:FindFirstChildWhichIsA("BasePart", true) or { CFrame = CFrame.new() }).CFrame end
function Inst:PivotTo(x) if BASE(self) then local o = self._p.props.PivotOffset self.CFrame = o and x * o:Inverse() or x return end local from = straight(self:GetPivot()):Inverse() for _, p in self:GetDescendants() do if BASE(p) then p.CFrame = straight(x * (from * p.CFrame)) end end self._p.props.WorldPivot = x end
function Inst:GetExtentsSize() return v3(2, 3, 2) end function Inst:ScaleTo() end function Inst:GetBoundingBox() return self:GetPivot(), v3(2, 3, 2) end
function Inst:UnequipTools() local c = self._p.parent for _, t in c:GetChildren() do if t.ClassName == "Tool" then t.Parent = _G.player.Backpack end end end
function Inst:EquipTool(t) self:UnequipTools() t.Parent = self._p.parent end
function Inst:SetStateEnabled(s, on) if s.Name == "Dead" then self._p.props.noDeath = not on end end
function Inst:GetState() return Enum.HumanoidStateType.Running end
function Inst:Fire(...) sig(self, "Event"):Fire(...) end
function Inst:TakeDamage(n) self.Health -= n end
function Inst:Raycast(from, dir) if self ~= SERVICE_WORKSPACE then return nil end if dir.Y < -0.5 and from.Y > 0 and from.Y + dir.Y < 0 then return { Position = v3(from.X, 0, from.Z), Instance = self, Normal = Y, Distance = from.Y } end return nil end
function Inst:GetPartBoundsInBox() return {} end
function Inst:BulkMoveTo(parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end
-- ===== remotes: what goes through is copied, mixed tables are a mistake, and it takes a moment
local LAG = LAG_VALUE
local function copy(v, path) if typeof(v) == "Instance" then if not v._p.parent then log("WRONG", "a thing without a parent goes through a remote:", v._p.name) return nil end return v end if realtype(v) == "function" then log("WRONG", "function in a remote", path) return nil end if realtype(v) ~= "table" or getmetatable(v) then return v end
	local num, word = false, false for k in v do if realtype(k) == "number" then num = true else word = true end end if num and word then log("WRONG", "mixed table in a remote", path) end if num and #v == 0 then log("WRONG", "holes in a table", path) end local o = {} for k, x in v do o[k] = copy(x, path .. "." .. tostring(k)) end return o end
local function pack(self, ...) local a = table.pack(...) for i = 1, a.n do a[i] = copy(a[i], self.Name .. " " .. tostring(a[1])) end return a end
local late = {} -- what came in while his app was in the background
_G.back = function() local list = late late = {} for _, f in list do f() end end
function Inst:FireServer(...) if _G.AWAY then if (...) ~= "here" then local b = table.pack(...) table.insert(late, function() self:FireServer(table.unpack(b, 1, b.n)) end) end return end local a = pack(self, ...) schedule(NOW + LAG, function() sig(self, "OnServerEvent"):Fire(_G.player, table.unpack(a, 1, a.n)) end) end
function Inst:FireClient(plr, ...) if plr ~= _G.player then log("WRONG", "FireClient without a player") end self:FireAllClients(...) end
function Inst:FireAllClients(...) local a = pack(self, ...) schedule(NOW + LAG, function() local function come() sig(self, "OnClientEvent"):Fire(table.unpack(a, 1, a.n)) end if _G.AWAY then table.insert(late, come) else come() end end) end
function Inst:InvokeServer(...) local a = pack(self, ...) task.wait(LAG) local b = table.pack(self.OnServerInvoke(_G.player, table.unpack(a, 1, a.n))) for i = 1, b.n do b[i] = copy(b[i], self.Name) end task.wait(LAG) return table.unpack(b, 1, b.n) end
local PARTPROPS = { Transparency = 0, LocalTransparencyModifier = 0, CanCollide = true, CanQuery = true, CanTouch = true, Anchored = false, CastShadow = true, MaterialVariant = "", CollisionGroup = "Default" }
local Instance = { new = function(c, parent) local i = make(c) local p = i._p.props if PARTS[c] then for k, v in PARTPROPS do p[k] = v end p.CFrame, p.Size, p.AssemblyLinearVelocity, p.Color, p.Material, p.PivotOffset = CFrame.new(0, 0, 0), v3(4, 1.2, 2), v3(0, 0, 0), Color3.new(0.6, 0.6, 0.6), Enum.Material.Plastic, CFrame.new() elseif LIGHTS[c] then p.Enabled, p.Brightness = true, 1 elseif c == "Decal" then p.Transparency = 0 end if parent then i.Parent = parent end return i end }
local RaycastParams, OverlapParams = { new = function() return {} end }, { new = function() return {} end }
local Random = { new = function(seed) -- the same row for the same seed, as in the engine
	local x = (seed or 1) * 48271 % 2147483647 + 11 local R = {} function R:NextNumber(a, b) x = x * 48271 % 2147483647 local u = x / 2147483647 return a and a + (b - a) * u or u end
	function R:NextInteger(a, b) return a + math.floor(R:NextNumber() * (b - a + 1)) end function R:NextUnitVector() return v3(R:NextNumber(-1, 1), R:NextNumber(-1, 1), R:NextNumber(-1, 1)).Unit end
	function R:Shuffle(t) for i = #t, 2, -1 do local j = R:NextInteger(1, i) t[i], t[j] = t[j], t[i] end end function R:Clone() return R end return R end }
local NumberRange, TweenInfo, Font = { new = function() return {} end }, { new = function() return {} end }, { new = function() return {} end }
local ColorSequence, NumberSequence, ColorSequenceKeypoint, NumberSequenceKeypoint, PhysicalProperties, Rect = NumberRange, NumberRange, NumberRange, NumberRange, NumberRange, NumberRange
-- ===== the place
local game, SV = make("DataModel", "Game"), {}
local function service(n) if not SV[n] then SV[n] = make(n, n) SV[n].Parent = game end return SV[n] end
function Inst:GetService(n) return service(n) end
function Inst:BindToClose() end
local workspace = service("Workspace")
SERVICE_WORKSPACE = workspace
function Inst:GetServerTimeNow() return NOW + 5e8 end
function Inst:IsStudio() return true end function Inst:IsClient() return true end function Inst:IsServer() return true end
local steps = {}
function Inst:BindToRenderStep(name, at, fn) steps[name] = { at = at, fn = fn } end function Inst:UnbindFromRenderStep(name) steps[name] = nil end
function Inst:RegisterCollisionGroup() end function Inst:CollisionGroupSetCollidable() end
function Inst:GetTagged() return {} end function Inst:AddTag() end function Inst:HasTag() return false end function Inst:PreloadAsync() end function Inst:SetCoreGuiEnabled() end
local RSs, SSS, SS = service("ReplicatedStorage"), service("ServerScriptService"), service("ServerStorage")
local Missions = make("Folder", "Missions") Missions.Parent = RSs
local terrain = make("Terrain", "Terrain") terrain.Parent = workspace
local camera = make("Camera", "Camera") camera._p.props = { CFrame = CFrame.new(0, 4.5, 0), FieldOfView = 70 } camera.Parent = workspace workspace._p.props.CurrentCamera = camera
local player = make("Player", "Tester") player.UserId = 1 player.Parent = service("Players") _G.player = player
function Inst:GetPlayers() return { player } end
function Inst:GetPlayerFromCharacter(c) return c == player.Character and player or nil end
service("Players").LocalPlayer = player
make("Backpack", "Backpack").Parent = player make("PlayerGui", "PlayerGui").Parent = player
local function body() local c = make("Model", "Tester") for _, n in { "HumanoidRootPart", "Head", "Torso" } do local r = Instance.new("Part") r.Name = n r.CFrame = CFrame.new(0, n == "Head" and 4.5 or 3, 0) r.Parent = c end c._p.props.PrimaryPart = c.HumanoidRootPart local h = make("Humanoid") h._p.props = { MaxHealth = 100, Health = 100, FloorMaterial = "Concrete", WalkSpeed = 12, CameraOffset = v3(0, 0, 0), BreakJointsOnDeath = true, RequiresNeck = true } h.Parent = c c.Parent = workspace player.Character = c player._p.sig.CharacterAdded = player._p.sig.CharacterAdded or Signal() player.CharacterAdded:Fire(c) return c end
body()
-- he walks where he is told, over flat ground at the height _G.ground says; a box called hole lets him fall
local wish = v3(0, 0, 0)
function Inst:Move(d) wish = d end
_G.ground = function() return 0 end
local function walk(dt)
	local c = player.Character local r = c and c:FindFirstChild("HumanoidRootPart") if not r or r.Anchored then return end
	local v = wish * (_G.speed or 12) wish = v3(0, 0, 0) if player:GetAttribute("Down") then v = v3(0, 0, 0) end
	local at = r.Position + v * dt local y = _G.ground(at.X, at.Z)
	if not y then at = v3(at.X, at.Y - 40 * dt, at.Z) elseif at.Y - 3 > y + 0.05 then at = v3(at.X, math.max(y + 3, at.Y - 40 * dt), at.Z) else at = v3(at.X, y + 3, at.Z) end
	c:PivotTo(CFrame.new(at.X, at.Y, at.Z)) r._p.props.AssemblyLinearVelocity = v
	camera._p.props.CFrame = CFrame.lookAt(at + v3(0, 1.5, 0), at + v3(0, 1.5, 0) + camera._p.props.CFrame.LookVector)
end
local FN, loaded = {}, {}
local function require(m) if loaded[m] == nil then local f = FN[m] if not f then error("require: no source for " .. tostring(m and m:GetFullName()), 2) end loaded[m] = f(m) end return loaded[m] end
local function module(name, parent, f) local m = make("ModuleScript", name) FN[m] = f m.Parent = parent end
local function run(name, f) task.spawn(f, make("Script", name)) end
local function advance(dt)
	NOW += dt
	table.sort(queue, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.n < b.n end)
	while queue[1] and queue[1].t <= NOW do local e = table.remove(queue, 1) e.fn() end
	walk(dt)
	local list = {} for _, s in steps do table.insert(list, s) end table.sort(list, function(a, b) return a.at < b.at end) for _, s in list do task.spawn(s.fn, dt) end
	local R = service("RunService") sig(R, "RenderStepped"):Fire(dt) sig(R, "Heartbeat"):Fire(dt)
end
