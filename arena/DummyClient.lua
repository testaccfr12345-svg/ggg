local RunService = game:GetService("RunService")

local rigs = {}
local A = CFrame.Angles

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
	local r = { hrp = hrp, hum = hum, m = m, ph = 0, spd = 0, fl = 0, fy = 0, dead = 0, hp = hum.Health, t = math.random() * 10 }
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
	r.t += dt
	local v = r.hrp.AssemblyLinearVelocity
	local sp = Vector3.new(v.X, 0, v.Z).Magnitude
	r.spd += (sp - r.spd) * math.min(1, dt * 8)
	local run = math.clamp((r.spd - 8) / 6, 0, 1)
	local mv = math.clamp(r.spd / 2, 0, 1)
	r.ph = (r.ph + dt * r.spd / lerp(5.5, 9, run) * math.pi * 2) % (math.pi * 2)
	r.fl = math.max(0, r.fl - dt * 3.5)
	local ph, t, fl = r.ph, r.t, r.fl * r.fl
	local s = math.sin(ph)
	local lean = -lerp(0.04, 0.22, run) * mv
	local bob = lerp(0.06, 0.16, run) * mv * (math.abs(math.cos(ph)) - 1)
	local leg = lerp(0.5, 0.95, run) * mv
	local arm = lerp(0.42, 1.0, run) * mv
	local m = r.m
	m.root.Transform = CFrame.new(0, bob, 0) * A(lean + fl * 0.3 + 0.015 * math.sin(t * 1.7) * (1 - mv), fl * r.fy + 0.08 * s * mv, 0)
	m.neck.Transform = A(-lean * 0.6 - fl * 0.2, -fl * r.fy, 0)
	m.lh.Transform = A(leg * s, 0, 0)
	m.rh.Transform = A(-leg * s, 0, 0)
	m.ls.Transform = A(-arm * s - fl * 0.3 + 0.25 * run * mv, 0, -0.05 - fl * 0.2)
	m.rs.Transform = A(arm * s - fl * 0.3 + 0.25 * run * mv, 0, 0.05 + fl * 0.2)
	if r.hum.Health <= 0 then
		r.dead = math.min(1, r.dead + dt / 0.55)
		local d = r.dead * r.dead
		m.root.Transform = CFrame.new(0, -2.5 * d, 0) * A(1.52 * d, 0, 0.08 * d)
		m.neck.Transform = A(0, 0.5 * d, 0)
		m.ls.Transform = A(-0.3 * d, 0, -0.9 * d)
		m.rs.Transform = A(-0.5 * d, 0, 1.1 * d)
		m.lh.Transform = A(0.1 * d, 0, -0.15 * d)
		m.rh.Transform = A(0.25 * d, 0, 0.2 * d)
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
end)

local function watch(c)
	if c.Name == "Dummy" and c:IsA("Model") then task.spawn(build, c) end
end
workspace.ChildAdded:Connect(watch)
for _, c in ipairs(workspace:GetChildren()) do watch(c) end
