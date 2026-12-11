task.spawn(function()
	local Players = game:GetService("Players")
	local TweenService = game:GetService("TweenService")
	local TextService = game:GetService("TextService")
	local RunService = game:GetService("RunService")
	local GuiService = game:GetService("GuiService")
	local ContentProvider = game:GetService("ContentProvider")

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local CONFIG = {
		Cream = Color3.fromRGB(237, 232, 220),
		Yellow = Color3.fromRGB(233, 185, 73),
		Firefly = Color3.fromRGB(244, 227, 161),
		Background = "rbxassetid://101525946984041",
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
			Enabled = false,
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

		local cover = new("Frame", {
			Name = "IntroBlack",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 10,
		}, back)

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
		local credCanvas = new("Frame", { Name = "Canvas", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(1280, 720), BackgroundTransparency = 1 }, front)
		local credFit = new("UIScale", { Name = "Fit" }, credCanvas)
		local lob = { s = 1, w = 1280, top = 0, vp = Vector2.new(1280, 720) }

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
			local ls = math.max(math.min(safe.Y / 720, safe.X / 1280), 0.2)
			local lt = math.max(0, math.min(GuiService:GetGuiInset().Y + 6 - 84 * ls, safe.Y - 690 * ls))
			lob.s, lob.w, lob.top, lob.vp = ls, safe.X / ls, lt, safe
			credCanvas.Position = UDim2.fromOffset(safe.X / 2, lt + 360 * ls)
			credCanvas.Size = UDim2.fromOffset(safe.X / ls, 720)
			credFit.Scale = ls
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
			task.delay(1.2 + math.random() * d, cycle)
		end

		local titleShade = { 3, 14, 0.75 }
		local titleLine = line(stage, "Title", 0.5, UDim2.new(0.5, 0, 0.5, -45), { { "The Horizon", CONFIG.Cream } }, PATRICK, 84, 1.2, titleShade, "title")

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

		local credit = new("Frame", { Name = "Credit", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -15, 0, -10), Size = UDim2.fromOffset(0, 40) }, credCanvas)
		local credScale = new("UIScale", { Name = "Intro" }, credit)
		local credTile = new("ImageLabel", { Name = "Tile", Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Image = CONFIG.Tile, ScaleType = Enum.ScaleType.Fit, ImageTransparency = 1 }, credit)
		local credText, credW = {}, 0
		local function credRow(name, str, font, size, spacing, cy, transp)
			local row = new("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(50, cy), Size = UDim2.fromOffset(0, size) }, credit)
			local params = Instance.new("GetTextBoundsParams")
			params.Font = font
			params.Size = size
			params.Width = 4000
			local x = 0
			for ch in string.gmatch(str, ".") do
				params.Text = ch
				local w = TextService:GetTextBoundsAsync(params).X
				local l = new("TextLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w + 2, size), FontFace = font, TextSize = size, Text = ch, TextColor3 = CONFIG.Cream, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left }, row)
				table.insert(credText, { l, transp })
				x += w + spacing
			end
			row.Size = UDim2.fromOffset(x, size)
			credW = math.max(credW, x)
		end
		credRow("Quartz", "QUARTZ", OSWALD, 24, 4.4, 14.5, 0)
		credRow("Interactive", "INTERACTIVE", INTER, 9.6, 3, 32, 0.2)
		credit.Size = UDim2.fromOffset(50 + credW, 40)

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
			if not tc then
				return nil
			end
			local ok, home = pcall(function()
				return intro:Invoke({ tc = tc, tg = tg })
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
			fadeGroup("label", 0.45)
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

		local function hold(group)
			for _, item in ipairs(fades[group]) do
				item[3] = item[1][item[2]]
				item[1][item[2]] = 1
			end
		end
		local function show(group, delay, time)
			local ti = TweenInfo.new(time, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, delay)
			for _, item in ipairs(fades[group]) do
				if item[3] and item[1].Parent then
					TweenService:Create(item[1], ti, { [item[2]] = item[3] }):Play()
				end
			end
		end
		hold("title")
		hold("ui")
		hold("label")
		front.Enabled = true

		local preload = { forest, credTile }
		for _, c in ipairs(credText) do
			table.insert(preload, c[1])
		end
		for _, c in ipairs(titleLine:GetChildren()) do
			if c:IsA("TextLabel") then
				table.insert(preload, c)
			end
		end
		local loaded = false
		task.spawn(function()
			pcall(ContentProvider.PreloadAsync, ContentProvider, preload)
			loaded = true
		end)
		local w0 = os.clock()
		while os.clock() - w0 < 6 do
			local lg = playerGui:FindFirstChild("HorizonLobby")
			local lobbyOk = not (lobbyScript and lobbyScript.Enabled) or (lg and lg:FindFirstChild("Intro"))
			if (loaded or os.clock() - w0 > 3) and lobbyOk then
				break
			end
			task.wait(0.05)
		end
		task.wait()
		fit()

		local K0 = 2.7
		local cx = lob.w / 2
		local cy = 360 + (lob.vp.Y / 2 - lob.top - 360 * lob.s) / lob.s
		local function startPos(k)
			return UDim2.fromScale((cx + (50 + credW) / 2 * k) / lob.w, (cy - 20 * k) / 720)
		end
		credScale.Scale = K0 * 0.9
		credit.Position = startPos(K0 * 0.9)
		local pop = TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, 0.15)
		TweenService:Create(credScale, pop, { Scale = K0 }):Play()
		TweenService:Create(credit, pop, { Position = startPos(K0) }):Play()
		local fadeIn = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.15)
		TweenService:Create(credTile, fadeIn, { ImageTransparency = 0 }):Play()
		for _, c in ipairs(credText) do
			TweenService:Create(c[1], fadeIn, { TextTransparency = c[2] }):Play()
		end
		TweenService:Create(cover, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, 0.95), { BackgroundTransparency = 1 }):Play()
		show("title", 1.35, 0.7)
		show("ui", 1.6, 0.6)
		show("label", 1.6, 0.6)
		task.delay(1, function()
			local glideIn = TweenInfo.new(0.85, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
			TweenService:Create(credScale, glideIn, { Scale = 1 }):Play()
			TweenService:Create(credit, glideIn, { Position = UDim2.new(1, -15, 0, -10) }):Play()
		end)
		task.wait(2.25)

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

	task.spawn(run)
end)
task.spawn(function()
	local Players = game:GetService("Players")
	local ScriptContext = game:GetService("ScriptContext")
	local LogService = game:GetService("LogService")
	local RunService = game:GetService("RunService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local UserInputService = game:GetService("UserInputService")
	local GuiService = game:GetService("GuiService")
	local ContentProvider = game:GetService("ContentProvider")
	local ProximityPromptService = game:GetService("ProximityPromptService")
	local TweenService = game:GetService("TweenService")
	local Stats = game:GetService("Stats")
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local function hideTests(g)
		if g.Name == "HorizonTestMenu" and g:IsA("ScreenGui") then
			g.Enabled = false
			g:GetPropertyChangedSignal("Enabled"):Connect(function()
				if g.Enabled then
					g.Enabled = false
				end
			end)
		end
	end
	for _, g in ipairs(playerGui:GetChildren()) do
		hideTests(g)
	end
	playerGui.ChildAdded:Connect(hideTests)

	local owner
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		owner = ok and rank >= 254
	else
		owner = player.UserId == game.CreatorId
	end
	if not owner then
		return
	end

	local R = { entries = {}, index = {}, crumbs = {}, spikes = {}, images = nil, joined = os.clock(), fps = 0, frames = 0, frameClock = os.clock(), server = nil, tab = "All" }
	local CREAM = Color3.fromRGB(237, 232, 220)
	local PANEL = Color3.fromRGB(16, 21, 19)
	local YELLOW = Color3.fromRGB(233, 185, 73)
	local RED = Color3.fromRGB(196, 85, 63)
	local GREEN = Color3.fromRGB(127, 200, 107)
	local DARK = Color3.fromRGB(27, 26, 20)

	local function crumb(text)
		table.insert(R.crumbs, { t = os.time(), text = text })
		if #R.crumbs > 15 then
			table.remove(R.crumbs, 1)
		end
	end
	local function add(kind, source, message, trace)
		message = tostring(message or "")
		if message:find("CoreGui", 1, true) or message:find("[Roblox]", 1, true) then
			return
		end
		source = tostring(source or "client")
		local key = kind .. "|" .. source .. "|" .. message
		local e = R.index[key]
		if e then
			e.count += 1
			e.last = os.time()
		else
			e = { kind = kind, side = "client", source = source, message = message, trace = tostring(trace or ""), count = 1, first = os.time(), last = os.time(), after = R.crumbs[#R.crumbs] and R.crumbs[#R.crumbs].text or "" }
			R.index[key] = e
			table.insert(R.entries, e)
			if #R.entries > 60 then
				local old = table.remove(R.entries, 1)
				R.index[old.kind .. "|" .. old.source .. "|" .. old.message] = nil
			end
		end
		if R.refresh then
			R.refresh()
		end
	end
	for _, item in ipairs(LogService:GetLogHistory()) do
		if item.messageType == Enum.MessageType.MessageError then
			add("error", "client", item.message, "")
		elseif item.messageType == Enum.MessageType.MessageWarning then
			add("warning", "client", item.message, "")
		end
	end
	ScriptContext.Error:Connect(function(message, trace, script)
		add("error", script and script:GetFullName() or "client", message, trace)
	end)
	LogService.MessageOut:Connect(function(message, messageType)
		if messageType == Enum.MessageType.MessageWarning then
			add("warning", "client", message, "")
		end
	end)

	local function hookButton(b)
		if b:IsA("GuiButton") and not (R.gui and b:IsDescendantOf(R.gui)) then
			b.Activated:Connect(function()
				local sg = b:FindFirstAncestorWhichIsA("ScreenGui")
				local label = b:IsA("TextButton") and b.Text ~= "" and (" \"" .. b.Text:sub(1, 24) .. "\"") or ""
				crumb("tapped " .. (sg and sg.Name or "?") .. "." .. b.Name .. label)
			end)
		end
	end
	for _, d in ipairs(playerGui:GetDescendants()) do
		hookButton(d)
	end
	playerGui.DescendantAdded:Connect(hookButton)
	ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
		if who == player then
			crumb("prompt " .. prompt.ActionText .. " " .. prompt.ObjectText)
		end
	end)
	local function watchCharacter(character)
		crumb("spawned")
		character.ChildAdded:Connect(function(c)
			if c:IsA("Tool") then
				crumb("equipped " .. c.Name)
			end
		end)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			humanoid.Died:Connect(function()
				crumb("died")
			end)
		end
	end
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
	player.CharacterAdded:Connect(watchCharacter)

	RunService.Heartbeat:Connect(function(dt)
		R.frames += 1
		local now = os.clock()
		if now - R.frameClock >= 1 then
			R.fps = math.floor(R.frames / (now - R.frameClock) + 0.5)
			R.frames = 0
			R.frameClock = now
		end
		if dt > 0.1 and now - R.joined > 15 then
			table.insert(R.spikes, { t = os.time(), dt = dt, after = R.crumbs[#R.crumbs] and R.crumbs[#R.crumbs].text or "" })
			if #R.spikes > 10 then
				table.remove(R.spikes, 1)
			end
		end
	end)

	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do
			o[k] = v
		end
		o.Parent = parent
		return o
	end
	local function corner(o, r)
		new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
	end
	local function text(parent, props)
		local t = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.PatrickHand, TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left, TextSize = 18 }, parent)
		for k, v in pairs(props) do
			t[k] = v
		end
		return t
	end
	local function button(parent, props, label, size)
		local b = new("TextButton", { AutoButtonColor = false, BorderSizePixel = 0, Font = Enum.Font.PatrickHand, Text = label, TextSize = size or 21, TextColor3 = CREAM }, parent)
		for k, v in pairs(props) do
			b[k] = v
		end
		corner(b, 10)
		return b
	end

	local gui = new("ScreenGui", { Name = "HorizonErrors", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	R.gui = gui
	local stage = new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(896, 414), BackgroundTransparency = 1 }, gui)
	local scale = new("UIScale", {}, stage)
	local function fit()
		local s = gui.AbsoluteSize
		scale.Scale = math.max(0.3, math.min(s.X / 896, s.Y / 414))
		stage.Size = UDim2.fromOffset(s.X / scale.Scale, s.Y / scale.Scale)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	local open = button(stage, { Name = "ErrorsButton", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(110, 36), BackgroundColor3 = PANEL, BackgroundTransparency = 0.15, TextXAlignment = Enum.TextXAlignment.Left }, "   Errors", 22)
	corner(open, 12)
	local badge = new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(24, 20), BackgroundColor3 = RED, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), Text = "0", Visible = false }, open)
	corner(badge, 10)

	local dim = new("TextButton", { Name = "Dim", AutoButtonColor = false, Text = "", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 11, 6), BackgroundTransparency = 0.45, Visible = false, ZIndex = 5, Modal = true }, stage)
	local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 300), BackgroundColor3 = PANEL, BackgroundTransparency = 0.08, Visible = false, ZIndex = 6, Active = true }, stage)
	corner(panel, 14)
	local title = text(panel, { Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(120, 34), TextSize = 32, Text = "Errors", ZIndex = 7 })
	local pill = new("TextLabel", { Position = UDim2.fromOffset(112, 17), Size = UDim2.fromOffset(150, 24), BackgroundColor3 = RED, Font = Enum.Font.PatrickHand, TextSize = 17, TextColor3 = Color3.new(1, 1, 1), ZIndex = 7 }, panel)
	corner(pill, 12)
	local close = button(panel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, ZIndex = 7 }, "X", 20)
	corner(close, 16)

	local listView = new("Frame", { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), BackgroundTransparency = 1, ZIndex = 6 }, panel)
	local tabs = {}
	for i, name in ipairs({ "All", "Errors", "Warnings" }) do
		local t = button(listView, { Position = UDim2.fromOffset(16 + (i - 1) * 104, 0), Size = UDim2.fromOffset(98, 26), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, ZIndex = 7 }, name, 17)
		corner(t, 9)
		tabs[name] = t
		t.Activated:Connect(function()
			R.tab = name
			R.refresh()
		end)
	end
	local scroll = new("ScrollingFrame", { Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 1, -92), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = CREAM, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 7 }, listView)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	local okView = new("Frame", { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -100), BackgroundTransparency = 1, Visible = false, ZIndex = 7 }, listView)
	local check = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(54, 54), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 28, TextColor3 = GREEN, Text = "✓", ZIndex = 8 }, okView)
	corner(check, 27)
	new("UIStroke", { Color = GREEN, Thickness = 3 }, check)
	text(okView, { Position = UDim2.new(0, 0, 0, 66), Size = UDim2.new(1, 0, 0, 30), TextSize = 28, Text = "No errors", TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 8 })
	local okSub = text(okView, { Position = UDim2.new(0, 0, 0, 96), Size = UDim2.new(1, 0, 0, 22), TextSize = 17, TextTransparency = 0.4, Text = "Checked client + server", TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 8 })
	local clear = button(listView, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -14), Size = UDim2.fromOffset(110, 40), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, ZIndex = 7 }, "Clear")
	local copy = button(listView, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -14), Size = UDim2.new(1, -150, 0, 40), BackgroundColor3 = YELLOW, TextColor3 = DARK, ZIndex = 7 }, "Copy all")

	local copyView = new("Frame", { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50), BackgroundTransparency = 1, Visible = false, ZIndex = 6 }, panel)
	text(copyView, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 22), TextSize = 17, TextTransparency = 0.35, Text = "Everything is selected. Tap Copy in the bubble, then paste it to Claude.", ZIndex = 7 })
	local box = new("TextBox", { Position = UDim2.fromOffset(16, 28), Size = UDim2.new(1, -32, 1, -88), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.65, Font = Enum.Font.Code, TextSize = 12, TextColor3 = CREAM, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, MultiLine = true, ClearTextOnFocus = false, ClipsDescendants = true, Text = "", ZIndex = 7 }, copyView)
	corner(box, 9)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6) }, box)
	local done = button(copyView, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -32, 0, 40), BackgroundColor3 = YELLOW, TextColor3 = DARK, ZIndex = 7 }, "Done")

	local toast = text(stage, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(300, 30), TextSize = 26, TextColor3 = Color3.new(1, 1, 1), Text = "Ready, tap Copy", TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 9 })
	local toastShadow = new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 1 }, toast)

	local function ago(t)
		local d = os.time() - t
		if d < 60 then
			return d .. "s ago"
		elseif d < 3600 then
			return math.floor(d / 60) .. "m ago"
		end
		return math.floor(d / 3600) .. "h ago"
	end
	local function shortSource(e)
		local s = e.source:gsub("^Players%.[^%.]+%.PlayerGui%.", ""):gsub("^Players%.[^%.]+%.PlayerScripts%.", ""):gsub("^ServerScriptService%.", "")
		local line = e.trace:match(":(%d+)")
		return (e.side == "server" and "Server · " or "Client · ") .. s .. (line and (" : " .. line) or "")
	end
	local function all()
		local out = {}
		for _, e in ipairs(R.entries) do
			table.insert(out, e)
		end
		if R.server then
			for _, e in ipairs(R.server.entries) do
				table.insert(out, e)
			end
		end
		if R.images and #R.images > 0 then
			table.insert(out, { kind = "warning", side = "client", source = "Images", message = #R.images .. " images failed to load", trace = "", count = 1, first = os.time(), last = os.time() })
		end
		table.sort(out, function(a, b)
			return a.last > b.last
		end)
		return out
	end
	local function counts(list)
		local e, w = 0, 0
		for _, x in ipairs(list) do
			if x.kind == "error" then
				e += 1
			else
				w += 1
			end
		end
		return e, w
	end

	function R.refresh()
		local list = all()
		local e, w = counts(list)
		badge.Text = tostring(e + w)
		badge.Visible = e + w > 0
		open.Size = UDim2.fromOffset(e + w > 0 and 118 or 96, 36)
		if not panel.Visible then
			return
		end
		pill.Text = e + w == 0 and "All good" or (e .. (e == 1 and " error" or " errors") .. " · " .. w .. (w == 1 and " warning" or " warnings"))
		pill.BackgroundColor3 = e + w == 0 and GREEN or RED
		pill.BackgroundTransparency = e + w == 0 and 0.8 or 0
		pill.TextColor3 = e + w == 0 and Color3.fromRGB(159, 220, 140) or Color3.new(1, 1, 1)
		pill.Size = UDim2.fromOffset(game:GetService("TextService"):GetTextSize(pill.Text, 17, Enum.Font.PatrickHand, Vector2.new(400, 30)).X + 22, 24)
		for name, t in pairs(tabs) do
			local n = name == "All" and e + w or name == "Errors" and e or w
			t.Text = name .. " " .. n
			t.BackgroundColor3 = R.tab == name and YELLOW or Color3.new(1, 1, 1)
			t.BackgroundTransparency = R.tab == name and 0 or 0.93
			t.TextColor3 = R.tab == name and DARK or CREAM
			t.Visible = e + w > 0
		end
		for _, c in ipairs(scroll:GetChildren()) do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		scroll.Visible = e + w > 0
		okView.Visible = e + w == 0
		okSub.Text = R.images and "Checked client + server, all images loaded" or "Checked client + server"
		copy.BackgroundTransparency = e + w == 0 and 0.55 or 0
		for i, x in ipairs(list) do
			if R.tab == "All" or (R.tab == "Errors" and x.kind == "error") or (R.tab == "Warnings" and x.kind ~= "error") then
				local row = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, -6, 0, 48), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.96, ZIndex = 8 }, scroll)
				corner(row, 9)
				local dot = new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = x.kind == "error" and RED or YELLOW, ZIndex = 9 }, row)
				corner(dot, 5)
				text(row, { Position = UDim2.fromOffset(28, 4), Size = UDim2.new(1, -110, 0, 18), TextSize = 16, TextTransparency = 0.45, Text = shortSource(x), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 9 })
				text(row, { Position = UDim2.fromOffset(28, 23), Size = UDim2.new(1, -38, 0, 20), TextSize = 18, Text = x.message, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 9 })
				text(row, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4), Size = UDim2.fromOffset(80, 18), TextSize = 14, TextTransparency = 0.55, Text = (x.count > 1 and ("×" .. x.count .. "  ") or "") .. ago(x.last), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9 })
			end
		end
	end

	local function pullServer()
		local remote = ReplicatedStorage:FindFirstChild("HorizonErrorReport")
		if remote then
			local ok, data = pcall(remote.InvokeServer, remote)
			if ok and type(data) == "table" then
				R.server = data
			end
		end
	end
	local function checkImages()
		local ids, seen = {}, {}
		for _, d in ipairs(playerGui:GetDescendants()) do
			if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" and not seen[d.Image] and #ids < 400 then
				seen[d.Image] = true
				table.insert(ids, d.Image)
			end
		end
		local failed = {}
		pcall(function()
			ContentProvider:PreloadAsync(ids, function(id, status)
				if status == Enum.AssetFetchStatus.Failure then
					table.insert(failed, id)
				end
			end)
		end)
		R.images = failed
	end

	local function round(v)
		return math.floor(v + 0.5)
	end
	local function buildReport()
		local L = {}
		local function line(s)
			table.insert(L, s)
		end
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.zero
		local inset = GuiService:GetGuiInset()
		local safe = gui.AbsoluteSize
		line("[Horizon report] egg v" .. game.PlaceVersion .. " · " .. os.date("!%Y-%m-%d %H:%M UTC"))
		line("Device: touch=" .. tostring(UserInputService.TouchEnabled) .. " keyboard=" .. tostring(UserInputService.KeyboardEnabled) .. " gamepad=" .. tostring(UserInputService.GamepadEnabled) .. " viewport=" .. round(vp.X) .. "x" .. round(vp.Y) .. " safe=" .. round(safe.X) .. "x" .. round(safe.Y) .. " safePos=" .. round(gui.AbsolutePosition.X) .. "," .. round(gui.AbsolutePosition.Y) .. " topInset=" .. round(inset.Y))
		local ping = 0
		pcall(function()
			ping = round(player:GetNetworkPing() * 1000)
		end)
		line("Client: fps " .. R.fps .. " · ping " .. ping .. "ms · memory " .. round(Stats:GetTotalMemoryUsageMb()) .. "MB · in game " .. round(os.clock() - R.joined) .. "s")
		local h = R.server and R.server.health
		if h then
			line("Server: fps " .. h.fps .. " · players " .. h.players .. " · npcs " .. h.npcs .. (h.kinds and (" (" .. h.kinds .. ")") or "") .. " · lag spikes " .. h.spikes .. " · uptime " .. h.uptime .. "s")
		else
			line("Server: no answer")
		end
		local seen, near, kinds = 0, 0, {}
		local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local function scanNpc(parent, depth)
			for _, child in ipairs(parent:GetChildren()) do
				if child:IsA("Model") then
					if not Players:GetPlayerFromCharacter(child) and (child:FindFirstChildOfClass("Humanoid") or child:GetAttribute("AnimalId") ~= nil) then
						seen += 1
						kinds[child.Name] = (kinds[child.Name] or 0) + 1
						local ok, pivot = pcall(child.GetPivot, child)
						if ok and myRoot and (pivot.Position - myRoot.Position).Magnitude < 300 then
							near += 1
						end
					end
				elseif child:IsA("Folder") and depth < 2 then
					scanNpc(child, depth + 1)
				end
			end
		end
		scanNpc(workspace, 0)
		local kindList = {}
		for k, v in pairs(kinds) do
			table.insert(kindList, k .. " " .. v)
		end
		table.sort(kindList)
		line("On your screen: npcs " .. seen .. " (" .. near .. " within 300 studs) · streaming " .. tostring(workspace.StreamingEnabled) .. (#kindList > 0 and (" · " .. table.concat(kindList, ", ", 1, math.min(#kindList, 12))) or ""))
		local list = all()
		local e, w = counts(list)
		line("")
		line("ERRORS (" .. e .. ") / WARNINGS (" .. w .. "):")
		for _, x in ipairs(list) do
			line((x.kind == "error" and "ERROR " or "WARN ") .. "[" .. x.side .. "] " .. x.source .. (x.count > 1 and (" ×" .. x.count) or "") .. " (" .. ago(x.last) .. ")")
			line("  " .. x.message)
			if x.trace ~= "" then
				line("  trace: " .. x.trace:gsub("\n+$", ""):gsub("\n", " | "))
			end
			if x.after and x.after ~= "" then
				line("  after: " .. x.after)
			end
		end
		if R.images and #R.images > 0 then
			line("")
			line("IMAGES FAILED (" .. #R.images .. "): " .. table.concat(R.images, ", ", 1, math.min(#R.images, 40)))
		end
		line("")
		line("LAG SPIKES (" .. #R.spikes .. "):")
		for _, s in ipairs(R.spikes) do
			line("  " .. string.format("%.2f", s.dt) .. "s " .. ago(s.t) .. " after: " .. s.after)
		end
		line("")
		line("LAST ACTIONS:")
		for _, c in ipairs(R.crumbs) do
			line("  " .. ago(c.t) .. " " .. c.text)
		end
		line("")
		local okS, Settings = pcall(function()
			return require(ReplicatedStorage:FindFirstChild("HorizonSettings"))
		end)
		if okS and type(Settings) == "table" then
			local parts = {}
			for k, v in pairs(Settings.values or {}) do
				table.insert(parts, tostring(k) .. "=" .. tostring(v))
			end
			table.sort(parts)
			line("SETTINGS: " .. table.concat(parts, " "))
			local lay = {}
			for k, v in pairs(Settings.layout or {}) do
				if type(v) == "table" then
					table.insert(lay, tostring(k) .. "(" .. tostring(v.x) .. "," .. tostring(v.y) .. "," .. tostring(v.size) .. ")")
				end
			end
			table.sort(lay)
			line("SAVED LAYOUT: " .. (#lay > 0 and table.concat(lay, " ") or "default"))
		end
		local where = {}
		for _, p in ipairs({ { "Jump", "HorizonMobileButtons", "Jump" }, { "Sprint", "HorizonMobileButtons", "Sprint" }, { "Crouch", "HorizonMobileButtons", "Crouch" }, { "Hotbar", "HorizonInventoryUI", "HotbarGroup" }, { "Bag", "HorizonInventoryUI", "HotbarGroup", "OpenInventory" }, { "Health", "HorizonSurvivalHUD", "SurvivalStats" }, { "Clock", "HorizonClockHUD", "Stage", "Clock" } }) do
			local o = playerGui:FindFirstChild(p[2])
			for i = 3, #p do
				o = o and o:FindFirstChild(p[i])
			end
			if o and o:IsA("GuiObject") then
				local a, s = o.AbsolutePosition, o.AbsoluteSize
				table.insert(where, p[1] .. " " .. round(a.X) .. "," .. round(a.Y) .. " " .. round(s.X) .. "x" .. round(s.Y) .. (o.Visible and "" or " hidden"))
			end
		end
		line("HUD ON SCREEN: " .. table.concat(where, " · "))
		local tools = {}
		local backpack = player:FindFirstChildOfClass("Backpack")
		for _, t in ipairs(backpack and backpack:GetChildren() or {}) do
			if t:IsA("Tool") then
				table.insert(tools, t.Name)
			end
		end
		local held = player.Character and player.Character:FindFirstChildOfClass("Tool")
		line("ITEMS: held=" .. (held and held.Name or "none") .. " backpack tools=" .. (#tools > 0 and table.concat(tools, ", ") or "none"))
		local attrs = {}
		for k, v in pairs(player:GetAttributes()) do
			table.insert(attrs, k .. "=" .. tostring(v))
		end
		table.sort(attrs)
		line("PLAYER ATTRS: " .. table.concat(attrs, " "))
		local s = table.concat(L, "\n")
		if #s > 16000 then
			s = s:sub(1, 16000) .. "\n...cut"
		end
		return s
	end

	local function showPanel(on)
		dim.Visible = on
		panel.Visible = on
		if on then
			listView.Visible = true
			copyView.Visible = false
			title.Text = "Errors"
			pill.Visible = true
			panel.Size = UDim2.fromOffset(460, 300)
			R.refresh()
			task.spawn(function()
				pullServer()
				R.refresh()
				checkImages()
				R.refresh()
			end)
		end
	end
	open.Activated:Connect(function()
		showPanel(not panel.Visible)
	end)
	close.Activated:Connect(function()
		showPanel(false)
	end)
	dim.Activated:Connect(function()
		showPanel(false)
	end)
	clear.Activated:Connect(function()
		R.entries = {}
		R.index = {}
		R.spikes = {}
		R.images = nil
		local remote = ReplicatedStorage:FindFirstChild("HorizonErrorReport")
		if remote then
			pcall(remote.InvokeServer, remote, "clear")
		end
		R.server = nil
		task.spawn(function()
			pullServer()
			R.refresh()
		end)
		R.refresh()
	end)
	copy.Activated:Connect(function()
		listView.Visible = false
		copyView.Visible = true
		title.Text = "Copy errors"
		pill.Visible = false
		panel.Size = UDim2.fromOffset(460, 320)
		box.Text = buildReport()
		task.defer(function()
			box:CaptureFocus()
			box.SelectionStart = 1
			box.CursorPosition = #box.Text + 1
		end)
		toast.TextTransparency = 0
		toastShadow.Transparency = 0.6
		task.delay(2.5, function()
			TweenService:Create(toast, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			TweenService:Create(toastShadow, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		end)
	end)
	done.Activated:Connect(function()
		box:ReleaseFocus()
		showPanel(true)
	end)

	gui.Parent = playerGui
	fit()
	R.refresh()
	while true do
		task.wait(15)
		if not panel.Visible then
			pullServer()
			R.refresh()
		end
	end
end)
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local SHOW_TEST_BUTTONS = false

local COLD_MAX = 10
local HOT_MIN = 28
local FREEZE_WARN = 0
local HEAT_WARN = 35

local CONFIG = {
	Cream = Color3.fromRGB(237, 232, 220),
	Blue = Color3.fromRGB(142, 201, 234),
	Orange = Color3.fromRGB(242, 146, 90),
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	Ascent = 1.042,
	CapHeight = 0.661,
	DesignWidth = 896,
	DesignHeight = 414,
	Right = 5,
	Top = 6,
	Line2Top = 34,
	TimeSize = 24,
	TempSize = 19,
	TextToIcon = 17,
	TimeIconDrop = 1,
	TempIconDrop = 3,
	TimeIconSlot = 32,
	WarnTime = 0.25,
	MessageTop = 3,
	MessageLineGap = -3,
	MessageShadow = 0.55,
	MessageShadowDrop = 1,
	MessageShadowBlur = 3,
	FreezeTop = Color3.fromRGB(255, 255, 255),
	FreezeBottom = Color3.fromRGB(142, 201, 234),
	HotTop = Color3.fromRGB(255, 214, 107),
	HotBottom = Color3.fromRGB(238, 123, 79),
	UpdateEvery = 0.5,
	Haze = "rbxassetid://124518107594960",
	HazeTransparency = 0.88,
	HazePadX = 15,
	HazePadY = 7.5,
	HazeTall = 1.9,
	TextInk = 0.72,
	IconInk = 0.55,
	Icons = {
		Sun = { Image = "rbxassetid://76346199364539", Size = 42 },
		Moon = { Image = "rbxassetid://110725796272024", Size = 42 },
		Cold = { Image = "rbxassetid://106049028984223", Size = 35 },
		Normal = { Image = "rbxassetid://78891740843126", Size = 35 },
		Hot = { Image = "rbxassetid://94030415428041", Size = 42 },
	},
	ColdGlow = "rbxassetid://72818275267853",
	HotGlow = "rbxassetid://103919958330946",
}

local testTemperature = 18

local function GetTemperature()
	local temperature = Players.LocalPlayer:GetAttribute("Temperature")
	if type(temperature) == "number" then
		return temperature
	end
	return testTemperature
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local FONT = Font.fromEnum(CONFIG.FontEnum)

for _, name in ipairs({ "HorizonClockHUD", "HorizonClockTest" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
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

local function ts(size)
	return math.floor(size * CONFIG.FontScale + 0.5)
end

local function textCenter(top, size)
	return top + (CONFIG.Ascent - CONFIG.CapHeight / 2) * size
end

local gui = new("ScreenGui", {
	Name = "HorizonClockHUD",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ClipToDeviceSafeArea = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 8,
}, playerGui)

local stage = new("Frame", {
	Name = "Stage",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(CONFIG.DesignWidth, CONFIG.DesignHeight),
	BackgroundTransparency = 1,
}, gui)
local stageScale = new("UIScale", {}, stage)

local function shadowFor(label)
	return new("UIShadow", {
		Mode = Enum.ApplyShadowMode.Text,
		Color = Color3.new(0, 0, 0),
		Offset = UDim2.fromOffset(0, CONFIG.MessageShadowDrop),
		BlurRadius = UDim.new(0, CONFIG.MessageShadowBlur),
		Transparency = 1,
	}, label)
end
local ICON_CENTER_X = CONFIG.Right + CONFIG.TimeIconSlot / 2

local clock = new("Frame", {
	Name = "Clock",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromOffset(260, 70),
	BackgroundTransparency = 1,
}, stage)

local clockScale = new("UIScale", {}, clock)

local function isTouch()
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function updateScale()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local sc = math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight)
	stageScale.Scale = sc
	stage.Size = UDim2.fromOffset(size.X / sc, size.Y / sc)
	local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
	local dx, dy, k = 0, 0, 1
	if mobile and isTouch() then
		dx = tonumber(mobile:GetAttribute("ClockX")) or 0
		dy = tonumber(mobile:GetAttribute("ClockY")) or 0
		k = (tonumber(mobile:GetAttribute("ClockSize")) or 100) / 100
	end
	clock.Position = UDim2.new(1, dx / sc, 0, dy / sc)
	clockScale.Scale = k
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateScale)
end)
local layoutWatch = { gui = nil, connection = nil }
local function watchLayout()
	local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
	if mobile ~= layoutWatch.gui then
		if layoutWatch.connection then
			layoutWatch.connection:Disconnect()
		end
		layoutWatch.gui = mobile
		layoutWatch.connection = mobile and mobile.AttributeChanged:Connect(function(attr)
			if attr:sub(1, 5) == "Clock" then
				updateScale()
			end
		end)
	end
	updateScale()
end
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "HorizonMobileButtons" then
		task.defer(watchLayout)
	end
end)
watchLayout()

local function hazeFor(name)
	return new("ImageLabel", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = CONFIG.Haze,
		ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = CONFIG.HazeTransparency,
		ZIndex = 0,
	}, clock)
end
local timeHaze = hazeFor("TimeHaze")
local tempHaze = hazeFor("TempHaze")

local timeLabel = new("TextLabel", {
	Name = "Time",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -(ICON_CENTER_X + CONFIG.TextToIcon), 0, CONFIG.Top),
	Size = UDim2.fromOffset(220, ts(CONFIG.TimeSize)),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(CONFIG.TimeSize),
	TextColor3 = CONFIG.Cream,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
}, clock)

local timeIcon = new("ImageLabel", {
	Name = "TimeIcon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -ICON_CENTER_X, 0, textCenter(CONFIG.Top, CONFIG.TimeSize) + CONFIG.TimeIconDrop),
	Size = UDim2.fromOffset(CONFIG.Icons.Sun.Size, CONFIG.Icons.Sun.Size),
	BackgroundTransparency = 1,
	ImageColor3 = Color3.new(1, 1, 1),
	ScaleType = Enum.ScaleType.Fit,
}, clock)

local tempLabel = new("TextLabel", {
	Name = "Temperature",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -(ICON_CENTER_X + CONFIG.TextToIcon), 0, CONFIG.Line2Top + CONFIG.TempIconDrop),
	Size = UDim2.fromOffset(220, ts(CONFIG.TempSize)),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(CONFIG.TempSize),
	TextColor3 = CONFIG.Cream,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
}, clock)

local tempHolder = new("Frame", {
	Name = "TempIcon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -ICON_CENTER_X, 0, textCenter(CONFIG.Line2Top, CONFIG.TempSize) + CONFIG.TempIconDrop),
	Size = UDim2.fromOffset(32, 32),
	BackgroundTransparency = 1,
}, clock)
local tempGlow = new("ImageLabel", {
	Name = "Glow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(25, 25),
	BackgroundTransparency = 1,
	ImageColor3 = Color3.new(1, 1, 1),
	ImageTransparency = 1,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 1,
}, tempHolder)
local tempIcon = new("ImageLabel", {
	Name = "Icon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(25, 25),
	BackgroundTransparency = 1,
	ImageColor3 = Color3.new(1, 1, 1),
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 2,
}, tempHolder)

local function placeHaze(haze, text, size, top, iconSize)
	local width = TextService:GetTextSize(text, ts(size), CONFIG.FontEnum, Vector2.new(1000, 100)).X
	local left = ICON_CENTER_X + CONFIG.TextToIcon + width
	local right = ICON_CENTER_X - iconSize * CONFIG.IconInk / 2
	local ink = math.max(size * CONFIG.TextInk, iconSize * CONFIG.IconInk)
	haze.Position = UDim2.new(1, -(left + right) / 2, 0, textCenter(top, size))
	haze.Size = UDim2.fromOffset(left - right + CONFIG.HazePadX * 2, ink * CONFIG.HazeTall + CONFIG.HazePadY * 2)
end

local message = new("Frame", {
	Name = "WarningMessage",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, CONFIG.MessageTop),
	Size = UDim2.fromOffset(600, 60),
	BackgroundTransparency = 1,
	Visible = false,
}, stage)
local slide = new("Frame", {
	Name = "Slide",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
}, message)
local messageTitle = new("TextLabel", {
	Name = "Title",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 0),
	Size = UDim2.new(1, 0, 0, ts(26)),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(26),
	TextColor3 = Color3.new(1, 1, 1),
	TextTransparency = 1,
	Text = "",
}, slide)
local messageTitleShadow = shadowFor(messageTitle)
local messageTitleGradient = new("UIGradient", { Rotation = 90 }, messageTitle)
local messageBody = new("TextLabel", {
	Name = "Body",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, ts(26) + CONFIG.MessageLineGap),
	Size = UDim2.new(1, 0, 0, ts(17)),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(17),
	TextColor3 = Color3.new(1, 1, 1),
	TextTransparency = 1,
	Text = "",
}, slide)
local messageBodyShadow = shadowFor(messageBody)

local messageAlpha = new("NumberValue", { Value = 0 }, message)
messageAlpha.Changed:Connect(function(a)
	messageTitle.TextTransparency = 1 - a
	messageBody.TextTransparency = 1 - a
	messageTitleShadow.Transparency = 1 - (1 - CONFIG.MessageShadow) * a
	messageBodyShadow.Transparency = 1 - (1 - CONFIG.MessageShadow) * a
end)

local DROP_FROM = -16
local LIFT_TO = -8
local function messageAt(dy)
	return UDim2.fromOffset(0, dy)
end

local messageSeq = 0
local messageTweens = {}
local function stopMessageTweens()
	for _, t in ipairs(messageTweens) do
		t:Cancel()
	end
	messageTweens = {}
end
local function messagePlay(object, info, goal)
	local t = TweenService:Create(object, info, goal)
	table.insert(messageTweens, t)
	t:Play()
	return t
end

local MESSAGES = {
	Freezing = { Title = "Freezing", Body = "Get to a fire or wear warmer clothes", Top = CONFIG.FreezeTop, Bottom = CONFIG.FreezeBottom },
	Overheating = { Title = "Overheating", Body = "Find shade or drink water", Top = CONFIG.HotTop, Bottom = CONFIG.HotBottom },
}

local function showMessage(kind)
	local data = MESSAGES[kind]
	if not data then
		return
	end
	messageSeq += 1
	stopMessageTweens()
	messageTitle.Text = data.Title
	messageTitleGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, data.Top),
		ColorSequenceKeypoint.new(0.15, data.Top),
		ColorSequenceKeypoint.new(0.8, data.Bottom),
		ColorSequenceKeypoint.new(1, data.Bottom),
	})
	messageBody.Text = data.Body
	message.Visible = true
	slide.Position = messageAt(DROP_FROM)
	messageAlpha.Value = 0
	local inInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	messagePlay(messageAlpha, inInfo, { Value = 1 })
	messagePlay(slide, inInfo, { Position = messageAt(0) })
