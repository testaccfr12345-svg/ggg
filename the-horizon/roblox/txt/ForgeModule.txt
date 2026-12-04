local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Motion = {}
Motion.__index = Motion

local function new(className, props, parent)
	local object = Instance.new(className)
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function tween(object, duration, props, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function buildConfirm(o)
	local TextService = game:GetService("TextService")
	local TweenService = game:GetService("TweenService")
	local W = 460
	local z = o.z or 1
	local make = o.make
	local look = o.look or function(inst, props)
		for key, value in pairs(props) do
			inst[key] = value
		end
	end
	local api = { tiles = {}, holdMode = false }
	local function corner(inst, r)
		local c = Instance.new("UICorner")
		c.CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r)
		c.Parent = inst
	end
	local function label(parent, props)
		props.BackgroundTransparency = 1
		props.BorderSizePixel = 0
		props.Font = Enum.Font.PatrickHand
		props.TextColor3 = props.TextColor3 or o.text
		props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
		props.TextSize = props.TextSize * 1.354
		props.ZIndex = z + (props.ZIndex or 1)
		return make("TextLabel", props, parent)
	end
	local card = make("Frame", {
		Name = "Confirm",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, 302),
		BackgroundColor3 = o.panel,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Active = true,
		Visible = false,
		ZIndex = z,
	}, o.parent)
	corner(card, 14)
	api.card = card
	api.title = label(card, { Name = "Title", Position = UDim2.fromOffset(20, 18), Size = UDim2.fromOffset(W - 96, 40), TextSize = 30, TextTruncate = Enum.TextTruncate.AtEnd })
	local close = make("TextButton", {
		Name = "Close",
		Position = UDim2.fromOffset(W - 56, 20),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = z + 1,
	}, card)
	corner(close, UDim.new(1, 0))
	for _, rotation in ipairs({ 45, -45 }) do
		local line = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(2, 16),
			Rotation = rotation,
			BackgroundColor3 = o.text,
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			ZIndex = z + 2,
		}, close)
		corner(line, 1)
	end
	api.close = close
	local sub = label(card, { Name = "Sub", Position = UDim2.fromOffset(20, 72), Size = UDim2.fromOffset(W - 140, 24), TextSize = 18, TextTransparency = 0.3 })
	local count = label(card, { Name = "Count", Position = UDim2.fromOffset(W - 140, 72), Size = UDim2.fromOffset(120, 24), TextSize = 18, TextTransparency = 0.3, TextXAlignment = Enum.TextXAlignment.Right })
	local row = make("ScrollingFrame", {
		Name = "Items",
		Position = UDim2.fromOffset(20, 107),
		Size = UDim2.fromOffset(W - 40, 72),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.new(),
		ZIndex = z + 1,
	}, card)
	local note = label(card, { Name = "Note", Position = UDim2.fromOffset(20, 72), Size = UDim2.fromOffset(W - 40, 24), TextSize = 18, TextTransparency = 0.4, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	local thumb = make("Frame", {
		Name = "Thumb",
		Position = UDim2.fromOffset(20, 74),
		Size = UDim2.fromOffset(72, 72),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = z + 1,
	}, card)
	corner(thumb, 8)
	local thumbGradient = Instance.new("UIGradient")
	thumbGradient.Rotation = 90
	thumbGradient.Color = ColorSequence.new(Color3.fromRGB(69, 84, 64), Color3.fromRGB(49, 59, 44))
	thumbGradient.Parent = thumb
	make("UIStroke", { Color = Color3.fromRGB(88, 100, 82), Thickness = 1, Transparency = 0 }, thumb)
	local thumbName = label(card, { Name = "ThumbName", Position = UDim2.fromOffset(110, 87), Size = UDim2.fromOffset(W - 130, 24), TextSize = 24, TextTruncate = Enum.TextTruncate.AtEnd })
	local thumbText = label(card, { Name = "ThumbText", Position = UDim2.fromOffset(110, 116), Size = UDim2.fromOffset(W - 130, 24), TextSize = 16, TextTransparency = 0.4 })
	local cancel = make("TextButton", {
		Name = "Cancel",
		Size = UDim2.fromOffset(204, 52),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Enum.Font.PatrickHand,
		TextSize = 24 * 1.354,
		TextColor3 = o.text,
		Text = "Cancel",
		ZIndex = z + 1,
	}, card)
	corner(cancel, 12)
	api.cancel = cancel
	local ok = make("TextButton", {
		Name = "Confirm",
		Size = UDim2.fromOffset(204, 52),
		BackgroundColor3 = o.accent,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = z + 1,
	}, card)
	corner(ok, 12)
	api.ok = ok
	local fill = make("Frame", {
		Name = "HoldFill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = o.danger,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = z + 2,
	}, ok)
	corner(fill, 12)
	local grad = Instance.new("UIGradient")
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.501, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	grad.Offset = Vector2.new(-0.501, 0)
	grad.Parent = fill
	local okLabel = label(ok, { Name = "Label", Size = UDim2.fromScale(1, 1), TextSize = 24, TextColor3 = o.dark, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
	api.okLabel = okLabel

	local HOLD = o.holdTime or 1
	local holdTween, holding, done = nil, false, false
	local function holdTo(target, time, style)
		if holdTween then
			holdTween:Cancel()
		end
		holdTween = TweenService:Create(grad, TweenInfo.new(time, style or Enum.EasingStyle.Linear, Enum.EasingDirection.Out), { Offset = Vector2.new(target, 0) })
		return holdTween
	end
	local function isPress(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	ok.InputBegan:Connect(function(input)
		if not api.holdMode or done or not isPress(input) then
			return
		end
		holding = true
		local t = holdTo(0.499, math.max(0.499 - grad.Offset.X, 0) * HOLD)
		t.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and holding and api.holdMode and not done then
				done = true
				holding = false
				if api.onHold then
					api.onHold()
				end
			end
		end)
		t:Play()
	end)
	local function release()
		if not holding then
			return
		end
		holding = false
		if not done then
			holdTo(-0.501, 0.2, Enum.EasingStyle.Quad):Play()
		end
	end
	ok.InputEnded:Connect(function(input)
		if isPress(input) then
			release()
		end
	end)
	ok.MouseLeave:Connect(release)

	local function lineHeight(str, size)
		local bounds = TextService:GetTextSize(str, size * 1.354, Enum.Font.PatrickHand, Vector2.new(W - 40, 1000))
		return math.max(bounds.Y, size * 1.354)
	end

	function api.set(info)
		api.title.Text = info.title or ""
		sub.Text = info.sub or ""
		count.Text = info.count or ""
		sub.Visible = info.sub ~= nil
		count.Visible = info.count ~= nil
		for _, tile in ipairs(api.tiles) do
			if o.forget then
				o.forget(tile)
			end
			tile:Destroy()
		end
		table.clear(api.tiles)
		local hasItems = info.items ~= nil
		row.Visible = hasItems
		if hasItems then
			for index, item in ipairs(info.items) do
				local tile = make("Frame", {
					Position = UDim2.fromOffset((index - 1) * 80, 0),
					Size = UDim2.fromOffset(72, 72),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.93,
					BorderSizePixel = 0,
					ZIndex = z + 2,
				}, row)
				corner(tile, 7)
				if item.image and item.image ~= "" then
					make("ImageLabel", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(52, 52),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						Image = item.image,
						ImageTransparency = 0,
						ScaleType = Enum.ScaleType.Fit,
						ZIndex = z + 3,
					}, tile)
				else
					label(tile, { Size = UDim2.fromScale(1, 1), Text = item.name or "", TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
				end
				if item.n and item.n > 1 then
					label(tile, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -3), Size = UDim2.fromOffset(40, 23), Text = tostring(item.n), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 })
				end
				table.insert(api.tiles, tile)
			end
			row.CanvasSize = UDim2.fromOffset(math.max(#api.tiles * 80 - 8, 0), 0)
			row.CanvasPosition = Vector2.zero
		end
		local hasThumb = info.thumbName ~= nil
		thumb.Visible = hasThumb
		thumbName.Visible = hasThumb
		thumbText.Visible = hasThumb
		thumbName.Text = info.thumbName or ""
		thumbText.Text = info.thumbText or ""
		note.Visible = info.note ~= nil
		note.Text = info.note or ""
		local y
		if hasItems then
			if info.note then
				local h = lineHeight(info.note, 16)
				note.TextSize = 16 * 1.354
				note.Position = UDim2.fromOffset(20, 203 - 8 * 1.354)
				note.Size = UDim2.fromOffset(W - 40, h)
				y = 230 + h - 16 * 1.354
			else
				y = 195
			end
		elseif hasThumb then
			y = 164
		else
			local h = info.note and lineHeight(info.note, 18) or 18 * 1.354
			note.TextSize = 18 * 1.354
			note.Position = UDim2.fromOffset(20, 84 - 9 * 1.354)
			note.Size = UDim2.fromOffset(W - 40, h)
			y = 113 + h - 18 * 1.354
		end
		local single = info.no == false
		cancel.Visible = not single
		cancel.Text = info.no or "Cancel"
		cancel.Position = UDim2.fromOffset(20, y)
		ok.Position = UDim2.fromOffset(single and 20 or 236, y)
		ok.Size = UDim2.fromOffset(single and W - 40 or 204, 52)
		card.Size = UDim2.fromOffset(W, y + 72)
		okLabel.Text = info.yes or "Ok"
		api.holdMode = info.hold == true
		holding, done = false, false
		if holdTween then
			holdTween:Cancel()
		end
		grad.Offset = Vector2.new(-0.501, 0)
		fill.Visible = api.holdMode
		look(ok, { BackgroundColor3 = api.holdMode and o.danger or o.accent, BackgroundTransparency = api.holdMode and 0.76 or 0 })
		look(okLabel, { TextColor3 = api.holdMode and o.text or o.dark })
	end

	return api
end

function Motion.new(gui, CONFIG, ITEMS, settings, getScale)
	local self = setmetatable({}, Motion)
	self.CONFIG = CONFIG
	self.ITEMS = ITEMS
	self.S = settings
	self.getScale = getScale
	self.gui = gui
	self.playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	self.flyers = {}
	self.layer = new("Frame", {
		Name = "Motion",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Active = false,
		ZIndex = 100,
	}, gui)

	local coral = Color3.fromRGB(244, 164, 124)
	self.pill = new("Frame", {
		Name = "DropPill",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(0, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Color3.fromRGB(16, 21, 19),
		BackgroundTransparency = 0.1,
		Visible = false,
		ZIndex = 101,
	}, self.layer)
	new("UICorner", { CornerRadius = UDim.new(0, 17) }, self.pill)
	local border = new("UIStroke", { Color = coral, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, self.pill)
	local keys = {}
	for dash = 0, 4 do
		local start = dash / 5
		table.insert(keys, NumberSequenceKeypoint.new(start, 0))
		table.insert(keys, NumberSequenceKeypoint.new(start + 0.099, 0))
		table.insert(keys, NumberSequenceKeypoint.new(start + 0.1, 1))
		table.insert(keys, NumberSequenceKeypoint.new(dash == 4 and 1 or start + 0.199, 1))
	end
	new("UIGradient", { Transparency = NumberSequence.new(keys) }, border)
	new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, self.pill)
	self.pillText = new("TextLabel", {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		FontFace = Font.fromEnum(CONFIG.FontEnum),
		TextSize = math.floor(18 * CONFIG.FontScale + 0.5),
		TextColor3 = coral,
		Text = "",
		ZIndex = 102,
	}, self.pill)
	self.pillScale = new("UIScale", {}, self.pill)
	return self
end

function Motion:toLocal(absolute)
	return absolute - self.layer.AbsolutePosition
end

function Motion:picture(id, size, transparency, count)
	local item = self.ITEMS[id]
	local holder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = self:at(size),
		BackgroundTransparency = 1,
		Active = false,
		ZIndex = 110,
	}, self.layer)
	if item and item.Image ~= "" then
		new("ImageLabel", {
			Name = "Shadow",
			Position = UDim2.new(0, 0, 0, 4),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = item.Image,
			ImageColor3 = Color3.new(0, 0, 0),
			ImageTransparency = 0.7,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 110,
		}, holder)
		new("ImageLabel", {
			Name = "Picture",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = item.Image,
			ImageTransparency = transparency or 0,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 111,
		}, holder)
	else
		new("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = Font.fromEnum(self.CONFIG.FontEnum),
			TextScaled = true,
			TextColor3 = self.CONFIG.Text,
			Text = item and item.Name or "",
			ZIndex = 111,
		}, holder)
	end
	if count and count > 1 then
		new("TextLabel", {
			Name = "Count",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromScale(0.6, 0.35),
			BackgroundTransparency = 1,
			FontFace = Font.fromEnum(self.CONFIG.FontEnum),
			TextScaled = true,
			TextColor3 = self.CONFIG.Text,
			TextStrokeTransparency = 0.6,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = tostring(count),
			ZIndex = 112,
		}, holder)
	end
	return holder
end

function Motion:animate(holder, toCenter, toSize, duration, onLand, extra)
	local entry = { holder = holder, onLand = onLand, done = false }
	local props = { Position = self:at(toCenter), Size = self:at(toSize) }
	entry.tween = tween(holder, duration, props)
	entry.extra = extra
	entry.fades = {}
	local shadow = holder:FindFirstChild("Shadow")
	if shadow then
		table.insert(entry.fades, tween(shadow, duration * 0.8, { ImageTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))
	end
	local count = holder:FindFirstChild("Count")
	if count then
		table.insert(entry.fades, tween(count, duration * 0.6, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out))
	end
	table.insert(self.flyers, entry)
	entry.tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			self:land(entry, false)
		end
	end)
	return entry
end

function Motion:land(entry, snap)
	if entry.done then
		return
	end
	entry.done = true
	entry.tween:Cancel()
	for _, t in ipairs(entry.fades) do
		t:Cancel()
	end
	if entry.extra then
		entry.extra:Cancel()
	end
	entry.holder:Destroy()
	local index = table.find(self.flyers, entry)
	if index then
		table.remove(self.flyers, index)
	end
	if entry.onLand then
		entry.onLand(snap)
	end
end

function Motion:finishAll()
	for _, entry in ipairs(table.clone(self.flyers)) do
		self:land(entry, true)
	end
end

function Motion:fly(id, fromAbs, toAbs, size, onLand)
	local from = self:toLocal(fromAbs)
	local to = self:toLocal(toAbs)
	local holder = self:picture(id, size * self.S.FLY_START)
	holder.Position = self:at(from)
	self:animate(holder, to, size, self.S.FLY_TIME, onLand)
end

function Motion:ghostStart(id, size, count)
	self:ghostCancel()
	self.ghostSize = size * self.S.DRAG_SCALE
	self.ghost = self:picture(id, self.ghostSize, 0.1, count)
	for _, child in ipairs(self.ghost:GetChildren()) do
		if child:IsA("ImageLabel") then
			local target = child.ImageTransparency
			child.ImageTransparency = 1
			tween(child, 0.12, { ImageTransparency = target }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		elseif child:IsA("TextLabel") then
			local target, strokeTarget = child.TextTransparency, child.TextStrokeTransparency
			child.TextTransparency = 1
			child.TextStrokeTransparency = 1
			tween(child, 0.12, { TextTransparency = target, TextStrokeTransparency = strokeTarget }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		end
	end
end

function Motion:ghostMove(absolute, touch)
	if not self.ghost then
		return
	end
	local p = self:toLocal(absolute)
	if touch then
		p -= Vector2.new(0, self.S.DRAG_TOUCH_UP * self.getScale())
	end
	self.ghost.Position = self:at(p)
end

function Motion:ghostCancel()
	if self.ghost then
		self.ghost:Destroy()
		self.ghost = nil
	end
end

function Motion:ghostTo(toAbs, size, duration, onLand)
	local holder = self.ghost
	self.ghost = nil
	if not holder then
		if onLand then
			onLand(true)
		end
		return
	end
	self:animate(holder, self:toLocal(toAbs), size, duration, onLand)
end

function Motion:ghostDrop()
	local holder = self.ghost
	self.ghost = nil
	if not holder then
		return
	end
	local fades = {}
	for _, child in ipairs(holder:GetChildren()) do
		if child:IsA("ImageLabel") then
			table.insert(fades, tween(child, 0.15, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
		elseif child:IsA("TextLabel") then
			table.insert(fades, tween(child, 0.15, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
		end
	end
	local center = self:toLocal(holder.AbsolutePosition + holder.AbsoluteSize / 2)
	local entry = self:animate(holder, center, holder.AbsoluteSize * 0.6, 0.15, nil)
	entry.extra = { Cancel = function()
		for _, t in ipairs(fades) do
			t:Cancel()
		end
	end }
end

function Motion:pillShow(text)
	self.pillText.Text = text
	local sc = self.getScale()
	self.pillScale.Scale = sc
	self.pill.Position = UDim2.new(0.5, 0, 0, 18 * sc)
	self.pill.Visible = true
end

function Motion:pillHide()
	self.pill.Visible = false
end

function Motion:toast(id, message)
	if not self.toastFrame then
		local frame = new("Frame", {
			Name = "Toast",
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(0, 34),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Color3.fromRGB(16, 21, 19),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 101,
		}, self.layer)
		new("UICorner", { CornerRadius = UDim.new(0, 17) }, frame)
		local border = new("UIStroke", { Color = self.CONFIG.Text, Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 14) }, frame)
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}, frame)
		local icon = new("ImageLabel", { LayoutOrder = 1, Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 102 }, frame)
		local label = new("TextLabel", {
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 34),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			FontFace = Font.fromEnum(self.CONFIG.FontEnum),
			TextSize = math.floor(18 * self.CONFIG.FontScale + 0.5),
			TextColor3 = self.CONFIG.Text,
			ZIndex = 102,
		}, frame)
		local alpha = new("NumberValue", { Value = 0 }, frame)
		alpha.Changed:Connect(function(a)
			frame.BackgroundTransparency = 1 - 0.9 * a
			border.Transparency = 1 - 0.14 * a
			label.TextTransparency = 1 - a
			icon.ImageTransparency = 1 - a
		end)
		self.toastFrame = frame
		self.toastParts = { icon = icon, label = label, alpha = alpha, scale = new("UIScale", {}, frame), token = 0 }
	end
	local parts = self.toastParts
	local item = self.ITEMS[id]
	parts.icon.Image = item and item.Image or ""
	parts.label.Text = message
	local sc = self.getScale()
	parts.scale.Scale = sc
	self.toastFrame.Position = UDim2.new(0.5, 0, 0, 18 * sc)
	self.toastFrame.Visible = true
	parts.token += 1
	local token = parts.token
	tween(parts.alpha, 0.15, { Value = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	task.delay(1.9, function()
		if token ~= parts.token then
			return
		end
		local out = tween(parts.alpha, 0.3, { Value = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		out.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and token == parts.token then
				self.toastFrame.Visible = false
			end
		end)
	end)
end

function Motion:hit(absolute, lookup, root)
	for _, object in ipairs(self.playerGui:GetGuiObjectsAtPosition(absolute.X, absolute.Y)) do
		local current = object
		while current and current ~= root do
			if lookup[current] then
				return lookup[current]
			end
			current = current.Parent
		end
	end
	return nil
end

function Motion:confirm(d)
	local CONFIG = self.CONFIG
	local ITEMS = self.ITEMS
	local reg = {}
	local alpha = 0
	local FADE = {
		Frame = { "BackgroundTransparency" },
		TextLabel = { "BackgroundTransparency", "TextTransparency" },
		TextButton = { "BackgroundTransparency", "TextTransparency" },
		ImageLabel = { "BackgroundTransparency", "ImageTransparency" },
		UIStroke = { "Transparency" },
	}
	local function make(className, props, parent)
		local inst = new(className, props, parent)
		local fp = FADE[className]
		if fp then
			local b = {}
			for _, p in ipairs(fp) do
				b[p] = inst[p]
				inst[p] = 1 - (1 - b[p]) * alpha
			end
			reg[inst] = b
		end
		return inst
	end
	local function look(inst, props)
		for key, value in pairs(props) do
			local b = reg[inst]
			if b and b[key] ~= nil then
				b[key] = value
				inst[key] = 1 - (1 - value) * alpha
			else
				inst[key] = value
			end
		end
	end
	local function forget(inst)
		reg[inst] = nil
		for _, child in ipairs(inst:GetDescendants()) do
			reg[child] = nil
		end
	end
	local shade = make("TextButton", {
		Name = "ConfirmShade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 20,
	}, self.gui)
	local box = buildConfirm({
		make = make,
		look = look,
		forget = forget,
		parent = self.gui,
		z = 21,
		text = CONFIG.Text,
		accent = CONFIG.Accent,
		dark = CONFIG.DarkText,
		panel = CONFIG.PanelColor,
		danger = Color3.fromRGB(196, 85, 63),
	})
	local scale = new("UIScale", {}, box.card)
	local area = nil
	local token = 0
	local function fadeTo(a, time, direction)
		alpha = a
		for inst, b in pairs(reg) do
			local goal = {}
			for p, v in pairs(b) do
				goal[p] = 1 - (1 - v) * a
			end
			if time > 0 then
				tween(inst, time, goal, Enum.EasingStyle.Sine, direction)
			else
				for p, v in pairs(goal) do
					inst[p] = v
				end
			end
		end
	end

	local api = { cancel = box.cancel, ok = box.ok }
	function api.area()
		return area
	end
	function api.hide(instant)
		area = nil
		token += 1
		local mine = token
		if instant then
			fadeTo(0, 0)
			shade.Visible = false
			box.card.Visible = false
			return
		end
		fadeTo(0, 0.12, Enum.EasingDirection.In)
		task.delay(0.12, function()
			if mine == token and not area then
				shade.Visible = false
				box.card.Visible = false
			end
		end)
	end
	function api.open(kind, info)
		area = kind
		token += 1
		box.set(info)
		scale.Scale = d.canvasScale.Scale * 1.25
		box.card.Position = d.canvas.Position
		shade.Visible = true
		box.card.Visible = true
		fadeTo(1, 0.15, Enum.EasingDirection.Out)
	end
	function api.ask(kind, _, list, size)
		local take = kind == "st"
		local items = {}
		for i = 1, size or 0 do
			local e = list[i]
			if e then
				local item = ITEMS[e.id]
				table.insert(items, { image = item and item.Image, name = item and item.Name, n = e.n })
			end
		end
		api.open(kind, {
			title = take and "Take everything" or "Store everything",
			sub = take and "Goes to your backpack" or "Goes into storage",
			count = #items .. (#items == 1 and " item" or " items"),
			items = items,
			note = (not take) and "Your hotbar and armor stay with you." or nil,
			yes = take and "Take all" or "Store all",
		})
	end
	box.close.Activated:Connect(function()
		if area then
			api.hide()
		end
	end)
	return api
end

function Motion:freezer()
	local player = Players.LocalPlayer
	local frozen = false
	local cameraBefore = nil
	local moveBefore = nil
	local function freeze(on)
		if frozen ~= on then
			pcall(function()
				if on then
					moveBefore = { player.DevComputerMovementMode, player.DevTouchMovementMode }
					player.DevComputerMovementMode = Enum.DevComputerMovementMode.Scriptable
					player.DevTouchMovementMode = Enum.DevTouchMovementMode.Scriptable
				elseif moveBefore then
					player.DevComputerMovementMode = moveBefore[1]
					player.DevTouchMovementMode = moveBefore[2]
					moveBefore = nil
				end
			end)
		end
		frozen = on
		local camera = workspace.CurrentCamera
		if on then
			if not cameraBefore then
				cameraBefore = camera.CameraType
			end
			camera.CameraType = Enum.CameraType.Scriptable
		elseif cameraBefore then
			camera.CameraType = cameraBefore
			cameraBefore = nil
		end
	end
	return freeze
end

function Motion:fader(panels)
	local fadeEntries = {}
	local fadeActive = false
	local fadeValue = new("NumberValue", { Name = "MenuFade", Value = 1 }, self.gui)
	local textFadeValue = new("NumberValue", { Name = "MenuTextFade", Value = 1 }, self.gui)

	local function applyFade(a, textA)
		for _, entry in ipairs(fadeEntries) do
			local object = entry[1]
			for prop, base in pairs(entry[2]) do
				object[prop] = 1 - (1 - base) * a
			end
			if entry[3] then
				for prop, base in pairs(entry[3]) do
					object[prop] = 1 - (1 - base) * textA
				end
			end
		end
	end

	local function endFade()
		if fadeActive then
			applyFade(1, 1)
			fadeActive = false
		end
	end

	local function startFade()
		endFade()
		table.clear(fadeEntries)
		for _, d in ipairs(panels:GetDescendants()) do
			local props, textProps = nil, nil
			if d:IsA("GuiObject") then
				props = { BackgroundTransparency = d.BackgroundTransparency }
				if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
					textProps = { TextTransparency = d.TextTransparency, TextStrokeTransparency = d.TextStrokeTransparency }
				elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
					props.ImageTransparency = d.ImageTransparency
				end
				if d:IsA("ScrollingFrame") then
					props.ScrollBarImageTransparency = d.ScrollBarImageTransparency
				end
			elseif d:IsA("UIStroke") then
				props = { Transparency = d.Transparency }
			end
			if props then
				table.insert(fadeEntries, { d, props, textProps })
			end
		end
		fadeActive = true
	end

	local function onFadeChanged()
		if fadeActive then
			applyFade(fadeValue.Value, textFadeValue.Value)
		end
	end
	fadeValue.Changed:Connect(onFadeChanged)
	textFadeValue.Changed:Connect(onFadeChanged)
	return { value = fadeValue, textValue = textFadeValue, apply = applyFade, start = startFade, finish = endFade }
end

function Motion:bars(d)
	local CONFIG = self.CONFIG
	local BAR_PICK = ColorSequence.new(Color3.fromRGB(246, 213, 122), Color3.fromRGB(233, 185, 73))
	local BAR_THROW = ColorSequence.new(Color3.fromRGB(248, 196, 168), Color3.fromRGB(244, 164, 124))

	local function makeBar(button)
		local track = new("Frame", {
			Name = "AmountBar",
			Position = UDim2.fromOffset(5, 4),
			Size = UDim2.new(1, -10, 0, 5),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.28,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 4,
		}, button)
		d.corner(track, 3)
		d.stroke(track, CONFIG.Text, 1, 0.88)
		new("UIPadding", {
			PaddingTop = UDim.new(0, 1),
			PaddingBottom = UDim.new(0, 1),
			PaddingLeft = UDim.new(0, 1),
			PaddingRight = UDim.new(0, 1),
		}, track)
		local fill = new("Frame", {
			Name = "Fill",
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 5,
		}, track)
		d.corner(fill, 2)
		local gradient = new("UIGradient", { Rotation = 90, Color = BAR_PICK }, fill)
		local glow = d.stroke(fill, CONFIG.Accent, 1.5, 0.6)
		return { Track = track, Fill = fill, Gradient = gradient, Glow = glow }
	end

	local function setBar(bar, kind, fraction)
		if not kind then
			bar.Track.Visible = false
			return
		end
		bar.Track.Visible = true
		bar.Gradient.Color = kind == "throw" and BAR_THROW or BAR_PICK
		bar.Glow.Color = kind == "throw" and Color3.fromRGB(244, 164, 124) or CONFIG.Accent
		bar.Fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
	end
	return makeBar, setBar
end

function Motion:iconMaker(textFn)
	local function itemIcon(parent, size, position, anchor)
		local image = new("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(size, size),
			Position = position,
			AnchorPoint = anchor or Vector2.new(0.5, 0.5),
			ScaleType = Enum.ScaleType.Fit,
			Image = "",
		}, parent)
		local fallback = textFn(image, {
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
			TextSize = math.max(12, math.floor(size / 3.6)),
			Visible = false,
		})
		return {
			Image = image,
			Set = function(itemId)
				local item = itemId and self.ITEMS[itemId]
				local hasImage = item and item.Image ~= "" or false
				image.Image = hasImage and item.Image or ""
				fallback.Text = item and item.Name or ""
				fallback.Visible = item ~= nil and not hasImage
				image.Visible = item ~= nil
			end,
			SetFaded = function(faded)
				image.ImageTransparency = faded and 0.55 or 0
				fallback.TextTransparency = faded and 0.55 or 0
			end,
		}
	end
	return itemIcon
end

function Motion:buildPanels(d)
	local CONFIG = self.CONFIG
	local EQUIP_LAYOUT = {
		Helmet = { 47, 30, 57, 25 },
		Chest = { 42, 26, 57, 24 },
		Legs = { 42, 27, 55, 24 },
		Boots = { 40, 26, 57, 24 },
		Gloves = { 41, 27, 57, 24 },
	}
	local equipSlots = {}
	for index, slotName in ipairs({ "Helmet", "Chest", "Legs", "Boots", "Gloves" }) do
		local layout = EQUIP_LAYOUT[slotName]
		local faded = nil
		local slot = d.textButton(d.invPanel, {
			Name = slotName .. "Slot",
			Position = UDim2.new((index - 1) / 5, 20 - (index - 1) * 6.4, 0, 92),
			Size = UDim2.new(1 / 5, -14.4, 0, 72),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.96,
		})
		d.corner(slot, 10)
		local ring = new("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1 }, slot)
		d.corner(ring, 9)
		local border = d.stroke(ring, CONFIG.Text, 1, 0.88)
		local image = CONFIG.EquipmentIcons[slotName]
		if image and image ~= "" then
			faded = new("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, layout[2]),
				Size = UDim2.fromOffset(layout[1], layout[1]),
				BackgroundTransparency = 1,
				Image = image,
				ImageTransparency = 0.45,
			}, slot)
		end
		local wornIcon = d.itemIcon(slot, layout[1], UDim2.new(0.5, 0, 0, layout[2]))
		wornIcon.Set(nil)
		equipSlots[slotName] = { Button = slot, Faded = faded, WornIcon = wornIcon, Border = border }
		d.text(slot, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, layout[3]),
			Size = UDim2.new(1, -8, 0, 18),
			Text = ({ Chest = "Chestplate", Legs = "Leggings" })[slotName] or slotName,
			TextSize = layout[4] / CONFIG.FontScale,
			TextTransparency = 0.45,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end

	d.text(d.invPanel, { Position = UDim2.fromOffset(20, 177), Size = UDim2.fromOffset(150, 24), Text = "Backpack", TextSize = 30 / CONFIG.FontScale, TextTransparency = 0.3 })
	local invInfo = d.text(d.invPanel, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 178),
		Size = UDim2.fromOffset(274, 24),
		TextSize = 27 / CONFIG.FontScale,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
	})


	local function makeSlotHolder(parent, name, props)
		local holder = new("Frame", { Name = name .. "Holder", BackgroundTransparency = 1 }, parent)
		for key, value in pairs(props) do
			holder[key] = value
		end
		local button = d.textButton(holder, {
			Name = name,
			Size = UDim2.fromScale(1, 1),
			BorderSizePixel = 0,
		})
		return holder, button
	end

	local backpackSlots = {}
	local BACKPACK_SLOT_H = (560 - 208 - 3 * 8) / 4
	for index = 1, CONFIG.BackpackSlots do
		local column = (index - 1) % 6
		local row = math.floor((index - 1) / 6)
		local holder, slot = makeSlotHolder(d.invPanel, "Slot" .. index, {
			Position = UDim2.new(column / 6, 20 - column * 16 / 3, 0, 208 + row * (BACKPACK_SLOT_H + 8)),
			Size = UDim2.new(1 / 6, -40 / 3, 0, BACKPACK_SLOT_H),
		})
		slot.BackgroundColor3 = Color3.new(1, 1, 1)
		slot.BackgroundTransparency = 0.93
		d.corner(slot, 8)
		local ring = new("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1 }, slot)
		d.corner(ring, 6)
		local outline = d.stroke(ring, CONFIG.Accent, 2, 1)
		local icon = d.itemIcon(slot, 52, UDim2.fromScale(0.5, 0.5))
		local count = d.text(slot, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -7, 1, -6),
			Size = UDim2.fromOffset(40, 18),
			TextSize = 26 / CONFIG.FontScale,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
		})
		local bar = d.makeBar(slot)
		backpackSlots[index] = { Holder = holder, Button = slot, Stroke = outline, Icon = icon, Count = count, Bar = bar }
		self:slotExtras(backpackSlots[index], 8)
	end

	local storagePanel = d.panel(d.panels, "ForgePanel", d.INV_W + d.PANEL_GAP, 0, d.STORAGE_W, 560)
	storagePanel.Active = true
	for _, child in ipairs(d.invPanel:GetChildren()) do
		if child:IsA("TextLabel") and child.Text == "Inventory" then
			local forgeTitle = child:Clone()
			forgeTitle.Name = "ForgeTitle"
			forgeTitle.Text = CONFIG.ForgeTitle
			forgeTitle.TextSize = 42
			forgeTitle.Parent = storagePanel
			break
		end
	end

	local forgeStatus = d.text(storagePanel, {
		Name = "RefiningStatus",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 389),
		Size = UDim2.new(1, -40, 0, 32),
		TextSize = 40 / CONFIG.FontScale,
		TextColor3 = CONFIG.Accent,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
	})
	for _, child in ipairs(d.invPanel:GetChildren()) do
		if child:IsA("TextLabel") and child.Text == "Backpack" then
			local itemsLabel = child:Clone()
			itemsLabel.Name = "ItemsLabel"
			itemsLabel.Text = "Items"
			itemsLabel.Position = UDim2.fromOffset(20, 63)
			itemsLabel.Parent = storagePanel
			break
		end
	end
	local storageCount = d.text(storagePanel, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -21, 0, 63),
		Size = UDim2.fromOffset(120, 24),
		TextSize = 32 / CONFIG.FontScale,
		TextTransparency = 0.3,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local closeButton = d.textButton(storagePanel, {
		Name = "Close",
		Position = UDim2.new(1, -54, 0, 12),
		Size = UDim2.fromOffset(41, 41),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.93,
	})
	d.corner(closeButton, 18)
	for _, rotation in ipairs({ 45, -45 }) do
		local line = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(3, 16),
			Rotation = rotation,
			BackgroundColor3 = CONFIG.Text,
			BorderSizePixel = 0,
		}, closeButton)
		d.corner(line, 2)
	end

	local GRID_TOP = 92
	local BUTTON_Y = 560 + d.INV_EXTRA_H - 20 - 52

	local storageSlots = {}
	for index = 1, CONFIG.ForgeSlots do
		local holder, slot = makeSlotHolder(storagePanel, "Forge" .. index, {
			Size = UDim2.new(1 / 6, -40 / 3, 0, BACKPACK_SLOT_H),
		})
		slot.BackgroundColor3 = Color3.new(1, 1, 1)
		slot.BackgroundTransparency = 0.93
		d.corner(slot, 8)
		local ring = new("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1 }, slot)
		d.corner(ring, 6)
		local outline = d.stroke(ring, CONFIG.Accent, 2, 1)
		local icon = d.itemIcon(slot, 52, UDim2.fromScale(0.5, 0.5))
		local count = d.text(slot, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -7, 1, -6),
			Size = UDim2.fromOffset(40, 18),
			TextSize = 26 / CONFIG.FontScale,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
		})
		local bar = d.makeBar(slot)
		storageSlots[index] = { Holder = holder, Button = slot, Stroke = outline, Icon = icon, Count = count, Bar = bar }
		self:slotExtras(storageSlots[index], 8)
	end

	d.text(storagePanel, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 477),
		Size = UDim2.new(1, -40, 0, 44),
		Text = "Requires fuel to activate. Put unrefined resources in this to refine them.",
		TextSize = 28 / CONFIG.FontScale,
		TextTransparency = 0.4,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	})

	local fireButton = d.textButton(storagePanel, {
		Name = "Fire",
		Position = UDim2.fromOffset(20, BUTTON_Y),
		Size = UDim2.new(0.5, -26, 0, 52),
		BackgroundColor3 = CONFIG.Accent,
		TextColor3 = CONFIG.DarkText,
		TextSize = 32,
		Text = "Light fire",
	})
	d.corner(fireButton, 12)
	local takeAllButton = d.textButton(storagePanel, {
		Name = "TakeAll",
		Position = UDim2.new(0.5, 6, 0, BUTTON_Y),
		Size = UDim2.new(0.5, -26, 0, 52),
		BackgroundColor3 = CONFIG.Accent,
		TextColor3 = CONFIG.DarkText,
		TextSize = 32,
		Text = "Take all",
	})
	d.corner(takeAllButton, 12)
	return { equipSlots = equipSlots, invInfo = invInfo, backpackSlots = backpackSlots, BACKPACK_SLOT_H = BACKPACK_SLOT_H, storagePanel = storagePanel, forgeStatus = forgeStatus, storageCount = storageCount, closeButton = closeButton, GRID_TOP = GRID_TOP, storageSlots = storageSlots, fireButton = fireButton, takeAllButton = takeAllButton }
