-- walks through the whole map in the engine: play.py PLACE --quick --client walkbot.lua@1 --server walkbot_server.lua@0.5 --secs 400. PLACE = build.py --map Map_M1
-- path finding of a body 2 x 5 from mark to mark, then he walks it with his own feet. WRONG = no way, or he stands still
local PFS = game:GetService("PathfindingService")
T.untilTrue(function() return workspace:GetAttribute("MapReady") end, 30, "the map")
local map = workspace:WaitForChild(workspace:GetAttribute("MapReady"))
local marks = map:WaitForChild("Marks")
local function at(n) local p = marks:FindFirstChild(n) return p and (p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)).Position end
local bad, far, t0 = 0, 0, T.now()
local function path(from, to, r)
	local p = PFS:CreatePath({ AgentRadius = r, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 4 })
	p:ComputeAsync(from + Vector3.new(0, 1, 0), to + Vector3.new(0, 1, 0))
	return p.Status == Enum.PathStatus.Success and p:GetWaypoints() or nil
end
T.wait(2.5)
local WAY = string.split("START ShopTouch ShopDoor CORNER KNIFE BetoPhone DogDoor BetoSeat Memo3 ROPE Memo4 Memo5 LoaderPile LoaderBoxes LoaderBench Memo8 Memo7 Memo6 ABOVE Memo9 YardDoor NuevoStory PISTOL Memo10 KEYS NuevoPost NuevoFire CrewFire YardPost1 TitoCover YardPost2 YardPost3 GANGWAY NuevoOut Memo7 ROPE Memo1 MemoOut BetoStreet ShopDoor ShopLamp ShopPaper ShopStreet", " ")
local here = T.root().Position - Vector3.new(0, 3, 0)
for _, n in WAY do
	local to = at(n)
	if not to then
		bad += 1 T.log("WRONG no mark", n)
		continue
	end
	local w = path(T.root().Position - Vector3.new(0, 3, 0), to, 1)
	if not w then
		bad += 1 T.log("WRONG no way to", n, "from", tostring(T.root().Position))
		continue
	end
	local ok = true
	for i = 2, #w do
		ok = T.go(w[i].Position, 6, i == #w and 1.2 or 1.6) and ok
	end
	local d = (T.root().Position - Vector3.new(0, 3, 0) - to)
	if not ok or d.Magnitude > 2.6 then
		bad += 1 T.log("WRONG stands at", tostring(T.root().Position), "on the way to", n, tostring(to))
	end
	far += 1
end
T.log("walked to", far, "marks in", math.floor(T.now() - t0), "s")
for _, m in { { "BETO", "BetoPhone" }, { "BetoPhone", "DogDoor" }, { "BETO", "YardDoor" }, { "LOADER", "YardDoor" }, { "LOADER", "LoaderPile" }, { "NUEVO", "NuevoStory" }, { "NUEVO", "NuevoOut" }, { "TITO", "CrewFire" }, { "FLACO", "CrewFire" }, { "RAFA", "YardPost1" }, { "TITO", "TitoCover" }, { "FLACO", "FlacoCover" }, { "MEMO", "Memo10" }, { "Memo10", "MemoOut" }, { "Memo8", "Memo9" } } do
	local w = path(at(m[1]), at(m[2]), 1.6)
	if not w then
		bad += 1
	end
	T.log(w and "way" or "WRONG no way", m[1], ">", m[2], w and #w .. " points" or "")
end
T.log(bad == 0 and "ALL GOOD" or bad .. " WRONG")
