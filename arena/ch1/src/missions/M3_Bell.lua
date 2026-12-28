-- M3 HIS EYES: twelve strokes at noon (client). A shot is only quiet while the bell sounds.
-- The rope creaks 0.8 s before a stroke, a ring closes with it, the first one comes too early to shoot and teaches that. Everything runs on Clock: the pause stops the bell.
--   Bell.start() -> play
-- Events: breath (first time he holds it) · hit:<WHO> · bell:heard a shot beside the stroke · bell:twelve somebody still stands · bell:thirteen
-- The rifle: the tool AWM with its own script and Scope when they are in the game. Until then the play has a shot, a sight, FIRE and HOLD of its own.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Control, Places, Ui = require(RS:WaitForChild("Control")), require(RS:WaitForChild("Places")), require(RS:WaitForChild("Ui"))
local Late = require(RS:WaitForChild("Late"))
local Kit, data, Glass = require(script.Parent:WaitForChild("M3_Kit")), require(script.Parent:WaitForChild("M3_Data")), require(script.Parent:WaitForChild("M3_Glass"))
local Scope = Late.get("Scope")
local player = Players.LocalPlayer
local Bell = {}
local B = data.bell
local FAR = { M3_1 = true, M3_2 = true, M3_3 = true }
local BOLT = 1.35 -- seconds between two shots
local V = Vector3.new

local function men()
	local list = {}
	for _, m in ipairs(workspace:FindFirstChild("Enemies") and workspace.Enemies:GetChildren() or {}) do
		if FAR[m:GetAttribute("Who")] and not m:GetAttribute("Dead") and not m:GetAttribute("Killed") then
			table.insert(list, m)
		end
	end
	return list
end

-- ===== up in the tower: two hands on the rope, a green scarf, the bell itself
local function tower(play)
	local at = Places.mark("BellHands")
	local bell
	for _, p in ipairs(Places.map():GetDescendants()) do
		if p:GetAttribute("Bell") then
			bell = p
			break
		end
	end
	local home = bell and bell:GetPivot()
	local parts = {}
	local function block(size, offset, color, turn)
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = size, color, Enum.Material.Fabric, true, false, false, false
		p.Parent = workspace.CurrentCamera
		table.insert(parts, { play:keep(p), CFrame.new(offset) * (turn or CFrame.identity) })
	end
	local coat, skin, green = Color3.fromRGB(66, 68, 74), Color3.fromRGB(202, 160, 130), Color3.fromRGB(58, 112, 74)
	block(V(0.5, 0.5, 0.5), V(0.1, 5, 0), skin)
	block(V(0.5, 0.5, 0.5), V(-0.1, 4.3, 0), skin)
	block(V(0.7, 1.9, 0.7), V(0.75, 4.4, 0.55), coat, CFrame.Angles(0.5, 0, 0.55))
	block(V(0.7, 1.9, 0.7), V(-0.8, 3.8, 0.55), coat, CFrame.Angles(0.5, 0, -0.55))
	block(V(1.5, 0.45, 1.2), V(0, 3.2, 1.3), green)
	block(V(0.45, 1.6, 0.2), V(0.75, 2.5, 0.7), green, CFrame.Angles(0, 0, 0.2))
	local s = { down = 0, swing = 0, v = 0 }
	play:step(function(dt)
		s.v += (-s.swing * 22 - s.v * 0.7) * dt
		s.swing += s.v * dt
		if bell then
			local top = home * CFrame.new(0, bell:IsA("BasePart") and bell.Size.Y / 2 or 2, 0)
			bell:PivotTo(top * CFrame.Angles(0, 0, math.rad(s.swing)) * top:ToObjectSpace(home))
		end
		if at then
			for _, p in ipairs(parts) do
				p[1].CFrame = CFrame.new(0, -s.down, 0) * at * p[2]
			end
		end
	end)
	play:keep(function()
		if bell and bell.Parent then
			bell:PivotTo(home)
		end
	end)
	function s.pull(u) -- 0 .. 1: the hands go down with the creak, up again after the stroke
		s.down = 1.5 * u
	end
	function s.ring()
		s.v = (s.swing >= 0 and -1 or 1) * 62
	end
	return s, at and at.Position + V(0, 5, 0)
