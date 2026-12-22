-- THE HIT: what you see when a bullet hits you (StarterPlayerScripts). A soft red arc points to where it came from, the edges go red,
-- the head is thrown a little. With little health left the picture gets grey and the edges beat slowly.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Sounds = require(RS:WaitForChild("GunSounds"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local playerHit = RS:WaitForChild("PlayerHit")
local RED = Color3.fromRGB(150, 12, 10)
local LOW = 40 -- health from which it gets grey
local ARC_TIME = 1.2

local gui = Instance.new("ScreenGui")
gui.Name = "HurtFlash"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = player:WaitForChild("PlayerGui")

local function seq(...)
	local a, k = { ... }, {}
	for i = 1, #a, 2 do
		k[#k + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1])
	end
	return NumberSequence.new(k)
end
local edges = {}
for _, e in ipairs({ { 1, 0.28, 0, 0, 90 }, { 1, 0.28, 0, 0.72, -90 }, { 0.2, 1, 0, 0, 0 }, { 0.2, 1, 0.8, 0, 180 } }) do
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = 0, RED, 1
	f.Size, f.Position = UDim2.fromScale(e[1], e[2]), UDim2.fromScale(e[3], e[4])
	local g = Instance.new("UIGradient")
	g.Rotation, g.Transparency = e[5], seq(0, 0, 1, 1)
	g.Parent = f
	f.Parent = gui
	edges[#edges + 1] = f
end
-- an arc is the upper end of a circle line: a gradient hides the rest and turns to the shooter
local arcs, arcAt = {}, 0
local function arc()
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size, f.SizeConstraint = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.56, 0.56), Enum.SizeConstraint.RelativeYY
	f.BackgroundTransparency, f.Visible = 1, false
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness = Color3.fromRGB(190, 26, 22), 7
	s.Parent = f
	local g = Instance.new("UIGradient")
	g.Transparency = seq(0, 0, 0.03, 0.2, 0.09, 1, 1, 1)
	g.Parent = s
	f.Parent = gui
	return { frame = f, stroke = s, turn = g, born = -10 }
end
for i = 1, 4 do
	arcs[i] = arc()
end
local grey = Instance.new("ColorCorrectionEffect")
grey.Name, grey.Enabled, grey.Parent = "HurtColor", false, Lighting

local flash, last = 0, nil
local p, v = Vector3.zero, Vector3.zero -- how far the head is thrown: up, side, tilt (degrees)
local applied = CFrame.identity
playerHit.OnClientEvent:Connect(function(origin, damage)
	flash = math.min(1, flash + 0.3 + (typeof(damage) == "number" and damage or 8) * 0.03)
	Sounds.play("hit_me")
	if typeof(origin) ~= "Vector3" then
		return
	end
	arcAt = arcAt % #arcs + 1
	arcs[arcAt].from, arcs[arcAt].born = origin, os.clock()
	local side = camera.CFrame.RightVector:Dot((origin - camera.CFrame.Position).Unit)
	v += Vector3.new(14 + math.random() * 10, side * 16 + (math.random() - 0.5) * 8, side * 40 + (math.random() - 0.5) * 16)
end)

RunService:BindToRenderStep("HurtFlash", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local now = os.clock()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local health = hum and hum.Health or 100
	local low = health > 0 and math.clamp((LOW - health) / LOW, 0, 1) or 0
	-- edges and colour
	flash = math.max(0, flash - dt * 1.7)
	local beat = low * (0.42 + 0.16 * math.sin(now * 6.5))
	local red = math.max(flash * 0.62, beat)
	if red ~= last then
		last = red
		for _, f in ipairs(edges) do
			f.BackgroundTransparency = 1 - red
		end
		grey.Enabled = red > 0.01
		grey.Saturation, grey.Contrast = -0.55 * low, 0.08 * low
	end
	-- arcs: stay on the shooter while you turn
	for _, a in ipairs(arcs) do
		local age = now - a.born
		if age < ARC_TIME then
			local d = a.from - camera.CFrame.Position
			local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
			look = Vector3.new(look.X, 0, look.Z)
			a.turn.Rotation = 90 + math.deg(math.atan2(d:Dot(right), d:Dot(look.Magnitude > 0.01 and look.Unit or look)))
			a.stroke.Transparency = age < 0.08 and 0.15 or 0.15 + 0.85 * ((age - 0.08) / (ARC_TIME - 0.08)) ^ 1.5
			a.stroke.Thickness = math.max(4, camera.ViewportSize.Y * 0.015)
		end
		a.frame.Visible = age < ARC_TIME
	end
	-- the head: thrown by the bullet, back in a third of a second, the aim stays where you had it
	v += (-p * 260 - v * 24) * math.min(dt, 1 / 30)
	p += v * math.min(dt, 1 / 30)
	if health <= 0 then
		p, v = Vector3.zero, Vector3.zero
	end
	if p.Magnitude > 0.002 or applied ~= CFrame.identity then
		local kick = p.Magnitude > 0.002 and CFrame.Angles(math.rad(p.X), math.rad(-p.Y), math.rad(p.Z)) or CFrame.identity
		camera.CFrame *= applied:Inverse() * kick
		applied = kick
	end
end)
