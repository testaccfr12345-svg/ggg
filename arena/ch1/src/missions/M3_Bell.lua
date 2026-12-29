-- M3 HIS EYES: twelve strokes at noon (client). A shot is only quiet while the bell sounds.
-- The rope creaks 0.8 s before a stroke, a ring closes with it (Scope.ring), the first one comes too early to shoot and teaches that. Everything runs on Clock: the pause stops the bell.
--   Bell.start() -> play
-- Events: breath (first time he holds it) · bell:creak · hit:<WHO> · bell:heard a shot beside the stroke · bell:twelve somebody still stands · bell:thirteen
-- The rifle: the tool AWM with its own script, here only its moment is judged. As long as that tool is not in the game this play has a shot of its own; the sight is Scope's in both cases.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Control, Places, Ui = require(RS:WaitForChild("Control")), require(RS:WaitForChild("Places")), require(RS:WaitForChild("Ui"))
local Late = require(RS:WaitForChild("Late"))
local Kit, data = require(script.Parent:WaitForChild("M3_Kit")), require(script.Parent:WaitForChild("M3_Data"))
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
	local camera = workspace.CurrentCamera
	local hands, up = tower(play)
	local at = Places.mark("BellHands")
	local spot = at and at.Position + V(0, 8, 0)
	local heard = Kit.flag("heard") ~= nil

	-- ----- the times of the strokes
	local strokes = { Kit.now() + B.first }
	for i, g in ipairs(B.gaps) do
		strokes[i + 1] = strokes[i] + g
	end
	local twelve = #strokes
	local n, creaked = 1, 0 -- the stroke that comes next, the last one that has creaked
	local function judge(t) -- in the frame of the press. A stroke is loud for 0.35 s before and after
		if heard then
			return
		end
		for _, s in ipairs(strokes) do
			if math.abs(s - t) <= B.window then
				return
			end
		end
		heard = true
		Kit.event("bell:heard")
	end

	-- ----- the view never goes lower than the edges of the three roofs: down there are people
	local edge
	for _, name in ipairs({ "FAR1", "FAR2", "FAR3" }) do
		for _, b in ipairs(Places.boxes()[name] or {}) do
			local y = b.cf.Position.Y - b.half.Y + 0.5 -- the floor of the box: the roof itself
			edge = math.min(edge or y, y)
		end
	end
	play:step(function() -- right behind Control's camera: it holds in the same picture
		if edge and Scope.active() == "awm" and Control.free("camera") then
			local eye = camera.CFrame
			local yaw, pitch = Kit.angles(eye.LookVector)
			local low = math.deg(math.atan2(edge - eye.Position.Y, 175))
			local p = math.clamp(pitch, low, 24)
			if p ~= pitch then
				camera.CFrame = CFrame.new(eye.Position) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(p), 0, 0)
			end
		end
	end, Enum.RenderPriority.Camera.Value + 3)

	-- ----- only the three lookout roofs can be shot at: on the church tower and on the square FIRE is dead
	local function atRoof()
		local eye = camera.CFrame
		local yaw, pitch = Kit.angles(eye.LookVector)
		for _, name in ipairs({ "FAR1", "FAR2", "FAR3" }) do
			for _, b in ipairs(Places.boxes()[name] or {}) do
				local d = b.cf.Position - eye.Position
				local far = Vector3.new(d.X, 0, d.Z).Magnitude
				local floor = b.cf.Position.Y - b.half.Y - eye.Position.Y
				local y = Kit.angles(d)
				if math.abs(Kit.off(y, yaw)) < math.deg(math.atan2(math.max(b.half.X, b.half.Z) + 3, far)) and pitch > math.deg(math.atan2(floor - 2, far)) and pitch < math.deg(math.atan2(floor + 14, far)) then
					return true
				end
			end
		end
		return false
	end
	play:step(function()
		player:SetAttribute("NoFire", not atRoof() or nil) -- from the hip, too
	end, Enum.RenderPriority.Camera.Value + 4)
	play:keep(function()
		player:SetAttribute("NoFire", nil)
	end)

	-- ----- the rifle
	local pack = player:FindFirstChild("Backpack")
	local tool = pack and pack:FindFirstChild("AWM") or player.Character and player.Character:FindFirstChild("AWM")
	if tool then
		Control.hand("AWM")
		task.spawn(function() -- it comes into the hand, then up to the eye: from there on AIM is his
			local limit = os.clock() + 4
			while play.alive and not player:GetAttribute("Scope") and os.clock() < limit do
				task.wait()
			end
			task.wait(0.5)
			local hud = player.PlayerGui:FindFirstChild("HitHUD")
			local e = hud and hud:FindFirstChild("AimPressed")
			if hud and not e then -- GunKit waits for it by this name, whoever makes it
				e = Instance.new("BindableEvent")
				e.Name, e.Parent = "AimPressed", hud
				task.wait(0.1)
			end
			if play.alive and e and not player:GetAttribute("Aiming") then
				e:Fire()
			end
		end)
		local rounds = tool:GetAttribute("Left") and tool:GetAttribute("Left").X
		play:on(tool:GetAttributeChangedSignal("Left"), function()
			local l = tool:GetAttribute("Left")
			if l and rounds and l.X < rounds then
				judge(Kit.now())
			end
			rounds = l and l.X
		end)
	else
		play:keep(Control.take("talk", { "act", "arms" }, { tag = "rifle", stay = true }) or function() end)
		local ready, kick = 0, 0
		local aim -- the button that brings the sight up again
		local function raise(on)
			if on then
				Scope.on("awm", { zoom = { 4, 8 } })
			else
				Scope.off()
			end
			aim:show(not on)
		end
		local function shoot()
			local t = Kit.now()
			if Scope.active() ~= "awm" or player:GetAttribute("NoFire") or t < ready or t < strokes[1] - B.window then -- before the first stroke the bolt is still open: nobody spoils it by touching FIRE too early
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
		aim = Kit.pad(play, { name = "M3Aim", word = "AIM", right = 196, bottom = 196, size = 56, key = "RIGHT MOUSE" })
		play:on(aim.down, function()
			raise(true)
		end)
		local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 5)
		for name, fn in pairs({ FireDown = shoot, AimPressed = function()
			raise(Scope.active() ~= "awm")
		end }) do
			local e = hud and hud:FindFirstChild(name)
			if hud and not e then -- the button AIM of Scope rings it, wherever it comes from
				e = Instance.new("BindableEvent")
				e.Name, e.Parent = name, hud
			end
			if e then
				play:on(e.Event, fn)
			end
		end
		play:on(UIS.InputBegan, function(i, typed) -- mouse and keys belong to the gun, as with every other gun
			if typed or Control.still() then
				return
			elseif i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.ButtonR2 then
				shoot()
			elseif i.UserInputType == Enum.UserInputType.MouseButton2 or i.KeyCode == Enum.KeyCode.ButtonL2 then
				raise(Scope.active() ~= "awm")
			end
		end)
		play:step(function(dt)
			kick = math.max(0, kick - dt * 3)
			Control.lean("m3rifle", kick > 0 and V(2.2, 0, 0.8) * kick * kick or nil)
			local down = Scope.active() ~= "awm"
			if down ~= play.down then -- he lowered it, or a hand of the game did
				play.down = down
				aim:show(down)
			end
		end)
		play:keep(function()
			Control.lean("m3rifle", nil)
			Scope.off()
		end)
		raise(true)
	end
	local turn = up and Kit.turner(up - camera.CFrame.Position, 0.7) -- the first look goes to the tower: there one sees what the ring means

	-- ----- he holds his breath for the first time: Marco
	local breathed = false
	local function breath()
		if not breathed and Scope.active() == "awm" then
			breathed = true
			task.delay(0.5, function()
				if play.alive then
					Kit.event("breath")
				end
			end)
		end
	end
	play:on(UIS.InputBegan, function(i)
		if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.RightShift or i.KeyCode == Enum.KeyCode.ButtonL3 then
			breath()
		elseif i.UserInputType == Enum.UserInputType.Touch then
			local box = player.PlayerGui:FindFirstChild("ScopeHud")
			local b = box and box:FindFirstChild("BREATH")
			local p = b and b.AbsolutePosition - box.AbsolutePosition
			local q = b and Vector2.new(i.Position.X, i.Position.Y) - b.AbsolutePosition
			if p and q.X > 0 and q.Y > 0 and q.X < b.AbsoluteSize.X and q.Y < b.AbsoluteSize.Y then
				breath()
			end
		end
	end)

	-- ----- the bell itself
	play:step(function(dt)
		local t = Kit.now()
		if turn then
			turn(dt)
		end
		local s = strokes[n]
		if not s then
			hands.pull(0)
			return
		end
		if creaked < n and t >= s - B.creak then
			creaked = n
			Kit.sound("rope_creak", spot)
			Kit.event("bell:creak")
			if not heard then
				Scope.ring(math.max(0.05, s - t), B.window)
			end
		end
		local u = math.clamp((t - s + B.creak) / B.creak, 0, 1)
		hands.pull(u * u * (3 - 2 * u))
		if t >= s then
			Kit.sound("bell_stroke", spot)
			hands.ring()
			n += 1
			if n > twelve and #men() > 0 and not heard then -- she rings on until the three are down. The red cap can count
				Kit.event(n == twelve + 1 and "bell:twelve" or "bell:thirteen")
				strokes[n] = s + B.last
			end
		end
	end)
	return play
end
return Bell
