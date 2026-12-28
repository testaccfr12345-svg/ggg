-- test bot (server): the path finder of the engine from the first place to every mark of Map_Hideout, in four visits, then everything is opened for walk_client.lua.
-- tools/play.py PLACE --quick --secs 150 --server walk_server.lua@1 --client walk_client.lua@1        PLACE = tools/build.py PLACE --map Map_Hideout --dev
T.script([[
local PFS = game:GetService("PathfindingService")
local Maps = require(game.ServerScriptService:WaitForChild("Maps"))
repeat task.wait() until workspace:GetAttribute("MapReady") and Maps.now()
local map = Maps.now()
local look = require(game.ReplicatedStorage.Look.Map_Hideout)
local SITS = { DinerWindow = true, WindowOver = true, VanSeat = true, VanSeatYou = true, VanBackSeat = true } -- they are put on their seat
local FAR = "BAG SalDoorOut CounterYou SalCounter SalUnder SalBlinds SalCurb SalCurb2 SalDoorIn FridayFrom Curb CurbStep" -- over the road: only after the flag cross
local bad = 0
local function set(visit, more)
	local f = {}
	for _, x in look.visits[visit] do f[x] = true end
	for _, x in string.split(more, " ") do f[x] = true end
	Maps.flags(map, f)
	task.wait(1)
end
local function feet(m) return m.Position - Vector3.new(0, m.Size.Y / 2, 0) end
local function ways(visit, from, more, never)
	set(visit, more)
	local no = {}
	for _, n in string.split(never, " ") do no[n] = true end
	local good, wrong = 0, {}
	for _, m in map.Marks:GetChildren() do
		if SITS[m.Name] then continue end
		local p = PFS:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = false, AgentCanClimb = false })
		p:ComputeAsync(feet(map.Marks[from]) + Vector3.new(0, 0.5, 0), feet(m) + Vector3.new(0, 0.5, 0))
		local w = p:GetWaypoints()
		local ok = p.Status == Enum.PathStatus.Success and ((w[#w].Position - feet(m)) * Vector3.new(1, 0, 1)).Magnitude < 2.6 and math.abs(w[#w].Position.Y - feet(m).Y) < 1.6
		if ok == (no[m.Name] ~= nil) then table.insert(wrong, (ok and "way to " or "no way to ") .. m.Name) end
		if ok then good += 1 end
	end
	bad += #wrong
	print("BOT WAYS", visit, "from", from, good, "marks", #wrong == 0 and "as it should be" or "WRONG: " .. table.concat(wrong, ", "))
end
ways("H1", "CART", "shutter backdoor cartIn van", FAR .. " SignYou")
ways("H4", "STOOL", "shutter backdoor cartIn vanBack ladder stoolGiven herThings", FAR .. " NUT")
ways("H5", "BAG", "shutter backdoor cartIn cross salDoor salClosed ladder stoolGiven", "")
ways("H6", "NUT", "shutter backdoor cartIn cross salDoor ladder stoolGiven herThings van", "")
workspace:SetAttribute("PathsDone", bad)
]])
