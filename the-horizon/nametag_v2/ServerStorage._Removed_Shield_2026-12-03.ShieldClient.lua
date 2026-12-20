-- ShieldClient (LocalScript, StarterPlayerScripts) - 2026-11-27: the shield's block.
-- Holding the click with the shield (a tool with ViewModel "ShieldAnim1" - ToolViewModelClient raises it) tells the
-- server it's up; letting go / putting it away - down (ReplicatedStorage.ShieldEvent). When an attack meets the shield
-- (ShieldBlock on the server) every screen hears a heavy wooden thud there; the blocker's view jolts and they're shoved
-- back a little - harder from a bigger attacker.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local ev = ReplicatedStorage:WaitForChild("ShieldEvent")

local SHIELD_VM = "ShieldAnim1"
-- (a hit on the wooden shield: "Wood Impact, Hit Wood Desk With Broken Pool Cue" 13 / 18 (ProSoundEffects); measured:
-- peak 0.58 / 0.59 at 0.04 s, gone by 0.25 s - the second bounces again at 0.3 s, cut before) { id, how long, volume }
local THUD = { { 9120903990, 0.3, 1.1 }, { 9120908635, 0.27, 1.1 } }
local THUD_RANGE = 90
-- (the blocker: shoved back SHOVE studs/s x the hit's strength; the view jolts JOLT x strength)
local SHOVE, JOLT = 22, 0.55

-- ---- raising / lowering
local up = false
local function send(value)
	if value ~= up then
		up = value
		ev:FireServer(value)
	end
end

local function watchTool(tool)
	if not tool:IsA("Tool") or tool:GetAttribute("ViewModel") ~= SHIELD_VM then
		return
	end
	local conns = {}
	table.insert(conns, tool.Activated:Connect(function()
		send(true)
	end))
	table.insert(conns, tool.Deactivated:Connect(function()
		send(false)
	end))
	table.insert(conns, tool.Unequipped:Connect(function()
		send(false)
	end))
	tool.AncestryChanged:Connect(function()
		if not tool:IsDescendantOf(game) then
			for _, c in ipairs(conns) do
				c:Disconnect()
			end
		end
	end)
end

-- (tools watched once each: from the backpack, or straight into the hand)
local watched = setmetatable({}, { __mode = "k" })
local function watchOnce(tool)
	if not watched[tool] then
		watched[tool] = true
		watchTool(tool)
	end
end
player.CharacterAdded:Connect(function(character)
	up = false
	character.ChildAdded:Connect(watchOnce)
	for _, child in ipairs(character:GetChildren()) do
		watchOnce(child)
	end
	local backpack = player:WaitForChild("Backpack")
	backpack.ChildAdded:Connect(watchOnce)
	for _, item in ipairs(backpack:GetChildren()) do
		watchOnce(item)
	end
end)
if player.Character then
	local character = player.Character
	character.ChildAdded:Connect(watchOnce)
	for _, child in ipairs(character:GetChildren()) do
		watchOnce(child)
	end
	local backpack = player:FindFirstChild("Backpack")
	if backpack then
		backpack.ChildAdded:Connect(watchOnce)
		for _, item in ipairs(backpack:GetChildren()) do
			watchOnce(item)
		end
	end
end

-- ---- a block: the thud there; for the blocker the jolt and the shove
local jolt = 0
RunService:BindToRenderStep("ShieldJolt", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if jolt <= 0 then
		return
	end
	local camera = workspace.CurrentCamera
	if camera then
		local k = jolt * jolt
		local t = os.clock() * 30
		camera.CFrame *= CFrame.Angles(math.rad(2.2) * k * (0.6 + math.noise(t, 0.5) * 0.4), math.rad(1.2) * k * math.noise(0.5, t),
			math.rad(1) * k * math.noise(t, t))
	end
	jolt = math.max(0, jolt - dt * 3)
end)

local function thud(at, strength)
	local take = THUD[math.random(#THUD)]
	local holder = Instance.new("Attachment")
	holder.WorldPosition = at
	holder.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. take[1]
	s.Volume = take[3] * (0.75 + 0.25 * math.min(1, strength))
	s.PlaybackSpeed = 1.05 - 0.12 * math.min(1.5, strength) + math.random() * 0.06
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 6
	s.RollOffMaxDistance = THUD_RANGE
	s.Parent = holder
	s:Play()
	task.delay(take[2] / s.PlaybackSpeed, function()
		s:Stop()
		holder:Destroy()
	end)
end

ev.OnClientEvent:Connect(function(action, character, dir, strength)
	if action ~= "blocked" or typeof(character) ~= "Instance" or typeof(dir) ~= "Vector3" then
		return
	end
	strength = typeof(strength) == "number" and math.clamp(strength, 0, 1.5) or 0.6
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	-- (the shield's in front of them, where it was hit)
	thud(root.Position + root.CFrame.LookVector * 1.6 + Vector3.new(0, 0.6, 0), strength)
	if character == player.Character then
		jolt = math.min(1, jolt + 0.45 + JOLT * strength)
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, 0), v.Z) + Vector3.new(dir.X, 0, dir.Z).Unit * SHOVE * strength
	end
end)