local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SHOW_TEST_BUTTONS = true
local SHOW_TUNER = true

local CONFIG = {
	Cream = Color3.fromRGB(237, 232, 220),
	Yellow = Color3.fromRGB(233, 185, 73),
	Firefly = Color3.fromRGB(244, 227, 161),
	Background = "rbxassetid://109346762822915",
	Tile = "rbxassetid://85501549769861",
	TrackImage = "rbxassetid://93313238748286",
	FillImage = "rbxassetid://102139079276031",
	Haze = "rbxassetid://124518107594960",
	Version = "v0.1.3",
	Duration = 8,
	DisplayOrder = 1000,
	DesignW = 896,
	DesignH = 414,
}

local PATRICK = Font.fromEnum(Enum.Font.PatrickHand)
local OSWALD = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local INTER = Font.new("rbxassetid://12187365364", Enum.FontWeight.Bold)
local LINE = { [PATRICK] = 1.354, [OSWALD] = 1.482, [INTER] = 1.21 }

local running = false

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

local function tween(object, time, props, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.InOut), props)
	t:Play()
	return t
end

local widthCache = {}
local function charWidth(font, size, ch)
	local key = tostring(font.Family) .. tostring(font.Weight) .. size .. ch
	if widthCache[key] then
		return widthCache[key]
	end
	local params = Instance.new("GetTextBoundsParams")
	params.Font = font
	params.Size = size
	params.Width = 10000
	local w
	if ch == " " then
		params.Text = "a a"
		local a = TextService:GetTextBoundsAsync(params).X
		params.Text = "aa"
		w = a - TextService:GetTextBoundsAsync(params).X
	else
		params.Text = ch
		w = TextService:GetTextBoundsAsync(params).X
	end
	widthCache[key] = w
	return w
end

