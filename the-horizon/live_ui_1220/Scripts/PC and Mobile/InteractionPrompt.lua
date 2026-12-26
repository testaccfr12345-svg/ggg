local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local PROMPT_SETTINGS = {
    PC = {
        X = 0,
        Y = 3,
        Scale = 117,
        BoxWidth = 29,
        BoxHeight = 29,
        HintTextSize = 19,
        ActionTextSize = 28,
        Gap = 3,
        KeyY = 3,
        BoxTransparency = 50,
        CornerRadius = 5,
        BoxEdgeBlur = 5,
        ShadowOpacity = 55,
        ShadowOffset = 2,
        ShadowBlur = 2,
        FadeInTime = 0.1,
        FadeOutTime = 0.1,
    },
    Mobile = {
        X = 0,
        Y = 3,
        Scale = 117,
        BoxHeight = 29,
        HintTextSize = 19,
        ActionTextSize = 28,
        Gap = 3,
        KeyY = 3,
        BoxTransparency = 50,
        CornerRadius = 5,
        BoxEdgeBlur = 5,
        ShadowOpacity = 55,
        ShadowOffset = 2,
        ShadowBlur = 2,
        FadeInTime = 0.1,
        FadeOutTime = 0.1,
    },
}


local IVORY = Color3.fromRGB(237, 232, 220)
local KEY_BACKGROUND = Color3.fromRGB(37, 30, 24)
local SHADOW = Color3.fromRGB(24, 19, 15)

local function createLabel(parent, name, color)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.BackgroundTransparency = 1
    label.Active = false
    label.Font = Enum.Font.GothamMedium
    label.TextColor3 = color
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Text = ""
    label.Parent = parent
    return label
end

local function addTextShadow(label, name)
    local shadow = Instance.new("UIShadow")
    shadow.Name = name
    shadow.Mode = Enum.ApplyShadowMode.Text
    shadow.Color = SHADOW
    shadow.Parent = label
    return shadow
end

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "HorizonInteractionPrompt"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local root = Instance.new("Frame")
root.Name = "SafeArea"
root.BackgroundTransparency = 1
root.Size = UDim2.fromScale(1, 1)
root.Parent = gui

local isTouch = false

local function newSlot(name)
    local s = {}

    local prompt = Instance.new("Frame")
    prompt.Name = name
    prompt.AnchorPoint = Vector2.new(0.5, 1)
    prompt.BackgroundTransparency = 1
    prompt.Visible = false
    prompt.Parent = root
    s.prompt = prompt

    local haze = Instance.new("ImageLabel")
    haze.Name = "Haze"
    haze.AnchorPoint = Vector2.new(0.5, 0.5)
    haze.Position = UDim2.fromScale(0.5, 0.5)
    haze.Size = UDim2.new(1, 60, 1, 46)
    haze.BackgroundTransparency = 1
    haze.Image = "rbxassetid://130881451468251"
    haze.ImageColor3 = Color3.new(0, 0, 0)
    haze.ImageTransparency = 1
    haze.ZIndex = 0
    haze.Parent = prompt
    s.haze = haze

    local keycap = Instance.new("Frame")
    keycap.Name = "Keycap"
    keycap.AnchorPoint = Vector2.new(0.5, 0)
    keycap.Position = UDim2.fromScale(0.5, 0)
    keycap.BackgroundColor3 = KEY_BACKGROUND
    keycap.BorderSizePixel = 0
    keycap.Parent = prompt
    s.keycap = keycap

    local corner = Instance.new("UICorner")
    corner.Parent = keycap
    s.corner = corner

    local keycapShadow = Instance.new("UIShadow")
    keycapShadow.Name = "KeycapShadow"
    keycapShadow.Color = KEY_BACKGROUND
    keycapShadow.Offset = UDim2.fromOffset(0, 0)
    keycapShadow.Spread = UDim2.fromOffset(0, 0)
    keycapShadow.ShowBehindParent = false
    keycapShadow.Transparency = 0.45
    keycapShadow.Parent = keycap
    s.keycapShadow = keycapShadow

    local key = createLabel(keycap, "Key", IVORY)
    key.Size = UDim2.fromScale(1, 1)
    key.Text = "E"
    key.Font = Enum.Font.PatrickHand
    s.key = key

    local tap = createLabel(keycap, "Tap", IVORY)
    tap.Size = UDim2.fromScale(1, 1)
    tap.Text = "TAP"
    tap.Font = Enum.Font.PatrickHand
    s.tap = tap
    s.tapShadow = addTextShadow(tap, "TapShadow")

    local action = createLabel(prompt, "Action", IVORY)
    action.Font = Enum.Font.PatrickHand
    action.ZIndex = 2
    action.Text = ""
    s.action = action
    s.actionShadow = addTextShadow(action, "ActionShadow")

    local sub = createLabel(prompt, "Sub", IVORY)
    sub.Font = Enum.Font.PatrickHand
    sub.ZIndex = 2
    sub.Text = ""
    s.sub = sub
    s.subShadow = addTextShadow(sub, "SubShadow")

    local opacity = Instance.new("NumberValue")
    opacity.Name = name .. "Opacity"
    opacity.Value = 0
    opacity.Parent = gui
    s.opacity = opacity

    local tapArea = Instance.new("TextButton")
    tapArea.Name = "TapArea"
    tapArea.BackgroundTransparency = 1
    tapArea.Text = ""
    tapArea.AutoButtonColor = false
    tapArea.Size = UDim2.fromScale(1, 1)
    tapArea.ZIndex = 3
    tapArea.Parent = prompt
    s.tapArea = tapArea

    return s
