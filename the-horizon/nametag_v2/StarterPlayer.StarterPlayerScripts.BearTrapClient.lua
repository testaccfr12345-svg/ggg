-- BearTrapClient (LocalScript, StarterPlayerScripts) - 2026-12-10, UPDATE 280b
-- Caught in a bear trap (character attribute Trapped, BearTrapServer): the game's own E prompt (InteractionPrompt
-- draws it) on the trap you're in, "Free yourself" - only while you look down at it. Hold E for FREE_TIME s; the text
-- under it shows how far along you are (0-100%). Letting go / looking up starts it over.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("BearTrap")

local FREE_TIME = 4
local LOOK_DOWN = -0.5

local prompt = nil
local trap = nil
local holding = false
local startAt = 0
local shownPct = nil
local controls = nil
local frozen = false

local function freeze(on)
	if frozen == on then
		return
	end
	if not controls then
		local ok, c = pcall(function()
			return require(player.PlayerScripts.PlayerModule):GetControls()
		end)
		controls = ok and c or nil
		if not controls then
			return
		end
	end
	frozen = on
	if on then
		controls:Disable()
	else
		controls:Enable()
	end
end

local function setPct(pct)
	if prompt and pct ~= shownPct then
		shownPct = pct
		prompt:SetAttribute("Sub", pct .. "%")
	end
end

local function drop()
	if prompt then
		prompt:Destroy()
	end
	prompt, trap, holding, shownPct = nil, nil, false, nil
end

local function trapUnder(root)
	local folder = workspace:FindFirstChild("Deployables")
	local best, bestD = nil, 4
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		if m:IsA("Model") and m:GetAttribute("Deployable") == "BearTrap" then
			local p = m:GetPivot().Position
			local d = Vector2.new(p.X - root.Position.X, p.Z - root.Position.Z).Magnitude
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return best
end

local function make(model)
	local part = model:FindFirstChild("pan", true)
	if part and not part:IsA("BasePart") then
		part = part:FindFirstChildWhichIsA("BasePart", true)
	end
	part = part or model:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = "FreePrompt"
	p.ActionText = "Free yourself"
	p.ObjectText = "Bear Trap"
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.HoldDuration = FREE_TIME
	p.RequiresLineOfSight = false
	p.MaxActivationDistance = 10
	p.Enabled = false
	p:SetAttribute("Sub", "0%")
	p:SetAttribute("NoBlock", true)
	p.PromptButtonHoldBegan:Connect(function()
		holding = true
		startAt = os.clock()
		remote:FireServer("hold")
	end)
	p.PromptButtonHoldEnded:Connect(function()
		if holding then
			holding = false
			if os.clock() - startAt < FREE_TIME - 0.1 then
				remote:FireServer("stop")
			end
		end
		setPct(0)
	end)
	p.Triggered:Connect(function()
		setPct(100)
		remote:FireServer("free")
	end)
	p.Parent = part
	prompt, trap, shownPct = p, model, 0
end

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or character:GetAttribute("Trapped") ~= true then
		freeze(false)
		if prompt then
			drop()
		end
		return
	end
	freeze(true)
	if not prompt or not trap or not trap.Parent then
		drop()
		local m = trapUnder(root)
		if not m then
			return
		end
		make(m)
		if not prompt then
			return
		end
	end
	local camera = workspace.CurrentCamera
	local down = camera ~= nil and camera.CFrame.LookVector.Y < LOOK_DOWN
	if prompt.Enabled ~= down then
		prompt.Enabled = down
	end
	if holding then
		setPct(math.min(100, math.floor((os.clock() - startAt) / FREE_TIME * 100)))
	end
end)