local function runTuner(gui, targets, ctl)
	local UserInputService = game:GetService("UserInputService")
	local function escapeRich(str)
		return (str:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
	end

	local function renderSpacing(label)
		local px = label:GetAttribute("LetterSpacing") or 0
		local raw = label:GetAttribute("RawText") or ""
		local out
		if px <= 0 then
			out = escapeRich(raw)
		else
			local gap = '<font size="' .. math.max(1, math.floor(px * 5 + 0.5)) .. '"> </font>'
			local chars = {}
			for _, code in utf8.codes(raw) do
				table.insert(chars, escapeRich(utf8.char(code)))
			end
			out = table.concat(chars, gap)
		end
		label:SetAttribute("RenderedText", out)
		label.Text = out
	end

	local function letterSpacing(label, px)
		if label:GetAttribute("Px") then
			label:SetAttribute("LetterSpacing", math.max(0, px))
			return
		end
		if label:GetAttribute("RawText") == nil then
			label:SetAttribute("RawText", label.Text)
			label.RichText = true
			label:GetPropertyChangedSignal("Text"):Connect(function()
				if label.Text ~= label:GetAttribute("RenderedText") then
					label:SetAttribute("RawText", label.Text)
					renderSpacing(label)
				end
			end)
		end
		label:SetAttribute("LetterSpacing", math.max(0, px))
		renderSpacing(label)
	end

	local function isTarget(o)
		return o == targets[1] or o == targets[2]
	end
	local oldTuner = playerGui:FindFirstChild("HorizonLoadingTuner")
	if oldTuner then
		oldTuner:Destroy()
	end

	local T_ACCENT = Color3.fromRGB(233, 185, 73)
	local T_TEXT = Color3.fromRGB(237, 232, 220)
	local T_BG = Color3.fromRGB(16, 21, 19)
	local T_FONT = Enum.Font.GothamMedium
	local T_STEPS = { 1, 0.1, 2, 5, 10 }
	local W = 236

	local tunerGui = Instance.new("ScreenGui")
	tunerGui.Name = "HorizonLoadingTuner"
	tunerGui.ResetOnSpawn = false
	tunerGui.IgnoreGuiInset = true
	tunerGui.DisplayOrder = 2000
	tunerGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	tunerGui.Parent = playerGui

	local function make(className, props, parent)
		local o = Instance.new(className)
		for k, v in pairs(props) do
			o[k] = v
		end
		o.Parent = parent
		return o
	end
	local function round(parent, r)
		make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
	end

	local catcher = make("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 1,
	}, tunerGui)
	local highlight = make("Frame", { BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, tunerGui)
	make("UIStroke", { Color = T_ACCENT, Thickness = 2 }, highlight)

	local panel = make("Frame", {
		Position = UDim2.fromOffset(140, 60),
		Size = UDim2.fromOffset(W, 316),
		BackgroundColor3 = T_BG,
		BackgroundTransparency = 0.05,
		ZIndex = 10,
	}, tunerGui)
	round(panel, 8)
	make("UIStroke", { Color = T_ACCENT, Thickness = 1, Transparency = 0.4 }, panel)

	local function label(parent, text, x, y, w, h, size)
		return make("TextLabel", {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			BackgroundTransparency = 1,
			Font = T_FONT,
			Text = text,
			TextSize = size or 12,
			TextColor3 = T_TEXT,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 11,
		}, parent)
	end
	local function button(parent, text, x, y, w, h)
		local b = make("TextButton", {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.88,
			AutoButtonColor = true,
			Font = T_FONT,
			Text = text,
			TextSize = 12,
			TextColor3 = T_TEXT,
			ZIndex = 11,
		}, parent)
		round(b, 5)
		return b
	end

	local titleBar = make("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, ZIndex = 11 }, panel)
	label(titleBar, "UI Tuner  (drag here)", 8, 0, 140, 24, 12).TextColor3 = T_ACCENT
	local minButton = button(titleBar, "–", W - 28, 3, 22, 18)
	local stopButton = button(titleBar, "Stop", W - 80, 3, 48, 18)
	local function syncStop()
		stopButton.Text = ctl.paused() and "Play" or "Stop"
	end
	local function pauseNow()
		if not ctl.paused() then
			ctl.toggle()
		end
		syncStop()
	end
	stopButton.Activated:Connect(function()
		ctl.toggle()
		syncStop()
	end)

	local body = make("Frame", {
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 1, -24),
		BackgroundTransparency = 1,
		ZIndex = 11,
	}, panel)

	local pickButton = button(body, "Pick", 8, 0, 52, 24)
	local dragButton = button(body, "Drag", 64, 0, 52, 24)
	local upButton = button(body, "Bigger part", 120, 0, 74, 24)
	local stepButton = button(body, "x1", 198, 0, 30, 24)

	local nameLabel = label(body, "Tap Pick, then tap something", 8, 28, W - 16, 16, 12)
	nameLabel.TextColor3 = T_ACCENT
	local changeLabel = label(body, "", 8, 44, W - 16, 30, 11)
	changeLabel.TextWrapped = true
	changeLabel.TextTruncate = Enum.TextTruncate.None
	changeLabel.TextYAlignment = Enum.TextYAlignment.Top

	local selected = nil
	local originals = {}
	local stepIndex = 1
	local mode = "none"

	local function step()
		return T_STEPS[stepIndex]
	end
	local function realText(o)
		return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
	end
	local function isText(o)
		return realText(o) or o:GetAttribute("Px") ~= nil
	end
	local function tsz(o)
		return o:GetAttribute("Px") or o.TextSize
	end
	local function setTsz(o, v)
		if o:GetAttribute("Px") then
			o:SetAttribute("Px", v)
		else
			o.TextSize = v
		end
	end

	local NAMED = {
		Title = "Title",
		Tagline = "Tagline",
		Bar = "Loading bar",
		Label = "Loading text",
		Beta = "Beta tag",
		Square = "Yellow square",
		BetaText = "Beta text",
		Version = "Version text",
		Credit = "Credit",
		Tile = "Quartz tile",
		MadeBy = "MADE BY",
		Quartz = "QUARTZ",
		Interactive = "INTERACTIVE",
		Fireflies = "Fireflies",
	}

	local friendly
	friendly = function(o)
		if not o or isTarget(o) then
			return "Screen"
		end
		if NAMED[o.Name] then
			return NAMED[o.Name]
		end
		if realText(o) and o.Text ~= "" then
			local t = o.Text
			if #t > 22 then
				t = t:sub(1, 20) .. "…"
			end
			return '"' .. t .. '" text'
		end
		return "Part of " .. friendly(o.Parent)
	end

	local function remember(o)
		if originals[o] then
			return
		end
		local entry = { Position = o.Position, Size = o.Size, compX = 0, compY = 0, Spacing = o:GetAttribute("LetterSpacing") or 0 }
		if isText(o) then
			entry.TextSize = tsz(o)
		end
		originals[o] = entry
	end

	local function changes(o)
		local orig = originals[o]
		if not orig then
			return {}
		end
		local list = {}
		local dx = math.floor((o.Position.X.Offset - orig.Position.X.Offset - orig.compX) * 10 + 0.5) / 10
		local dy = math.floor((o.Position.Y.Offset - orig.Position.Y.Offset - orig.compY) * 10 + 0.5) / 10
		if dx ~= 0 then
			table.insert(list, "moved " .. math.abs(dx) .. (dx < 0 and " left" or " right"))
		end
		if dy ~= 0 then
			table.insert(list, "moved " .. math.abs(dy) .. (dy < 0 and " up" or " down"))
		end
		local dw = math.floor((o.Size.X.Offset - orig.Size.X.Offset) * 10 + 0.5) / 10
		local dh = math.floor((o.Size.Y.Offset - orig.Size.Y.Offset) * 10 + 0.5) / 10
		if dw ~= 0 then
			table.insert(list, (dw < 0 and "narrower " or "wider ") .. math.abs(dw))
		end
		if dh ~= 0 then
			table.insert(list, (dh < 0 and "shorter " or "taller ") .. math.abs(dh))
		end
		local ds = math.floor(((o:GetAttribute("LetterSpacing") or 0) - orig.Spacing) * 10 + 0.5) / 10
		if ds ~= 0 then
			table.insert(list, "letters " .. (ds < 0 and "closer " or "wider ") .. math.abs(ds))
		end
		if orig.TextSize and tsz(o) ~= orig.TextSize then
			local dt = math.floor((tsz(o) - orig.TextSize) * 10 + 0.5) / 10
			table.insert(list, "text " .. (dt < 0 and "smaller " or "bigger ") .. math.abs(dt))
		end
		return list
	end

	local function refreshInfo()
		if not selected or not selected.Parent then
			selected = nil
			nameLabel.Text = "Tap Pick, then tap something"
			changeLabel.Text = ""
			return
		end
		nameLabel.Text = friendly(selected)
		local list = changes(selected)
		changeLabel.Text = #list > 0 and table.concat(list, ", ") or "No changes yet"
	end

	local function selectObject(o)
		selected = o
		refreshInfo()
	end

	local function setMode(m)
		mode = mode == m and "none" or m
		catcher.Visible = mode ~= "none"
		pickButton.TextColor3 = mode == "pick" and T_ACCENT or T_TEXT
		dragButton.TextColor3 = mode == "drag" and T_ACCENT or T_TEXT
		pickButton.BackgroundTransparency = mode == "pick" and 0.6 or 0.88
		dragButton.BackgroundTransparency = mode == "drag" and 0.6 or 0.88
	end

	local function effectiveScale(o)
		local sc = 1
		local cur = o.Parent
		while cur and not cur:IsA("ScreenGui") do
			local u = cur:FindFirstChildOfClass("UIScale")
			if u then
				sc *= u.Scale
			end
			cur = cur.Parent
		end
		return sc
	end

	local function apply(kind, a, b)
		local o = selected
		if not o then
			return
		end
		pauseNow()
		remember(o)
		local n = step()
		if o:GetAttribute("Px") and kind == "size" and not (b == 0 and a ~= 0) then
			kind = "text"
			a = a ~= 0 and a or b
		end
		if kind == "move" then
			local p = o.Position
			o.Position = UDim2.new(p.X.Scale, p.X.Offset + a * n, p.Y.Scale, p.Y.Offset + b * n)
		elseif kind == "size" and isText(o) and b == 0 and a ~= 0 then
			letterSpacing(o, math.floor(((o:GetAttribute("LetterSpacing") or 0) + a * (o:GetAttribute("Px") and n or math.max(n, 1))) * 10 + 0.5) / 10)
		elseif kind == "size" then
			local sz = o.Size
			local dw, dh = a * n, b * n
			o.Size = UDim2.new(sz.X.Scale, sz.X.Offset + dw, sz.Y.Scale, sz.Y.Offset + dh)
			local shiftX = -dw * (0.5 - o.AnchorPoint.X)
			local shiftY = -dh * (0.5 - o.AnchorPoint.Y)
			if shiftX ~= 0 or shiftY ~= 0 then
				local p = o.Position
				o.Position = UDim2.new(p.X.Scale, p.X.Offset + shiftX, p.Y.Scale, p.Y.Offset + shiftY)
				local orig = originals[o]
				orig.compX += shiftX
				orig.compY += shiftY
			end
		elseif kind == "text" and isText(o) then
			setTsz(o, math.clamp(math.floor((tsz(o) + a * n) * 10 + 0.5) / 10, 1, 200))
		end
		refreshInfo()
	end

	local function holdButton(b, fn)
		local holding = false
		b.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			holding = true
			fn()
			local function again()
				if holding then
					fn()
					task.delay(0.05, again)
				end
			end
			task.delay(0.3, again)
		end)
		b.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				holding = false
			end
		end)
		b.MouseLeave:Connect(function()
			holding = false
		end)
	end

	local sections = {
		{ "Move", { { "Left", "move", -1, 0 }, { "Right", "move", 1, 0 }, { "Up", "move", 0, -1 }, { "Down", "move", 0, 1 } } },
		{ "Size", { { "Smaller", "size", -1, -1 }, { "Bigger", "size", 1, 1 } } },
		{ "Text", { { "Smaller", "text", -1, 0 }, { "Bigger", "text", 1, 0 } } },
		{ "Width", { { "Narrower", "size", -1, 0 }, { "Wider", "size", 1, 0 } } },
		{ "Height", { { "Shorter", "size", 0, -1 }, { "Taller", "size", 0, 1 } } },
	}
	local y = 78
	for _, section in ipairs(sections) do
		label(body, section[1], 8, y, 50, 24, 12).TextTransparency = 0.25
		local count = #section[2]
		local x0, total = 58, W - 58 - 8
		local bw = (total - (count - 1) * 4) / count
		for i, spec in ipairs(section[2]) do
			local b = button(body, spec[1], x0 + (i - 1) * (bw + 4), y, bw, 24)
			holdButton(b, function()
				apply(spec[2], spec[3], spec[4])
			end)
		end
		y += 30
	end

	local resetButton = button(body, "Undo this", 8, y + 2, 70, 22)
	local resetAllButton = button(body, "Undo all", 82, y + 2, 64, 22)
	local copyButton = button(body, "Copy all", 150, y + 2, W - 158, 22)
	copyButton.BackgroundColor3 = T_ACCENT
	copyButton.BackgroundTransparency = 0
	copyButton.TextColor3 = Color3.fromRGB(27, 26, 20)
	panel.Size = UDim2.fromOffset(W, 24 + y + 30)
	local fullHeight = 24 + y + 30

	local exportFrame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.96, 0, 0.92, 0),
		BackgroundColor3 = T_BG,
		BackgroundTransparency = 0,
		Visible = false,
		ZIndex = 20,
	}, tunerGui)
	round(exportFrame, 8)
	make("UIStroke", { Color = T_ACCENT, Thickness = 1 }, exportFrame)
	label(exportFrame, "Screenshot this (scroll for more) and send it", 10, 4, 400, 22, 13).ZIndex = 21
	local closeExport = button(exportFrame, "Close", 0, 4, 60, 22)
	closeExport.AnchorPoint = Vector2.new(1, 0)
	closeExport.Position = UDim2.new(1, -8, 0, 4)
	closeExport.ZIndex = 21
	local exportScroll = make("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 30),
		Size = UDim2.new(1, -16, 1, -84),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ZIndex = 21,
	}, exportFrame)
	local copyHint = label(exportFrame, "Tap the box below, hold, Select All, Copy, then send it:", 10, 0, 600, 18, 12)
	copyHint.AnchorPoint = Vector2.new(0, 1)
	copyHint.Position = UDim2.new(0, 10, 1, -46)
	copyHint.TextColor3 = T_ACCENT
	copyHint.ZIndex = 21
	local copyBox = make("TextBox", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -8),
		Size = UDim2.new(1, -16, 0, 34),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.9,
		ClearTextOnFocus = false,
		TextEditable = true,
		MultiLine = false,
		TextWrapped = false,
		ClipsDescendants = true,
		Font = Enum.Font.Code,
		TextSize = 13,
		TextColor3 = T_TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		ZIndex = 21,
	}, exportFrame)
	round(copyBox, 6)
	local copyCode = ""
	local copyParts = {}
	local copyIndex = 1
	local partButton = button(exportFrame, "Next part", 0, 0, 90, 22)
	partButton.AnchorPoint = Vector2.new(1, 1)
	partButton.Position = UDim2.new(1, -8, 1, -46)
	partButton.ZIndex = 21
	partButton.Visible = false
	local function showPart()
		copyCode = copyParts[copyIndex] or ""
		copyBox.Text = copyCode
		if #copyParts > 1 then
			copyHint.Text = "Part " .. copyIndex .. " of " .. #copyParts .. ": tap box, hold, Select All, Copy, send. Then Next part."
		else
			copyHint.Text = "Tap the box below, hold, Select All, Copy, then send it:"
		end
		partButton.Visible = #copyParts > 1
	end
	partButton.Activated:Connect(function()
		copyBox:ReleaseFocus()
		copyIndex = copyIndex % math.max(#copyParts, 1) + 1
		showPart()
	end)
	copyBox.Focused:Connect(function()
		if copyBox.Text ~= copyCode then
			copyBox:ReleaseFocus()
			copyBox.Text = copyCode
			return
		end
		task.defer(function()
			copyBox.SelectionStart = 1
			copyBox.CursorPosition = #copyCode + 1
		end)
	end)
	copyBox.FocusLost:Connect(function()
		copyBox.Text = copyCode
	end)
	copyBox:GetPropertyChangedSignal("Text"):Connect(function()
		if copyBox.Text ~= copyCode and not copyBox:IsFocused() then
			copyBox.Text = copyCode
		end
	end)
	local exportBox = make("TextLabel", {
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextWrapped = true,
		Font = Enum.Font.Code,
		TextSize = 14,
		TextColor3 = T_TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
		ZIndex = 21,
	}, exportScroll)

	local function pathOf(o)
		local parts = {}
		local cur = o
		while cur and not isTarget(cur) do
			local name = cur.Name
			local parent = cur.Parent
			if parent then
				local same, index = 0, 0
				for _, c in ipairs(parent:GetChildren()) do
					if c.Name == name then
						same += 1
						if c == cur then
							index = same
						end
					end
				end
				if same > 1 then
					name = name .. "#" .. index
				end
			end
			table.insert(parts, 1, name)
			cur = parent
		end
		if cur then
			table.insert(parts, 1, cur.Name)
		end
		return table.concat(parts, "/")
	end
	local function udim2(u)
		return string.format("%g,%g,%g,%g", u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset)
	end

	local function buildCode()
		local parts = {}
		for o, orig in pairs(originals) do
			if o.Parent and #changes(o) > 0 then
				local entry = pathOf(o) .. "=P" .. udim2(o.Position) .. "/S" .. udim2(o.Size)
				if orig.TextSize then
					entry ..= "/T" .. tsz(o)
				end
				if (o:GetAttribute("LetterSpacing") or 0) ~= 0 then
					entry ..= "/L" .. o:GetAttribute("LetterSpacing")
				end
				table.insert(parts, entry)
			end
		end
		table.sort(parts)
		return "HZT " .. table.concat(parts, " ; ") .. " ; COUNT=" .. #parts
	end

	local function buildExport()
		local lines = {}
		for o, orig in pairs(originals) do
			if o.Parent then
				local list = changes(o)
				if #list > 0 then
					local exact = "P " .. udim2(o.Position) .. "  S " .. udim2(o.Size)
					if orig.TextSize then
						exact ..= "  T " .. tsz(o)
					end
					table.insert(lines, "• " .. friendly(o) .. ": " .. table.concat(list, ", ") .. "\n   " .. pathOf(o) .. "  " .. exact)
				end
			end
		end
		table.sort(lines)
		if #lines == 0 then
			return "No changes yet"
		end
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.zero
		table.insert(lines, 1, string.format("HorizonUITuner export, screen %dx%d", vp.X, vp.Y))
		return table.concat(lines, "\n")
	end

	local function pickable(o)
		if not o:IsA("GuiObject") or not o.Visible or o:GetAttribute("Char") then
			return false
		end
		if o.Name == "Fireflies" or o:FindFirstAncestor("Fireflies") then
			return false
		end
		local screen = gui.AbsoluteSize
		return o.AbsoluteSize.X < screen.X * 0.8 or o.AbsoluteSize.Y < screen.Y * 0.8
	end

	local function pickAt(pos)
		local best, bestScore = nil, math.huge
		for _, root in ipairs(targets) do
			for _, o in ipairs(root:GetDescendants()) do
				if pickable(o) then
					local p, sz = o.AbsolutePosition, o.AbsoluteSize
					local dx = math.max(p.X - pos.X, 0, pos.X - (p.X + sz.X))
					local dy = math.max(p.Y - pos.Y, 0, pos.Y - (p.Y + sz.Y))
					local dist = math.sqrt(dx * dx + dy * dy)
					if dist <= 28 then
						local score = dist * 1000 + sz.X * sz.Y / 1000
						if score < bestScore then
							best, bestScore = o, score
						end
					end
				end
			end
		end
		return best
	end

	local dragging = nil
	catcher.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if mode == "pick" then
			local o = pickAt(input.Position)
			if o then
				selectObject(o)
			end
		elseif mode == "drag" and selected then
			remember(selected)
			dragging = { start = input.Position, pos = selected.Position, scale = effectiveScale(selected) }
		end
	end)

	local panelDrag = nil
	titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			panelDrag = { start = input.Position, pos = panel.Position }
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if panelDrag then
			local d = input.Position - panelDrag.start
			panel.Position = UDim2.fromOffset(panelDrag.pos.X.Offset + d.X, panelDrag.pos.Y.Offset + d.Y)
		elseif dragging and selected then
			local d = (input.Position - dragging.start) / math.max(dragging.scale, 0.01)
			local p = dragging.pos
			selected.Position = UDim2.new(p.X.Scale, p.X.Offset + math.floor(d.X + 0.5), p.Y.Scale, p.Y.Offset + math.floor(d.Y + 0.5))
			refreshInfo()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = nil
			panelDrag = nil
		end
	end)

	pickButton.Activated:Connect(function()
		pauseNow()
		setMode("pick")
	end)
	dragButton.Activated:Connect(function()
		pauseNow()
		setMode("drag")
	end)
	upButton.Activated:Connect(function()
		if selected and selected.Parent and not isTarget(selected.Parent) then
			selectObject(selected.Parent)
		end
	end)
	stepButton.Activated:Connect(function()
		stepIndex = stepIndex % #T_STEPS + 1
		stepButton.Text = "x" .. step()
	end)

	local function restore(o)
		local orig = originals[o]
		if not orig then
			return
		end
		o.Position = orig.Position
		o.Size = orig.Size
		if orig.TextSize then
			setTsz(o, orig.TextSize)
		end
		if (o:GetAttribute("LetterSpacing") or 0) ~= orig.Spacing then
			letterSpacing(o, orig.Spacing)
		end
		originals[o] = nil
	end
	resetButton.Activated:Connect(function()
		if selected then
			restore(selected)
			refreshInfo()
		end
	end)
	resetAllButton.Activated:Connect(function()
		for o in pairs(originals) do
			if o.Parent then
				restore(o)
			end
		end
		table.clear(originals)
		refreshInfo()
	end)
	local exportNumber = 0
	copyButton.Activated:Connect(function()
		copyBox:ReleaseFocus()
		exportNumber += 1
		exportBox.Text = "Export #" .. exportNumber .. "\n" .. buildExport()
		local all = buildCode()
		table.clear(copyParts)
		local current = ""
		for entry in (all:gsub("^HZT ", "") .. " ; "):gmatch("(.-) ; ") do
			if entry ~= "" then
				if #current + #entry > 500 and current ~= "" then
					table.insert(copyParts, "HZT#" .. exportNumber .. " " .. current)
					current = ""
				end
				current = current == "" and entry or (current .. " ; " .. entry)
			end
		end
		table.insert(copyParts, "HZT#" .. exportNumber .. " " .. current)
		copyIndex = 1
		showPart()
		exportFrame.Visible = true
	end)
	closeExport.Activated:Connect(function()
		copyBox:ReleaseFocus()
		exportFrame.Visible = false
	end)

	local minimized = false
	minButton.Activated:Connect(function()
		minimized = not minimized
		body.Visible = not minimized
		panel.Size = UDim2.fromOffset(W, minimized and 24 or fullHeight)
		minButton.Text = minimized and "+" or "–"
	end)

	RunService.RenderStepped:Connect(function()
		local shown = selected ~= nil and selected.Parent ~= nil and selected:IsA("GuiObject")
		local current = selected
		while shown and current and current ~= game do
			if (current:IsA("GuiObject") and not current.Visible) or (current:IsA("ScreenGui") and not current.Enabled) then
				shown = false
			end
			current = current.Parent
		end
		if shown then
			highlight.Visible = true
			local origin = tunerGui.AbsolutePosition
			highlight.Position = UDim2.fromOffset(selected.AbsolutePosition.X - origin.X, selected.AbsolutePosition.Y - origin.Y)
			highlight.Size = UDim2.fromOffset(selected.AbsoluteSize.X, selected.AbsoluteSize.Y)
		else
			highlight.Visible = false
		end
	end)

	gui.Destroying:Connect(function()
		tunerGui:Destroy()
	end)
