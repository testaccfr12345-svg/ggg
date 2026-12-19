-- TEMP shotgun reload tuner. Remove before release.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
while not _G.SGTune do task.wait(0.2) end
local T = _G.SGTune

local KEY_NAMES = { "1 HAND AT POUCH", "2 HAND UNDER GUN", "3 SHELL INTO HOLE", "4 SHELL PUSHED IN", "5 HAND HOLDS", "6 HAND DROPS AWAY" }
local PAGES = {}
for k = 1, 6 do
	table.insert(PAGES, { title = "STEP " .. KEY_NAMES[k], rows = { { "LEFT/RIGHT", "key", k, "X" }, { "UP/DOWN", "key", k, "Y" }, { "FWD/BACK", "key", k, "Z" }, k > 1 and { "TIME", "keyt", k } or nil } })
end
table.insert(PAGES, { title = "SHELL IN HAND", rows = { { "LEFT/RIGHT", "v", "shell", "X" }, { "UP/DOWN", "v", "shell", "Y" }, { "FWD/BACK", "v", "shell", "Z" }, { "PUSH L/R", "v", "push", "X" }, { "PUSH U/D", "v", "push", "Y" }, { "PUSH F/B", "v", "push", "Z" } } })
table.insert(PAGES, { title = "GUN DURING RELOAD", rows = { { "TILT UP", "a", "rot", "X" }, { "TURN", "a", "rot", "Y" }, { "ROLL", "a", "rot", "Z" }, { "MOVE L/R", "v", "move", "X" }, { "MOVE U/D", "v", "move", "Y" }, { "MOVE F/B", "v", "move", "Z" } } })
table.insert(PAGES, { title = "RIGHT ARM", rows = { { "LEFT/RIGHT", "v", "rpos", "X" }, { "UP/DOWN", "v", "rpos", "Y" }, { "FWD/BACK", "v", "rpos", "Z" }, { "TILT X", "a", "rrot", "X" }, { "TILT Y", "a", "rrot", "Y" }, { "TILT Z", "a", "rrot", "Z" } } })
table.insert(PAGES, { title = "HOLE FLAP UNDER GUN", rows = { { "OPEN ANGLE", "a", "lift" } } })
table.insert(PAGES, { title = "TIMING", rows = { { "SPEED", "n", "speed" }, { "SHELL IN AT", "n", "insertT" }, { "SHELL HIDE AT", "n", "goneT" }, { "LOOP LENGTH", "keyt", 7 } } })

local sel, fine, t = 1, false, 0.3
local GOLD = Color3.fromRGB(233, 185, 73)
local W, H = 520, 262

local gui = Instance.new("ScreenGui")
gui.Name = "SGTuner"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")
local frame = Instance.new("Frame")
frame.Position = UDim2.fromOffset(10, 40)
local sc = Instance.new("UIScale")
sc.Scale = 0.72
sc.Parent = frame
frame.Size = UDim2.fromOffset(W, H)
frame.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
frame.BackgroundTransparency = 0.2
frame.Active = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local function holdButton(b, cb)
	local held = 0
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			held += 1
			local my = held
			cb()
			task.delay(0.4, function()
				while held == my do
					cb()
					task.wait(0.07)
				end
			end)
		end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			held += 1
		end
	end)
end
local function btn(text, x, y, w, h, cb, hold, color)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 18
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = color or Color3.fromRGB(58, 58, 64)
	b.AutoButtonColor = true
	b.Parent = frame
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	if hold then
		holdButton(b, cb)
	else
		b.Activated:Connect(cb)
	end
	return b
end
local function label(text, x, y, w, h, size, color)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = size
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.Parent = frame
	return l
end

local function get(r)
	local kind = r[2]
	if kind == "key" then return T.keys[r[3]][2][r[4]] end
	if kind == "keyt" then return T.keys[r[3]][1] end
	if kind == "a" and not r[4] then return T[r[3]] end
	if kind == "v" or kind == "a" then return T[r[3]][r[4]] end
	return T[r[3]]