end

local slots = { newSlot("Prompt"), newSlot("Prompt2") }

local function applyOpacity(s)
    local settings = PROMPT_SETTINGS[isTouch and "Mobile" or "PC"]
    local alpha = s.opacity.Value
    s.key.TextTransparency = 1 - alpha
    s.tap.TextTransparency = 1 - alpha
    s.action.TextTransparency = 1 - alpha
    s.sub.TextTransparency = 1 - 0.75 * alpha
    s.keycap.BackgroundTransparency = 1 - (1 - settings.BoxTransparency / 100) * alpha
    local shadowTransparency = 1 - settings.ShadowOpacity / 100 * alpha
    s.tapShadow.Transparency = shadowTransparency
    s.actionShadow.Transparency = shadowTransparency
    s.subShadow.Transparency = shadowTransparency
    s.keycapShadow.Transparency = 1 - 0.55 * alpha
    s.haze.ImageTransparency = 1 - 0.18 * alpha
end

local function fadePrompt(s, visible)
    if s.fadeTween then
        s.fadeTween:Cancel()
        s.fadeTween = nil
    end

    local target = visible and 1 or 0
    local distance = math.abs(target - s.opacity.Value)
    if distance < 0.001 then
        s.opacity.Value = target
        s.prompt.Visible = visible
        return
    end

    local settings = PROMPT_SETTINGS[isTouch and "Mobile" or "PC"]
    local duration = (visible and settings.FadeInTime or settings.FadeOutTime) * distance
    local direction = visible and Enum.EasingDirection.Out or Enum.EasingDirection.In
    local tween = TweenService:Create(s.opacity, TweenInfo.new(duration, Enum.EasingStyle.Sine, direction), { Value = target })
    s.fadeTween = tween
    s.prompt.Visible = true

    tween.Completed:Once(function(playbackState)
        if s.fadeTween == tween and playbackState == Enum.PlaybackState.Completed then
            s.fadeTween = nil
            s.prompt.Visible = visible
        end
    end)
    tween:Play()
end

local function preferredMode()
    return UserInputService.PreferredInput == Enum.PreferredInput.Touch and "Mobile" or "PC"
end

