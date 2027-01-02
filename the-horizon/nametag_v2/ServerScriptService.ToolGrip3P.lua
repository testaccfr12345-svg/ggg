-- ToolGrip3P (Script, ServerScriptService) - 2026-12-02: the tools whose third-person clips move the tool in the hand
-- (ReplicatedStorage.Tool3P - a `grip` in TOOLS: the spears). On equipping one, the tool's RightGrip weld (the tool
-- fixed to the fist) is switched off and a Motor6D takes its place: C0 = the rig's hold - the clips' "Handle" keys
-- turn it as they turned the spear in the user's rig - and C1 = the tool's own hold on top, so with no clip playing it
-- sits exactly where the RightGrip held it. Put away: the motor goes with the tool.
local Players = game:GetService("Players")
local Tool3P = require(game:GetService("ReplicatedStorage"):WaitForChild("Tool3P"))

local function onEquipped(character, tool, grip)
	local arm = character:FindFirstChild("Right Arm")
	local handle = tool:FindFirstChild("Handle")
	if not (arm and handle and handle:IsA("BasePart")) then
		return
	end
	local weld = arm:FindFirstChild("RightGrip") or arm:WaitForChild("RightGrip", 3)
	if not weld or tool.Parent ~= character then
		return
	end
	local old = arm:FindFirstChild("ToolGrip3P")
	if old then
		old:Destroy()
	end
	-- (where the weld held it: arm -> handle)
	local hold = weld.C0 * weld.C1:Inverse()
	local motor = Instance.new("Motor6D")
	motor.Name = "ToolGrip3P"
	motor.Part0, motor.Part1 = arm, handle
	motor.C0, motor.C1 = grip, hold:Inverse() * grip
	motor.Parent = arm
	weld.Enabled = false
	local conn
	conn = tool.AncestryChanged:Connect(function()
		if tool.Parent ~= character then
			conn:Disconnect()
			if motor.Parent then
				motor:Destroy()
			end
		end
	end)
end

-- the bow's arrow (2026-12-02, user: "the arrow is invisible"): a player has only the bow - the user's Bow Rig has a
-- "Stone Arrow" on its HumanoidRootPart that the bow clips move (resting, nocked, drawn, flying off). On equipping the
-- bow a copy of it (ReplicatedStorage.Tool3P.Arrow3P - the joint's C0 / C1 as its attributes) goes on the character
-- with the same joint, so the clips move it as on the rig. Hidden while the player has no arrows; when one is shot
-- (Arrows goes down) hidden as the real one flies, back once the shot has settled. Put away: gone.
local function addArrow(character, tool)
	local root = character:FindFirstChild("HumanoidRootPart")
	local template = game:GetService("ReplicatedStorage"):FindFirstChild("Tool3P")
	template = template and template:FindFirstChild("Arrow3P")
	local player = Players:GetPlayerFromCharacter(character)
	if not (root and template and player) or tool.Parent ~= character then
		return
	end
	local old = character:FindFirstChild("Stone Arrow")
	if old then
		old:Destroy()
	end
	local arrow = template:Clone()
	arrow.Name = "Stone Arrow"
	arrow.Anchored, arrow.CanCollide, arrow.CanQuery, arrow.CanTouch, arrow.Massless = false, false, false, false, true
	local motor = Instance.new("Motor6D")
	motor.Name = "Arrow3P"
	motor.Part0, motor.Part1 = root, arrow
	motor.C0, motor.C1 = template:GetAttribute("C0"), template:GetAttribute("C1")
	motor.Parent = root
	local count = player:GetAttribute("Arrows") or 0
	local hiddenUntil = 0
	local function show()
		arrow.Transparency = ((player:GetAttribute("Arrows") or 0) > 0 and os.clock() >= hiddenUntil) and 0 or 1
	end
	show()
	arrow.Parent = character
	local conns = {}
	table.insert(conns, player:GetAttributeChangedSignal("Arrows"):Connect(function()
		local now = player:GetAttribute("Arrows") or 0
		if now < count then
			hiddenUntil = os.clock() + 1.15
			task.delay(1.2, show)
		end
		count = now
		show()
	end))
	table.insert(conns, tool.AncestryChanged:Connect(function()
		if tool.Parent ~= character then
			for _, c in ipairs(conns) do
				c:Disconnect()
			end
			motor:Destroy()
			arrow:Destroy()
		end
	end))
end

-- the Building Plan's hammer (2026-12-02): the plan has no handle - while it's held the hammer's idle / swing play
-- (Tool3P), with the user's rig's hammer (ReplicatedStorage.Tool3P.Hammer3P) in the right hand at the rig's hold - the
-- joint's C0 / C1 as its attributes. Put away: gone.
local function addProp(character, tool, name)
	local arm = character:FindFirstChild("Right Arm")
	local template = game:GetService("ReplicatedStorage"):FindFirstChild("Tool3P")
	template = template and template:FindFirstChild(name)
	if not (arm and template) or tool.Parent ~= character then
		return
	end
	local old = character:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local prop = template:Clone()
	prop.Anchored, prop.CanCollide, prop.CanQuery, prop.CanTouch, prop.Massless = false, false, false, false, true
	local motor = Instance.new("Motor6D")
	motor.Name = name
	motor.Part0, motor.Part1 = arm, prop
	motor.C0, motor.C1 = template:GetAttribute("C0"), template:GetAttribute("C1")
	motor.Parent = prop
	prop.Parent = character
	local conn
	conn = tool.AncestryChanged:Connect(function()
		if tool.Parent ~= character then
			conn:Disconnect()
			prop:Destroy()
		end
	end)
end

local function watch(character)
	character.ChildAdded:Connect(function(child)
		local def = child:IsA("Tool") and Tool3P.defOf(child)
		if def and def.grip then
			task.defer(onEquipped, character, child, def.grip)
		end
		if def and def.arrow then
			task.defer(addArrow, character, child)
		end
		if def and def.prop then
			task.defer(addProp, character, child, def.prop)
		end
	end)
end

local function onPlayer(player)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayer(p)
end
