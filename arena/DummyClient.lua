local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local aimRemote = ReplicatedStorage:WaitForChild("DummyAim")

local rigs = {}
local A = CFrame.Angles
local aimT, lastSend = 0, 0
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function build(model)
	local hrp = model:WaitForChild("HumanoidRootPart", 10)
	local hum = model:WaitForChild("Humanoid", 10)
	local torso = model:WaitForChild("Torso", 10)
	if not hrp or not hum or not torso or rigs[model] then return end
	local m = {
		root = hrp:WaitForChild("RootJoint"),
		neck = torso:WaitForChild("Neck"),
		ls = torso:WaitForChild("Left Shoulder"),
		rs = torso:WaitForChild("Right Shoulder"),
		lh = torso:WaitForChild("Left Hip"),
		rh = torso:WaitForChild("Right Hip"),
	}
	local r = { model = model, hrp = hrp, torso = torso, hum = hum, m = m, ph = 0, spd = 0, fl = 0, fy = 0, hp = hum.Health, t = math.random() * 10, w = { surrender = 0, cower = 0, flee = 0 }, look = 0, shake = 0 }
	rigs[model] = r
	hum.HealthChanged:Connect(function(hp)
		if hp < r.hp then
			r.fl = 1
			r.fy = (math.random() - 0.5) * 0.6
		end
		r.hp = hp
	end)
end

local function pose(r, dt)
	if r.hum.Health <= 0 or r.model:GetAttribute("Pose") == "dead" then return end
	r.t += dt
	local st = r.model:GetAttribute("Pose") or "wander"
	for k, v in pairs(r.w) do
		r.w[k] = v + ((st == k and 1 or 0) - v) * math.min(1, dt * (k == "surrender" and 7 or 5))
	end
	local hurt = r.model:GetAttribute("Hurt") == true
	local v = r.hrp.AssemblyLinearVelocity
	local sp = Vector3.new(v.X, 0, v.Z).Magnitude
	r.spd += (sp - r.spd) * math.min(1, dt * 8)
	local run = math.clamp((r.spd - 8) / 6, 0, 1)
	local mv = math.clamp(r.spd / 2, 0, 1)
	r.ph = (r.ph + dt * r.spd / lerp(5.5, 9, run) * math.pi * 2 * (hurt and 0.85 or 1)) % (math.pi * 2)
	r.fl = math.max(0, r.fl - dt * 3.5)
	local ph, t, fl = r.ph, r.t, r.fl * r.fl
	local s = math.sin(ph)
	local ws, wc, wf = r.w.surrender, r.w.cower, r.w.flee
	local fear = math.max(ws, wc, wf)
	local tremble = fear * 0.025 * math.sin(t * 31) + fear * 0.015 * math.sin(t * 23.7)
	local lean = -lerp(0.04, 0.3, run) * mv
	local bob = lerp(0.06, 0.18, run) * mv * (math.abs(math.cos(ph)) - 1)
	local limpL, limpR = 1, 1
	local limpTilt, limpDip = 0, 0
	if hurt then
		limpR = 0.45
		limpTilt = 0.1 * math.max(0, s) * mv
		limpDip = -0.18 * math.max(0, s) * mv
	end
	local leg = lerp(0.5, 1.0, run) * mv
	local arm = lerp(0.42, 1.05, run) * mv
	local lookTarget = 0
	if wf > 0.5 and math.sin(t * 0.9 + r.fy * 5) > 0.55 then lookTarget = 1.1 end
	r.look += (lookTarget - r.look) * math.min(1, dt * 6)
	local m = r.m
	local rootCF = CFrame.new(0, bob + limpDip, 0) * A(lean + fl * 0.3 + 0.015 * math.sin(t * 1.7) * (1 - mv), fl * r.fy + 0.1 * s * mv + r.look * 0.25, limpTilt)
	local neckCF = A(-lean * 0.6 - fl * 0.2, -fl * r.fy + r.look * 0.9, 0)
	local lhCF = A(leg * s * limpL, 0, 0)
	local rhCF = A(-leg * s * limpR, 0, 0)
	local lsCF = A(-arm * s - fl * 0.3 + 0.3 * run * mv, 0, -0.05 - fl * 0.2 - 0.15 * wf * run)
	local rsCF = A(arm * s - fl * 0.3 + 0.3 * run * mv, 0, 0.05 + fl * 0.2 + 0.15 * wf * run)
	if ws > 0.01 then
		local back = math.clamp(r.spd / 3, 0, 1)
		rootCF = rootCF:Lerp(CFrame.new(0, -0.15, 0) * A(0.12 + tremble, 0, 0), ws * (1 - back * 0.5))
		neckCF = neckCF:Lerp(A(-0.18 + tremble, 0.1 * math.sin(t * 2.3), 0), ws)
		lsCF = lsCF:Lerp(A(2.75 + tremble * 3, 0, -0.35 + tremble), ws)
		rsCF = rsCF:Lerp(A(2.75 - tremble * 3, 0, 0.35 - tremble), ws)
	end
	if wc > 0.01 then
		rootCF = rootCF:Lerp(CFrame.new(0, -1.1, 0) * A(0.55 + tremble, 0.2, 0), wc)
		neckCF = neckCF:Lerp(A(0.35, 0, 0), wc)
		lsCF = lsCF:Lerp(A(2.3 + tremble * 2, 0, 0.55), wc)
		rsCF = rsCF:Lerp(A(2.3 - tremble * 2, 0, -0.55), wc)
		lhCF = lhCF:Lerp(A(1.25, 0, -0.1), wc)
		rhCF = rhCF:Lerp(A(-0.1, 0, 0.1), wc)
	end
	m.root.Transform = rootCF
	m.neck.Transform = neckCF
	m.lh.Transform = lhCF
	m.rh.Transform = rhCF
	m.ls.Transform = lsCF
	m.rs.Transform = rsCF
end

local function aimCheck(dt)
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	local target
	if tool then
		local cf = camera.CFrame
		for model, r in pairs(rigs) do
			if r.hum.Health > 0 then
				local to = r.torso.Position - cf.Position
				local dist = to.Magnitude
				if dist < 140 and cf.LookVector:Dot(to.Unit) > math.cos(math.rad(math.clamp(260 / math.max(dist, 1), 3, 14))) then
					params.FilterDescendantsInstances = { char, camera }
					local hit = workspace:Raycast(cf.Position, to, params)
					if not hit or hit.Instance:IsDescendantOf(model) then
						target = model
						break
					end
				end
			end
		end
	end
	aimT = target and aimT + dt or 0
	if target and aimT > 0.3 and os.clock() - lastSend > 0.25 then
		lastSend = os.clock()
		aimRemote:FireServer(target)
	end
end

RunService.RenderStepped:Connect(function(dt)
	for model, r in pairs(rigs) do
		if not model.Parent then
			rigs[model] = nil
		else
			pose(r, dt)
		end
	end
	aimCheck(dt)
end)

local function watch(c)
	if c.Name == "Dummy" and c:IsA("Model") then task.spawn(build, c) end
end
workspace.ChildAdded:Connect(watch)
for _, c in ipairs(workspace:GetChildren()) do watch(c) end
