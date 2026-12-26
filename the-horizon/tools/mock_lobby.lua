math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local clock = 0
local queue = {}
local signals = {}
local function Signal(name)
	local s = { conns = {}, name = name }
	function s:Connect(fn) local c = { fn = fn, Connected = true } table.insert(self.conns, c) function c:Disconnect() c.Connected = false end return c end
	function s:Once(fn) local c c = self:Connect(function(...) c:Disconnect() fn(...) end) return c end
	function s:Fire(...) for _, c in ipairs(self.conns) do if c.Connected then c.fn(...) end end end
	return s
end
local function enumItem(name) return setmetatable({ Name = name }, { __tostring = function() return name end }) end
Enum = setmetatable({}, { __index = function(t, k) local e = setmetatable({}, { __index = function(t2, k2) local v = enumItem(k .. "." .. k2) rawset(t2, k2, v) return v end }) rawset(t, k, e) return e end })
local vmt = {}
local function vec(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, vmt) end
vmt.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y) end
vmt.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y) end
vmt.__div = function(a, b) if type(b) == "number" then return vec(a.X / b, a.Y / b) end return vec(a.X / b.X, a.Y / b.Y) end
vmt.__mul = function(a, b) if type(b) == "number" then return vec(a.X * b, a.Y * b) end if type(a) == "number" then return vec(b.X * a, b.Y * a) end return vec(a.X * b.X, a.Y * b.Y) end
vmt.__unm = function(a) return vec(-a.X, -a.Y) end
vmt.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
vmt.__index = function(a, k) if k == "Magnitude" then return math.sqrt(a.X * a.X + a.Y * a.Y) end end
Vector2 = { new = vec, zero = vec(0, 0) }
local function udim2(xs, xo, ys, yo) return { X = { Scale = xs, Offset = xo }, Y = { Scale = ys, Offset = yo }, kind = "UDim2" } end
UDim2 = { new = function(a, b, c, d) return udim2(a or 0, b or 0, c or 0, d or 0) end, fromScale = function(a, b) return udim2(a, 0, b, 0) end, fromOffset = function(a, b) return udim2(0, a, 0, b) end }
UDim = { new = function(a, b) return { Scale = a, Offset = b } end }
local c3mt = {}
c3mt.__index = { Lerp = function(a, b, t) return Color3.new(a.R + (b.R - a.R) * t, a.G, a.B) end }
Color3 = { new = function(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, c3mt) end, fromRGB = function(r, g, b) return setmetatable({ R = r / 255, G = g / 255, B = b / 255 }, c3mt) end }
Font = { fromEnum = function(e) return { font = e } end }
TweenInfo = { new = function(...) local a = { ... } return { Time = a[1], Style = a[2], Dir = a[3], Repeat = a[4], Delay = a[6] } end }
local instMT = {}
local allInst = {}
local function newInst(className)
	local self = { ClassName = className, Name = className, _children = {}, _props = {}, _sig = {} }
	setmetatable(self, instMT)
	table.insert(allInst, self)
	return self
