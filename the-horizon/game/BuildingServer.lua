local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Building = ReplicatedStorage:WaitForChild("Building")
local Shared = require(Building:WaitForChild("Shared"))
local Pieces = Building:WaitForChild("Pieces")
local Place = Building:WaitForChild("Place")
local Upgrade = Building:WaitForChild("Upgrade")
local Demolish = Building:WaitForChild("Demolish")
local Fx = Building:WaitForChild("Fx")
local Repair = Building:WaitForChild("Repair")
local Costs = require(Building:WaitForChild("Costs"))
local ServerStorage = game:GetService("ServerStorage")

local function inventory(command, player, item, amount)
	local api = ServerStorage:FindFirstChild("InventoryApi")
	if not api or not item then
		return false
	end
	local ok, result = pcall(api.Invoke, api, command, player, item, amount)
	return ok and result
end

local function pay(player, material, amount)
	if not material then
		return false
	end
	if amount <= 0 then
		return true
	end
	return inventory("take", player, Costs.ITEM[material], amount) == true
end

local function giveBack(player, material, amount)
	if material and amount > 0 then
		inventory("give", player, Costs.ITEM[material], amount)
	end
end

local DOOR_OPEN = -100
local DOOR_TWEEN = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FX_RANGE = 160
local HIT_RESET = 5
local COLLAPSE_DELAY = 0.18

local buildings = Workspace:FindFirstChild("Buildings")
if not buildings then
	buildings = Instance.new("Folder")
	buildings.Name = "Buildings"
	buildings.Parent = Workspace
end

local reg = Shared.newRegistry()
local stab = setmetatable({}, { __mode = "k" })

-- (2026-12-05, scan "anything without a limit": every placement / break worked out the stability of every piece on the
-- map, up to 4 times over - the more everyone built, the longer each placement took; a collapse of N pieces did it N
-- times.) Now: only the build joined to where something changed (pieces within STAB_LINK of each other, outward from
-- there - further than any piece's stability looks), and at most once a frame - asked for again before then (a check,
-- a collapse), it's worked out right then. restabilize() with no place = everything (start, a raft moored)
local STAB_LINK = 28
local stabAt, stabAll, stabQueued = {}, false, false
local function joinedTo(points)
	local seen, list = {}, {}
	for _, p in points do
		for _, e in reg:near(p, STAB_LINK) do
			if not seen[e.model] then
				seen[e.model] = true
				table.insert(list, e)
			end
		end
	end
	local i = 1
	while i <= #list do
		local e = list[i]
		i += 1
		for _, o in reg:near(e.cf.Position, STAB_LINK) do
			if not seen[o.model] then
				seen[o.model] = true
				table.insert(list, o)
			end
		end
	end
	return list
end
local function runStability()
	if not stabQueued then
		return
	end
	stabQueued = false
	local only = not stabAll and joinedTo(stabAt) or nil
	table.clear(stabAt)
	stabAll = false
	local new = Shared.computeStability(reg, only, stab)
	if not only then
		stab = setmetatable({}, { __mode = "k" })
	end
	for model, v in new do
		stab[model] = v
		local r = math.floor(v * 1000 + 0.5) / 1000
		if model:GetAttribute("Stability") ~= r then
			model:SetAttribute("Stability", r)
		end
	end
end
local function stabilityOf(e)
	runStability()
	return stab[e.model] or 0
end
local function restabilize(at)
	if typeof(at) == "Vector3" then
		table.insert(stabAt, at)
	else
		stabAll = true
	end
	if not stabQueued then
		stabQueued = true
		task.defer(runStability)
	end
end

local function fxNear(kind, model, mat, toReal, skip)
	local cf, size = model:GetBoundingBox()
	if toReal then
		cf = toReal * cf -- (a piece on a sailing raft, opened: the effect where the raft really is - 2026-12-04)
	end
	for _, plr in Players:GetPlayers() do
		local root = plr ~= skip and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - cf.Position).Magnitude < FX_RANGE then
			Fx:FireClient(plr, kind, cf, size, mat)
		end
	end
end

-- (2026-12-03) the hinge per door, kept here: a door on a raft gets its new hinge when the raft moors (RaftRebase)
local doorHinge = setmetatable({}, { __mode = "k" })
local function setupDoor(model, cf)
	local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not prompt then
		return
	end
	local hinge = cf * CFrame.new(-2.35, 0, 0)
	doorHinge[model] = hinge
	local offsets = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Root" then
			offsets[p] = hinge:ToObjectSpace(p.CFrame)
		end
	end
	local angle = Instance.new("NumberValue")
	angle.Name = "Swing"
	angle.Parent = model
	angle.Changed:Connect(function(a)
		-- (UPDATE 142, 2026-12-06, user video 19_03_05: "door doesnt open" - on a sailing raft E did nothing) sailing: its
		-- parts are held on by their RaftWelds, so the door swings by their offsets (C0) round the hinge where its Root's
		-- weld holds it - no part's place is written (that would drag the raft)
		if model:GetAttribute("OnRaft") then
			local root = model:FindFirstChild("Root")
			local rw = root and root:FindFirstChild("RaftWeld")
			if rw and rw:IsA("Weld") then
				local swung = rw.C0 * CFrame.new(-2.35, 0, 0) * CFrame.Angles(0, math.rad(a), 0)
				for p, off in offsets do
					local w = p.Parent and p:FindFirstChild("RaftWeld")
					if w and w:IsA("Weld") and w.Part0 == rw.Part0 then
						w.C0 = swung * off
					end
				end
			end
			return
		end
		local turned = doorHinge[model] * CFrame.Angles(0, math.rad(a), 0)
		for p, off in offsets do
			p.CFrame = turned * off
		end
	end)
	local open = false
	local turn = 0
	prompt.Triggered:Connect(function(player)
		-- (UPDATE 142: sailing too - Swing moves it through its raft welds then, see above)
		open = not open
		turn += 1
		prompt.ActionText = open and "Close" or "Open"
		model:SetAttribute("Open", open)
		model:SetAttribute("OpenAt", Workspace:GetServerTimeNow())
		local goal = open and DOOR_OPEN or 0
		if model:GetAttribute("OnRaft") then
			TweenService:Create(angle, DOOR_TWEEN, { Value = goal }):Play()
		else
			local mine = turn
			task.delay(DOOR_TWEEN.Time, function()
				if turn == mine then
					angle.Value = goal
				end
			end)
		end
		local d = Shared.Pieces[model:GetAttribute("Piece")]
		fxNear(open and "doorOpen" or "doorClose", model, d and d.mat, nil, player)
	end)
end

local function shapeWall(model)
	local id = model:GetAttribute("Piece")
	local d = Shared.Pieces[id]
	local socket, rot = model:GetAttribute("CF"), model:GetAttribute("Rot") or 0
	local tl, tr = Shared.wallTrims(reg, socket, model)
	if rot == 1 then
		tl, tr = tr, tl
	end
	local base = Shared.pivot(d, socket, rot)
	local drop = Shared.platformDrop(reg, base.Position)
	if model:GetAttribute("TrimL") == tl and model:GetAttribute("TrimR") == tr and (model:GetAttribute("Drop") or 0) == drop and (model:GetAttribute("In") or 0) == Shared.stoneIn(reg, d, base) then
		return
	end
	model:SetAttribute("TrimL", tl)
	model:SetAttribute("TrimR", tr)
	model:SetAttribute("Drop", drop)
	model:SetAttribute("In", Shared.stoneIn(reg, d, base))
	local pivot = base + Vector3.new(0, Shared.wallLift(socket) - drop, 0)
	local inZ = Shared.stoneIn(reg, d, base)
	local k = (Shared.G - tl - tr) / Shared.G
	local template = Pieces[id]
	for _, p in model:GetChildren() do
		local t = p:IsA("MeshPart") and template:FindFirstChild(p.Name)
		if t then
			local lc = t.CFrame
			p.Size = Vector3.new(t.Size.X * k, t.Size.Y, t.Size.Z)
			p.CFrame = pivot * CFrame.new(-6 + tl + (lc.X + 6) * k, lc.Y, lc.Z + inZ) * lc.Rotation
		end
	end
end