end

function Motion:attachPC(api)
	local UserInputService = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")
	local GuiService = game:GetService("GuiService")
	local ITEMS = self.ITEMS
	local motion = self
	local pc = { marks = {} }
	local cursor = nil
	local cursorPic = nil
	local mousePos = Vector2.zero
	local spread = nil
	local lastPick, lastPickId = 0, nil

	local function updateMouse()
		mousePos = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
	end

	local function placeCursorPic()
		if cursorPic then
			local p = motion:toLocal(mousePos)
			cursorPic.Position = motion:at(p)
		end
	end

	local function setCursor(id, n, d)
		if cursorPic then
			cursorPic:Destroy()
			cursorPic = nil
		end
		cursor = (id and n and n > 0) and { id = id, n = n, d = d } or nil
		if cursor then
			cursorPic = motion:picture(cursor.id, api.backpackSlots[1].Icon.Image.AbsoluteSize, 0, cursor.n)
			placeCursorPic()
		end
	end

	local function hoverTarget()
		return motion:hit(mousePos, api.slotLookup, api.gui)
	end

	local function placeOne(area, i, button)
		local list = api.list(area)
		local entry = list[i]
		if button == "left" then
			if not entry then
				list[i] = cursor
				setCursor(nil)
			elseif entry.id == cursor.id and not ITEMS[cursor.id].Durability then
				entry.n += cursor.n
				setCursor(nil)
			else
				list[i] = cursor
				setCursor(entry.id, entry.n, entry.d)
			end
		else
			if not entry then
				list[i] = { id = cursor.id, n = 1, d = cursor.d }
			elseif entry.id == cursor.id and not ITEMS[cursor.id].Durability then
				entry.n += 1
			else
				return
			end
			setCursor(cursor.id, cursor.n - 1)
		end
	end

	local function finishSpread()
		local s = spread
		spread = nil
		pc.marks = {}
		if not cursor then
			api.changed()
			return
		end
		local list = api.list(s.area)
		if #s.slots == 1 then
			placeOne(s.area, s.slots[1], s.button)
		else
			local valid = {}
			for _, i in ipairs(s.slots) do
				local entry = list[i]
				if not entry or (entry.id == cursor.id and not ITEMS[cursor.id].Durability) then
					table.insert(valid, i)
				end
			end
			local per = s.button == "left" and math.floor(cursor.n / math.max(#valid, 1)) or 1
			local left = cursor.n
			for _, i in ipairs(valid) do
				if left < per or per < 1 then
					break
				end
				local entry = list[i]
				if entry then
					entry.n += per
				else
					list[i] = { id = cursor.id, n = per, d = cursor.d }
				end
				left -= per
			end
			setCursor(cursor.id, left)
		end
		api.changed()
	end

	local function gather()
		for _, area in ipairs({ "st", "bp" }) do
			local list = api.list(area)
			for i, entry in pairs(list) do
				if entry and entry.id == cursor.id and not ITEMS[cursor.id].Durability then
					cursor.n += entry.n
					list[i] = nil
				end
			end
		end
		setCursor(cursor.id, cursor.n)
		api.changed()
	end

	local function equipClick(slotName, shift)
		local worn = api.worn[slotName]
		if shift then
			if not cursor and worn then
				api.unequip(slotName)
			end
			return true
		end
		if cursor then
			if ITEMS[cursor.id].Wear ~= slotName then
				return true
			end
			if not worn then
				api.worn[slotName] = { id = cursor.id, n = 1 }
				setCursor(cursor.id, cursor.n - 1)
			elseif cursor.n == 1 then
				api.worn[slotName] = { id = cursor.id, n = 1 }
				setCursor(worn.id, worn.n)
			end
		elseif worn then
			api.worn[slotName] = nil
			setCursor(worn.id, worn.n)
		end
		api.changed()
		return true
	end

	function pc.holding()
		return cursor ~= nil
	end

	function pc.press(target, button, input)
		if not api.isOpen() then
			return false
		end
		updateMouse()
		local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		if target.equip then
			return equipClick(target.equip, shift)
		end
		local area = target.area
		local list = api.list(area)
		local i = target.i
		local entry = list[i]
		if shift and not cursor then
			if entry then
				api.quickMove(area, i)
			end
			return true
		end
		if cursor then
			if button == "left" and lastPickId == cursor.id and os.clock() - lastPick < 0.35 then
				lastPick = 0
				gather()
				return true
			end
			spread = { area = area, button = button, slots = { i }, set = { [i] = true } }
			pc.marks = { [area .. i] = true }
			api.refresh()
			return true
		end
		if button == "right" then
			if entry then
				local half = math.ceil(entry.n / 2)
				entry.n -= half
				if entry.n <= 0 then
					list[i] = nil
				end
				setCursor(entry.id, half, entry.d)
				api.changed()
			end
			return true
		end
		return false
	end

	function pc.click(area, i)
		if cursor then
			return
		end
		local list = api.list(area)
		local entry = list[i]
		if not entry then
			return
		end
		updateMouse()
		list[i] = nil
		setCursor(entry.id, entry.n, entry.d)
		lastPick, lastPickId = os.clock(), entry.id
		api.changed()
	end

	function pc.close()
		spread = nil
		pc.marks = {}
		if cursor then
			local id, n, d = cursor.id, cursor.n, cursor.d
			setCursor(nil)
			api.addItem(id, n, d)
		end
	end

	api.dim.InputBegan:Connect(function(input)
		if not cursor or not api.isOpen() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			setCursor(nil)
			api.changed()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			setCursor(cursor.id, cursor.n - 1)
			api.changed()
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode ~= Enum.KeyCode.Q or not api.isOpen() or cursor or UserInputService:GetFocusedTextBox() then
			return
		end
		updateMouse()
		local target = hoverTarget()
		if not target or target.equip then
			return
		end
		local list = api.list(target.area)
		local entry = list[target.i]
		if not entry then
			return
		end
		local ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
		local n = ctrl and entry.n or 1
		entry.n -= n
		if entry.n <= 0 then
			list[target.i] = nil
		end
		api.changed()
	end)

	UserInputService.InputEnded:Connect(function(input)
		if not spread then
			return
		end
		local t = input.UserInputType
		if (spread.button == "left" and t == Enum.UserInputType.MouseButton1) or (spread.button == "right" and t == Enum.UserInputType.MouseButton2) then
			finishSpread()
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not cursor and not spread then
			if pc.hovering then
				pc.hovering = false
				api.setHover(nil)
			end
			return
		end
		pc.hovering = true
		updateMouse()
		placeCursorPic()
		local target = hoverTarget()
		local key = nil
		if target then
			if target.equip then
				if cursor and ITEMS[cursor.id].Wear == target.equip then
					key = "eq" .. target.equip
				end
			elseif target.area then
				key = target.area .. target.i
			end
		end
		api.setHover(key)
		if spread and cursor and target and target.area == spread.area and not spread.set[target.i] then
			local entry = api.list(spread.area)[target.i]
			if (not entry or entry.id == cursor.id) and #spread.slots < cursor.n then
				spread.set[target.i] = true
				table.insert(spread.slots, target.i)
				pc.marks[spread.area .. target.i] = true
				api.refresh()
			end
		end
	end)

	return pc
end

function Motion:at(v)
	local s = self.layer.AbsoluteSize
	return UDim2.fromScale(v.X / s.X, v.Y / s.Y)
end

function Motion:slotExtras(ui, radius)
	local CONFIG = self.CONFIG
	local fill = new("Frame", {
		Name = "SelectFill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = CONFIG.Text,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, ui.Button)
	new("UICorner", { CornerRadius = UDim.new(0, radius) }, fill)
	new("UIGradient", {
		Rotation = -90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.79),
			NumberSequenceKeypoint.new(0.75, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, fill)
	local ring = new("Frame", {
		Name = "SelectRing",
		Position = UDim2.fromOffset(1, 1),
		Size = UDim2.new(1, -2, 1, -2),
		BackgroundTransparency = 1,
	}, ui.Button)
	new("UICorner", { CornerRadius = UDim.new(0, radius - 1) }, ring)
	ui.Fill = fill
	ui.Border = new("UIStroke", { Color = CONFIG.Text, Thickness = 1, Transparency = 1 }, ring)
	local track = new("Frame", {
		Name = "DurabilityBar",
		Position = UDim2.new(0, 8, 1, -9),
		Size = UDim2.new(1, -16, 0, 3),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
	}, ui.Button)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local trackFill = new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = CONFIG.Text,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, trackFill)
	ui.Dur = track
	ui.DurFill = trackFill
end

function Motion:selectLook(ui, level, instant)
	if ui.Level == level then
		return
	end
	ui.Level = level
	ui.Outlined = level > 0
	local border = ui.Fill and ({ 1, 0.8, 1 })[level + 1] or ({ 0.88, 0.8 })[level + 1]
	local parts = { { ui.Border, { Transparency = border } } }
	if ui.Fill then
		table.insert(parts, { ui.Fill, { BackgroundTransparency = level == 2 and 0 or 1 } })
	end
	for _, part in ipairs(parts) do
		if instant then
			for key, value in pairs(part[2]) do
				part[1][key] = value
			end
		else
			tween(part[1], 0.12, part[2], Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
	end
end

function Motion:durability(ui, entry, hidden)
	local max = entry and not hidden and self.ITEMS[entry.id].Durability or nil
	local left = max and entry.d or nil
	ui.Dur.Visible = left ~= nil and left < max
	if left and left < max then
		local f = math.clamp(left / max, 0, 1)
		ui.DurFill.Size = UDim2.fromScale(f, 1)
		ui.DurFill.BackgroundColor3 = f <= 0.1 and Color3.fromRGB(196, 85, 63) or f <= 0.3 and self.CONFIG.Accent or self.CONFIG.Text
	end
end

function Motion:fadeBar(ui)
	if ui.Dur.Visible then
		ui.Dur.BackgroundTransparency = 1
		ui.DurFill.BackgroundTransparency = 1
		tween(ui.Dur, 0.2, { BackgroundTransparency = 0.55 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		tween(ui.DurFill, 0.2, { BackgroundTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	end
end

return Motion
