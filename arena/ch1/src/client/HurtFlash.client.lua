-- THE HIT: what you see and hear when something hits you (StarterPlayerScripts). A soft red arc points to where it came from, the edges go red,
-- the head is thrown a little. With little health left the picture gets grey and the edges beat slowly.
-- PlayerHit (server, Vitals): from where or nil, damage, kind "bullet" | "blade" | "fall" | "fist". Fists show nothing here: they fire ReplicatedStorage.HurtHere(from, strength 0..1) at the moment of contact.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Control = require(RS:WaitForChild("Control"))
local Motion = require(RS:WaitForChild("GunMotion"))
local Sound = require(RS:WaitForChild("MoveSounds"))

local player = Players.LocalPlayer
local playerHit = RS:WaitForChild("PlayerHit")
local here = RS:FindFirstChild("HurtHere") or Instance.new("BindableEvent")
here.Name, here.Parent = "HurtHere", RS
local RED = Color3.fromRGB(150, 12, 10)
local LOW = 40 -- health from which it gets grey
local ARC_TIME = 1.2

local gui = Instance.new("ScreenGui")
gui.Name = "HurtFlash"
gui.ScreenInsets = Enum.ScreenInsets.None -- to the very edge of the glass, also beside the notch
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
	f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency, f.Visible = 0, RED, 1, false
	f.Size, f.Position = UDim2.fromScale(e[1], e[2]), UDim2.fromScale(e[3], e[4])
	local g = Instance.new("UIGradient")
	g.Rotation, g.Transparency = e[5], seq(0, 0, 1, 1)
	g.Parent = f
	f.Parent = gui
	edges[#edges + 1] = f
end
-- an arc is the end of a circle line that points to the shooter: a gradient turns to him and hides the rest. Turned, a gradient is longer (corner to corner),
-- so the arc lies farther inside of it: one row of numbers for every eighth of the way to 45 degrees, or slanting shots would have no arc
local arcs, arcAt = {}, 0
local LONG, BENT = math.sqrt(2) - 1, {}
for i = 0, 8 do
	local function at(degrees) -- where on the gradient the circle is, so far beside its end
		return 0.5 - 0.5 * math.cos(math.rad(degrees)) / (1 + LONG * i / 8)
	end
	BENT[i] = seq(0, 0, math.max(0.002, at(0)), 0, at(20), 0.2, at(35), 1, 1, 1)
end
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
	g.Transparency = BENT[0]
	g.Parent = s
	f.Parent = gui
	return { frame = f, stroke = s, turn = g, bent = 0, born = -10, much = 1 }
end
for i = 1, 4 do
	arcs[i] = arc()
end
local dabs = {} -- red paint thrown on the edges of the picture
do
	local Ui = require(RS:WaitForChild("Ui"))
	for _, e in { { -0.10, 0.02, 0.6, 0.95, -14 }, { 0.94, -0.30, 0.72, 0.7, 30 }, { 0.93, 0.72, 0.5, 0.52, -60 } } do -- x (width), y, wide, high (height), turned
		local o = Ui.paint(gui, "DabWhite", 0, 0, 0, 0, { Name = "Paint", ImageColor3 = Color3.fromRGB(190, 24, 20), ImageTransparency = 1, Rotation = e[5], Position = UDim2.fromScale(e[1], e[2]), SizeConstraint = Enum.SizeConstraint.RelativeYY, Size = UDim2.fromScale(e[3], e[4]), ZIndex = 0 })
		table.insert(dabs, o)
	end
end
local grey = Instance.new("ColorCorrectionEffect") -- it hangs on the camera: Lighting belongs to Graphics alone
grey.Name, grey.Enabled, grey.Parent = "HurtColor", false, workspace.CurrentCamera

local flash, shown, greyed = 0, 0, 0
local head = Motion.vec() -- how far the head is thrown: up, to the side, tilt (degrees)
local function point(from, much) -- an arc toward him. Several bullets of the same man keep one arc fresh
	local eye, now = workspace.CurrentCamera.CFrame.Position, os.clock()
	local way = (from - eye) * Vector3.new(1, 0, 1)
	for _, a in ipairs(arcs) do
		if now - a.born < ARC_TIME and way.Magnitude > 0.1 then
			local old = (a.from - eye) * Vector3.new(1, 0, 1)
			if old.Magnitude > 0.1 and old.Unit:Dot(way.Unit) > 0.97 then
				a.from, a.born, a.much = from, now, math.max(a.much, much)
				return
			end
		end
	end
	arcAt = arcAt % #arcs + 1
	local a = arcs[arcAt]
	a.from, a.born, a.much = from, now, much
end
local function throw(from, much) -- the bullet pushes the head up, away from where it came, and tilts it
	local cf = workspace.CurrentCamera.CFrame
	local side = from and (from - cf.Position).Magnitude > 0.1 and cf.RightVector:Dot((from - cf.Position).Unit) or 0
	head.v += Vector3.new(14 + math.random() * 10, side * 16 + (math.random() - 0.5) * 8, side * 40 + (math.random() - 0.5) * 16) * much
end
playerHit.OnClientEvent:Connect(function(from, damage, kind)
	if kind == "fist" then
		return
	end
	damage = typeof(damage) == "number" and damage or 8
	flash = math.min(1, flash + 0.3 + damage * 0.03)
	if kind == "fall" then
		Sound.play("fight_fall", nil, math.clamp(0.6 + damage * 0.02, 0.6, 1.2))
		head.v += Vector3.new(-30, 0, (math.random() < 0.5 and -1 or 1) * 18) -- the chin goes down
		return
	end
	Sound.play("hit_me", nil, math.clamp(0.75 + damage * 0.03, 0.8, 1.25))
	if typeof(from) == "Vector3" then
		point(from, 1)
		throw(from, 1)
	end
end)
here.Event:Connect(function(from, strength) -- a fist: the blow itself throws the view (FightRules), here only the sign where it came from
	strength = math.clamp(strength or 1, 0, 1)
	flash = math.min(1, flash + 0.25 + 0.35 * strength)
	if typeof(from) == "Vector3" then
		point(from, strength)
	end
end)

local beatAt = 0
RunService:BindToRenderStep("HurtFlash", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local now, camera = os.clock(), workspace.CurrentCamera
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local health = hum and hum.Health or 100
	local low = health > 0 and math.clamp((LOW - health) / LOW, 0, 1) or 0
	-- his heart: the closer to the end, the faster
	if low > 0.25 and now >= beatAt then
		beatAt = now + 1.25 - 0.45 * low
		Sound.play("heart", nil, 0.5 + 0.7 * low)
	end
	-- edges and colour
	flash = math.max(0, flash - dt * 1.7)
	local red = math.max(flash * 0.62, low * (0.42 + 0.16 * math.sin(now * 6.5)))
	if math.abs(red - shown) > 0.004 or red == 0 and shown ~= 0 then
		shown = red
		for _, f in ipairs(edges) do
			f.Visible, f.BackgroundTransparency = red > 0, 1 - red
		end
		for _, o in dabs do
			o.ImageTransparency = 1 - math.min(0.8, red * 1.15)
		end
	end
	greyed += (low - greyed) * (1 - math.exp(-dt * 5)) -- it goes and comes softly
	if greyed < 0.004 and low == 0 then
		greyed = 0
	end
	local on = greyed > 0
	if on or grey.Enabled then
		grey.Enabled, grey.Saturation, grey.Contrast = on, -0.55 * greyed, 0.08 * greyed
		if grey.Parent ~= camera then
			grey.Parent = camera
		end
	end
	-- arcs: they stay on the shooter while you turn
	for _, a in ipairs(arcs) do
		local age = now - a.born
		local see = age < ARC_TIME
		if see then
			local d = a.from - camera.CFrame.Position
			local look, right = camera.CFrame.LookVector * Vector3.new(1, 0, 1), camera.CFrame.RightVector
			local way = math.atan2(d:Dot(right), d:Dot(look.Magnitude > 0.01 and look.Unit or look))
			a.turn.Rotation = 90 + math.deg(way)
			local bent = math.floor((math.abs(math.sin(way)) + math.abs(math.cos(way)) - 1) / LONG * 8 + 0.5)
			if a.bent ~= bent then
				a.bent, a.turn.Transparency = bent, BENT[bent]
			end
			local fade = age < 0.08 and 0.15 or 0.15 + 0.85 * ((age - 0.08) / (ARC_TIME - 0.08)) ^ 1.5
			a.stroke.Transparency = 1 - (1 - fade) * a.much
			a.stroke.Thickness = math.max(4, camera.ViewportSize.Y * 0.015)
		end
		if a.frame.Visible ~= see then
			a.frame.Visible = see
		end
	end
	-- the head: thrown by the bullet, back in a third of a second. It is only a lean: the aim stays where you had it
	if health <= 0 then
		head.p, head.v = Vector3.zero, Vector3.zero
	end
	Motion.spring(head, Vector3.zero, 2.57, 0.744, dt)
	local p = head.p
	if p.Magnitude > 0.002 or head.v.Magnitude > 0.02 then
		Control.lean("hurt", Vector3.new(p.X, -p.Y, p.Z))
	else
		head.p, head.v = Vector3.zero, Vector3.zero
		Control.lean("hurt", nil)
	end
end)
