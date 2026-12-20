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
	local rowGroup = make("Frame", {
		Name = "ItemsFade",
		Position = UDim2.fromOffset(20, 107),
		Size = UDim2.fromOffset(W - 40, 72),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = z + 1,
	}, card)
	local row = make("ScrollingFrame", {
		Name = "Items",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		CanvasSize = UDim2.new(),
		ZIndex = z + 1,
	}, rowGroup)
	api.row = row
	api.rowGroup = rowGroup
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
		rowGroup.Visible = hasItems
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
	self.gui = gui
	self.ITEMS = ITEMS
	self.S = settings
	self.getScale = getScale
	self.playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	self.flyers = {}
	local oldLayer = self.playerGui:FindFirstChild("HorizonInventoryMotion")
	if oldLayer then
		oldLayer:Destroy()
	end
	self.layerGui = new("ScreenGui", {
		Name = "HorizonInventoryMotion",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = gui.DisplayOrder + 1,
	}, self.playerGui)
	self.layer = new("Frame", {
		Name = "Motion",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Active = false,
		ZIndex = 100,
	}, self.layerGui)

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

function Motion:at(v)
	local s = self.layer.AbsoluteSize
	return UDim2.fromScale(v.X / s.X, v.Y / s.Y)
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

function Motion:dropTag(on)
	local ghost = self.ghost
	if not ghost then
		return
	end
	local tag = ghost:FindFirstChild("DropTag")
	if not tag then
		if not on then
			return
		end
		tag = new("Frame", {
			Name = "DropTag",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0, -6),
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 112,
		}, ghost)
		new("UIScale", { Scale = self.getScale() }, tag)
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}, tag)
		local icon = self.CONFIG.DropIcon or ""
		new("ImageLabel", {
			Name = "Icon",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(24, 24),
			BackgroundTransparency = 1,
			Image = icon,
			ImageColor3 = self.CONFIG.Text,
			ImageTransparency = 1,
			Visible = icon ~= "",
			ZIndex = 112,
		}, tag)
		new("TextLabel", {
			Name = "Label",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 32),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			FontFace = Font.fromEnum(self.CONFIG.FontEnum),
			Text = "Drop",
			TextSize = math.floor(26 * self.CONFIG.FontScale + 0.5),
			TextColor3 = self.CONFIG.Text,
			TextStrokeColor3 = Color3.new(0, 0, 0),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
			ZIndex = 112,
		}, tag)
		tag:SetAttribute("On", false)
	end
	if tag:GetAttribute("On") == on then
		return
	end
	tag:SetAttribute("On", on)
	tween(tag:FindFirstChild("Icon"), 0.12, { ImageTransparency = on and 0 or 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	tween(tag:FindFirstChild("Label"), 0.12, { TextTransparency = on and 0 or 1, TextStrokeTransparency = on and 0.75 or 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
end

function Motion:ghostDrop()
	local holder = self.ghost
	self.ghost = nil
	if not holder then
		return
	end
	local fades = {}
	for _, child in ipairs(holder:GetDescendants()) do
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
	if type(message) ~= "string" or message == "" then
		return
	end
	local playerGui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local deathGui = playerGui and playerGui:FindFirstChild("HorizonDeath")
	local notifyEvent = deathGui and deathGui:FindFirstChild("Notify")
	if notifyEvent and notifyEvent:IsA("BindableEvent") then
		notifyEvent:Fire(message, "x")
		return
	end
	local UserInputService = game:GetService("UserInputService")
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local C = self.CONFIG
	if not self.toastFrame then
		local frame = new("Frame", {
			Name = "Toast",
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(200, 38),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 101,
		}, self.layer)
		local box = new("Frame", {
			Name = "Box",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = C.PanelColor,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 101,
		}, frame)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.18) }, box)
		local bars = {}
		for _, spec in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
			local ax = Vector2.new(spec[1], spec[2])
			local at = UDim2.new(spec[1], (spec[1] * 2 - 1) * 3, spec[2], (spec[2] * 2 - 1) * 3)
			table.insert(bars, new("Frame", { AnchorPoint = ax, Position = at, Size = UDim2.fromOffset(11, 2), BackgroundColor3 = C.Accent, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 103 }, frame))
			table.insert(bars, new("Frame", { AnchorPoint = ax, Position = at, Size = UDim2.fromOffset(2, 11), BackgroundColor3 = C.Accent, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 103 }, frame))
		end
		local icon = new("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 14, 0.5, 0),
			Size = UDim2.fromOffset(26, 26),
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ImageTransparency = 1,
			ZIndex = 102,
		}, frame)
		local label = new("TextLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 18, 0.5, 0),
			Size = UDim2.fromOffset(100, 30),
			BackgroundTransparency = 1,
			FontFace = Font.fromEnum(C.FontEnum),
			TextSize = math.floor(19 * C.FontScale + 0.5),
			TextColor3 = C.Text,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTransparency = 1,
			ZIndex = 102,
		}, frame)
		new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 1 }, label)
		local alpha = new("NumberValue", { Value = 0 }, frame)
		local stroke = label:FindFirstChildOfClass("UIStroke")
		alpha.Changed:Connect(function(a)
			box.BackgroundTransparency = 1 - 0.8 * a
			for _, bar in ipairs(bars) do
				bar.BackgroundTransparency = 1 - a
			end
			label.TextTransparency = 1 - a
			stroke.Transparency = 1 - 0.55 * a
			icon.ImageTransparency = 1 - a
		end)
		self.toastFrame = frame
		self.toastParts = { icon = icon, label = label, alpha = alpha, scale = new("UIScale", {}, frame), token = 0, text = nil }
	end
	local parts = self.toastParts
	local frame = self.toastFrame
	local sc = self.getScale()
	if touch then
		sc = math.max(sc, 0.72)
	end
	local top = 18 * sc
	if touch then
		top = math.max(top, game:GetService("GuiService"):GetGuiInset().Y + 6 * sc)
	end
	local lookGui = playerGui and playerGui:FindFirstChild("HorizonLookInfo")
	local lookBox = lookGui and lookGui:FindFirstChild("LookInfo")
	if lookBox and lookBox.Visible then
		top = math.max(top, lookBox.AbsolutePosition.Y + lookBox.AbsoluteSize.Y + 10 * sc - self.layer.AbsolutePosition.Y)
	end
	local item = self.ITEMS[id]
	local again = frame.Visible and parts.text == message and parts.alpha.Value > 0.5
	parts.text = message
	if not again then
		local image = item and item.Image or ""
		parts.label.Text = message
		parts.icon.Image = image
		parts.icon.Visible = image ~= ""
		local iconW = image ~= "" and 34 or 0
		local maxW = math.max(160, self.layer.AbsoluteSize.X * 0.86 / sc - 36 - iconW)
		local size = game:GetService("TextService"):GetTextSize(message, parts.label.TextSize, C.FontEnum, Vector2.new(maxW, 1000))
		local w, h = math.ceil(size.X) + 4, math.ceil(size.Y)
		parts.label.Position = UDim2.new(0, 18 + iconW, 0.5, 0)
		parts.label.Size = UDim2.fromOffset(w, h)
		frame.Size = UDim2.fromOffset(36 + iconW + w, math.max(h, 26) + 14)
	end
	parts.token += 1
	local token = parts.token
	frame.Visible = true
	if again then
		parts.scale.Scale = sc * 1.07
		tween(parts.scale, 0.25, { Scale = sc }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	else
		frame.Position = UDim2.new(0.5, 0, 0, top - 12 * sc)
		parts.scale.Scale = sc * 0.92
		parts.alpha.Value = math.min(parts.alpha.Value, 0.3)
		tween(parts.alpha, 0.3, { Value = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		tween(parts.scale, 0.35, { Scale = sc }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		tween(frame, 0.4, { Position = UDim2.new(0.5, 0, 0, top) })
	end
	task.delay(2.6, function()
		if token ~= parts.token then
			return
		end
		tween(frame, 0.3, { Position = UDim2.new(0.5, 0, 0, top - 8 * sc) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		local out = tween(parts.alpha, 0.3, { Value = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		out.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and token == parts.token then
				frame.Visible = false
				parts.text = nil
			end
		end)
	end)
end

function Motion:thinBar(button, name, y)
	local track = new("Frame", {
		Name = name,
		Position = y,
		Size = UDim2.new(1, -16, 0, 4),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.41,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
	}, button)
	new("UICorner", { CornerRadius = UDim.new(0, 3) }, track)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 1),
		PaddingBottom = UDim.new(0, 1),
		PaddingLeft = UDim.new(0, 1),
		PaddingRight = UDim.new(0, 1),
	}, track)
	local fill = new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = self.CONFIG.Accent,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, track)
	new("UICorner", { CornerRadius = UDim.new(0, 2) }, fill)
	return track, fill
end

function Motion:durBar(button)
	local track, fill = self:thinBar(button, "DurabilityBar", UDim2.new(0, 8, 1, -9))
	track.Size = UDim2.new(1, -16, 0, 3)
	track.BackgroundTransparency = 0.55
	track:FindFirstChildOfClass("UIPadding"):Destroy()
	track:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	fill:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	return track, fill
end

function Motion:selectParts(ui, radius)
	local fill = new("Frame", {
		Name = "SelectFill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = self.CONFIG.Text,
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
	ui.Border = new("UIStroke", { Color = self.CONFIG.Text, Thickness = 1, Transparency = 1 }, ring)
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

function Motion:fadeBar(bar)
	if bar.Dur.Visible then
		bar.Dur.BackgroundTransparency = 1
		bar.DurFill.BackgroundTransparency = 1
		tween(bar.Dur, 0.2, { BackgroundTransparency = 0.55 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		tween(bar.DurFill, 0.2, { BackgroundTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	end
end

function Motion:equipLook(slot)
	slot.AnchorPoint = Vector2.new(0.5, 0.5)
	slot.Position = UDim2.fromScale(0.5, 0.5)
	local fade = new("Frame", {
		Name = "EquipFade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = self.CONFIG.Text,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, slot)
	new("UICorner", { CornerRadius = UDim.new(0, 4) }, fade)
	new("UIGradient", {
		Rotation = -90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.65),
			NumberSequenceKeypoint.new(0.75, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, fade)
	return fade, new("UIScale", {}, slot)
end

function Motion:setEquipped(ui, on)
	if ui.Equipped == on then
		return
	end
	ui.Equipped = on
	tween(ui.Fade, 0.12, { BackgroundTransparency = on and 0 or 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	tween(ui.Scale, 0.12, { Scale = on and 1.05 or 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

function Motion:fadeText(label, text)
	self.textFades = self.textFades or {}
	local st = self.textFades[label]
	if not st then
		st = { shown = label.Text }
		self.textFades[label] = st
	end
	if st.shown == text then
		return
	end
	local wasEmpty = st.shown == ""
	st.shown = text
	if text ~= "" then
		label.Text = text
		if wasEmpty then
			if st.tween then
				st.tween:Cancel()
			else
				label.TextTransparency = 1
			end
			st.tween = tween(label, 0.15, { TextTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		end
		return
	end
	if st.tween then
		st.tween:Cancel()
	end
	local t = TweenService:Create(label, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { TextTransparency = 1 })
	st.tween = t
	t.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and st.shown == "" then
			label.Text = ""
			label.TextTransparency = 0
			st.tween = nil
		end
	end)
	t:Play()
end

function Motion:edgeFade(group, strips, isShown)
	local gradient = new("UIGradient", {}, group)
	local leftEdge = new("NumberValue", { Value = 0 }, group)
	local rightEdge = new("NumberValue", { Value = 0 }, group)
	local function draw()
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, leftEdge.Value),
			NumberSequenceKeypoint.new(0.22, 0),
			NumberSequenceKeypoint.new(0.78, 0),
			NumberSequenceKeypoint.new(1, rightEdge.Value),
		})
	end
	leftEdge.Changed:Connect(draw)
	rightEdge.Changed:Connect(draw)
	draw()
	local state = {}
	local function target(value, on)
		if state[value] == on then
			return
		end
		state[value] = on
		if isShown() then
			tween(value, 0.18, { Value = on and 1 or 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		else
			value.Value = on and 1 or 0
		end
	end
	local function update()
		for _, strip in pairs(strips) do
			if strip.Visible then
				local x = strip.CanvasPosition.X
				target(leftEdge, x > 1)
				target(rightEdge, x + strip.AbsoluteWindowSize.X < strip.AbsoluteCanvasSize.X - 1)
			end
		end
	end
	for _, strip in pairs(strips) do
		for _, property in ipairs({ "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize", "Visible" }) do
			strip:GetPropertyChangedSignal(property):Connect(update)
		end
	end
	task.defer(update)
end

local FADE_CLASSES = { TextLabel = true, TextButton = true, ImageLabel = true, ImageButton = true, Frame = true }
function Motion.paintEdgeFade(root, vertical, A, B, ramp)
	local start = vertical and root.AbsolutePosition.Y or root.AbsolutePosition.X
	local window = vertical and root.AbsoluteWindowSize.Y or root.AbsoluteWindowSize.X
	if window <= 0 then
		return
	end
	local function g(t)
		t = math.clamp(t, 0, 1)
		if t < ramp then
			return A * (1 - t / ramp)
		elseif t > 1 - ramp then
			return B * (t - (1 - ramp)) / ramp
		end
		return 0
	end
	for _, object in ipairs(root:GetDescendants()) do
		if FADE_CLASSES[object.ClassName] and not (object.ClassName == "Frame" and object.BackgroundTransparency >= 1) then
			local own = object:FindFirstChildOfClass("UIGradient")
			if not own or own.Name == "EdgeFade" then
				local a = vertical and object.AbsolutePosition.Y or object.AbsolutePosition.X
				local w = vertical and object.AbsoluteSize.Y or object.AbsoluteSize.X
				local ta, tb = (a - start) / window, (a + w - start) / window
				if (A == 0 or ta >= ramp) and (B == 0 or tb <= 1 - ramp) or w <= 0 then
					if own then
						own:Destroy()
					end
				else
					local points = { 0, 1 }
					for _, edge in ipairs({ 0, ramp, 1 - ramp, 1 }) do
						local u = (edge - ta) / (tb - ta)
						if u > 0.001 and u < 0.999 then
							table.insert(points, u)
						end
					end
					table.sort(points)
					local keys = {}
					for _, u in ipairs(points) do
						table.insert(keys, NumberSequenceKeypoint.new(u, g(ta + (tb - ta) * u)))
					end
					if not own then
						own = new("UIGradient", { Name = "EdgeFade", Rotation = vertical and 90 or 0 }, object)
					end
					own.Transparency = NumberSequence.new(keys)
				end
			end
		end
	end
end

function Motion:edgeFadeItems(strips, isShown)
	local holder = new("Folder", { Name = "EdgeFadeValues" }, nil)
	local leftEdge = new("NumberValue", { Value = 0 }, holder)
	local rightEdge = new("NumberValue", { Value = 0 }, holder)
	local queued = false
	local function paint(strip)
		Motion.paintEdgeFade(strip, false, leftEdge.Value, rightEdge.Value, 0.22)
	end
	local function draw()
		queued = false
		for _, strip in pairs(strips) do
			if strip.Visible then
				paint(strip)
			end
		end
	end
	local function soon()
		if not queued then
			queued = true
			task.defer(draw)
		end
	end
	leftEdge.Changed:Connect(draw)
	rightEdge.Changed:Connect(draw)
	local state = {}
	local tweens = {}
	local lastStrip = nil
	local function target(value, on, instant)
		if state[value] == on and not instant then
			return
		end
		state[value] = on
		if tweens[value] then
			tweens[value]:Cancel()
			tweens[value] = nil
		end
		if isShown() and not instant then
			tweens[value] = tween(value, 0.18, { Value = on and 1 or 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		else
			value.Value = on and 1 or 0
		end
	end
	local function update()
		for _, strip in pairs(strips) do
			if strip.Visible then
				local instant = strip ~= lastStrip
				lastStrip = strip
				local x = strip.CanvasPosition.X
				target(leftEdge, x > 1, instant)
				target(rightEdge, x + strip.AbsoluteWindowSize.X < strip.AbsoluteCanvasSize.X - 1, instant)
			end
		end
		draw()
	end
	for _, strip in pairs(strips) do
		for _, property in ipairs({ "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize", "AbsolutePosition", "Visible" }) do
			strip:GetPropertyChangedSignal(property):Connect(update)
		end
		strip.DescendantAdded:Connect(soon)
	end
	task.defer(update)
	return soon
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

	local function canPut(area, i, id)
		return area ~= "st" or api.canPut(i, id)
	end

	local function moved(area, i, n)
		if pc.from ~= area then
			api.moved(pc.from, pc.fromIndex, area, i, n)
		end
	end

	local function placeOne(area, i, button)
		local list = api.list(area)
		local entry = list[i]
		if not canPut(area, i, cursor.id) then
			return
		end
		local cap = ITEMS[cursor.id].Stack or math.huge
		local st = area == "st" and motion.st.def
		if st and st.Cap and not (ITEMS[cursor.id].Tool or ITEMS[cursor.id].Durability or ITEMS[cursor.id].Wear) then
			cap = math.min(cap, st.Cap)
			if button == "left" and (not entry or entry.id == cursor.id) then
				for j = 0, motion.st.size do
					local k = j == 0 and i or j
					if cursor and not list[k] and canPut(area, k, cursor.id) then
						local put = math.min(cap, cursor.n)
						list[k] = { id = cursor.id, n = put, d = cursor.d }
						moved(area, k, put)
						setCursor(cursor.id, cursor.n - put, cursor.d)
					end
				end
				return
			end
			if button == "left" and cursor.n > cap then
				return
			end
		end
		if button == "left" then
			if entry and entry.id == cursor.id and not (ITEMS[cursor.id].Tool or ITEMS[cursor.id].Durability or ITEMS[cursor.id].Wear) then
				local put = math.min(cursor.n, cap - entry.n)
				if put <= 0 then
					return
				end
				moved(area, i, put)
				entry.n += put
				setCursor(cursor.id, cursor.n - put, cursor.d)
				return
			end
			if not entry and cursor.n > cap then
				moved(area, i, cap)
				list[i] = { id = cursor.id, n = cap, d = cursor.d }
				setCursor(cursor.id, cursor.n - cap, cursor.d)
				return
			end
			moved(area, i, cursor.n)
			if not entry then
				list[i] = cursor
				setCursor(nil)
			else
				list[i] = cursor
				pc.from, pc.fromIndex = area, i
				setCursor(entry.id, entry.n, entry.d)
			end
		else
			if not entry then
				list[i] = { id = cursor.id, n = 1, d = cursor.d }
			elseif entry.id == cursor.id and not (ITEMS[cursor.id].Tool or ITEMS[cursor.id].Durability or ITEMS[cursor.id].Wear) and entry.n < cap then
				entry.n += 1
			else
				return
			end
			moved(area, i, 1)
			setCursor(cursor.id, cursor.n - 1, cursor.d)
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
				if (not entry or (entry.id == cursor.id and not (ITEMS[cursor.id].Tool or ITEMS[cursor.id].Durability or ITEMS[cursor.id].Wear))) and canPut(s.area, i, cursor.id) then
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
				local put = math.min(per, math.min(ITEMS[cursor.id].Stack or math.huge, s.area == "st" and motion.st.def and motion.st.def.Cap or math.huge) - (entry and entry.n or 0))
				if put > 0 then
					if entry then
						entry.n += put
					else
						list[i] = { id = cursor.id, n = put, d = cursor.d }
					end
					moved(s.area, i, put)
					left -= put
				end
			end
			setCursor(cursor.id, left)
		end
		api.changed()
	end

	local function gather()
		for _, area in ipairs({ "st", "bp" }) do
			local list = api.list(area)
			for i, entry in pairs(list) do
				if entry and entry.id == cursor.id and not (ITEMS[cursor.id].Tool or ITEMS[cursor.id].Durability or ITEMS[cursor.id].Wear) then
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
				api.worn[slotName] = { id = cursor.id, n = 1, d = cursor.d }
				setCursor(cursor.id, cursor.n - 1)
			elseif cursor.n == 1 then
				api.worn[slotName] = { id = cursor.id, n = 1, d = cursor.d }
				setCursor(worn.id, worn.n, worn.d)
			end
		elseif worn then
			api.worn[slotName] = nil
			setCursor(worn.id, worn.n, worn.d)
			pc.eqDrag = slotName
		end
		api.changed()
		return true
	end

	function pc.holding()
		return cursor ~= nil
	end

	function pc.cursor()
		return cursor, pc.from, pc.fromIndex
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
		if target.area == "hb" and not cursor then
			if shift and button == "left" then
				api.toBackpack(target.i)
				return true
			end
			return button == "right"
		end
		local area = target.area
		local list = api.list(area)
		local i = target.i
		local entry = list[i]
		if shift and not cursor then
			if entry and api.quickMove(area, i) then
				return true
			end
			if entry and area == "bp" and ITEMS[entry.id].Wear then
				api.equip(i)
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
				pc.from, pc.fromIndex = area, i
				setCursor(entry.id, half, entry.d)
				api.changed()
			end
			return true
		end
		return false
	end

	function pc.click(area, i)
		if area == "st" and api.tapTakes() then
			return false
		end
		local list = api.list(area)
		local entry = list[i]
		if cursor or not entry then
			return true
		end
		updateMouse()
		list[i] = nil
		pc.from, pc.fromIndex = area, i
		setCursor(entry.id, entry.n, entry.d)
		lastPick, lastPickId = os.clock(), entry.id
		api.changed()
		return true
	end

	function pc.close()
		spread = nil
		pc.marks = {}
		if cursor then
			local id, n, d = cursor.id, cursor.n, cursor.d
			setCursor(nil)
			api.addItem(id, n, d)
			api.changed()
		end
	end

	api.dim.InputBegan:Connect(function(input)
		if not cursor or not api.isOpen() or not api.canDrop(pc.from) then
			return
		end
		updateMouse()
		if hoverTarget() or (api.over and api.over(mousePos)) then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			setCursor(nil)
			;(api.dropped or api.changed)()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			setCursor(cursor.id, cursor.n - 1, cursor.d)
			;(api.dropped or api.changed)()
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode ~= (require(game:GetService("ReplicatedStorage"):WaitForChild("HorizonSettings")).bind("Throw") or Enum.KeyCode.Q) or not api.isOpen() or cursor or UserInputService:GetFocusedTextBox() then
			return
		end
		updateMouse()
		local target = hoverTarget()
		if not target or target.equip then
			return
		end
		local list = api.list(target.area)
		local entry = list[target.i]
		if not entry or not api.canDrop(target.area) then
			return
		end
		local ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
		local n = ctrl and entry.n or 1
		entry.n -= n
		if entry.n <= 0 then
			list[target.i] = nil
		end
		;(api.dropped or api.changed)()
	end)

	UserInputService.InputBegan:Connect(function(input)
		local slot = ({ [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6 })[input.KeyCode]
		if not slot or not api.isOpen() or cursor or spread or not api.toHotbar or UserInputService:GetFocusedTextBox() then
			return
		end
		updateMouse()
		local target = hoverTarget()
		if target and (target.area == "bp" or target.area == "hb" or target.area == "st") and api.list(target.area)[target.i] and not (target.area == "hb" and target.i == slot) then
			api.toHotbar(target.area, target.i, slot)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if not pc.eqDrag or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		pc.eqDrag = nil
		if not cursor or not api.isOpen() then
			return
		end
		updateMouse()
		local target = hoverTarget()
		if target and target.area then
			placeOne(target.area, target.i, "left")
			api.changed()
		end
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
			elseif target.area and (not cursor or canPut(target.area, target.i, cursor.id)) then
				key = target.area .. target.i
			end
		end
		api.setHover(key)
		if spread and cursor and target and target.area == spread.area and not spread.set[target.i] then
			local entry = api.list(spread.area)[target.i]
			if (not entry or entry.id == cursor.id) and #spread.slots < cursor.n and canPut(spread.area, target.i, cursor.id) then
				spread.set[target.i] = true
				table.insert(spread.slots, target.i)
				pc.marks[spread.area .. target.i] = true
				api.refresh()
			end
		end
	end)

	return pc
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
	self:edgeFadeItems({ box.row }, function()
		return box.card.Visible
	end)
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

function Motion:askClear(queue, started)
	local items = {}
	for i, q in ipairs(queue) do
		local n = q.count
		if n > 0 then
			local item = self.ITEMS[q.id]
			table.insert(items, { image = item.Image, name = item.Name, n = n })
		end
	end
	if #items > 0 then
		self.clearBox.open("clear", {
			title = "Clear queue",
			sub = "Crafting",
			count = #items .. (#items == 1 and " item" or " items"),
			items = items,
			note = "Materials go back to your backpack.",
			yes = "Clear",
		})
	end
end

function Motion:freezer()
	local frozen = false
	local function freeze(on)
		frozen = on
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
					textProps = { TextTransparency = d:GetAttribute("SlotCount") and 0 or d.TextTransparency, TextStrokeTransparency = d.TextStrokeTransparency }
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

function Motion:info(label, text, area)
	self.textFades = self.textFades or {}
	local fade = self.textFades[label]
	local def = self.st and self.st.def
	if def and def.Hint and (text == "" or area == "st") then
		if fade and fade.tween then
			fade.tween:Cancel()
		end
		local input = game:GetService("UserInputService")
		label.Text = (input.TouchEnabled and not input.KeyboardEnabled and "Tap " or "Click ") .. def.Hint
		label.TextTransparency = 0.3
		self.textFades[label] = { shown = "", hint = true }
		return
	end
	if fade and fade.hint then
		label.Text = ""
		label.TextTransparency = 0
		fade.hint = nil
	end
	self:fadeText(label, text)
end

function Motion:slotParts(holder, slot, d, iconSize)
	slot.BackgroundColor3 = Color3.new(1, 1, 1)
	slot.BackgroundTransparency = 0.93
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, slot)
	local ring = new("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1 }, slot)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, ring)
	local outline = new("UIStroke", { Color = self.CONFIG.Accent, Thickness = 2, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	local icon = d.itemIcon(slot, iconSize or 52, UDim2.fromScale(0.5, 0.5))
	local count = d.text(slot, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -7, 1, -6),
		Size = UDim2.fromOffset(40, 18),
		TextSize = 26 / self.CONFIG.FontScale,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 2,
	})
	count:SetAttribute("SlotCount", true)
	local ui = { Holder = holder, Button = slot, Stroke = outline, Icon = icon, Count = count, Bar = d.makeBar(slot) }
	self:selectParts(ui, 8)
	return ui
end

function Motion:tableData(RECIPES, K)
	local Items = require(game:GetService("ReplicatedStorage"):WaitForChild("Inventory"):WaitForChild("Items"))
	K.TABLE_ORDER = Items.TABLE_ORDER
	K.TAB_TEXT = Items.TAB_TEXT
	K.ALL_CATS = {}
	for _, list in ipairs({ K.CATEGORY_ORDER, K.TABLE_ORDER }) do
		for _, name in ipairs(list) do
			table.insert(K.ALL_CATS, name)
		end
	end
	for _, name in ipairs(K.TABLE_ORDER) do
		RECIPES[name] = RECIPES[name] or {}
	end
end

function Motion:station(d)
	local motion = self
	local ITEMS = self.ITEMS
	local S = { items = {}, size = 0, slots = {}, def = nil, side = 60, cap = require(game:GetService("ReplicatedStorage"):WaitForChild("Inventory"):WaitForChild("Items")).STACK_MAX }
	self.st = S
	self.CONFIG.Station = S
	local group = new("Frame", { Name = "StationFade", BackgroundTransparency = 1, BorderSizePixel = 0 }, nil)
	local scroll = new("ScrollingFrame", {
		Name = "StationGrid",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, group)
	S.scroll = scroll
	local topEdge = new("NumberValue", { Value = 0 }, group)
	local bottomEdge = new("NumberValue", { Value = 0 }, group)
	local function draw()
		Motion.paintEdgeFade(scroll, true, topEdge.Value, bottomEdge.Value, 0.18)
	end
	topEdge.Changed:Connect(draw)
	bottomEdge.Changed:Connect(draw)
	local edgeState = {}
	local shown = {}
	local function applyEdges()
		local window = scroll.AbsoluteWindowSize.Y
		local top = scroll.AbsolutePosition.Y
		local first, last = S.slots[shown[1] or 0], S.slots[shown[#shown] or 0]
		local showTop, showBottom = false, false
		if first and last then
			showTop = first.Holder.AbsolutePosition.Y < top - 1
			showBottom = last.Holder.AbsolutePosition.Y + last.Holder.AbsoluteSize.Y > top + window + 1
		end
		for _, entry in ipairs({ { topEdge, showTop }, { bottomEdge, showBottom } }) do
			local value, on = entry[1], entry[2]
			if edgeState[value] ~= on then
				edgeState[value] = on
				if d.isOpen() then
					tween(value, 0.18, { Value = on and 1 or 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
				else
					value.Value = on and 1 or 0
				end
			end
		end
	end
	local queued = false
	function S.edges()
		applyEdges()
		draw()
		if queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			applyEdges()
			draw()
		end)
	end
	for _, property in ipairs({ "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize", "AbsolutePosition" }) do
		scroll:GetPropertyChangedSignal(property):Connect(S.edges)
	end

	local function slotFor(i)
		local ui = S.slots[i]
		if not ui then
			local holder = new("Frame", { Name = "StationSlot" .. i .. "Holder", BackgroundTransparency = 1 }, scroll)
			local button = d.textButton(holder, { Name = "StationSlot" .. i, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 })
			ui = motion:slotParts(holder, button, d)
			S.slots[i] = ui
			d.slotLookup[button] = { area = "st", i = i }
			d.bind(ui, i)
		end
		return ui
	end

	local function encode(list, size)
		local out = {}
		for i = 1, size do
			local e = list[i]
			if e then
				table.insert(out, { i = i, id = e.id, n = e.n, d = e.d })
			end
		end
		return out
	end
	local function decode(arr)
		local list = {}
		for _, e in ipairs(arr or {}) do
			if e.i and e.id and e.n and e.n > 0 then
				list[e.i] = { id = e.id, n = e.n, d = e.d }
			end
		end
		return list
	end
	local sent = ""
	local function signature()
		local parts = {}
		for i = 1, S.size do
			local e = S.items[i]
			if e then
				table.insert(parts, i .. ":" .. e.id .. ":" .. e.n .. ":" .. tostring(e.d))
			end
		end
		return table.concat(parts, ",")
	end
	local function fire(...)
		local def = S.def
		if def and def.Changed then
			def.Changed:Fire(...)
		end
	end

	function S.layout(slotSide)
		S.side = slotSide or S.side
		local def = S.def
		if not def then
			return
		end
		if def.Buttons then
			for i = 1, S.size do
				local ui = S.slots[i]
				if ui then
					ui.Holder.Size = UDim2.fromScale(1, 1)
				end
			end
			return
		end
		table.clear(shown)
		for i = 1, S.size do
			if not def.Compact or S.items[i] then
				table.insert(shown, i)
			end
		end
		local side = S.side
		for i, ui in ipairs(S.slots) do
			ui.Holder.Visible = false
		end
		for rank, i in ipairs(shown) do
			local ui = slotFor(i)
			local reserved = def.Reserved and def.Reserved.Slot == i
			local column = reserved and 5 or (rank - 1) % (def.Columns or 6)
			local row = reserved and 0 or math.floor((rank - 1) / (def.Columns or 6))
			ui.Holder.Position = UDim2.new(column / 6, 20 - column * 16 / 3, 0, row * (side + 8))
			ui.Holder.Size = UDim2.new(1 / 6, -40 / 3, 0, side)
			ui.Holder.Visible = true
		end
		scroll.CanvasSize = UDim2.fromOffset(0, math.max(math.ceil(#shown / 6) * (side + 8) - 8, 0))
		local rows = def.GridRows
		if rows then
			if def.GridH then
				rows = math.max(1, math.min(rows, math.floor((def.GridH + 8) / (side + 8))))
			end
			group.Size = UDim2.new(1, 0, 0, rows * (side + 8) - 8)
		end
		scroll.ScrollBarThickness = (def.ScrollBar and #shown > (rows or 99) * 6) and 3 or 0
		scroll.ScrollBarImageTransparency = 0.6
		S.edges()
	end

	function S.open(def)
		if S.def then
			if S.def.Changed ~= def.Changed then
				fire("closed")
			end
			S.detach()
		end
		for id, item in pairs(def.ItemDefs or {}) do
			if not ITEMS[id] then
				ITEMS[id] = item
			end
		end
		S.def = def
		S.size = def.Size or 0
		S.full = S.full or S.cap
		S.cap = def.Cap or S.full
		S.items = decode(def.Items)
		sent = signature()
		S.lastTap = nil
		if def.Buttons then
			group.Parent = nil
			for i, button in ipairs(def.Buttons) do
				local ui = S.slots[i]
				if ui then
					d.slotLookup[ui.Button] = nil
					ui.Holder:Destroy()
				end
				local holder = new("Frame", { Name = "StationSlot" .. i .. "Holder", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, button)
				local inner = d.textButton(holder, { Name = "StationSlot" .. i, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 })
				ui = motion:slotParts(holder, inner, d, def.IconSize)
				inner.BackgroundTransparency = 1
				S.slots[i] = ui
				d.slotLookup[inner] = { area = "st", i = i }
				d.bind(ui, i)
			end
		else
			for i = 1, S.size do
				slotFor(i)
			end
			group.Position = UDim2.fromOffset(0, def.GridY or 92)
			group.Size = UDim2.new(1, 0, 0, def.GridH or 400)
			group.Parent = def.Panel
			scroll.CanvasPosition = Vector2.zero
		end
		def.Panel.Visible = true
		def.Panel.Parent = d.panels
		d.craftPanel.Visible = false
		S.layout()
	end

	function S.detach()
		local def = S.def
		if not def then
			return
		end
		if def.Buttons then
			for i in ipairs(def.Buttons) do
				local ui = S.slots[i]
				if ui then
					d.slotLookup[ui.Button] = nil
					ui.Holder:Destroy()
					S.slots[i] = nil
				end
			end
		end
		group.Parent = nil
		def.Panel.Visible = false
		def.Panel.Parent = def.Home
		d.craftPanel.Visible = true
		S.def = nil
		S.items = {}
		S.size = 0
	end

	function S.set(arr, size)
		S.items = decode(arr)
		if size then
			S.size = size
		end
		sent = signature()
		S.layout()
		d.refresh()
	end

	function S.sync()
		if not S.def then
			return
		end
		if S.def.Wear then
			for i = 1, S.size do
				local e = S.items[i]
				if e and e.n > 1 then
					local extra = e.n - 1
					e.n = 1
					d.give(e.id, extra)
				end
			end
		elseif S.def.Put ~= "none" and not S.def.Cap then
			for i = 1, S.size do
				local e = S.items[i]
				if e and e.n > S.cap and not (ITEMS[e.id].Tool or ITEMS[e.id].Durability or ITEMS[e.id].Wear) then
					local extra = e.n - S.cap
					e.n = S.cap
					if not d.give(e.id, extra) then
						e.n += extra
					end
				end
			end
		end
		local now = signature()
		if now ~= sent then
			sent = now
			if S.def.Compact then
				S.layout()
			end
			fire("items", encode(S.items, S.size))
		end
	end

	function S.moved(fromArea, fromIndex, toArea, toIndex, amount)
		if S.def and not S.bulk and fromArea ~= toArea and (fromArea == "st" or toArea == "st") then
			fire("moved", fromArea, fromIndex, toArea, toIndex, amount)
		end
	end

	function S.canPut(index, id)
		local def = S.def
		if not def or not id or def.Put == "none" then
			return false
		end
		if def.Wear and ITEMS[id].Wear ~= def.Wear[index] then
			return false
		end
		if type(def.Put) == "table" and not def.Put[id] then
			return false
		end
		if def.Reserved and (index == def.Reserved.Slot) ~= (id == def.Reserved.Id) then
			return false
		end
		return true
	end

	function S.allow(fromArea, fromIndex, toArea, toIndex, silent)
		if not S.def or (fromArea ~= "st" and toArea ~= "st") then
			return true
		end
		local fromEntry = d.list(fromArea)[fromIndex]
		local toEntry = d.list(toArea)[toIndex]
		local ok = true
		if toArea == "st" and fromEntry and not S.canPut(toIndex, fromEntry.id) then
			ok = false
		elseif fromArea == "st" and toEntry and toEntry.id ~= (fromEntry and fromEntry.id) and not S.canPut(fromIndex, toEntry.id) then
			ok = false
		end
		if not ok and not silent and S.def.Refuse and S.def.Put ~= "none" then
			motion:toast(fromEntry and fromEntry.id, S.def.Refuse)
		end
		return ok
	end

	function S.canDrop(area)
		return not (area == "st" and S.def and S.def.NoDrop)
	end

	function S.quickMove(area, index, keep, instant)
		if not S.def or (area ~= "bp" and area ~= "st") then
			return false
		end
		local fromList = d.list(area)
		local entry = fromList[index]
		if not entry then
			return false
		end
		local toArea = area == "bp" and "st" or "bp"
		local id = entry.id
		if toArea == "st" and S.def.Put == "none" then
			return false
		end
		if toArea == "st" and not S.def.Wear and not S.canPut(S.def.Reserved and S.def.Reserved.Id == id and S.def.Reserved.Slot or 1, id) then
			if not instant and S.def.Refuse then
				motion:toast(id, S.def.Refuse)
			end
			return false
		end
		if not keep then
			motion:finishAll()
		end
		local toList, toSize = d.list(toArea), d.size(toArea)
		local fromAbs = d.centerOf(d.slotUi(area, index).Icon.Image)
		if toArea == "st" and S.def.Wear then
			local slot = nil
			for i, wear in ipairs(S.def.Wear) do
				if ITEMS[id].Wear == wear then
					slot = i
				end
			end
			if not slot then
				return false
			end
			local old = S.items[slot]
			if old then
				S.moved("st", slot, area, index, old.n)
			end
			S.items[slot] = { id = id, n = 1, d = entry.d }
			entry.n -= 1
			S.moved(area, index, "st", slot, 1)
			if not instant then
				local dst = d.slotUi("st", slot)
				d.flyInto(id, fromAbs, dst, dst.Icon.Image, true, false)
			end
			if entry.n <= 0 then
				fromList[index] = old
			elseif old then
				d.give(old.id, old.n)
			end
			d.unpick(area, index)
			return true
		end
		local moved = false
		local cap = math.min((toArea == "st" and not (ITEMS[id].Tool or ITEMS[id].Durability or ITEMS[id].Wear)) and S.cap or math.huge, ITEMS[id].Stack or math.huge)
		for _, toArea in ipairs(area == "st" and (ITEMS[id].Wear and { "bp", "hb" } or { "hb", "bp" }) or { toArea }) do
			local toList, toSize = d.list(toArea), d.size(toArea)
			if entry.n > 0 and not (ITEMS[id].Tool or ITEMS[id].Durability or ITEMS[id].Wear) then
				for i = 1, toSize do
					local target = toList[i]
					if target and target.id == id and target.n < cap and (toArea ~= "st" or S.canPut(i, id)) then
						local dst = d.slotUi(toArea, i)
						if not instant then
							dst.FrozenCount = dst.FrozenCount or dst.Count.Text
						end
						local put = math.min(entry.n, cap - target.n)
						target.n += put
						entry.n -= put
						if instant then
							dst.FrozenCount = nil
						else
							d.flyInto(id, fromAbs, dst, dst.Icon.Image, false, false)
						end
						S.moved(area, index, toArea, i, put)
						moved = true
						if entry.n <= 0 then
							break
						end
					end
				end
			end
		end
		for _, toArea in ipairs(area == "st" and (ITEMS[id].Wear and { "bp", "hb" } or { "hb", "bp" }) or { toArea }) do
			local toList, toSize = d.list(toArea), d.size(toArea)
			if entry.n > 0 then
				for i = 1, toSize do
					if not toList[i] and (toArea ~= "st" or S.canPut(i, id)) then
						local put = math.min(entry.n, cap)
						toList[i] = { id = id, n = put, d = entry.d }
						entry.n -= put
						if not instant then
							local dst = d.slotUi(toArea, i)
							d.flyInto(id, fromAbs, dst, dst.Icon.Image, true, false)
						end
						S.moved(area, index, toArea, i, put)
						moved = true
						if entry.n <= 0 then
							break
						end
					end
				end
			end
		end
		if entry.n <= 0 then
			fromList[index] = nil
		elseif not instant then
			motion:toast(id, toArea == "st" and (S.def.Full or "Storage is full") or S.def.BackpackFull or "Backpack is full")
		end
		d.unpick(area, index)
		return moved
	end

	function S.moveAll(area, onlyId)
		if not S.def then
			return
		end
		motion:finishAll()
		d.unpick()
		local left = false
		S.bulk = true
		for index = 1, d.size(area) do
			local entry = d.list(area)[index]
			if entry and (not onlyId or entry.id == onlyId) then
				S.quickMove(area, index, true, true)
				if d.list(area)[index] then
					left = true
				end
			end
		end
		S.bulk = false
		if left then
			motion:toast(nil, area == "st" and (S.def.BackpackFull or "Backpack is full") or (S.def.Full or "Storage is full"))
		end
		fire("all", area, onlyId)
		d.changed()
	end

	function S.tap(area, index, entry, pick)
		local def = S.def
		if not def or area == "hb" then
			return nil
		end
		if area == "st" and def.TapTakes then
			S.lastTap = nil
			if entry and S.quickMove("st", index) then
				return 2
			end
			return 1
		end
		local now = os.clock()
		local last = S.lastTap
		local double = last ~= nil and last.area == area and last.i == index and now - last.t < (def.DoubleTap or 0.35)
		S.lastTap = { area = area, i = index, t = now }
		if double and entry then
			S.lastTap = nil
			return S.quickMove(area, index) and 2 or 1
		end
		if area == "st" and def.Picks and not (pick and pick.area ~= "st") then
			S.lastPick = 0
			fire("picked", nil, index)
			return 1
		end
		return nil
	end

	function S.swipe(h, delta)
		return h.area == "st" and h.input.UserInputType == Enum.UserInputType.Touch and math.abs(delta.Y) > math.abs(delta.X) and scroll.AbsoluteCanvasSize.Y > scroll.AbsoluteWindowSize.Y + 1
	end

	function S.press(h)
		if h.area == "st" then
			h.canvas = scroll.CanvasPosition
		end
	end

	function S.lock(h)
		if h.area == "st" and h.canvas then
			scroll.ScrollingEnabled = false
			scroll.CanvasPosition = h.canvas
		end
	end

	function S.release()
		scroll.ScrollingEnabled = true
	end

	function S.refresh(render)
		if not S.def then
			return
		end
		for i = 1, S.size do
			local ui = S.slots[i]
			if ui then
				render(ui, "st", i)
			end
		end
		draw()
	end

	function S.closed()
		fire("closed")
	end

	function S.picked(area, index)
		if S.def and S.def.Picks then
			local key = area == "st" and index or 0
			if S.lastPick ~= key then
				S.lastPick = key
				fire("picked", area == "st" and index or nil)
			end
		end
	end

	local CONFIG = self.CONFIG
	local menu = new("ScreenGui", { Name = "HorizonTestMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9 }, self.playerGui)
	local toggle = new("TextButton", {
		Name = "Test",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		FontFace = Font.fromEnum(CONFIG.FontEnum),
		TextColor3 = CONFIG.Text,
		TextSize = 22,
		Text = "Test",
	}, menu)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, toggle)
	local list = new("Frame", {
		Name = "TestList",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 114, 0.5, 0),
		Size = UDim2.fromOffset(3 * 146, 4 * 42),
		BackgroundTransparency = 1,
		Visible = false,
	}, menu)
	new("UIGridLayout", {
		CellSize = UDim2.fromOffset(140, 36),
		CellPadding = UDim2.fromOffset(6, 6),
		FillDirection = Enum.FillDirection.Vertical,
		FillDirectionMaxCells = 4,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, list)
	toggle.Activated:Connect(function()
		list.Visible = not list.Visible
	end)
	local tableButton = new("TextButton", {
		Name = "CraftingTable",
		LayoutOrder = 16,
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		FontFace = Font.fromEnum(CONFIG.FontEnum),
		TextColor3 = CONFIG.Text,
		TextSize = 22,
		Text = "Crafting Table",
	}, list)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, tableButton)
	tableButton.Activated:Connect(function()
		d.openTable()
	end)
	list.ChildAdded:Connect(function(child)
		if child:IsA("TextButton") then
			child.Activated:Connect(function()
				list.Visible = false
			end)
		end
	end)

	local host = new("BindableEvent", { Name = "Station" }, d.gui)
	host.Event:Connect(function(cmd, a, b)
		if cmd == "open" and type(a) == "table" and a.Panel then
			d.open(a)
		elseif cmd == "close" then
			if S.def then
				d.close()
			end
		elseif cmd == "set" and S.def then
			S.set(a, b)
		elseif cmd == "take" and S.def then
			if S.quickMove("st", a) then
				d.changed()
			end
		elseif cmd == "takeId" and S.def then
			S.moveAll("st", a)
		elseif cmd == "all" and S.def then
			S.moveAll(a or "st")
		elseif cmd == "ask" and S.def then
			d.ask(a or "st")
		elseif cmd == "toast" then
			motion:toast(a, b)
		elseif cmd == "give" and type(a) == "string" and motion.ITEMS[a] then
			d.give(a, b or 1)
		elseif cmd == "table" then
			d.openTable()
		elseif cmd == "spend" and type(a) == "string" then
			fire("spent", a, d.spend(a, b or 1))
		end
	end)

	return S
end

return Motion
