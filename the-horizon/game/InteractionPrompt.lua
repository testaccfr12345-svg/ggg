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

local prompt = Instance.new("Frame")
prompt.Name = "Prompt"
prompt.AnchorPoint = Vector2.new(0.5, 1)
prompt.BackgroundTransparency = 1
prompt.Parent = root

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

local keycap = Instance.new("Frame")
keycap.Name = "Keycap"
keycap.AnchorPoint = Vector2.new(0.5, 0)
keycap.Position = UDim2.fromScale(0.5, 0)
keycap.BackgroundColor3 = KEY_BACKGROUND
keycap.BorderSizePixel = 0
keycap.Parent = prompt

local corner = Instance.new("UICorner")
corner.Parent = keycap

local keycapShadow = Instance.new("UIShadow")
keycapShadow.Name = "KeycapShadow"
keycapShadow.Color = KEY_BACKGROUND
keycapShadow.Offset = UDim2.fromOffset(0, 0)
keycapShadow.Spread = UDim2.fromOffset(0, 0)
keycapShadow.ShowBehindParent = false
keycapShadow.Transparency = 0.45
keycapShadow.Parent = keycap

local key = createLabel(keycap, "Key", IVORY)
key.Size = UDim2.fromScale(1, 1)
key.Text = "E"
key.Font = Enum.Font.PatrickHand

local tap = createLabel(keycap, "Tap", IVORY)
tap.Size = UDim2.fromScale(1, 1)
tap.Text = "TAP"
tap.Font = Enum.Font.PatrickHand
local tapShadow = addTextShadow(tap, "TapShadow")

local action = createLabel(prompt, "Action", IVORY)
action.Font = Enum.Font.PatrickHand
action.ZIndex = 2
action.Text = ""
local actionShadow = addTextShadow(action, "ActionShadow")

local isTouch = false
local fadeTween

local opacity = Instance.new("NumberValue")
opacity.Name = "PromptOpacity"
opacity.Value = 0
opacity.Parent = gui

local function applyOpacity()
    local settings = PROMPT_SETTINGS[isTouch and "Mobile" or "PC"]
    local alpha = opacity.Value
    key.TextTransparency = 1 - alpha
    tap.TextTransparency = 1 - alpha
    action.TextTransparency = 1 - alpha
    keycap.BackgroundTransparency = 1 - (1 - settings.BoxTransparency / 100) * alpha
    local shadowTransparency = 1 - settings.ShadowOpacity / 100 * alpha
    tapShadow.Transparency = shadowTransparency
    actionShadow.Transparency = shadowTransparency
    keycapShadow.Transparency = 1 - 0.55 * alpha
    haze.ImageTransparency = 1 - 0.18 * alpha
end

local function fadePrompt(visible)
    if fadeTween then
        fadeTween:Cancel()
        fadeTween = nil
    end

    local target = visible and 1 or 0
    local distance = math.abs(target - opacity.Value)
    if distance < 0.001 then
        opacity.Value = target
        prompt.Visible = visible
        return
    end

    local settings = PROMPT_SETTINGS[isTouch and "Mobile" or "PC"]
    local duration = (visible and settings.FadeInTime or settings.FadeOutTime) * distance
    local direction = visible and Enum.EasingDirection.Out or Enum.EasingDirection.In
    local tween = TweenService:Create(opacity, TweenInfo.new(duration, Enum.EasingStyle.Sine, direction), { Value = target })
    fadeTween = tween
    prompt.Visible = true

    tween.Completed:Once(function(playbackState)
        if fadeTween == tween and playbackState == Enum.PlaybackState.Completed then
            fadeTween = nil
            prompt.Visible = visible
        end
    end)
    tween:Play()
end

