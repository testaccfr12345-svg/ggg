-- BoatServer (ServerScriptService, Script) - the raft (Workspace "Boat" models, the user's catamaran with a sail), Ark-
-- style (2026-12-03, user: "make this boat like in the video" - Ark Mobile raft base). Every Boat sitting in the sea
-- when the server starts floats and can be sailed; one on dry land (the test copy on the baseplate) stays as it is.
--   * floating: deep in the water (DRAFT), riding a slow swell (the same waves moored and under way), leaning into turns
--   * steering: E at the tiller ("Steer") sits you there - W / S speed up / slow down (and back a little), A / D turn;
--     Space gets up. It gathers speed slowly and drifts to a stop like a heavy raft; the tiller and rudder turn with you
--   * never aground: the water ahead too shallow for it, or no water at all (land, the map's edge) - it brakes and won't
--     go on that way (it still turns / backs off). No water under it (pushed or dragged off the sea) - it falls
--   * people walk about on it while it sails (it's a moving body - they ride along); builds on it (a foundation on cell A / B) are welded
--     to it and sail with it
-- The parts stay joined by the model's own Motor6Ds; only the RootPart carries mass. Attributes on the model:
-- BoatSpeed (studs/s, forward +), BoatSteer (-1..1) - BoatClient reads them for the sail; RaftId, Moored, RaftCellA / RaftCellB
-- (root-space foundation sockets) - the building system reads them; ServerStorage.RaftRebase fires (raft, builds) on mooring.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

-- (2026-12-06, user: "make every thing client sided and server sided so nothing depends on ms and ping and wifi")
-- the driving's numbers and steps (speed, turn, swell, float) are in ReplicatedStorage.BoatDrive: at the helm the
-- driver's own screen runs them (StarterPlayerScripts.BoatDriveClient) - W / A / S / D answer at once whatever the ping -
-- and the server follows it (see clientDriven in the Heartbeat); with nobody at the helm the server runs the same steps
local Drive = require(game:GetService("ReplicatedStorage"):WaitForChild("BoatDrive"))
local MAX_SPEED, MAX_BACK, TURN_RATE, DRAFT, STOP = Drive.MAX_SPEED, Drive.MAX_BACK, Drive.TURN_RATE, Drive.DRAFT, Drive.STOP
local SHALLOW = 4.3 -- (studs of water it needs under it ahead)
local PROBE = 6 -- (studs ahead of the bow / behind the stern it looks for shallows)

local function waterLevelAt(pos, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = false
	local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 40, pos.Z), Vector3.new(0, -140, 0), params)
	if hit and hit.Material == Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end
local function floorAt(pos, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true
	local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 40, pos.Z), Vector3.new(0, -400, 0), params)
	return hit and hit.Position.Y or -math.huge
end
-- (2026-12-03, user: "maek it i cant go out of water and only work in water it falls if no water") the sea's surface at
-- a spot - the terrain's own water only (no part, player or raft in the way counts) - or nil: land, or nothing at all
-- (past the map's edge, where floorAt found only the baseplate far below and took it for deep water)
local seaParams = RaycastParams.new()
seaParams.FilterType = Enum.RaycastFilterType.Include
seaParams.FilterDescendantsInstances = { workspace.Terrain }
seaParams.IgnoreWater = false
local function seaAt(pos)
	local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 50, pos.Z), Vector3.new(0, -150, 0), seaParams)
	return hit and hit.Material == Enum.Material.Water and hit.Position.Y or nil
end
-- the swell (2026-12-03, user: "smoother float"): slow, layered waves on the server's clock + the raft's own phase
-- (SwellPhase) - BoatClient rocks a moored raft with the very same waves, so mooring / setting off never jumps
local function swell(me)
	return Drive.swell(workspace:GetServerTimeNow(), me.phase, me.swellK) -- (a raft built out rocks less - recomputeBox)
end

local boats = {}
local raftCount = 0
local SAIL_PARTS = { "Mast", "Sail", "Yard", "YardTie", "Boom", "BoomTie", "Rigging1", "Rigging2", "Pole", "Pin1", "Pin2" }
local rebaseEvent = game:GetService("ServerStorage"):FindFirstChild("RaftRebase") or Instance.new("BindableEvent")
rebaseEvent.Name = "RaftRebase"
rebaseEvent.Parent = game:GetService("ServerStorage")

-- moored = still, level and anchored: the building system builds on it then (its deck = platform cells A / B).
-- Unmoored (someone at the helm) = a moving body: the builds on it are welded to it and ride along.
local function levelCF(me)
	local p = me.root.Position
	return CFrame.new(p.X, me.water - DRAFT - me.bottom, p.Z) * CFrame.Angles(0, me.yaw, 0)
end
-- (anchored) every part of it put exactly where its joint holds it to the root - and the helm where it's welded. (2026-12-03)
-- just after the server starts its joints aren't solved yet: moving the root alone (moor) left the hull where it was placed
-- in Studio - 1.3 studs off its draft - till it first sailed, then it dropped to it
local function fitHull(me)
	local root = me.root
	for _, j in ipairs(me.model:GetDescendants()) do
		if j:IsA("Motor6D") and j.Part0 == root and j.Part1 then
			j.Part1.CFrame = root.CFrame * j.C0 * j.Transform * j.C1:Inverse()
		end
	end
	if me.seat and me.seatRel then
		me.seat.CFrame = root.CFrame * me.seatRel
	end
