-- TEMP shotgun reload tuner. Remove before release.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
while not _G.SGTune do task.wait(0.2) end
local T = _G.SGTune

local KEY_NAMES = { "1 POUCH", "2 UNDER GUN", "3 INTO HOLE", "4 PUSHED IN", "5 HOLD", "6 HAND DROPS" }
local PAGES = {}
for k = 1, 6 do
	table.insert(PAGES, { title = "HAND " .. KEY_NAMES[k], rows = { { "X", "key", k, "X" }, { "Y", "key", k, "Y" }, { "Z", "key", k, "Z" }, k > 1 and { "TIME", "keyt", k } or nil } })
end
table.insert(PAGES, { title = "SHELL IN HAND", rows = { { "X", "v", "shell", "X" }, { "Y", "v", "shell", "Y" }, { "Z", "v", "shell", "Z" }, { "PUSH X", "v", "push", "X" }, { "PUSH Y", "v", "push", "Y" }, { "PUSH Z", "v", "push", "Z" } } })
table.insert(PAGES, { title = "GUN POSE", rows = { { "TILT X", "a", "rot", "X" }, { "TILT Y", "a", "rot", "Y" }, { "TILT Z", "a", "rot", "Z" }, { "MOVE X", "v", "move", "X" }, { "MOVE Y", "v", "move", "Y" }, { "MOVE Z", "v", "move", "Z" } } })
table.insert(PAGES, { title = "RIGHT ARM", rows = { { "X", "v", "rpos", "X" }, { "Y", "v", "rpos", "Y" }, { "Z", "v", "rpos", "Z" }, { "TILT X", "a", "rrot", "X" }, { "TILT Y", "a", "rrot", "Y" }, { "TILT Z", "a", "rrot", "Z" } } })
table.insert(PAGES, { title = "PORT FLAP", rows = { { "OPEN DEG", "n", "lift" } } })
table.insert(PAGES, { title = "TIMING", rows = { { "SPEED", "n", "speed" }, { "SHELL IN", "n", "insertT" }, { "SHELL HIDE", "n", "goneT" }, { "LOOP END", "keyt", 7 } } })

local sel, fine, t = 1, false, 0.3

