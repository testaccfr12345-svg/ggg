-- helpers of the tests for people without a gun (run by tests/actors/run.py, server side). A = arena, everything it prints is read by run.py
local Players, RS, RunService = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService")
local SSS, SS, CS = game:GetService("ServerScriptService"), game:GetService("ServerStorage"), game:GetService("CollectionService")
local A = { t0 = os.clock(), bad = 0, solids = {} }
local Clock = require(RS:WaitForChild("Clock"))
function A.now() return os.clock() - A.t0 end
function A.say(...) print("T  ", string.format("%.2f", A.now()), ...) end
function A.fail(...) A.bad += 1 print("BAD", string.format("%.2f", A.now()), ...) end
function A.check(ok, ...) if ok then print("OK ", string.format("%.2f", A.now()), ...) else A.fail(...) end return ok end
local top = Instance.new("Model") top.Name = "Arena" top.Parent = workspace -- it is the map of this test
local inMap = Instance.new("Folder") inMap.Name = "Marks" inMap.Parent = top
workspace:SetAttribute("MapReady", "Arena")
A.top = top
function A.box(name, x0, x1, z0, z1, y0, y1, color) -- a solid box, run.py draws it
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.Position = name, true, Vector3.new(x1 - x0, y1 - y0, z1 - z0), Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	p.Color = color or Color3.fromRGB(120, 118, 112)
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = top
	table.insert(A.solids, p)
	print(string.format("BOX %s|%g|%g|%g|%g|%g|%g", name, x0, x1, z0, z1, y0, y1))
	return p
end
local both = Instance.new("Folder") -- as the director makes it
local places, men = Instance.new("Folder"), Instance.new("Folder")
both.Name, places.Name, men.Name = "Places", "Marks", "Men"
places.Parent, men.Parent, both.Parent = both, both, SS
function A.mark(name, x, y, z, lx, lz, more) -- like the director makes them
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = name, true, false, false, false, 1, Vector3.new(2, 1, 2)
	local at = Vector3.new(x, y + 0.5, z)
	p.CFrame = lx and CFrame.lookAt(at, Vector3.new(lx, at.Y, lz)) or CFrame.new(at)
	for k, v in more or {} do p:SetAttribute(k, v) end
	p:Clone().Parent = inMap
	p.Parent = places
	print(string.format("MARK %s|%g|%g|%g", name, x, y, z))
	return p
end
function A.spot(name) return places:FindFirstChild(name) end
A.Hub = require(SSS:WaitForChild("EnemyHub"))
function A.man(who, kind, x, y, z, lx, lz, more) -- a man of the mission is born, his way is written down
	local p = A.mark(who, x, y, z, lx, lz, more)
	inMap[who]:Destroy()
	p.Parent = men
	p:SetAttribute("Enemy", kind) p:SetAttribute("Who", who)
	if p:GetAttribute("Group") == nil then p:SetAttribute("Group", who) end
	local m = A.Hub.spawn(p)
	if not m then A.fail("nobody was born:", who, kind) return nil, p end
	if kind ~= "Crowd" then A.track(m, who) end
	return m, p
end
function A.order(who, what, where, more) -- as the director does it: a mark goes as a part
	return A.Hub.order(who, what, type(where) == "string" and places:FindFirstChild(where) or where, more)
end
A.heard = {} -- what the Hub told
A.Hub.Reached:Connect(function(m, mark) table.insert(A.heard, tostring(m:GetAttribute("Who") or m.Name) .. ":" .. mark) A.say("REACHED", m:GetAttribute("Who") or m.Name, mark) end)
A.Hub.Alarm:Connect(function(m, s) A.say("STATE", m:GetAttribute("Who") or m.Name, s) end)
A.Hub.Said:Connect(function(m, id) local L = require(RS.Lines).get(id) A.say("SAYS", m:GetAttribute("Who") or m.Name, id, L and L.text or "?") end)
A.Hub.Died:Connect(function(m, how) A.say("DOWN", m:GetAttribute("Who") or m.Name, how) end)
function A.reached(who, mark, seconds) return A.wait(function() return table.find(A.heard, who .. ":" .. mark) ~= nil end, seconds, who .. " at " .. mark) end
function A.player(at, look) -- the player to a place, feet on it
	local plr = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
	local c = plr.Character or plr.CharacterAdded:Wait()
	c:WaitForChild("HumanoidRootPart")
	c:PivotTo(CFrame.lookAt(at + Vector3.new(0, 3, 0), Vector3.new((look or at + Vector3.zAxis).X, at.Y + 3, (look or at + Vector3.zAxis).Z)))
	return c
