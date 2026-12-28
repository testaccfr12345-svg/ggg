-- what a map brings along (Flames.map) and what the director says (Flames.word): it comes, it stops, it is there again after a fall, it goes with the map.  run.py place --quick --secs 45
local RS, Tags = game:GetService("ReplicatedStorage"), game:GetService("CollectionService")
local V, C = Vector3.new, Color3.fromRGB
local Graphics = require(RS.Graphics)
local map = Stage.hall(false)
local function tag(p, name, more)
	for k, v in more or {} do
		p:SetAttribute(k, v)
	end
	Tags:AddTag(p, name)
	return p
end
local clear = { Transparency = 1, CanCollide = false, CanQuery = false }
local function box(name, size, at, look)
	return Stage.part(name, size, CFrame.lookAlong(at, look or V(0, 0, -1)), C(200, 200, 200), nil, clear)
end
for i = 1, 12 do
	tag(Stage.part("Wax", V(0.4, 1, 0.4), V(i, 1, 20), C(230, 224, 206)), "Candle", { Size = i > 8 and 0.5 or nil })
end
tag(box("Cone", V(0.4, 0.4, 0.4), V(0, 9, 24), V(0, -1, 0.01)), "Motes", { Long = 9, R0 = 0.5, R1 = 4, Lamp = "S1" })
tag(box("Air", V(12, 6, 9), V(8, 4, 26)), "Motes")
tag(box("Pipe", V(0.3, 0.3, 0.3), V(-6, 2, 20), V(1, 0, 0)), "Steam", { Strength = 0.7 })
tag(box("Barrel", V(3, 4, 1), V(-10, 2, 20)), "Fire")
tag(box("Sheets", V(4, 2, 4), V(-4, 4, 30)), "Papers", { Every = 1 })
local marks = Instance.new("Folder")
marks.Name = "Marks"
marks.Parent = map
box("Fuses", V(1, 2, 0.4), V(3, 5, 28)).Parent = marks
box("Draft", V(1, 1, 1), V(0, 3, 14), V(1, 0, 0)).Parent = marks
box("Hall", V(120, 26, 90), V(0, 13, -110), V(0, 0, 1)).Parent = marks
Graphics.look(map)
Graphics.set(LEVEL)
workspace:SetAttribute("MapReady", map.Name)
local Flames, Debris, Blast, Late = require(RS.Flames), require(RS.Debris), require(RS.Blast), require(RS.Late)
local Fx = Flames.fx
Late.wait({ "Places", "Mix", "Control", "LookKit", "Blast" }, 5)
local bad = 0
local function check(ok, what, ...)
	bad += ok and 0 or 1
	print(ok and "OK " or "BAD", what, ...)
end
local function has(what, on) -- how many of this picture are there (and blow)
	local n, id = 0, Fx.picture(what)
	local f = workspace:FindFirstChild("Effects")
	for _, e in f and f:GetDescendants() or {} do
		if (e:IsA("ParticleEmitter") or e:IsA("Beam")) and e.Texture == id and (not on or e.Enabled) then
			n += 1
		end
	end
	return n
end
local function place(what)
	local a, b, c, d = has("FxFlame", true), has("FxMotes", true), has("FxFire", true), has("FxDust", true)
	check(a == 12 and b == 2 and c == 1 and d == 1, what, string.format("%d flames, %d dust in light, %d fire, %d steam", a, b, c, d))
end
T.cam(V(0, 5, 44), V(0, 5, 20), 70)
task.wait(0.5)
Flames.map(map)
Flames.map(map) -- a second time changes nothing
task.wait(1)
place("the map lives")
local base = Fx.count()
local function word(...)
	Flames.word({ "fx", ... })
end
word("draft", "Draft", 0.9, 1)
word("candles", "out")
task.wait(0.6)
check(has("FxFlame", true) == 0, "candles out", has("FxFlame", true))
word("candles", "light")
task.wait(0.8)
check(has("FxFlame", true) == 12, "candles light", has("FxFlame", true))
word("fuse", "Fuses")
word("steam", "Fuses", 1)
word("metal", "Fuses")
word("papers", "Fuses", "money", 40)
word("tap", "Fuses")
word("scrape", "Fuses", 0.6)
word("spill", "Fuses", "salt", 1)
word("breath", "on")
task.wait(0.3)
check(has("FxArc") > 0 and has("FxNote") == 1 and has("FxDust", true) >= 2, "fuse, steam, metal, money, breath", has("FxArc"), has("FxNote"), has("FxDust", true))
word("dying", "Fuses")
word("wave", "Hall", 0.5)
word("blast", "Hall")
task.wait(1.5)
check(has("FxSmoke", true) >= 2, "blast", has("FxSmoke", true))
word("breath", "off")
word("off")
task.wait(0.3)
place("off: only what belongs to the place stays")
check(has("FxSmoke") == 0 and has("FxArc") == 0 and Debris.count() == 0, "and nothing else", has("FxSmoke"), has("FxArc"), Debris.count(), Fx.count() - base)
Debris.shatter(V(0, 5, 20), { count = 6 })
task.wait(0.3)
local p = {}
for _, i in workspace.Effects:GetChildren() do
	if i.Name == "Piece" then
		p[#p + 1] = i.Position.Y
	end
end
check(#p >= 3 and math.min(table.unpack(p)) < 4.9, "pieces still fall after off", #p, p[1])
workspace:SetAttribute("Run", (workspace:GetAttribute("Run") or 0) + 1) -- he fell: a new try
check(Debris.count() == 0, "a new try: pieces gone at once", Debris.count())
task.wait(0.5)
place("and the place lives again")
map:Destroy()
task.wait(0.3)
check(Fx.count() == 0 and not workspace:FindFirstChild("Effects"), "the map goes: all gone", Fx.count())
print(bad == 0 and "PLACE OK" or "PLACE BAD " .. bad)
