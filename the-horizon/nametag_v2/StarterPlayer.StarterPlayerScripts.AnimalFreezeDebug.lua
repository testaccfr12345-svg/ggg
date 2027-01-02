-- AnimalFreezeDebug (LocalScript, StarterPlayerScripts) - 2026-11-30. TEMPORARY - for testing, to be removed later
-- (user: "if I click M it freezes all animals, M again it stops - we remove it later").
-- M: every animal on this screen stops where it is - the scripts that move them (the ...Brain scripts here, the
-- ...Life / ...Swim scripts in the SKM_ animal models) are switched off; M again: switched back on (each starts again
-- from where its animal stands). A note at the top of the screen while they're frozen.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

local function isAnimalScript(s)
	if not (s:IsA("LocalScript") or (s:IsA("Script") and s.RunContext == Enum.RunContext.Client)) then
		return false
	end
	if s.Name:sub(-5) == "Brain" then
		return true
	end
	local m = s.Parent
	return m ~= nil and m:IsA("Model") and m.Name:sub(1, 4) == "SKM_" and (s.Name:sub(-4) == "Life" or s.Name:sub(-4) == "Swim")
end
local function animalScripts()
	local list = {}
	local ps = player:FindFirstChildOfClass("PlayerScripts")
	if ps then
		for _, s in ipairs(ps:GetChildren()) do
			if isAnimalScript(s) then
				table.insert(list, s)
			end
		end
	end
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m.Name:sub(1, 4) == "SKM_" then
			for _, s in ipairs(m:GetChildren()) do
				if isAnimalScript(s) then
					table.insert(list, s)
				end
			end
		end
	end
	return list
end

local gui = Instance.new("ScreenGui")
gui.Name = "AnimalFreezeNote"
gui.ResetOnSpawn = false
gui.Enabled = false
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 8)
label.Size = UDim2.fromOffset(260, 28)
label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
label.BackgroundTransparency = 0.35
label.TextColor3 = Color3.new(1, 1, 1)
label.Font = Enum.Font.FredokaOne
label.TextSize = 18
label.Text = "Animals frozen (M)"
label.Parent = gui
Instance.new("UICorner").Parent = label
gui.Parent = player:WaitForChild("PlayerGui")

-- (Studio only - in a live game any player could freeze every animal on their screen, and nothing would bite them;
-- and M again only switches back on what was on: the old per-fish FishSwim scripts, off on purpose, came on too -
-- 2026-11-30)
local frozen = false
local wasOn = {}
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= Enum.KeyCode.M or UserInputService:GetFocusedTextBox()
		or not game:GetService("RunService"):IsStudio() then
		return
	end
	frozen = not frozen
	if frozen then
		table.clear(wasOn)
		for _, s in ipairs(animalScripts()) do
			if s.Enabled then
				wasOn[s] = true
				s.Enabled = false
			end
		end
	else
		for s in pairs(wasOn) do
			if s.Parent then
				s.Enabled = true
			end
		end
		table.clear(wasOn)
	end
	gui.Enabled = frozen
end)