end
local function set(r, val)
	local kind = r[2]
	local function withAxis(v, ax)
		return Vector3.new(ax == "X" and val or v.X, ax == "Y" and val or v.Y, ax == "Z" and val or v.Z)
	end
	if kind == "key" then
		T.keys[r[3]][2] = withAxis(T.keys[r[3]][2], r[4])
	elseif kind == "keyt" then
		local k = r[3]
		local lo = T.keys[k - 1][1] + 0.02
		local hi = T.keys[k + 1] and T.keys[k + 1][1] - 0.02 or 3
		T.keys[k][1] = math.clamp(val, lo, hi)
	elseif kind == "a" and not r[4] then
		T[r[3]] = val
	elseif kind == "v" or kind == "a" then
		T[r[3]] = withAxis(T[r[3]], r[4])
	else
		T[r[3]] = math.max(0.05, val)
	end
end

local bar = Instance.new("TextButton")
bar.Position = UDim2.fromOffset(0, -30)
bar.Size = UDim2.fromOffset(W - 110, 28)
bar.Text = "=  DRAG TO MOVE  ="
bar.Font = Enum.Font.GothamBold
bar.TextSize = 14
bar.TextColor3 = Color3.new(1, 1, 1)
bar.BackgroundColor3 = Color3.fromRGB(150, 40, 30)
bar.AutoButtonColor = false
bar.Parent = frame
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 8)
local hideB = Instance.new("TextButton")
hideB.Position = UDim2.fromOffset(W - 104, -30)
hideB.Size = UDim2.fromOffset(104, 28)
hideB.Text = "HIDE"
hideB.Font = Enum.Font.GothamBold
hideB.TextSize = 14
hideB.TextColor3 = Color3.new(1, 1, 1)
hideB.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
hideB.Parent = frame
Instance.new("UICorner", hideB).CornerRadius = UDim.new(0, 8)
local hidden = false
hideB.Activated:Connect(function()
	hidden = not hidden
	hideB.Text = hidden and "SHOW" or "HIDE"
	frame.BackgroundTransparency = hidden and 1 or 0.2
	for _, ch in ipairs(frame:GetChildren()) do
		if ch:IsA("GuiObject") and ch ~= bar and ch ~= hideB then ch.Visible = not hidden end
	end
end)
do
	local active, start, startPos
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			active, start, startPos = i, i.Position, frame.Position
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if active and (i == active or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - start
			frame.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i == active or i.UserInputType == Enum.UserInputType.MouseButton1 then active = nil end
	end)
end

local title = label("", 76, 8, 228, 36, 16, GOLD)
title.TextWrapped = true
btn("<", 8, 8, 62, 36, function()
	sel = (sel - 2) % #PAGES + 1
end, false, Color3.fromRGB(80, 60, 20))
btn(">", 310, 8, 62, 36, function()
	sel = sel % #PAGES + 1
end, false, Color3.fromRGB(80, 60, 20))
local pageNo = label("", 310, 44, 62, 14, 11, Color3.fromRGB(190, 190, 190))
btn("RELOAD", 380, 8, 132, 36, function() T.start() end, false, Color3.fromRGB(40, 90, 50))

local cells = {}
for i = 1, 6 do
	local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
	local x, y = 8 + col * 170, 62 + row * 74
	local c = {}
	local function stepper(sign)
		return function()
			local r = PAGES[sel].rows[i]
			if not r then return end
			local step = (r[2] == "a") and (fine and 1 or 5) or (fine and 0.01 or 0.03)
			set(r, get(r) + sign * step)
		end
	end
	c.name = label("", x, y, 162, 18, 13, Color3.fromRGB(200, 200, 200))
	c.minus = btn("-", x, y + 20, 48, 46, stepper(-1), true)
	c.value = label("", x + 50, y + 20, 62, 46, 17)
	c.plus = btn("+", x + 114, y + 20, 48, 46, stepper(1), true)
	cells[i] = c
end

