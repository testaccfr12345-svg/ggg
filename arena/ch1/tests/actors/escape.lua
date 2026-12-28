-- secs 90
-- the spy's run over the roofs: three jumps, a wall to vault, a plank, a slide, he stumbles once, waits once because you are far behind, and nobody catches him before the last mark
local function roof(n, x0, x1, z0, z1, y) A.box(n, x0, x1, z0, z1, y - 8, y) end
roof("roof1", 0, 40, 0, 24, 20)
A.box("chimney", 14, 18, 8, 15, 20, 26)
roof("roof2", 48, 90, 0, 24, 18) -- gap 8, 2 lower
A.box("low wall", 66, 67, 0, 24, 18, 21)
roof("roof3", 90, 112, 34, 60, 19) -- gap 10 round the corner, 1 higher
roof("roof4", 84, 116, 72, 100, 9) -- gap 12, 10 lower
A.box("plank", 72, 84, 88, 90, 8.6, 9)
roof("roof5", 40, 72, 76, 100, 9)
roof("roof6", 6, 26, 76, 100, 3)
local function mk(i, x, y, z, more) return A.mark("Run" .. i, x, y, z, nil, nil, more) end
mk(1, 4, 20, 12) mk(2, 38.5, 20, 12, { By = "jump" }) mk(3, 50, 18, 12, { Stumble = true }) mk(4, 63.4, 18, 12, { By = "vault", High = 3 }) mk(5, 69.4, 18, 12)
mk(6, 86, 18, 21.5, { By = "jump" }) mk(7, 95, 19, 36, { Wait = true }) mk(8, 100, 19, 58, { By = "jump" }) mk(9, 100, 9, 74) mk(10, 86, 9, 89, { By = "balance" }) mk(11, 70, 9, 89) mk(12, 42, 9, 88, { By = "slide", Stop = 3, Hold = "phone" }) mk(13, 24, 3, 88) mk(14, 10, 3, 88)
A.mark("SpyHome", 4, 20, 12, 40, 12)
A.jumps = false
A.player(Vector3.new(-1, 20, 40), Vector3.new(4, 20, 12)) -- somewhere, he comes in a moment
local char = Players:GetPlayers()[1].Character
char.HumanoidRootPart.Anchored = true
local m = A.man("CAP", "Actor", 4, 20, 12, 40, 12)
local r = m.HumanoidRootPart
task.wait(1)
A.jumps = true
A.player(Vector3.new(2, 20, 20), Vector3.new(40, 20, 12))
task.wait(0.1) A.jumps = false
-- you run after him with 20 studs a second along the same marks; the middle of it you stand still
local s, halt, way = 0, 0, {}
for i = 1, 14 do table.insert(way, A.spot("Run" .. i).Position - Vector3.new(0, 0.5, 0)) end
local gaps, nearest = {}, 1e9
local acts, high = {}, {}
m:GetAttributeChangedSignal("ActAt"):Connect(function() table.insert(acts, m:GetAttribute("Act")) A.say("ACT", m:GetAttribute("Act"), string.format("%.2f", m:GetAttribute("ActLen"))) end)
local run = RunService.Heartbeat:Connect(function(dt)
	if A.now() < halt then return end
	s = math.min(s + 20 * dt, 212) -- short of the end
	local left, at = s, way[#way]
	for i = 2, #way do
		local d = (way[i] - way[i - 1]).Magnitude
		if left < d then at = way[i - 1]:Lerp(way[i], left / d) break end
		left -= d
	end
	char:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	char.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(20, 0, 0)
end)
A.order("CAP", "escape", "Run1", { near = 24 })
local t0 = A.now()
halt = A.now() + 1.6
local low, phoned, hung = 99, false, false
m:GetAttributeChangedSignal("Pose"):Connect(function() hung = hung or m:GetAttribute("Pose") == "hang" end)
m:GetAttributeChangedSignal("Pose"):Connect(function() if m:GetAttribute("Pose") == "on_phone" and m:GetAttribute("Hold") == "phone" then phoned = A.now() A.say("phones, you are behind", m:GetAttribute("Gap")) end end)
local far = RunService.Heartbeat:Connect(function() low = math.min(low, r.Position.Y - 3) if A.now() - t0 > 2 then local d = (r.Position - char.HumanoidRootPart.Position).Magnitude nearest = math.min(nearest, d) end end)
A.reached("CAP", "Run3", 12)
task.wait(0.6)
halt = A.now() + 9 -- you fell and lost time
A.reached("CAP", "Run7", 14)
task.wait(2.2)
local at = r.Position
A.check(m:GetAttribute("LookAt") == "you" and r.AssemblyLinearVelocity.Magnitude < 0.5, "he waits at mark 7 and looks back", at, m:GetAttribute("Gap"))
A.reached("CAP", "Run10", 14)
halt = A.now() + 3.4 -- the plank costs you time: he has a moment to phone
A.reached("CAP", "Run14", 30)
far:Disconnect() run:Disconnect()
local names = {}
for i = 1, 14 do names[i] = table.find(A.heard, "CAP:Run" .. i) or 0 end
local right = true
for i = 2, 14 do right = right and names[i] > names[i - 1] end
A.check(low > 2.8, "he never fell off or sank into a roof, lowest", low)
A.check(phoned and m:GetAttribute("Hold") == "none" and m:GetAttribute("Pose") == "stand", "he phones at mark 12 as long as you let him")
A.check(right, "all fourteen marks in this order", table.concat(names, " "))
A.check(nearest > 4, "you never got nearer than", nearest)
local n = 0
for _, a in acts do if a == "jump" then n += 1 end end
A.check(n == 3 and table.find(acts, "vault") and hung and table.find(acts, "stumble") and table.find(acts, "look_back"), "three jumps, vault, stumble, look back, along the rope by one hand", table.concat(acts, " "))
task.wait(1)
A.check((r.Position - Vector3.new(10, 6, 88)).Magnitude < 2, "stands at the end", r.Position)
A.say("the run took", A.now() - t0)
A.over()
