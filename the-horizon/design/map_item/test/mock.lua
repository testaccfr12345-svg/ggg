local vm = {}
local function V(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0, T = "Vector3" }, vm) end
vm.__add = function(a, b) return V(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
vm.__sub = function(a, b) return V(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
vm.__unm = function(a) return V(-a.X, -a.Y, -a.Z) end
vm.__mul = function(a, b) if type(a) == "number" then return V(a * b.X, a * b.Y, a * b.Z) elseif type(b) == "number" then return V(a.X * b, a.Y * b, a.Z * b) end return V(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
vm.__div = function(a, b) return V(a.X / b, a.Y / b, a.Z / b) end
vm.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
local vf = {}
function vf.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function vf.Cross(a, b) return V(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function vf.Lerp(a, b, t) return a + (b - a) * t end
vm.__index = function(a, k) if k == "Magnitude" then return math.sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z) elseif k == "Unit" then return a / a.Magnitude end return vf[k] end
Vector3 = { new = V, zero = V(), yAxis = V(0, 1, 0) }
local cm = {}
local function C(p, r) return setmetatable({ p = p, r = r, T = "CFrame" }, cm) end
local function mm(a, b) local o = {} for i = 0, 2 do for j = 1, 3 do o[i * 3 + j] = a[i * 3 + 1] * b[j] + a[i * 3 + 2] * b[j + 3] + a[i * 3 + 3] * b[j + 6] end end return o end
local function mv(r, v) return V(r[1] * v.X + r[2] * v.Y + r[3] * v.Z, r[4] * v.X + r[5] * v.Y + r[6] * v.Z, r[7] * v.X + r[8] * v.Y + r[9] * v.Z) end
local function tr(r) return { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] } end
local I = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function aa(u, a) local c, s, t = math.cos(a), math.sin(a), 1 - math.cos(a) local x, y, z = u.X, u.Y, u.Z return { t * x * x + c, t * x * y - s * z, t * x * z + s * y, t * x * y + s * z, t * y * y + c, t * y * z - s * x, t * x * z - s * y, t * y * z + s * x, t * z * z + c } end
cm.__mul = function(a, b) if b.T == "Vector3" then return mv(a.r, b) + a.p end return C(mv(a.r, b.p) + a.p, mm(a.r, b.r)) end
cm.__add = function(a, v) return C(a.p + v, a.r) end
cm.__sub = function(a, v) return C(a.p - v, a.r) end
local cf = {}
function cf.Inverse(a) local t = tr(a.r) return C(-mv(t, a.p), t) end
function cf.PointToObjectSpace(a, v) return mv(tr(a.r), v - a.p) end
function cf.VectorToObjectSpace(a, v) return mv(tr(a.r), v) end
function cf.VectorToWorldSpace(a, v) return mv(a.r, v) end
function cf.ToObjectSpace(a, b) return a:Inverse() * b end
function cf.ToEulerAnglesYXZ(a) local r = a.r return math.asin(math.clamp(-r[6], -1, 1)), math.atan2(r[3], r[9]), math.atan2(r[4], r[5]) end
function cf.Lerp(a, b, t)
	local d = mm(tr(a.r), b.r)
	local c = math.clamp((d[1] + d[5] + d[9] - 1) / 2, -1, 1)
	local ang = math.acos(c)
	local ax = V(d[8] - d[6], d[3] - d[7], d[4] - d[2])
	local r = a.r
	if ax.Magnitude > 1e-9 then r = mm(a.r, aa(ax.Unit, ang * t)) end
	return C(a.p:Lerp(b.p, t), r)
end
cm.__index = function(a, k)
	if k == "X" or k == "Y" or k == "Z" then return a.p[k] end
	if k == "Position" then return a.p elseif k == "Rotation" then return C(V(), a.r)
	elseif k == "RightVector" then return V(a.r[1], a.r[4], a.r[7]) elseif k == "UpVector" then return V(a.r[2], a.r[5], a.r[8]) elseif k == "LookVector" then return V(-a.r[3], -a.r[6], -a.r[9]) end
	return cf[k]
end
CFrame = { identity = C(V(), I), new = function(x, y, z, ...) if x == nil then return C(V(), I) end if type(x) == "table" then return C(x, I) end local r = { ... } return C(V(x, y, z), #r == 9 and r or I) end,
	Angles = function(x, y, z) return C(V(), mm(mm(aa(V(1, 0, 0), x), aa(V(0, 1, 0), y)), aa(V(0, 0, 1), z))) end,
	fromAxisAngle = function(u, a) return C(V(), aa(u.Unit, a)) end,
	fromMatrix = function(p, x, y, z) z = z or x:Cross(y) return C(p, { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z }) end }
typeof = function(v) return type(v) == "table" and rawget(v, "T") or type(v) end
Vector2 = { new = function(x, y) return { X = x, Y = y, T = "Vector2" } end }
UDim2 = { new = function(a, b, c, d) return { a, b, c, d } end, fromOffset = function(a, b) return { 0, a, 0, b } end }
UDim = { new = function(a, b) return { a, b } end }
Color3 = { new = function(...) return { ... } end, fromRGB = function(...) return { ... } end }
TweenInfo = { new = function(...) return { ... } end }
Enum = setmetatable({}, { __index = function(t, k) local e = setmetatable({}, { __index = function(q, n) local v = { Name = n, Value = 200 } rawset(q, n, v) return v end }) rawset(t, k, e) return e end })
RaycastParams = { new = function() return { AddToFilter = function() end } end }
local function sig() local s = { l = {} } function s:Connect(f) table.insert(self.l, f) return { Disconnect = function() end } end function s:Fire(...) for _, f in ipairs(self.l) do f(...) end end return s end
local KIND = { MeshPart = "BasePart", Part = "BasePart", Weld = "JointInstance", Motor6D = "JointInstance" }
local im, mt = {}, {}
local function inst(c) return setmetatable({ T = "Instance", c = c, k = {}, v = { Name = c, ClassName = c }, s = {}, a = {} }, im) end
function mt.IsA(o, c) return o.c == c or KIND[o.c] == c or c == "Instance" end
function mt.GetChildren(o) return { table.unpack(o.k) } end
function mt.GetDescendants(o) local r = {} local function w(x) for _, c in ipairs(x.k) do table.insert(r, c) w(c) end end w(o) return r end
function mt.FindFirstChild(o, n, deep) for _, c in ipairs(deep and o:GetDescendants() or o.k) do if c.v.Name == n then return c end end return nil end
function mt.FindFirstChildOfClass(o, n) for _, c in ipairs(o.k) do if c.c == n then return c end end return nil end
function mt.FindFirstChildWhichIsA(o, n, deep) for _, c in ipairs(deep and o:GetDescendants() or o.k) do if c:IsA(n) then return c end end return nil end
mt.WaitForChild = mt.FindFirstChild
function mt.GetAttribute(o, n) return o.a[n] end
function mt.SetAttribute(o, n, v) o.a[n] = v end
function mt.Clone(o) local n = inst(o.c) for k, v in pairs(o.v) do if k ~= "Parent" then n.v[k] = v end end for k, v in pairs(o.a) do n.a[k] = v end for _, c in ipairs(o.k) do c:Clone().Parent = n end return n end
function mt.Destroy(o) o.Parent = nil rawset(o, "dead", true) for _, c in ipairs(o:GetChildren()) do c:Destroy() end end
function mt.GetPropertyChangedSignal(o, n) o.s["p" .. n] = o.s["p" .. n] or sig() return o.s["p" .. n] end
function mt.GetState(o) return o.v.State end
function mt.GetFocusedTextBox() return nil end
function mt.GetPlayers(o) return o:GetChildren() end
function mt.IsFriendsWithAsync(o, id) return id ~= 99 end
function mt.Raycast() return nil end
function mt.BindToRenderStep(o, n, p, f) STEP = f end
function mt.Create(o, t, i, g) return { Play = function() for k, v in pairs(g) do t[k] = v end end } end
local SIG = { Activated = true, InputBegan = true, InputEnded = true }
im.__index = function(o, k) if mt[k] then return mt[k] end if SIG[k] then o.s[k] = o.s[k] or sig() return o.s[k] end local v = rawget(o, "v")[k] if v == nil and k == "AbsoluteSize" then return { X = 800, Y = 393 } end if v == nil and (k == "LocalTransparencyModifier" or k == "Transparency") then return 0 end return v end
im.__newindex = function(o, k, v)
	if k == "Parent" then
		if rawget(o, "dead") and v then error("parent locked: " .. o.v.Name) end
		local old = o.v.Parent
		if old then local i = table.find(old.k, o) if i then table.remove(old.k, i) end end
		if v then table.insert(v.k, o) end
	end
	rawget(o, "v")[k] = v
end
Instance = { new = function(c) local o = inst(c) if KIND[c] == "BasePart" then o.v.Size = V(4, 1, 2) o.v.CFrame = CFrame.identity end if KIND[c] == "JointInstance" then o.v.C0, o.v.C1 = CFrame.identity, CFrame.identity end if c == "Bone" then o.v.CFrame, o.v.Transform = CFrame.identity, CFrame.identity end return o end }
local sv = {}
game = { GetService = function(_, n) sv[n] = sv[n] or inst(n) return sv[n] end }
workspace = inst("Workspace")
task = { spawn = function(f, ...) f(...) end, defer = function(f, ...) f(...) end }
CLOCK = 0
local os = { clock = function() return CLOCK end }
MAKE = function(c, props, parent) local o = Instance.new(c) for k, v in pairs(props) do o[k] = v end o.Parent = parent return o end
