local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local old = SPS:FindFirstChild("NPCAnim")
if old then old:Destroy() end
local s = Instance.new("LocalScript")
s.Name = "NPCAnim"
s.Source = [==[local RunService = game:GetService("RunService")
local CF = CFrame.new
local P = {
	idle = {
		gun = CF(-0.583096504, -1.87343168, 0.0918724537, 0.808914721, -0.582031429, 0.0830438882, -0.166903317, -0.0918986499, 0.981681228, -0.56373775, -0.807956576, -0.171481162),
		rs = CF(1.32261992, 0.220639229, -0.279059082, 0.766044497, 0.604022682, -0.219846413, -0.492403805, 0.331587851, -0.804728508, -0.413175881, 0.724711061, 0.551434159),
		ls = CF(-1.16202736, -0.00836706161, -0.880517244, 0.939692557, -0.342020094, -2.98023224e-08, 0.171009958, 0.46984598, -0.866025567, 0.296198159, 0.813797832, 0.499999642),
		lh = CF(-0.599619389, -1.99128425, 0, 0.996194661, 0.087155968, 0, -0.087155968, 0.996194661, 0, 0, 0, 1),
		rh = CF(0.599619389, -1.99128449, 0, 0.996194661, -0.087155968, 0, 0.087155968, 0.996194661, 0, 0, 0, 1),
		root = CF(),
		neck = CF(0, 1.5, 0),
	},
}
P.walk1 = {
	gun = P.idle.gun, rs = P.idle.rs, ls = P.idle.ls,
	lh = CF(-0.527039051, -1.78302765, 0.642787695, 0.999390841, 0.026734557, 0.0224329531, -0.0348994918, 0.765577614, 0.642395973, 0, -0.642787635, 0.766044438),
	rh = CF(0.522737741, -1.65984559, -0.766044617, 0.999390841, -0.0224329531, 0.0267345682, 0.0348994918, 0.642395794, -0.765577734, 0, 0.766044497, 0.642787457),
	root = CF(0, 0, 0, 0.996194661, 6.98491931e-09, -0.0871561021, 0.00759615982, 0.996194661, 0.0868242308, 0.0868244469, -0.087155886, 0.992403805),
	neck = CF(2.38418579e-07, 1.49809694, 0.0435779095, 0.996194661, 6.38283382e-09, 0.0871560946, 0.00759615889, 0.996194601, -0.0868242308, -0.0868244469, 0.087155886, 0.992403746),
}
P.walk2 = {
	gun = P.idle.gun, rs = P.idle.rs, ls = P.idle.ls,
	lh = CF(-0.520322084, -1.59067655, -0.819151878, 0.999390841, 0.0200175196, -0.028587997, -0.0348994918, 0.573226929, -0.818652987, 0, 0.819151998, 0.57357645),
	rh = CF(0.528892756, -1.83610249, 0.573575974, 0.999390841, -0.0285879895, -0.020017527, 0.0348994955, 0.818652987, 0.57322675, -7.4505806e-09, -0.573576212, 0.819152057),
	root = CF(0, 0, 0, 0.996194661, -1.44354999e-08, 0.0871558934, -0.00759615237, 0.996194661, 0.0868244395, -0.0868242383, -0.0871560946, 0.992403805),
	neck = CF(0, 1.49809742, 0.0435781479, 0.996194601, -1.27129169e-08, -0.0871559009, -0.0075961519, 0.996194661, -0.0868244097, 0.0868242458, 0.0871560723, 0.992403746),
}
local SG = CF(-0.109231472, -2.24730468, -0.300003052, 0.984807491, 1.94707184e-07, 0.173647866, -0.173648044, -2.68220873e-07, 0.984807491, 3.67846468e-07, -0.999999821, -8.00420992e-08)
local SR = CF(0, 0, 0, 0.173648223, 0, -0.98480773, 0, 1, 0, 0.98480773, 0, 0.173648223)
local SLH = CF(-0.681244373, -2.07163191, 0, 0.98480773, 0.173648283, 0, -0.173648283, 0.98480767, 0, 0, -1.86264515e-09, 0.99999994)
local SRH = CF(0.681244612, -2.07163191, -4.76837158e-07, 0.98480773, -0.173648283, 0, 0.173648283, 0.98480767, 0, 0, 1.86264515e-09, 0.99999994)
P.shoot1 = {
	gun = SG, root = SR, lh = SLH, rh = SRH,
	rs = CF(1.21384871, 0.500000477, -0.879925251, 0.342019856, 0.939692438, -1.49501886e-08, 1.94707184e-07, -2.68220873e-07, -0.999999821, -0.939692438, 0.342020035, -3.76157232e-07),
	ls = CF(-1.59201181, 0.470158577, -0.794548988, 0.271118939, 0.181368172, 0.945304275, 0.902039766, -0.390578717, -0.18377316, 0.335885108, 0.902526498, -0.269494623),
	neck = CF(0.0296957493, 1.49240398, -0.0815882683, 0.336824059, 0.059391167, 0.939692557, -0.173648164, 0.98480773, -7.4505806e-09, -0.925416589, -0.163175896, 0.342020094),
}
P.shoot2 = {
	gun = SG, root = SR, lh = SLH, rh = SRH,
	rs = CF(1.60777056, 0.499999523, -0.81046629, 0.342019439, 0.939691842, 1.55550936e-07, 4.10554577e-08, -3.93739697e-07, -0.999999464, -0.939691901, 0.342019975, -4.77612389e-07),
	ls = CF(-1.10000956, 0.482372284, -0.926761627, 0.27112025, 0.263066441, 0.925899446, 0.902039289, -0.405109912, -0.149033815, 0.335885197, 0.875603914, -0.347129732),
	neck = CF(0.121206045, 1.4753027, -0.0450725555, 0.336823881, 0.221664757, 0.915103495, -0.173648164, 0.969846308, -0.171010077, -0.925416648, -0.101305753, 0.365159094),
}
local GRIP = CF(0, 0, 0.966)
local OFF = { idle = CF(), aim = CF(-0.1, 0.16, -0.41) }

local rigs = {}
local function setup(m)
	local torso = m:FindFirstChild("Torso")
	local hrp = m:FindFirstChild("HumanoidRootPart")
	local rifle = m:FindFirstChild("Rifle")
	local gw = rifle and rifle.PrimaryPart and rifle.PrimaryPart:FindFirstChild("Weld")
	if not (torso and hrp and gw) then return end
	local r = {
		model = m, hrp = hrp,
		j = {
			rs = torso:FindFirstChild("Right Shoulder"), ls = torso:FindFirstChild("Left Shoulder"),
			rh = torso:FindFirstChild("Right Hip"), lh = torso:FindFirstChild("Left Hip"),
			neck = torso:FindFirstChild("Neck"), root = hrp:FindFirstChild("RootJoint"), gun = gw,
		},
		t = 0,
	}
	for _, j in pairs(r.j) do j.C1 = CFrame.new() end
	rigs[m] = r
end

local function track(folder)
	for _, m in ipairs(folder:GetChildren()) do task.spawn(setup, m) end
	folder.ChildAdded:Connect(function(m) task.wait(0.5) setup(m) end)
	folder.ChildRemoved:Connect(function(m) rigs[m] = nil end)
end
task.spawn(function() track(workspace:WaitForChild("NPCs")) end)

RunService.RenderStepped:Connect(function(dt)
	for m, r in pairs(rigs) do
		if not m.Parent then rigs[m] = nil continue end
		r.t += dt
		local state = m:GetAttribute("State")
		if m:GetAttribute("Demo") then
			local c = math.floor(os.clock() / 3) % 3
			state = c == 0 and "idle" or c == 1 and "walk" or "shoot"
		elseif not state then
			local v = r.hrp.AssemblyLinearVelocity
			state = Vector3.new(v.X, 0, v.Z).Magnitude > 2 and "walk" or "idle"
		end
		local pose, k
		if state == "walk" then
			pose = (r.t % 0.7) < 0.35 and P.walk1 or P.walk2
			k = 12
		elseif state == "aim" then
			pose = P.shoot1
			k = 10
		elseif state == "shoot" then
			pose = (r.t % 0.1) < 0.05 and P.shoot1 or P.shoot2
			k = 30
		else
			pose = P.idle
			k = 8
		end
		local a = 1 - math.exp(-k * dt)
		for name, j in pairs(r.j) do
			local target = pose[name]
			if name == "gun" then target = ((state == "aim" or state == "shoot") and OFF.aim or OFF.idle) * target * CF(0, 0, 0.476 * (m:GetAttribute("GunScale") or 2.03)) end
			j.C0 = j.C0:Lerp(target, a)
		end
	end
end)
]==]
s.Parent = SPS
local m
for _, c in ipairs(workspace.NPCs:GetChildren()) do if c.Name == "Guard" then m = c break end end
m:SetAttribute("State", "idle")
m:PivotTo(CFrame.new(6, 4, -6) * CFrame.Angles(0, math.pi, 0))
return "ok"
