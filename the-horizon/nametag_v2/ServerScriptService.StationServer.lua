local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Api = ServerStorage:WaitForChild("StationApi")
local InvApi = ServerStorage:WaitForChild("InventoryApi")

local folder = ReplicatedStorage:FindFirstChild("Stations")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Stations"
	folder.Parent = ReplicatedStorage
end
local action = folder:FindFirstChild("Action")
if not action then
	action = Instance.new("RemoteEvent")
	action.Name = "Action"
	action.Parent = folder
end

local RANGE = 14
local TICK = 1
local SIGN_MAX = 60
local Shared = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items"))
local STACK = Shared.STACK_MAX

local COOKED = {
	raw_meat = "cooked_meat",
	raw_fish = "cooked_fish",
	raw_clownfish = "cooked_clownfish",
	raw_blue_tang = "cooked_blue_tang",
	raw_damsel = "cooked_damsel",
	raw_sergeant_major = "cooked_sergeant_major",
}
local DRIED = { raw_meat = "jerky" }
local FISH = { { "raw_fish", 50 }, { "raw_clownfish", 13 }, { "raw_blue_tang", 13 }, { "raw_damsel", 12 }, { "raw_sergeant_major", 12 } }

local KINDS = {
	Campfire = { size = 12, title = "Campfire", fuel = { planks = 420, fiber = 240, coal = 1200 }, convert = COOKED, every = 12, flame = "campfire sticks", fire = 5.5, base = 0.7, heat = 16 },
	Furnace = { size = 18, title = "Forge", fuel = { planks = 420, fiber = 240, coal = 1200 }, convert = { metal_ore = "metal_ingot", bucket_sand = { "glass", "glass", "wooden_bucket" }, bucket_seawater = { { "salt", 3, 6 }, "wooden_bucket" } }, every = 15, flame = "clay chamber", fire = 3, base = 1 },
	WallTorch = { size = 6, title = "Wall Torch", fuel = { planks = 420, leaves = 30, fiber = 240, coal = 1200 }, flame = "torch head", fire = 2.4 },
	GroundTorch = { size = 6, title = "Ground Torch", fuel = { planks = 420, leaves = 30, fiber = 240, coal = 1200 }, flame = "fuel", fire = 2, base = 0.3 },
	DryingRack = { size = 12, title = "Drying Rack", dry = DRIED, every = 120, yield = 4, hang = 4, sides = { CFrame.new(0.705, 0.032, -1.051) * CFrame.Angles(0, math.rad(118.61), 0), CFrame.new(-0.678, 0.099, -1.087) * CFrame.Angles(0, math.rad(-119.18), 0) } },
	CompostBin = { size = 16, title = "Compost Bin", compost = { spoiled_food = 1, spoiled_jerky = 1, leaves = 5 }, every = 60 },
	FishTrap = { size = 12, title = "Fish Trap", trap = true, every = 90, spread = 60 },
	PreservingBox = { size = 16, title = "Preserving Box" },
	RainCollector = { size = 1, title = "Rain Collector", rain = true, cap = 10, fill = 60, floor = 0.12, top = 2.3, radius = 0.76 },
}

local function keys(...)
	local out = {}
	for _, t in ipairs({ ... }) do
		for id in pairs(t) do
			table.insert(out, id)
		end
	end
	return out
end
KINDS.Campfire.accept = keys(KINDS.Campfire.fuel, COOKED)
KINDS.Furnace.accept = keys(KINDS.Furnace.fuel, KINDS.Furnace.convert)
KINDS.WallTorch.accept = keys(KINDS.WallTorch.fuel)
KINDS.GroundTorch.accept = keys(KINDS.GroundTorch.fuel)
KINDS.DryingRack.accept = keys(DRIED)
KINDS.CompostBin.accept = keys(KINDS.CompostBin.compost)
KINDS.FishTrap.accept = {}
KINDS.RainCollector.accept = { "cup_empty" }