local function preferredMode()
    return UserInputService.PreferredInput == Enum.PreferredInput.Touch and "Mobile" or "PC"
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

    local hintWidth = math.round(boxWidth * scale)
    local hintHeight = math.round(settings.BoxHeight * scale)
    local actionHeight = math.round(actionLineHeight * scale)
    local actionTop = hintHeight + math.round(settings.Gap * scale)
    local promptHeight = actionTop + actionHeight

    keycap.Size = UDim2.fromOffset(hintWidth, hintHeight)
    keycap.Position = UDim2.new(0.5, 0, 0, math.round(settings.KeyY * scale))
    corner.CornerRadius = UDim.new(0, math.round(settings.CornerRadius * scale))
    keycapShadow.Enabled = settings.BoxEdgeBlur > 0 and settings.BoxTransparency < 100
    keycapShadow.BlurRadius = UDim.new(0, settings.BoxEdgeBlur)

    local hintTextSize = math.max(1, math.round(settings.HintTextSize * scale))
    key.TextSize = hintTextSize
    tap.TextSize = hintTextSize
    action.Position = UDim2.fromOffset(0, actionTop)
    action.Size = UDim2.new(1, 0, 0, actionHeight)
    action.TextSize = math.max(1, math.round(settings.ActionTextSize * scale))

    local shadowOffset = UDim2.fromOffset(0, settings.ShadowOffset)
    local shadowBlur = UDim.new(0, settings.ShadowBlur)
    tapShadow.Offset = shadowOffset
    tapShadow.BlurRadius = shadowBlur
    actionShadow.Offset = shadowOffset
    actionShadow.BlurRadius = shadowBlur

    local textBounds = TextService:GetTextSize(action.Text, action.TextSize, action.Font, Vector2.new(10000, 10000))
    local promptWidth = math.min(size.X - 24, math.max(hintWidth, math.ceil(textBounds.X) + 12))
    local xLimit = math.floor((size.X - promptWidth - 24) / 2)
    local x = math.clamp(math.round(settings.X * deviceScale), -xLimit, xLimit)
    local bottom = size.Y * 0.81 + settings.Y * deviceScale
    bottom = math.clamp(bottom, math.min(promptHeight, size.Y), size.Y)

    prompt.Size = UDim2.fromOffset(promptWidth, promptHeight)
    prompt.Position = UDim2.new(0.5, x, 0, math.round(bottom))
    applyOpacity()
end

local function updateInput()
    isTouch = preferredMode() == "Mobile"
    key.Visible = not isTouch
    tap.Visible = isTouch
    layout()
end

root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateInput)

opacity:GetPropertyChangedSignal("Value"):Connect(applyOpacity)
applyOpacity()
gui.Parent = playerGui
updateInput()
prompt.Visible = false

local ProximityPromptService = game:GetService("ProximityPromptService")
local KEY_NAMES = { LeftShift = "Shift", RightShift = "Shift", LeftControl = "Ctrl", RightControl = "Ctrl", LeftAlt = "Alt", RightAlt = "Alt", Return = "Enter" }
local shownPrompts = {}
local current = nil
local currentConnection = nil
local holdInput = nil

local function releaseHold()
    if holdInput and current then
        pcall(function()
            current:InputHoldEnd()
        end)
    end
    holdInput = nil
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
local function lookedPrompt()
    local camera = workspace.CurrentCamera
    if not camera or #shownPrompts == 0 then
        return nil
    end
    local ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { Players.LocalPlayer.Character }
    local hit = workspace:Raycast(ray.Origin, ray.Direction * LOOK_RANGE, params)
    local hitPart = hit and hit.Instance
    local best, bestDot = nil, LOOK_COS
    for i = #shownPrompts, 1, -1 do
        local p = shownPrompts[i]
        local pos, owner = promptPosition(p)
        if owner and hitPart then
            local model = owner:IsA("Model") and owner or owner.Parent
            if hitPart == owner or hitPart:IsDescendantOf(owner) then
                return p
            end
            if model and model:IsA("Model") and model ~= workspace and hitPart:IsDescendantOf(model) and model:GetExtentsSize().Magnitude < 30 then
                return p
            end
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
    return best
end
local function mute(p, on)
    if on then
        if p:GetAttribute("LookKey") == nil then
            p:SetAttribute("LookKey", p.KeyboardKeyCode.Name)
            p:SetAttribute("LookPad", p.GamepadKeyCode.Name)
            local ok = pcall(function()
                p.KeyboardKeyCode = Enum.KeyCode.World95
                p.GamepadKeyCode = Enum.KeyCode.World94
            end)
            if not ok then
                p.KeyboardKeyCode = Enum.KeyCode.F15
                p.GamepadKeyCode = Enum.KeyCode.F14
            end
        end
    elseif p:GetAttribute("LookKey") ~= nil then
        local k, g = p:GetAttribute("LookKey"), p:GetAttribute("LookPad")
        p:SetAttribute("LookKey", nil)
        p:SetAttribute("LookPad", nil)
        pcall(function()
            p.KeyboardKeyCode = Enum.KeyCode[k]
            p.GamepadKeyCode = Enum.KeyCode[g]
        end)
    end
