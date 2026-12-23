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
	local revealed = false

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

	local function bounds(params)
		local ok, v = pcall(TextService.GetTextBoundsAsync, TextService, params)
		return ok and v.X or params.Size * 0.55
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
			local a = bounds(params)
			params.Text = "aa"
			w = a - bounds(params)
		else
			params.Text = ch
			w = bounds(params)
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
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = CONFIG.Background,
			ScaleType = Enum.ScaleType.Crop,
		}, bg)
		local zoom = TweenService:Create(forest, TweenInfo.new(22, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
			Size = UDim2.fromScale(1.03, 1.03),
			Position = UDim2.fromScale(0.5 - 0.004, 0.5 - 0.002),
		})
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
			local ok, sh = pcall(new, "UIShadow", {
				Mode = Enum.ApplyShadowMode.Text,
				Color = Color3.new(0, 0, 0),
				Offset = UDim2.fromOffset(0, drop),
				BlurRadius = UDim.new(0, blur),
				Transparency = 1 - alpha,
			}, label)
			if ok then
				reg(group, sh, "Transparency")
			end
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

		local credit = new("Frame", { Name = "Credit", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -15, 0, 12), Size = UDim2.fromOffset(0, 40) }, credCanvas)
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
				local w = bounds(params)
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
		revealed = true
		TweenService:Create(cover, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, 0.95), { BackgroundTransparency = 1 }):Play()
		show("title", 1.35, 0.7)
		show("ui", 1.6, 0.6)
		show("label", 1.6, 0.6)
		task.delay(1, function()
			local glideIn = TweenInfo.new(0.85, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
			TweenService:Create(credScale, glideIn, { Scale = 1 }):Play()
			TweenService:Create(credit, glideIn, { Position = UDim2.new(1, -15, 0, 12) }):Play()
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

	local function clear()
		for _, name in ipairs({ "HorizonLoading", "HorizonLoadingCorners", "HorizonLoadingFade" }) do
			local g = playerGui:FindFirstChild(name)
			if g then
				g:Destroy()
			end
		end
		running = false
	end
	task.spawn(function()
		local ok, err = pcall(run)
		if not ok then
			warn("Loading screen failed: " .. tostring(err))
			clear()
		end
	end)
	task.delay(20, function()
		if not revealed then
			clear()
		end
	end)
	task.delay(60, clear)
end)
task.spawn(function()
	local Players = game:GetService("Players")
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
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
	MessageStay = 5,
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
		Rain = { Image = "rbxassetid://106946776804664", Size = 42 },
		Thunderstorm = { Image = "rbxassetid://76259879159102", Size = 42 },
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

local function GetWeather()
	local weather = workspace:GetAttribute("Weather")
	weather = type(weather) == "string" and string.lower(weather) or ""
	if string.find(weather, "thunder", 1, true) or string.find(weather, "storm", 1, true) then
		return "Thunderstorm"
	end
	return string.find(weather, "rain", 1, true) and "Rain" or nil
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
	Freezing = { Title = "Freezing", Body = "Get near a fire or put on warmer clothes", Top = CONFIG.FreezeTop, Bottom = CONFIG.FreezeBottom },
	Overheating = { Title = "Overheating", Body = "Get into water or find shade", Top = CONFIG.HotTop, Bottom = CONFIG.HotBottom },
}

local hideMessage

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
	local my = messageSeq
	task.delay(CONFIG.MessageStay, function()
		if my == messageSeq then
			hideMessage()
		end
	end)
end

function hideMessage()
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

do
	local lookGui = nil
	local moveTween = nil
	local function follow()
		local bottom = lookGui and lookGui.Parent and lookGui:GetAttribute("LookBottom")
		local y = CONFIG.MessageTop
		if type(bottom) == "number" then
			y = math.max(y, bottom + 4)
		end
		if math.abs(message.Position.Y.Offset - y) < 0.5 then
			return
		end
		if moveTween then
			moveTween:Cancel()
		end
		moveTween = TweenService:Create(message, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, y) })
		moveTween:Play()
	end
	local function hook(g)
		if g.Name == "HorizonLookInfo" and g:IsA("ScreenGui") and g ~= lookGui then
			lookGui = g
			g:GetAttributeChangedSignal("LookBottom"):Connect(follow)
			follow()
		end
	end
	playerGui.ChildAdded:Connect(hook)
	for _, g in ipairs(playerGui:GetChildren()) do
		hook(g)
	end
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

local shown = { Time = nil, TimeIcon = nil, Temp = nil, Icon = nil, Warn = false }
local pendingMessage = nil

local function lookOpen()
	local look = playerGui:FindFirstChild("HorizonLookInfo")
	local box = look and look:FindFirstChild("LookInfo")
	return box ~= nil and box.Visible
end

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
		pendingMessage = kind
	else
		warnTween(tempLabel, { TextColor3 = CONFIG.Cream })
		warnTween(tempGlow, { ImageTransparency = 1 })
		pendingMessage = nil
		hideMessage()
	end
	return previous
end

local function showTimeIcon(name)
	if name == shown.TimeIcon then
		return
	end
	local first = shown.TimeIcon == nil
	shown.TimeIcon = name
	if first then
		timeIcon.Image = CONFIG.Icons[name].Image
		return
	end
	local out = TweenService:Create(timeIcon, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { ImageTransparency = 1 })
	out.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and shown.TimeIcon == name then
			timeIcon.Image = CONFIG.Icons[name].Image
			TweenService:Create(timeIcon, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { ImageTransparency = 0 }):Play()
		end
	end)
	out:Play()
end

local function update()
	local text, isDay = formatTime(Lighting.ClockTime)
	if text ~= shown.Time then
		shown.Time = text
		timeLabel.Text = text
		placeHaze(timeHaze, text, CONFIG.TimeSize, CONFIG.Top, CONFIG.Icons.Sun.Size)
	end
	showTimeIcon(GetWeather() or (isDay and "Sun" or "Moon"))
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
	if lookOpen() then
		hideMessage()
	elseif pendingMessage then
		showMessage(pendingMessage)
		pendingMessage = nil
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
workspace:GetAttributeChangedSignal("Weather"):Connect(update)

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
		Size = UDim2.fromOffset(100, 5 * 42 - 6),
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
	local weathers = { Clear = "Rain", Rain = "Thunderstorm", Thunderstorm = "Clear" }
	testButton(5, "Weather", function()
		workspace:SetAttribute("Weather", weathers[workspace:GetAttribute("Weather") or "Clear"] or "Clear")
	end)
	gui.Destroying:Connect(function()
		testGui:Destroy()
	end)
end