local stations = {}
local byId = {}
local signs = {}
local signCount = 0
local lastAction = {}

local function slotsOf(list)
	local t = {}
	for _, e in ipairs(type(list) == "table" and list or {}) do
		t[e.i] = { id = e.id, n = e.n, d = e.d }
	end
	return t
end

local function encode(t, size)
	local out = {}
	for i = 1, size do
		local e = t[i]
		if e then
			table.insert(out, { i = i, id = e.id, n = e.n, d = e.d })
		end
	end
	return out
end

local function sigOf(t, size)
	local parts = {}
	for i = 1, size do
		local e = t[i]
		if e then
			table.insert(parts, i .. ":" .. e.id .. ":" .. e.n)
		end
	end
	return table.concat(parts, ",")
end

local function hasAny(t, size, set)
	for i = 1, size do
		local e = t[i]
		if e and set[e.id] then
			return true
		end
	end
	return false
end

local function seconds(t, size, set)
	local total = 0
	for i = 1, size do
		local e = t[i]
		if e and set[e.id] then
			total += set[e.id] * e.n
		end
	end
	return total
end

local function countOf(t, size, id)
	local total = 0
	for i = 1, size do
		local e = t[i]
		if e and e.id == id then
			total += e.n
		end
	end
	return total
end

local function removeOne(t, size, id)
	for i = size, 1, -1 do
		local e = t[i]
		if e and e.id == id then
			e.n -= 1
			if e.n <= 0 then
				t[i] = nil
			end
			return true
		end
	end
	return false
end

local function add(t, size, id, n)
	local solo = Shared.ITEMS[id] and Shared.ITEMS[id].Tool
	for i = 1, size do
		local e = t[i]
		if e and not solo and e.id == id and e.n + n <= STACK then
			local life = Shared.ITEMS[id] and Shared.ITEMS[id].Spoil
			if life and e.d then
				e.d = (e.d * e.n + (os.time() + life) * n) / (e.n + n)
			end
			e.n += n
			return true
		end
	end
	for i = 1, size do
		if not t[i] then
			t[i] = { id = id, n = n }
			return true
		end
	end
	return false
end

local function firstOf(t, size, set)
	for i = 1, size do
		local e = t[i]
		if e and set[e.id] then
			return e.id
		end
	end
	return nil
end

local function stateOf(s, items)
	local def = s.def
	local now = Workspace:GetServerTimeNow()
	if def.fuel then
		local left = seconds(items, def.size, def.fuel)
		local timeLeft = 0
		if s.burning then
			if def.convert and hasAny(items, def.size, def.convert) then
				timeLeft = def.every - s.timer
			else
				timeLeft = s.burn + left
			end
		end
		return { Burning = s.burning, HasFuel = left > 0, TimeLeft = math.max(timeLeft, 0), At = now }
	elseif def.dry then
		local drying = hasAny(items, def.size, def.dry)
		return { Drying = drying, TimeLeft = drying and math.max(def.every - s.timer, 0) or 0, At = now }
	elseif def.rain then
		return { Water = math.floor(s.water / def.cap * 100), Cups = math.floor(s.water), MaxCups = def.cap, At = now }
	end
	return nil
end

local function differs(a, b)
	if a == nil or b == nil then
		return a ~= b
	end
	if a.Burning ~= b.Burning or a.HasFuel ~= b.HasFuel or a.Drying ~= b.Drying or a.Water ~= b.Water or a.Cups ~= b.Cups then
		return true
	end
	if type(a.TimeLeft) ~= "number" or type(b.TimeLeft) ~= "number" then
		return false
	end
	local expected = b.TimeLeft
	if b.Burning or b.Drying then
		expected = math.max(b.TimeLeft - (a.At - b.At), 0)
	end
	return math.abs(expected - a.TimeLeft) > 1.5
end

local FIRE_SOUND = { loop = "rbxassetid://85172267804660", light = "rbxassetid://78177413785290", out = "rbxassetid://129113016131615" }

