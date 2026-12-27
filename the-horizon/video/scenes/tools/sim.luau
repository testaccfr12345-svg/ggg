local fs = require("@lune/fs")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local D = "/tmp/claude-0/s/616169558719/scratchpad/promo/sc/"
local P = "/home/user/ggg/the-horizon/video/scenes/"
local RC = roblox.CFrame
local function la(p, q)
	local z = (p - q).Unit
	local x = roblox.Vector3.new(0, 1, 0):Cross(z).Unit
	local y = z:Cross(x)
	return RC.new(p.X, p.Y, p.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z)
end
local env = { smooth = nil, CFrame = { new = RC.new, Angles = RC.Angles, lookAt = la }, Vector3 = roblox.Vector3, math = math, table = table, ipairs = ipairs, pairs = pairs, print = print }
local function load(f) return luau.load(fs.readFile(f), { debugName = f, environment = env, injectGlobals = true })() end
local Rig, Clips, make = load(P .. "Rig.luau"), load(D .. "Clips.luau"), load(P .. "Scenes.luau")
local kit = roblox.deserializeModel(fs.readFile(D .. "kit.rbxm"))[1]
local CF, V3 = roblox.CFrame, roblox.Vector3
local JN = { Neck = "Head", RootJoint = "Torso", ["Right Shoulder"] = "Right Arm", ["Left Shoulder"] = "Left Arm", ["Right Hip"] = "Right Leg", ["Left Hip"] = "Left Leg" }
local LIMB = { L_Leg = "Left Leg", R_Leg = "Right Leg", L_Arm = "Left Arm", R_Arm = "Right Arm", Body = "Torso", Hat = "Head", t = "Head" }
local E, B = {}, {}
local function c12(c) local r, u, l, p = c.RightVector, c.UpVector, c.LookVector, c.Position; return { p.X, p.Y, p.Z, r.X, r.Y, r.Z, u.X, u.Y, u.Z, -l.X, -l.Y, -l.Z } end
local function add(tag, c, s, col) table.insert(B, { tag, c12(c), { s.X, s.Y, s.Z }, col }) end
function E.ground(x, z)
	if z > 0 then return math.max(-15, -0.35 * z) end
	local u = math.min(1, -z / 40)
	return 9 * u * u * (3 - 2 * u)
end
local function actor(name, tag, skin, cloth)
	local m = kit:FindFirstChild(name)
	local o = { c0 = {}, c1 = {} }
	local loose, sz = {}, {}
	for _, d in m:GetDescendants() do if d.ClassName == "Motor6D" then o.c0[JN[d.Name]] = d.C0; o.c1[JN[d.Name]] = d.C1:Inverse() end end
	for _, d in m:GetChildren() do
		if d.ClassName == "Part" or d.ClassName == "MeshPart" then
			if LIMB[d.Name] then table.insert(loose, { d.Name, LIMB[d.Name], m:FindFirstChild(LIMB[d.Name]).CFrame:Inverse() * d.CFrame, d.Size }) else sz[d.Name] = d.Size end
		end
	end
	return { pose = function(root, layers, adj, tool)
		local Q = Rig.solve(o, Clips, root, layers, adj)
		for n, c in Q do if n ~= "HumanoidRootPart" then local s = sz[n]; if n == "Head" then s = V3.new(1.2, 1.2, 1.2) end; add(tag .. ":" .. n, c, s, skin) end end
		add(tag .. ":face", Q.Head * CF.new(0, 0, -0.62), V3.new(0.9, 0.35, 0.1), "#111111")
		for _, l in loose do if l[1] == "Body" then add(tag .. ":Body", Q.Torso * CF.new(0, -0.9, 0), V3.new(2.15, 1.4, 1.15), cloth) elseif l[1] == "Hat" then add(tag .. ":Hat", Q.Head * CF.new(0, 0.62, 0.15), V3.new(1.5, 0.5, 1.5), cloth) end end
		if tool then add(tag .. ":tool", Q["Right Arm"] * CF.new(0, -1, -1.4), V3.new(0.2, 0.3, 3), "#cfd3d8") end
	end }
end
E.man = actor("Caveman", "man", "#c98f6a", "#5b3b22")
E.friend = actor("Cavewoman", "friend", "#d9a27c", "#7a2f1c")
for _, q in { { "Captain", "Captain" }, { "Swordsman", "Swordsman" }, { "Swordsman2", "Swordsman" }, { "Marksman", "Marksman" }, { "Marksman2", "Marksman" } } do E[q[1]] = actor(q[2], q[1], "#7c5c46", q[1] == "Captain" and "#7d1420" or "#2c3f5a") end
function E.bear(c, clip, t) add("bear:body", c * CF.new(0, clip == "Rear" and 4.2 or 3, 0) * CF.Angles(clip == "Rear" and math.rad(60) or 0, 0, 0), V3.new(3.4, 4, 7), "#4b2f1c"); add("bear:head", c * CF.new(0, clip == "Rear" and 8 or 4, clip == "Rear" and -2 or -4.2), V3.new(2, 2, 2.4), "#6b4429") end
function E.boat(c) add("boat:deck", c * CF.new(0, 0.5, 0.3), V3.new(14, 2, 21), "#8a6338"); add("boat:l", c * CF.new(-10.5, -1.2, 1), V3.new(3.7, 3.7, 29), "#7a5530"); add("boat:r", c * CF.new(10.5, -1.2, 1), V3.new(3.7, 3.7, 29), "#7a5530"); add("boat:sail", c * CF.new(0, 12.7, 10.5), V3.new(11.3, 10.8, 0.5), "#e6d8b8"); add("boat:mast", c * CF.new(0, 12, 9), V3.new(0.8, 21, 0.8), "#6a4726") end
function E.coconut(c) add("nut", c, V3.new(1.15, 1.15, 1.15), "#3e2a18") end
function E.arrow(c) add("arrow", c * CF.new(0.2, 1, -2), V3.new(0.1, 0.1, 2.6), "#ffffff") end
function E.arrowFly(c) add("arrow", c, V3.new(0.1, 0.1, 2.6), "#ffffff") end
local PC = { floor = { 12, 1.8, 12, 0, 1.1, 0 }, wall = { 12, 10, 1.1, 0, 7, -5.47 }, wall2 = { 12, 10, 1.1, 0, 7, -5.47 }, window = { 12, 10, 1.1, 0, 7, -5.47 }, door = { 12, 10, 1.1, 0, 7, -5.47 }, roof = { 12, 0.9, 12, 0, 11.6, 0 } }
function E.piece(k, c) local p = PC[k]; add("base:" .. k, c * CF.new(p[4], p[5], p[6]), V3.new(p[1], p[2], p[3]), k == "door" and "#6f4a28" or "#8f6a3f") end
function E.palm() add("palm", CF.new(9, E.ground(9, -17) + 19, -17), V3.new(2.5, 38, 3), "#7b5a38") end
function E.dust() end
function E.shake() end
local cam
function E.cam(c, f) cam = { c12(c), f } end
local S = make(E)
local out = {}
for i, s in S do
	local fr = {}
	for k = 0, 7 do
		local t = s.dur * (k + 0.5) / 8
		B = {}
		if i == 4 then E.palm() end
		s.step(t)
		table.insert(fr, { t = t, cam = cam[1], fov = cam[2], b = B })
	end
	table.insert(out, { name = s.name, f = fr })
end
fs.writeFile(D .. "sim.json", serde.encode("json", out))
print("scenes", #S)
