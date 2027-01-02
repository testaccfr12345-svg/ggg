local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local SleepPose = require(ReplicatedStorage:WaitForChild("SleepPose"))
local remote = ReplicatedStorage:WaitForChild("Sleep")

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	DarkText = Color3.fromRGB(27, 26, 20),
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	Range = 300,
	Blur = 24,
	Lift = 0.8,
}
local FONT = Font.fromEnum(CONFIG.FontEnum)

local existing = playerGui:FindFirstChild("SleepUI")
if existing then
	existing:Destroy()
end

local function new(className, props, parent)
	local object = Instance.new(className)
	for key, value in pairs(props) do
		object[key] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

local function label(parent, props)
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextColor3 = CONFIG.Text,
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = "",
	}, parent)
	for key, value in pairs(props) do
		l[key] = value
	end
	l.TextSize = math.floor((props.TextSize or 18) * CONFIG.FontScale + 0.5)
	return l
end

local gui = new("ScreenGui", { Name = "SleepUI", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 60, Enabled = false }, playerGui)
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
end)
local eyelids = new("Frame", { Name = "Eyelids", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, gui)
local LID_SOFT = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.16, 0.03),
	NumberSequenceKeypoint.new(0.38, 0.28),
	NumberSequenceKeypoint.new(0.62, 0.7),
	NumberSequenceKeypoint.new(0.84, 0.95),
	NumberSequenceKeypoint.new(1, 1),
})
local lidSegs = {}
for i = 1, 17 do
	local ang = math.rad(-80 + (i - 1) * 160 / 16)
	local pair = { cx = math.sin(ang), cy = math.cos(ang) }
	for _, top in ipairs({ true, false }) do
		local seg = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 2 }, eyelids)
		local edge = new("Frame", {
			Name = "SoftEdge",
			AnchorPoint = Vector2.new(0, top and 0 or 1),
			Position = UDim2.new(0, 0, top and 1 or 0, top and -1 or 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 2,
		}, seg)
		new("UIGradient", { Rotation = top and 90 or 270, Transparency = LID_SOFT }, edge)
		pair[top and "top" or "bottom"] = seg
		pair[top and "topEdge" or "bottomEdge"] = edge
	end
	lidSegs[i] = pair
end
local dark = new("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3 }, gui)
local title = label(gui, { Name = "Title", Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(600, 60), TextSize = 48, ZIndex = 4 })
local sub = label(gui, { Name = "Sub", Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(600, 34), TextSize = 26, ZIndex = 4 })
local getUp = new("TextButton", {
	Name = "GetUp",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.64),
	Size = UDim2.fromOffset(190, 52),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	AutoButtonColor = true,
	FontFace = FONT,
	TextColor3 = CONFIG.DarkText,
	TextTransparency = 1,
	TextSize = math.floor(32 * CONFIG.FontScale + 0.5),
	Text = "Get up",
	Visible = false,
	ZIndex = 4,
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 12) }, getUp)
local hint = label(getUp, { Name = "Hint", Position = UDim2.new(0.5, 0, 1, 18), Size = UDim2.fromOffset(190, 24), TextSize = 20, ZIndex = 4, Text = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) and "or tap the screen" or "or press E" })

local blur = Lighting:FindFirstChild("SleepBlur") or new("BlurEffect", { Name = "SleepBlur", Size = 0, Enabled = false }, Lighting)
local tint = Lighting:FindFirstChild("SleepTint") or new("ColorCorrectionEffect", { Name = "SleepTint", Enabled = false }, Lighting)

local function smooth(u)
	return u * u * (3 - 2 * u)
end

local function formatTime(clockTime)
	local total = math.floor(clockTime * 60) % (24 * 60)
	local hour = math.floor(total / 60)
	local h12 = hour % 12
	if h12 == 0 then
		h12 = 12
	end
	return string.format("%d:%02d %s", h12, total % 60, hour < 12 and "AM" or "PM")
end