function FIRE_SOUND.cup(s)
	local holder = Instance.new("Attachment")
	holder.WorldPosition = s.waterPart and s.waterPart.Position or s.model:GetPivot().Position + Vector3.new(0, 2, 0)
	holder.Parent = workspace.Terrain
	local one = Instance.new("Sound")
	one.SoundId = "rbxassetid://132465816704865"
	one.Volume = 0.4
	one.PlaybackSpeed = 1.3
	one.RollOffMinDistance = 5
	one.RollOffMaxDistance = 40
	one.Parent = holder
	one:Play()
	task.delay(3, holder.Destroy, holder)
end

function FIRE_SOUND.make(s, part)
	local loud = math.clamp(s.def.fire / 5.5, 0.4, 1)
	local loop = Instance.new("Sound")
	loop.Name = "FireLoop"
	loop.SoundId = FIRE_SOUND.loop
	loop.Looped = true
	loop.Volume = 0.55 * loud
	loop.RollOffMode = Enum.RollOffMode.InverseTapered
	loop.RollOffMinDistance = 6 * loud
	loop.RollOffMaxDistance = 55 * loud
	loop.Parent = part
	s.crackle, s.loud = loop, loud
end

function FIRE_SOUND.once(s, which)
	local one = s.crackle:Clone()
	one.Name = "Fire" .. which
	one.SoundId = FIRE_SOUND[which]
	one.Looped = false
	one.Volume = (which == "light" and 0.8 or 0.6) * s.loud
	one.Parent = s.crackle.Parent
	one:Play()
	task.delay(2, one.Destroy, one)
end

local function setFlame(s)
	if s.crackle and s.lit ~= nil and s.lit ~= s.burning then
		FIRE_SOUND.once(s, s.burning and "light" or "out")
	end
	s.lit = s.burning
	if s.crackle and s.crackle.Playing ~= s.burning then
		s.crackle.Playing = s.burning
	end
	if s.light then
		s.light.Enabled = s.burning
		s.fire.Enabled = s.burning
	end
end

local function showWater(s)
	local p = s.waterPart
	if not p then
		return
	end
	local def = s.def
	local f = math.clamp(s.water / def.cap, 0, 1)
	local pct = math.floor(f * 100)
	if pct ~= s.shownWater then
		s.shownWater = pct
		local h = math.max(f * (def.top - def.floor), 0.02)
		p.Size = Vector3.new(h, def.radius * 2, def.radius * 2)
		p.Transparency = pct > 0 and 0.25 or 1
		s.waterWeld.C0 = s.waterBase * CFrame.new(def.floor + h / 2, 0, 0)
	end
	local cups = math.floor(s.water)
	if s.model:GetAttribute("WaterCups") ~= cups then
		s.model:SetAttribute("WaterCups", cups)
	end
end