local function measure(s, settings, scale, maxWidth)
    local boxWidth = settings.BoxWidth or settings.BoxHeight
    local actionLineHeight = math.max(25, settings.ActionTextSize + 5)
    local hintWidth = math.round(boxWidth * scale)
    if s.tap.Visible then
        local tapWidth = TextService:GetTextSize(s.tap.Text, math.max(1, math.round(settings.HintTextSize * scale)), s.tap.Font, Vector2.new(1000, 1000)).X
        hintWidth = math.max(hintWidth, math.ceil(tapWidth + 8 * scale))
    end
    local hintHeight = math.round(settings.BoxHeight * scale)
    local actionHeight = math.round(actionLineHeight * scale)
    local actionTop = hintHeight + math.round(settings.Gap * scale)
    local subHeight = s.sub.Text ~= "" and math.round(actionLineHeight * 0.75 * scale) or 0
    local promptHeight = actionTop + actionHeight + subHeight

    s.keycap.Size = UDim2.fromOffset(hintWidth, hintHeight)
    s.keycap.Position = UDim2.new(0.5, 0, 0, math.round(settings.KeyY * scale))
    s.corner.CornerRadius = UDim.new(0, math.round(settings.CornerRadius * scale))
    s.keycapShadow.Enabled = settings.BoxEdgeBlur > 0 and settings.BoxTransparency < 100
    s.keycapShadow.BlurRadius = UDim.new(0, settings.BoxEdgeBlur)

    local hintTextSize = math.max(1, math.round(settings.HintTextSize * scale))
    s.key.TextSize = hintTextSize
    s.tap.TextSize = hintTextSize
    s.action.Position = UDim2.fromOffset(0, actionTop)
    s.action.Size = UDim2.new(1, 0, 0, actionHeight)
    s.action.TextSize = math.max(1, math.round(settings.ActionTextSize * scale))
    s.sub.Position = UDim2.fromOffset(0, actionTop + actionHeight)
    s.sub.Size = UDim2.new(1, 0, 0, subHeight)
    s.sub.TextSize = math.max(1, math.round(settings.ActionTextSize * 0.72 * scale))

    local shadowOffset = UDim2.fromOffset(0, settings.ShadowOffset)
    local shadowBlur = UDim.new(0, settings.ShadowBlur)
    s.tapShadow.Offset = shadowOffset
    s.tapShadow.BlurRadius = shadowBlur
    s.actionShadow.Offset = shadowOffset
    s.actionShadow.BlurRadius = shadowBlur
    s.subShadow.Offset = shadowOffset
    s.subShadow.BlurRadius = shadowBlur

    local textBounds = TextService:GetTextSize(s.action.Text, s.action.TextSize, s.action.Font, Vector2.new(10000, 10000))
    local subBounds = TextService:GetTextSize(s.sub.Text, s.sub.TextSize, s.sub.Font, Vector2.new(10000, 10000))
    local promptWidth = math.min(maxWidth, math.max(hintWidth, math.ceil(textBounds.X) + 12, math.ceil(subBounds.X) + 12))
    return promptWidth, promptHeight
end

local function layout()
    local size = root.AbsoluteSize
    if size.X <= 24 or size.Y <= 24 then
        return
    end

    local settings = PROMPT_SETTINGS[isTouch and "Mobile" or "PC"]
    local deviceScale = math.clamp(math.min(size.X, size.Y) / 610, 0.8, 1.35)
    local boxWidth = settings.BoxWidth or settings.BoxHeight
    local actionLineHeight = math.max(25, settings.ActionTextSize + 5)
    local totalHeight = settings.BoxHeight + settings.Gap + actionLineHeight
    local scale = math.min(deviceScale * settings.Scale / 100, (size.X - 24) / boxWidth, (size.Y - 8) / totalHeight)

    local two = slots[2].current ~= nil
    local gap = two and math.round(36 * scale) or 0
    local maxWidth = two and math.floor((size.X - 24 - gap) / 2) or size.X - 24
    local w1, h1 = measure(slots[1], settings, scale, maxWidth)
    local w2, h2 = measure(slots[2], settings, scale, maxWidth)
    local total = two and w1 + gap + w2 or w1
    local height = two and math.max(h1, h2) or h1

    local xLimit = math.max(0, math.floor((size.X - total - 24) / 2))
    local x = math.clamp(math.round(settings.X * deviceScale), -xLimit, xLimit)
    local bottom = size.Y * 0.81 + settings.Y * deviceScale
    bottom = math.round(math.clamp(bottom, math.min(height, size.Y), size.Y))

    slots[1].prompt.Size = UDim2.fromOffset(w1, two and height or h1)
    slots[1].prompt.Position = UDim2.new(0.5, two and math.round(x - total / 2 + w1 / 2) or x, 0, bottom)
    slots[2].prompt.Size = UDim2.fromOffset(w2, height)
    slots[2].prompt.Position = UDim2.new(0.5, math.round(x + total / 2 - w2 / 2), 0, bottom)
    applyOpacity(slots[1])
    applyOpacity(slots[2])