local EYE_OPEN = {
	{ 0, 0 }, { 0.03, 0.003 }, { 0.1, 0.008 }, { 0.163, 0.025 }, { 0.23, 0.046 }, { 0.297, 0.077 }, { 0.363, 0.107 },
	{ 0.43, 0.136 }, { 0.497, 0.157 }, { 0.563, 0.175 }, { 0.63, 0.187 }, { 0.697, 0.196 }, { 0.763, 0.202 }, { 0.83, 0.206 },
	{ 0.897, 0.208 }, { 1.03, 0.211 }, { 1.097, 0.221 }, { 1.163, 0.237 }, { 1.23, 0.26 }, { 1.297, 0.284 }, { 1.363, 0.329 },
	{ 1.43, 0.39 }, { 1.497, 0.468 }, { 1.563, 0.56 }, { 1.63, 0.68 }, { 1.7, 0.8 },
}
local OPEN, CLOSE = {}, {}
for i, k in ipairs(EYE_OPEN) do
	OPEN[i] = { k[1], k[2] / CONFIG.Lift }
	CLOSE[#EYE_OPEN + 1 - i] = { 1.7 - k[1], k[2] / CONFIG.Lift }
end
local QUICK = { { 0, 0 }, { 0.4, 1 } }

local me = {}
local motors = setmetatable({}, { __mode = "k" })
local posed = setmetatable({}, { __mode = "k" })

local function playLids(track, length)
	me.lids = track
	me.lidsAt = os.clock()
	me.lidsScale = length and length / track[#track][1] or 1
end

local function lidValue()
	local track = me.lids
	if not track then
		return me.lidOpen or 1
	end
	local t = (os.clock() - me.lidsAt) / me.lidsScale
	for i = 2, #track do
		if t < track[i][1] or i == #track then
			local a, b = track[i - 1], track[i]
			local u = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
			return a[2] + (b[2] - a[2]) * (#track > 2 and u or smooth(u))
		end
	end
	return track[#track][2]
end

local lidW, lidH, lidPanel = -1, -1, 1
local function lidLayout(lift)
	local span = 1.8
	local w = math.max(1, eyelids.AbsoluteSize.X)
	local h = math.max(1, eyelids.AbsoluteSize.Y)
	if w ~= lidW or h ~= lidH then
		lidW, lidH = w, h
		local diag = math.sqrt(w * w + h * h)
		lidPanel = diag * 2
		local feather = math.max(30, h * 0.12)
		for _, sg in ipairs(lidSegs) do
			sg.top.Size = UDim2.fromOffset(diag * 4, lidPanel)
			sg.bottom.Size = UDim2.fromOffset(diag * 4, lidPanel)
			sg.topEdge.Size = UDim2.new(1, 0, 0, feather + 1)
			sg.bottomEdge.Size = UDim2.new(1, 0, 0, feather + 1)
		end
	end
	local half = lidPanel * 0.5
	local slope = 2 * h / w
	for _, sg in ipairs(lidSegs) do
		local x = sg.cx * span
		local ua = math.atan(lift * sg.cx / (span * sg.cy) * slope)
		local uy = 0.5 - lift * sg.cy
		local ly = 0.5 + lift * sg.cy
		sg.top.Rotation = math.deg(ua)
		sg.top.Position = UDim2.fromOffset((x + 1) * w * 0.5 + math.sin(ua) * half, uy * h - math.cos(ua) * half)
		sg.bottom.Rotation = -math.deg(ua)
		sg.bottom.Position = UDim2.fromOffset((x + 1) * w * 0.5 + math.sin(ua) * half, ly * h + math.cos(ua) * half)
	end
end

local function setLids(open)
	open = math.clamp(open, 0, 1)
	eyelids.Visible = open < 0.999
	if eyelids.Visible then
		lidLayout(open * CONFIG.Lift)
	end
	dark.BackgroundTransparency = math.clamp(open / 0.12, 0, 1)
	local shut = 1 - open
	blur.Size = CONFIG.Blur * shut
	blur.Enabled = shut > 0.01
	local bright = 1 - 0.5 * shut
	tint.TintColor = Color3.new(bright, bright, bright)
	tint.Enabled = shut > 0.01
end

local function headParts(character)
	local list = {}
	for _, name in ipairs({ "Head", "Hat" }) do
		local part = character:FindFirstChild(name)
		if part then
			table.insert(list, part)
			for _, d in ipairs(part:GetDescendants()) do
				if d:IsA("BasePart") or d:IsA("Decal") then
					table.insert(list, d)
				end
			end
		end
	end
	for _, acc in ipairs(character:GetChildren()) do
		if acc:IsA("Accessory") then
			for _, d in ipairs(acc:GetDescendants()) do
				if d:IsA("BasePart") then
					table.insert(list, d)
				end
			end
		end
	end
	return list
end

local function blockInput(on)
	if not on then
		ContextActionService:UnbindAction("SleepBlock")
		return
	end
	ContextActionService:BindActionAtPriority("SleepBlock", function(_, state, input)
		if state == Enum.UserInputState.Begin and input.KeyCode == Enum.KeyCode.E then
			me.wantLeave = true
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump, Enum.KeyCode.E)
end

-- (UPDATE 287, bad ping) E on a bed / sleeping mat starts here at once: the camera, the eyelids and the walk to the bed
-- go on as "walk" until the server's own SleepPhase comes (it then lies you down as before); if it hasn't come in
-- PRED_WAIT s the server said no, and it all ends again
local PRED_WAIT = 3
local pred
remote.OnClientEvent:Connect(function(verb)
	if verb == "deny" and pred then
		pred.at = -math.huge
	end
end)
local function sleepPhase(character)
	local phase = character:GetAttribute("SleepPhase")
	if phase then
		pred = nil
		return phase
	end
	if pred and pred.character == character then
		if os.clock() - pred.at < PRED_WAIT then
			return "walk"
		end
		pred = nil
	end
	return nil
end
local function bedOf(character)
	local link = character:FindFirstChild("SleepBed")
	if link and link.Value then
		return link.Value, character:GetAttribute("SleepSide")
	end
	if pred and pred.character == character then
		return pred.bed, pred.side
	end
	return nil, nil
end
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player or prompt.Name ~= "SleepPrompt" or me.character or Workspace:GetAttribute("SleepSkip") then
		return
	end
	local bed = prompt:FindFirstAncestorWhichIsA("Model")
	while bed and not bed:GetAttribute("Deployable") do
		bed = bed:FindFirstAncestorWhichIsA("Model")
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	-- (the same checks as SleepServer's startSleep)
	if not bed or bed:GetAttribute("Sleeper") or not humanoid or not root or humanoid.Health <= 0 or humanoid.Sit
		or root.Anchored or character:GetAttribute("Ragdolled") or humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		return
	end
	local rel = bed:GetPivot():PointToObjectSpace(root.Position)
	if rel.Magnitude > 14 then
		return
	end
	humanoid:UnequipTools()
	pred = { character = character, bed = bed, side = rel.X < 0 and -1 or 1, at = os.clock() }
end)

local function start(character)
	local camera = Workspace.CurrentCamera
	local head = character:FindFirstChild("Head")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	me.character = character
	me.humanoid = humanoid
	me.eye = head ~= nil and (character:GetAttribute("SleepRespawn") == true or (camera.CFrame.Position - head.Position).Magnitude < 1.5)
	me.cam = camera.CFrame
	me.startedAt = os.clock()
	me.cameraType = camera.CameraType
	me.mouseIcon = UserInputService.MouseIconEnabled
	UserInputService.MouseIconEnabled = false
	me.settled = false
	me.phase = nil
	me.predWake = nil
	me.hidden = me.eye and headParts(character) or {}
	camera.CameraType = Enum.CameraType.Scriptable
	blockInput(true)
	if humanoid then
		me.autoRotate = humanoid.AutoRotate
		humanoid.AutoRotate = false
	end
	ProximityPromptService.Enabled = false
	gui.Enabled = true
	me.guis = {}
	for _, g in ipairs(playerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled and not character:GetAttribute("SleepRespawn") then
			g.Enabled = false
			table.insert(me.guis, g)
		end
	end
	me.lids = nil
	local bed, side = bedOf(character)
	if bed and humanoid then
		local stand = bed:GetPivot() * SleepPose.key(side, "stand", SleepPose.kind(bed)).cf
		humanoid:MoveTo(stand.Position)
	end
end

local function finish()
	local camera = Workspace.CurrentCamera
	camera.CameraType = me.cameraType or Enum.CameraType.Custom
	if camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end
	if me.humanoid and me.humanoid.Parent then
		camera.CameraSubject = me.humanoid
	end
	me.restoreUntil = os.clock() + 1.5
	blockInput(false)
	if me.mouseIcon ~= nil then
		UserInputService.MouseIconEnabled = true
	end
	if me.humanoid and me.humanoid.Parent then
		me.humanoid.PlatformStand = false
		if me.autoRotate ~= nil then
			me.humanoid.AutoRotate = me.autoRotate
		end
	end
	for _, d in ipairs(me.hidden or {}) do
		d.LocalTransparencyModifier = 0
	end
	ProximityPromptService.Enabled = true
	gui.Enabled = false
	for _, g in ipairs(me.guis or {}) do
		g.Enabled = true
	end
	me.guis = nil
	me.skipped = nil
	getUp.Visible = false
	blur.Enabled = false
	blur.Size = 0
	tint.Enabled = false
	me.lids = nil
	me.character = nil
	me.hidden = nil
end

local function leave()
	local character = me.character
	local phase = character and character:GetAttribute("SleepPhase")
	if (phase == "lie" or phase == "walk") and not Workspace:GetAttribute("SleepSkip") then
		if phase == "lie" and not me.predWake then
			me.predWake = os.clock()
			playLids(QUICK, 0.4)
		end
		remote:FireServer("leave")
	end
end

getUp.Activated:Connect(leave)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and me.character and me.phase == "lie" and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
		me.wantLeave = true
	end
end)

local function eyeOf(head)
	return head.CFrame * CFrame.new(0, 0.2, -0.45)
end

RunService.PreSimulation:Connect(function()
	local t = Workspace:GetServerTimeNow()
	local camera = Workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position
	for _, other in ipairs(Players:GetPlayers()) do
		local character = other.Character
		local phase = character and character:GetAttribute("SleepPhase")
		if phase and phase ~= "walk" then
			local link = character:FindFirstChild("SleepBed")
			local bed = link and link.Value
			local root = character:FindFirstChild("HumanoidRootPart")
			if bed and root and root.Anchored and eye and (root.Position - eye).Magnitude < CONFIG.Range then
				local m = motors[character]
				if not m or not m.root.Parent then
					m = SleepPose.motors(character)
					motors[character] = m
				end
				if m then
					local at = character:GetAttribute("SleepAt") or t
					local pose = SleepPose.sample(phase, math.max(0, t - at), character:GetAttribute("SleepSide"), character:GetAttribute("SleepFrom"), SleepPose.kind(bed))
					root.CFrame = bed:GetPivot() * pose.cf
					SleepPose.apply(m, pose)
					posed[character] = m
				end
			end
		elseif character and posed[character] then
			for _, motor in pairs(posed[character]) do
				motor.Transform = CFrame.identity
			end
			posed[character] = nil
		end
	end
end)

RunService:BindToRenderStep("SleepCutscene", Enum.RenderPriority.Camera.Value + 5, function(dt)
	local character = player.Character
	local phase = character and sleepPhase(character)
	if phase and not me.character then
		start(character)
	elseif me.character and (not phase or character ~= me.character) then
		finish()
		return
	end
	if not me.character then
		local camera = Workspace.CurrentCamera
		if me.restoreUntil and os.clock() < me.restoreUntil and camera.CameraType == Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Custom
		end
		return
	end
	if me.wantLeave then
		me.wantLeave = false
		leave()
	end
	local camera = Workspace.CurrentCamera
	local humanoid = me.humanoid
	local head = character:FindFirstChild("Head")
	local root = character:FindFirstChild("HumanoidRootPart")
	local bed, side = bedOf(character)
	if not head or not root or not bed then
		return
	end
	if phase ~= me.phase then
		local was = me.phase
		me.phase = phase
		if phase == "down" and humanoid then
			humanoid.PlatformStand = true
		elseif phase == "lie" then
			playLids(CLOSE, 2.6)
		elseif phase == "wake" and not character:GetAttribute("SleepRespawn") then
			local hold = character:GetAttribute("SleepHold") or SleepPose.WAKE
			if not (me.predWake and hold < SleepPose.WAKE) then
				playLids(hold >= SleepPose.WAKE and OPEN or QUICK, hold)
			end
		elseif phase == "up" and was ~= "wake" then
			playLids({ { 0, lidValue() }, { 0.4, 1 } })
		end
	end
	if me.predWake and (phase ~= "lie" or os.clock() - me.predWake > 0.6 + 2 * player:GetNetworkPing()) then
		if phase == "lie" then
			playLids({ { 0, lidValue() }, { 0.4, 0 } })
		end
		me.predWake = nil
	end
	if phase == "walk" and not me.settled then
		local stand = bed:GetPivot() * SleepPose.key(side, "stand", SleepPose.kind(bed)).cf
		local flat = (stand.Position - root.Position) * Vector3.new(1, 0, 1)
		if character:GetAttribute("SleepPhase") and (flat.Magnitude < 0.9 or os.clock() - me.startedAt > 2) then
			me.settled = true
			remote:FireServer("settle")
		end
	end

	for _, g in ipairs(playerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled and not character:GetAttribute("SleepRespawn") then
			g.Enabled = false
			if not table.find(me.guis, g) then
				table.insert(me.guis, g)
			end
		end
	end

	local target
	local rate
	if me.eye then
		for _, d in ipairs(me.hidden) do
			d.LocalTransparencyModifier = 1
		end
		local eye = eyeOf(head)
		if phase == "walk" or not root.Anchored then
			target = CFrame.new(eye.Position) * me.cam.Rotation
		else
			target = eye
		end
		rate = os.clock() - me.startedAt < 0.8 and 6 or 14
	else
		local pivot = bed:GetPivot()
		local s = side == -1 and -1 or 1
		local resting = phase == "lie" or phase == "wake"
		local lift = SleepPose.key(s, "back", SleepPose.kind(bed)).cf.Y - 2.6
		local from = pivot * (resting and Vector3.new(s * 1.4, 7.6 + lift, -0.4) or Vector3.new(s * 7.5, 6.2 + lift, -3.2))
		local look = resting and head.Position or (root.Position + Vector3.new(0, 0.6, 0))
		target = CFrame.lookAt(from, look)
		rate = resting and 1.2 or 2.2
	end
	me.cam = me.cam:Lerp(target, 1 - math.exp(-dt * rate))
	camera.CFrame = me.cam
	camera.Focus = CFrame.new(head.Position)

	local open = lidValue()
	setLids(open)
	local skipAt = Workspace:GetAttribute("SleepSkip")
	local closed = open < 0.05
	local need = Workspace:GetAttribute("SleepNeed") or 1
	local asleep = Workspace:GetAttribute("Sleepers") or 0
	if skipAt then
		me.skipped = true
	end
	local showText = closed and phase == "lie"
	if me.skipped then
		title.Text = formatTime(Lighting.ClockTime)
		sub.Text = "Sleeping..."
	elseif showText then
		title.Text = "Sleeping " .. asleep .. " / " .. need
		sub.Text = need > 1 and "Everyone has to sleep to skip the night" or "Sweet dreams..."
	end
	local fade = math.min(1, dt * 5)
	title.TextTransparency += ((showText and 0 or 1) - title.TextTransparency) * fade
	sub.TextTransparency += ((showText and 0.3 or 1) - sub.TextTransparency) * fade
	local showButton = showText and not skipAt and need > 1
	getUp.Visible = getUp.BackgroundTransparency < 0.99 or showButton
	getUp.BackgroundTransparency += ((showButton and 0 or 1) - getUp.BackgroundTransparency) * fade
	getUp.TextTransparency = getUp.BackgroundTransparency
	hint.TextTransparency = 0.4 + 0.6 * getUp.BackgroundTransparency
end)
