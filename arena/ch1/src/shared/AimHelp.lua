-- THE HIT: a little help with aiming for a thumb and a stick (ReplicatedStorage.AimHelp, only on the client). Never for the mouse, never for him: he still has to aim.
-- slow     near a man the look is slower (Control.slow)
-- follow   while a finger or a stick moves, the view goes along a little with a man who moves
-- bend     a bullet that just misses him turns a little to the middle of his chest. Never to the head, never through cover, never to somebody with the attribute Spare
--
-- AimHelp.bend(origin, direction) -> direction    every shot asks once, before the spread is put on it (shotgun: once for the middle of all pellets). Mouse, setting off, nobody there: the same vector
-- AimHelp.on(boolean)                             setting AIM HELP (Settings "aim" is heard by itself)
-- AimHelp.target() -> model | nil                 who is helped with right now
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local PhysicsService = game:GetService("PhysicsService")
local RS = game:GetService("ReplicatedStorage")
local Control = require(RS:WaitForChild("Control"))
local Grabbed = require(RS:WaitForChild("Grabbed"))

local AimHelp = {}
local player = Players.LocalPlayer
local rad, V3 = math.rad, Vector3.new
-- numbers for the normal picture. Through a scope all angles shrink with it and the distance grows, so on the glass it is the same help
local RANGE = 90 -- studs
local NEAR, FAR = 2.2, 3.4 -- degrees beside the line from his hip to his head: full help, no help any more
local SLOW = 0.55 -- the look at full help
local FOLLOW, MOST = 0.35, 25 -- share of his movement the view goes along, degrees per second at most
local BEND = 0.9 -- degrees a bullet turns at most
local KEEP = 0.4 -- seconds before another man can take over the help
local IDLE = 0.25 -- no finger and no stick for so long: the view does not move by itself
local LOOK = 0.1 -- seconds between two looks whether he can be seen

local wanted = true -- the setting
local active = false -- help is on in this frame
local slow = 1
local best, bestAt, lastYaw, lastPitch = nil, 0, nil, nil
local touchedAt, fingers, sticks = -9, 0, false
local seen = {} -- man -> can be seen now (asked ten times a second, only for the three nearest to the middle)
local lookAt = 0
local first, second, third, a1, a2, a3 -- the three nearest to the middle and their angles

function AimHelp.on(on)
	wanted = on == true
end
function AimHelp.target()
	return active and best or nil
end

-- ===== who plays with what =====
local PAD = { [Enum.UserInputType.Gamepad1] = true, [Enum.UserInputType.Gamepad2] = true, [Enum.UserInputType.Gamepad3] = true, [Enum.UserInputType.Gamepad4] = true }
local device = nil -- "touch", "pad" or nil = mouse and keys
local function input(kind)
	if kind == Enum.UserInputType.Touch then
		device = "touch"
	elseif PAD[kind] then
		device = "pad"
	elseif kind == Enum.UserInputType.Keyboard or string.sub(kind.Name, 1, 5) == "Mouse" then
		device = nil
	end
end
if UIS.TouchEnabled and not UIS.MouseEnabled then
	device = "touch"
else
	input(UIS:GetLastInputType())
end
UIS.LastInputTypeChanged:Connect(input)
UIS.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch then
		fingers += 1
	end
end)
UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch then
		fingers = math.max(0, fingers - 1)
		touchedAt = os.clock()
	end
end)
UIS.WindowFocusReleased:Connect(function()
	fingers = 0
end)
UIS.InputChanged:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.Thumbstick1 or i.KeyCode == Enum.KeyCode.Thumbstick2 then
		sticks = i.Position.Magnitude > 0.2
		touchedAt = sticks and os.clock() or touchedAt
	end
end)

