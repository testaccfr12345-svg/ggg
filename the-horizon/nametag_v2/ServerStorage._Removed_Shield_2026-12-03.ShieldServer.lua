-- ShieldServer (Script, ServerScriptService) - 2026-11-27: the shield raised / lowered.
-- A player's ShieldClient says when they raise (hold the click) or lower the shield (ReplicatedStorage.ShieldEvent,
-- true / false). Only while they really hold the shield (a tool with ViewModel "ShieldAnim1") does their character get
-- ShieldUp = true and ShieldUpAt = when it went up; put away or dropped - down. ShieldBlock (ServerStorage) reads them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SHIELD_VM = "ShieldAnim1"

local ev = ReplicatedStorage:FindFirstChild("ShieldEvent")
if not ev then
	ev = Instance.new("RemoteEvent")
	ev.Name = "ShieldEvent"
	ev.Parent = ReplicatedStorage
end

local function holdsShield(character)
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("ViewModel") == SHIELD_VM
end

local function setUp(character, up)
	if up then
		if character:GetAttribute("ShieldUp") ~= true then
			character:SetAttribute("ShieldUpAt", workspace:GetServerTimeNow())
		end
		character:SetAttribute("ShieldUp", true)
	else
		character:SetAttribute("ShieldUp", nil)
		character:SetAttribute("ShieldUpAt", nil)
	end
end

ev.OnServerEvent:Connect(function(player, up)
	if typeof(up) ~= "boolean" then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	setUp(character, up and humanoid.Health > 0 and holdsShield(character))
end)

-- (the shield put away, dropped, or the player down: it's down)
local function watch(character)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") and child:GetAttribute("ViewModel") == SHIELD_VM then
			setUp(character, false)
		end
	end)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		humanoid.Died:Connect(function()
			setUp(character, false)
		end)
	end
end

local function onPlayer(player)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayer(player)
end