local function step(s, dt, force)
	local def = s.def
	local size = def.size
	local items = slotsOf(Api:Invoke("get", s.id))
	local touched = sigOf(items, size) ~= s.sig
	local dirty = false
	if def.fuel then
		if s.burning then
			if s.burn <= 0 then
				local id = firstOf(items, size, def.fuel)
				if id then
					removeOne(items, size, id)
					s.burn += def.fuel[id]
					dirty = true
				else
					s.burning = false
				end
			end
			if s.burning then
				s.burn = math.max(s.burn - dt, 0)
				if def.convert and hasAny(items, size, def.convert) then
					s.timer += dt
					if s.timer >= def.every then
						s.timer = 0
						for i = 1, size do
							local e = items[i]
							local into = e and def.convert[e.id]
							if into then
								local keep = slotsOf(encode(items, size))
								removeOne(items, size, e.id)
								local ok = true
								for _, out in ipairs(type(into) == "table" and into or { into }) do
									if type(out) == "table" then
										ok = ok and add(items, size, out[1], math.random(out[2], out[3]))
									else
										ok = ok and add(items, size, out, 1)
									end
								end
								if ok then
									dirty = true
								else
									items = keep
								end
							end
						end
					end
				else
					s.timer = 0
				end
				if s.burn <= 0 and not hasAny(items, size, def.fuel) then
					s.burning = false
				end
			end
		end
		setFlame(s)
	elseif def.dry then
		local raw = firstOf(items, size, def.dry)
		if raw then
			s.timer += dt
			if s.timer >= def.every then
				s.timer = 0
				removeOne(items, size, raw)
				if add(items, size, def.dry[raw], def.yield) then
					dirty = true
				else
					add(items, size, raw, 1)
				end
			end
		else
			s.timer = 0
		end
	elseif def.compost then
		local ready = countOf(items, size, "spoiled_food") >= def.compost.spoiled_food or countOf(items, size, "spoiled_jerky") >= def.compost.spoiled_jerky or countOf(items, size, "leaves") >= def.compost.leaves
		if ready then
			s.timer += dt
			if s.timer >= def.every then
				s.timer = 0
				local id = countOf(items, size, "spoiled_food") >= def.compost.spoiled_food and "spoiled_food" or countOf(items, size, "spoiled_jerky") >= def.compost.spoiled_jerky and "spoiled_jerky" or "leaves"
				for _ = 1, def.compost[id] do
					removeOne(items, size, id)
				end
				if add(items, size, "fertilizer", 1) then
					dirty = true
					local sounds = require(ReplicatedStorage:WaitForChild("WorldSound"))
					sounds.play(s.model:GetPivot().Position + Vector3.new(0, 1.5, 0), sounds.IDS.dig, 0.45, 0.9, 30)
				else
					items = slotsOf(Api:Invoke("get", s.id))
				end
			end
		else
			s.timer = 0
		end
	elseif def.rain then
		s.water = math.min(def.cap, s.water + dt / def.fill)
		showWater(s)
	elseif def.trap and s.inWater then
		s.timer += dt
		if s.timer >= s.wait then
			s.timer = 0
			s.wait = def.every + math.random() * def.spread
			local roll = math.random() * 100
			local pick = FISH[1][1]
			for _, f in ipairs(FISH) do
				roll -= f[2]
				if roll <= 0 then
					pick = f[1]
					break
				end
			end
			if add(items, size, pick, 1) then
				dirty = true
				local sounds = require(ReplicatedStorage:WaitForChild("WorldSound"))
				sounds.play(s.model:GetPivot().Position, sounds.IDS.splash, 0.5, 1.2, 40)
			end
		end
	end
	if s.meats then
		local shown = math.min(#s.meats, math.ceil((countOf(items, size, "raw_meat") + countOf(items, size, "jerky") / def.yield) / def.hang))
		if shown ~= s.shown then
			s.shown = shown
			for i, m in ipairs(s.meats) do
				for _, p in ipairs(m:GetDescendants()) do
					if p:IsA("BasePart") then
						p.Transparency = i <= shown and 0 or 1
					end
				end
			end
		end
	end
	local state = stateOf(s, items)
	if dirty then
		Api:Invoke("set", s.id, encode(items, size), state)
		s.sent = state
	elseif state and (force or touched or differs(state, s.sent)) then
		Api:Invoke("state", s.id, state)
		s.sent = state
	end
	s.sig = sigOf(items, size)
end

local function bodyOf(model, name)
	local part = name and model:FindFirstChild(name, true)
	if part and part:IsA("Model") then
		part = part:FindFirstChildWhichIsA("BasePart", true)
	end
	if part and part:IsA("BasePart") then
		return part
	end
	return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
end

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root then
		return nil
	end
	return root
end

local function near(player, model)
	local root = rootOf(player)
	return root ~= nil and model.Parent ~= nil and (root.Position - (model:GetBoundingBox()).Position).Magnitude <= RANGE + 4
end

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Include
waterParams.FilterDescendantsInstances = { Workspace.Terrain }
waterParams.IgnoreWater = false

local function setupStation(model)
	local kind = model:GetAttribute("Deployable")
	local def = KINDS[kind or ""]
	if not def or model:GetAttribute("StationId") then
		return
	end
	local id = Api:Invoke("add", model, kind, def.size, def.accept)
	if not id then
		return
	end
	model:SetAttribute("StationId", id)
	local s = { id = id, model = model, kind = kind, def = def, burning = false, burn = 0, timer = 0, sig = "", sent = nil, wait = def.every or 0, water = 0 }
	if def.trap then
		local pivot = model:GetPivot().Position
		local hit = Workspace:Raycast(pivot + Vector3.new(0, 80, 0), Vector3.new(0, -80, 0), waterParams)
		s.inWater = hit ~= nil and hit.Material == Enum.Material.Water and hit.Position.Y > pivot.Y
	end
	if def.rain then
		local barrel = model:FindFirstChild("barrel", true)
		if barrel and barrel:IsA("BasePart") then
			local pivot = model:GetPivot()
			local at = pivot:PointToObjectSpace(barrel.Position)
			s.waterBase = barrel.CFrame:ToObjectSpace(pivot * CFrame.new(at.X, 0, at.Z)) * CFrame.Angles(0, 0, math.pi / 2)
			local water = Instance.new("Part")
			water.Name = "RainWater"
			water.Shape = Enum.PartType.Cylinder
			water.Material = Enum.Material.Glass
			water.Color = Color3.fromRGB(78, 150, 176)
			water.Reflectance = 0.08
			water.Transparency = 1
			water.CastShadow = false
			water.CanCollide = false
			water.CanQuery = false
			water.CanTouch = false
			water.Massless = true
			water.Anchored = false
			water.Size = Vector3.new(0.02, def.radius * 2, def.radius * 2)
			water.CFrame = barrel.CFrame * s.waterBase
			local weld = Instance.new("Weld")
			weld.Part0 = barrel
			weld.Part1 = water
			weld.C0 = s.waterBase
			weld.Parent = water
			water.Parent = model
			s.waterPart, s.waterWeld = water, weld
		end
	end
	if def.flame then
		local part = bodyOf(model, def.flame)
		if part then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 170, 90)
			light.Range = def.fire * 5
			light.Brightness = 2
			light.Shadows = true
			light.Enabled = false
			light.Parent = part
			local fire = Instance.new("Fire")
			fire.Size = def.fire
			fire.Heat = def.heat or def.fire * 2
			fire.Enabled = false
			fire.Parent = part
			if def.base then
				local at = Instance.new("Attachment")
				at.Name = "FireBase"
				at.Position = Vector3.new(0, def.base - part.Size.Y / 2, 0)
				at.Parent = part
				fire.Parent = at
			end
			s.light, s.fire = light, fire
			FIRE_SOUND.make(s, part)
		end
	end
	if def.dry then
		local meat = model:FindFirstChild("meat")
		if meat then
			local pivot = model:GetPivot()
			s.meats = { meat }
			for _, side in ipairs(def.sides) do
				local copy = meat:Clone()
				copy:PivotTo(pivot * side * pivot:Inverse() * meat:GetPivot())
				copy.Parent = model
				table.insert(s.meats, copy)
			end
		end
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = def.title
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = bodyOf(model)
	prompt.Triggered:Connect(function(player)
		Api:Invoke("open", id, player)
	end)
	stations[model] = s
	byId[id] = s
	step(s, 0, true)
	model.Destroying:Connect(function()
		stations[model] = nil
		byId[id] = nil
	end)
