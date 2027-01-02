-- helpers of the tests for armed men (run by tests/brains/run.py, server side). Y = the yard, everything it prints is read by run.py
local Players, RS, RunService = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService")
local SSS, SS = game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local V, CF = Vector3.new, CFrame.new
local Y = { base = 0, t0 = os.clock(), bad = 0, lamps = {}, data = { men = {}, loops = {}, marks = {} } }
function Y.now() return os.clock() - Y.t0 end
function Y.say(...) print(string.format("%6.2f", Y.now()), ...) end
function Y.fail(...) Y.bad += 1 print("BAD", string.format("%.2f", Y.now()), ...) end
function Y.check(ok, ...) if ok then print("OK ", string.format("%.2f", Y.now()), ...) else Y.fail(...) end return ok end
W.i = W.i or 1
local map = Instance.new("Model") map.Name = "Yard" .. W.i
local F = {}
for _, n in { "Marks", "Areas", "Uses" } do F[n] = Instance.new("Folder") F[n].Name = n F[n].Parent = map end
Y.map, Y.F = map, F
function Y.box(name, x0, x1, z0, z1, y0, y1, more)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.Position = name, true, V(x1 - x0, y1 - y0, z1 - z0), V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	p.Color, p.Material, p.TopSurface, p.BottomSurface = Color3.fromRGB(116, 112, 104), Enum.Material.Concrete, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = more and more.into and F[more.into] or map
	for k, v in more and more.attr or {} do p:SetAttribute(k, v) end
	return p
end
function Y.area(name, x0, x1, z0, z1, attr)
	local p = Y.box(name, x0, x1, z0, z1, 0, 10, { into = "Areas", attr = attr })
	p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch = 1, false, false, false
	return p
end
function Y.mark(name, x, z, lx, lz) -- like the maps make them: the lower side is the ground
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = name, true, false, false, false, 1, V(1, 0.4, 1)
	p.CFrame = CFrame.lookAt(V(x, 0.2, z), V(lx or x, 0.2, lz or z - 5))
	p.Parent = F.Marks
	return p
end
function Y.lamp(id, x, z, lit, o) -- hangs 12 high, lights a round piece of floor
	o = o or {}
	table.insert(Y.lamps, { id = id, pos = { x, o.y or 12, z }, range = lit * 2.2, lit = lit, angle = 120, zone = o.zone, flag = o.flag })
	local p = Y.box("Lamp_" .. id, x - 0.4, x + 0.4, z - 0.4, z + 0.4, (o.y or 12) + 0.3, (o.y or 12) + 0.8)
	p.CanCollide, p.CanQuery = false, false
	if W.watch then local s = Instance.new("SpotLight") s.Face, s.Angle, s.Range, s.Brightness, s.Parent = Enum.NormalId.Bottom, 110, lit * 2.2, 3, p end
end
function Y.camera(id, x, y, z, lx, lz, attr)
	local m = Instance.new("Model") m.Name = "Cam_" .. id
	local h = Instance.new("Part") h.Name, h.Anchored, h.CanCollide, h.CanQuery, h.Size, h.CFrame, h.Parent = "Head", true, false, false, V(0.7, 0.7, 1.4), CFrame.lookAt(V(x, y, z), V(lx, 0, lz)), m
	m:SetAttribute("GuardCamera", id)
	for k, v in attr or {} do m:SetAttribute(k, v) end
	m.Parent = map
	return m
end
function Y.layout(L, inside) -- a real map: its boxes, marks, areas, lamps (layout.py). inside(x, z) = only this part of it
	for _, b in L.boxes do if not inside or inside((b[2] + b[3]) / 2, (b[4] + b[5]) / 2) then Y.box(b[1], b[2], b[3], b[4], b[5], b[6], b[7]) end end
	for n, m in L.marks do
		local p = Y.mark(n, m[1], m[3], m[4], m[5])
		p.CFrame += V(0, m[2], 0)
	end
	for _, a in L.areas do
		local b = a[2]
		local p = Y.box(a[1], b[1], b[2], b[5], b[6], b[3], b[4], { into = "Areas", attr = a[3] })
		p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch = 1, false, false, false
	end
	for _, l in L.lamps do table.insert(Y.lamps, l) end
