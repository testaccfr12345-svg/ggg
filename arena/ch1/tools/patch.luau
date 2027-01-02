-- patch.luau IN.rbxl WORK.json OUT.rbxl (lune): new scripts, new tables of numbers and the pictures and sounds they name go into a finished place file. No engine is opened. Called by patch.py
local fs, roblox, net = require("@lune/fs"), require("@lune/roblox"), require("@lune/serde")
local args = require("@lune/process").args
local game = roblox.deserializePlace(fs.readFile(args[1]))
local work = net.decode("json", fs.readFile(args[2]))
local function at(way)
	local o = game
	for i, w in way do
		local n = i == 1 and game:FindFirstChild(w) or i > 1 and o:FindFirstChild(w)
		if not n then
			if i == 1 then
				error("no service " .. w)
			end
			n = roblox.Instance.new("Folder")
			n.Name, n.Parent = w, o
		end
		o = n
	end
	return o
end
local changed, new = {}, {}
for _, s in work.scripts do
	local o = at(s.parent)
	local x = o:FindFirstChild(s.name)
	if x and x.ClassName ~= s.class then
		error(s.name .. " is a " .. x.ClassName)
	end
	if not x then
		x = roblox.Instance.new(s.class)
		x.Name = s.name
		x.Source = s.source
		x.Parent = o
		if s.class ~= "ModuleScript" then
			x.Disabled = s.off ~= nil
		end
		table.insert(new, s.name)
	elseif x.Source ~= s.source then
		x.Source = s.source
		table.insert(changed, s.name)
	end
end
local said = {}
for _, o in game:GetDescendants() do
	if o.ClassName == "Script" or o.ClassName == "LocalScript" or o.ClassName == "ModuleScript" then
		for n in string.gmatch(o.Source, "%d+") do
			if #n >= 9 and work.kinds[n] then
				said[n] = work.kinds[n]
			end
		end
	end
end
local own = game:FindFirstChild("ReplicatedStorage"):FindFirstChild("Own")
local out, into = 0, 0
for _, o in own:GetChildren() do
	if said[o.Name] then
		said[o.Name] = nil
	else
		o:Destroy()
		out += 1
	end
end
for n, kind in said do
	local o = roblox.Instance.new(kind == "sound" and "Sound" or "Decal")
	o.Name = n
	o[kind == "sound" and "SoundId" or "Texture"] = "rbxassetid://" .. n
	o.Parent = own
	into += 1
end
fs.writeFile(args[3], roblox.serializePlace(game))
table.sort(changed)
print("changed: " .. table.concat(changed, " "))
print("new: " .. table.concat(new, " "))
print("Own: " .. into .. " in, " .. out .. " out, " .. #own:GetChildren() .. " lie there")
