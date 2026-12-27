local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local D = "/tmp/claude-0/s/616169558719/scratchpad/promo/sc/"
local game = roblox.deserializePlace(fs.readFile(D .. "base2.rbxl"))
local ws = game:GetService("Workspace")
local rs = game:GetService("ReplicatedStorage")
local kit = roblox.Instance.new("Folder")
kit.Name = "VideoKit"
local drop = { Script = 1, LocalScript = 1, ModuleScript = 1, PackageLink = 1, Sound = 1, KeyframeSequence = 1, ObjectValue = 1, ScreenGui = 1, BillboardGui = 1, ProximityPrompt = 1, Animation = 1, NumberValue = 1, StringValue = 1, ClickDetector = 1 }
local function clean(m)
	for _, d in m:GetDescendants() do
		pcall(function() if drop[d.ClassName] or d.Name == "InitialPoses" or d.Name == "BearClips" then d:Destroy() end end)
	end
end
local want = { "Caveman", "Cavewoman", "Captain", "Swordsman", "Marksman", "SKM_Bear_Animations", "Boat", "JunglePalm3", "JungleTree2", "bush a", "bush b", "bush c", "Wooden Platform", "Wooden Wall", "Wooden Window Wall", "Wooden Door Wall", "Wooden Roof", "Wooden Stairs", "Wooden Ceiling", "campfire stacked burned", "chest", "torch ground", "stone boulder", "Stone Axe", "Bow", "Cutlass", "Captain Cutlass", "Building Hammer", "Stone Arrow", "Stone Spear" }
for _, n in want do
	local o = ws:FindFirstChild(n)
	if not o then print("MISSING", n) continue end
	local c = o:Clone()
	clean(c)
	c.Parent = kit
	local cls = {}
	for _, d in c:GetDescendants() do cls[d.ClassName] = (cls[d.ClassName] or 0) + 1 end
	local t = {}
	for k, v in cls do table.insert(t, k .. v) end
	print(n, c.ClassName, #c:GetDescendants(), table.concat(t, " "))
end
for _, n in { "Caveman", "Cavewoman", "Captain", "Boat" } do
	local a = {}
	for _, d in kit:FindFirstChild(n):GetDescendants() do
		if d.ClassName == "Motor6D" or d.ClassName == "Weld" or d.ClassName == "WeldConstraint" then
			local p0, p1 = d.Part0, d.Part1
			table.insert(a, d.ClassName:sub(1, 5) .. ":" .. d.Name .. "=" .. tostring(p0 and p0.Name) .. ">" .. tostring(p1 and p1.Name))
		end
	end
	print("J", n, table.concat(a, " "):sub(1, 900))
end
kit.Parent = nil
fs.writeFile(D .. "kit.rbxm", roblox.serializeModel({ kit }))
print("kit bytes", #fs.readFile(D .. "kit.rbxm"), #kit:GetDescendants())
local list = {}
local clips = {}
local function grab(k, name)
	local out, len = {}, 0
	local frames = {}
	for _, f in k:GetChildren() do if f.ClassName == "Keyframe" then table.insert(frames, f) end end
	table.sort(frames, function(a, b) return a.Time < b.Time end)
	for _, f in frames do
		len = math.max(len, f.Time)
		for _, p in f:GetDescendants() do
			if p.ClassName == "Pose" and (p.Weight == nil or p.Weight > 0) then
				local c = p.CFrame
				out[p.Name] = out[p.Name] or {}
				local r = { f.Time, c.X, c.Y, c.Z, c.RightVector.X, c.UpVector.X, -c.LookVector.X, c.RightVector.Y, c.UpVector.Y, -c.LookVector.Y, c.RightVector.Z, c.UpVector.Z, -c.LookVector.Z }
				table.insert(out[p.Name], r)
			end
		end
	end
	clips[name] = { len = len, loop = k.Loop, j = out }
end
local pub = ws:FindFirstChild("PUBLISH THESE - tool animations")
for _, r in { ws, pub } do
	for _, m in r:GetChildren() do
		if m.ClassName == "KeyframeSequence" or m.ClassName == "Model" then
			local src = m.ClassName == "KeyframeSequence" and { m } or m:GetDescendants()
			for _, k in src do
				if k.ClassName == "KeyframeSequence" then
					local n = m.Name .. "/" .. k.Name
					grab(k, n)
					local js = {}
					for j, v in clips[n].j do table.insert(js, j .. #v) end
					table.insert(list, string.format("%s len %.2f loop %s: %s", n, clips[n].len, tostring(clips[n].loop), table.concat(js, ",")))
				end
			end
		end
	end
end
table.sort(list)
for _, l in list do print("KS", l) end
fs.writeFile(D .. "clips.json", serde.encode("json", clips))
local bc = ws:FindFirstChild("SKM_Bear_Animations"):FindFirstChild("BearClips")
for _, n in { "Run", "Walk", "Idle", "Rear", "Swipe" } do fs.writeFile(D .. "bear_" .. n .. ".luau", bc:FindFirstChild(n).Source) end
