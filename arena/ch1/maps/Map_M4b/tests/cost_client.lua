-- how long StreetLoop works in a frame (os.clock before and after it), with two cars and the whole way: streets, then the bridge
-- python3 arena/ch1/tools/play.py M4b.rbxl --quick --server .../ride_server.lua@0.3 --client .../cost_client.lua@0.3 --secs 45
T.char() T.untilTrue(function() return workspace:FindFirstChild("StreetLoopFx") end, 20, "loop")
T.wait(2)
local R, t0, all = game:GetService("RunService"), 0, {}
R:BindToRenderStep("CostA", 196, function() t0 = os.clock() end)
R:BindToRenderStep("CostB", 198, function() all[#all + 1] = (os.clock() - t0) * 1000 end)
T.wait(38)
table.sort(all)
local sum = 0 for _, v in all do sum += v end
T.log(string.format("COST %d frames: mean %.3f ms, half of them under %.3f, 95 of 100 under %.3f, worst %.3f", #all, sum / #all, all[#all // 2], all[math.floor(#all * 0.95)], all[#all]))