end

function Bell.start()
	local play = Kit.new()
	local gui = Kit.gui()
	local camera = workspace.CurrentCamera
	local hands, up = tower(play)
	local at = Places.mark("BellHands")
	local spot = at and at.Position + V(0, 8, 0)

	-- ----- the times of the strokes
	local strokes = { Kit.now() + B.first }
	for i, g in ipairs(B.gaps) do
		strokes[i + 1] = strokes[i] + g
	end
	local twelve = #strokes
	local n, creaked = 1, 0 -- the stroke that comes next, the last one that has creaked
	local heard = Kit.flag("heard") ~= nil
	local quietUntil = strokes[1] - B.window -- before the first stroke the bolt is still open: nobody spoils it by touching FIRE too early
	local function near(t) -- seconds to the nearest stroke
		local d = 99
		for _, s in ipairs(strokes) do
			d = math.min(d, math.abs(s - t))
		end
		return d
	end

	-- ----- the ring
	local ring = Instance.new("Frame")
	ring.Name, ring.BackgroundTransparency, ring.AnchorPoint, ring.Position = "Ring", 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	Instance.new("UICorner", ring).CornerRadius = UDim.new(0.5, 0)
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness, edge.Parent = Ui.C.SAY, 1.5, ring
	ring.Parent = gui
	play:keep(ring)
	local goal = ring:Clone() -- the small one it closes on
	goal.Name = "Goal"
	goal.UIStroke.Transparency, goal.UIStroke.Thickness = 0.45, 1
	goal.Parent = gui
	play:keep(goal)
	local flash = 0 -- after a stroke: 1 .. 0
	local bad = 0

	-- ----- the shot, judged in the frame of the press
	local function judge(t)
		if heard then
			return
		end
		if near(t) <= B.window then
			return true
		end
		heard, bad = true, 1
		Kit.event("bell:heard")
		return false
	end

	-- ----- a sight of our own, as long as nobody else has one
	local tool = player:FindFirstChild("Backpack") and (player.Backpack:FindFirstChild("AWM") or player.Character and player.Character:FindFirstChild("AWM"))
	local scoped, token = false, nil
	local breath, held, breathed, t0 = B.breath, false, false, 0
	local ready = 0
	local kick = 0
	local parts -- what is only there while the sight is up
	local fire, hold, lower
	local low = -1 -- the sight never looks lower than the edges of the three roofs: down there are people
	for _, name in ipairs({ "FAR1", "FAR2", "FAR3" }) do
		for _, b in ipairs(Places.boxes()[name] or {}) do
			local box = b.box or b
			local y = typeof(box) == "Instance" and box.Position.Y - box.Size.Y / 2 or type(box) == "table" and box[5]
			if y then
				low = math.max(low, 0.6)
				play.edge = math.min(play.edge or 1e3, y)
			end
		end
	end
	local function raise(on)
		if on == scoped or not play.alive then
			return
		end
		scoped = on
		if on then
			token = Control.take("talk", { "act", "arms", "hud", "move" }, { tag = "rifle", stay = true, noStick = true })
			local p = Kit.new()
			parts = p
			if not play.scope then
				Glass.hole(p, "round")
				local w = Ui.px(1.5)
				for _, x in ipairs({ { UDim2.new(0.5, -Ui.px(26), 0.5, 0), UDim2.new(0, Ui.px(260), 0, w), Vector2.new(1, 0.5) }, { UDim2.new(0.5, Ui.px(26), 0.5, 0), UDim2.new(0, Ui.px(260), 0, w), Vector2.new(0, 0.5) }, { UDim2.new(0.5, 0, 0.5, Ui.px(26)), UDim2.new(0, w, 0, Ui.px(260)), Vector2.new(0.5, 0) }, { UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(w * 2, w * 2), Vector2.new(0.5, 0.5) } }) do
					local l = Instance.new("Frame")
					l.Name, l.BackgroundColor3, l.BackgroundTransparency, l.BorderSizePixel, l.Position, l.Size, l.AnchorPoint, l.ZIndex = "Hair", Color3.new(0, 0, 0), 0.15, 0, x[1], x[2], x[3], 0
					l.Parent = gui
					p:keep(l)
				end
			end
		else
			Control.lens(nil, 0.2)
			Control.lean("m3rifle", nil)
			if token then
				token:free({})
			end
			if parts then
				parts:stop()
			end
			token, parts = nil, nil
		end
		fire:show(on)
		hold:show(on)
		if lower.button then
			lower.button:word(on and "LOWER" or "AIM")
		end
	end
	local function shoot()
		local t = Kit.now()
		if not scoped or t < ready or t < quietUntil then
			return
		end
		ready = t + BOLT
		local eye = camera.CFrame
		local best, least = nil, 99
		for _, m in ipairs(men()) do
			for _, name in ipairs({ "Head", "Torso", "HumanoidRootPart" }) do
				local p = m:FindFirstChild(name)
				if p then
					local d = p.Position - eye.Position
					local a = math.deg(math.acos(math.clamp(d.Unit:Dot(eye.LookVector), -1, 1)))
					local wide = math.max(0.4, math.deg(1.15 / d.Magnitude)) -- a thumb is broader than a head
					if a < wide and a < least and Kit.clear(eye.Position, p.Position) then
						best, least = m, a
					end
				end
			end
		end
		judge(t)
		Kit.sound("awm_shot")
		kick = 1
		if best then
			best:SetAttribute("Killed", best:GetAttribute("Killed") or "shot") -- nobody shoots twice at him before the server knows
			Kit.event("hit:" .. best:GetAttribute("Who"))
		end
		task.delay(0.5, Kit.sound, "awm_bolt")
	end
	if tool then -- the real rifle: here only its moment is judged
		play.scope = true
		Control.hand("AWM")
		play:on(tool:GetAttributeChangedSignal("Left"), function()
			local l = tool:GetAttribute("Left")
			if l and play.rounds and l.X < play.rounds then
				judge(Kit.now())
			end
			play.rounds = l and l.X
		end)
		play.rounds = tool:GetAttribute("Left") and tool:GetAttribute("Left").X
	else
		fire = Kit.pad(play, { name = "M3Fire", icon = "Fire", word = "FIRE", red = true, right = 196, bottom = 112, size = 74, turn = true, key = "LEFT MOUSE", keys = { [Enum.UserInputType.MouseButton1] = true, [Enum.KeyCode.ButtonR2] = true } })
		hold = Kit.pad(play, { name = "M3Breath", word = "HOLD", left = 112, bottom = 112, size = 84, area = true, key = "SPACE", keys = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.LeftShift] = true, [Enum.KeyCode.ButtonL2] = true } })
		lower = Kit.pad(play, { name = "M3Lower", word = "LOWER", right = 67, bottom = 214, size = 52, key = "RIGHT MOUSE", keys = { [Enum.UserInputType.MouseButton2] = true, [Enum.KeyCode.ButtonB] = true } })
		if lower.text then
			lower.text.gui.Position = UDim2.new(1, -Ui.px(48), 1, -Ui.px(140))
		end
		play:on(fire.down, shoot)
		play:on(lower.down, function()
			raise(not scoped)
		end)
		play:keep(function()
			raise(false)
		end)
		raise(true)
		if up then -- the first look goes to the tower: there one sees what the ring means
			local eye = camera.CFrame
			local y0, p0 = Kit.angles(eye.LookVector)
			local y1, p1 = Kit.angles(up - eye.Position)
			play.turn = { Kit.off(y0, y1), p1 - p0, 0.7 }
		end
		play:step(function() -- right behind Control's camera: the edge holds in the same picture
			if scoped and Control.free("camera") then
				local eye = camera.CFrame
				local yaw, pitch = Kit.angles(eye.LookVector)
				local least = play.edge and math.deg(math.atan2(play.edge - eye.Position.Y, 170)) or low
				local p = math.clamp(pitch, math.max(low, least), 24)
				if p ~= pitch then
					camera.CFrame = CFrame.new(eye.Position) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(p), 0, 0)
				end
			end
		end, Enum.RenderPriority.Camera.Value + 3)
	end

	local lens
	play:step(function(dt)
		local t = Kit.now()
		-- the bell
		local s = strokes[n]
		if s then
			if creaked < n and t >= s - B.creak then
				creaked = n
				Kit.sound("rope_creak", spot)
			end
			local u = math.clamp((t - s + B.creak) / B.creak, 0, 1)
			hands.pull(u * u * (3 - 2 * u))
			if t >= s then
				Kit.sound("bell_stroke", spot)
				hands.ring()
				flash = 1
				n += 1
				if n == twelve + 1 then
					if #strokes == twelve and #men() > 0 and not heard then -- she rings once more. The red cap can count
						Kit.event("bell:twelve")
						strokes[n] = s + B.last
					end
				elseif n > twelve + 1 then
					Kit.event("bell:thirteen")
				end
			end
		else
			hands.pull(0)
		end
		flash, bad, kick = math.max(0, flash - dt * 2.2), math.max(0, bad - dt * 0.8), math.max(0, kick - dt * 3)
		-- the ring: from wide to the small one in the time of the creak
		local u = s and creaked == n and math.clamp((t - s + B.creak) / B.creak, 0, 1) or nil
		local small = Ui.px(38)
		local sight = scoped or play.scope and Scope.active() ~= nil
		goal.Visible, goal.Size = sight and not heard, UDim2.fromOffset(small, small)
		ring.Visible = sight and (not heard and (u ~= nil or flash > 0) or bad > 0)
		local r = u and small + (1 - u) * Ui.px(190) or small + (1 - flash) * Ui.px(26)
		ring.Size = UDim2.fromOffset(r, r)
		edge.Color = bad > 0 and Ui.C.RED or Ui.C.SAY
		edge.Thickness = u and 1.5 or 1.5 + flash * 2.5
		edge.Transparency = u and 0.6 - 0.6 * u or 1 - math.max(flash, bad)
		if play.scope then
			return
		end
		-- the breath
		if hold.on and scoped and breath > 0 then
			if not held then
				held = true
				Kit.sound("breath")
			end
			breath -= dt
			play.still = (play.still or 0) + dt
			if not breathed and play.still > 0.5 then
				breathed = true
				Kit.event("breath")
			end
		else
			if held then
				held = false
				Kit.sound("breath_out")
			end
			breath = math.min(B.breath, breath + (hold.on and 0 or dt * 1.2))
		end
		if not scoped then
			return
		end
		if play.turn then
			local k = math.min(1, dt / play.turn[3])
			Control.turn(play.turn[1] * k, play.turn[2] * k)
			play.turn = { play.turn[1] * (1 - k), play.turn[2] * (1 - k), play.turn[3] - dt }
			if play.turn[3] <= 0 then
				play.turn = nil
			end
		end
		-- close to a man the sight is narrow, between them wide enough to find the next one
		local eye, least = camera.CFrame, 99
		for _, m in ipairs(men()) do
			local p = m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
			if p then
				least = math.min(least, math.deg(math.acos(math.clamp((p.Position - eye.Position).Unit:Dot(eye.LookVector), -1, 1))))
			end
		end
		local want = least < (lens == 9 and 6 or 3.4) and 9 or 20
		if want ~= lens then
			lens = want
			Control.lens(want, 0.3)
		end
		-- the hand is never still, a held breath makes it nearly so
		t0 += dt
		local crouch = player:GetAttribute("Crouch") == true
		local wide = (held and 0.02 or breath <= 0.05 and 0.4 or crouch and 0.15 or 0.24)
		play.wide = (play.wide or wide) + (wide - (play.wide or wide)) * math.min(1, dt * 5)
		local w = play.wide
		Control.lean("m3rifle", V(math.sin(t0 * 1.7) * w + math.sin(t0 * 3.9 + 1) * w * 0.3 + kick * kick * 2.4, math.sin(t0 * 1.1 + 2) * w * 1.2, kick * kick * 0.8))
	end)
	return play
end
return Bell
