-- M3 HIS EYES: HOLD (client). The stick under the left thumb becomes HOLD, the right thumb looks and shoots. First on the strap, then with a man on it.
--   Grip.strap() -> play      hangs on Marco's tow strap and slides to the next roof. Let go = he falls beside the roof and climbs up again. Event strap:done
--   Grip.man() -> play        holds the red cap over the yard. Three slips = black. Flags: pulled ends it, lost = the other man is at the edge: black
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Control, Places, Ui = require(RS:WaitForChild("Control")), require(RS:WaitForChild("Places")), require(RS:WaitForChild("Ui"))
local Kit, data = require(script.Parent:WaitForChild("M3_Kit")), require(script.Parent:WaitForChild("M3_Data"))
local player = Players.LocalPlayer
local Grip = {}
local V = Vector3.new
local KEYS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.LeftShift] = true, [Enum.UserInputType.MouseButton2] = true, [Enum.KeyCode.ButtonL2] = true, [Enum.KeyCode.ButtonL1] = true }

local function thumb(play)
	return Kit.pad(play, { name = "M3Hold", word = "HOLD", left = 112, bottom = 112, size = 92, area = true, key = "SPACE", keys = KEYS })
end
local function pulse(pad, t, urgent) -- it calls for the thumb
	if pad.button then
		pad.button:on(pad.on or urgent and math.sin(t * 14) > 0)
	elseif pad.text then
		pad.text:color((pad.on or math.sin(t * 14) > 0) and Ui.C.SAY or Ui.C.RED)
	end
end

function Grip.strap()
	local play = Kit.new()
	local a, b = Kit.at("CableTop"), Kit.at("CableEnd")
	local root, char = Kit.root()
	if not (a and b and root) then
		Kit.event("strap:done")
		return play
	end
	local token = Control.take("ride", { "move", "act", "arms" }, { tag = "strap", noStick = true, longest = 12 })
	play:keep(token or function() end)
	local pad = thumb(play)
	local arm = Kit.arm(play, 0.5)
	local band = Instance.new("Part") -- the strap over the cable
	band.Name, band.Size, band.Color, band.Material = "Strap", V(0.22, 1.7, 0.08), Color3.fromRGB(196, 116, 44), Enum.Material.Fabric
	band.Anchored, band.CanCollide, band.CanQuery, band.CanTouch, band.Parent = true, false, false, false, workspace.CurrentCamera
	play:keep(band)
	local from, away = root.CFrame.Position, 0
	local T, t, wait = math.max(2.2, (b - a).Magnitude / 19), 0, 0.9 -- wait: he takes it, the thumb goes down
	local flat = (b - a) * V(1, 0, 1)
	local face = CFrame.lookAt(Vector3.zero, flat).Rotation
	local turn = Kit.turner(flat, 0.45, -4)
	Kit.sound("strap_on")
	local slid
	play:step(function(dt)
		root, char = Kit.root()
		if not root then
			return
		end
		pulse(pad, t + wait, not pad.on)
		turn(dt)
		if wait > 0 then
			wait -= dt * (pad.on and 2 or 0.6) -- who is quick goes at once
		else
			t += dt
			if not slid then
				slid = true
				Kit.sound("strap_slide")
			end
		end
		away = pad.on and 0 or away + (wait > 0 and 0 or dt)
		local u = math.min(1, t / T)
		local k = u * u * (1.6 - 0.6 * u) -- his weight takes him, at the end he is fast
		local at = a:Lerp(b, k) + V(0, 3 - math.sin(math.pi * k) * 1.3, 0)
		at = from:Lerp(at, math.min(1, (0.9 - wait) / 0.6))
		if away > 0.45 and u < 0.93 then -- both hands open
			play:stop()
			return
		end
		root.CFrame = face + at
		root.AssemblyLinearVelocity = u > 0 and flat.Unit * (flat.Magnitude / T) * 0.9 or Vector3.zero
		if u >= 1 then
			root.AssemblyLinearVelocity = flat.Unit * 13
			Kit.event("strap:done")
			play:stop()
		end
	end, Enum.RenderPriority.Camera.Value - 3) -- before the camera looks where he hangs
	play:step(function() -- behind it: his arm goes with his eyes
		local eye = workspace.CurrentCamera.CFrame.Position
		local grab = eye + face * V(-0.4, 0.85, -2.5)
		band.CFrame = face + grab + V(0, 0.95, 0)
		arm(eye + face * V(-0.75, -1.5, -1.1), grab)
	end)
	return play
end