end

local function updateInput()
    isTouch = preferredMode() == "Mobile"
    for _, s in slots do
        s.key.Visible = not isTouch
        s.tap.Visible = isTouch
        s.tapArea.Visible = not (isTouch and s == slots[1])
    end
    layout()
end

root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateInput)

for _, s in slots do
    s.opacity:GetPropertyChangedSignal("Value"):Connect(function()
        applyOpacity(s)
    end)
    applyOpacity(s)
end
gui.Parent = playerGui
updateInput()

local ProximityPromptService = game:GetService("ProximityPromptService")
local KEY_NAMES = { LeftShift = "Shift", RightShift = "Shift", LeftControl = "Ctrl", RightControl = "Ctrl", LeftAlt = "Alt", RightAlt = "Alt", Return = "Enter" }
local shownPrompts = {}
local holdInput = nil
local holdPrompt = nil

local function releaseHold()
    if holdInput and holdPrompt then
        local p = holdPrompt
        pcall(function()
            p:InputHoldEnd()
        end)
    end
    holdInput = nil
    holdPrompt = nil
end

local blocked = { tool = nil, was = nil }
local function refreshToolBlock()
    local want = isTouch
    local character = Players.LocalPlayer.Character
    local tool = want and character and character:FindFirstChildOfClass("Tool") or nil
    if tool == blocked.tool then
        return
    end
    if blocked.tool then
        local old, was = blocked.tool, blocked.was
        pcall(function()
            old.ManualActivationOnly = was
        end)
    end
    blocked.tool, blocked.was = nil, nil
    if tool then
        blocked.tool, blocked.was = tool, tool.ManualActivationOnly
        tool.ManualActivationOnly = true
    end
end

local LOOK_RANGE = 24
local LOOK_COS = math.cos(math.rad(7))
local function promptPosition(p)
    local parent = p.Parent
    if not parent then
        return nil
    end
    if parent:IsA("Attachment") then
        return parent.WorldPosition, parent.Parent
    elseif parent:IsA("BasePart") then
        return parent.Position, parent
    elseif parent:IsA("Model") then
        return parent:GetPivot().Position, parent
    end
    return nil
end
local LOOK_PAD = 0.25
local lookParams = RaycastParams.new()
lookParams.FilterType = Enum.RaycastFilterType.Exclude
lookParams.IgnoreWater = true
local lookBodies = setmetatable({}, { __mode = "k" })
local function rayBox(o, d, cf, size)
    o = cf:PointToObjectSpace(o)
    d = cf:VectorToObjectSpace(d)
    local h = size / 2 + Vector3.new(LOOK_PAD, LOOK_PAD, LOOK_PAD)
    local near, far = 0, LOOK_RANGE
    for _, axis in ipairs({ "X", "Y", "Z" }) do
        local oa, da, ha = o[axis], d[axis], h[axis]
        if math.abs(da) < 1e-6 then
            if math.abs(oa) > ha then
                return nil
            end
        else
            local t1, t2 = (-ha - oa) / da, (ha - oa) / da
            if t1 > t2 then
                t1, t2 = t2, t1
            end
            near, far = math.max(near, t1), math.min(far, t2)
            if near > far then
                return nil
            end
        end
    end
    return near
end
local function lookBody(p, owner)
    local link = p:FindFirstChild("LookBody")
    local want = link and link:IsA("ObjectValue") and link.Value or nil
    local now = os.clock()
    local c = lookBodies[p]
    if c and c.link == want and now - c.at < 1 then
        return c
    end
    local root = want or owner
    if not want and owner:IsA("BasePart") then
        local model = owner.Parent
        if model and model:IsA("Model") and model ~= workspace and model:GetExtentsSize().Magnitude < 30 then
            root = model
        end
    end
    c = { at = now, link = want, parts = {} }
    if root and not root:IsA("Terrain") then
        local hidden = {}
        local list = root:GetDescendants()
        table.insert(list, root)
        for _, x in ipairs(list) do
            if x:IsA("BasePart") then
                table.insert(x.Transparency < 1 and c.parts or hidden, x)
            end
        end
        if #c.parts == 0 then
            c.parts = hidden
        end
        if #c.parts > 60 and root:IsA("Model") then
            c.parts, c.model = {}, root
        end
    end
    lookBodies[p] = c
    return c