end
local methods = {}
function methods:IsA(c) return self.ClassName == c or (c == "GuiObject" and self.ClassName ~= "ScreenGui") end
function methods:FindFirstChild(n) for _, c in ipairs(rawget(self, "_children")) do if c.Name == n then return c end end return nil end
function methods:WaitForChild(n) local c = self:FindFirstChild(n) if not c then c = newInst("Folder") c.Name = n c.Parent = self end return c end
function methods:GetChildren() return { table.unpack(rawget(self, "_children")) } end
function methods:Destroy() rawset(self, "_destroyed", true) local p = rawget(self, "_props").Parent if p then for i, c in ipairs(rawget(p, "_children")) do if c == self then table.remove(rawget(p, "_children"), i) break end end end rawget(self, "_props").Parent = nil end
function methods:GetPropertyChangedSignal(p) local s = rawget(self, "_sig") s["prop_" .. p] = s["prop_" .. p] or Signal(p) return s["prop_" .. p] end
function methods:CaptureFocus() end
function methods:ReleaseFocus() end
function methods:IsFocused() return false end
local signalNames = { TouchTapInWorld = true, CharacterAdded = true, MouseButton1Click = true, Activated = true, Event = true, Changed = true, InputBegan = true, InputEnded = true, InputChanged = true, Destroying = true, Completed = true, FocusLost = true }
instMT.__index = function(self, k)
	if methods[k] then return methods[k] end
	local isSig = signalNames[k]
	if not isSig and type(k) == "string" then
		for _, suf in ipairs({ "Added", "Removed", "Changed", "Began", "Ended", "Stepped", "Lost", "Gained", "Equipped", "Unequipped", "Died", "Heartbeat", "Fired", "Leave", "Enter", "Focused" }) do
			if k:sub(-#suf) == suf then isSig = true end
		end
	end
	if isSig and rawget(self, "_props")[k] == nil then local s = rawget(self, "_sig") s[k] = s[k] or Signal(k) return s[k] end
	local p = rawget(self, "_props")[k]
	if p ~= nil then return p end
	if k == "AbsoluteSize" then return vec(852, 393) end
	if k == "AbsolutePosition" then return vec(0, 0) end
	if k == "Parent" then return nil end
	if k == "Event" then return nil end
	return nil
end
instMT.__newindex = function(self, k, v)
	if rawget(self, "_destroyed") and k ~= "Parent" then error("set on destroyed " .. self.ClassName .. "." .. k) end
	local props = rawget(self, "_props")
	if k == "Parent" then
		if props.Parent then for i, c in ipairs(rawget(props.Parent, "_children")) do if c == self then table.remove(rawget(props.Parent, "_children"), i) break end end end
		if v then table.insert(rawget(v, "_children"), self) end
	end
	props[k] = v
	local s = rawget(self, "_sig")["prop_" .. k]
	if s then s:Fire() end
end
Instance = { new = function(c, parent) local i = newInst(c) if parent then i.Parent = parent end return i end }
local playerGui = newInst("PlayerGui")
local player = newInst("Player")
playerGui.Name = "PlayerGui"
playerGui.Parent = player
local services = {}
local function svc(name)
	if services[name] then return services[name] end
	local s = newInst(name)
	if name == "Players" then player.UserId = 7192261501 player.Name = "quartzdarya" player.DisplayName = "Darya" s.LocalPlayer = player rawget(s, "_props").PlayerAdded = Signal("PlayerAdded") rawget(s, "_props").PlayerRemoving = Signal("PlayerRemoving") rawget(s, "_props").MaxPlayers = 10 function s:GetPlayers() return { player } end function s:GetUserThumbnailAsync() return "rbxthumb://x" end end
	if name == "Lighting" then s.ClockTime = 19.34 end
	if name == "TweenService" then
		function s:Create(obj, info, props)
			for k in pairs(props) do if type(k) ~= "string" then error("bad prop") end end
			local t = newInst("Tween")
			rawget(t, "_props").Completed = Signal("Completed")
			function t:Play() rawset(t, "_playing", true) local d = (info.Delay or 0) + (info.Time or 0) if info.Repeat ~= -1 then table.insert(queue, { at = clock + d, fn = function() if rawget(t, "_playing") then for k, v in pairs(props) do obj[k] = v end rawset(t, "_playing", false) t.Completed:Fire(Enum.PlaybackState.Completed) end end }) end end
			function t:Cancel() rawset(t, "_playing", false) end
			return t
		end
	end
	if name == "UserInputService" then s.TouchEnabled = true s.KeyboardEnabled = false function s:GetFocusedTextBox() return nil end end
	if name == "GuiService" then function s:GetGuiInset() return vec(0, 58), vec(0, 0) end end
	services[name] = s
	return s
end
game = { GetService = function(_, n) return svc(n) end }
workspace = newInst("Workspace")
workspace.CurrentCamera = newInst("Camera")
rawget(workspace.CurrentCamera, "_props").ViewportSize = vec(852, 393)
task = {
	delay = function(t, fn, ...) local a = { ... } table.insert(queue, { at = clock + (t or 0), fn = function() fn(table.unpack(a)) end }) end,
	spawn = function(fn, ...) fn(...) end,
	defer = function(fn, ...) local a = { ... } table.insert(queue, { at = clock, fn = function() fn(table.unpack(a)) end }) end,
	wait = function() end,
}
os.clock = function() return clock end
function RUN(seconds)
	local stop = clock + seconds
	while true do
		table.sort(queue, function(a, b) return a.at < b.at end)
		local item = queue[1]
		if not item or item.at > stop then break end
		table.remove(queue, 1)
		clock = item.at
		item.fn()
	end
	clock = stop
end
function FIND(name, root)
	root = root or playerGui
	for _, c in ipairs(rawget(root, "_children")) do
		if c.Name == name then return c end
		local f = FIND(name, c)
		if f then return f end
	end
end
function PGUI() return playerGui end
function INPUT(kind) svc("UserInputService").InputBegan:Fire({ UserInputType = Enum.UserInputType[kind] }, false) end
table.clear = function(t) for k in pairs(t) do t[k] = nil end end
math.clamp = function(x, a, b) if x < a then return a elseif x > b then return b end return x end
utf8 = utf8
do
	local ts = game:GetService("TextService")
	function ts:GetTextSize(text, size) return Vector2.new(#tostring(text) * size * 0.5, size) end
	local cas = game:GetService("ContextActionService")
	function cas:BindActionAtPriority() end
	function cas:BindAction() end
	function cas:UnbindAction() end
end
typeof = function(v) local t = type(v) if t == "table" and v.ClassName then return "Instance" end return t end
do
	local probe = Instance.new("Frame")
	local mt = getmetatable(probe)
	local oldIndex = mt.__index
	local extra = {
		Clone = function(self) local c = Instance.new(self.ClassName) for k, v in pairs(rawget(self, "_props")) do if k ~= "Parent" then rawget(c, "_props")[k] = v end end return c end,
		GetDescendants = function(self) local out = {} local function walk(o) for _, ch in ipairs(rawget(o, "_children")) do table.insert(out, ch) walk(ch) end end walk(self) return out end,
		FindFirstChildOfClass = function(self, c) for _, ch in ipairs(rawget(self, "_children")) do if ch.ClassName == c then return ch end end end,
		FindFirstChildWhichIsA = function(self, c) for _, ch in ipairs(rawget(self, "_children")) do if ch.ClassName == c then return ch end end end,
		IsDescendantOf = function() return true end,
		GetAttribute = function(self, k) local a = rawget(self, "_attr") return a and a[k] end,
		SetAttribute = function(self, k, v) local a = rawget(self, "_attr") if not a then a = {} rawset(self, "_attr", a) end a[k] = v end, GetAttributeChangedSignal = function(self, k) local s = rawget(self, "_sig") s["attr_" .. k] = s["attr_" .. k] or {Connect=function() return {Disconnect=function() end} end, Fire=function() end} return s["attr_" .. k] end,
		GetPivot = function() return { Position = Vector2.new(0, 0) } end,
	}
	mt.__index = function(self, k)
		if extra[k] then return extra[k] end
		return oldIndex(self, k)
	end
end
do
	local umt = {}
	umt.__add = function(a, b) return setmetatable({ X = { Scale = a.X.Scale + b.X.Scale, Offset = a.X.Offset + b.X.Offset }, Y = { Scale = a.Y.Scale + b.Y.Scale, Offset = a.Y.Offset + b.Y.Offset }, kind = "UDim2" }, umt) end
	local function mk(xs, xo, ys, yo) return setmetatable({ X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 }, kind = "UDim2", Width = { Scale = xs or 0, Offset = xo or 0 }, Height = { Scale = ys or 0, Offset = yo or 0 } }, umt) end
	UDim2 = { new = mk, fromScale = function(a, b) return mk(a, 0, b, 0) end, fromOffset = function(a, b) return mk(0, a, 0, b) end }
end
math.round = function(x) return math.floor(x + 0.5) end
NumberSequence = { new = function(...) return { ... } end }
NumberSequenceKeypoint = { new = function(...) return { ... } end }
ColorSequence = { new = function(...) return { ... } end }
ColorSequenceKeypoint = { new = function(...) return { ... } end }
Rect = { new = function(...) return { ... } end }
do
	local probe = Instance.new("Frame")
	local mt = getmetatable(probe)
	local oldIndex = mt.__index
	local function deepcopy(v) if type(v) ~= "table" or v.ClassName then return v end local o = {} for k, x in pairs(v) do o[k] = deepcopy(x) end return o end
	mt.__index = function(self, k)
		if k == "Fire" and rawget(self, "ClassName") == "BindableEvent" then
			return function(s, ...) local a = { ... } for i = 1, select("#", ...) do a[i] = deepcopy(a[i]) end s.Event:Fire(table.unpack(a, 1, select("#", ...))) end
		end
		local v = oldIndex(self, k)
		if v == nil and type(k) == "string" and k:match("Transparency$") then return 0 end
		if v == nil and k == "Visible" then return true end
		if v == nil and k == "Text" then return "" end
		if v == nil and k == "CanvasPosition" then return Vector2.zero end
		if v == nil and (k == "AbsoluteCanvasSize" or k == "AbsoluteWindowSize") then return Vector2.new(400, 400) end
		return v
	end
end
local pg = PGUI()
function pg:GetGuiObjectsAtPosition() return {} end
table.clone = function(t) local o = {} for k, v in pairs(t) do o[k] = v end return o end
table.find = function(t, v) for i, x in ipairs(t) do if x == v then return i end end end
string.split = function(s, sep) local out = {} for p in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do table.insert(out, p) end return out end