local gui = Instance.new("ScreenGui")
gui.Name = "SGTuner"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")
local frame = Instance.new("Frame")
frame.Position = UDim2.fromOffset(8, 34)
frame.Size = UDim2.fromOffset(212, 500)
frame.BackgroundColor3 = Color3.new(0, 0, 0)
frame.BackgroundTransparency = 0.35
frame.Parent = gui
local uiScale = Instance.new("UIScale")
uiScale.Scale = 0.82
uiScale.Parent = frame
do
	local h = Instance.new("TextButton")
	h.Name = "DragBar"
	h.Position = UDim2.fromOffset(0, -30)
	h.Size = UDim2.fromOffset(212, 28)
	h.Text = "= DRAG ="
	h.Font = Enum.Font.GothamBold
	h.TextSize = 15
	h.TextColor3 = Color3.new(1, 1, 1)
	h.BackgroundColor3 = Color3.fromRGB(150, 40, 30)
	h.AutoButtonColor = false
	h.Parent = frame
	local UISd = game:GetService("UserInputService")
	local active, start, startPos
	h.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			active, start, startPos = i, i.Position, frame.Position
		end
	end)
	UISd.InputChanged:Connect(function(i)
		if active and (i == active or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - start
			frame.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
		end
	end)
	UISd.InputEnded:Connect(function(i)
		if i == active or i.UserInputType == Enum.UserInputType.MouseButton1 then active = nil end
	end)
end

local function btn(text, x, y, w, h, cb, rep)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	b.Parent = frame
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = b
	if rep then
		local token = 0
		b.MouseButton1Down:Connect(function()
			token += 1
			local my = token
			cb()
			task.delay(0.35, function()
				while token == my do
					cb()
					task.wait(0.06)
				end
			end)
		end)
		b.MouseButton1Up:Connect(function() token += 1 end)
		b.MouseLeave:Connect(function() token += 1 end)
	else
		b.Activated:Connect(cb)
	end
	return b
end
local function label(x, y, w, h, size, color)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = size
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextScaled = size == 0
	l.Parent = frame
	return l
end

local function get(r)
	local kind = r[2]
	if kind == "key" then return T.keys[r[3]][2][r[4]] end
	if kind == "keyt" then return T.keys[r[3]][1] end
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
	elseif kind == "v" or kind == "a" then
		T[r[3]] = withAxis(T[r[3]], r[4])
	else
		T[r[3]] = math.max(r[3] == "lift" and 0 or 0.05, val)
	end
end

local timeLabel = label(44, 4, 124, 30, 15, Color3.fromRGB(233, 185, 73))
local title = label(6, 104, 200, 22, 14, Color3.fromRGB(233, 185, 73))
local rows = {}
local playB

local function refresh()
	local len = T.keys[#T.keys][1]
	timeLabel.Text = T.freeze and string.format("TIME %.2f / %.2f", t, len) or "PLAYING"
	title.Text = PAGES[sel].title
	local pr = PAGES[sel].rows
	for i, ui in ipairs(rows) do
		local r = pr[i]
		ui.minus.Visible, ui.plus.Visible, ui.label.Visible = r ~= nil, r ~= nil, r ~= nil
		if r then
			local v = get(r)
			ui.label.Text = r[1] .. " " .. ((r[2] == "a" or r[3] == "lift") and string.format("%d", v) or string.format("%.2f", v))
		end
	end
	playB.Text = T.freeze and "Play" or "Freeze"
end

local function setTime(nt)
	t = math.clamp(nt, 0, T.keys[#T.keys][1] - 0.01)
	T.freeze = t
	T.start()
	refresh()
end

btn("-", 6, 4, 36, 30, function() setTime(t - (fine and 0.01 or 0.03)) end, true)
btn("+", 170, 4, 36, 30, function() setTime(t + (fine and 0.01 or 0.03)) end, true)
playB = btn("Freeze", 6, 38, 98, 30, function()
	if T.freeze then
		T.freeze = nil
	else
		setTime(T.t or t)
	end
	refresh()
end)
btn("Reload", 108, 38, 98, 30, function()
	T.start()
	refresh()
end)
btn("< PAGE", 6, 72, 98, 30, function()
	sel = (sel - 2) % #PAGES + 1
	refresh()
end)
btn("PAGE >", 108, 72, 98, 30, function()
	sel = sel % #PAGES + 1
	refresh()
end)
for i = 1, 6 do
	local y = 128 + (i - 1) * 36
	local function step(sign)
		return function()
			local r = PAGES[sel].rows[i]
			if not r then return end
			local big = (r[2] == "a" or r[3] == "lift") and 5 or (r[2] == "keyt" or r[2] == "n") and 0.03 or 0.03
			local small = (r[2] == "a" or r[3] == "lift") and 1 or 0.01
			set(r, get(r) + sign * (fine and small or big))
			refresh()
		end
	end
	rows[i] = { minus = btn("-", 6, y, 44, 32, step(-1), true), label = label(52, y, 108, 32, 14), plus = btn("+", 162, y, 44, 32, step(1), true) }
end
local fineB
fineB = btn("Fine: OFF", 6, 346, 200, 28, function()
	fine = not fine
	fineB.Text = fine and "Fine: ON" or "Fine: OFF"
end)
local RunService = game:GetService("RunService")
local camera = workspace.CurrentCamera
local view = { yaw = 0, pitch = 0, dist = 1.3 }
local viewB
viewB = btn("Free view: OFF", 6, 378, 200, 28, function()
	if T.viewCF then
		T.viewCF = nil
		camera.CameraType = Enum.CameraType.Custom
		viewB.Text = "Free view: OFF"
	else
		T.viewCF = camera.CFrame
		view.yaw, view.pitch, view.dist = 0, 0, 1.3
		camera.CameraType = Enum.CameraType.Scriptable
		viewB.Text = "Free view: ON"
	end
end)
local function orbit(dy, dp, dd)
	return function()
		view.yaw += dy
		view.pitch = math.clamp(view.pitch + dp, -1.5, 1.5)
		view.dist = math.clamp(view.dist + dd, 0.3, 6)
	end
end
btn("<", 6, 408, 30, 30, orbit(0.08, 0, 0), true)
btn(">", 40, 408, 30, 30, orbit(-0.08, 0, 0), true)
btn("^", 74, 408, 30, 30, orbit(0, -0.08, 0), true)
btn("v", 108, 408, 30, 30, orbit(0, 0.08, 0), true)
btn("+", 142, 408, 30, 30, orbit(0, 0, -0.1), true)
btn("-", 176, 408, 30, 30, orbit(0, 0, 0.1), true)
local UIS = game:GetService("UserInputService")
local function overPanel(pos)
	local p, z = frame.AbsolutePosition, frame.AbsoluteSize
	return pos.X >= p.X and pos.X <= p.X + z.X and pos.Y >= p.Y - 24 and pos.Y <= p.Y + z.Y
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
	if not T.viewCF then return end
	if state == Enum.UserInputState.Change then
		view.dist = math.clamp(view.dist / math.max(0.5, math.min(2, 1 + (scale - 1) * 0.08)), 0.3, 6)
	end
end)
RunService:BindToRenderStep("SGTunerView", Enum.RenderPriority.Last.Value, function()
	if T.viewCF then
		local focus = T.viewCF * Vector3.new(0.2, -0.55, -1.0)
		camera.CFrame = CFrame.new(focus) * T.viewCF.Rotation * CFrame.Angles(0, view.yaw, 0) * CFrame.Angles(view.pitch, 0, 0) * CFrame.new(0, 0, view.dist)
	end
end)
label(6, 440, 200, 56, 12, Color3.fromRGB(200, 200, 200)).Text = "Free view: drag screen to spin,\npinch to zoom. Tell Claude: done"
refresh()

-- BRIGHT test lighting while the tuner is in the game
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
			if e:IsA("ColorCorrectionEffect") then e.Brightness = 0.05 e.Contrast = 0 end
		end
		task.wait(1)
	end
end) -- BRIGHT
