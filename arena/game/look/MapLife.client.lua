-- starts the look of the new map (light, rain, shine, steam) as soon as it stands in the world, and ends it when it goes
local RS = game:GetService("ReplicatedStorage")
local Graphics = require(RS:WaitForChild("Graphics"))
local Ids = require(RS:WaitForChild("Ids"))

local now = nil

-- Map_M1 while building. In the finished game it is called Map_Alley like the old one, which has no lamps of this kind
local function isOurs(i)
	return i.Name == "Map_M1" or i.Name == "Map_Alley" and i:FindFirstChild("Lamp_S1", true) ~= nil or i.Name == "Map_Alley" and i:FindFirstChild("Lamps") ~= nil and i:FindFirstChild("Puddles") ~= nil
end

local function look(map)
	local ok, err = pcall(Graphics.look, map)
	if not ok then
		warn("[Look] could not start: " .. tostring(err))
		pcall(Graphics.look, nil)
	end
end

-- the map comes from the server piece by piece. When more came after the start, begin once more with all of it
local function settle(map)
	local first = #map:GetDescendants()
	local count = first
	for _ = 1, 20 do
		task.wait(0.5)
		if now ~= map then
			return
		end
		local n = #map:GetDescendants()
		if n == count then
			break
		end
		count = n
	end
	if count > first then
		look(map)
	end
end

local function check()
	local best = nil
	for _, i in workspace:GetChildren() do
		if isOurs(i) then
			best = i
			break
		end
	end
	if best ~= now then
		now = best
		look(best)
		if best then
			task.spawn(settle, best)
		end
	end
end

workspace.ChildAdded:Connect(function(i)
	if i.Name == "Map_M1" then
		check()
	elseif i.Name == "Map_Alley" then
		for _ = 1, 40 do -- its parts may come after it
			if i.Parent ~= workspace or now == i then
				return
			end
			check()
			task.wait(0.5)
		end
	end
end)
workspace.ChildRemoved:Connect(function(i)
	if i == now then
		check()
	end
end)
check()

-- the pictures of rain and light first, so nothing pops in
task.spawn(function()
	local list = {}
	for _, name in { "RainSheet", "Drop", "Splash", "Glint", "GlintDiner", "Glow", "Cone", "RainLit", "Ring", "Drip", "Stream", "Flow", "Flame", "Smoke", "SkySide", "SkyUp", "SkyDown" } do
		local id = tostring(Ids[name] or "")
		if string.find(id, "%d") then
			local d = Instance.new("Decal")
			d.Texture = string.find(id, "://", 1, true) and id or "rbxassetid://" .. id
			table.insert(list, d)
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
	for _, d in list do
		d:Destroy()
	end
end)