end
function Y.cam(eye, to, angle) workspace:SetAttribute("YardCam", string.format("%g,%g,%g:%g,%g,%g:%g", eye.X, eye.Y, eye.Z, to.X, to.Y, to.Z, angle or 50)) end -- where the film camera stands (run.py --watch without --cam)
function Y.open(night) -- the map is ready: light list, data of a mission that nobody plays, then the world hears of it
	local bp = workspace:FindFirstChild("EnemyTestYard") if bp then bp:Destroy() end
	_G["YardLook" .. W.i] = { sky = { clock = night == false and 14 or 23 }, lamps = Y.lamps } -- run.py has made two modules that give these two away
	_G["YardMission" .. W.i] = { id = "YARD" .. W.i, data = Y.data }
	if night == false then map:SetAttribute("Brightness", 2.2) map:SetAttribute("ClockTime", 14) end -- Graphics makes a day of it: films want light
	map.Parent = workspace
	workspace:SetAttribute("MapReady", map.Name)
	workspace:SetAttribute("Mission", "YARD" .. W.i)
	Y.Hub, Y.Senses, Y.Stealth, Y.Vitals = require(SSS:WaitForChild("EnemyHub")), require(SSS:WaitForChild("Senses")), require(SSS:WaitForChild("Stealth")), require(SSS:WaitForChild("Vitals"))
	while not Y.Hub.known("Boss") do task.wait() end
	if not W.mute then
		Y.Hub.Alarm:Connect(function(m, s) Y.say("STATE", m:GetAttribute("Who") or m.Name, s) end)
		Y.Hub.Reached:Connect(function(m, mark) Y.say("REACHED", m:GetAttribute("Who") or m.Name, mark) end)
		Y.Hub.News:Connect(function(w) Y.say("NEWS", w) end)
	end
	Y.Hub.Died:Connect(function(m, how) Y.say("DOWN", m:GetAttribute("Who") or m.Name, how) end)
	Y.Hub.News:Connect(function(w) Y.news[w] = (Y.news[w] or 0) + 1 end)
	-- hits are counted. god: nothing happens to him, each time he would have fallen is a sample
	local V_, old = Y.Vitals, Y.Vitals.hurt
	Y.hurtWas = old
	V_.hurt = function(plr, dmg, from, kind)
		Y.hits += 1 Y.damage += dmg
		if Y.god then
			Y.life = (Y.life or 100) - dmg
			if Y.life <= 0 then table.insert(Y.falls, Y.now() - Y.lifeAt) Y.life, Y.lifeAt = 100, Y.now() end
			return
		end
		return old(plr, dmg, from, kind)
	end
end
Y.news, Y.hits, Y.damage, Y.falls, Y.lifeAt = {}, 0, 0, {}, 0
function Y.man(who, kind, x, z, lx, lz, more) -- born as the director does it
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = who, true, false, false, false, 1, V(2, 1, 2)
	p.CFrame = CFrame.lookAt(V(x, Y.base + 0.5, z), V(lx, Y.base + 0.5, lz))
	for k, v in more or {} do if type(v) ~= "table" then p:SetAttribute(k, v) end end
	p:SetAttribute("Enemy", kind) p:SetAttribute("Who", who) p:SetAttribute("Group", more and more.group or "G")
	p.Parent = SS
	Y.data.men[who] = more or {}
	local m = Y.Hub.spawn(p)
	if not m then Y.fail("nobody was born:", who, kind) end
	return m
end
function Y.char() local plr = Players:GetPlayers()[1] or Players.PlayerAdded:Wait() local c = plr.Character or plr.CharacterAdded:Wait() c:WaitForChild("HumanoidRootPart") return c, plr end
function Y.player(x, z, lx, lz)
	local c = Y.char()
	c.HumanoidRootPart.Anchored = false
	c:PivotTo(CFrame.lookAt(V(x, Y.base + 3, z), V(lx or x, Y.base + 3, lz or z - 5)))
	c.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
	return c