-- ===== who counts =====
local folder, men, wires = nil, {}, {} -- the list is kept up to date, so nothing has to be collected every frame
local function hook()
	local now = workspace:FindFirstChild("Enemies")
	if now == folder then
		return
	end
	for _, w in ipairs(wires) do
		w:Disconnect()
	end
	table.clear(wires)
	folder, men = now, now and now:GetChildren() or {}
	if now then
		wires[1] = now.ChildAdded:Connect(function(m)
			table.insert(men, m)
		end)
		wires[2] = now.ChildRemoved:Connect(function(m)
			local i = table.find(men, m)
			if i then
				table.remove(men, i)
			end
			if best == m then
				best = nil
			end
		end)
	end
end
local eyes, shots = RaycastParams.new(), RaycastParams.new() -- what hides him, what a bullet meets
for _, p in ipairs({ eyes, shots }) do
	p.FilterType, p.IgnoreWater = Enum.RaycastFilterType.Exclude, true
	if PhysicsService:IsCollisionGroupRegistered("Sight") then
		p.CollisionGroup = "Sight"
	end
end
local function leaveOut()
	hook()
	local mine, loose = { workspace.CurrentCamera }, workspace:FindFirstChild("Loose")
	if player.Character then
		table.insert(mine, player.Character)
	end
	if loose then
		table.insert(mine, loose)
	end
	shots.FilterDescendantsInstances = mine
	if folder then
		mine = table.clone(mine)
		table.insert(mine, folder)
	end
	eyes.FilterDescendantsInstances = mine
end
leaveOut()
local GONE = { beaten = true, gone = true }
local function counts(m)
	local h = m:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 or m:GetAttribute("Spare") or m:GetAttribute("Dead") or GONE[m:GetAttribute("State")] then
		return false
	end
	local who = Grabbed.who(m)
	return who == nil or who == "duel"
end
-- how many degrees the middle of the picture is beside the line from his hip to his head. nil = not in front of me, too far away
local function beside(view, m, range)
	local torso, head = m:FindFirstChild("Torso"), m:FindFirstChild("Head")
	if not (torso and head) then
		return nil
	end
	local b = view:PointToObjectSpace(head.Position)
	if b.Z > -1 or b.Z < -range or math.abs(b.X) > 4 - b.Z * 0.12 then -- far beside him: nothing to work out
		return nil
	end
	local a = view:PointToObjectSpace(torso.CFrame * V3(0, -1, 0))
	if a.Z > -0.5 then
		return nil
	end
	local ax, ay, bx, by = a.X / -a.Z, a.Y / -a.Z, b.X / -b.Z, b.Y / -b.Z
	local dx, dy = bx - ax, by - ay
	local u = math.clamp(-(ax * dx + ay * dy) / math.max(dx * dx + dy * dy, 1e-9), 0, 1)
	local x, y = ax + dx * u, ay + dy * u
	return math.deg(math.atan(math.sqrt(x * x + y * y)))
end
local function clear(from, m)
	return not workspace:Raycast(from, m.Torso.Position - from, eyes) or not workspace:Raycast(from, m.Head.Position - from, eyes)
end

-- ===== every frame, before the look is read =====
local function off()
	active, best, lastYaw, slow, Control.slow = false, nil, nil, 1, 1
