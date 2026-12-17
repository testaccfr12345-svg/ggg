local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local V = require(ReplicatedStorage:WaitForChild("GunConfig")).USP_Compact.View

local TITLES = { "ALL", "GUN ONLY", "RIGHT ARM", "LEFT ARM" }
local NAMES = { "X", "Y", "Z", "RX", "RY", "RZ" }
local baseHip, baseR, baseL = V.HipCF, V.RightArmCF, V.LeftArmCF
local vals = {}
for i = 1, #TITLES do
	vals[i] = { 0, 0, 0, 0, 0, 0 }
end
local sel, fine = 1, false

local function ang(v)
	return CFrame.Angles(math.rad(v[4]), math.rad(v[5]), math.rad(v[6]))
end
local function build(v, b)
	return CFrame.new(b.Position + Vector3.new(v[1], v[2], v[3])) * ang(v) * b.Rotation
end
local function fmt(cf)
	local t = { cf:GetComponents() }
	for j, n in ipairs(t) do
		t[j] = string.format("%.4f", n)
	end
	return "CFrame.new(" .. table.concat(t, ", ") .. ")"
end
local function solve()
	local a, p = vals[1], baseHip.Position
	local T = CFrame.new(p + Vector3.new(a[1], a[2], a[3])) * ang(a) * CFrame.new(-p)
	local gun = build(vals[2], baseHip)
	V.HipCF = T * gun
	V.RightArmCF = gun:Inverse() * baseHip * build(vals[3], baseR)
	V.LeftArmCF = gun:Inverse() * baseHip * build(vals[4], baseL)
end

local gui = Instance.new("ScreenGui")
gui.Name = "PistolTuner"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")
local frame = Instance.new("Frame")
frame.Position = UDim2.new(0, 10, 0.5, -185)
frame.Size = UDim2.fromOffset(212, 370)
frame.BackgroundColor3 = Color3.new(0, 0, 0)
frame.BackgroundTransparency = 0.35
frame.Parent = gui

local labels = {}
local copyBox, title
local function btn(text, x, y, w, parent, cb, repeatHold)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, 36)
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 18
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	b.AutoButtonColor = true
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
	title.Text = "< " .. TITLES[sel] .. " >"
	local v = vals[sel]
	for i, n in ipairs(NAMES) do
		labels[i].Text = n .. " " .. (i <= 3 and string.format("%.2f", v[i]) or string.format("%d", v[i]))
	end
	local lines = {}
	for _, k in ipairs({ "HipCF", "RightArmCF", "LeftArmCF" }) do
		table.insert(lines, k .. " = " .. fmt(V[k]) .. ",")
	end
	copyBox.Text = table.concat(lines, "\n")
end
local function apply()
	solve()
	refresh()
end

btn("<", 6, 6, 36, frame, function()
	sel = (sel - 2) % #TITLES + 1
	refresh()
end)
title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(44, 6)
title.Size = UDim2.fromOffset(124, 36)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = Color3.fromRGB(233, 185, 73)
title.Parent = frame
btn(">", 170, 6, 36, frame, function()
	sel = sel % #TITLES + 1
	refresh()
end)

for i, n in ipairs(NAMES) do
	local y = 48 + (i - 1) * 40
	local function step(sign)
		return function()
			vals[sel][i] += sign * (i <= 3 and (fine and 0.01 or 0.05) or (fine and 1 or 5))
			apply()
		end
	end
	btn("-", 6, y, 44, frame, step(-1), true)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(52, y)
	l.Size = UDim2.fromOffset(108, 36)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = 17
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Text = n
	l.Parent = frame
	labels[i] = l
	btn("+", 162, y, 44, frame, step(1), true)
end

local stepB
stepB = btn("Step: big", 6, 290, 98, frame, function()
	fine = not fine
	stepB.Text = fine and "Step: small" or "Step: big"
end)
btn("Reset", 108, 290, 98, frame, function()
	vals[sel] = { 0, 0, 0, 0, 0, 0 }
	apply()
end)

copyBox = Instance.new("TextBox")
copyBox.Position = UDim2.fromOffset(6, 330)
copyBox.Size = UDim2.fromOffset(200, 34)
copyBox.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
copyBox.TextColor3 = Color3.new(1, 1, 1)
copyBox.Font = Enum.Font.Code
copyBox.TextSize = 9
copyBox.TextXAlignment = Enum.TextXAlignment.Left
copyBox.TextYAlignment = Enum.TextYAlignment.Top
copyBox.TextWrapped = false
copyBox.ClipsDescendants = true
copyBox.MultiLine = true
copyBox.ClearTextOnFocus = false
copyBox.TextEditable = true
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
hideB.Position = UDim2.new(0, 10, 0.5, -225)

refresh()