end
local lookTarget = nil
local function showTop()
    local top = lookTarget
    if currentConnection then
        currentConnection:Disconnect()
        currentConnection = nil
    end
    if current ~= top then
        releaseHold()
    end
    current = top
    Players.LocalPlayer:SetAttribute("PromptAim", top ~= nil and not top:GetAttribute("InMenu"))
    if not top or top:GetAttribute("InMenu") then
        fadePrompt(false)
        refreshToolBlock()
        return
    end
    local function refresh()
        local keyCode = top.KeyboardKeyCode
        key.Text = KEY_NAMES[keyCode.Name] or keyCode.Name
        local text = top.ActionText ~= "" and top.ActionText or top.ObjectText
        action.Text = string.upper(text)
        layout()
    end
    refresh()
    currentConnection = top.Changed:Connect(refresh)
    fadePrompt(true)
    refreshToolBlock()
end

local function useCustom(object)
    if object:IsA("ProximityPrompt") then
        object.Style = Enum.ProximityPromptStyle.Custom
        object.ClickablePrompt = false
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
    mute(hidden, false)
    local index = table.find(shownPrompts, hidden)
    if index then
        table.remove(shownPrompts, index)
        if hidden == lookTarget then
            lookTarget = nil
        end
        showTop()
    end
end)

game:GetService("RunService").RenderStepped:Connect(function()
    local looked = lookedPrompt()
    if holdInput and lookTarget and table.find(shownPrompts, lookTarget) then
        looked = lookTarget
    end
    for _, p in ipairs(shownPrompts) do
        mute(p, p ~= looked)
    end
    if looked ~= lookTarget then
        lookTarget = looked
        showTop()
    end
end)

local tapArea = Instance.new("TextButton")
tapArea.Name = "TapArea"
tapArea.BackgroundTransparency = 1
tapArea.Text = ""
tapArea.AutoButtonColor = false
tapArea.Size = UDim2.fromScale(1, 1)
tapArea.ZIndex = 3
tapArea.Visible = not isTouch
tapArea.Parent = prompt
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
    tapArea.Visible = not isTouch
end)
tapArea.InputBegan:Connect(function(input)
    if not current or holdInput then
        return
    end
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        holdInput = input
        current:InputHoldBegin()
    end
end)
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
local TAP_ZONE = { Left = 0.5, Right = 1, Top = 0, Bottom = 1 }
local GuiService = game:GetService("GuiService")
local function inTapZone(pos)
    local camera = workspace.CurrentCamera
    if not camera then
        return false
    end
    local size = camera.ViewportSize
    local fx = pos.X / size.X
    local fy = (pos.Y + GuiService:GetGuiInset().Y) / size.Y
    return fx >= TAP_ZONE.Left and fx <= TAP_ZONE.Right and fy >= TAP_ZONE.Top and fy <= TAP_ZONE.Bottom
end
local zoneShade = nil
local function applyZone()
    local pos = UDim2.fromScale(TAP_ZONE.Left, TAP_ZONE.Top)
    local size = UDim2.fromScale(math.max(0, TAP_ZONE.Right - TAP_ZONE.Left), math.max(0, TAP_ZONE.Bottom - TAP_ZONE.Top))
    catcher.Position, catcher.Size = pos, size
    if zoneShade then
        zoneShade.Position, zoneShade.Size = pos, size
    end
end
applyZone()

local function isOwner()
    local player = Players.LocalPlayer
    if game:GetService("RunService"):IsStudio() then
        return true
    end
    if game.CreatorType == Enum.CreatorType.Group then
        local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
        return ok and rank >= 254
    end
    return player.UserId == game.CreatorId