end
local function boxDistance(body, o, d)
    if body.model then
        if not body.model.Parent then
            return nil
        end
        local cf, size = body.model:GetBoundingBox()
        return rayBox(o, d, cf, size)
    end
    local best = nil
    for _, part in ipairs(body.parts) do
        if part.Parent then
            local t = rayBox(o, d, part.CFrame, part.Size)
            if t and (not best or t < best) then
                best = t
            end
        end
    end
    return best
end
local function lookedPrompt()
    local camera = workspace.CurrentCamera
    if not camera or #shownPrompts == 0 then
        return nil
    end
    local ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    lookParams.FilterDescendantsInstances = { Players.LocalPlayer.Character }
    local hit = workspace:Raycast(ray.Origin, ray.Direction * LOOK_RANGE, lookParams)
    local hitPart = hit and hit.Instance
    local wall = (hit and hit.Distance or LOOK_RANGE) + LOOK_PAD
    local near, nearT = nil, nil
    local best, bestDot = nil, LOOK_COS
    for _, p in ipairs(shownPrompts) do
        if p:GetAttribute("AlwaysLook") == true then
            return p
        end
    end
    for i = #shownPrompts, 1, -1 do
        local p = shownPrompts[i]
        local pos, owner = promptPosition(p)
        if owner and hitPart and not owner:IsA("Terrain") then
            local model = owner:IsA("Model") and owner or owner.Parent
            if hitPart == owner or hitPart:IsDescendantOf(owner) then
                return p
            end
            if model and model:IsA("Model") and model ~= workspace and hitPart:IsDescendantOf(model) and model:GetExtentsSize().Magnitude < 30 then
                return p
            end
        end
        local body = owner and lookBody(p, owner)
        if body and (#body.parts > 0 or body.model) then
            local t = boxDistance(body, ray.Origin, ray.Direction)
            if t and t <= wall and (not nearT or t < nearT) then
                near, nearT = p, t
            end
            pos = nil
        end
        if pos then
            local to = pos - ray.Origin
            local dist = to.Magnitude
            if dist > 0 and dist <= LOOK_RANGE and (not hit or dist <= hit.Distance + 1.5) then
                local d = to.Unit:Dot(ray.Direction)
                if d > bestDot then
                    best, bestDot = p, d
                end
            end
        end
    end
    return near or best
end
local lookTarget = nil

local function setSlot(s, p)
    if s.current == p then
        return
    end
    if s.conn then
        s.conn:Disconnect()
        s.conn = nil
    end
    if s.attrConn then
        s.attrConn:Disconnect()
        s.attrConn = nil
    end
    s.current = p
    if not p then
        fadePrompt(s, false)
        return
    end
    local function refresh()
        local keyCode = p.KeyboardKeyCode
        s.key.Text = KEY_NAMES[keyCode.Name] or keyCode.Name
        s.tap.Text = p.HoldDuration > 0 and "HOLD" or "TAP"
        local text = p.ActionText ~= "" and p.ActionText or p.ObjectText
        s.action.Text = string.upper(text)
        s.sub.Text = p:GetAttribute("Sub") or ""
        layout()
    end
    refresh()
    s.conn = p.Changed:Connect(refresh)
    s.attrConn = p:GetAttributeChangedSignal("Sub"):Connect(refresh)
    fadePrompt(s, true)
end

local function showTop()
    local top = shownPrompts[#shownPrompts]
    if isTouch then
        top = lookTarget
    end
    local second = nil
    if top and (top:GetAttribute("InMenu") or Players.LocalPlayer:GetAttribute("InvOpen")) then
        top = nil
    end
    if top then
        for i = #shownPrompts - 1, 1, -1 do
            local p = shownPrompts[i]
            if p.KeyboardKeyCode ~= top.KeyboardKeyCode and not p:GetAttribute("InMenu") and p.Parent == top.Parent then
                second = p
                break
            end
        end
    end
    if second and second.KeyboardKeyCode.Value < top.KeyboardKeyCode.Value then
        top, second = second, top
    end
    if holdPrompt and holdPrompt ~= top and holdPrompt ~= second then
        releaseHold()
    end
    setSlot(slots[1], top)
    setSlot(slots[2], second)
    layout()
    Players.LocalPlayer:SetAttribute("PromptAim", isTouch and top ~= nil and gui.Enabled)
    refreshToolBlock()
end

local function useCustom(object)
    if object:IsA("ProximityPrompt") then
        object.Style = Enum.ProximityPromptStyle.Custom
        if isTouch then
            object.ClickablePrompt = false
        end
    end
end
local function mapScan()
	local list = {}
	for _, c in ipairs(workspace:GetChildren()) do
		if not (c:IsA("Folder") and (c.Name == "Biomes" or c.Name == "Nature" or c.Name == "Swamp")) then
			table.insert(list, c)
			for _, d in ipairs(c:GetDescendants()) do
				table.insert(list, d)
			end
		end
	end
	return list
end
for _, object in ipairs(mapScan()) do
    useCustom(object)
end
workspace.DescendantAdded:Connect(useCustom)

local hideTokens = setmetatable({}, { __mode = "k" })
ProximityPromptService.PromptShown:Connect(function(shown)
    if shown.Style ~= Enum.ProximityPromptStyle.Custom then
        return
    end
    hideTokens[shown] = nil
    local index = table.find(shownPrompts, shown)
    if index then
        table.remove(shownPrompts, index)
    end
    table.insert(shownPrompts, shown)
    if not shown:GetAttribute("MenuHooked") then
        shown:SetAttribute("MenuHooked", true)
        shown:GetAttributeChangedSignal("InMenu"):Connect(function()
            if table.find(shownPrompts, shown) then
                showTop()
            end
        end)
    end
    showTop()
end)

ProximityPromptService.PromptHidden:Connect(function(hidden)
    if not table.find(shownPrompts, hidden) then
        return
    end
    local function drop()
        local index = table.find(shownPrompts, hidden)
        if index then
            table.remove(shownPrompts, index)
            if hidden == lookTarget then
                lookTarget = nil
            end
            showTop()
        end
    end
    local pos = promptPosition(hidden)
    local character = Players.LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if hidden.Enabled and hidden.Parent and pos and root and (pos - root.Position).Magnitude <= hidden.MaxActivationDistance then
        local token = {}
        hideTokens[hidden] = token
        task.delay(0.5, function()
            if hideTokens[hidden] == token then
                hideTokens[hidden] = nil
                drop()
            end
        end)
    else
        hideTokens[hidden] = nil
        drop()
    end
end)

game:GetService("RunService").RenderStepped:Connect(function()
    if not isTouch then
        if lookTarget then
            lookTarget = nil
            showTop()
        end
        return
    end
    local looked = lookedPrompt()
    if holdInput and lookTarget and table.find(shownPrompts, lookTarget) then
        looked = lookTarget
    end
    if looked ~= lookTarget then
        lookTarget = looked
        showTop()
    end
end)

for _, s in slots do
    s.tapArea.InputBegan:Connect(function(input)
        if not s.current or holdInput then
            return
        end
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            holdInput = input
            holdPrompt = s.current
            s.current:InputHoldBegin()
        end
    end)
end
UserInputService.InputEnded:Connect(function(input)
    if input == holdInput then
        releaseHold()
    end
end)

local worldTouch = nil
local function equippedTool()
    local character = Players.LocalPlayer.Character
    return character and character:FindFirstChildOfClass("Tool")
end
local function useTool(tool, hold)
    pcall(function()
        tool:Activate()
    end)
    if not hold then
        task.delay(0.05, function()
            pcall(function()
                tool:Deactivate()
            end)
        end)
    end
end
local catcherGui = Instance.new("ScreenGui")
catcherGui.Name = "TouchCatcher"
catcherGui.ResetOnSpawn = false
catcherGui.IgnoreGuiInset = true
catcherGui.ScreenInsets = Enum.ScreenInsets.None
catcherGui.DisplayOrder = -50
catcherGui.Parent = playerGui
local catcher = Instance.new("TextButton")
catcher.Name = "Catcher"
catcher.BackgroundTransparency = 1
catcher.Text = ""
catcher.AutoButtonColor = false
catcher.Selectable = false
catcher.Position = UDim2.fromScale(0.5, 0)
catcher.Size = UDim2.fromScale(0.5, 1)
catcher.Visible = false
catcher.Parent = catcherGui
local TAP_ZONE = { Left = 0.5, Right = 1, Top = 0.14, Bottom = 1 }
local GuiService = game:GetService("GuiService")
local function inTapZone(pos)
    local camera = workspace.CurrentCamera
    if not camera then
        return false
    end
    local size = camera.ViewportSize
    local inset = GuiService:GetGuiInset()
    local fx = (pos.X + inset.X) / size.X
    local fy = (pos.Y + inset.Y) / size.Y
    return fx >= TAP_ZONE.Left and fx <= TAP_ZONE.Right and fy >= TAP_ZONE.Top and fy <= TAP_ZONE.Bottom
end
catcher.Position = UDim2.fromScale(TAP_ZONE.Left, TAP_ZONE.Top)
catcher.Size = UDim2.fromScale(TAP_ZONE.Right - TAP_ZONE.Left, TAP_ZONE.Bottom - TAP_ZONE.Top)

local panTouches = {}
local function refreshCatcher()
    catcher.Visible = next(panTouches) ~= nil
end
local function beginTouch(input)
    if worldTouch then
        if worldTouch.tool or worldTouch.began then
            return
        end
        worldTouch = nil
    end
    local usePrompt = slots[1].current ~= nil and slots[1].prompt.Visible and gui.Enabled and not holdInput
    local touch = { input = input, start = input.Position, time = os.clock(), prompt = usePrompt, began = false, tool = nil }
    worldTouch = touch
    if usePrompt then
        local target = slots[1].current
        if target.HoldDuration > 0 then
            task.delay(0.2, function()
                if worldTouch == touch and slots[1].current == target and not holdInput and (input.Position - touch.start).Magnitude <= 14 then
                    touch.began = true
                    holdInput = input
                    holdPrompt = target
                    target:InputHoldBegin()
                end
            end)
        end
        return
    end
    task.delay(0.2, function()
        if worldTouch == touch and not touch.tool then
            local tool = equippedTool()
            if tool then
                touch.tool = tool
                useTool(tool, true)
            end
        end
    end)
end
UserInputService.InputBegan:Connect(function(input, processed)
    if processed or input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end
    if not inTapZone(input.Position) then
        return
    end
    panTouches[input] = true
    refreshCatcher()
    beginTouch(input)
end)
catcher.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch and not panTouches[input] then
        beginTouch(input)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    local touch = worldTouch
    if touch and input == touch.input and not touch.tool and (input.Position - touch.start).Magnitude > 14 then
        if touch.began then
            releaseHold()
        end
        worldTouch = nil
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if panTouches[input] then
        panTouches[input] = nil
        refreshCatcher()
    end
    local touch = worldTouch
    if not touch or input ~= touch.input then
        return
    end
    worldTouch = nil
    local still = (input.Position - touch.start).Magnitude <= 14
    if touch.prompt then
        local target = slots[1].current
        if not touch.began and still and target and target.HoldDuration <= 0 and os.clock() - touch.time < 0.4 then
            pcall(function()
                target:InputHoldBegin()
                target:InputHoldEnd()
            end)
        end
    elseif touch.tool then
        local tool = touch.tool
        pcall(function()
            tool:Deactivate()
        end)
    elseif still and os.clock() - touch.time < 0.4 then
        local tool = equippedTool()
        if tool then
            useTool(tool, false)
        end
    end
end)

local function resetTouches()
    local touch = worldTouch
    worldTouch = nil
    if touch and touch.tool then
        local tool = touch.tool
        pcall(function()
            tool:Deactivate()
        end)
    end
    if holdInput then
        releaseHold()
    end
    table.clear(panTouches)
    refreshCatcher()
end
UserInputService.WindowFocusReleased:Connect(resetTouches)
UserInputService.WindowFocused:Connect(resetTouches)
Players.LocalPlayer.CharacterAdded:Connect(resetTouches)

local function watchCharacter(character)
    character.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then
            refreshToolBlock()
        end
    end)
    character.ChildRemoved:Connect(function(child)
        if child:IsA("Tool") then
            refreshToolBlock()
        end
    end)
end
Players.LocalPlayer.CharacterAdded:Connect(watchCharacter)
if Players.LocalPlayer.Character then
    watchCharacter(Players.LocalPlayer.Character)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshToolBlock)
Players.LocalPlayer:GetAttributeChangedSignal("InvOpen"):Connect(showTop)
