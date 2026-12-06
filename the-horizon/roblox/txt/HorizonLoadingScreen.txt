local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SHOW_TEST_BUTTONS = true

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

	local lobbyScript = player:FindFirstChild("PlayerScripts")
	lobbyScript = lobbyScript and lobbyScript:FindFirstChild("HorizonLobbyUI")
	if lobbyScript and not lobbyScript.Enabled then
		for _, g in ipairs(playerGui:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled and g ~= back and g ~= front and g ~= top then
				g.Enabled = false
			end
		end
		lobbyScript.Enabled = true
	end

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
	local dimFrame = new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.66, BorderSizePixel = 0 }, bg)
	local vignettes = {}
	for _, rotation in ipairs({ 0, 90 }) do
		local vig = new("Frame", { Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BorderSizePixel = 0 }, bg)
		table.insert(vignettes, vig)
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
	local titleLine = line(stage, "Title", 0.5, UDim2.new(0.5, 0, 0.5, -45), { { "The Horizon", CONFIG.Cream } }, PATRICK, 84, 1.2, titleShade, "title")
	local tagLine = line(stage, "Tagline", 0.5, UDim2.new(0.5, 0, 0.5, 12), { { "Many islands. ", CONFIG.Cream, 0.1 }, { "One horizon.", CONFIG.Yellow } }, PATRICK, 21.6, 1.2, titleShade, "title")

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

	local function prepGlide(intro)
		local function info(holder)
			for _, c in ipairs(holder:GetChildren()) do
				if c:GetAttribute("Char") then
					return holder.AbsolutePosition + holder.AbsoluteSize / 2, math.min(c.TextSize, 100) * c.AbsoluteSize.Y / math.max(1, c.Size.Y.Offset)
				end
			end
		end
		local tc, tg = info(titleLine)
		local sc, sg = info(tagLine)
		if not (tc and sc) then
			return nil
		end
		local ok, home = pcall(function()
			return intro:Invoke({ tc = tc, tg = tg, sc = sc, sg = sg })
		end)
		if not ok or type(home) ~= "table" then
			return nil
		end
		local list = {}
		local function tw(inst, ti, props)
			table.insert(list, TweenService:Create(inst, ti, props))
		end
		local glideInfo = TweenInfo.new(1.1, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
		local a, sz = stage.AbsolutePosition, stage.AbsoluteSize
		local function move(holder, to, scale, delay, time)
			local u = new("UIScale", { Name = "Glide" }, holder)
			tw(holder, glideInfo, { Position = UDim2.fromScale((to.X - a.X) / sz.X, (to.Y - a.Y) / sz.Y) })
			tw(u, glideInfo, { Scale = scale })
			local out = TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay)
			for _, d in ipairs(holder:GetDescendants()) do
				if d:IsA("TextLabel") then
					tw(d, out, { TextTransparency = 1 })
				elseif d:IsA("UIShadow") then
					tw(d, out, { Transparency = 1 })
				end
			end
		end
		move(titleLine, home.tc, home.tg / math.max(1, tg), 0.5, 0.2)
		move(tagLine, home.sc, home.sg / math.max(1, sg), 0.22, 0.33)
		tw(forest, glideInfo, { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5) })
		tw(dimFrame, glideInfo, { BackgroundTransparency = 0.65 })
		for _, v in ipairs(vignettes) do
			tw(v, glideInfo, { BackgroundTransparency = 1 })
		end
		local gone = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 1.15)
		tw(forest, gone, { ImageTransparency = 1 })
		tw(bg, gone, { BackgroundTransparency = 1 })
		local dimGone = TweenService:Create(dimFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
		return function()
			local played = pcall(function()
				return intro:Invoke({ go = true })
			end)
			if not played then
				return false
			end
			zoom:Cancel()
			for _, t in ipairs(list) do
				t:Play()
			end
			task.wait(1.15)
			alive = false
			dimGone:Play()
			task.wait(0.35)
			back.Enabled = false
			front.Enabled = false
			top.Enabled = false
			running = false
			task.delay(2, function()
				back:Destroy()
				front:Destroy()
				top:Destroy()
			end)
			return true
		end
	end

	local function finish()
		local waited = os.clock()
		local lobbyScript = player:FindFirstChild("PlayerScripts")
		lobbyScript = lobbyScript and lobbyScript:FindFirstChild("HorizonLobbyUI")
		local lobbyGui = playerGui:FindFirstChild("HorizonLobby")
		while lobbyScript and lobbyScript.Enabled and not (lobbyGui and lobbyGui:FindFirstChild("Intro")) and os.clock() - waited < 8 do
			task.wait(0.1)
			lobbyGui = playerGui:FindFirstChild("HorizonLobby")
		end
		task.wait(math.max(0, 0.45 - (os.clock() - waited)))
		setLabel({ { "Ready", CONFIG.Cream, 0.1 } })
		local intro = lobbyGui and lobbyGui:FindFirstChild("Intro")
		local go = intro and prepGlide(intro)
		task.wait(0.35)
		fadeGroup("ui", 0.45)
		fadeGroup("flies", 1.2)
		task.wait(0.2)
		if go and go() then
			return
		end
		task.wait(0.15)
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

	local elapsed = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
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