end
task.spawn(function()
    if not isOwner() then
        return
    end
    local tunerGui = Instance.new("ScreenGui")
    tunerGui.Name = "TapZoneTuner"
    tunerGui.ResetOnSpawn = false
    tunerGui.IgnoreGuiInset = true
    tunerGui.ScreenInsets = Enum.ScreenInsets.None
    tunerGui.DisplayOrder = 60
    tunerGui.Parent = playerGui
    zoneShade = Instance.new("Frame")
    zoneShade.Name = "Zone"
    zoneShade.BackgroundColor3 = Color3.fromRGB(233, 185, 73)
    zoneShade.BackgroundTransparency = 0.8
    zoneShade.BorderSizePixel = 0
    zoneShade.Active = false
    zoneShade.Parent = tunerGui
    applyZone()
    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.AnchorPoint = Vector2.new(0, 0)
    panel.Position = UDim2.new(0, 170, 0, 70)
    panel.Size = UDim2.fromOffset(216, 196)
    panel.BackgroundColor3 = Color3.fromRGB(24, 19, 15)
    panel.BackgroundTransparency = 0.25
    panel.Active = true
    panel.Parent = tunerGui
    local pc = Instance.new("UICorner")
    pc.CornerRadius = UDim.new(0, 10)
    pc.Parent = panel
    local function label(parent, text, x, y, w, h, size)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Position = UDim2.fromOffset(x, y)
        l.Size = UDim2.fromOffset(w, h)
        l.Font = Enum.Font.GothamMedium
        l.TextSize = size or 14
        l.TextColor3 = Color3.fromRGB(237, 232, 220)
        l.Text = text
        l.Parent = parent
        return l
    end
    local function button(parent, text, x, y, w, h, onClick)
        local b = Instance.new("TextButton")
        b.Position = UDim2.fromOffset(x, y)
        b.Size = UDim2.fromOffset(w, h)
        b.BackgroundColor3 = Color3.fromRGB(60, 50, 40)
        b.AutoButtonColor = true
        b.Font = Enum.Font.GothamBold
        b.TextSize = 16
        b.TextColor3 = Color3.fromRGB(237, 232, 220)
        b.Text = text
        b.Parent = parent
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = b
        b.Activated:Connect(onClick)
        return b
    end
    label(panel, "Tap zone", 10, 4, 196, 22, 15).TextXAlignment = Enum.TextXAlignment.Left
    local copyBox = Instance.new("TextBox")
    local function codeText()
        return string.format("Left %.2f Right %.2f Top %.2f Bottom %.2f", TAP_ZONE.Left, TAP_ZONE.Right, TAP_ZONE.Top, TAP_ZONE.Bottom)
    end
    local values = {}
    for i, side in ipairs({ "Left", "Right", "Top", "Bottom" }) do
        local y = 4 + i * 28
        label(panel, side, 10, y, 60, 24).TextXAlignment = Enum.TextXAlignment.Left
        values[side] = label(panel, string.format("%.2f", TAP_ZONE[side]), 112, y, 44, 24)
        local function nudge(d)
            local v = math.clamp(math.floor((TAP_ZONE[side] + d) * 100 + 0.5) / 100, 0, 1)
            if side == "Left" then
                v = math.min(v, TAP_ZONE.Right - 0.05)
            elseif side == "Right" then
                v = math.max(v, TAP_ZONE.Left + 0.05)
            elseif side == "Top" then
                v = math.min(v, TAP_ZONE.Bottom - 0.05)
            else
                v = math.max(v, TAP_ZONE.Top + 0.05)
            end
            TAP_ZONE[side] = v
            values[side].Text = string.format("%.2f", v)
            copyBox.Text = codeText()
            applyZone()
        end
        button(panel, "-", 72, y, 38, 24, function()
            nudge(-0.02)
        end)
        button(panel, "+", 158, y, 48, 24, function()
            nudge(0.02)
        end)
    end
    copyBox.Position = UDim2.fromOffset(10, 148)
    copyBox.Size = UDim2.fromOffset(196, 40)
    copyBox.BackgroundColor3 = Color3.fromRGB(12, 10, 8)
    copyBox.Font = Enum.Font.Code
    copyBox.TextSize = 12
    copyBox.TextWrapped = true
    copyBox.TextColor3 = Color3.fromRGB(233, 185, 73)
    copyBox.ClearTextOnFocus = false
    copyBox.TextEditable = false
    copyBox.Text = codeText()
    copyBox.Parent = panel
    local cc = Instance.new("UICorner")
    cc.CornerRadius = UDim.new(0, 6)
    cc.Parent = copyBox
    local hide
    hide = button(tunerGui, "Zone", 392, 70, 50, 30, function()
        panel.Visible = not panel.Visible
        zoneShade.Visible = panel.Visible
        hide.Text = panel.Visible and "Hide" or "Zone"
    end)
    hide.Text = "Hide"
end)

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
    local usePrompt = current ~= nil and prompt.Visible and not holdInput
    local touch = { input = input, start = input.Position, time = os.clock(), prompt = usePrompt, began = false, tool = nil }
    worldTouch = touch
    if usePrompt then
        local target = current
        if target.HoldDuration > 0 then
            task.delay(0.2, function()
                if worldTouch == touch and current == target and not holdInput and (input.Position - touch.start).Magnitude <= 14 then
                    touch.began = true
                    holdInput = input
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
        if not touch.began and still and current and current.HoldDuration <= 0 and os.clock() - touch.time < 0.4 then
            local target = current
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