end
function Y.crouch(on) Y.char():SetAttribute("Crouching", on) end
function Y.walk(points, speed, stop) -- along these points { {x, z}, ... }; stop() = true ends it
	local c = Y.char()
	local root = c.HumanoidRootPart
	for _, q in points do
		local p = V(q[1], Y.base + 3, q[2])
		local till = Y.now() + (root.Position - p).Magnitude / speed + 2
		while Y.now() < till do
			local d = (p - root.Position) * V(1, 0, 1)
			if d.Magnitude < 0.6 then break end
			if stop and stop() then root.AssemblyLinearVelocity = Vector3.zero return false end
			local dt = RunService.Heartbeat:Wait()
			c:PivotTo(CFrame.lookAt(root.Position + d.Unit * math.min(speed * dt, d.Magnitude), root.Position + d.Unit * 30))
			root.AssemblyLinearVelocity = d.Unit * speed
		end
	end
	root.AssemblyLinearVelocity = Vector3.zero
	return true
end
function Y.exposed(p) -- would one of them see somebody there now?
	for _, m in Y.Hub.men() do
		local r = m.HumanoidRootPart
		local d = (p - r.Position) * V(1, 0, 1)
		local aim = m:GetAttribute("AimAt")
		aim = aim and ((aim - r.Position) * V(1, 0, 1))
		local dot = d.Magnitude > 0.1 and math.max(d.Unit:Dot(r.CFrame.LookVector), aim and aim.Magnitude > 0.5 and d.Unit:Dot(aim.Unit) or -1) or 1
		if d.Magnitude < 4 or d.Magnitude < 48 and dot > (m:GetAttribute("Light") and 0.72 or 0.35) and (d.Magnitude < 22 or Y.Senses.lit(p) > 0.3 or m:GetAttribute("Light")) and Y.Senses.clear(r.Position + V(0, 1.4, 0), p + V(0, -0.6, 0)) then return m end
	end
	return nil
end
function Y.sneak(points, longest) -- a careful player: crouched, in small steps, only when nobody would see him there. false = he waited too long
	local c = Y.char()
	local root = c.HumanoidRootPart
	Y.crouch(true)
	for _, q in points do
		local goal = V(q[1], Y.base + 3, q[2])
		local stop = Y.now() + (longest or 45)
		while true do
			local d = (goal - root.Position) * V(1, 0, 1)
			if d.Magnitude < 0.7 then break end
			if Y.now() > stop then return false end
			local a, b = root.Position + d.Unit * math.min(2, d.Magnitude), root.Position + d.Unit * math.min(7, d.Magnitude)
			if not Y.exposed(a) and not Y.exposed(b) or Y.exposed(root.Position) then
				Y.walk({ { a.X, a.Z } }, 6)
			else
				task.wait()
			end
		end
	end
	return true
end
function Y.wait(fn, seconds, what)
	local stop = Y.now() + seconds
	while not fn() do
		if Y.now() > stop then if what then Y.fail("waited", seconds, "s in vain for", what) end return false end
		task.wait()
	end
	return true
end
function Y.st(m) return m and m:GetAttribute("State") end
function Y.track(m, every) -- where he is, for reading
	task.spawn(function()
		local r, last = m:FindFirstChild("HumanoidRootPart"), ""
		while m.Parent and r and r.Parent do
			local s = string.format("%s %s aware %s%s%s at %.0f %.0f v %.1f", m:GetAttribute("Who") or m.Name, tostring(Y.st(m)), tostring(m:GetAttribute("Aware") or 0), m:GetAttribute("Aim") and " AIM" or "", m:GetAttribute("Crouch") and " LOW" or "", r.Position.X, r.Position.Z, (r.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude)
			if s ~= last then print("TRK", string.format("%.2f", Y.now()), s) last = s end
			task.wait(every or 0.5)
		end
	end)
end
function Y.over() -- everything goes, the next test may begin
	print("OVER", Y.bad, "bad")
	Y.Hub.clear()
	Y.Vitals.hurt = Y.hurtWas
	local c, plr = Y.char()
	c:SetAttribute("Crouching", nil)
	Y.Vitals.heal(plr)
	for _, n in { "MapReady", "Mission", "Falls" } do workspace:SetAttribute(n, nil) end
	map:Destroy()
	Y.dead = true
	workspace:SetAttribute("TestOver", Y.bad == 0 and "ok" or "bad")
end
Y.char()