end

local function hideMessage()
	if not message.Visible then
		return
	end
	messageSeq += 1
	local my = messageSeq
	stopMessageTweens()
	local outInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	messagePlay(messageAlpha, outInfo, { Value = 0 })
	messagePlay(slide, outInfo, { Position = messageAt(LIFT_TO) }).Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and my == messageSeq then
			message.Visible = false
		end
	end)
end

local function formatTime(clockTime)
	local totalMinutes = math.floor(clockTime * 60) % (24 * 60)
	local hour = math.floor(totalMinutes / 60)
	local minute = totalMinutes % 60
	local h12 = hour % 12
	if h12 == 0 then
		h12 = 12
	end
	return string.format("%d:%02d %s", h12, minute, hour < 12 and "AM" or "PM"), hour >= 6 and hour < 18
end

local warnTweens = {}
local function warnTween(object, goal)
	local t = TweenService:Create(object, TweenInfo.new(CONFIG.WarnTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	table.insert(warnTweens, t)
	t:Play()
end

local shown = { Time = nil, Day = nil, Temp = nil, Icon = nil, Warn = false }

local function setWarning(kind)
	if shown.Warn == kind then
		return
	end
	local previous = shown.Warn
	shown.Warn = kind
	for _, t in ipairs(warnTweens) do
		t:Cancel()
	end
	warnTweens = {}
	if kind then
		tempGlow.Image = kind == "Freezing" and CONFIG.ColdGlow or CONFIG.HotGlow
		warnTween(tempLabel, { TextColor3 = kind == "Freezing" and CONFIG.Blue or CONFIG.Orange })
		warnTween(tempGlow, { ImageTransparency = 0.1 })
		showMessage(kind)
	else
		warnTween(tempLabel, { TextColor3 = CONFIG.Cream })
		warnTween(tempGlow, { ImageTransparency = 1 })
		hideMessage()
	end
	return previous
end

local function update()
	local text, isDay = formatTime(Lighting.ClockTime)
	if text ~= shown.Time then
		shown.Time = text
		timeLabel.Text = text
		placeHaze(timeHaze, text, CONFIG.TimeSize, CONFIG.Top, CONFIG.Icons.Sun.Size)
	end
	if isDay ~= shown.Day then
		shown.Day = isDay
		timeIcon.Image = isDay and CONFIG.Icons.Sun.Image or CONFIG.Icons.Moon.Image
	end
	local temp = math.floor((tonumber(GetTemperature()) or 0) + 0.5)
	if temp ~= shown.Temp then
		shown.Temp = temp
		tempLabel.Text = temp .. "°C"
		local iconName = temp <= COLD_MAX and "Cold" or (temp >= HOT_MIN and "Hot" or "Normal")
		if iconName ~= shown.Icon then
			shown.Icon = iconName
			local info = CONFIG.Icons[iconName]
			tempIcon.Image = info.Image
			tempIcon.Size = UDim2.fromOffset(info.Size, info.Size)
			tempGlow.Size = UDim2.fromOffset(info.Size, info.Size)
		end
		placeHaze(tempHaze, tempLabel.Text, CONFIG.TempSize, CONFIG.Line2Top, CONFIG.Icons[iconName].Size)
		local warn = false
		if temp <= FREEZE_WARN then
			warn = "Freezing"
		elseif temp >= HEAT_WARN then
			warn = "Overheating"
		end
		setWarning(warn)
	end
end

local function tick()
	if not gui.Parent then
		return
	end
	update()
	task.delay(CONFIG.UpdateEvery, tick)
end
tick()

if SHOW_TEST_BUTTONS then
	local testGui = new("ScreenGui", {
		Name = "HorizonClockTest",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = 8,
	}, playerGui)
	local holder = new("Frame", {
		Name = "TestButtons",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(100, 4 * 42 - 6),
		BackgroundTransparency = 1,
	}, testGui)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, holder)
	local function testButton(order, text, fn)
		local button = new("TextButton", {
			Name = text,
			LayoutOrder = order,
			Size = UDim2.fromOffset(100, 36),
			BackgroundColor3 = Color3.fromRGB(16, 21, 19),
			BackgroundTransparency = 0.4,
			AutoButtonColor = false,
			FontFace = FONT,
			TextSize = 22,
			TextColor3 = CONFIG.Cream,
			Text = text,
		}, holder)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
		button.Activated:Connect(function()
			fn(button)
			update()
		end)
		return button
	end
	testButton(1, "Normal", function()
		testTemperature = 21
	end)
	testButton(2, "Hot", function()
		testTemperature = 41
	end)
	testButton(3, "Cold", function()
		testTemperature = -6
	end)
	testButton(4, "Day / Night", function()
		local hour = Lighting.ClockTime
		if hour >= 6 and hour < 18 then
			Lighting.ClockTime = 3 + 40 / 60
		else
			Lighting.ClockTime = 11 + 5 / 60
		end
	end)
	gui.Destroying:Connect(function()
		testGui:Destroy()
	end)
end
