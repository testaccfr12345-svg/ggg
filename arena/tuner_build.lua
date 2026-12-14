local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local old = SPS:FindFirstChild("GunTuner")
if old then old:Destroy() end
local s = Instance.new("LocalScript")
s.Name = "GunTuner"
s.Source = [==[local Players = game:GetService("Players")
local player = Players.LocalPlayer
local v = { 0, 0, 0, 0, 0, 0 }
local names = { "X", "Y", "Z", "RX", "RY", "RZ" }
local fine = false
local bases = {}

local function apply()
	local folder = workspace:FindFirstChild("NPCs")
	if not folder then return end
	local off = CFrame.new(v[1], v[2], v[3]) * CFrame.Angles(math.rad(v[4]), math.rad(v[5]), math.rad(v[6]))
	for _, m in ipairs(folder:GetChildren()) do
		local g = m:FindFirstChild("AKM")
		local h = g and g.PrimaryPart
		local w = h and h:FindFirstChild("Weld")
		if w then
			if not bases[w] then bases[w] = w.C0 end
			w.C0 = bases[w] * off
		end
	end
	player:SetAttribute("GunTune", string.format("%.3f %.3f %.3f %.1f %.1f %.1f", v[1], v[2], v[3], v[4], v[5], v[6]))
end

local gui = Instance.new("ScreenGui")
gui.Name = "GunTuner"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local frame = Instance.new("Frame")
frame.Position = UDim2.new(0, 10, 0.5, -170)
frame.Size = UDim2.fromOffset(200, 340)
frame.BackgroundColor3 = Color3.new(0, 0, 0)
frame.BackgroundTransparency = 0.35
frame.Parent = gui
local labels = {}
local function btn(text, x, y, w, cb)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, 38)
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 20
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	b.Parent = frame
	b.Activated:Connect(cb)
	return b
end
for i, n in ipairs(names) do
	local y = 6 + (i - 1) * 44
	btn("-", 6, y, 44, function()
		v[i] -= (i <= 3 and (fine and 0.01 or 0.05) or (fine and 1 or 5))
		labels[i].Text = n .. " " .. (i <= 3 and string.format("%.2f", v[i]) or string.format("%d", v[i]))
		apply()
	end)
	local l = Instance.new("TextLabel")
	l.Position = UDim2.fromOffset(52, y)
	l.Size = UDim2.fromOffset(96, 38)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = 18
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Text = n .. " 0"
	l.Parent = frame
	labels[i] = l
	btn("+", 150, y, 44, function()
		v[i] += (i <= 3 and (fine and 0.01 or 0.05) or (fine and 1 or 5))
		labels[i].Text = n .. " " .. (i <= 3 and string.format("%.2f", v[i]) or string.format("%d", v[i]))
		apply()
	end)
end
local stepB
stepB = btn("Step: big", 6, 6 + 6 * 44, 92, function()
	fine = not fine
	stepB.Text = fine and "Step: small" or "Step: big"
end)
btn("Reset", 102, 6 + 6 * 44, 92, function()
	for i = 1, 6 do
		v[i] = 0
		labels[i].Text = names[i] .. " 0"
	end
	apply()
end)]==]
s.Parent = SPS
return "ok"
