local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local G = require(ReplicatedStorage:WaitForChild("GunConfig")).USP_Compact
local A = { G.Anims.ReloadTactical, G.Anims.ReloadEmpty }

local NAMES = { "X", "Y", "Z", "TILT X", "TILT Y", "TILT Z" }
local TITLES = { "GUN + HAND", "GUN ONLY", "RIGHT ARM" }
local p0, o0 = A[1].gpos[3][2], A[1].ori[3][2]
local g0, r0 = A[1].GunOnlyPos, A[1].GunOnlyRot
local sets = { { p0.X, p0.Y, p0.Z, o0.X, o0.Y, o0.Z }, { g0.X, g0.Y, g0.Z, r0.X, r0.Y, r0.Z }, { 0, 0, 0, 0, 0, 0 } }
local starts = { table.clone(sets[1]), table.clone(sets[2]), table.clone(sets[3]) }
local sel = 1
local v = sets[1]
local fine = false
local frozen = true

local function apply()
	local h, g = sets[1], sets[2]
	local P = Vector3.new(h[1], h[2], h[3])
	local O = Vector3.new(h[4], h[5], h[6])
	for _, a in ipairs(A) do
		a.GunOnlyPos = Vector3.new(g[1], g[2], g[3])
		a.GunOnlyRot = Vector3.new(g[4], g[5], g[6])
		a.RightArmPos = Vector3.new(sets[3][1], sets[3][2], sets[3][3])
		a.RightArmRot = Vector3.new(sets[3][4], sets[3][5], sets[3][6])
		a.gpos[3][2] = P
		a.gpos[4][2] = P + Vector3.new(0.004, -0.004, 0)
		a.gpos[5][2] = P + Vector3.new(0, 0.004, 0)
		a.ori[3][2] = O
		a.ori[4][2] = O + Vector3.new(-2, 2, 1)
		a.ori[5][2] = O
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "PistolTuner"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")
local frame = Instance.new("Frame")
frame.Position = UDim2.new(0, 10, 0.5, -200)
frame.Size = UDim2.fromOffset(212, 438)
frame.BackgroundColor3 = Color3.new(0, 0, 0)
frame.BackgroundTransparency = 0.35
frame.Parent = gui

local labels = {}
local copyBox, freezeB, title
local function btn(text, x, y, w, parent, cb, repeatHold)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, 36)
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	b.Parent = parent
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

local function refresh()
	for i, n in ipairs(NAMES) do
		labels[i].Text = n .. " " .. (i <= 3 and string.format("%.2f", v[i]) or string.format("%d", v[i]))
	end
	local h, g = sets[1], sets[2]
	copyBox.Text = string.format("R_POS = V(%.3f, %.3f, %.3f)\nR_ROT = V(%d, %d, %d)\nGunOnlyPos = V(%.3f, %.3f, %.3f)\nGunOnlyRot = V(%d, %d, %d)\nRightArmPos = V(%.3f, %.3f, %.3f)\nRightArmRot = V(%d, %d, %d)", h[1], h[2], h[3], h[4], h[5], h[6], g[1], g[2], g[3], g[4], g[5], g[6], sets[3][1], sets[3][2], sets[3][3], sets[3][4], sets[3][5], sets[3][6])
	title.Text = "< " .. TITLES[sel] .. " >"
	freezeB.Text = frozen and "Pose: HOLD" or "Pose: OFF"
	player:SetAttribute("ReloadTune", frozen or nil)
end

title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(40, 4)
title.Size = UDim2.fromOffset(132, 24)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextColor3 = Color3.fromRGB(233, 185, 73)
title.Parent = frame
local function switch(dir)
	sel = (sel - 1 + dir) % #TITLES + 1
	v = sets[sel]
	refresh()
end
btn("<", 6, 2, 32, frame, function() switch(-1) end).Size = UDim2.fromOffset(32, 26)
btn(">", 174, 2, 32, frame, function() switch(1) end).Size = UDim2.fromOffset(32, 26)

for i in ipairs(NAMES) do
	local y = 30 + (i - 1) * 40
	local function step(sign)
		return function()
			v[i] += sign * (i <= 3 and (fine and 0.01 or 0.05) or (fine and 1 or 5))
			apply()
			refresh()
		end
	end
	btn("-", 6, y, 44, frame, step(-1), true)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(52, y)
	l.Size = UDim2.fromOffset(108, 36)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = 15
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Parent = frame
	labels[i] = l
	btn("+", 162, y, 44, frame, step(1), true)
end

local stepB
stepB = btn("Step: big", 6, 272, 98, frame, function()
	fine = not fine
	stepB.Text = fine and "Step: small" or "Step: big"
end)
btn("Reset", 108, 272, 98, frame, function()
	sets[sel] = table.clone(starts[sel])
	v = sets[sel]
	apply()
	refresh()
end)
freezeB = btn("", 6, 312, 200, frame, function()
	frozen = not frozen
	refresh()
end)

copyBox = Instance.new("TextBox")
copyBox.Position = UDim2.fromOffset(6, 352)
copyBox.Size = UDim2.fromOffset(200, 80)
copyBox.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
copyBox.TextColor3 = Color3.new(1, 1, 1)
copyBox.Font = Enum.Font.Code
copyBox.TextSize = 9
copyBox.TextXAlignment = Enum.TextXAlignment.Left
copyBox.MultiLine = true
copyBox.ClearTextOnFocus = false
copyBox.TextEditable = true
copyBox.ClipsDescendants = true
copyBox.Parent = frame
copyBox.Focused:Connect(function()
	copyBox.SelectionStart = 1
	copyBox.CursorPosition = #copyBox.Text + 1
end)

local hideB
hideB = btn("Hide", 10, 0, 70, gui, function()
	frame.Visible = not frame.Visible
	hideB.Text = frame.Visible and "Hide" or "Tuner"
end)
hideB.Position = UDim2.new(0, 10, 0.5, -242)

apply()
refresh()