end
RunService:BindToRenderStep("AimHelp", Enum.RenderPriority.Camera.Value - 2, function(dt)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not wanted or not device or not hum or hum.Health <= 0 or not player:GetAttribute("GunName") or player:GetAttribute("Duel") or not Control.free("look") or not Control.free("act") then
		if active or Control.slow ~= 1 then
			off()
		end
		return
	end
	local now = os.clock()
	if not active then
		active, lookAt = true, 0
		leaveOut()
	end
	if not folder or folder.Parent ~= workspace then
		leaveOut()
		if not folder then
			return
		end
	end
	local view, zoom = workspace.CurrentCamera.CFrame, Control.zoom()
	local range, near, far = RANGE / zoom, NEAR * zoom, FAR * zoom
	first, second, third, a1, a2, a3 = nil, nil, nil, 1e9, 1e9, 1e9
	for _, m in ipairs(men) do
		local a = beside(view, m, range)
		if a and a < a3 and counts(m) then
			if a < a1 then
				first, second, third, a1, a2, a3 = m, first, second, a, a1, a2
			elseif a < a2 then
				second, third, a2, a3 = m, second, a, a2
			else
				third, a3 = m, a
			end
		end
	end
	if now - lookAt >= LOOK then
		lookAt = now
		table.clear(seen)
		for _, m in ipairs({ first, second, third }) do
			seen[m] = clear(view.Position, m) or nil
		end
	end
	-- the one nearest to the middle. Whoever has the help keeps it for a moment, so it does not jump between two who stand side by side
	local m, a = nil, nil
	if first and seen[first] then
		m, a = first, a1
	elseif second and seen[second] then
		m, a = second, a2
	elseif third and seen[third] then
		m, a = third, a3
	end
	if m and a > far then
		m = nil
	end
	if best and best ~= m and now - bestAt < KEEP and seen[best] and best.Parent == folder and counts(best) then
		local mine = beside(view, best, range)
		if mine and mine <= far then
			m, a = best, mine
		end
	end
	if m ~= best then
		best, bestAt, lastYaw = m, now, nil
	end
	local much = m and 1 - math.clamp((a - near) / (far - near), 0, 1) or 0
	slow += (1 + (SLOW - 1) * much - slow) * (1 - math.exp(-dt * 16))
	Control.slow = slow > 0.995 and 1 or slow
	if not m then
		return
	end
	-- he walks, or I walk past him: the view goes along a part of it, but only while I do something myself
	local to = m.Torso.Position - view.Position
	local yaw, pitch = math.atan2(-to.X, -to.Z), math.asin(math.clamp(to.Y / to.Magnitude, -1, 1))
	if lastYaw and (fingers > 0 or sticks or now - touchedAt < IDLE) then
		local top = rad(MOST) * zoom * dt
		local dy = math.clamp(((yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi) * FOLLOW * much, -top, top)
		local dp = math.clamp((pitch - lastPitch) * FOLLOW * much, -top, top)
		if math.abs(dy) + math.abs(dp) > 1e-6 then
			Control.turn(math.deg(dy), math.deg(dp))
		end
	end
	lastYaw, lastPitch = yaw, pitch
end)
player.CharacterAdded:Connect(function()
	off()
end)

-- ===== the shot =====
local function manOf(part) -- the man this part belongs to
	local m = part
	while m and m.Parent ~= folder do
		m = m.Parent
	end
	return m
end
function AimHelp.bend(origin, dir)
	if not active or not folder then
		return dir
	end
	local zoom = Control.zoom()
	local range, most = RANGE / zoom, rad(BEND) * zoom
	local unit = dir.Unit
	local hit = workspace:Raycast(origin, unit * range, shots)
	if hit and manOf(hit.Instance) then -- the straight shot meets somebody: it is his own
		return dir
	end
	local man, angle, way
	for _, m in ipairs(men) do
		local torso = m:FindFirstChild("Torso")
		if torso then
			local to = torso.Position - origin
			local far = to.Magnitude
			local cos = far > 0.1 and unit:Dot(to) / far or -1
			if far < range and cos > 0.9 then
				local a = math.acos(math.min(cos, 1))
				if a < (angle or most + math.atan(2.2 / far)) and counts(m) then -- farther beside him no small turn would help
					man, angle, way = m, a, to / far
				end
			end
		end
	end
	if not man or angle < 1e-4 or workspace:Raycast(origin, man.Torso.Position - origin, eyes) then -- his chest is behind something: he is safe there
		return dir
	end
	local k = math.min(1, most / angle)
	local new = (unit * math.sin((1 - k) * angle) + way * math.sin(k * angle)) / math.sin(angle)
	local on = workspace:Raycast(origin, new * range, shots)
	if on and manOf(on.Instance) == man and on.Instance.Name ~= "Head" and not on.Instance:IsDescendantOf(man.Head) then
		return new * dir.Magnitude
	end
	return dir -- cover in between, or it would be his head
end

task.spawn(function() -- the setting. In the menu it is a switch
	local Settings = require(RS:WaitForChild("Settings"))
	Settings.changed("aim", function(v)
		wanted = v ~= false
	end)
	wanted = Settings.get("aim") ~= false
end)

return AimHelp
