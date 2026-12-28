-- does what she says: box, waits for "Now", goes, stops when she stops, goes on when she speaks. workspace attribute How = "moves": walks while she is silent
local RS = game:GetService("ReplicatedStorage")
local remote = RS:WaitForChild("Mission")
local said = {}
remote.OnClientEvent:Connect(function(what, _, b) if what == "say" then said[b] = os.clock() print("SAID", b) end end)
local function heard(id, s) local e = os.clock() + (s or 40) while not said[id] and os.clock() < e do task.wait() end if not said[id] then print("NEVER", id) end end
local function go(to, s) -- round what stands there
	local path = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 1.2, AgentHeight = 5, AgentCanJump = false })
	path:ComputeAsync(T.root().Position - Vector3.new(0, 2, 0), to)
	for i, w in path:GetWaypoints() do if i > 1 and not T.go(w.Position, 6, 1) then print("STUCK", T.root().Position) return end end
end
T.untilTrue(function() return workspace:GetAttribute("Beat") == "eyes" end, 20, "eyes")
local M = workspace.Map_M5.Marks
T.script([[ local P = require(game:GetService("ReplicatedStorage"):WaitForChild("Puzzle")) P.hack = function() task.wait(1) return true end ]])
T.crouch(true)
heard("M5_ELENA_22") remote:FireServer("use", "box") heard("M5_ELENA_07", 60) task.wait(2.6)
local a, b = M.EYES.Position, M.M5_4_2.Position
go(a:Lerp(b, 0.42), 20) heard("M5_ELENA_23") go(M.Niche.Position, 20)
if workspace:GetAttribute("How") == "moves" then task.wait(3) go(a:Lerp(b, 0.4), 10) end
heard("M5_ELENA_25", 40) task.wait(1)
remote:FireServer("use", "pressdoor") task.wait(2) go(M.M5_4_2.Position, 10) go(M.CorridorIn.Position, 10) task.wait(2)
print("REACHED", workspace:GetAttribute("Beat"))
