local ServerStorage = game:GetService("ServerStorage")
local template = ServerStorage:WaitForChild("DummyTemplate")
local HOME = template:GetPivot().Position

local function rnd(a, b)
	return a + math.random() * (b - a)
end

local function spawnDummy()
	local d = template:Clone()
	d.Name = "Dummy"
	d.Parent = workspace
	local hum = d:WaitForChild("Humanoid")
	local hrp = d:WaitForChild("HumanoidRootPart")
	hrp:SetNetworkOwner(nil)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { d }
	local alive, panicUntil, lastHP, nextPick = true, 0, hum.Health, 0

	local function pick(origin, dir, spread, dist)
		for _ = 1, 14 do
			local a = math.rad(rnd(-spread, spread))
			local base = dir or Vector3.new(math.cos(math.rad(rnd(0, 360))), 0, math.sin(math.rad(rnd(0, 360))))
			local fl = CFrame.fromAxisAngle(Vector3.yAxis, a) * base
			local target = origin + fl.Unit * dist
			if (target - HOME).Magnitude > 34 then
				target = HOME + (target - HOME).Unit * 30
			end
			local from = hrp.Position
			local flat = Vector3.new(target.X, from.Y, target.Z)
			if not workspace:Raycast(from, flat - from, params) then
				local g = workspace:Raycast(flat + Vector3.new(0, 2, 0), Vector3.new(0, -10, 0), params)
				if g then return g.Position end
			end
		end
	end

	hum.HealthChanged:Connect(function(hp)
		if hp < lastHP then
			panicUntil = os.clock() + rnd(5, 8)
			nextPick = 0
		end
		lastHP = hp
	end)
	hum.Died:Connect(function()
		alive = false
		hrp.Anchored = true
		task.delay(7, function()
			d:Destroy()
			spawnDummy()
		end)
	end)
	task.spawn(function()
		while alive and d.Parent do
			local now = os.clock()
			local panic = now < panicUntil
			hum.WalkSpeed = panic and 18 or 6
			if now >= nextPick then
				local target
				if panic then
					local from = d:GetAttribute("HitFrom") or (hrp.Position - hrp.CFrame.LookVector * 10)
					local away = (hrp.Position - from) * Vector3.new(1, 0, 1)
					if away.Magnitude < 0.1 then away = Vector3.xAxis end
					target = pick(hrp.Position, away.Unit, 65, rnd(14, 24))
					nextPick = now + rnd(0.9, 1.6)
				elseif math.random() < 0.3 then
					hum:MoveTo(hrp.Position)
					nextPick = now + rnd(1.5, 4)
				else
					target = pick(HOME, nil, 180, rnd(3, 16))
					nextPick = now + rnd(4, 8)
				end
				if target then hum:MoveTo(target) end
			end
			task.wait(0.2)
		end
	end)
end

spawnDummy()
