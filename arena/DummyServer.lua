local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local template = ServerStorage:WaitForChild("DummyTemplate")
local aimRemote = ReplicatedStorage:WaitForChild("DummyAim")
local HOME = template:GetPivot().Position

local LINES = {
	plea = {
		{ "Whoa, whoa! Please don't kill me!", "" },
		{ "Wait, wait, don't shoot!", "" },
		{ "I'm not armed, okay? I'm not armed!", "" },
		{ "Please... I have a family.", "" },
		{ "Okay, okay! Put the gun down, please!", "" },
		{ "No, no, no, please!", "" },
		{ "I didn't do anything, man!", "" },
	},
	pain = { { "Agh!", "" }, { "Argh!", "" }, { "Ugh!", "" } },
	scream = { { "Aaah!", "" }, { "Help!", "" }, { "Somebody help me!", "" }, { "Don't shoot!", "" } },
	death = { { "", "" } },
}

local function rnd(a, b)
	return a + math.random() * (b - a)
end

local current

local function spawnDummy()
	local d = template:Clone()
	d.Name = "Dummy"
	d.Parent = workspace
	local hum = d:WaitForChild("Humanoid")
	local hrp = d:WaitForChild("HumanoidRootPart")
	local torso = d:WaitForChild("Torso")
	local head = d:WaitForChild("Head")
	hrp:SetNetworkOwner(nil)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { d }
	local voice = Instance.new("Sound")
	voice.RollOffMaxDistance = 90
	voice.RollOffMinDistance = 8
	voice.Volume = 0.9
	voice.Parent = head
	local S = { state = "wander", alive = true, lastHP = hum.Health, nextPick = 0, aimer = nil, lastAim = 0, aimStart = 0, fleeUntil = 0, nextLine = 0, lastLine = {}, threat = nil }
	current = { model = d, S = S }

	local gui = Instance.new("BillboardGui")
	gui.Name = "Speech"
	gui.Size = UDim2.fromOffset(420, 44)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 90
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Enabled = false
	gui.Parent = head
	local bar = Instance.new("TextLabel")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.fromScale(0.5, 1)
	bar.Size = UDim2.fromOffset(0, 30)
	bar.AutomaticSize = Enum.AutomaticSize.X
	bar.BackgroundColor3 = Color3.new(0, 0, 0)
	bar.BackgroundTransparency = 0.22
	bar.BorderSizePixel = 0
	bar.Font = Enum.Font.FredokaOne
	bar.TextSize = 18
	bar.TextColor3 = Color3.new(1, 1, 1)
	bar.RichText = true
	bar.Text = ""
	bar.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = bar
	local sayToken = 0

	local function say(kind, force)
		local list = LINES[kind]
		if not list or #list == 0 or ((voice.IsPlaying or gui.Enabled) and not force) then return end
		local pick
		for _ = 1, 6 do
			pick = list[math.random(1, #list)]
			if pick ~= S.lastLine[kind] or #list == 1 then break end
		end
		S.lastLine[kind] = pick
		local text, id = pick[1], pick[2]
		if id ~= "" then
			voice:Stop()
			voice.SoundId = id
			voice.PlaybackSpeed = rnd(0.97, 1.03)
			voice:Play()
		end
		sayToken += 1
		if text == "" then
			gui.Enabled = false
			return
		end
		local tok = sayToken
		bar.Text = '<font color="#FFD23F">Civilian:</font> ' .. text
		gui.Enabled = true
		task.delay(math.max(1.6, #text * 0.075), function()
			if sayToken == tok then gui.Enabled = false end
		end)
	end

	local function eye(p)
		local c = p and p.Character
		local h = c and c:FindFirstChild("Head")
		return h and h.Position
	end

	local function exposed(pos, from)
		if not from then return true end
		local hit = workspace:Raycast(from, (pos + Vector3.new(0, 1.2, 0)) - from, params)
		return hit == nil or (hit.Position - pos).Magnitude < 2
	end

	local function walkable(target)
		local from = hrp.Position
		local flat = Vector3.new(target.X, from.Y, target.Z)
		if workspace:Raycast(from, flat - from, params) then return nil end
		local g = workspace:Raycast(flat + Vector3.new(0, 2, 0), Vector3.new(0, -10, 0), params)
		return g and g.Position
	end

	local function findCover(from)
		local best, bestScore
		for _ = 1, 28 do
			local a = math.rad(rnd(0, 360))
			local dist = rnd(8, 26)
			local target = hrp.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * dist
			if (target - HOME).Magnitude > 38 then target = HOME + (target - HOME).Unit * 34 end
			local g = walkable(target)
			if g then
				local away = from and (g - from).Magnitude - (hrp.Position - from).Magnitude or 0
				local score = away * 0.6 + (exposed(g, from) and 0 or 20) + rnd(0, 4)
				if not bestScore or score > bestScore then best, bestScore = g, score end
			end
		end
		return best
	end

	local function wanderPoint()
		for _ = 1, 14 do
			local a = math.rad(rnd(0, 360))
			local g = walkable(HOME + Vector3.new(math.cos(a), 0, math.sin(a)) * rnd(3, 16))
			if g then return g end
		end
	end

	local function setState(s)
		S.state = s
		d:SetAttribute("Pose", s)
		hum.AutoRotate = s ~= "surrender"
	end

	local function ragdoll()
		local from = d:GetAttribute("HitFrom")
		for _, m in ipairs(d:GetDescendants()) do
			if m:IsA("Motor6D") and m.Name ~= "RootJoint" then
				local down = CFrame.Angles(0, 0, -math.pi / 2)
				local a0 = Instance.new("Attachment")
				a0.CFrame = CFrame.new(m.C0.Position) * down
				a0.Parent = m.Part0
				local a1 = Instance.new("Attachment")
				a1.CFrame = CFrame.new(m.C1.Position) * down
				a1.Parent = m.Part1
				local bs = Instance.new("BallSocketConstraint")
				bs.Attachment0, bs.Attachment1 = a0, a1
				bs.LimitsEnabled = true
				bs.TwistLimitsEnabled = true
				local neck = m.Name == "Neck"
				local hip = m.Name:find("Hip") ~= nil
				bs.UpperAngle = neck and 35 or hip and 80 or 110
				bs.TwistLowerAngle = neck and -40 or -25
				bs.TwistUpperAngle = neck and 40 or 25
				bs.Restitution = 0
				bs.Parent = m.Part0
				local nc = Instance.new("NoCollisionConstraint")
				nc.Part0, nc.Part1 = m.Part0, m.Part1
				nc.Parent = m.Part0
				m.Enabled = false
				local c = Instance.new("Part")
				c.Name = "RagCollider"
				c.Size = m.Part1.Size * Vector3.new(0.9, 0.85, 0.9)
				c.CFrame = m.Part1.CFrame
				c.Transparency = 1
				c.Massless = true
				c.CanQuery = false
				c.CanTouch = false
				c.CanCollide = true
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = c, m.Part1
				w.Parent = c
				c.Parent = d
				local nc2 = Instance.new("NoCollisionConstraint")
				nc2.Part0, nc2.Part1 = c, torso
				nc2.Parent = c
			end
		end
		hrp.CanCollide = false
		hrp.Massless = true
		hum.PlatformStand = true
		local dir = from and (torso.Position - from) * Vector3.new(1, 0, 1) or -hrp.CFrame.LookVector
		dir = dir.Magnitude > 0 and dir.Unit or Vector3.xAxis
		torso:ApplyImpulse((dir * 22 + Vector3.new(0, 6, 0)) * torso.AssemblyMass)
		torso:ApplyAngularImpulse(Vector3.new(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * torso.AssemblyMass * 4)
	end

	hum.HealthChanged:Connect(function(hp)
		if hp < S.lastHP and hp > 0 then
			say("pain", true)
			S.threat = d:GetAttribute("HitFrom")
			S.fleeUntil = os.clock() + rnd(6, 9)
			S.nextPick = 0
			S.nextLine = os.clock() + rnd(1.2, 2.2)
			setState("flee")
		end
		d:SetAttribute("Hurt", hp < 50)
		S.lastHP = hp
	end)

	hum.Died:Connect(function()
		S.alive = false
		setState("dead")
		say("death", true)
		ragdoll()
		task.delay(9, function()
			if current and current.model == d then current = nil end
			d:Destroy()
			spawnDummy()
		end)
	end)

	setState("wander")
	task.spawn(function()
		while S.alive and d.Parent do
			local now = os.clock()
			local aimed = now - S.lastAim < 0.6
			local hurt = hum.Health < 50
			if S.state == "wander" or S.state == "cower" then
				if aimed then
					S.aimStart = now
					S.nextLine = now + rnd(0.15, 0.5)
					hum:MoveTo(hrp.Position)
					setState("surrender")
				end
			end
			if S.state == "wander" then
				hum.WalkSpeed = hurt and 4 or 6
				if now >= S.nextPick then
					if math.random() < 0.3 then
						hum:MoveTo(hrp.Position)
						S.nextPick = now + rnd(1.5, 4)
					else
						local p = wanderPoint()
						if p then hum:MoveTo(p) end
						S.nextPick = now + rnd(4, 8)
					end
				end
			elseif S.state == "surrender" then
				local from = eye(S.aimer)
				if from then
					local flat = Vector3.new(from.X, hrp.Position.Y, from.Z)
					hrp.CFrame = hrp.CFrame:Lerp(CFrame.lookAt(hrp.Position, flat), 0.35)
				end
				if now >= S.nextLine then
					say("plea")
					S.nextLine = now + rnd(2.8, 4.6)
				end
				if not aimed and now - S.lastAim > 2.2 then
					S.threat = from
					S.fleeUntil = now + rnd(5, 7)
					S.nextPick = 0
					setState("flee")
				elseif now - S.aimStart > 9 and from then
					hum.WalkSpeed = 2.5
					local back = (hrp.Position - from) * Vector3.new(1, 0, 1)
					local p = back.Magnitude > 0 and walkable(hrp.Position + back.Unit * 3)
					if p then hum:MoveTo(p) else hum:MoveTo(hrp.Position) end
				else
					hum:MoveTo(hrp.Position)
				end
			elseif S.state == "flee" then
				hum.WalkSpeed = hurt and 13 or 18
				if now >= S.nextPick then
					local p = findCover(S.threat)
					if p then hum:MoveTo(p) end
					S.nextPick = now + rnd(1, 1.7)
				end
				if now >= S.nextLine then
					if math.random() < 0.5 then say("scream") end
					S.nextLine = now + rnd(3, 5)
				end
				if now > S.fleeUntil then
					setState(exposed(hrp.Position, S.threat) and "wander" or "cower")
					S.nextPick = now + rnd(3, 6)
				end
			elseif S.state == "cower" then
				hum:MoveTo(hrp.Position)
				if now >= S.nextPick then setState("wander") end
			end
			task.wait(0.15)
		end
	end)
end

aimRemote.OnServerEvent:Connect(function(player, model)
	local c = current
	if not c or model ~= c.model or not c.S.alive then return end
	local char = player.Character
	local h = char and char:FindFirstChild("Head")
	local torso = model:FindFirstChild("Torso")
	if not h or not torso or (h.Position - torso.Position).Magnitude > 150 then return end
	c.S.lastAim = os.clock()
	c.S.aimer = player
end)

Players.PlayerRemoving:Connect(function(p)
	if current and current.S.aimer == p then current.S.aimer = nil end
end)

spawnDummy()