local y3 = 214
local function setTime(nt)
	t = math.clamp(nt, 0, T.keys[#T.keys][1] - 0.01)
	T.freeze = t
	T.start()
end
btn("<<", 8, y3, 48, 40, function() setTime((T.freeze or T.t or t) - (fine and 0.01 or 0.03)) end, true)
local timeL = label("", 58, y3, 92, 40, 15, GOLD)
btn(">>", 152, y3, 48, 40, function() setTime((T.freeze or T.t or t) + (fine and 0.01 or 0.03)) end, true)
local freezeB = btn("PAUSE", 206, y3, 90, 40, function()
	if T.freeze then
		T.freeze = nil
	else
		setTime(T.t or t)
	end
end, false, Color3.fromRGB(70, 70, 110))
local fineB = btn("FINE: OFF", 302, y3, 100, 40, function() fine = not fine end)
local view = { yaw = 0, pitch = 0, dist = 1.3 }
local viewB = btn("LOOK: OFF", 408, y3, 104, 40, function()
	if T.viewCF then
		T.viewCF = nil
		camera.CameraType = Enum.CameraType.Custom
	else
		T.viewCF = camera.CFrame
		view.yaw, view.pitch, view.dist = 0, 0, 1.3
		camera.CameraType = Enum.CameraType.Scriptable
	end
end, false, Color3.fromRGB(110, 60, 30))
label("LOOK: drag screen to spin around, pinch to zoom.  When happy tell Claude: done", 8, H - 4, W - 16, 16, 11, Color3.fromRGB(170, 170, 170))

RunService.RenderStepped:Connect(function()
	if hidden then return end
	local p = PAGES[sel]
	title.Text = p.title
	pageNo.Text = sel .. " / " .. #PAGES
	for i, c in ipairs(cells) do
		local r = p.rows[i]
		local on = r ~= nil
		c.name.Visible, c.minus.Visible, c.plus.Visible, c.value.Visible = on, on, on, on
		if on then
			c.name.Text = r[1]
			local v = get(r)
			c.value.Text = r[2] == "a" and string.format("%d", v) or string.format("%.2f", v)
		end
	end
	timeL.Text = T.freeze and string.format("%.2f / %.2f", T.freeze, T.keys[#T.keys][1]) or "PLAYING"
	freezeB.Text = T.freeze and "PLAY" or "PAUSE"
	fineB.Text = fine and "FINE: ON" or "FINE: OFF"
	viewB.Text = T.viewCF and "LOOK: ON" or "LOOK: OFF"
end)

local function overPanel(pos)
	local p, z = frame.AbsolutePosition, frame.AbsoluteSize
	return pos.X >= p.X and pos.X <= p.X + z.X and pos.Y >= p.Y - 32 and pos.Y <= p.Y + z.Y + 20
end
local drag = {}
UIS.InputBegan:Connect(function(i)
	if not T.viewCF then return end
	if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and not overPanel(i.Position) then
		drag[i] = i.Position
	end
end)
UIS.InputChanged:Connect(function(i)
	if not T.viewCF then return end
	if i.UserInputType == Enum.UserInputType.MouseWheel then
		view.dist = math.clamp(view.dist - i.Position.Z * 0.15, 0.3, 6)
		return
	end
	local key = i.UserInputType == Enum.UserInputType.MouseMovement and next(drag) or i
	local last = key and drag[key]
	if last then
		local n = 0
		for _ in drag do n += 1 end
		if n == 1 then
			local d = i.Position - last
			view.yaw -= d.X * 0.008
			view.pitch = math.clamp(view.pitch - d.Y * 0.008, -1.55, 1.55)
		end
		drag[key] = i.Position
	end
end)
UIS.InputEnded:Connect(function(i)
	drag[i] = nil
	if i.UserInputType == Enum.UserInputType.MouseButton1 then table.clear(drag) end
end)
UIS.TouchPinch:Connect(function(_, scale, _, state)
	if T.viewCF and state == Enum.UserInputState.Change then
		view.dist = math.clamp(view.dist / math.max(0.5, math.min(2, 1 + (scale - 1) * 0.08)), 0.3, 6)
	end
end)
RunService:BindToRenderStep("SGTunerView", Enum.RenderPriority.Last.Value, function()
	if T.viewCF then
		local focus = T.viewCF * Vector3.new(0.2, -0.55, -1.0)
		camera.CFrame = CFrame.new(focus) * T.viewCF.Rotation * CFrame.Angles(0, view.yaw, 0) * CFrame.Angles(view.pitch, 0, 0) * CFrame.new(0, 0, view.dist)
	end
end)

local Lighting = game:GetService("Lighting")
task.spawn(function()
	while gui.Parent do
		Lighting.Brightness = 3
		Lighting.ClockTime = 13
		Lighting.Ambient = Color3.fromRGB(170, 170, 170)
		Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
		Lighting.ExposureCompensation = 0.3
		Lighting.FogEnd = 100000
		Lighting.FogStart = 100000
		for _, e in ipairs(Lighting:GetChildren()) do
			if e:IsA("Atmosphere") then e.Density = 0 end
			if e:IsA("ColorCorrectionEffect") then
				e.Brightness = 0.05
				e.Contrast = 0
			end
		end
		task.wait(1)
	end
end)
