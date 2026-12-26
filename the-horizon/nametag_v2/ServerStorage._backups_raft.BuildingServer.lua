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
local stab = {}

local function stabilityOf(e)
	return stab[e.model] or 0
end

local function restabilize()
	stab = Shared.computeStability(reg)
	for model, v in stab do
		local r = math.floor(v * 1000 + 0.5) / 1000
		if model:GetAttribute("Stability") ~= r then
			model:SetAttribute("Stability", r)
		end
	end
end

local function setupDoor(model, cf)
	local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not prompt then
		return
	end
	local hinge = cf * CFrame.new(-2.35, 0, 0)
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
		local turned = hinge * CFrame.Angles(0, math.rad(a), 0)
		for p, off in offsets do
			p.CFrame = turned * off
		end
	end)
	local open = false
	prompt.Triggered:Connect(function()
		open = not open
		prompt.ActionText = open and "Close" or "Open"
		TweenService:Create(angle, DOOR_TWEEN, { Value = open and DOOR_OPEN or 0 }):Play()
	end)
end

local function fxNear(kind, model, mat)
	local cf, size = model:GetBoundingBox()
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - cf.Position).Magnitude < FX_RANGE then
			Fx:FireClient(plr, kind, cf, size, mat)
		end
	end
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

local function shapeDeck(model)
	local e = reg.entries[model]
	if not e or e.def.cat ~= "floor" then
		return
	end
	local d = e.def
	local ext, roles = Shared.SLAB_EXT[d.mat], Shared.SLAB_ROLES[d.mat]
	local disp, sig = {}, {}
	-- (2026-12-03) an open edge over a full wall ends inside that wall (Shared.wallUnderEdge) - it showed outside
	local edges, walled = Shared.edges(d, e.cf), {}
	for i, open in Shared.facadeEdges(reg, e) do
		walled[i] = open and Shared.wallUnderEdge(reg, e, edges[i]) ~= nil
		disp[i] = walled[i] and Shared.WALL_DECK_SLAB[d.mat] or open and ext or 0
		sig[i] = walled[i] and "2" or open and "1" or "0"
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
		fdisp[i] = walled[i] and Shared.WALL_DECK_FRAME[d.mat] or v == 0 and -Shared.FRAME_EXT or Shared.FRAME_OPEN[d.mat] 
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
					limit[side] = math.min(limit[side] or math.huge, d < Shared.G / 2 and d + STAIR_INTO or d - STAIR_INTO)
				elseif math.abs(o.X) < 3 and math.abs(o.Z) > 3 and math.abs(o.Z) < 7.5 then
					local side = o.Z > 0 and "pz" or "nz"
					local d = math.abs(o.Z)
					limit[side] = math.min(limit[side] or math.huge, d < Shared.G / 2 and d + STAIR_INTO or d - STAIR_INTO)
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
local ROOF_TRIM_ROLES = { Beam = true, Plank = true, PlankB = true, Mortar = true, Stone = true, StoneB = true }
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

local function shapeFoundation(model)
	local e = reg.entries[model]
	if not e or e.def.cat ~= "foundation" or e.def.mat ~= "wood" then
		return
	end
	local d = e.def
	-- its beam (0.02 out) meets the next foundation's at the edge instead of overlapping it
	local disp, bdisp, sig = {}, {}, {}
	for i, open in Shared.facadeEdges(reg, e) do
		disp[i] = open and -Shared.FOUND_PLANK_IN or 0
		bdisp[i] = open and 0 or -Shared.FRAME_EXT
		sig[i] = open and "1" or "0"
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
		local t = (role == "Plank" or role == "PlankB" or role == "Beam") and template:FindFirstChild(p.Name)
		local sx, sz, tx, tz = px, pz, ptx, ptz
		if role == "Beam" then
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
		if e.def.cat == "wall" then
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
		if e.def.cat == "mahmoud" then
			shareMahmoud(e)
		end
	end
end

