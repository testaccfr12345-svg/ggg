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
    local second = nil
    if top and top:GetAttribute("InMenu") then
        top = nil
    end
    if top then
        for i = #shownPrompts - 1, 1, -1 do
            local p = shownPrompts[i]
            if p.KeyboardKeyCode ~= top.KeyboardKeyCode and not p:GetAttribute("InMenu") then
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
end

local function useCustom(object)
    if object:IsA("ProximityPrompt") then
        object.Style = Enum.ProximityPromptStyle.Custom
    end
end
for _, object in ipairs(workspace:GetDescendants()) do
    useCustom(object)
end
workspace.DescendantAdded:Connect(useCustom)

ProximityPromptService.PromptShown:Connect(function(shown)
    if shown.Style ~= Enum.ProximityPromptStyle.Custom then
        return
    end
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
    local index = table.find(shownPrompts, hidden)
    if index then
        table.remove(shownPrompts, index)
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