end

local function showSign(model, text)
	local part = bodyOf(model, "sign")
	if not part then
		return
	end
	local surface = part:FindFirstChild("SignText")
	if not surface then
		surface = Instance.new("SurfaceGui")
		surface.Name = "SignText"
		surface.Face = Enum.NormalId.Front
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 50
		surface.LightInfluence = 1
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(0.86, 0.8)
		label.Position = UDim2.fromScale(0.07, 0.1)
		label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		label.TextColor3 = Color3.fromRGB(46, 30, 18)
		label.TextScaled = true
		label.TextWrapped = true
		label.Parent = surface
		surface.Parent = part
	end
	surface.Text.Text = text
end

local function setupSign(model)
	if model:GetAttribute("Deployable") ~= "WoodenSign" or model:GetAttribute("StationId") then
		return
	end
	signCount += 1
	local id = "s:" .. signCount
	model:SetAttribute("StationId", id)
	signs[id] = model
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Write"
	prompt.ObjectText = "Wooden Sign"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = bodyOf(model, "sign")
	prompt.Triggered:Connect(function(player)
		local owner = model:GetAttribute("Owner")
		if owner and owner ~= player.UserId then
			return
		end
		if near(player, model) then
			action:FireClient(player, "sign", id)
		end
	end)
	model.Destroying:Connect(function()
		signs[id] = nil
	end)
