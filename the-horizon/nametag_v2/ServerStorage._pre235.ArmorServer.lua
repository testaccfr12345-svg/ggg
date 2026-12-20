local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items"))
local Models = ServerStorage:WaitForChild("ArmorModels")

local BASE_HEALTH = 100
local RAGDOLL_CAP = 0.5
local BASE_TEMPERATURE = 18

local function apply(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or not character:IsDescendantOf(workspace) then
		return
	end
	local ids = {}
	local hp, resist, warmth = 0, 0, 0
	for id in string.gmatch(player:GetAttribute("Worn") or "", "[^,]+") do
		local item = Shared.ITEMS[id]
		if item then
			ids[id] = true
			hp += item.HP or 0
			resist += item.Ragdoll or 0
			warmth += item.Warmth or 0
		end
	end
	local folder = character:FindFirstChild("Armor")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Armor"
		folder.Parent = character
	end
	for _, set in ipairs(folder:GetChildren()) do
		if not ids[set.Name] then
			set:Destroy()
		end
	end
	for id in pairs(ids) do
		local template = Models:FindFirstChild(id)
		if template and not folder:FindFirstChild(id) then
			local set = template:Clone()
			for _, part in ipairs(set:GetDescendants()) do
				if part:IsA("BasePart") then
					local limb = character:FindFirstChild(part:GetAttribute("Limb") or "")
					local offset = part:GetAttribute("Offset")
					if limb and limb:IsA("BasePart") and typeof(offset) == "CFrame" then
						part.Anchored = false
						part.CanCollide = false
						part.CanQuery = false
						part.CanTouch = false
						part.Massless = true
						part.CFrame = limb.CFrame * offset
						local weld = Instance.new("Weld")
						weld.Part0 = limb
						weld.Part1 = part
						weld.C0 = offset
						weld.Parent = part
					else
						part:Destroy()
					end
				end
			end
			set.Parent = folder
		end
	end
	local ratio = humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth or 1
	local max = BASE_HEALTH + hp
	if humanoid.MaxHealth ~= max then
		humanoid.MaxHealth = max
		humanoid.Health = math.clamp(ratio, 0, 1) * max
	end
	character:SetAttribute("RagdollResist", math.min(resist / 100, RAGDOLL_CAP))
	character:SetAttribute("Warmth", warmth)
	player:SetAttribute("Temperature", BASE_TEMPERATURE + warmth)
	local list = {}
	for id in pairs(ids) do
		table.insert(list, id)
	end
	table.sort(list)
	character:SetAttribute("ArmorSet", table.concat(list, ","))
end

local function setup(player)
	player:GetAttributeChangedSignal("Worn"):Connect(function()
		apply(player)
	end)
	local function onCharacter(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		for _, name in ipairs({ "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
			character:WaitForChild(name, 10)
		end
		while humanoid and character.Parent and not character:IsDescendantOf(workspace) do
			task.wait()
		end
		if player.Character == character then
			apply(player)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

Players.PlayerAdded:Connect(setup)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(setup, player)
end