end
-- the raft's area (root space): its 3 x 2 grid, grown by every platform built out on it (Raft == its id) - the builds
-- in it sail with it; Shared.raftAt reads it (RaftBoxMin / RaftBoxMax) to refuse building there while it sails
local function recomputeBox(me)
	local x0, x1, z0, z1 = me.midX - 19, me.midX + 19, -13, 16
	local plat -- (2026-12-04) its platforms' own extent (edges), for the shallows check ahead
	local folder = workspace:FindFirstChild("Buildings")
	if folder then
		for _, b in ipairs(folder:GetChildren()) do
			local cf = b:GetAttribute("CF")
			if b:GetAttribute("Raft") == me.id and typeof(cf) == "CFrame" then
				-- (the stored CFs are in the frame it last moored in - also while it sails, 2026-12-04)
				local c = (me.mooredAt or me.root.CFrame):PointToObjectSpace(cf.Position)
				x0, x1 = math.min(x0, c.X - 7), math.max(x1, c.X + 7)
				z0, z1 = math.min(z0, c.Z - 7), math.max(z1, c.Z + 7)
				plat = plat or { c.X - 6, c.X + 6, c.Z - 6, c.Z + 6 }
				plat = { math.min(plat[1], c.X - 6), math.max(plat[2], c.X + 6), math.min(plat[3], c.Z - 6), math.max(plat[4], c.Z + 6) }
			end
		end
	end
	me.plat = plat
	me.box = { x0, x1, z0, z1 }
	-- (2026-12-05, user videos 16_12_45 / 16_13_10: "the woods and other platforms go down as the floating which results
	-- in z clipping") it rocks round its root: a platform 3-4 cells out went ~2.7 studs down at the swell's worst - under
	-- the water (the platforms' tops are ~2 above it). Built out, it rocks less (as a big raft does): its far edge goes
	-- no further down than the bare raft's own edge. SwellScale = (roll, pitch) factors - BoatClient rocks it moored with
	-- the very same, eased in
	local bx, bz = 19 + math.abs(me.midX), 16
	me.swellK = Vector2.new(math.min(1, bx / math.max(math.abs(x0), math.abs(x1))),
		math.min(1, bz / math.max(math.abs(z0), math.abs(z1))))
	me.model:SetAttribute("SwellScale", me.swellK)
	me.model:SetAttribute("RaftBoxMin", Vector3.new(x0, -3, z0))
	me.model:SetAttribute("RaftBoxMax", Vector3.new(x1, 60, z1))
end
local function inFootprint(me, cf, pos)
	local c = cf:PointToObjectSpace(pos)
	local b = me.box
	return c.X >= b[1] and c.X <= b[2] and c.Z >= b[3] and c.Z <= b[4] and c.Y >= -2 and c.Y <= 60
end
-- (2026-12-05, user videos 16_12_45 / 16_13_10: "the player tweaks when standing its like going up and down") nobody at
-- the helm and it still under way (drifting to a stop): run by the server, a player standing on it saw it only as the
-- server sent it (~20 times a second) - the floor under them jumped at each, the character bobbed and sank into the deck
-- (Studio, moored: steady to 0.015 stud). Someone standing on it runs it instead, as the driver does (the one already
-- running it keeps it while on it - no flipping between two)
-- (2026-12-06, user videos 08_27_44 / 08_41_02 + play test log: "the boat stops on my client ... then snapped") the one
-- running it keeps it while still within KEEP_NEAR of it, in its area or not - getting up from the helm the player was
-- a moment outside the box (on the step off the seat) and the server took it for 0.3 s: stop, then snap on their screen
local KEEP_NEAR = 45
local function riderOf(me, current, skip) -- (skip: a player whose screen stopped sending it - see badOwner)
	local root = me.root
	local best, who = 60, nil
	for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
		local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 and pl ~= skip and (inFootprint(me, root.CFrame, hrp.Position)
			or (pl == current and (hrp.Position - root.Position).Magnitude < KEEP_NEAR)) then
			local d = (hrp.Position - root.Position).Magnitude - (pl == current and 20 or 0)
			if d < best then
				best, who = d, pl
			end
		end
	end
	return who
end
local function buildsOn(me)
	local list = {}
	local folder = workspace:FindFirstChild("Buildings")
	if not folder then
		return list
	end
	local cf = me.root.CFrame
	for _, b in ipairs(folder:GetChildren()) do
		local pos = b:IsA("Model") and b:GetPivot().Position or (b:IsA("BasePart") and b.Position)
		-- (2026-12-05, scan: a platform on legs that isn't this raft's - a dock beside it - stays where it's built)
		local landed = b:GetAttribute("Raft") == nil and b:IsA("Model") and b:FindFirstChild("Leg") ~= nil
		-- (2026-12-05, multiplayer scan: two rafts side by side - one sailing off took the other's builds in its area along
		-- (or ones another raft carries), welded to both. Only its own, or ones that are nobody's raft's)
		local raftOf, onRaft = b:GetAttribute("Raft"), b:GetAttribute("OnRaft")
		if (raftOf ~= nil and raftOf ~= me.id) or (onRaft ~= nil and onRaft ~= me.id) then
			pos = nil
		end
		if pos and (raftOf == me.id or (not landed and inFootprint(me, cf, pos))) then
			table.insert(list, b)
		end
	end
	return list
end
local function eachPart(b, fn)
	if b:IsA("BasePart") then
		fn(b)
	end
	for _, d in ipairs(b:GetDescendants()) do
		if d:IsA("BasePart") then
			fn(d)
		end
	end
end
local function moor(me)
	local root = me.root
	local move, align = root:FindFirstChild("BoatMove"), root:FindFirstChild("BoatTurn")
	if move then
		move.PlaneVelocity = Vector2.zero
		move.Enabled = false
	end
	if align then
		align.Enabled = false
	end
	local float = root:FindFirstChild("BoatFloat")
	if float then
		float.Enabled = false
	end
	me.speed, me.steer = 0, 0
	local level = levelCF(me)
	-- (2026-12-06, user: "when the boat slowing down and it stops everything built gets snapped for mili seconds" - play
	-- test log) it was moved to level while still loose and run by the player's screen: that place went out on the fast
	-- physics stream and reached the screen ~65 ms before "Anchored" did - for 3 frames the whole raft and its builds
	-- were drawn 0.13 - 0.3 stud / 0.45 deg off the swell, and BoatClient then eased from there. Now everything it
	-- carries is anchored first, then moved as one (the same move setting the root used to make) - place and Anchored
	-- reach the screens together
	local old = root.CFrame
	local all = root:GetConnectedParts(true)
	for _, p in ipairs(me.model:GetDescendants()) do
		if p:IsA("BasePart") and not table.find(all, p) then
			table.insert(all, p)
		end
	end
	for _, p in ipairs(all) do
		p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end
	for _, p in ipairs(all) do
		p.Anchored = true
	end
	local shift = level * old:Inverse()
	for _, p in ipairs(all) do
		p.CFrame = shift * p.CFrame
	end
	fitHull(me)
	-- the builds it carried: anchored where they now are, their stored world spots moved with the raft
	local carried = me.carried or {}
	me.carried = nil
	if #carried > 0 and me.mooredAt then
		local delta = level * me.mooredAt:Inverse()
		for _, b in ipairs(carried) do
			if b.Parent then
				eachPart(b, function(p)
					local w = p:FindFirstChild("RaftWeld")
					if w then
						w:Destroy()
					end
					p.Anchored = true
					p.Massless = p:GetAttribute("RaftMassless") == true
					p:SetAttribute("RaftMassless", nil)
				end)
				for name, v in pairs(b:GetAttributes()) do
					if typeof(v) == "CFrame" then
						b:SetAttribute(name, delta * v)
					elseif typeof(v) == "Vector3" and name == "V" then
						b:SetAttribute(name, delta * v)
					end
				end
				-- (the wall corner posts inside it (Joint models) keep their world corner in V too)
				for _, j in ipairs(b:GetDescendants()) do
					local jv = j:GetAttribute("V")
					if j:GetAttribute("Joint") and typeof(jv) == "Vector3" then
						j:SetAttribute("V", delta * jv)
					end
				end
				b:SetAttribute("OnRaft", nil)
			end
		end
	end
	-- (2026-12-04) and the spot each carried piece is anchored at here is sent to every screen: anchoring alone sends
	-- nothing (the spot didn't change here), so a screen kept wherever its own physics last showed the piece - a hair
	-- off the others, for good. Nudged a thousandth and put back: two changes, every screen ends on the exact spot.
	local nudged = {}
	for _, b in ipairs(carried) do
		if b.Parent then
			eachPart(b, function(p)
				nudged[p] = p.CFrame
				p.CFrame = p.CFrame + Vector3.new(0, 0.001, 0)
			end)
		end
	end
	local deploys = me.deploys or {}
	me.deploys = nil
	for _, b in ipairs(deploys) do
		if b.Parent then
			eachPart(b, function(p)
				local w = p:FindFirstChild("RaftWeld")
				if w then
					w:Destroy()
				end
				p.Anchored = true
				p.Massless = p:GetAttribute("RaftMassless") == true
				p:SetAttribute("RaftMassless", nil)
				nudged[p] = p.CFrame
				p.CFrame = p.CFrame + Vector3.new(0, 0.001, 0)
			end)
		end
	end
	task.delay(0.2, function()
		for p, cf in pairs(nudged) do
			if p.Parent and p.Anchored and (p.Position - (cf.Position + Vector3.new(0, 0.001, 0))).Magnitude < 1e-5 then
				p.CFrame = cf
			end
		end
	end)
	me.mooredAt = level
	me.model:SetAttribute("RaftFrame", level) -- (where it's moored: the building grid's frame; screens rock it round this)
	recomputeBox(me)
	me.moored = true
	-- (2026-12-05, timing scan: events reach their handlers later, in the order they were sent - BuildingServer's
	-- registry is moved with the builds (RaftRebase) before it hears Moored, which may build the deck platforms there and
	-- reshape what's round them from the registry)
	if #carried > 0 then
		rebaseEvent:Fire(me.model, carried)
	end
	me.model:SetAttribute("Moored", true)
	me.model:SetAttribute("BoatSpeed", 0)
	me.model:SetAttribute("BoatSteer", 0)
end
local function unmoor(me)
	me.moored = false
	me.model:SetAttribute("Moored", false)
	me.mooredAt = levelCF(me)
	me.model:SetAttribute("RaftFrame", me.mooredAt) -- (the frame its builds' stored CFs are in while it sails)
	local root = me.root
	-- (the builds standing on it: welded to it first, then everything let go together)
	me.carried = buildsOn(me)
	for _, b in ipairs(me.carried) do
		b:SetAttribute("OnRaft", me.id)
		eachPart(b, function(p)
			p:SetAttribute("RaftMassless", p.Massless)
			p.Massless = true
			-- (2026-12-04, user video 06_41_07: "theres still z clipping" - a wall and the wall on it met at a slight angle
			-- on the screen only) a Weld with its offset set here, as in RaftSailEdit's close: a WeldConstraint worked it
			-- out again on each screen from where that screen showed the piece then (rocking on the swell, a joint part
			-- not yet rocking with the rest) - a piece a hair off stayed off the whole way and after mooring
			local w = Instance.new("Weld")
			w.Name = "RaftWeld"
			w.C0 = root.CFrame:ToObjectSpace(p.CFrame)
			w.Part0, w.Part1 = root, p
			w.Parent = p
		end)
	end
	me.deploys = {}
	local deps = workspace:FindFirstChild("Deployables")
	for _, b in ipairs(deps and deps:GetChildren() or {}) do
		if b:IsA("Model") and b:GetAttribute("Raft") == me.id and inFootprint(me, root.CFrame, b:GetPivot().Position) then
			table.insert(me.deploys, b)
			eachPart(b, function(p)
				p:SetAttribute("RaftMassless", p.Massless)
				p.Massless = true
				local w = Instance.new("Weld")
				w.Name = "RaftWeld"
				w.C0 = root.CFrame:ToObjectSpace(p.CFrame)
				w.Part0, w.Part1 = root, p
				w.Parent = p
			end)
		end
	end
	for _, b in ipairs(me.carried) do
		eachPart(b, function(p)
			p.Anchored = false
		end)
	end
	for _, b in ipairs(me.deploys) do
		eachPart(b, function(p)
			p.Anchored = false
		end)
	end
	-- (it sets off from the very pose the screens were rocking it in on the swell - no jump; placed while still anchored)
	local heave, pitch, roll = swell(me)
	root.CFrame = me.mooredAt * CFrame.new(0, heave, 0) * CFrame.Angles(pitch, 0, roll)
	fitHull(me)
	for _, p in ipairs(me.model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	local move, align = root:FindFirstChild("BoatMove"), root:FindFirstChild("BoatTurn")
	if move then
		move.Enabled = true
	end
	if align then
		align.Enabled = true
	end
	local float = root:FindFirstChild("BoatFloat")
	if float then
		local drive = root:FindFirstChild("BoatDrive")
		float.Position = drive and drive.WorldPosition or root.Position
		float.Enabled = true
	end
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	me.stillFor = 0
end
-- a foundation on the front cell (the sail's spot): the sail, mast and rigging go - cleanly, no menu
local function removeSail(me)
	if me.sailGone then
		return
	end
	me.sailGone = true
	for _, name in ipairs(SAIL_PARTS) do
		local p = me.model:FindFirstChild(name)
		if p then
			p:Destroy()
		end
	end
end
-- anything built in the front cell - the sail's spot (a wall on its edge, stairs on it, a ceiling over it...): the sail,
-- mast and rigging go. The raft's own deck platforms (RaftDeck - BuildingServer makes them) don't count.
local function inSailCell(me, b)
	local cf = b:GetAttribute("CF")
	local cell = me.model:GetAttribute("RaftCellB")
	if b:GetAttribute("RaftDeck") or typeof(cf) ~= "CFrame" or typeof(cell) ~= "CFrame" then
		return false
	end
	local c = ((me.mooredAt or me.root.CFrame) * cell):PointToObjectSpace(cf.Position)
	return math.abs(c.X) <= 6.05 and math.abs(c.Z) <= 6.05 and c.Y > -1
end
local function checkBuild(me, b)
	if me.moored and inSailCell(me, b) then
		removeSail(me)
	end
end
local function watchBuilds(me)
	local folder = workspace:WaitForChild("Buildings", 30)
	if not folder then
		return
	end
	for _, b in ipairs(folder:GetChildren()) do
		checkBuild(me, b)
	end
	-- (2026-12-05, scan: every build anywhere on the map made every raft - even one gone - go through all builds again;
	-- only its own platforms change its area, and the watching ends with it)
	me.conns = me.conns or {}
	table.insert(me.conns, folder.ChildAdded:Connect(function(b)
		checkBuild(me, b)
		if me.moored and b:GetAttribute("Raft") == me.id then
			recomputeBox(me)
		end
	end))
	table.insert(me.conns, folder.ChildRemoved:Connect(function(b)
		if me.moored and b:GetAttribute("Raft") == me.id then
			recomputeBox(me)
		end
	end))
end

local function setUp(model)
	local root = model:FindFirstChild("RootPart")
	if not root or boats[model] then
		return
	end
	-- (2026-12-05, scan: set up again - taken out and put back - it got a second helm and drive; the second drive, never
	-- switched off, held it still. The old ones go first)
	for _, name in ipairs({ "BoatDrive", "BoatMove", "BoatFloat", "BoatTurn" }) do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local oldHelm = model:FindFirstChild("Helm")
	if oldHelm and oldHelm:IsA("VehicleSeat") then
		oldHelm:Destroy()
	end
	local ignore = { model }
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local water = waterLevelAt(root.Position, ignore)
	if not water then
		return -- (on dry land: a model only)
	end
	-- the hull's measures, in the root's space (forward = +Z: the mast at the front, the rudder at the back)
	local minY, minZ, maxZ, minX, maxX = math.huge, math.huge, -math.huge, math.huge, -math.huge
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root then
			local c = root.CFrame:PointToObjectSpace(p.Position)
			local h = p.Size * 0.5
			minY = math.min(minY, c.Y - h.Y)
			minZ, maxZ = math.min(minZ, c.Z - h.Z), math.max(maxZ, c.Z + h.Z)
			minX, maxX = math.min(minX, c.X - h.X), math.max(maxX, c.X + h.X)
		end
	end
	local me = {
		model = model, root = root, water = water,
		bottom = minY, front = maxZ, back = minZ, half = math.max(-minX, maxX),
		speed = 0, steer = 0, t = math.random() * 10, phase = math.random() * 100,
	}
	model:SetAttribute("SwellPhase", me.phase) -- (BoatClient rocks it moored with the same waves)
	-- (heading: the angle of its +Z axis round Y)
	local fwd = root.CFrame:VectorToWorldSpace(Vector3.zAxis)
	me.yaw = math.atan2(fwd.X, fwd.Z)

	-- physics: one body on the root's Motor6Ds. (2026-12-03, user: "when i sit to drive the boat does 360" / "when i jump
	-- the boat still dissapear") the hull (logs, planks, nets...) carries its real weight - massless, the whole raft
	-- weighed less than one character: sitting at the helm wrenched it round, jumping off kicked it away. The sail and
	-- mast stay weightless (not top-heavy); the drive pushes at the hull's centre of mass (me.com, root space).
	local sailSet = {}
	for _, n in ipairs(SAIL_PARTS) do
		sailSet[n] = true
	end
	local mass, moment = 0, Vector3.zero
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			if p ~= root then
				p.Massless = sailSet[p.Name] == true
				if not p.Massless then
					local m = p:GetMass()
					mass += m
					moment += root.CFrame:PointToObjectSpace(p.Position) * m
				end
			end
		end
	end
	root.CustomPhysicalProperties = PhysicalProperties.new(60, 0.5, 0, 1, 1)
	-- (2026-12-03, user: "now i cant build") the RootPart stays the body's root: with the hull heavy, a log took over and
	-- placing the root (moor) no longer moved the raft - its grid and its deck platforms came apart by 0.4 studs
	root.RootPriority = 127
	me.com = mass > 0 and moment / mass or Vector3.zero
	-- (2026-12-06, for the screen at the helm - BoatDriveClient floats it the same way)
	model:SetAttribute("RaftBottom", me.bottom)
	model:SetAttribute("RaftWaterY", water)
	local att = Instance.new("Attachment")
	att.Name = "BoatDrive"
	att.Position = me.com
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Name = "BoatMove"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	-- (2026-12-03, user: "when i sit to drive the boat flies") it's driven across the water only (the plane); its height
	-- is held to the water's exact level by BoatFloat - not by a speed worked out from where the server last saw it,
	-- which ran away (up into the sky) once the driver's screen ran its physics and the server saw it late
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.MaxForce = 1e8
	lv.PlaneVelocity = Vector2.zero
	lv.Parent = root
	local float = Instance.new("AlignPosition")
	float.Name = "BoatFloat"
	float.Mode = Enum.PositionAlignmentMode.OneAttachment
	float.Attachment0 = att
	float.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	float.ForceRelativeTo = Enum.ActuatorRelativeTo.World
	float.MaxAxesForce = Vector3.new(0, 1e8, 0) -- (up / down only)
	float.MaxVelocity = 8
	float.Responsiveness = 10
	float.Position = root.Position
	float.Enabled = false
	float.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Name = "BoatTurn"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = 1e9
	ao.MaxAngularVelocity = 3
	ao.Responsiveness = 18
	ao.CFrame = CFrame.Angles(0, me.yaw, 0)
	ao.Parent = root

	-- the helm: a seat at the tiller, sat in with E (not by walking into it)
	local post = model:FindFirstChild("TillerPost")
	local tiller = model:FindFirstChild("Tiller")
	local deckY = -math.huge
	local dx0, dx1, dz0, dz1 = math.huge, -math.huge, math.huge, -math.huge -- (the planks' extent: the deck grid's centre)
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p.Name:match("^Plank") then
			deckY = math.max(deckY, root.CFrame:PointToObjectSpace(p.Position).Y + p.Size.Y * 0.5)
			local lc, sz = root.CFrame:ToObjectSpace(p.CFrame), p.Size
			local hx = (math.abs(lc.RightVector.X) * sz.X + math.abs(lc.UpVector.X) * sz.Y + math.abs(lc.LookVector.X) * sz.Z) / 2
			local hz = (math.abs(lc.RightVector.Z) * sz.X + math.abs(lc.UpVector.Z) * sz.Y + math.abs(lc.LookVector.Z) * sz.Z) / 2
			dx0, dx1 = math.min(dx0, lc.X - hx), math.max(dx1, lc.X + hx)
			dz0, dz1 = math.min(dz0, lc.Z - hz), math.max(dz1, lc.Z + hz)
		end
	end
	if deckY == -math.huge then
		deckY = 1.58
	end
	local postLocal = post and root.CFrame:PointToObjectSpace(post.Position) or Vector3.new(0, 0, me.back + 3)
	-- (the hand on the tiller: the seat 1.8 studs short of its end - 2026-12-03 the tiller made smaller; was 5 from the post)
	local seatZ = postLocal.Z + 5
	if tiller and post then
		local lc, sz = root.CFrame:ToObjectSpace(tiller.CFrame), tiller.Size
		local hz = (math.abs(lc.RightVector.Z) * sz.X + math.abs(lc.UpVector.Z) * sz.Y + math.abs(lc.LookVector.Z) * sz.Z) / 2
		seatZ = lc.Z + hz - 1.8
	end
	local seat = Instance.new("VehicleSeat")
	seat.Name = "Helm"
	seat.Size = Vector3.new(2, 0.4, 2)
	seat.Transparency = 1
	seat.CanTouch = false
	seat.HeadsUpDisplay = false
	seat.MaxSpeed = 0 -- (it drives nothing itself - BoatServer reads Throttle / Steer)
	seat.Torque = 0
	seat.Massless = true
	seat.CFrame = root.CFrame * CFrame.new(postLocal.X - 1.7, deckY + 0.2, seatZ) -- (beside the tiller, hand on it)
		 * CFrame.Angles(0, math.pi, 0)
	seat.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, seat
	weld.Parent = seat
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Steer"
	prompt.ObjectText = "Raft"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat
	prompt.Triggered:Connect(function(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not seat.Occupant and not hum.Sit then
			seat:Sit(hum)
		end
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		prompt.Enabled = seat.Occupant == nil
		-- (2026-12-05, multiplayer scan: a driver who died stayed in the seat till they respawned - the raft sailed on at
		-- their throttle, nobody else could take the helm, it couldn't moor) died at the helm: off the seat
		local occ = seat.Occupant
		if occ then
			occ.Died:Once(function()
				if seat.Occupant == occ then
					local w = seat:FindFirstChild("SeatWeld")
					if w then
						w:Destroy()
					end
				end
			end)
		end
		if seat.Occupant and me.moored then
			unmoor(me)
		end
		-- (2026-12-03, user: "when i sit to drive it snaps like glitched") the driver's own screen runs the raft's physics
		-- while they steer (smooth for them, no lag / snapping); the server again once they get up
		if not me.moored then
			local player = seat.Occupant and game:GetService("Players"):GetPlayerFromCharacter(seat.Occupant.Parent)
			if not seat.Occupant then
				-- (got up: whoever stands on it runs it as it drifts on - riderOf; the one who just drove first, 2026-12-06)
				player = riderOf(me, me.lastDriver)
			end
			me.lastDriver = player
			me.ownWant = player
			pcall(function()
				root:SetNetworkOwner(player)
			end)
		end
	end)
	me.seat = seat
	me.seatRel = root.CFrame:ToObjectSpace(seat.CFrame) -- (where it's welded on - fitHull puts it back there)
	me.deckY = deckY

	-- the tiller and rudder swing about the post (their Motor6D C0, which replicates)
	if tiller and post then
		me.swing = {}
		for _, name in ipairs({ "Tiller", "Rudder" }) do
			local part = model:FindFirstChild(name)
			local joint = part and part:FindFirstChildOfClass("Motor6D")
			if joint and joint.Part0 == root then
				table.insert(me.swing, { joint = joint, c0 = joint.C0 })
				joint:SetAttribute("RestC0", joint.C0) -- (BoatDriveClient swings it at once on the driver's screen)
			end
		end
		me.postLocal = postLocal
		model:SetAttribute("PostLocal", postLocal)
	end

	me.postLocal = me.postLocal or postLocal
	me.midX = (minX + maxX) * 0.5
	raftCount += 1
	me.id = model:GetAttribute("RaftId") or ("Raft" .. raftCount)
	model:SetAttribute("RaftId", me.id)
	-- the deck grid: two 12 x 12 platform cells (the building grid) centred on the planks - A at the back (helm end),
	-- B at the front (the sail's spot). The socket = the deck's top at the cell's centre, in the root's space; BuildingServer
	-- puts a platform (RaftDeck) there so the raft counts as platforms from the start.
	local gx = dx0 < dx1 and (dx0 + dx1) / 2 or me.midX
	local gz = dz0 < dz1 and (dz0 + dz1) / 2 or 0
	-- (2026-12-04, user: "theres z clipping ... the stone and the raft wood") the grid sits just over the planks' top
	-- (they're 1.56 - 1.60 high): a platform's top at it shared the planks' surface where they overlap (the planks run
	-- 1.1 studs into the side cells) and flickered with them. ("still ... a lot of z clipping", "same height as the
	-- wood") 0.08 wasn't enough: a stone platform's grooves (its mortar) are 0.11 deep, and the planks showed in them.
	-- 0.17 = the grooves clear the planks (and the sail's pins, 1.74) - the lowest it can be without wood in the seams
	-- (the planks are single meshes along both deck cells, so they can't be hidden under a platform)
	local DECK_LIFT = 0.17
	model:SetAttribute("RaftCellA", CFrame.new(gx, deckY + DECK_LIFT, gz - 6))
	model:SetAttribute("RaftCellB", CFrame.new(gx, deckY + DECK_LIFT, gz + 6))
	model:SetAttribute("BoatSpeed", 0)
	model:SetAttribute("BoatSteer", 0)
	CollectionService:AddTag(model, "Raft")
	boats[model] = me
	moor(me) -- (it starts moored: still, level, ready to build on)
	task.spawn(watchBuilds, me)
end

local function shallowAhead(me, dir)
	local root = me.root
	-- (2026-12-04, user: "when theres so much stuff built i cant drive the boat i can just rotate it") the floor check hit
	-- its own platforms built out ahead / astern - a "floor" just over the water: shallows, it wouldn't go. Its own builds
	-- don't count; it looks ahead of its platforms' front edge (and astern of their back) when they stick out past the hull
	local ignore = { me.model }
	for _, b in ipairs(me.carried or {}) do
		table.insert(ignore, b)
	end
	for _, b in ipairs(me.deploys or {}) do
		table.insert(ignore, b)
	end
	local cf = root.CFrame
	-- (it looks as far ahead as it needs to brake to a stop short of it - further when fast)
	local v = math.max(me.speed * dir, 0)
	local reach = PROBE + v * v / (2 * STOP) + v * 0.2
	local plat = me.plat
	local z = dir > 0 and math.max(me.front, plat and plat[4] or me.front) + reach or math.min(me.back, plat and plat[3] or me.back) - reach
	local xs = { -me.half, 0, me.half }
	if plat then
		table.insert(xs, plat[1])
		table.insert(xs, plat[2])
	end
	for _, x in ipairs(xs) do
		local p = cf:PointToWorldSpace(Vector3.new(x, 0, z))
		-- no sea there (land, past the map's edge), another water's level, or its floor too near the surface
		local sea = seaAt(p)
		if not sea or math.abs(sea - me.water) > 2 or floorAt(p, ignore) > sea - SHALLOW then
			return true
		end
	end
	return false
end
-- afloat or not: no water under it - the drive, the float and the upright hold all let go (it falls, and lies where it
-- lands); back in water - they take it again, heading the way it now points
local function setAfloat(me, on)
	me.dry = not on
	local root = me.root
	if on then
		local fwd = root.CFrame:VectorToWorldSpace(Vector3.zAxis)
		me.yaw = math.atan2(fwd.X, fwd.Z)
	end
	me.speed = 0
	for _, name in ipairs({ "BoatMove", "BoatTurn", "BoatFloat" }) do
		local c = root:FindFirstChild(name)
		if c then
			c.Enabled = on
		end
	end
	local move = root:FindFirstChild("BoatMove")
	if move then
		move.PlaneVelocity = Vector2.zero
	end
	me.model:SetAttribute("BoatSpeed", 0)
	me.model:SetAttribute("Afloat", on)
end

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	for model, me in pairs(boats) do
		if not model.Parent or not me.root.Parent then
			boats[model] = nil
			for _, c in me.conns or {} do
				c:Disconnect()
			end
			continue
		end
		me.t += dt
		if me.moored then
			continue -- (still and anchored: being built on)
		end
		-- (2026-12-05) drifting with nobody at the helm: run by someone standing on it (riderOf), checked 3 times a second
		-- (2026-12-06, play test log: every piece built while it sailed, the engine gave the raft to the server for 0.05 -
		-- 0.3 s - the builder's screen showed it stop, then jump on 4-10 studs. Whoever should run it is now put back the
		-- very next frame whenever it isn't them, whatever took it - not only at the next 0.3 s check)
		me.clientDriven = false
		if not me.reown then
			me.ownT = (me.ownT or 0) - dt
			if me.ownT <= 0 then
				me.ownT = 0.3
				local occ = me.seat.Occupant
				if occ then
					me.ownWant = game:GetService("Players"):GetPlayerFromCharacter(occ.Parent)
				else
					local cur
					pcall(function()
						cur = me.root:GetNetworkOwner()
					end)
					me.ownWant = riderOf(me, me.ownWant or cur, os.clock() < (me.badUntil or 0) and me.badOwner or nil)
				end
			end
			-- (2026-12-06) the driver's screen runs the driving itself (BoatDriveClient); the server follows it while that
			-- screen runs the raft - unless the raft went faster / turned harder than it can: then the server runs it for 3 s
			local want = me.ownWant
			if (me.serverUntil and os.clock() < me.serverUntil) or (want and want == me.badOwner and os.clock() < (me.badUntil or 0)) then
				want = nil
			end
			pcall(function()
				local owner = me.root:GetNetworkOwner()
				-- (2026-12-06, user video 16_15_00: "when the player got laggy and switched apps, he's on phone") the screen
				-- running the raft stopped sending it (a phone app in the background, a lag spike) - for everyone it would
				-- stop dead, then jump on when it came back. Nothing from it for 0.5 s (or its ping over 1 s): another
				-- player on it runs it - or the server - and that player not again for 5 s
				if owner ~= me.lastOwner then
					me.lastOwner, me.ownSince = owner, os.clock()
				end
				if owner and owner == want and os.clock() - me.ownSince > 0.75 then
					local okP, ping = pcall(owner.GetNetworkPing, owner)
					if me.root.ReceiveAge > 0.5 or (okP and typeof(ping) == "number" and ping > 1) then
						me.badOwner, me.badUntil = owner, os.clock() + 5
						want = not me.seat.Occupant and riderOf(me, nil, owner) or nil
						me.ownWant = want
					end
				end
				if owner ~= want then
					me.root:SetNetworkOwner(want)
					owner = want
				end
				local occ = me.seat.Occupant
				me.clientDriven = want ~= nil and owner == want and occ ~= nil and occ.Parent == want.Character
			end)
		end
		-- (2026-12-03) the water under it: none (pushed / dragged off the sea) - it falls like any heavy thing; nothing holds
		-- it up or drives it, and it isn't moored (that would lift it back to the water's level) till it's in water again
		me.seaCheck = (me.seaCheck or 0) - dt
		if me.seaCheck <= 0 then
			me.seaCheck = 0.15
			local sea = seaAt(me.root.Position)
			if sea then
				me.water, me.dryFor = sea, 0
				if math.abs((model:GetAttribute("RaftWaterY") or -1e9) - sea) > 0.05 then
					model:SetAttribute("RaftWaterY", sea)
				end
				if me.dry then
					setAfloat(me, true)
				end
			else
				me.dryFor = (me.dryFor or 0) + 0.15
				if me.dryFor >= 0.3 and not me.dry then
					setAfloat(me, false)
				end
			end
		end
		if me.dry then
			continue
		end
		-- (nobody at the helm and it has drifted to a stop: moored again)
		if not me.seat.Occupant and math.abs(me.speed) < 0.2 then
			me.stillFor = (me.stillFor or 0) + dt
			if me.stillFor > 1 then
				moor(me)
				continue
			end
		else
			me.stillFor = 0
		end
		local throttle, steer = 0, 0
		if me.seat.Occupant then
			throttle, steer = me.seat.ThrottleFloat, me.seat.SteerFloat
			-- (2026-12-05, multiplayer scan: the driver's screen sets these - a NaN / huge one broke the raft for everyone)
			throttle = throttle == throttle and math.clamp(throttle, -1, 1) or 0
			steer = steer == steer and math.clamp(steer, -1, 1) or 0
			-- (the driver's screen stopped sending - app in the background: it drifts on as with nobody at the helm)
			if me.badOwner and os.clock() < (me.badUntil or 0) and me.badOwner.Character == me.seat.Occupant.Parent then
				throttle, steer = 0, 0
			end
		end
		-- (shallows / no sea ahead or astern: it won't go on that way - it brakes hard and stops short of it)
		me.checkAt = (me.checkAt or 0) - dt
		if me.checkAt <= 0 then
			me.checkAt = 0.15
			me.blockedFwd = shallowAhead(me, 1)
			me.blockedBack = shallowAhead(me, -1)
			-- (the screen at the helm brakes for them too)
			if model:GetAttribute("BlockFwd") ~= me.blockedFwd then
				model:SetAttribute("BlockFwd", me.blockedFwd)
			end
			if model:GetAttribute("BlockBack") ~= me.blockedBack then
				model:SetAttribute("BlockBack", me.blockedBack)
			end
		end
		if me.clientDriven then
			-- (2026-12-06) driven from the helm's screen: the server goes by where it is and how it moves (for the shallows
			-- check, the tiller everyone else sees, mooring) - and checks it isn't faster / turning harder than it can
			local f = me.root.CFrame:VectorToWorldSpace(Vector3.zAxis)
			local flat = Vector3.new(f.X, 0, f.Z)
			local v = me.root.AssemblyLinearVelocity
			local flatV = Vector3.new(v.X, 0, v.Z)
			if flat.Magnitude > 0.1 then
				me.yaw = math.atan2(flat.X, flat.Z)
				me.speed = flatV:Dot(flat.Unit)
			end
			me.steer += (steer - me.steer) * math.min(1, dt * 6)
			if flatV.Magnitude > MAX_SPEED * 1.15 + 4 or math.abs(me.root.AssemblyAngularVelocity.Y) > TURN_RATE * 1.5 + 0.6 then
				me.overFor = (me.overFor or 0) + dt
			else
				me.overFor = 0
			end
			if me.overFor > 0.5 then
				me.overFor = 0
				me.serverUntil = os.clock() + 3
				me.clientDriven = false
				me.speed = math.clamp(me.speed, -MAX_BACK, MAX_SPEED)
				pcall(function()
					me.root:SetNetworkOwner(nil)
				end)
			end
		else
			Drive.step(me, dt, throttle, steer) -- (speed: slow to gather, slow to lose; the turn answers the helm)
		end
		local way = math.clamp(math.abs(me.speed) / MAX_SPEED, 0, 1)
		-- afloat: its draft under the water, the swell, leaning into the turn
		local heave, pitch, roll = swell(me)
		roll += math.rad(-3) * me.steer * way * (me.swellK and me.swellK.X or 1)
		local fwd = Vector3.new(math.sin(me.yaw), 0, math.cos(me.yaw))
		local y = me.water - DRAFT - me.bottom + heave
		-- (thrown well off the water somehow: the server takes it back and puts it on the water)
		if math.abs(me.root.Position.Y - y) > 12 then
			me.reown, me.clientDriven = true, false
			pcall(function()
				me.root:SetNetworkOwner(nil)
			end)
			me.root.AssemblyLinearVelocity, me.root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			local p = me.root.Position
			me.root.CFrame = CFrame.new(p.X, y, p.Z) * CFrame.Angles(0, me.yaw, 0)
		end
		-- (2026-12-05, scan: back on the water after that, the driver runs it again - it stayed with the server)
		if me.reown and math.abs(me.root.Position.Y - y) < 3 then
			me.reown = nil
			local occ = me.seat and me.seat.Occupant
			local pl = occ and game:GetService("Players"):GetPlayerFromCharacter(occ.Parent)
			if pl then
				pcall(function()
					me.root:SetNetworkOwner(pl)
				end)
			end
		end
		local move = me.root:FindFirstChild("BoatMove")
		local align = me.root:FindFirstChild("BoatTurn")
		local float = me.root:FindFirstChild("BoatFloat")
		-- (driven from the helm's screen: that screen sets these - BoatDriveClient)
		if move and not me.clientDriven then
			move.PlaneVelocity = Vector2.new(fwd.X, fwd.Z) * me.speed
		end
		if float and not me.clientDriven then
			-- (it holds the centre of mass's height: the root's level + its height above the root)
			local at = float.Attachment0 and float.Attachment0.WorldPosition or me.root.Position
			float.Position = Vector3.new(at.X, y + (me.com and me.com.Y or 0), at.Z)
		end
		if align and not me.clientDriven then
			align.CFrame = CFrame.Angles(0, me.yaw, 0) * CFrame.Angles(pitch, 0, roll)
		end
		-- the tiller / rudder: over to the side it's steering (opposite to the turn, as a tiller goes)
		if me.swing then
			local a = me.steer * math.rad(28)
			if math.abs(a - (me.swingA or 0)) > math.rad(0.5) then
				me.swingA = a
				local p = me.postLocal
				for _, s in ipairs(me.swing) do
					-- C0 = root -> joint; turned about the post's vertical axis (in root space)
					local about = CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.new(-p)
					s.joint.C0 = about * s.c0
				end
			end
		end
		model:SetAttribute("BoatSpeed", math.floor(me.speed * 10 + 0.5) / 10)
		model:SetAttribute("BoatSteer", math.floor(me.steer * 20 + 0.5) / 20)
	end
end)

-- (2026-12-04, user: "i cant build on the boat while its moving") building on a raft while it sails - BuildingServer calls
-- ServerStorage.RaftSailEdit(raft, "open"), places / upgrades / breaks as on a moored raft, then (raft, "close"), all in
-- one go (nothing simulates in between): open = its builds held by their welds where they stood when it moored, then
-- unwelded and anchored there (the frame every stored CF is in - the shaping, corner posts and the rest work there as
-- always); close = everything on it then (its old builds and the new) onto the raft where it is now, welded to it and let
-- go - they sail on.
local sailEdit = game:GetService("ServerStorage"):FindFirstChild("RaftSailEdit") or Instance.new("BindableFunction")
sailEdit.Name = "RaftSailEdit"
sailEdit.Parent = game:GetService("ServerStorage")
-- (2026-12-05, user: "when theres so much stuff on the boat and one drivign and one palcing it lags so much") a build only
-- reshapes pieces within 20 studs of it (touched) and the corner posts beside them (up to ~26) - only the builds whose
-- place is within EDIT_REACH of it are opened; the rest stay welded and untouched (they keep OnRaft, so the build skips
-- them and close leaves them be). Opening every build on a big raft re-made every joint of it on each build: the raft
-- stopped and jumped on every screen but the driver's, and the server sent hundreds of parts each time. at = nil (a
-- piece broken - what falls with it can be anywhere on it): all, as before
local EDIT_REACH = 44 -- (2026-12-05: a corner post goes in a piece up to ~32 studs from the build - room to spare)
sailEdit.OnInvoke = function(model, phase, at)
	local me = boats[model]
	if not me or me.moored or not me.mooredAt then
		return false
	end
	if phase == "open" then
		local toReal = me.root.CFrame * me.mooredAt:Inverse()
		me.editAt = toReal
		local back = toReal:Inverse()
		local folder = workspace:FindFirstChild("Buildings")
		-- (what was on it, and what stood anywhere before: close takes back only its own and what is new)
		me.editHad, me.editOld, me.editKeep = {}, {}, {}
		-- (2026-12-05, user video 10_00_08: "when i build when some player on boat the boat stops for me only when i build
		-- its like visuals my clinet only") no carried part is moved by writing its place: a place written on a part of a
		-- raft that sails - even put back bit for bit in close, as it was - goes to every screen as a move of the whole
		-- raft, and every screen but the one running it (the driver's) put the raft where the server had it: it stood still
		-- ~0.2 s, then jumped on 4-10 studs (play test with lag, every build). Each part goes into the moored frame through
		-- its weld instead (C0 set to its place there, from where the raft is now), then the weld is switched off; close
		-- gives the weld its own C0 back and switches it on - nothing about the part reaches the screens
		me.editSaved = {}
		-- (what stood before: close takes the new ones from what isn't in here - a plain list, nothing read off each build.
		-- 2026-12-05, user video 13_40_17: "i placed a platfomr and it got placed over there" - catching them with
		-- ChildAdded missed them: its handler runs only after close (deferred events), so a platform built was never put
		-- on the raft and stood where the raft had moored)
		for _, b in ipairs(folder and folder:GetChildren() or {}) do
			me.editOld[b] = true
		end
		local open = {}
		for _, b in ipairs(me.carried or {}) do
			local near = true
			if typeof(at) == "Vector3" and b.Parent then
				local ok, piv = pcall(function()
					return b:IsA("Model") and b:GetPivot().Position or b.Position
				end)
				near = not ok or (back * piv - at).Magnitude <= EDIT_REACH
			end
			if near then
				me.editHad[b] = true
				table.insert(open, b)
			else
				table.insert(me.editKeep, b)
			end
		end
		local rc = me.root.CFrame
		for _, b in ipairs(open) do
			if folder and b.Parent == folder then -- (not one fading out after an upgrade: it fades where it is)
				-- (2026-12-04, user video 08_14_48: "anything i build while boats moving ... it moves them") exactly where its
				-- weld holds it (C0 = its place in the moored frame), not by the raft's place read after the welds changed
				eachPart(b, function(p)
					local w = p:FindFirstChild("RaftWeld")
					if w and w:IsA("Weld") and w.Enabled and w.Part0 == me.root and w.Part1 == p and not p.Anchored then
						me.editSaved[p] = { c0 = w.C0 }
						w.C0 = rc:Inverse() * (me.mooredAt * w.C0)
					end
				end)
				-- (2026-12-04, user video 08_30_34: "when i build something while driving it snap the boat and twitch") its
				-- weld is switched off, not destroyed (close switches the same one on again): a weld made new reached the
				-- screens frames after the piece was let go - for 3-4 frames dozens of loose parts sat inside the raft on
				-- every screen, shoving it (the twitch) and shown off it (play test, driver's screen)
				eachPart(b, function(p)
					local w = p:FindFirstChild("RaftWeld")
					if w then
						w.Enabled = false
					end
					p.Anchored = true
					local sv = me.editSaved[p]
					if sv then
						sv.cf, sv.size = p.CFrame, p.Size -- (as it stands there: close sees whether the build changed it)
					else
						p.CFrame = back * p.CFrame -- (one its weld didn't hold: moved there)
					end
				end)
				b:SetAttribute("OnRaft", nil)
			end
		end
		return true
	elseif phase == "close" then
		-- (2026-12-04) onto the raft where it is now; each weld's offset = the piece's place in the moored frame (as at
		-- unmoor) - not worked out from the raft's place read after the welds changed (it had moved a physics step on:
		-- every piece built / kept came out up to 0.1 stud off the rest at full speed, and it added up)
		local toReal = me.root.CFrame * me.mooredAt:Inverse()
		me.editAt = nil
		local had, old = me.editHad or {}, me.editOld or {}
		local saved = me.editSaved or {}
		local keep = me.editKeep or {}
		me.editHad, me.editOld, me.editSaved, me.editKeep = nil, nil, nil, nil
		local list = {}
		local folder = workspace:FindFirstChild("Buildings")
		-- (what it had opened, and what was built while open: on this raft or in its area)
		local seen = {}
		local function consider(b)
			if seen[b] or b.Parent ~= folder or b:GetAttribute("OnRaft") then
				return
			end
			seen[b] = true
			local pos = b:IsA("Model") and b:GetPivot().Position or (b:IsA("BasePart") and b.Position)
			local raftOf = b:GetAttribute("Raft")
			if raftOf ~= nil and raftOf ~= me.id then
				pos = nil -- (another raft's - 2026-12-05, multiplayer scan)
			end
			if pos and (had[b] or raftOf == me.id or inFootprint(me, me.mooredAt, pos)) then
				table.insert(list, b)
			end
		end
		for b in had do
			consider(b)
		end
		for _, b in ipairs(folder and folder:GetChildren() or {}) do
			if not old[b] then
				consider(b) -- (built while it was open)
			end
		end
		local root = me.root
		for _, b in ipairs(list) do
			local fine, why = pcall(function() -- (2026-12-05, scan: one piece failing never leaves the rest off the raft)
			-- (2026-12-05, user video 10_00_08 - see open) a part the build didn't touch (where open left it, its size the
			-- same) gets its weld's own offset back and is held on again - nothing about it written. Let go first: welded
			-- while still anchored where it stands in the moored frame, the raft would be put there. A part the build
			-- changed (moved / re-sized - a platform's edge as the next one goes up beside it) is swapped for a copy of it
			-- made new, held on as it comes: a part made new reaches the screens already on the raft (play test: no stop).
			-- New parts (the piece built, a corner post) as before
			local all = {}
			eachPart(b, function(p)
				table.insert(all, p)
			end)
			for _, p in ipairs(all) do
				if p:GetAttribute("RaftMassless") == nil then
					p:SetAttribute("RaftMassless", p.Massless)
				end
				p.Massless = true
				-- (a Weld with its offset set here, not a WeldConstraint: a WeldConstraint works its offset out again on
				-- each screen from where the parts are shown there - the raft is shown a moment behind where it is, so a
				-- piece just built sat ahead of it till the physics caught up; user: "it moves alone then for few
				-- seconds it gets back on the boat")
				local w = p:FindFirstChild("RaftWeld")
				local sv = saved[p]
				if sv and w and w:IsA("Weld") and p.CFrame == sv.cf and p.Size == sv.size then
					p.Anchored = false
					w.C0 = sv.c0
					w.Part0, w.Part1 = root, p
					w.Enabled = true
				else
					local c0 = me.mooredAt:ToObjectSpace(p.CFrame) -- (it stands in the moored frame now)
					local old, parent = nil, p.Parent
					if sv then
						local copy = p:Clone()
						if copy then
							old, p = p, copy
							p.CFrame = toReal * old.CFrame
						else
							p.CFrame = toReal * p.CFrame
						end
					else
						p.CFrame = toReal * p.CFrame
					end
					-- (2026-12-04, user video 08_30_34) the piece's own weld switched on again (a new one only for a new
					-- piece), then it's let go: the screens get it already held on - never a loose part in the raft.
					-- (whatever anchoring did to who runs the raft is set right below)
					-- (2026-12-06, play test log: "the boat stops on my client" - each build gave the raft to the server for up
					-- to 0.3 s) any piece joining the raft makes the engine hand it to the server (tested both orders); the
					-- Heartbeat owner guard gives it straight back next frame. Here: weld set up but off, part let go, weld on -
					-- all in this one go, never an anchored part welded on (the screens still get it already held on)
					w = p:FindFirstChild("RaftWeld")
					if w and w:IsA("Weld") then
						w.Enabled = false
						w.C0 = c0
						w.Part0, w.Part1 = root, p
					else
						if w then
							w:Destroy()
						end
						w = Instance.new("Weld")
						w.Name = "RaftWeld"
						w.Enabled = false
						w.C0 = c0
						w.Part0, w.Part1 = root, p
						w.Parent = p
					end
					p.Anchored = false
					w.Enabled = true
					if old then
						p.Parent = parent
						if parent:IsA("Model") and parent.PrimaryPart == old then
							parent.PrimaryPart = p
						end
						old:Destroy()
					end
				end
			end
			end)
			if not fine then
				warn("BoatServer (sail edit close): " .. tostring(why))
			end
		end
		for _, b in ipairs(list) do
			b:SetAttribute("OnRaft", me.id)
		end
		-- (and the driver keeps running it, whatever happened to it in between)
		local driver = me.seat and me.seat.Occupant and game:GetService("Players"):GetPlayerFromCharacter(me.seat.Occupant.Parent)
		-- (2026-12-04, user video 08_51_35: "now it stops the boat when i build ... it moves the builds") nobody at the
		-- helm: the player nearest it (the one building on it) runs it. Run by the server, every build re-made its joints
		-- on each screen and the screens held it still ~0.2 s, then it jumped on 4 studs (the new piece flew in where it
		-- had been) - play test, coasting at 24 studs/s
		if not driver then
			local best = 60
			for _, pl in game:GetService("Players"):GetPlayers() do
				local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
				-- (2026-12-05, multiplayer scan: only someone on it - not a swimmer passing by)
				if hrp and hum and hum.Health > 0 and (hrp.Position - root.Position).Magnitude < best
					and inFootprint(me, root.CFrame, hrp.Position) then
					best, driver = (hrp.Position - root.Position).Magnitude, pl
				end
			end
		end
		-- (set only when it changed: set again each build, the raft's motion was handed over afresh every time)
		pcall(function()
			if root:GetNetworkOwner() ~= driver then
				root:SetNetworkOwner(driver)
			end
		end)
		for _, b in ipairs(keep) do
			if b.Parent == folder and b:GetAttribute("OnRaft") == me.id then
				table.insert(list, b) -- (the far builds, never opened: still on it)
			end
		end
		me.carried = list
		recomputeBox(me)
		for _, b in ipairs(list) do
			if inSailCell(me, b) then
				removeSail(me)
			end
		end
		return true
	end
	return false
end

for _, m in ipairs(workspace:GetChildren()) do
	if m:IsA("Model") and m.Name == "Boat" then
		task.spawn(setUp, m)
	end
end
workspace.ChildAdded:Connect(function(m)
	if m:IsA("Model") and m.Name == "Boat" then
		task.defer(setUp, m)
	end
end)

-- (2026-12-06, user video 16_15_00: "make the boats all share one boat ... you can see how he's going back and forth")
-- players standing on a sailing raft: on each screen the raft is where that screen's physics has it, but another player
-- standing on it was drawn where they were in the world a lag ago - with the raft moving under them they slid back and
-- forth over the deck (far worse for a laggy phone). Each screen now sends where its own player stands ON the raft
-- (RaftRiderClient, 10 a second, the root's space) and every other screen draws them there on the raft as it has it
do
	local RS, Plrs = game:GetService("ReplicatedStorage"), game:GetService("Players")
	local riderRemote = RS:FindFirstChild("RaftRider") or Instance.new("UnreliableRemoteEvent")
	riderRemote.Name = "RaftRider"
	riderRemote.Parent = RS
	local riderLast = {}
	riderRemote.OnServerEvent:Connect(function(player, model, rel)
		local now = os.clock()
		if now - (riderLast[player] or 0) < 0.05 then
			return -- (20 a second at most)
		end
		riderLast[player] = now
		if model ~= nil then
			if typeof(model) ~= "Instance" or not (boats[model] or game:GetService("CollectionService"):HasTag(model, "PaddleRaft"))
				or typeof(rel) ~= "CFrame" or rel.Position ~= rel.Position
				or rel.Position.Magnitude > 300 then
				return
			end
		else
			rel = nil
		end
		for _, pl in ipairs(Plrs:GetPlayers()) do
			if pl ~= player then
				riderRemote:FireClient(pl, player, model, rel)
			end
		end
	end)
	Plrs.PlayerRemoving:Connect(function(player)
		riderLast[player] = nil
	end)
end
