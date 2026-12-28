-- secs 110
-- place Map_M3
-- Mission 3 on the real roofs (tools/build.py --map Map_M3): the man with the case runs his 28 marks, you are behind him, fall back in the middle, he waits, nobody falls off
A.map("Map_M3")
local at0 = require(RS.Places).mark("RUN").Position
A.player(at0, at0 + Vector3.new(0, 0, 10))
local char = Players:GetPlayers()[1].Character
char.HumanoidRootPart.Anchored = true
local list, way = require(RS.Places).marks("Run"), { at0 }
A.check(#list >= 20, "marks of the run", #list)
for _, n in list do table.insert(way, require(RS.Places).mark(n).Position) end
local s1 = way[2]
local m = A.man("SPY", "Actor", s1.X, s1.Y, s1.Z - 3, s1.X, s1.Z + 10)
if not m then A.over() return end
local r = m.HumanoidRootPart
m:GetAttributeChangedSignal("ActAt"):Connect(function() A.say("ACT", m:GetAttribute("Act"), string.format("%.2f", m:GetAttribute("ActLen"))) end)
task.wait(1)
local total = 0
for i = 2, #way do total += (way[i] - way[i - 1]).Magnitude end
A.say("length of the way", total)
local s, halt, t0 = 0, 0, A.now()
local lowest, gaps, lastGap = 0, {}, 0
local run = RunService.Heartbeat:Connect(function(dt)
	if A.now() > halt then s = math.min(s + 19 * dt, total - 25) end
	local left, at = s, way[#way]
	for i = 2, #way do
		local d = (way[i] - way[i - 1]).Magnitude
		if left < d then at = way[i - 1]:Lerp(way[i], left / d) break end
		left -= d
	end
	char:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	if A.now() - lastGap > 1 then lastGap = A.now() table.insert(gaps, m:GetAttribute("Gap") or 0) end
end)
halt = A.now() + 2 -- he comes past you first
A.order("SPY", "escape", "Run1", { near = 26 })
A.reached("SPY", "Run12", 25)
halt = A.now() + 8 -- you missed a jump
A.reached("SPY", list[#list], 60)
run:Disconnect()
local right, last = true, 0
for _, n in list do local i = table.find(A.heard, "SPY:" .. n) or 0 right = right and i > last last = i end
A.check(right, "every mark in its order")
A.say("the run took", A.now() - t0, "gaps every second", table.concat(gaps, " "))
task.wait(1)
A.check((r.Position - way[#way] - Vector3.new(0, 3, 0)).Magnitude < 2.2, "stands at the end", r.Position)
A.over()