end
function A.walk(points, speed) -- the player goes along these points (he is moved like a thing: the test looks at the others, not at him)
	local c = Players:GetPlayers()[1].Character
	local root, hum = c.HumanoidRootPart, c.Humanoid
	for _, p in points do
		local stop = A.now() + (root.Position - p).Magnitude / speed + 2
		while A.now() < stop do
			local d = (p - root.Position) * Vector3.new(1, 0, 1)
			if d.Magnitude < 0.6 then break end
			local dt = RunService.Heartbeat:Wait()
			c:PivotTo(CFrame.lookAt(root.Position + d.Unit * math.min(speed * dt, d.Magnitude), root.Position + d.Unit * 30))
			root.AssemblyLinearVelocity = d.Unit * speed
		end
	end
	root.AssemblyLinearVelocity = Vector3.zero
end
local rays = RaycastParams.new()
rays.FilterType, rays.RespectCanCollide = Enum.RaycastFilterType.Include, true
rays.FilterDescendantsInstances = { top }
local inside = OverlapParams.new()
inside.FilterType, inside.RespectCanCollide = Enum.RaycastFilterType.Include, true
inside.FilterDescendantsInstances = { top }
A.free = {} -- model -> true: he may be inside of things now (sits, jumps)
function A.track(m, name, seconds) -- writes where he is ten times a second and looks for walls he went through. In a fist fight the client moves him: nobody counts his jumps then
	local root = m:FindFirstChild("HumanoidRootPart")
	local last, n, inn, worst = root.Position, 0, 0, 0
	local con
	con = RunService.Heartbeat:Connect(function(dt)
		if not root:IsDescendantOf(workspace) or seconds and A.now() > seconds then con:Disconnect() return end
		local at = root.Position
		local through = (at - last).Magnitude > 0.01 and workspace:Raycast(last, at - last, rays)
		local ghost = root.CollisionGroup == "Ghost" or root.Anchored
		if through and not ghost then A.fail(name, "went through", through.Instance.Name, "at", at) end
		if not ghost and #workspace:GetPartBoundsInBox(root.CFrame, Vector3.new(1.4, 1.4, 0.7), inside) > 0 then
			inn += 1
			if inn == 6 then A.fail(name, "stands inside", workspace:GetPartBoundsInBox(root.CFrame, Vector3.new(1.4, 1.4, 0.7), inside)[1].Name, "at", at) end
		else inn = 0 end
		if (at - last).Magnitude / dt > (root.CollisionGroup == "Ghost" and 70 or 34) and not A.jumps and not m:GetAttribute("Duel") then A.fail(name, string.format("jumped %.2f studs in one frame", (at - last).Magnitude), "at", at, "from", last) end
		last = at
		n += 1
		if n % 3 == 0 then
			local _, yaw = root.CFrame:ToOrientation()
			local function g(k) local v = m:GetAttribute(k) if typeof(v) == "Vector3" then v = string.format("(%.0f,%.0f)", v.X, v.Z) end return tostring(v == nil and "-" or v) end
			print(string.format("TRK %s|%.2f|%.2f|%.2f|%.2f|%.0f|%s|%s|%s|%s|%s|%s|%s", name, A.now(), at.X, at.Y, at.Z, math.deg(yaw), g("State"), g("Pose"), g("Act"), g("LookAt"), g("Hold"), g("Seat"), g("Talk")))
		end
	end)
	return con
end
function A.wait(fn, seconds, what)
	local stop = A.now() + seconds
	while not fn() do
		if A.now() > stop then A.fail("waited", seconds, "s in vain for", what) return false end
		task.wait()
	end
	return true
end
function A.over() print("OVER", A.bad, "bad") workspace:SetAttribute("TestOver", A.bad == 0 and "ok" or "bad") end