function Grip.man()
	local play = Kit.new()
	local G = data.grip
	local spot = Places.mark("Hold")
	local token = Control.take("talk", { "move" }, { tag = "hold", stay = true, noStick = true })
	play:keep(token or function() end)
	local pad = thumb(play)
	local arm = Kit.arm(play, 0.5)
	local camera = workspace.CurrentCamera
	local root, char = Kit.root()
	if root and spot then
		char:PivotTo((spot + V(0, 3, 0)) * root.CFrame:ToObjectSpace(char:GetPivot()))
		root.AssemblyLinearVelocity = Vector3.zero
	end
	player:SetAttribute("Crouch", true)
	play:keep(function()
		player:SetAttribute("Crouch", false)
	end)
	local has = char and char:FindFirstChildOfClass("Tool") -- the right hand has a pistol: the one he holds, else the one he owns. In Mission 2 the silenced one takes the place of the first
	local pack, pistols = player:FindFirstChild("Backpack"), { "USP Compact", "USP Compact SD", "Desert Eagle" }
	if not (has and table.find(pistols, has.Name)) then
		for _, name in pistols do
			if pack and pack:FindFirstChild(name) then
				Control.hand(name)
				break
			end
		end
	end
	Kit.sound("cloth_grab")
	local yaw0 = spot and Kit.angles(spot.LookVector) or 0
	local turn = Kit.turner(spot and spot.LookVector or camera.CFrame.LookVector, 0.45, -48) -- down to his hand
	local led = true
	local t, slips, open, slide, jolt = 0, 0, G.wait, 0, 0 -- open: seconds until the next slip while the thumb is up
	local first = true
	local late -- since he can be pulled up
	local out = false
	local function lose()
		if not out then
			out = true
			Kit.event("lost") -- black, the mission starts again from the checkpoint
		end
	end
	local function slip()
		slips += 1
		jolt = 1
		open = G.again
		Kit.sound("cloth_struggle")
		if slips >= G.slips then
			lose()
		end
	end
	local marks = {} -- three short lines beside HOLD: what is left
	for i = 1, G.slips do
		local l = Instance.new("Frame")
		l.Name, l.BorderSizePixel, l.BackgroundColor3, l.AnchorPoint = "Left" .. i, 0, Ui.C.SAY, Vector2.new(0.5, 0.5)
		l.Size = UDim2.fromOffset(Ui.px(16), math.max(2, Ui.px(2)))
		l.Parent = Kit.gui()
		marks[i] = play:keep(l)
	end
	play:step(function(dt)
		t += dt
		if out then
			return
		end
		if Kit.flag("lost") then
			lose()
			return
		end
		if pad.on then
			first, open, play.let = false, G.again, false
		else
			open -= dt
			if not first and not play.let then -- the hand slides in the same moment he lets go
				play.let = true
				slip()
			elseif open <= 0 then
				slip()
			end
		end
		if Kit.flag("canPull") then
			late = (late or 0) + dt
			if late > G.pull then -- his strength ends
				late = 0
				slip()
			end
		end
		pulse(pad, t, not pad.on)
		for i, l in ipairs(marks) do
			local left = i <= G.slips - slips
			l.BackgroundTransparency = left and 0 or 0.75
			local x, y
			if pad.button then
				local g = pad.button.gui
				local p = g.AbsolutePosition - Kit.gui().AbsolutePosition
				x, y = p.X + g.AbsoluteSize.X / 2, p.Y - Ui.px(12)
			else
				x, y = Ui.px(80), Kit.gui().AbsoluteSize.Y - Ui.px(140)
			end
			l.Position = UDim2.fromOffset(x + (i - 2) * Ui.px(21), y)
		end
		-- his head turns 130 degrees to each side (the man with the Uzi comes from behind his shoulder, at 107), his body lies there
		slide += (slips * 0.5 - slide) * math.min(1, dt * 9)
		jolt = math.max(0, jolt - dt * 2.4)
		local strain = 0.12 + 0.18 * math.min(1, t / 20)
		Control.lean("m3hold", V(math.sin(t * 7.3) * strain + jolt * jolt * 3, math.sin(t * 5.1) * strain, jolt * jolt * -4))
		local _, body = nil, Kit.root()
		if body then
			local man = Places.man("SPY")
			local his = man and (man:FindFirstChild("Right Arm") or man:FindFirstChild("HumanoidRootPart"))
			local edge = Kit.at("SpyHang")
			local hand = edge and V(edge.X, (Places.mark("Hold") or CFrame.new(edge)).Position.Y - 0.6 - slide, edge.Z) or his and his.Position
			local up = man and (man:FindFirstChild("Left Arm") and man["Left Arm"].CFrame.UpVector.Y < man["Right Arm"].CFrame.UpVector.Y and man["Left Arm"] or man:FindFirstChild("Right Arm"))
			if up and up.CFrame.UpVector.Y < 0 then -- he reaches up: I hold his wrist, not his hair
				hand = (up.CFrame * CFrame.new(0, -0.82, 0)).Position
			end
			if hand then
				local eye = camera.CFrame.Position
				arm(eye + body.CFrame.RightVector * -1 - V(0, 1.5, 0) + spot.LookVector * 0.4, hand)
			end
		end
	end)
	play:step(function(dt)
		if led then
			led = turn(dt)
		elseif Control.free("camera") then
			local eye = camera.CFrame
			local yaw, pitch = Kit.angles(eye.LookVector)
			local d = math.clamp(Kit.off(yaw0, yaw), -130, 130)
			local p = math.clamp(pitch, -72, 40)
			if math.abs(Kit.off(yaw0 + d, yaw)) > 0.01 or p ~= pitch then
				camera.CFrame = CFrame.new(eye.Position) * CFrame.Angles(0, math.rad(yaw0 + d), 0) * CFrame.Angles(math.rad(p), 0, 0)
			end
		end
	end, Enum.RenderPriority.Camera.Value + 3)
	play:keep(function()
		Control.lean("m3hold", nil)
	end)
	return play
end
return Grip
