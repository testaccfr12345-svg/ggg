-- runs inside offline.py: one real map, the real look modules, a made up world. NAME = the map
local Lighting = game:GetService("Lighting")
local G, Kit = require(RSs:WaitForChild("Graphics")), require(RSs.LookKit)
local bad = 0
local function ok(what, yes, more)
	if not yes then
		bad += 1
		print("WRONG", what, more or "")
	end
end
G.set(3)
local from = SS.Maps:FindFirstChild(NAME)
local map
if from then
	map = from:Clone()
	map:SetAttribute("Count", #map:GetDescendants())
else
	map = Instance.new("Model")
	map.Name = NAME
	print("the build step makes no " .. NAME .. " here")
end
map.Parent = workspace
workspace:SetAttribute("MapReady", NAME)
task.wait(0.7)
ok("runs", Kit.map == map)
local D = Kit.Data
print(string.format("%s: %d lamps in the list, %d in the map, day %s, rain %s, sky %s", NAME, #D.lamps, #Kit.lamps, tostring(D.day), tostring(D.rain), tostring(Lighting:FindFirstChildOfClass("Sky") ~= nil)))
for _, l in D.lamps do
	local k = Kit.lamp[l.id]
	if not k then
		ok("lamp " .. l.id .. " of the list hangs in the map (Lights.Lamp_" .. l.id .. " with a Light, attribute Id)", false)
	elseif l.pos and (Vector3.new(k.x, k.y, k.z) - l.pos).Magnitude > 0.5 then
		ok("lamp " .. l.id .. " hangs where the list says", false, tostring(Vector3.new(k.x, k.y, k.z)))
	end
end
for _, l in Kit.lamps do
	if not D.row[l.id] then
		print("  the map has a lamp the list does not know: " .. l.id)
	end
end
for zone, list in D.zones do
	for _, id in list do
		if not Kit.lamp[id] and not D.row[id] then
			print("  zone " .. zone .. " names a lamp that is not there: " .. id)
		end
	end
end
for _, b in D.raw.zoneBoxes or {} do
	if not D.zones[b[1]] then
		print("  box " .. b[1] .. " has no list of lamps in zones")
	end
end
local cams = {}
for cam in D.cams do
	table.insert(cams, cam)
end
table.sort(cams)
local at
game:GetService("RunService"):BindToRenderStep("LookTest", 204, function()
	if at then
		workspace.CurrentCamera.CFrame = at
	end
end)
for _, cam in cams do
	at = D.cams[cam]
	task.wait(1)
	local names = {}
	for _, l in Kit.lamps do
		if l.light.Enabled then
			table.insert(names, l.id .. (l.light.Shadows and "*" or ""))
		end
	end
	print(string.format("  %-14s zone %-10s %d burn: %s", cam, tostring(Kit.zone(at.Position.X, at.Position.Y, at.Position.Z)), #names, table.concat(names, " ")))
end
local zones, free = {}, 0
for _, l in Kit.lamps do
	if l.zoneA then
		zones[l.zoneA] = true
	end
	if l.flag then
		ok(l.id .. " waits for its flag", l.never or not l.live)
		map:SetAttribute(l.flag, true)
		ok(l.id .. " burns with its flag", l.live ~= l.never, tostring(l.live))
		map:SetAttribute(l.flag, nil)
	end
	if l.kind == "moon" or l.kind == "candle" or l.kind == "fire" or l.kind == "head" then
		free += 1
	end
end
for flag in zones do
	map:SetAttribute(flag, true)
	for _, l in Kit.lamps do
		if l.zoneA == flag then
			ok(l.id .. " goes out with " .. flag, not l.live)
		end
	end
	map:SetAttribute(flag, nil)
end
map:SetAttribute("F_dark_all", true)
local n = 0
for _, l in Kit.lamps do
	n += l.live and 1 or 0
end
ok("dark_all leaves moon, candles, fire", n == free, n .. " of " .. free)
map:SetAttribute("F_dark_all", nil)
task.wait(2)
local l1 = nil
for _, l in Kit.lamps do
	l1 = l1 or not l.flag and l or nil
end
if l1 then
	map:SetAttribute("F_broke_" .. l1.id, true)
	ok("broke", not l1.live)
	map:SetAttribute("F_broke_" .. l1.id, nil)
	ok("whole again", l1.live)
end
for hour, t in D.times do
	map:SetAttribute("F_time", hour)
	ok("hour " .. hour, math.abs(Lighting.Brightness - t.Brightness) < 1e-3 and math.abs(Lighting.ClockTime - t.ClockTime) < 0.02, Lighting.Brightness .. " " .. Lighting.ClockTime)
end
map:SetAttribute("F_time", nil)
for level = 0, 3 do
	G.set(level)
	task.wait(1)
end
do
	local a = Instance.new("Attachment")
	a.Parent = workspace.CurrentCamera
	G.guest("test", { Instance.new("PointLight", a) }, { shadow = true, shine = true })
end
G.scene({ Brightness = 2 }, nil)
task.wait(0.2)
ok("a scene has its own air", math.abs(Lighting.Brightness - 2) < 1e-3)
G.scene(nil)
G.flash(1)
G.rain(1, 0.1)
task.wait(1)
G.look(map) -- begin once more: the guest stays
task.wait(0.2)
ok("still the same map", Kit.map == map)
print("  dark at 0,-500,0: " .. tostring(G.dark(Vector3.new(0, -500, 0))) .. ", under the first lamp: " .. (l1 and tostring(G.dark(Vector3.new(l1.x, l1.y - 4, l1.z))) or "-"))
workspace:SetAttribute("MapReady", nil)
map:Destroy()
task.wait(0.2)
ok("gone", Kit.map == nil and workspace:FindFirstChild("LookFx") == nil)
print(bad == 0 and NAME .. " ALL GOOD" or NAME .. " " .. bad .. " WRONG")
_G.DONE = true
