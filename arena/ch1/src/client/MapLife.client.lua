-- starts the look of the map (light, rain, shine, steam) and its small lives (flames, dust, papers) as soon as it stands in the world, and changes over when another one comes.
-- The map = workspace[workspace.MapReady]; its light list = ReplicatedStorage.Look.<name> (form: LookKit)
local RS = game:GetService("ReplicatedStorage")
local Graphics = require(RS:WaitForChild("Graphics"))
local Ids = require(RS:WaitForChild("Ids"))
local Late = require(RS:WaitForChild("Late"))

local now = nil

local function look(map)
	local ok, err = pcall(Graphics.look, map)
	if not ok then
		warn("[Look] could not start: " .. tostring(err))
		pcall(Graphics.look, nil)
	end
end

-- the map comes from the server piece by piece, its attribute Count says how many things it has. The light is there from the first picture; when more came after that, begin once more with all of it
local function settle(map)
	local first = #map:GetDescendants()
	local all = map:GetAttribute("Count")
	local count, limit = first, os.clock() + 30
	while os.clock() < limit do
		if all and count >= all then
			break
		end
		task.wait(all and 0.1 or 0.5)
		if now ~= map then
			return
		end
		local n = #map:GetDescendants()
		if not all and n == count then
			break
		end
		count = n
	end
	if count > first then
		look(map)
	end
	Late.wait({ "Flames" }, 10)
	if now == map then
		pcall(Late.get("Flames").map, map)
	end
end

local function check()
	local name = workspace:GetAttribute("MapReady")
	local map = name and workspace:FindFirstChild(name) or nil
	if map ~= now then
		now = map
		look(map)
		if map then
			task.spawn(settle, map)
		end
	end
end

workspace:GetAttributeChangedSignal("MapReady"):Connect(check)
workspace.ChildAdded:Connect(function(i) -- the name may arrive before the map
	if i.Name == workspace:GetAttribute("MapReady") then
		check()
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
	for _, name in { "RainSheet", "Drop", "Glint", "GlintDiner", "Glow", "Cone", "RainLit", "Stream", "Flame", "Smoke", "SkySide", "SkyUp", "SkyDown" } do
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
