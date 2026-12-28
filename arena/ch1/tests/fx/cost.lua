-- what the effects cost: milliseconds of our own scripts per frame, and of the moment they start, on level 1 and 3.  run.py cost --quick --real --secs 95 --all   (--real: with game time the clock stands still inside a frame)
local RS, RunService = game:GetService("ReplicatedStorage"), game:GetService("RunService")
local Graphics = require(RS.Graphics)
local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
Stage.hall(DAY)
Stage.look(DAY)
Graphics.look(Stage.map)
Graphics.rain(0, 0)
local Flames, Debris, Blast = require(RS.Flames), require(RS.Debris), require(RS.Blast)
local Fx = Flames.fx
T.clean()
T.cam(V(4, 4.6, 50), V(0, 11, -65), 70)
Debris.warm()
local t0, list = 0, nil
RunService:BindToRenderStep("CostA", 207, function()
	t0 = os.clock()
end)
RunService:BindToRenderStep("CostB", 209, function()
	if list then
		list[#list + 1] = (os.clock() - t0) * 1000
	end
end)
local function bits()
	local e, on, b, p = 0, 0, 0, 0
	for _, i in (workspace:FindFirstChild("Effects") or Instance.new("Folder")):GetDescendants() do
		if i:IsA("ParticleEmitter") then
			e += 1
			on += i.Enabled and 1 or 0
		elseif i:IsA("Beam") then
			b += 1
		elseif i:IsA("BasePart") then
			p += 1
		end
	end
	return string.format("%d emitters (%d on), %d beams, %d parts", e, on, b, p)
end
local function run(name, seconds, fn)
	local start = math.huge
	for _ = 1, 6 do -- the machine is busy with other things: the quickest of six starts is the one nobody disturbed
		Flames.clear()
		task.wait(0.05)
		local a = os.clock()
		fn()
		start = math.min(start, (os.clock() - a) * 1000)
	end
	list = {}
	task.wait(seconds * 0.5)
	local what = bits()
	task.wait(seconds * 0.5)
	local l = list
	list = nil
	local sum = 0
	for _, x in l do
		sum += x
	end
	table.sort(l)
	print(string.format("COST level %d  %-22s start %6.2f ms | per frame: half of them under %.3f ms, nine of ten under %.3f, mean %.3f, %d frames | %s", Graphics.level(), name, start, l[math.ceil(#l * 0.5)], l[math.ceil(#l * 0.9)], sum / #l, #l, what))
end
local function plate(x, mat, size)
	return Stage.part("Pane", size or V(5, 5, 0.1), V(x, 4, 20), C(190, 206, 210), mat or M.Glass, { Transparency = 0.5 })
end
local hall = CFrame.lookAlong(V(0, 0, -110), Vector3.zAxis)
local church = {}
for i = 0, 39 do
	church[i + 1] = V(-9 + i % 10 * 2, 3 + math.floor(i / 10) * 0.8, 22 + math.floor(i / 10) * 1.5)
end
task.wait(0.5)
for _, level in { 1, 3 } do
	Graphics.set(level)
	task.wait(0.3)
	run("nothing", 1, function() end)
	run("blast near 0-3 s", 3, function()
		Blast.near(hall, 1)
	end)
	run("blast near 0-14 s", 14, function()
		Blast.near(hall, 1)
	end)
	run("blast far 0-6 s", 6, function()
		Blast.far(hall, 1)
	end)
	run("40 candles", 2, function()
		Flames.candles(church, { size = 0.36 })
	end)
	run("40 candles, draft", 2, function()
		Flames.candles(church, { size = 0.36 }):draft(V(1, 0, 0), 0.9, 1.2)
	end)
	run("a pane", 1.6, function()
		Debris.glass(plate(0), V(0.6, 4.4, 20), V(0, 0, -1), { hide = true })
	end)
	run("3 panes, crate, lamp", 1.6, function()
		for i = -1, 1 do
			Debris.glass(plate(i * 6), V(i * 6 + 0.6, 4.4, 20), V(0, 0, -1), { hide = true })
		end
		Debris.crate(Stage.part("Crate", V(3, 3, 3), V(12, 1.5, 20), C(150, 118, 80), M.WoodPlanks), V(12, 2, 21.5), V(0, 0, -1), { hide = true })
		Debris.lamp(Stage.part("Bulb", V(0.5, 0.5, 0.5), V(-12, 7, 20), C(255, 240, 200), M.Neon), V(-12, 7, 20), V(0, 0, -1), { hide = true })
	end)
	run("dying generator", 3, function()
		Flames.dying(CFrame.new(0, 3, 24), {})
	end)
	run("chase: tyres, metal", 3, function()
		for i = -1, 1, 2 do
			Flames.tyre(CFrame.new(i * 3, 0.2, 20), { kind = "smoke" }):slip(1, V(0, 0, 40))
		end
		task.spawn(function()
			for _ = 1, 12 do
				Flames.metal({ Position = V(math.random() * 4 - 2, 3, 22), Normal = V(0, 0, 1) }, V(0.3, -0.1, -1), { car = V(0, 0, 40) })
				task.wait(0.12)
			end
		end)
	end)
end
Flames.clear()
print("COST done")