end

local function run()
	if running then
		return
	end
	running = true

	local fades = { ui = {}, flies = {}, label = {}, title = {} }
	local alive = true

	local function reg(group, object, prop)
		table.insert(fades[group], { object, prop })
	end

	local function fadeGroup(group, time)
		for _, item in ipairs(fades[group]) do
			if item[1].Parent then
				tween(item[1], time, { [item[2]] = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			end
		end
	end

	local back = new("ScreenGui", {
		Name = "HorizonLoading",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = CONFIG.DisplayOrder,
	}, playerGui)
	local front = new("ScreenGui", {
		Name = "HorizonLoadingCorners",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ClipToDeviceSafeArea = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = CONFIG.DisplayOrder + 1,
	}, playerGui)
	local top = new("ScreenGui", {
		Name = "HorizonLoadingFade",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = CONFIG.DisplayOrder + 2,
	}, playerGui)
	local black = new("Frame", {
		Name = "Black",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
	}, top)

	local bg = new("Frame", {
		Name = "Background",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = true,
	}, back)
	local forest = new("ImageLabel", {
		Name = "Forest",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.04, 1.04),
		BackgroundTransparency = 1,
		Image = CONFIG.Background,
		ScaleType = Enum.ScaleType.Crop,
	}, bg)
	local zoom = TweenService:Create(forest, TweenInfo.new(22, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Size = UDim2.fromScale(1.04 * 1.08, 1.04 * 1.08),
		Position = UDim2.fromScale(0.5 - 0.0104 * 1.08, 0.5 - 0.0052 * 1.08),
	})
	zoom:Play()
	new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.66, BorderSizePixel = 0 }, bg)
	for _, rotation in ipairs({ 0, 90 }) do
		local vig = new("Frame", { Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BorderSizePixel = 0 }, bg)
		new("UIGradient", {
			Rotation = rotation,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.55),
				NumberSequenceKeypoint.new(0.28, 1),
				NumberSequenceKeypoint.new(0.72, 1),
				NumberSequenceKeypoint.new(1, 0.55),
			}),
		}, vig)
	end

	local stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1 }, back)
	local stageFit = new("UIScale", { Name = "Fit" }, stage)
	local corners = new("Frame", { Name = "Corners", BackgroundTransparency = 1 }, front)
	local cornersFit = new("UIScale", { Name = "Fit" }, corners)

	local function fit()
		local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(896, 414)
		if back.AbsoluteSize.X > 0 then
			vp = back.AbsoluteSize
		end
		local s = math.max(math.min(vp.X / CONFIG.DesignW, vp.Y / CONFIG.DesignH), 0.2)
		stageFit.Scale = s
		stage.Size = UDim2.fromOffset(vp.X / s, vp.Y / s)
		cornersFit.Scale = s
		local safe = front.AbsoluteSize.X > 0 and front.AbsoluteSize or vp
		corners.Size = UDim2.fromOffset(safe.X / s, safe.Y / s)
	end
	fit()
	back:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	front:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	local function shadow(label, drop, blur, alpha, group)
		local sh = new("UIShadow", {
			Mode = Enum.ApplyShadowMode.Text,
			Color = Color3.new(0, 0, 0),
			Offset = UDim2.fromOffset(0, drop),
			BlurRadius = UDim.new(0, blur),
			Transparency = 1 - alpha,
		}, label)
		reg(group, sh, "Transparency")
	end

	local function tracked(parent, parts, font, px, spacing, shade, group)
		local size = px * LINE[font]
		local x = 0
		for _, part in ipairs(parts) do
			for ch in string.gmatch(part[1], "[%z\1-\127\194-\244][\128-\191]*") do
				local w = charWidth(font, size, ch)
				if ch ~= " " then
					local label = new("TextLabel", {
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, x, 0.5, 0),
						Size = UDim2.fromOffset(w + 2, size),
						FontFace = font,
						TextSize = size,
						Text = ch,
						TextColor3 = part[2],
						TextTransparency = part[3] or 0,
						TextXAlignment = Enum.TextXAlignment.Left,
					}, parent)
					label:SetAttribute("Char", true)
					reg(group, label, "TextTransparency")
					if shade then
						shadow(label, shade[1], shade[2], shade[3], group)
					end
				end
				x += w + spacing
			end
		end
		return x
	end

	local lines = {}
	local function render(holder)
		local data = lines[holder]
		for _, child in ipairs(holder:GetChildren()) do
			if child:GetAttribute("Char") then
				child:Destroy()
			end
		end
		local px = holder:GetAttribute("Px")
		local w = tracked(holder, data.parts, data.font, px, holder:GetAttribute("LetterSpacing") or 0, data.shade, data.group)
		holder.Size = UDim2.fromOffset(w, px * LINE[data.font])
		return w
	end
	local function line(parent, name, anchorX, pos, parts, font, px, spacing, shade, group)
		local holder = new("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(anchorX, 0.5), Position = pos }, parent)
		holder:SetAttribute("Px", px)
		holder:SetAttribute("LetterSpacing", spacing)
		lines[holder] = { parts = parts, font = font, shade = shade, group = group }
		local w = render(holder)
		holder.AttributeChanged:Connect(function(attr)
			if attr == "Px" or attr == "LetterSpacing" then
				render(holder)
			end
		end)
		return holder, w
	end
	local function setParts(holder, parts)
		lines[holder].parts = parts
		render(holder)
	end

	local flies = new("Frame", { Name = "Fireflies", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, stage)
	for i = 1, 18 do
		local r = 2 + math.random() * 2.2
		local o = 0.45 + math.random() * 0.45
		local d = 7 + math.random() * 7
		local dx = math.random() * 60 - 30
		local dy = -20 - math.random() * 40
		local box = new("Frame", {
			Name = "Fly" .. i,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 30 + math.random() * 830 + r / 2 - 448, 0.5, 150 + math.random() * 230 + r / 2 - 207),
			Size = UDim2.fromOffset(100, 100),
		}, flies)
		local dot = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(r / 100, r / 100),
			BackgroundColor3 = CONFIG.Firefly,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, box)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, dot)
		local glow = new("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale((r + 24) / 100, (r + 24) / 100),
			BackgroundTransparency = 1,
			Image = CONFIG.Haze,
			ImageColor3 = CONFIG.Firefly,
			ImageTransparency = 1,
			ZIndex = 0,
		}, box)
		reg("flies", dot, "BackgroundTransparency")
		reg("flies", glow, "ImageTransparency")
		local function cycle()
			if not alive or not dot.Parent then
				return
			end
			dot.Position = UDim2.fromScale(0.5, 0.5)
			glow.Position = dot.Position
			dot.BackgroundTransparency = 1
			glow.ImageTransparency = 1
			local mid = UDim2.fromScale(0.5 + dx / 100, 0.5 + dy / 100)
			local last = UDim2.fromScale(0.5 + dx * 1.6 / 100, 0.5 + dy * 0.4 / 100)
			tween(dot, d * 0.2, { BackgroundTransparency = 1 - o })
			tween(glow, d * 0.2, { ImageTransparency = 1 - 0.4 * o })
			tween(dot, d * 0.5, { Position = mid })
			tween(glow, d * 0.5, { Position = mid })
			task.delay(d * 0.5, function()
				if alive and dot.Parent then
					tween(dot, d * 0.5, { Position = last })
					tween(glow, d * 0.5, { Position = last })
				end
			end)
			task.delay(d * 0.8, function()
				if alive and dot.Parent then
					tween(dot, d * 0.2, { BackgroundTransparency = 1 })
					tween(glow, d * 0.2, { ImageTransparency = 1 })
				end
			end)
			task.delay(d, cycle)
		end
		task.delay(math.random() * d, cycle)
	end

	local titleShade = { 3, 14, 0.75 }
	line(stage, "Title", 0.5, UDim2.new(0.5, 0, 0.5, 154.4 - 207), { { "The Horizon", CONFIG.Cream } }, PATRICK, 84, 1.2, titleShade, "title")
	line(stage, "Tagline", 0.5, UDim2.new(0.5, 0, 0.5, 217 - 207), { { "Many islands. ", CONFIG.Cream, 0.1 }, { "One horizon.", CONFIG.Yellow } }, PATRICK, 21.6, 1.2, titleShade, "title")

	local barBottom = 18 + 12 * 1.354 + 10
	local bar = new("Frame", {
		Name = "Bar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -barBottom),
		Size = UDim2.fromOffset(280, 7),
	}, stage)
	local BOX_Y, BOX_H = -0.9375 / 7, 8.875 / 7
	local track = new("ImageLabel", {
		Name = "Track",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(-2 / 280, BOX_Y),
		Size = UDim2.fromScale(284 / 280, BOX_H),
		Image = CONFIG.TrackImage,
		ImageColor3 = CONFIG.Cream,
		ImageTransparency = 0.65,
	}, bar)
	reg("ui", track, "ImageTransparency")
	local clip = new("Frame", {
		Name = "FillClip",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromScale(0, BOX_Y),
		Size = UDim2.fromScale(0, BOX_H),
		Visible = false,
		ZIndex = 2,
	}, bar)
	local fill = new("ImageLabel", {
		Name = "Fill",
		BackgroundTransparency = 1,
		Image = CONFIG.FillImage,
		ImageColor3 = CONFIG.Yellow,
		ZIndex = 2,
	}, clip)
	reg("ui", fill, "ImageTransparency")
	local function setFill(v)
		clip.Visible = v > 0
		if v > 0 then
			clip.Size = UDim2.fromScale(v, BOX_H)
			fill.Size = UDim2.fromScale(284 / (280 * v), 1)
			fill.Position = UDim2.fromScale(-2 / (280 * v), 0)
		end
	end
	setFill(0)

	local labelHolder
	local function setLabel(parts)
		fades.label = {}
		if labelHolder then
			setParts(labelHolder, parts)
		else
			labelHolder = line(stage, "Label", 0.5, UDim2.new(0.5, 0, 1, -(18 + 12 * 1.354 / 2)), parts, PATRICK, 12, 2, { 2, 8, 0.7 }, "label")
		end
	end
	local shownPct = -1
	local function setPercent(p)
		if p ~= shownPct then
			shownPct = p
			setLabel({ { "Loading... ", CONFIG.Cream, 0.1 }, { p .. "%", CONFIG.Yellow } })
		end
	end
	setPercent(0)

	local verH = 12 * 1.354
	local ver = new("Frame", {
		Name = "Beta",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -12),
		Size = UDim2.fromOffset(200, verH),
	}, corners)
	local square = new("Frame", {
		Name = "Square",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(7, 7),
		BackgroundColor3 = CONFIG.Yellow,
		BorderSizePixel = 0,
	}, ver)
	new("UICorner", { CornerRadius = UDim.new(0, 2) }, square)
	reg("ui", square, "BackgroundTransparency")
	line(ver, "BetaText", 0, UDim2.new(0, 14, 0.5, 0), { { "Beta", CONFIG.Cream } }, PATRICK, 14, 0, { 2, 8, 0.7 }, "ui")
	line(ver, "Version", 0, UDim2.new(0, 41, 0.5, 0), { { CONFIG.Version, CONFIG.Cream, 0.55 } }, PATRICK, 14, 0, { 2, 8, 0.7 }, "ui")

	local cred = new("Frame", { Name = "Credit", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -12) }, corners)
	local textCol = new("Frame", { Name = "Text", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0, 1) }, cred)
	local credShade = { 1, 4, 0.5 }
	local _, w1 = line(textCol, "MadeBy", 0, UDim2.new(0, 0, 0, 5), { { "MADE BY", CONFIG.Cream, 0.4 } }, INTER, 6.7, 2.5, credShade, "ui")
	local _, w2 = line(textCol, "Quartz", 0, UDim2.new(0, 0, 0, 17), { { "QUARTZ", CONFIG.Cream } }, OSWALD, 15, 3, credShade, "ui")
	local _, w3 = line(textCol, "Interactive", 0, UDim2.new(0, 0, 0, 31), { { "INTERACTIVE", CONFIG.Cream } }, INTER, 5.8, 2.9, credShade, "ui")
	local textW = math.max(w1, w2, w3)
	textCol.Size = UDim2.new(0, textW, 1, 0)
	cred.Size = UDim2.fromOffset(37.5 + 9 + textW, 37.5)
	local tile = new("ImageLabel", {
		Name = "Tile",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(37.5, 37.5),
		Image = CONFIG.Tile,
	}, cred)
	reg("ui", tile, "ImageTransparency")

	local function ease(x)
		if x < 0.35 then
			return x / 0.35 * 0.45
		elseif x < 0.7 then
			return 0.45 + (x - 0.35) / 0.35 * 0.3
		end
		return 0.75 + (x - 0.7) / 0.3 * 0.25
	end

	local function finish()
		task.wait(0.45)
		setLabel({ { "Ready", CONFIG.Cream, 0.1 } })
		task.wait(0.35)
		fadeGroup("ui", 0.45)
		fadeGroup("flies", 1.2)
		task.wait(0.35)
		tween(black, 0.7, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		task.wait(0.75)
		alive = false
		zoom:Cancel()
		back:Destroy()
		front:Destroy()
		task.wait(0.2)
		tween(black, 0.7, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		task.delay(0.75, function()
			top:Destroy()
			running = false
		end)
	end

	local paused = false
	local elapsed = 0
	if SHOW_TUNER then
		runTuner(back, { stage, corners }, {
			toggle = function()
				paused = not paused
			end,
			paused = function()
				return paused
			end,
		})
	end
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if paused then
			return
		end
		elapsed += dt
		local x = math.min(elapsed / CONFIG.Duration, 1)
		local v = ease(x)
		setFill(v)
		setPercent(math.floor(v * 100 + 0.5))
		if x >= 1 then
			conn:Disconnect()
			task.spawn(finish)
		end
	end)
end

task.spawn(run)

if SHOW_TEST_BUTTONS then
	task.spawn(function()
		local menu = playerGui:WaitForChild("HorizonTestMenu", 10)
		local list = menu and menu:WaitForChild("TestList", 10)
		if not list then
			return
		end
		local b = new("TextButton", {
			Name = "Loading",
			LayoutOrder = 15,
			Size = UDim2.fromOffset(90, 36),
			BackgroundColor3 = Color3.fromRGB(16, 21, 19),
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			FontFace = PATRICK,
			Text = "Loading",
			TextSize = 22,
			TextColor3 = CONFIG.Cream,
		}, list)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		b.Activated:Connect(function()
			task.spawn(run)
		end)
	end)
end