end

local function setupTable(model)
	if model:GetAttribute("Deployable") ~= "CraftingTable" or model:GetAttribute("StationId") then
		return
	end
	model:SetAttribute("StationId", "table")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Craft"
	prompt.ObjectText = "Crafting Table"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = bodyOf(model, "bench")
	prompt.Triggered:Connect(function(player)
		if near(player, model) then
			action:FireClient(player, "table")
		end
	end)
end

local function watch(model)
	if not model:IsA("Model") then
		return
	end
	task.defer(function()
		if model.Parent then
			setupStation(model)
			setupSign(model)
			setupTable(model)
		end
	end)
end

local deployables = Workspace:WaitForChild("Deployables")
for _, model in ipairs(deployables:GetChildren()) do
	watch(model)
end
deployables.ChildAdded:Connect(watch)

action.OnServerEvent:Connect(function(player, id, verb, text)
	if type(id) ~= "string" or type(verb) ~= "string" then
		return
	end
	local now = os.clock()
	if now - (lastAction[player] or 0) < 0.3 then
		return
	end
	lastAction[player] = now
	if verb == "sign" then
		local model = signs[id]
		if not model or type(text) ~= "string" or not near(player, model) then
			return
		end
		local owner = model:GetAttribute("Owner")
		if owner and owner ~= player.UserId then
			return
		end
		if utf8.len(text) == nil or utf8.len(text) > SIGN_MAX then
			return
		end
		local ok, result = pcall(function()
			return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
		end)
		if ok and type(result) == "string" and model.Parent then
			showSign(model, result)
		end
		return
	end
	local s = byId[id]
	if s and s.def.rain and verb == "take" and near(player, s.model) then
		local items = slotsOf(Api:Invoke("get", s.id))
		if s.water >= 1 and countOf(items, s.def.size, "cup_empty") > 0 and InvApi:Invoke("give", player, "cup_clean", 1) then
			removeOne(items, s.def.size, "cup_empty")
			s.water -= 1
			showWater(s)
			FIRE_SOUND.cup(s)
			local state = stateOf(s, items)
			Api:Invoke("set", s.id, encode(items, s.def.size), state)
			s.sent = state
			s.sig = sigOf(items, s.def.size)
		end
		return
	end
	if not s or not s.def.fuel or not near(player, s.model) then
		return
	end
	if verb == "light" and not s.burning and hasAny(slotsOf(Api:Invoke("get", s.id)), s.def.size, s.def.fuel) then
		s.burning = true
		step(s, 0, true)
	elseif verb == "out" and s.burning then
		s.burning = false
		s.burn = 0
		step(s, 0, true)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastAction[player] = nil
end)

while true do
	task.wait(TICK)
	for _, s in pairs(stations) do
		local ok = pcall(step, s, TICK)
		if not ok then
			s.sig = ""
		end
	end
end