local function spawnPiece(owner, d, socket, rot, legs)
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
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for _, leg in legs or {} do
		Shared.makeLeg(d, socket, leg).Parent = model
	end
	if d.cat == "door" then
		model:SetAttribute("Drop", doorDrop)
		setupDoor(model, cf)
	end
	model:SetAttribute("PlacedAt", Workspace:GetServerTimeNow())
	model.Parent = buildings
	reg:add(model)
	touched(socket.Position)
	restabilize()
	return model
end

local function breakPiece(model)
	local e = reg.entries[model]
	if not e then
		return
	end
	local pos = e.cf.Position
	fxNear("demolish", model, e.def.mat)
	reg:remove(model)
	model:Destroy()
	touched(pos)
	restabilize()
	task.delay(COLLAPSE_DELAY, function()
		local fallen = {}
		for _, o in reg.entries do
			if not Shared.supported(reg, o) or stabilityOf(o) < Shared.COLLAPSE then
				table.insert(fallen, o.model)
			end
		end
		for _, m in fallen do
			breakPiece(m)
		end
	end)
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
	reg:remove(m)
end)

local buckets = {}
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

local function hammerTarget(player, model)
	if typeof(model) ~= "Instance" or model.Parent ~= buildings or not consume(player) then
		return nil
	end
	local e = reg.entries[model]
	local root = e and holding(player, Shared.HAMMER)
	if not root then
		return nil
	end
	if (Shared.center(e.def, Shared.pivot(e.def, e.cf, e.rot)) - root.Position).Magnitude > Shared.REACH + 8 then
		deny(player, "Too far away")
		return nil
	end
	return e
end

Place.OnServerEvent:Connect(function(player, id, socket, rot, free)
	if typeof(id) ~= "string" or typeof(socket) ~= "CFrame" or typeof(rot) ~= "number" or typeof(free) ~= "boolean" then
		return
	end
	local d = Shared.Pieces[id]
	if not d or d.mat == "stone" or not finite(socket) or not consume(player) then
		return
	end
	rot = math.floor(rot)
	if rot < 0 or rot >= Shared.rotSteps(d) then
		return
	end
	local root = holding(player, Shared.PLAN)
	if not root then
		return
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
		final = Shared.matchSocket(d, reg, socket)
		if not final then
			deny(player, "That spot isn't free any more")
			return
		end
	end

	local ok, reason, legs = Shared.check(d, final, rot, reg, { origin = root.Position, reach = Shared.REACH + 8, stability = stabilityOf })
	if not ok then
		deny(player, reason)
		return
	end
	local model = spawnPiece(player.UserId, d, final, rot, legs)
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
local function fadeOut(model)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	model.Parent = fading
	task.delay(FADE_KEEP, function()
		model:Destroy()
	end)
end

Upgrade.OnServerEvent:Connect(function(player, model)
	local e = hammerTarget(player, model)
	local to = e and Shared.Upgrades[e.id]
	if not to then
		return
	end
	local d2 = Shared.Pieces[to]
	local socket, rot = e.cf, e.rot
	local legs
	if d2.cat == "foundation" then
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
	reg:remove(model)
	fadeOut(model)
	local stone = spawnPiece(owner, d2, socket, rot, legs)
	Place:FireClient(player, "Upgraded", to)
	fxNear("upgrade", stone, "stone")
end)

Demolish.OnServerEvent:Connect(function(player, model)
	local e = hammerTarget(player, model)
	if not e then
		return
	end
	local owner = model:GetAttribute("Owner")
	if owner and owner ~= player.UserId then
		deny(player, "That isn't yours to break")
		return
	end
	local now = os.clock()
	local hits = 0
	if now - (model:GetAttribute("HitAt") or 0) < HIT_RESET then
		hits = model:GetAttribute("Hits") or 0
	end
	hits += 1
	model:SetAttribute("Hits", hits)
	model:SetAttribute("HitAt", now)
	if hits < e.def.hits then
		fxNear("hit", model, e.def.mat)
		return
	end
	breakPiece(model)
end)

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)