-- (2026-12-04, user video Roblox-2026-12-04T06_05_50: "a wall and ceiling and 2 walls up ... the ceiling isnt supposed
-- to be like that ... its outside") a ceiling built out beside a wall: its open side edge (0.055 / 0.12 past the cell
-- edge) stuck out past the free ends of the walls under and over it (5.94 / ~5.90 out) - between them the ceiling's
-- end looked like the lower wall's post grown wider, with a light cap. Such an edge ends 0.01 behind those wall ends.
-- Only walls standing outside the ceiling's square (beside it), straight across the edge, with a free end there; a
-- room's ceiling over its walls keeps its edge out over them as before.
local BESIDE_GAP = 0.01
local DECK_SLAB_END = { wood = 0, stone = -0.04, metal = -0.03 } -- (planks end at 6.0, stones at 5.96, metal plates 5.97 in the templates; frames 6.02)
local wallReach = {}
local function wallEndFace(e, eg) -- -> how far (along the edge's normal, from the edge) the nearest such wall end is
	local face
	local along = Vector3.new(-eg.n.Z, 0, eg.n.X)
	for _, o in reg:near(eg.mid, 16) do -- (a wall under it: its socket is a storey down, ~13.4 away)
		local od = o.def
		local dy = o.cf.Y - e.cf.Y
		if od.cat == "wall" and (od.height or Shared.H) >= Shared.H - 0.01 and Pieces:FindFirstChild(o.id)
			and (math.abs(dy) < 0.5 or math.abs(dy + Shared.H) < 0.5) then
			local base = Shared.pivot(od, o.cf, o.rot)
			local side = math.abs((base.Position - eg.mid):Dot(along))
			local ax = base.RightVector:Dot(eg.n)
			if math.abs(ax) > 0.99 and side > Shared.G / 2 - 0.05 and side < Shared.G / 2 + 1 then
				if not wallReach[o.id] then
					local lo, hi = 0, 0
					for _, p in Pieces[o.id]:GetChildren() do
						if p:IsA("MeshPart") then
							local r = p.CFrame.Rotation
							local hx = (math.abs(r.RightVector.X) * p.Size.X + math.abs(r.UpVector.X) * p.Size.Y + math.abs(r.LookVector.X) * p.Size.Z) / 2
							lo, hi = math.min(lo, p.CFrame.X - hx), math.max(hi, p.CFrame.X + hx)
						end
					end
					wallReach[o.id] = { lo, hi }
				end
				local tl, tr = Shared.wallTrims(reg, o.cf, o.model)
				if o.rot == 1 then
					tl, tr = tr, tl
				end
				local k = (Shared.G - tl - tr) / Shared.G
				local x = ax > 0 and -6 + tl + (wallReach[o.id][2] + 6) * k or -6 + tl + (wallReach[o.id][1] + 6) * k
				local at = (base * Vector3.new(x, 0, 0) - eg.mid):Dot(eg.n)
				if (ax > 0 and tr or tl) == Shared.FREE_END and math.abs(at) < 0.5 then
					face = math.min(face or at, at)
				end
			end
		end
	end
	return face
end
-- (2026-12-04, user image + video 07_00_06: "from the front its bugged as well") an open edge with a full wood wall
-- standing ON it and none under it (an upper wall over an open front): the planks / beam (6.055 / 6.02 out) stuck out
-- past that wall's frame face (5.90) - a light strip and a ledge across the front under it. That edge goes the way of the
-- beside one: 0.01 behind the face, so the wall, the planks' edge and the beam under it are one flat front.
local OVER_FACE = -0.10 -- (a wood wall's frame face: 0.10 in from the cell edge)
local function wallOverEdge(e, eg)
	local along = Vector3.new(-eg.n.Z, 0, eg.n.X)
	for _, o in reg:near(eg.mid, 3) do
		local od = o.def
		-- (metal too: its steel frame is the wood beam's size - 2026-12-05)
		if od.cat == "wall" and (od.mat == "wood" or od.mat == "metal") and (od.height or Shared.H) >= Shared.H - 0.01 and math.abs(o.cf.Y - e.cf.Y) < 0.5 then
			local base = Shared.pivot(od, o.cf, o.rot)
			local dv = base.Position - eg.mid
			local inward = -dv:Dot(eg.n)
			if math.abs(dv:Dot(along)) < 0.5 and inward > 0.3 and inward < 0.9 and math.abs(base.RightVector:Dot(along)) > 0.99 then
				return OVER_FACE
			end
		end
	end
	return nil
end

local function shapeDeck(model)
	local e = reg.entries[model]
	if not e or e.def.cat ~= "floor" then
		return
	end
	local d = e.def
	local ext, roles = Shared.SLAB_EXT[d.mat], Shared.SLAB_ROLES[d.mat]
	local disp, sig = {}, {}
	-- (2026-12-03) an open edge over a full wall ends inside that wall (Shared.wallUnderEdge) - it showed outside
	local edges, walled, beside = Shared.edges(d, e.cf), {}, {}
	for i, open in Shared.facadeEdges(reg, e) do
		walled[i] = open and Shared.wallUnderEdge(reg, e, edges[i]) ~= nil
		beside[i] = open and not walled[i] and (wallOverEdge(e, edges[i]) or wallEndFace(e, edges[i])) or nil
		disp[i] = walled[i] and Shared.WALL_DECK_SLAB[d.mat] or beside[i] and beside[i] - BESIDE_GAP - (DECK_SLAB_END[d.mat] or 0)
			or open and ext or 0
		sig[i] = walled[i] and "2" or beside[i] and string.format("3%.3f", beside[i]) or open and "1" or "0"
	end
	local signature = table.concat(sig)
	if model:GetAttribute("Slab") == signature then
		return
	end
	model:SetAttribute("Slab", signature)
	local sx, sz, tx, tz = Shared.slabStretch(d, disp)
	-- (2026-12-02, z-fight sweep: two decks side by side - their frames (wood beam / stone mortar, 6.02 out) overlapped
	-- 0.04 with coplanar faces and flickered; a side with a deck beside it now ends at the cell edge, they just meet)
	local fdisp = {}
	for i, v in disp do
		fdisp[i] = walled[i] and Shared.WALL_DECK_FRAME[d.mat] or beside[i] and beside[i] - BESIDE_GAP - Shared.FRAME_EXT
			or v == 0 and -Shared.FRAME_EXT or Shared.FRAME_OPEN[d.mat]
	end
	local fx, fz, ftx, ftz = Shared.slabStretch(d, fdisp)
	local template = Pieces[e.id]
	for _, p in model:GetChildren() do
		local role = p:IsA("MeshPart") and string.match(p.Name, "__(.+)$")
		local frame = role and Shared.FRAME_ROLES[d.mat] == role
		local t = role and (roles[role] or frame) and template:FindFirstChild(p.Name)
		local sx, sz, tx, tz = sx, sz, tx, tz
		if frame then
			sx, sz, tx, tz = fx, fz, ftx, ftz
		end
		local function along(v)
			return math.abs(v.X) * sx + math.abs(v.Y) + math.abs(v.Z) * sz
		end
		if t then
			local lc = t.CFrame
			local r = lc.Rotation
			p.Size = Vector3.new(t.Size.X * along(r.RightVector), t.Size.Y * along(r.UpVector), t.Size.Z * along(r.LookVector))
			p.CFrame = e.cf * CFrame.new(lc.X * sx + tx, lc.Y, lc.Z * sz + tz) * r
		end
	end
end

-- (2026-12-02, user: the stairs came out through the walls beside them. Like the walls' trims: a stairs keeps its full
-- size on its own, and each side with a wall built on it (same floor, on that edge) ends inside that wall - 0.15 past
-- its middle, behind both its faces (wood's grooves go 0.33 in, stone's 0.45), so nothing shows and the steps barely
-- change (~3%) - meshes and colliders squeezed along that axis only (heights kept); the wall gone, it's back out.
-- (first try ended them at the wall's inner face - a visible squeeze and a seam: user "it's moved")
local STAIR_INTO = 0.15
-- (2026-12-05, user: "stairs gets trhough the window and etc") a wall with an opening (window / door wall) has nothing
-- in its middle there - a stairs ending past its middle came out through the hole. Beside such a wall the stairs end
-- just short of its inner face instead (the planks / mortar go 0.45 out from its middle - wood and stone alike; a metal
-- wall's sheets go 0.48 out - those end at 0.50)
local STAIR_OPEN_FACE = { wood = 0.47, stone = 0.47, metal = 0.50 }
local function stairEnd(w, d)
	if w.def.opening then
		return d - (STAIR_OPEN_FACE[w.def.mat] or 0.47)
	end
	return d < Shared.G / 2 and d + STAIR_INTO or d - STAIR_INTO
end
-- a raised platform in the next cell: the stairs reach that far past their cell edge into it - no gap between the
-- top step and the platform (2026-12-02)
local STAIR_TO_PLATFORM = 0.03
-- (a wall on the NEXT cell's edge of that line - the neighbour foundation's wall - sits 0.6 inside that cell, 6.6 out:
-- user 2026-12-02 "when I place a wall on the other foundation edge there's a gap" - so that side is stretched out
-- to end 0.15 inside that wall instead (~4%); a wall in its own cell on that side wins)
-- (and its top: a full wall's top (10.0) is just under the stairs' top plank (10.05) - from above they z-fought and the
-- plank showed on the wall's top; with such a wall beside it the stairs are lowered ~1% to end 0.08 under that top,
-- inside the wall like the sides. A low wall's top is far from it - nothing to fight, left as is)
local STAIR_TOP_GAP, STAIR_TOP_NEAR = 0.08, 0.4
local wallTops = {}
local function wallTop(id)
	if wallTops[id] == nil then
		local t = Pieces[id]
		local piv = t:GetPivot()
		local h = 0
		for _, p in t:GetChildren() do
			if p:IsA("MeshPart") then
				local lc = piv:ToObjectSpace(p.CFrame)
				local r = lc.Rotation
				h = math.max(h, lc.Y + (math.abs(r.RightVector.Y) * p.Size.X + math.abs(r.UpVector.Y) * p.Size.Y
					+ math.abs(r.LookVector.Y) * p.Size.Z) / 2)
			end
		end
		wallTops[id] = h
	end
	return wallTops[id]
end

local function shapeStairs(model)
	local e = reg.entries[model]
	if not e or e.def.cat ~= "stairs" then
		return
	end
	local template = Pieces[e.id]
	local tpiv = template:GetPivot()
	local pivot = Shared.pivot(e.def, e.cf, e.rot)
	-- the template's reach each way (+x, -x, +z, -z)
	local reach = { px = 0, nx = 0, pz = 0, nz = 0, top = 0 }
	for _, p in template:GetChildren() do
		if p:IsA("MeshPart") then
			local lc = tpiv:ToObjectSpace(p.CFrame)
			local r = lc.Rotation
			local hx = (math.abs(r.RightVector.X) * p.Size.X + math.abs(r.UpVector.X) * p.Size.Y + math.abs(r.LookVector.X) * p.Size.Z) / 2
			local hz = (math.abs(r.RightVector.Z) * p.Size.X + math.abs(r.UpVector.Z) * p.Size.Y + math.abs(r.LookVector.Z) * p.Size.Z) / 2
			reach.px, reach.nx = math.max(reach.px, lc.X + hx), math.max(reach.nx, -(lc.X - hx))
			reach.pz, reach.nz = math.max(reach.pz, lc.Z + hz), math.max(reach.nz, -(lc.Z - hz))
			local hy = (math.abs(r.RightVector.Y) * p.Size.X + math.abs(r.UpVector.Y) * p.Size.Y + math.abs(r.LookVector.Y) * p.Size.Z) / 2
			reach.top = math.max(reach.top, lc.Y + hy)
		end
	end
	-- walls on its edges: how far each side may reach
	local limit = { top = reach.top }
	for _, w in reg:near(pivot.Position, 12) do
		if w.def.cat == "wall" and w.model ~= model then
			local o = pivot:PointToObjectSpace(w.cf.Position)
			if math.abs(o.Y) < 1 then
				local beside = (math.abs(o.Z) < 3 and math.abs(o.X) > 3 and math.abs(o.X) < 7.5)
					or (math.abs(o.X) < 3 and math.abs(o.Z) > 3 and math.abs(o.Z) < 7.5)
				local wt = o.Y + wallTop(w.id)
				if beside and math.abs(wt - reach.top) < STAIR_TOP_NEAR then
					limit.top = math.min(limit.top, wt - STAIR_TOP_GAP)
				end
				if math.abs(o.Z) < 3 and math.abs(o.X) > 3 and math.abs(o.X) < 7.5 then
					local side = o.X > 0 and "px" or "nx"
					local d = math.abs(o.X)
					limit[side] = math.min(limit[side] or math.huge, stairEnd(w, d))
				elseif math.abs(o.X) < 3 and math.abs(o.Z) > 3 and math.abs(o.Z) < 7.5 then
					local side = o.Z > 0 and "pz" or "nz"
					local d = math.abs(o.Z)
					limit[side] = math.min(limit[side] or math.huge, stairEnd(w, d))
				end
			end
		end
	end
	-- raised platforms in the cells beside it (same level): reach right up to them
	for _, m in reg:near(pivot.Position, 14) do
		if m.def.cat == "mahmoud" then
			local o = pivot:PointToObjectSpace(m.cf.Position)
			if math.abs(o.Y) < 1 then
				local side
				if math.abs(o.Z) < 1 and math.abs(math.abs(o.X) - Shared.G) < 1 then
					side = o.X > 0 and "px" or "nx"
				elseif math.abs(o.X) < 1 and math.abs(math.abs(o.Z) - Shared.G) < 1 then
					side = o.Z > 0 and "pz" or "nz"
				end
				if side and not limit[side] then
					limit[side] = Shared.G / 2 + STAIR_TO_PLATFORM
				end
			end
		end
	end
	for _, side in { "px", "nx", "pz", "nz" } do
		limit[side] = limit[side] or reach[side]
	end
	local signature = ("%.2f,%.2f,%.2f,%.2f,%.2f"):format(limit.px, limit.nx, limit.pz, limit.nz, limit.top)
	if model:GetAttribute("StairFit") == signature then
		return
	end
	model:SetAttribute("StairFit", signature)
	-- x' = cx + x * kx (and z) - the reach [-nx, px] squeezed into [-limit.nx, limit.px]
	local kx = (limit.px + limit.nx) / (reach.px + reach.nx)
	local kz = (limit.pz + limit.nz) / (reach.pz + reach.nz)
	local cx = limit.px - reach.px * kx
	local cz = limit.pz - reach.pz * kz
	local ky = limit.top / reach.top -- (from its foot - the template's bottom is at its pivot)
	local function along(v)
		return math.abs(v.X) * kx + math.abs(v.Y) * ky + math.abs(v.Z) * kz
	end
	-- the template's parts in order, by name (the colliders share one name)
	local pool = {}
	for _, t in template:GetChildren() do
		if t:IsA("BasePart") and t.Name ~= "Root" then
			pool[t.Name] = pool[t.Name] or {}
			table.insert(pool[t.Name], t)
		end
	end
	local used = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "Root" and pool[p.Name] then
			used[p.Name] = (used[p.Name] or 0) + 1
			local t = pool[p.Name][used[p.Name]]
			if t then
				local lc = tpiv:ToObjectSpace(t.CFrame)
				local r = lc.Rotation
				p.Size = Vector3.new(t.Size.X * along(r.RightVector), t.Size.Y * along(r.UpVector), t.Size.Z * along(r.LookVector))
				p.CFrame = pivot * CFrame.new(cx + lc.X * kx, lc.Y * ky, cz + lc.Z * kz) * r
			end
		end
	end
end

local function fillRoof(model)
	local e = reg.entries[model]
	if not e then
		return
	end
	local fills = Shared.roofFills(reg, e)
	local sig = {}
	for _, f in fills do
		local p = f.cf.Position
		-- (2026-12-03 sweep 3) a wall standing at the roof's level across a side gable's end: the gable ran out to
		-- that wall's outer face and flickered there - that end now stops 0.06 short, inside the wall
		f.cut = { 0, 0 }
		if string.find(f.id, "GableSide") or string.find(f.id, "GableTall") then
			for i, sgn in { -1, 1 } do
				local out = f.cf.RightVector * sgn
				local corner = p + out * (Shared.G / 2)
				for _, w in reg:near(corner, 7) do
					local d = w.cf.Position - corner
					if w.def.cat == "wall" and math.abs(d.Y) < 1 and math.abs(d:Dot(out) + 0.6) < 0.2
						and math.abs(math.abs(d:Dot(f.cf.LookVector)) - (Shared.G / 2 - 0.6)) < 0.2 then
						f.cut[i] = 0.06
					end
				end
			end
		end
		table.insert(sig, ("%s@%.1f,%.1f,%.1f/%g,%g"):format(f.id, p.X, p.Y, p.Z, f.cut[1], f.cut[2]))
	end
	table.sort(sig)
	local signature = table.concat(sig, "|")
	if model:GetAttribute("Fills") == signature then
		return
	end
	model:SetAttribute("Fills", signature)
	for _, c in model:GetChildren() do
		if c:GetAttribute("Fill") then
			c:Destroy()
		end
	end
	for _, f in fills do
		local fill = Pieces[f.id]:Clone()
		fill:PivotTo(f.cf)
		if f.cut[1] > 0 or f.cut[2] > 0 then
			local tl, tr = f.cut[1], f.cut[2]
			local k = (Shared.G - tl - tr) / Shared.G
			for _, part in fill:GetDescendants() do
				if part:IsA("BasePart") then
					local lc = f.cf:ToObjectSpace(part.CFrame)
					local alongX = math.abs(lc.RightVector.X) > 0.99
					part.CFrame = f.cf * CFrame.new(-6 + tl + (lc.X + 6) * k, lc.Y, lc.Z) * lc.Rotation
					if alongX then
						part.Size = Vector3.new(part.Size.X * k, part.Size.Y, part.Size.Z)
					end
				end
			end
		end
		fill:SetAttribute("Fill", true)
		fill:SetAttribute("PlacedAt", Workspace:GetServerTimeNow())
		fill.Parent = model
	end
end

-- (2026-12-02, z-fight sweep: two roofs side by side overlapped 0.74 along their sides - a stone one beside a wooden
-- one nearly flush there and flickering, the 0.15 lift step not enough over the shingles. A side with another roof
-- beside it (same row, same slope line) now ends at the cell edge, so they meet; ~3% squeeze, the open side keeps
-- its overhang)
local ROOF_TRIM_ROLES = { Beam = true, Plank = true, PlankB = true, Mortar = true, Stone = true, StoneB = true, Steel = true, Sheet = true, SheetB = true }
local function shapeRoof(model)
	local e = reg.entries[model]
	if not e then
		return
	end
	local piv = Shared.pivot(e.def, e.cf, e.rot)
	local lift, shift = Shared.roofSkin(piv)
	local sides = {}
	for i, sgn in { -1, 1 } do
		local want = piv.Position + piv.RightVector * (Shared.G * sgn)
		sides[i] = false
		for _, r in reg:near(want, 2) do
			if r ~= e and r.def.cat == "roof" then
				local rp = Shared.pivot(r.def, r.cf, r.rot)
				if (rp.Position - want).Magnitude < 0.5 and math.abs(rp.LookVector:Dot(piv.LookVector)) > 0.99 then
					sides[i] = true
				end
			end
		end
	end
	-- (2026-12-03 sweep 3) a wall standing in an open side's gable spot (at the roof's own level): the rafter ends
	-- stopped right at its outer face and flickered through it - they now stop inside the wall
	local walled = {}
	for i, sgn in { -1, 1 } do
		local at = piv.Position + piv.RightVector * ((Shared.G / 2 - 0.6) * sgn)
		walled[i] = not sides[i] and reg:find(at, function(w)
			return w.def.cat == "wall" and math.abs(w.cf.Y - piv.Y) < 1
		end) ~= nil
	end
	local signature = (sides[1] and "1" or "0") .. (sides[2] and "1" or "0") .. (walled[1] and "w" or "-") .. (walled[2] and "w" or "-")
	if model:GetAttribute("Trim") == signature then
		return
	end
	model:SetAttribute("Trim", signature)
	local template = Pieces[e.id]
	local base = model:GetPivot()
	local edge = Shared.G / 2
	-- one squeeze for the whole skin (stone / stone B / mortar keep their places to each other)
	local L, R = math.huge, -math.huge
	for _, t in template:GetChildren() do
		local role = t:IsA("MeshPart") and string.match(t.Name, "__(.+)$")
		if role and ROOF_TRIM_ROLES[role] then
			L = math.min(L, t.CFrame.X + shift - t.Size.X / 2)
			R = math.max(R, t.CFrame.X + shift + t.Size.X / 2)
		end
	end
	-- a lifted roof is also 0.05 narrower at an open side: chained up a slope, its sides stood 0.02 from the roof
	-- below's sides where the two overlap (2026-12-02)
	local inset = lift > 0 and (e.def.mat == "stone" and 0.14 or 0.05) or 0
	local L2, R2 = sides[1] and -edge or L + inset + (walled[1] and 0.13 or 0), sides[2] and edge or R - inset - (walled[2] and 0.13 or 0)
	local k = (R2 - L2) / (R - L)
	for _, p in model:GetChildren() do
		local role = p:IsA("MeshPart") and string.match(p.Name, "__(.+)$")
		local t = role and ROOF_TRIM_ROLES[role] and template:FindFirstChild(p.Name)
		if t then
			p.Size = Vector3.new(t.Size.X * k, t.Size.Y, t.Size.Z)
			p.CFrame = base * CFrame.new(L2 + (t.CFrame.X + shift - L) * k, t.CFrame.Y, t.CFrame.Z) * t.CFrame.Rotation
		elseif role and string.find(role, "^Eave") then
			-- the eave strip stays inside a gable on an open side, and meets the next roof's eave beside it
			t = template:FindFirstChild(p.Name)
			local lo = sides[1] and -edge or t.CFrame.X - t.Size.X / 2
			local hi = sides[2] and edge or t.CFrame.X + t.Size.X / 2
			p.Size = Vector3.new(hi - lo, t.Size.Y, t.Size.Z)
			p.CFrame = base * CFrame.new((lo + hi) / 2, t.CFrame.Y, t.CFrame.Z) * t.CFrame.Rotation
		end
	end
end

-- (2026-12-05, metal tier: a metal platform gets the same - its plates as the planks, its steel frame as the beam, its
-- side sheets under the deck go with the plates)
local FOUND_SLAB = { wood = { Plank = true, PlankB = true }, metal = { Plate = true, PlateB = true, Sheet = true, SheetB = true } }
local FOUND_FRAME = { wood = "Beam", metal = "Steel" }
local function shapeFoundation(model)
	local e = reg.entries[model]
	if not e or e.def.cat ~= "foundation" or not FOUND_SLAB[e.def.mat] then
		return
	end
	local d = e.def
	-- its beam (0.02 out) meets the next foundation's at the edge instead of overlapping it
	local disp, bdisp, sig = {}, {}, {}
	-- (2026-12-04, user images "right / left / back": "walls arent allignmented with platforms") a raft platform's open
	-- edge: its planks / beam (6.0 / 6.02 out) stuck out past a wall's frame face (5.90) - a ledge and the platform's side
	-- under the wall, over the water. Every open edge of a raft platform ends 0.01 behind where that face is (5.89), wall or
	-- not - a wall on it is one flat side with it, and nothing changes shape when one goes up (user video 08_02_09: pulled
	-- in only under a wall, "the platform getting reshaped" as it was placed, and stepped against the next one). Platforms
	-- on land are left as they were.
	local raftEdge = model:GetAttribute("Raft") ~= nil
	for i, open in Shared.facadeEdges(reg, e) do
		local inset = open and raftEdge and OVER_FACE - BESIDE_GAP
		disp[i] = inset and inset - (DECK_SLAB_END[d.mat] or 0) or open and -Shared.FOUND_PLANK_IN or 0
		bdisp[i] = inset and inset - Shared.FRAME_EXT or open and 0 or -Shared.FRAME_EXT
		sig[i] = inset and "r" or open and "1" or "0"
	end
	local signature = table.concat(sig)
	if (model:GetAttribute("Slab") or "") == signature then
		return
	end
	model:SetAttribute("Slab", signature)
	local px, pz, ptx, ptz = Shared.slabStretch(d, disp)
	local bx, bz, btx, btz = Shared.slabStretch(d, bdisp)
	local template = Pieces[e.id]
	for _, p in model:GetChildren() do
		local role = p:IsA("MeshPart") and string.match(p.Name, "__(.+)$")
		local t = (FOUND_SLAB[d.mat][role] or role == FOUND_FRAME[d.mat]) and template:FindFirstChild(p.Name)
		local sx, sz, tx, tz = px, pz, ptx, ptz
		if role == FOUND_FRAME[d.mat] then
			sx, sz, tx, tz = bx, bz, btx, btz
		end
		local function along(v)
			return math.abs(v.X) * sx + math.abs(v.Y) + math.abs(v.Z) * sz
		end
		if t then
			local lc = t.CFrame
			local r = lc.Rotation
			p.Size = Vector3.new(t.Size.X * along(r.RightVector), t.Size.Y * along(r.UpVector), t.Size.Z * along(r.LookVector))
			p.CFrame = e.cf * CFrame.new(lc.X * sx + tx, lc.Y, lc.Z * sz + tz) * r
		end
	end
end

local function refreshJoint(v)
	local bands, owners = Shared.jointPosts(reg, v)
	local sig = {}
	for _, b in bands do
		local pts = {}
		for _, p in b.poly do
			table.insert(pts, ("%.3f,%.3f"):format(p[1], p[2]))
		end
		table.insert(sig, ("%s:%.3f:%.3f:%s"):format(b.mat, b.y0, b.y1, table.concat(pts, ";")))
	end
	local signature = table.concat(sig, "|")
	local keep
	for _, owner in owners do
		for _, c in owner:GetChildren() do
			local cv = c:GetAttribute("V")
			if c:GetAttribute("Joint") and typeof(cv) == "Vector3" and (cv - v).Magnitude < Shared.JOINT_TOL then
				if not keep and #bands > 0 and c:GetAttribute("Sig") == signature then
					keep = c
				else
					c:Destroy()
				end
			end
		end
	end
	if keep or #bands == 0 then
		return
	end
	local joint = Shared.makeJoint(v, bands, signature)
	joint:SetAttribute("PlacedAt", Workspace:GetServerTimeNow())
	joint.Parent = owners[1]
end

local function mahmoudAt(pos)
	return reg:find(pos, Shared.isMahmoud)
end

local function older(a, b)
	local ta, tb = a.model:GetAttribute("PlacedAt") or 0, b.model:GetAttribute("PlacedAt") or 0
	if ta ~= tb then
		return ta < tb
	end
	local pa, pb = a.cf.Position, b.cf.Position
	if math.abs(pa.X - pb.X) > 0.01 then
		return pa.X < pb.X
	end
	return pa.Z < pb.Z
end

local function firstOf(list)
	local best
	for _, o in list do
		if o and (not best or older(o, best)) then
			best = o
		end
	end
	return best
end

local function showElement(el, shown)
	for _, p in el:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Name == "Collider" then
				p.CanCollide, p.CanQuery = shown, shown
			else
				p.Transparency = shown and 0 or 1
			end
		end
	end
end

-- a full-height wall corner post already stands on this corner: the mahmoud's own pillar would z-fight inside it
local function postCovers(v, pillar)
	-- or a full-height wall runs through the pillar
	for _, w in reg:near(pillar, 8) do
		if w.def.cat == "wall" and (w.def.height or 0) >= Shared.H - 0.6 then
			local l = w.cf:PointToObjectSpace(pillar)
			if math.abs(l.Y) < 0.5 and math.abs(l.X) < 6.75 and math.abs(l.Z) < 1.3 then
				return true
			end
		end
	end
	for _, o in reg:near(v, 8) do
		for _, j in o.model:GetChildren() do
			local jv = j:GetAttribute("Joint") and j:GetAttribute("V")
			if typeof(jv) == "Vector3" and math.abs(jv.X - v.X) < 0.7 and math.abs(jv.Z - v.Z) < 0.7 and math.abs(jv.Y - v.Y) < 0.5 then
				local top = -math.huge
				for _, p in j:GetDescendants() do
					if p:IsA("BasePart") then
						local c, s = p.CFrame, p.Size
						top = math.max(top, c.Y + 0.5 * (math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z))
					end
				end
				if top >= v.Y + Shared.H - 0.6 then
					return true
				end
			end
		end
	end
	return false
end

-- (2026-12-05, user video 07_22_03: "when I place raised p on low walls or etc it looks like this") a pillar over a
-- half / low wall ran down through it to the floor: its foot showed on the wall's face, and where two platforms share
-- a pillar the walls' post stuck out of its bottom. It now stands on the wall's top (the walls meet under it as anywhere
-- else - Shared.wallTrims). How high that top is above the platform's foot (0: on the floor):
local function pillarFloor(cf, at)
	local top = cf.Y
	local function over(x)
		for _, p in { x, table.unpack(x:GetDescendants()) } do
			if p:IsA("BasePart") and p.Name ~= "Collider" then
				local c, s = p.CFrame, p.Size
				top = math.max(top, c.Y + 0.5 * (math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z))
			end
		end
	end
	for _, w in reg:near(at, 8) do
		if w.def.cat == "wall" and (w.def.height or Shared.H) < Shared.H - 0.6 then
			local l = w.cf:PointToObjectSpace(at)
			if math.abs(l.Y) < 0.5 and math.abs(l.X) < 6.75 and math.abs(l.Z) < 1.3 then
				for _, c in w.model:GetChildren() do
					-- (its corner posts: only the one under this pillar)
					local jv = c:GetAttribute("Joint") and c:GetAttribute("V")
					if not jv or (typeof(jv) == "Vector3" and math.abs(jv.Y - cf.Y) < 0.5
						and Vector3.new(jv.X - at.X, 0, jv.Z - at.Z).Magnitude < 1) then
						over(c)
					end
				end
			end
		end
	end
	return top - cf.Y
end
-- (the pillar's parts from its template, at `at`; raised by `lift`: the beam / stones start that much higher, the
-- foot plank / stone band go up with them)
local function standPillar(el, template, at, lift)
	if not template then
		return
	end
	local home = template:GetPivot()
	for _, p in el:GetDescendants() do
		local t = p:IsA("BasePart") and template:FindFirstChild(p.Name, true)
		if t then
			local l = home:ToObjectSpace(t.CFrame)
			local bot, top = l.Y - t.Size.Y / 2, l.Y + t.Size.Y / 2
			local size, y = t.Size, l.Y
			if lift > 0.05 then
				if bot < 0.1 and top - bot - lift > 0.5 then
					size, y = Vector3.new(t.Size.X, top - bot - lift, t.Size.Z), l.Y + lift / 2
				else
					y = l.Y + lift
				end
			end
			p.Size = size
			p.CFrame = at * CFrame.new(l.X, y, l.Z) * l.Rotation
		end
	end
end

local function shareMahmoud(e)
	local model, cf = e.model, e.cf
	local half = Shared.G / 2
	local function cell(dx, dz)
		return mahmoudAt(cf:PointToWorldSpace(Vector3.new(dx * Shared.G, 0, dz * Shared.G)))
	end
	local stoneBase = e.def.mat == "stone" and reg:find(cf.Position, function(o)
		return o.def.cat == "foundation" and o.def.mat == "stone"
	end) ~= nil
	for i, c in Shared.MahCorners do
		local el = model:FindFirstChild("P" .. i)
		if el then
			local sx, sz = c[1], c[2]
			local X, Z, D = cell(sx, 0), cell(0, sz), cell(sx, sz)
			-- (2026-12-02 sweep 3) a stone pillar on a stone foundation stands 0.04 further out: its foot's face was 0.018 in
			-- front of the foundation's side stones (on wood it stays - out there its mortar met the beam's face)
			local inset = Shared.MAH_IN + (stoneBase and 0.04 or 0)
			local px = (X or D) and half or inset
			local pz = (Z or D) and half or inset
			el:PivotTo(cf * CFrame.new(sx * px, 0, sz * pz))
			standPillar(el, Pieces[e.id] and Pieces[e.id]:FindFirstChild("P" .. i), cf * CFrame.new(sx * px, 0, sz * pz),
				pillarFloor(cf, cf:PointToWorldSpace(Vector3.new(sx * px, 0, sz * pz))))
			showElement(el, firstOf({ e, X, Z, D }) == e and not postCovers(cf:PointToWorldSpace(Vector3.new(sx * half, 0, sz * half)), cf:PointToWorldSpace(Vector3.new(sx * px, 0, sz * pz))))
		end
	end
	local covered = reg:find(cf.Position + Vector3.new(0, Shared.H, 0), function(o)
		return o.def.cat == "floor" or o.def.cat == "roof"
	end) ~= nil
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "Root" then
			if p.Name == "Collider" then
				p.CanCollide, p.CanQuery = not covered, not covered
			else
				p.Transparency = covered and 1 or 0
			end
		end
	end
	for i, n in Shared.MahEdges do
		local trim = model:FindFirstChild("T" .. i)
		if trim then
			-- (2026-12-02 sweep 3) the trims turn with a rotated platform: the side one stands on is read from where it is
			-- (by index the shared side's trim stayed up and overlapped the next platform's)
			local off = cf:PointToObjectSpace(trim:GetPivot().Position)
			local sx, sz = 0, 0
			if math.abs(off.X) > math.abs(off.Z) then
				sx = math.sign(off.X)
			else
				sz = math.sign(off.Z)
			end
			showElement(trim, not covered and cell(sx, sz) == nil)
		end
	end
end

-- a window follows its wall down under a raised platform (doors keep their hinge; the lintel just overlaps them)
local function fitWindow(e)
	local cf = Shared.pivot(e.def, e.cf, e.rot)
	local drop = Shared.platformDrop(reg, cf.Position)
	if (e.model:GetAttribute("Drop") or 0) ~= drop then
		e.model:SetAttribute("Drop", drop)
		e.model:PivotTo(cf - Vector3.new(0, drop, 0))
	end
end

local function touched(pos)
	local corners = {}
	local function corner(v)
		for _, c in corners do
			if (c - v).Magnitude < Shared.JOINT_TOL then
				return
			end
		end
		table.insert(corners, v)
	end
	for _, e in reg:near(pos, 20) do
		if e.model:GetAttribute("OnRaft") then
			continue
		elseif e.def.cat == "wall" then
			shapeWall(e.model)
			for _, en in Shared.wallEnds(e) do
				corner(en.v)
				corner(en.v + Vector3.new(0, Shared.H, 0))
				-- a half / low wall's top corner too: a roof's gables start there and need their corner post
				-- (2026-12-02: without it the two gables' ends showed side by side and flickered)
				if e.def.height and e.def.height ~= Shared.H then
					corner(en.v + Vector3.new(0, e.def.height, 0))
				end
			end
		elseif e.def.cat == "roof" then
			fillRoof(e.model)
			shapeRoof(e.model)
		elseif e.def.cat == "floor" then
			shapeDeck(e.model)
		elseif e.def.cat == "foundation" then
			shapeFoundation(e.model)
		elseif e.def.cat == "mahmoud" then
			shareMahmoud(e)
		elseif e.def.cat == "stairs" then
			shapeStairs(e.model)
		elseif e.def.cat == "window" then
			fitWindow(e)
		end
	end
	for _, v in corners do
		refreshJoint(v)
	end
	-- pillars look at the posts just rebuilt above
	for _, e in reg:near(pos, 20) do
		if e.def.cat == "mahmoud" and not e.model:GetAttribute("OnRaft") then
			shareMahmoud(e)
		end
	end
end

local deckFor -- (the raft deck maker - further down)
local function spawnPiece(owner, d, socket, rot, legs, deck)
	local model = Pieces[d.id]:Clone()
	local cf = Shared.pivot(d, socket, rot)
	local shift = 0
	local doorDrop
	if d.cat == "wall" then
		cf += Vector3.new(0, Shared.wallLift(socket), 0)
	elseif d.cat == "door" then
		-- a door follows its wall down under a ceiling or raised platform
		doorDrop = Shared.platformDrop(reg, cf.Position)
		cf -= Vector3.new(0, doorDrop, 0)
	elseif d.cat == "roof" then
		local lift
		lift, shift = Shared.roofSkin(cf)
		cf += Vector3.new(0, lift, 0)
	end
	model:PivotTo(cf)
	if shift ~= 0 then
		for _, p in model:GetChildren() do
			if p:IsA("MeshPart") and not string.find(p.Name, "__Eave") then
				p.CFrame += cf.RightVector * shift
			end
		end
	end
	model:SetAttribute("Piece", d.id)
	model:SetAttribute("CF", socket)
	model:SetAttribute("Rot", rot)
	model:SetAttribute("Owner", owner)
	local maxHealth = Costs.MAX_HEALTH[d.mat] or 250
	model:SetAttribute("MaxHealth", maxHealth)
	model:SetAttribute("Health", maxHealth)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	if d.cat == "foundation" then
		local raft, cell = Shared.raftCellAt(socket.Position)
		-- (2026-12-05) a triangle on the edge of a raft's platform: the raft's, held by that platform (RaftTri = its i,j)
		if not raft and d.shape == "tri" then
			local tr, _, ti, tj = Shared.raftTriAt(socket.Position)
			if tr then
				model:SetAttribute("Raft", tr:GetAttribute("RaftId"))
				model:SetAttribute("RaftTri", ti .. "," .. tj)
				legs = nil
			end
		end
		if raft then
			model:SetAttribute("Raft", raft:GetAttribute("RaftId"))
			model:SetAttribute("RaftCell", cell)
			legs = nil
			-- a real platform on a deck cell takes the raft's hidden deck platform's place
			if not deck then
				local old = reg:find(socket.Position, function(e)
					return e.model:GetAttribute("RaftDeck") ~= nil
				end)
				if old then
					reg:remove(old.model)
					old.model:Destroy()
				end
			end
		end
	end
	for _, leg in legs or {} do
		Shared.makeLeg(d, socket, leg).Parent = model
	end
	if d.cat == "door" then
		model:SetAttribute("Drop", doorDrop)
		setupDoor(model, cf)
	end
	-- a raft's own deck platform: there to build on, not seen, not hit, no build-in (the raft's planks are the floor)
	if deck then
		model:SetAttribute("RaftDeck", deck)
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Transparency = 1
				p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
			end
		end
	end
	model:SetAttribute("PlacedAt", deck and 0 or Workspace:GetServerTimeNow())
	model.Parent = buildings
	reg:add(model)
	touched(socket.Position)
	restabilize(socket.Position)
	return model
end

-- (2026-12-04, user: "when i break the platforms these platforms already placed stays still and doesnt get destroyed")
-- platforms built out from a raft hold on only through each other: one no longer joined, cell to cell, to a platform
-- placed on the raft itself falls, and what stood on it after it (no longer supported). On the raft = its 3 x 2 grid: the
-- deck (A / B) and the cells beside it over its nets / outrigger logs (AL AR BL BR) - each holds only with a platform
-- placed on it (user video 07_26_57: broke the two over the nets, the two out past them "supposed to break didnt"; and
-- for the deck's ends, user image: "thats the boat platform it doesnt count need to place somthing there" - the deck's
-- own hidden platform holds nothing). Their RaftCell "i,j" = cells across, along from A.
local RAFT_HOME = { A = { 0, 0 }, B = { 0, 1 }, AL = { -1, 0 }, AR = { 1, 0 }, BL = { -1, 1 }, BR = { 1, 1 } }
-- (2026-12-04) when each piece was first built (an upgrade keeps its piece's: Upgrade below)
local builtAt = setmetatable({}, { __mode = "k" })
local function ageOf(m)
	return builtAt[m] or m:GetAttribute("PlacedAt") or 0
end
local function raftCells()
	local byRaft = {}
	for _, o in reg.entries do
		local id, cell = o.model:GetAttribute("Raft"), o.model:GetAttribute("RaftCell")
		local i, j
		if typeof(cell) == "string" then
			local h = RAFT_HOME[cell]
			if h then
				i, j = h[1], h[2]
			else
				local a, b = string.match(cell, "^(%-?%d+),(%-?%d+)$")
				if a then
					-- (+ 0: a cell just off the line is named "-0" - "-2,-0" - and was never matched to 0, so it "fell"
					-- with any break on the raft: user, same video, "when i break this the one on the other side breaks")
					i, j = tonumber(a) + 0, tonumber(b) + 0
				end
			end
		end
		if id and i and o.def.cat == "foundation" and not o.model:GetAttribute("RaftDeck") then
			byRaft[id] = byRaft[id] or {}
			byRaft[id][i .. "," .. j] = o.model
		end
	end
	return byRaft
end
-- the cells joined to the raft's own (through ones built no later than maxAge, if given)
local function raftReach(cells, maxAge)
	local reached, queue = {}, {}
	for _, h in RAFT_HOME do
		local k = h[1] .. "," .. h[2]
		if cells[k] and (not maxAge or ageOf(cells[k]) <= maxAge) then
			reached[k] = true
			table.insert(queue, h)
		end
	end
	while #queue > 0 do
		local c = table.remove(queue)
		for _, dd in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local i, j = c[1] + dd[1], c[2] + dd[2]
			local k = i .. "," .. j
			if cells[k] and not reached[k] and (not maxAge or ageOf(cells[k]) <= maxAge) then
				reached[k] = true
				table.insert(queue, { i, j })
			end
		end
	end
	return reached
end
-- (2026-12-05) a triangle on a raft: by the platform it hangs off (RaftTri = that one's "i,j")
local function triOf(o)
	local id, k = o.model:GetAttribute("Raft"), o.model:GetAttribute("RaftTri")
	if id and typeof(k) == "string" then
		local a, b = string.match(k, "^(%-?%d+),(%-?%d+)$")
		if a then
			return id, (tonumber(a) + 0) .. "," .. (tonumber(b) + 0)
		end
	end
	return nil
end
local function raftOrphans()
	local out = {}
	local reachBy = {}
	for id, cells in raftCells() do
		local reached = raftReach(cells)
		reachBy[id] = reached
		for k, m in cells do
			if not reached[k] then
				out[m] = true
			end
		end
	end
	for _, o in reg.entries do
		local id, k = triOf(o)
		if id and not (reachBy[id] and reachBy[id][k]) then
			out[o.model] = true
		end
	end
	return out
end
-- (2026-12-04, user video 09_19_45: "these platforms already placed i place a new one next to them then break it and then
-- these 2 platforms also break") the raft platforms held up by ones built before them - what a break may take down when
-- it leaves them joined to nothing. Two built out past the nets (nothing on the nets) stood; the one put in beside them
-- after and broken again isn't what held them: they stay. (Ones out past the nets built on platforms over the nets still
-- go with those, user video 07_26_57.)
local function raftHeld()
	local out = {}
	local byRaft = raftCells()
	for _, cells in byRaft do
		for k, m in cells do
			if raftReach(cells, ageOf(m))[k] then
				out[m] = true
			end
		end
	end
	for _, o in reg.entries do
		local id, k = triOf(o)
		local cells = id and byRaft[id]
		if cells and cells[k] and raftReach(cells, ageOf(o.model))[k] then
			out[o.model] = true
		end
	end
	return out
end

-- (2026-12-05, scan: each broken piece checked the whole map again a moment later, and each piece that fell with it did
-- the same - a big collapse froze the server.) One check per wave for all that broke in it, only over the pieces that
-- were joined to them; what falls in it is the next wave
local collapse = { at = {}, held = {}, queued = false }
local breakPiece
local function collapseWave()
	collapse.queued = false
	local seeds, held = collapse.at, collapse.held
	collapse.at, collapse.held = {}, {}
	local fallen = {}
	local orphan = raftOrphans()
	for _, o in joinedTo(seeds) do
		if reg.entries[o.model] == o and not o.model:GetAttribute("OnRaft") and not o.model:GetAttribute("RaftDeck") and ((orphan[o.model] and held[o.model]) or not Shared.supported(reg, o) or stabilityOf(o) < Shared.COLLAPSE) then
			table.insert(fallen, o.model)
		end
	end
	local by = collapse.by
	collapse.by = nil
	if #fallen > 0 then
		local heldNow = raftHeld() -- (what these may take down with them, before they go - once for the wave)
		-- (2026-12-05, multiplayer scan: each broken piece threw 10-26 loose bits on every screen near - a big collapse put
		-- thousands on everyone's screen at once; the first dozen of a wave show it)
		collapse.by = by
		for i, m in fallen do
			local fe = reg.entries[m]
			if by and by.Parent and fe then
				giveBack(by, Costs.refund(fe.id))
			end
			breakPiece(m, i > 12, heldNow)
		end
	end
end
breakPiece = function(model, noFx, held)
	local e = reg.entries[model]
	if not e then
		return
	end
	local pos = e.cf.Position
	local raftId, raftCell = model:GetAttribute("Raft"), model:GetAttribute("RaftCell")
	held = held or raftHeld() -- (before it goes: what it may take down with it - raftHeld above)
	if not noFx then
		fxNear("demolish", model, e.def.mat)
	end
	reg:remove(model)
	model:Destroy()
	-- (a platform built on the raft's deck broken: the deck is a platform again underneath)
	if raftId and (raftCell == "A" or raftCell == "B") and deckFor then
		for _, raft in game:GetService("CollectionService"):GetTagged("Raft") do
			if raft:GetAttribute("RaftId") == raftId then
				deckFor(raft)
			end
		end
	end
	touched(pos)
	restabilize(pos)
	table.insert(collapse.at, pos)
	for m in held do
		collapse.held[m] = true
	end
	if not collapse.queued then
		collapse.queued = true
		task.delay(COLLAPSE_DELAY, collapseWave)
	end
end

for _, m in buildings:GetChildren() do
	reg:add(m)
	local d = Shared.Pieces[m:GetAttribute("Piece") or ""]
	if d and d.cat == "door" then
		setupDoor(m, Shared.pivot(d, m:GetAttribute("CF"), m:GetAttribute("Rot") or 0) - Vector3.new(0, m:GetAttribute("Drop") or 0, 0))
	end
end
for _, e in reg.entries do
	touched(e.cf.Position)
end
restabilize()
buildings.ChildRemoved:Connect(function(m)
	-- (2026-12-05, scan: a piece taken away by any other script - still in the registry here - left what stood on it
	-- floating and its neighbours' corner posts / stability as if it were there: it goes as a break does, without the fx)
	if m.Parent == buildings then
		return -- (deferred: it's back already - an upgrade that failed put the old one back)
	end
	local e = reg.entries[m]
	reg:remove(m)
	if e then
		local pos = e.cf.Position
		touched(pos)
		restabilize(pos)
		table.insert(collapse.at, pos)
		if not collapse.queued then
			collapse.queued = true
			task.delay(COLLAPSE_DELAY, collapseWave)
		end
	end
end)

-- (2026-12-03) a raft moored again (BoatServer has already moved the pieces' CF / joint V with it): the registry and
-- the doors' hinges follow; nothing is re-shaped (their shapes moved with them)
local raftRebase = game:GetService("ServerStorage"):FindFirstChild("RaftRebase") or Instance.new("BindableEvent")
raftRebase.Name = "RaftRebase"
raftRebase.Parent = game:GetService("ServerStorage")
raftRebase.Event:Connect(function(_, models)
	if typeof(models) ~= "table" then
		return
	end
	for _, m in models do
		if typeof(m) == "Instance" and m.Parent == buildings then
			local e = reg:add(m)
			if e and e.def.cat == "door" and doorHinge[m] then
				doorHinge[m] = (Shared.pivot(e.def, e.cf, e.rot) - Vector3.new(0, m:GetAttribute("Drop") or 0, 0)) * CFrame.new(-2.35, 0, 0)
			end
		end
	end
	restabilize()
end)

-- (2026-12-03, user: the raft "should count as platforms ... like a grid") every raft's deck is two platform cells from
-- the start: a hidden Wooden Platform (RaftDeck = its RaftId) at each cell, made once it's moored - walls, stairs,
-- ceilings and the rest snap to the raft like to any platform; they sail with it (BoatServer)
local CollectionService = game:GetService("CollectionService")
deckFor = function(raft)
	local id = raft:GetAttribute("RaftId")
	local root = raft:FindFirstChild("RootPart")
	-- (2026-12-05, multiplayer scan: a platform on the deck broken while it sails left that cell with nothing to build on
	-- till it moored - now made then too, inside the sail edit: Shared.space = it, in the frame it moored in)
	local sailEditing = raft == Shared.space and typeof(raft:GetAttribute("RaftFrame")) == "CFrame"
	if (raft:GetAttribute("Moored") ~= true and not sailEditing) or typeof(id) ~= "string" or not root then
		return
	end
	local frame = sailEditing and raft:GetAttribute("RaftFrame") or root.CFrame
	local have = {}
	for _, m in buildings:GetChildren() do
		if m:GetAttribute("Raft") == id then
			-- (its hidden deck platform, or a real one built there)
			-- (2026-12-05, user video 16_41_24: "after few builds i cant build stairs ... no grid" - stairs over a deck cell
			-- found no platform there) only one standing on that cell now counts: a hidden one left at some old spot is
			-- taken away and made again on the cell (deckHeal below checks every rafts' deck every few seconds)
			local c, cf = m:GetAttribute("RaftCell"), m:GetAttribute("CF")
			local l = (c == "A" or c == "B") and raft:GetAttribute("RaftCell" .. c)
			if typeof(l) == "CFrame" and typeof(cf) == "CFrame" and (cf.Position - (frame * l).Position).Magnitude > 0.3 then
				if m:GetAttribute("RaftDeck") then
					reg:remove(m)
					m:Destroy()
				end
			else
				have[c or ""] = true
			end
		end
	end
	for _, c in { "A", "B" } do
		local l = raft:GetAttribute("RaftCell" .. c)
		if not have[c] and typeof(l) == "CFrame" then
			spawnPiece(0, Shared.Pieces.WoodFoundation, frame * l, 0, nil, id)
		end
	end
end
local function watchRaft(raft)
	raft:GetAttributeChangedSignal("Moored"):Connect(function()
		deckFor(raft)
	end)
	deckFor(raft)
end
for _, raft in CollectionService:GetTagged("Raft") do
	task.spawn(watchRaft, raft)
end
CollectionService:GetInstanceAddedSignal("Raft"):Connect(watchRaft)
-- (2026-12-05, user video 16_41_24) deckHeal: a moored raft's deck cells always have their platform (hidden or real) -
-- one lost some way (whatever took it) is back within a few seconds, not only the next time it moors
task.spawn(function()
	while buildings.Parent do
		task.wait(3)
		for _, raft in CollectionService:GetTagged("Raft") do
			if raft:GetAttribute("Moored") == true then
				local fine, why = pcall(deckFor, raft)
				if not fine then
					warn("BuildingServer (deck heal): " .. tostring(why))
				end
			end
		end
	end
end)

local buckets = setmetatable({}, { __mode = "k" }) -- (weak: a request still on its way as a player left can't keep them)
local CAPACITY, REFILL = 6, 4

local function consume(player)
	local now = os.clock()
	local b = buckets[player] or { tokens = CAPACITY, at = now }
	b.tokens = math.min(CAPACITY, b.tokens + (now - b.at) * REFILL)
	b.at = now
	buckets[player] = b
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

local function finite(cf)
	for _, v in { cf:GetComponents() } do
		if v ~= v or math.abs(v) > 1e6 then
			return false
		end
	end
	return true
end

local function holding(player, toolName)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not character:FindFirstChild(toolName) then
		return nil
	end
	return root
end

local function deny(player, reason)
	Place:FireClient(player, "Denied", reason)
end

-- (2026-12-04, user: "i cant build on the boat while its moving") building on a raft while it sails: the client works in
-- the frame the raft last moored in (BuildingShared, Shared.space) and says which raft; here the player is mapped into
-- that frame too, the piece checked there, and BoatServer's RaftSailEdit opens the raft (its builds back where they stood
-- moored) for spawnPiece / breakPiece to work as on a moored raft, then closes it (all moved onto the raft where it is now
-- and welded on) - one go, nothing simulates in between
local function sailFrame(raft) -- -> RaftFrame * RootPart:Inverse() for a raft that sails, or nil
	local f, rp = raft:GetAttribute("RaftFrame"), raft:FindFirstChild("RootPart")
	if raft:GetAttribute("Moored") == true or typeof(f) ~= "CFrame" or not rp then
		return nil
	end
	return f * rp.CFrame:Inverse()
end
local function raftById(id)
	for _, raft in CollectionService:GetTagged("Raft") do
		if raft:GetAttribute("RaftId") == id then
			return raft
		end
	end
	return nil
end
local function onSailingRaft(raft, fn, at) -- (at: where the build is, moored frame - only builds near it are opened)
	local edit = game:GetService("ServerStorage"):FindFirstChild("RaftSailEdit")
	local opened, isOpen = false, false
	if edit then
		opened, isOpen = pcall(edit.Invoke, edit, raft, "open", at)
	end
	if not (opened and isOpen) then
		if edit and not opened then
			warn("BuildingServer (sailing raft, open): " .. tostring(isOpen))
			pcall(edit.Invoke, edit, raft, "close") -- (put back what it had opened)
		end
		return false
	end
	Shared.space = raft
	local ok, err = pcall(function()
		fn()
		runStability() -- (worked out while it's open - its platforms' stability by the raft's own grid, as it sails)
	end)
	Shared.space = nil
	-- (2026-12-05, scan) close even if something went wrong in between - never left open (its pieces anchored where it
	-- moored, the raft sailing off without them)
	local closed, cerr = pcall(edit.Invoke, edit, raft, "close")
	if not closed then
		warn("BuildingServer (sailing raft, close): " .. tostring(cerr))
	end
	if not ok then
		warn("BuildingServer (sailing raft): " .. tostring(err))
	end
	return ok
end

local function hammerTarget(player, model)
	if typeof(model) ~= "Instance" or model.Parent ~= buildings or player:GetAttribute("Sleeping") or not consume(player) then
		return nil
	end
	local e = reg.entries[model]
	local root = e and holding(player, Shared.HAMMER)
	if not root then
		return nil
	end
	-- (on a raft that sails: worked out in the frame it moored in - 2026-12-04)
	local origin, raft = root.Position, nil
	local sailing = model:GetAttribute("OnRaft")
	if sailing then
		raft = raftById(sailing)
		local toMoored = raft and sailFrame(raft)
		if not toMoored then
			deny(player, "Stop the raft first")
			return nil
		end
		origin = toMoored * root.Position
	end
	if model:GetAttribute("RaftDeck") then
		return nil -- (the raft's own deck)
	end
	if (Shared.center(e.def, Shared.pivot(e.def, e.cf, e.rot)) - origin).Magnitude > Shared.REACH + 8 then
		deny(player, "Too far away")
		return nil
	end
	return e, raft
end

Place.OnServerEvent:Connect(function(player, id, socket, rot, free, raft)
	if typeof(id) ~= "string" or typeof(socket) ~= "CFrame" or typeof(rot) ~= "number" or typeof(free) ~= "boolean" or player:GetAttribute("Sleeping") then
		return
	end
	-- (on a raft that sails: socket in the frame it moored in - 2026-12-04)
	local toMoored
	if raft ~= nil then
		if typeof(raft) ~= "Instance" or not CollectionService:HasTag(raft, "Raft") or free then
			return
		end
		toMoored = sailFrame(raft)
		if not toMoored then
			deny(player, "The raft stopped, try again")
			return
		end
	end
	local d = Shared.Pieces[id]
	if not d or (d.mat ~= "wood" and d.mat ~= "stone" and d.mat ~= "metal") or not finite(socket) or not consume(player) then -- (stone / metal: by upgrading only)
		return
	end
	rot = math.floor(rot)
	if rot ~= rot or rot < 0 or rot >= Shared.rotSteps(d) then -- (rot ~= rot: NaN - 2026-12-05 scan)
		return
	end
	local root = holding(player, Shared.HAMMER)
	if not root then
		return
	end
	local origin = toMoored and toMoored * root.Position or root.Position
	if toMoored then
		Shared.space = raft
		local on = Shared.raftAt(origin)
		Shared.space = nil
		if on ~= raft then
			deny(player, "Get on the raft to build on it")
			return
		end
	end

	local final
	if free then
		if d.cat ~= "foundation" then
			return
		end
		local look = socket.LookVector
		local fit = Shared.fitFree(d, socket.Position, math.atan2(-look.X, -look.Z))
		if not fit or (fit.Position - socket.Position).Magnitude > 0.3 then
			deny(player, "The ground changed, try again")
			return
		end
		final, rot = fit, 0
	else
		Shared.space = toMoored and raft or nil
		final = Shared.matchSocket(d, reg, socket)
		Shared.space = nil
		if not final then
			deny(player, "That spot isn't free any more")
			return
		end
	end

	Shared.space = toMoored and raft or nil
	local fine, ok, reason, legs = pcall(Shared.check, d, final, rot, reg, {
		origin = origin,
		reach = Shared.REACH + 8,
		stability = stabilityOf,
		space = toMoored and raft or nil,
		real = toMoored and toMoored:Inverse() or nil,
	})
	Shared.space = nil
	if not fine then
		warn("BuildingServer check: " .. tostring(ok))
		return
	end
	if not ok then
		deny(player, reason)
		return
	end
	local material, amount = Costs.place(id)
	if not pay(player, material, amount) then
		deny(player, material and ("Not enough " .. material) or "Can't build that yet")
		return
	end
	local model
	if toMoored then
		onSailingRaft(raft, function()
			model = spawnPiece(player.UserId, d, final, rot, legs)
		end, final.Position)
		if not model then
			giveBack(player, material, amount)
			return
		end
	else
		model = spawnPiece(player.UserId, d, final, rot, legs)
	end
	Place:FireClient(player, "Placed", id)
	fxNear("place", model, d.mat)
end)

-- (2026-12-02, user: upgrading left a gap - the wood went at once while StarterPlayerScripts.BuildEffect builds the
-- stone in (its parts hidden until they fly in): the wood stays a moment out of the building (Workspace.BuildingsFading -
-- no collisions, nothing aims at it) and BuildEffect fades it out on every screen as the stone comes in)
local fading = Workspace:FindFirstChild("BuildingsFading") or Instance.new("Folder")
fading.Name = "BuildingsFading"
fading.Parent = Workspace
local FADE_KEEP = 1.2
-- (2026-12-05, scan: an upgrade that failed and couldn't put the old one back left a hole - the old piece comes back
-- instead: fadeOut gives a function that puts it back as it was, and it's only destroyed if it's still fading)
local function fadeOut(model)
	local was = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			was[p] = { p.CanCollide, p.CanQuery, p.CanTouch }
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	model.Parent = fading
	task.delay(FADE_KEEP, function()
		if model.Parent == fading then
			model:Destroy()
		end
	end)
	return function()
		for p, w in was do
			p.CanCollide, p.CanQuery, p.CanTouch = w[1], w[2], w[3]
		end
		model.Parent = buildings
		reg:add(model)
		local re = reg.entries[model]
		if re then
			touched(re.cf.Position)
		end
		restabilize()
	end
end

Upgrade.OnServerEvent:Connect(function(player, model)
	local e, raft = hammerTarget(player, model)
	local to = e and Costs.upgradeTo(e.id)
	if not to then
		return
	end
	local upMat, upAmt = Costs.place(to)
	if not pay(player, upMat, upAmt) then
		deny(player, upMat and ("Not enough " .. upMat) or "Can't upgrade that yet")
		return
	end
	local d2 = Shared.Pieces[to]
	local socket, rot = e.cf, e.rot
	local legs
	if d2.cat == "foundation" and raft then
		legs = {} -- (on a raft that sails: no legs down to the ground)
	elseif d2.cat == "foundation" then
		legs = Shared.legs(d2, socket)
		if not legs then
			legs = {}
			for _, p in model:GetChildren() do
				if p.Name == "Leg" then
					local l = socket:PointToObjectSpace(p.Position)
					table.insert(legs, { x = l.X, z = l.Z, top = l.Y + p.Size.Y / 2, bottom = l.Y - p.Size.Y / 2 })
				end
			end
		end
	end
	local owner = model:GetAttribute("Owner") or player.UserId
	local age = ageOf(model) -- (the stone one counts as built when the wood was - raftHeld)
	reg:remove(model)
	local restore = fadeOut(model)
	local stone
	if raft then
		onSailingRaft(raft, function()
			stone = spawnPiece(owner, d2, socket, rot, legs)
		end, socket.Position)
		if not stone then
			-- (2026-12-05, scan: the old piece was already gone - it's put back)
			local back
			onSailingRaft(raft, function()
				back = spawnPiece(owner, e.def, socket, rot, legs)
			end, socket.Position)
			if back then
				builtAt[back] = age
			else
				restore()
			end
			giveBack(player, upMat, upAmt)
			deny(player, "Couldn't upgrade it, try again")
			return
		end
	else
		stone = spawnPiece(owner, d2, socket, rot, legs)
		if not stone then
			restore()
			giveBack(player, upMat, upAmt)
			deny(player, "Couldn't upgrade it, try again")
			return
		end
	end
	builtAt[stone] = age
	if collapse.held[model] then
		collapse.held[stone] = true -- (upgraded just before a collapse wave: it still goes with what held it up)
	end
	Place:FireClient(player, "Upgraded", to)
	fxNear("upgrade", stone, d2.mat)
end)

Demolish.OnServerEvent:Connect(function(player, model)
	local e, raft = hammerTarget(player, model)
	if not e then
		return
	end
	local backMat, backAmt = Costs.refund(e.id)
	giveBack(player, backMat, backAmt)
	collapse.by = player
	if raft then
		fxNear("demolish", model, e.def.mat) -- (where it is now, before the raft is opened)
		local toMoored = sailFrame(raft)
		local toReal = toMoored and toMoored:Inverse()
		local raftId = raft:GetAttribute("RaftId")
		onSailingRaft(raft, function()
			local held = raftHeld() -- (what it may take down with it - as on a moored raft, raftHeld)
			breakPiece(model, true, held)
			-- (2026-12-05, scan: the pieces of this raft found once - each round went through every piece on the map)
			local mine = {}
			for _, o in reg.entries do
				if o.model:GetAttribute("Raft") == raftId or Shared.raftAt(o.cf.Position) == raft then
					table.insert(mine, o)
				end
			end
			-- (2026-12-04) and what falls with it, now while the raft is open (sailing on, its pieces aren't checked): its
			-- platforms no longer joined to it, then whatever is left standing on nothing
			for _ = 1, 30 do
				local orphan = raftOrphans()
				local fallen = {}
				for _, o in mine do
					local m = o.model
					if reg.entries[m] == o and not m:GetAttribute("OnRaft") and not m:GetAttribute("RaftDeck")
						and ((orphan[m] and held[m]) or not Shared.supported(reg, o) or stabilityOf(o) < Shared.COLLAPSE) then
						table.insert(fallen, m)
					end
				end
				if #fallen == 0 then
					break
				end
				for _, m in fallen do
					local fe = reg.entries[m]
					if fe then
						fxNear("demolish", m, fe.def.mat, toReal)
						giveBack(player, Costs.refund(fe.id))
						breakPiece(m, true, held)
					end
				end
			end
		end, e.def.cat ~= "foundation" and e.cf.Position or nil) -- (2026-12-05, scan: a wall / roof / door broken opens only
		-- the builds near it - 53 ms on a ~50-piece raft with all opened; a platform still opens all: far ones can fall with it)
		return
	end
	breakPiece(model)
end)

Repair.OnServerEvent:Connect(function(player, model)
	local e = hammerTarget(player, model)
	if not e then
		return
	end
	local maxHealth = model:GetAttribute("MaxHealth") or Costs.MAX_HEALTH[e.def.mat] or 250
	local health = model:GetAttribute("Health") or maxHealth
	local material, amount = Costs.repair(e.id, health, maxHealth)
	if not material then
		deny(player, "Can't be repaired yet")
		return
	end
	if amount <= 0 then
		return
	end
	if not pay(player, material, amount) then
		deny(player, "Not enough " .. material)
		return
	end
	model:SetAttribute("MaxHealth", maxHealth)
	model:SetAttribute("Health", maxHealth)
	fxNear("place", model, e.def.mat)
end)

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)
