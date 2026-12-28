-- a real AKM shoots at the cars from the van, with a pause and a new try at the bridge in between (pair: shoot_server, shoot_client)
T.char()
T.untilTrue(function() return workspace:FindFirstChild("StreetLoopFx") end, 20, "loop")
T.script([[local L = require(game.ReplicatedStorage.StreetLoop) shared.L = L
local old = L.bullet L.bullet = function(p, at) shared.n = (shared.n or 0) + 1 shared.last = p:GetFullName() .. " " .. tostring(at) return old(p, at) end
require(game.ReplicatedStorage.Drive).ride(nil, "Gunner", { stand = true })]])
T.untilTrue(function() return shared.L end)
local L, map = shared.L, workspace.Map_M4b
local RS = game:GetService("RunService")
workspace.StreetLoopFx.Bell.Event:Connect(function(e) local s = L.state() T.log(string.format("%6.1f %-16s left %s %s %s hits %d last %s", T.now(), e, s.left.Car1, s.left.Car2, s.left.Black, s.hits, tostring(shared.last))) end)
T.untilTrue(function() return T.plr().Backpack:FindFirstChild("AKM") or T.char():FindFirstChild("AKM") end, 9, "gun")
T.equip("AKM") T.wait(1.5)
local want
RS:BindToRenderStep("BotEye", 201, function() local c = workspace.CurrentCamera local at = T.root().Position + Vector3.new(0, 1.5, 0) c.CFrame = CFrame.lookAt(at, want and want.Position or at + Vector3.zAxis) end)
local t2 = 0
while T.now() < 60 do
	T.wait(0.1)
	local s = L.state()
	local best
	for _, n in { "Car1", "Car2", "Black" } do if s.gap[n] and s.gap[n] < 80 and s.left[n] > 0 then best = best or n end end
	if best and s.doors > 0.6 then want = map.Moving[best].Radiator T.wait(0.1) T.fire(0.05) end
	if T.now() > t2 then t2 = T.now() + 3 T.log(string.format("%.1f shots seen %s gun %s want %s eye %s", T.now(), tostring(shared.n), tostring(T.char():FindFirstChildOfClass("Tool")), tostring(best), tostring(workspace.CurrentCamera.CFrame.Position))) end
end
