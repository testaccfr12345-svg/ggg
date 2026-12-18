local Players = game:GetService("Players")
local player = Players.LocalPlayer

while not _G.AKTune or not _G.AKTune.get do
	task.wait(0.2)
end
local T = _G.AKTune
local AKR = T.AKR

local TITLES = { "GUN", "LEFT SHOULDER" }
local NAMES = { { "X", "Y", "Z", "TILT X", "TILT Y", "TILT Z" }, { "X", "Y", "Z" } }
local gp, gr, sh = T.get()
local sets = { { gp.X, gp.Y, gp.Z, gr.X, gr.Y, gr.Z }, { sh.X, sh.Y, sh.Z } }
local starts = { table.clone(sets[1]), table.clone(sets[2]) }
local sel, fine = 1, false
local t = 0.6

local gui = Instance.new("ScreenGui")
gui.Name = "AKTuner"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")
local frame = Instance.new("Frame")
frame.Position = UDim2.new(0, 10, 0.5, -205)
frame.Size = UDim2.fromOffset(212, 440)
frame.BackgroundColor3 = Color3.new(0, 0, 0)
frame.BackgroundTransparency = 0.35
frame.Parent = gui

local function btn(text, x, y, w, h, cb, repeatHold)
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
	if repeatHold then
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
	l.Parent = frame
	return l
end

local timeLabel = label(44, 4, 124, 30, 15, Color3.fromRGB(233, 185, 73))
local title = label(40, 74, 132, 26, 14, Color3.fromRGB(233, 185, 73))
local rows = {}
local copyBox
local playB

local function apply()
	local a, b = sets[1], sets[2]
	T.setPose(Vector3.new(a[1], a[2], a[3]), Vector3.new(a[4], a[5], a[6]))
	T.setShoulder(Vector3.new(b[1], b[2], b[3]))
end

local function refresh()
	timeLabel.Text = T.freeze and string.format("TIME %.2f / %.2f", t, AKR.Time) or "PLAYING"
	title.Text = "< " .. TITLES[sel] .. " >"
	local v, names = sets[sel], NAMES[sel]
	for i, r in ipairs(rows) do
		local on = names[i] ~= nil
		r.minus.Visible, r.plus.Visible, r.label.Visible = on, on, on
		if on then
			r.label.Text = names[i] .. " " .. (i <= 3 and string.format("%.2f", v[i]) or string.format("%d", v[i]))
		end
	end
	local a, b = sets[1], sets[2]
	copyBox.Text = string.format("GP = V3(%.3f, %.3f, %.3f)\nGR = V3(%d, %d, %d)\nLSH = V3(%.3f, %.3f, %.3f)\nT = %.2f", a[1], a[2], a[3], a[4], a[5], a[6], b[1], b[2], b[3], t)
	playB.Text = T.freeze and "Play" or "Pause"
end

local function setTime(nt)
	t = math.clamp(nt, 0, AKR.Time - 0.01)
	T.freeze = t
	refresh()
end

btn("-", 6, 4, 36, 30, function() setTime(t - (fine and 0.01 or 0.05)) end, true)
btn("+", 170, 4, 36, 30, function() setTime(t + (fine and 0.01 or 0.05)) end, true)
playB = btn("Play", 6, 38, 98, 30, function()
	if T.freeze then
		T.freeze = nil
		T.start()
	else
		setTime(t)
	end
	refresh()
end)
btn("Reload", 108, 38, 98, 30, function()
	T.freeze = nil
	T.start()
	refresh()
end)
btn("<", 6, 74, 32, 26, function()
	sel = sel % 2 + 1
	refresh()
end)
btn(">", 174, 74, 32, 26, function()
	sel = sel % 2 + 1
	refresh()
end)
for i = 1, 6 do
	local y = 104 + (i - 1) * 38
	local function step(sign)
		return function()
			local v = sets[sel]
			if v[i] == nil then return end
			v[i] += sign * (i <= 3 and (fine and 0.01 or 0.05) or (fine and 1 or 5))
			apply()
			refresh()
		end
	end
	local r = {}
	r.minus = btn("-", 6, y, 44, 34, step(-1), true)
	r.label = label(52, y, 108, 34, 15)
	r.plus = btn("+", 162, y, 44, 34, step(1), true)
	rows[i] = r
end
local stepB
stepB = btn("Step: big", 6, 334, 98, 30, function()
	fine = not fine
	stepB.Text = fine and "Step: small" or "Step: big"
end)
btn("Reset", 108, 334, 98, 30, function()
	sets[sel] = table.clone(starts[sel])
	apply()
	refresh()
end)

copyBox = Instance.new("TextBox")
copyBox.Position = UDim2.fromOffset(6, 368)
copyBox.Size = UDim2.fromOffset(200, 66)
copyBox.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
copyBox.TextColor3 = Color3.new(1, 1, 1)
copyBox.Font = Enum.Font.Code
copyBox.TextSize = 10
copyBox.TextXAlignment = Enum.TextXAlignment.Left
copyBox.TextYAlignment = Enum.TextYAlignment.Top
copyBox.MultiLine = true
copyBox.ClearTextOnFocus = false
copyBox.TextEditable = true
copyBox.ClipsDescendants = true
copyBox.Parent = frame
copyBox.Focused:Connect(function()
	copyBox.SelectionStart = 1
	copyBox.CursorPosition = #copyBox.Text + 1
end)

local hideB = Instance.new("TextButton")
hideB.Position = UDim2.new(0, 10, 0.5, -245)
hideB.Size = UDim2.fromOffset(70, 34)
hideB.Text = "Hide"
hideB.Font = Enum.Font.GothamBold
hideB.TextSize = 15
hideB.TextColor3 = Color3.new(1, 1, 1)
hideB.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
hideB.Parent = gui
hideB.Activated:Connect(function()
	frame.Visible = not frame.Visible
	hideB.Text = frame.Visible and "Hide" or "Tuner"
end)

setTime(t)
