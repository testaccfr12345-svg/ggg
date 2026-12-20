local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Shared = {}

local G, H = 12, 10
local HALF, LOW = H / 2, 3.2
local INSET = 0.6
local SQ3 = math.sqrt(3)
local TRI_A = G / (2 * SQ3)
local TRI_R = G / SQ3
local PHI = math.atan2(6, 12)
local SLOPE = math.sqrt(12 * 12 + 6 * 6)
local TOL = 0.08

Shared.G, Shared.H, Shared.INSET = G, H, INSET
Shared.REACH = 30
Shared.RAFT_STOREYS = 3 -- (2026-12-05) how many walls high a raft's building can go
Shared.MAX_LEG = 12
Shared.PLAN = "Building Plan"
Shared.HAMMER = "Hammer"

Shared.Art = {
	-- (2026-12-05, user: "locate the builds metals door andetc so we take them") the metal tier, from the other place
	-- (107878957297798): its icon sheet - the same wood / stone icons, 7 a row at 145 px, and the metal ones after them
	Icons = "rbxassetid://93423872853882",
	Slice = "rbxassetid://76917876638561",
	Band = "rbxassetid://86766575087618",
	Shadow = "rbxassetid://84867951981965",
	Plan = "rbxassetid://131151985925398",
	Hammer = "rbxassetid://117201991573110",
}
Shared.Sounds = {
	Place = "rbxassetid://9120871244",
	UpgradeHit = "rbxassetid://9125573400",
	UpgradeStone = "rbxassetid://86630674023299",
	BreakWood = "rbxassetid://113707111457378",
	BreakStone = "rbxassetid://129048219471429",
	UpgradeMetal = "rbxassetid://110229298271883",
	HitMetal = "rbxassetid://9116519635",
	BreakMetal = "rbxassetid://73107448276777",
	PlaceWood = "rbxassetid://130151189806765",
	DoorOpenWood = "rbxassetid://133925035614964",
	DoorCloseWood = "rbxassetid://129305262566082",
	PlaceStone = "rbxassetid://121698745964988",
	PlaceMetal = "rbxassetid://79663854645968",
	DoorOpenMetal = "rbxassetid://100785094755542",
	DoorCloseMetal = "rbxassetid://90201924565618",
}

local WHITE = Color3.new(1, 1, 1)
Shared.Roles = {
	Plank = { material = Enum.Material.Wood, variant = "BuildPlank", color = WHITE, chip = Color3.fromRGB(150, 112, 78) },
	PlankB = { material = Enum.Material.Wood, variant = "BuildPlankB", color = WHITE, chip = Color3.fromRGB(128, 94, 64) },
	Beam = { material = Enum.Material.Wood, variant = "BuildBeam", color = WHITE, chip = Color3.fromRGB(84, 62, 44) },
	Iron = { material = Enum.Material.Metal, color = Color3.fromRGB(64, 64, 66) },
	Stone = { material = Enum.Material.Slate, variant = "BuildStone", color = WHITE, chip = Color3.fromRGB(146, 142, 134) },
	StoneB = { material = Enum.Material.Slate, variant = "BuildStoneB", color = WHITE, chip = Color3.fromRGB(124, 121, 115) },
	Mortar = { material = Enum.Material.Concrete, variant = "BuildMortar", color = WHITE, chip = Color3.fromRGB(104, 100, 94) },
	Eave = { material = Enum.Material.Wood, variant = "BuildBeam", color = WHITE, chip = Color3.fromRGB(84, 62, 44) },
	EaveStone = { material = Enum.Material.Concrete, variant = "BuildMortar", color = WHITE, chip = Color3.fromRGB(104, 100, 94) },
	Sheet = { material = Enum.Material.CorrodedMetal, variant = "BuildRust", color = WHITE, chip = Color3.fromRGB(132, 74, 44) },
	SheetB = { material = Enum.Material.CorrodedMetal, variant = "BuildSheetB", color = WHITE, chip = Color3.fromRGB(118, 116, 112) },
	Steel = { material = Enum.Material.Metal, variant = "BuildPlate", color = Color3.fromRGB(140, 140, 142), chip = Color3.fromRGB(62, 63, 66) },
	Plate = { material = Enum.Material.Metal, variant = "BuildPlate", color = WHITE, chip = Color3.fromRGB(104, 105, 108) },
	PlateB = { material = Enum.Material.Metal, variant = "BuildPlate", color = Color3.fromRGB(200, 200, 202), chip = Color3.fromRGB(86, 87, 90) },
	EaveMetal = { material = Enum.Material.Metal, variant = "BuildPlate", color = Color3.fromRGB(140, 140, 142), chip = Color3.fromRGB(62, 63, 66) },
}

local function piece(t)
	return t
end

Shared.Pieces = {
	WoodFoundation = piece({ cat = "foundation", shape = "square", mat = "wood", D = 1.8, name = "Wooden Platform", icon = 0 }),
	WoodTriFoundation = piece({ cat = "foundation", shape = "tri", mat = "wood", D = 1.8, name = "Wooden Triangle Platform", icon = 1 }),
	WoodWall = piece({ cat = "wall", mat = "wood", name = "Wooden Wall", icon = 2 }),
	WoodHalfWall = piece({ cat = "wall", height = HALF, mat = "wood", name = "Wooden Half Wall", icon = 3 }),
	WoodLowWall = piece({ cat = "wall", height = LOW, mat = "wood", name = "Wooden Low Wall", icon = 23 }),
	WoodWindowWall = piece({ cat = "wall", opening = "window", mat = "wood", name = "Wooden Window Wall", icon = 4 }),
	WoodDoorWall = piece({ cat = "wall", opening = "door", mat = "wood", name = "Wooden Door Wall", icon = 5 }),
	WoodFloor = piece({ cat = "floor", shape = "square", mat = "wood", D = 0.9, name = "Wooden Ceiling", icon = 6 }),
	WoodTriFloor = piece({ cat = "floor", shape = "tri", mat = "wood", D = 0.9, name = "Wooden Triangle Ceiling", icon = 7 }),
	WoodStairs = piece({ cat = "stairs", mat = "wood", name = "Wooden Stairs", icon = 8 }),
	WoodRoof = piece({ cat = "roof", shape = "square", mat = "wood", name = "Wooden Roof", icon = 9 }),
	StoneFoundation = piece({ cat = "foundation", shape = "square", mat = "stone", D = 1.8, name = "Stone Platform", icon = 10 }),
	StoneTriFoundation = piece({ cat = "foundation", shape = "tri", mat = "stone", D = 1.8, name = "Stone Triangle Platform", icon = 11 }),
	StoneWall = piece({ cat = "wall", mat = "stone", name = "Stone Wall", icon = 12 }),
	StoneHalfWall = piece({ cat = "wall", height = HALF, mat = "stone", name = "Stone Half Wall", icon = 13 }),
	StoneLowWall = piece({ cat = "wall", height = LOW, mat = "stone", name = "Stone Low Wall", icon = 24 }),
	StoneWindowWall = piece({ cat = "wall", opening = "window", mat = "stone", name = "Stone Window Wall", icon = 14 }),
	StoneDoorWall = piece({ cat = "wall", opening = "door", mat = "stone", name = "Stone Door Wall", icon = 15 }),
	StoneFloor = piece({ cat = "floor", shape = "square", mat = "stone", D = 0.9, name = "Stone Ceiling", icon = 16 }),
	StoneTriFloor = piece({ cat = "floor", shape = "tri", mat = "stone", D = 0.9, name = "Stone Triangle Ceiling", icon = 17 }),
	StoneStairs = piece({ cat = "stairs", mat = "stone", name = "Stone Stairs", icon = 18 }),
	StoneRoof = piece({ cat = "roof", shape = "square", mat = "stone", name = "Stone Roof", icon = 19 }),
	WoodDoor = piece({ cat = "door", mat = "wood", name = "Wooden Door", icon = 20 }),
	WoodWindow = piece({ cat = "window", mat = "wood", name = "Wooden Window", icon = 21 }),
	WoodMahmoud = piece({ cat = "mahmoud", mat = "wood", name = "Wooden Raised Platform", icon = 25 }),
	StoneMahmoud = piece({ cat = "mahmoud", mat = "stone", name = "Stone Raised Platform", icon = 26 }),
	MetalFoundation = piece({ cat = "foundation", shape = "square", mat = "metal", D = 1.8, name = "Metal Platform", icon = 27 }),
	MetalTriFoundation = piece({ cat = "foundation", shape = "tri", mat = "metal", D = 1.8, name = "Metal Triangle Platform", icon = 28 }),
	MetalWall = piece({ cat = "wall", mat = "metal", name = "Metal Wall", icon = 29 }),
	MetalHalfWall = piece({ cat = "wall", height = HALF, mat = "metal", name = "Metal Half Wall", icon = 30 }),
	MetalLowWall = piece({ cat = "wall", height = LOW, mat = "metal", name = "Metal Low Wall", icon = 37 }),
	MetalWindowWall = piece({ cat = "wall", opening = "window", mat = "metal", name = "Metal Window Wall", icon = 31 }),
	MetalDoorWall = piece({ cat = "wall", opening = "door", mat = "metal", name = "Metal Door Wall", icon = 32 }),
	MetalFloor = piece({ cat = "floor", shape = "square", mat = "metal", D = 0.9, name = "Metal Ceiling", icon = 33 }),
	MetalTriFloor = piece({ cat = "floor", shape = "tri", mat = "metal", D = 0.9, name = "Metal Triangle Ceiling", icon = 34 }),
	MetalStairs = piece({ cat = "stairs", mat = "metal", name = "Metal Stairs", icon = 35 }),
	MetalRoof = piece({ cat = "roof", shape = "square", mat = "metal", name = "Metal Roof", icon = 36 }),
	MetalMahmoud = piece({ cat = "mahmoud", mat = "metal", name = "Metal Raised Platform", icon = 38 }),
	MetalDoor = piece({ cat = "door", mat = "metal", name = "Sheet Metal Door", icon = 39 }),
	MetalWindow = piece({ cat = "window", mat = "metal", name = "Metal Window Bars", icon = 40 }),
}
Shared.HammerIcon = 22

Shared.Fills = {
	WoodGableSide = { kind = "Side", mat = "wood" },
	StoneGableSide = { kind = "Side", mat = "stone" },
	WoodGableBack = { kind = "Back", mat = "wood" },
	StoneGableBack = { kind = "Back", mat = "stone" },
	WoodGableTall = { kind = "Tall", mat = "wood" },
	StoneGableTall = { kind = "Tall", mat = "stone" },
	MetalGableSide = { kind = "Side", mat = "metal" },
	MetalGableBack = { kind = "Back", mat = "metal" },
	MetalGableTall = { kind = "Tall", mat = "metal" },
}

-- tiers: wood -> stone -> metal (a piece with no stone twin - the door, the window - goes from wood to metal)
Shared.Tier = { wood = 1, stone = 2, metal = 3 }
Shared.TierName = { "wood", "stone", "metal" }
Shared.MatPrefix = { wood = "Wood", stone = "Stone", metal = "Metal" }
local HITS = { wood = 2, stone = 3, metal = 4 }
local LEG_ROLE = { wood = "Beam", stone = "StoneB", metal = "Steel" }
Shared.Upgrades = {}
for id, d in Shared.Pieces do
	d.id = id
	if d.cat == "wall" then
		d.height = d.height or H
	end
	d.hits = HITS[d.mat]
	d.group = (d.cat == "door" or d.cat == "window") and "Furniture" or Shared.MatPrefix[d.mat]
	if d.cat == "foundation" then
		d.legW = d.mat == "stone" and 1.6 or 1.2
		d.legRole = LEG_ROLE[d.mat]
	end
	local prefix, rest = string.match(id, "^(%u%l+)(.+)$")
	local tier = Shared.Tier[string.lower(prefix or "")]
	for k = (tier or #Shared.TierName) + 1, #Shared.TierName do
		local twin = Shared.MatPrefix[Shared.TierName[k]] .. rest
		if Shared.Pieces[twin] then
			Shared.Upgrades[id] = twin
			break
		end
	end
end

Shared.Wheel = {
	"WoodDoor",
	"WoodFoundation", "WoodTriFoundation", "WoodWall", "WoodHalfWall", "WoodLowWall", "WoodWindowWall",
	"WoodDoorWall", "WoodFloor", "WoodTriFloor", "WoodStairs", "WoodRoof", "WoodMahmoud",
	"WoodWindow",
}
Shared.GroupColors = {
	Wood = Color3.fromRGB(222, 158, 82),
	Stone = Color3.fromRGB(150, 172, 196),
	Metal = Color3.fromRGB(206, 118, 86),
	Furniture = Color3.fromRGB(138, 190, 112),
}

function Shared.iconRect(index)
	return Vector2.new((index % 7) * 145, math.floor(index / 7) * 145), Vector2.new(145, 145)
end

function Shared.rotSteps(d)
	local cat = d.cat
	if cat == "wall" or cat == "door" or cat == "window" then
		return 2
	elseif cat == "stairs" or cat == "roof" or cat == "foundation" then
		return 4
	end
	return 1
end

function Shared.pivot(d, socket, rot)
	local cat = d.cat
	if cat == "foundation" or cat == "floor" or rot == 0 then
		return socket
	end
	local step = Shared.rotSteps(d) == 2 and math.pi or math.pi / 2
	return socket * CFrame.Angles(0, rot * step, 0)
end

local function block(cf, size)
	return { kind = "Block", cf = cf, size = size }
end

local function wedge(cf, size)
	return { kind = "Wedge", cf = cf, size = size }
end

local function triPrism(y0, y1, inset)
	local a = TRI_A - inset
	local half = a * SQ3
	local h = 3 * a
	local size = Vector3.new(y1 - y0, half, h)
	local yc, zc = (y0 + y1) / 2, a / 2
	return {
		wedge(CFrame.new(half / 2, yc, zc) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, math.pi / 2), size),
		wedge(CFrame.new(-half / 2, yc, zc) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, -math.pi / 2), size),
	}
end

local ROOF_CF = CFrame.new(0, 3.3, 0) * CFrame.Angles(-PHI, 0, 0)

local function wallHeight(d)
	return d.height or H
end

function Shared.colliders(d)
	local cat = d.cat
	if cat == "foundation" or cat == "floor" then
		if d.shape == "tri" then
			return triPrism(-d.D, 0, 0)
		end
		return { block(CFrame.new(0, -d.D / 2, 0), Vector3.new(G, d.D, G)) }
	elseif cat == "wall" then
		if d.opening == "window" then
			return {
				block(CFrame.new(-4.15, H / 2, 0), Vector3.new(3.7, H, 1)),
				block(CFrame.new(4.15, H / 2, 0), Vector3.new(3.7, H, 1)),
				block(CFrame.new(0, 1.8, 0), Vector3.new(4.6, 3.6, 1)),
				block(CFrame.new(0, 8.8, 0), Vector3.new(4.6, 2.4, 1)),
			}
		elseif d.opening == "door" then
			return {
				block(CFrame.new(-4.2, H / 2, 0), Vector3.new(3.6, H, 1)),
				block(CFrame.new(4.2, H / 2, 0), Vector3.new(3.6, H, 1)),
				block(CFrame.new(0, 8.8, 0), Vector3.new(4.8, 2.4, 1)),
			}
		end
		local h = wallHeight(d)
		return { block(CFrame.new(0, h / 2, 0), Vector3.new(G, h, 1)) }
	elseif cat == "stairs" then
		return {
			wedge(CFrame.new(-2.95, 2.5, -2.1), Vector3.new(5.9, 5, 7)),
			block(CFrame.new(0, 2.5, 3.65), Vector3.new(11.8, 5, 4.5)),
			block(CFrame.new(2.95, 2.5, -2.25), Vector3.new(5.9, 5, 7.3)),
			wedge(CFrame.new(2.95, 7.5, -2.25) * CFrame.Angles(0, math.pi, 0), Vector3.new(5.9, 5, 7.3)),
		}
	elseif cat == "mahmoud" then
		return { block(CFrame.new(0, H - 0.39, 0), Vector3.new(G, 0.9, G)) }
	elseif cat == "roof" then
		return { block(ROOF_CF, Vector3.new(G, 0.6, SLOPE)) }
	elseif cat == "door" then
		return { block(CFrame.new(0, 3.8, 0), Vector3.new(4.7, 7.5, 0.4)) }
	elseif cat == "window" then
		return { block(CFrame.new(0, 5.6, 0), Vector3.new(4.6, 4, 0.4)) }
	end
	return {}
end

function Shared.hitboxes(d)
	local cat = d.cat
	if cat == "foundation" or cat == "floor" then
		if d.shape == "tri" then
			return triPrism(-d.D + 0.15, -0.15, 0.3)
		end
		return { block(CFrame.new(0, -d.D / 2, 0), Vector3.new(G - 0.6, d.D - 0.3, G - 0.6)) }
	elseif cat == "wall" then
		local top = math.min(wallHeight(d) - 0.4, H - 1.2)
		return { block(CFrame.new(0, (0.3 + top) / 2, 0), Vector3.new(G - 1.6, top - 0.3, 0.6)) }
	elseif cat == "stairs" then
		return { block(CFrame.new(0, H / 2, -0.4), Vector3.new(9.2, H - 0.6, 10)) }
	elseif cat == "mahmoud" then
		return { block(CFrame.new(0, 4.6, 0), Vector3.new(9.6, 8.6, 9.6)) }
	elseif cat == "roof" then
		return { block(ROOF_CF, Vector3.new(G - 1.6, 0.3, SLOPE - 1.6)) }
	elseif cat == "door" then
		return { block(CFrame.new(0, 3.8, 0), Vector3.new(4.2, 7, 0.3)) }
	elseif cat == "window" then
		return { block(CFrame.new(0, 5.6, 0), Vector3.new(4, 3.4, 0.3)) }
	end
	return {}
end

function Shared.center(d, cf)
	local cat = d.cat
	if cat == "foundation" or cat == "floor" then
		return cf * Vector3.new(0, -d.D / 2, 0)
	elseif cat == "roof" then
		return cf * Vector3.new(0, 3, 0)
	elseif cat == "door" then
		return cf * Vector3.new(0, 3.8, 0)
	elseif cat == "window" then
		return cf * Vector3.new(0, 5.6, 0)
	elseif cat == "wall" then
		return cf * Vector3.new(0, wallHeight(d) / 2, 0)
	end
	return cf * Vector3.new(0, H / 2, 0)
end

local SQ_EDGES = {
	{ Vector3.new(0, 0, -6), Vector3.new(0, 0, -1) },
	{ Vector3.new(6, 0, 0), Vector3.new(1, 0, 0) },
	{ Vector3.new(0, 0, 6), Vector3.new(0, 0, 1) },
	{ Vector3.new(-6, 0, 0), Vector3.new(-1, 0, 0) },
}
local TRI_EDGES = {}
for _, n in { Vector3.new(0, 0, -1), Vector3.new(SQ3 / 2, 0, 0.5), Vector3.new(-SQ3 / 2, 0, 0.5) } do
	table.insert(TRI_EDGES, { n * TRI_A, n })
end

function Shared.edges(d, cf)
	local out = {}
	for _, e in (d.shape == "tri" and TRI_EDGES or SQ_EDGES) do
		table.insert(out, { mid = cf:PointToWorldSpace(e[1]), n = cf:VectorToWorldSpace(e[2]) })
	end
	return out
end

local function apothem(d)
	return d.shape == "tri" and TRI_A or G / 2
end

local function attach(d, mid, n)
	local c = mid + n * apothem(d)
	return CFrame.lookAt(c, c - n)
end

local function wallSocket(mid, n)
	local p = mid - n * INSET
	return CFrame.lookAt(p, p + n)
end

local function wallEdge(cf)
	return cf.Position + cf.LookVector * INSET
end

local UP = Vector3.new(0, H, 0)

-- rafts (BoatServer, 2026-12-03 - user: build on the raft like Ark, a platform on the sail's spot takes the sail off).
-- A raft (tag "Raft") is built on only while it's Moored (still, level, anchored); it has two foundation cells, its
-- attributes RaftCellA / RaftCellB = the socket in its RootPart's space. Sailing (not Moored) nothing is built or
-- broken on it (its pieces carry OnRaft then); moored again, BoatServer moves the pieces' CF / V with it and fires
-- ServerStorage.RaftRebase.
local CollectionService = game:GetService("CollectionService")
local RAFT_CELLS = { "A", "B" }
-- the raft's grid: 3 cells across (L / middle / R - the sides over its nets and outrigger logs, 2026-12-03 user: "build
-- here on the paint green") x 2 along (A back, B front). The middle two are its deck (built-in platforms); a platform
-- goes on a side cell like on the deck - no legs, no ground needed.
local RAFT_SIDES = { [""] = 0, L = -G, R = G }
-- (2026-12-04, user: "i cant build on the boat while its moving") building on a raft while it sails: the builder works out
-- everything in the frame it last moored in (RaftFrame - every CF stored on its builds is in that frame) - the aim and
-- the player mapped into it by RaftFrame * RootPart:Inverse(). Shared.space = that raft while doing so (BuildingClient /
-- BuildingServer set it and clear it): it then counts as moored here. ctx.real (Shared.check) = that frame -> where the
-- raft is now, for what's physically in the way.
Shared.space = nil
-- (2026-12-03) where a moored raft's grid is: the spot it's moored at (RaftFrame, BoatServer) - on screens the raft rocks on
-- the swell (BoatClient), its grid stays put; sailing, its RootPart
local function raftFrame(raft, root)
	local f = raft:GetAttribute("RaftFrame")
	if (raft:GetAttribute("Moored") == true or raft == Shared.space) and typeof(f) == "CFrame" then
		return f
	end
	return root.CFrame
end
local function raftSockets(raft, root)
	local out = {}
	for _, c in RAFT_CELLS do
		local l = raft:GetAttribute("RaftCell" .. c)
		if typeof(l) == "CFrame" then
			for side, dx in RAFT_SIDES do
				out[c .. side] = raftFrame(raft, root) * l * CFrame.new(dx, 0, 0)
			end
		end
	end
	return out
end
-- the moored raft whose grid cell has its socket at pos -> raft, cell, socket. The grid runs on from the deck (the raft
-- is built out cell by cell, user 2026-12-03 "make it so i can expand the rafts"), RAFT_REACH cells each way at most:
-- "A" / "B" (deck), "AL" / "AR" / "BL" / "BR" (beside it), further out "i,j" (cells across, along from A)
local RAFT_REACH = 4
function Shared.raftCellAt(pos)
	for _, raft in CollectionService:GetTagged("Raft") do
		local root = raft:FindFirstChild("RootPart")
		local a = raft:GetAttribute("RaftCellA")
		if root and (raft:GetAttribute("Moored") == true or raft == Shared.space) and typeof(a) == "CFrame" then
			local f = raftFrame(raft, root) * a
			local l = f:PointToObjectSpace(pos)
			local i, j = math.round(l.X / G), math.round(l.Z / G)
			if math.abs(l.Y) < 0.1 and math.abs(l.X - i * G) < 0.1 and math.abs(l.Z - j * G) < 0.1
				and math.abs(i) <= RAFT_REACH and j >= -RAFT_REACH and j <= 1 + RAFT_REACH then
				local name
				if (j == 0 or j == 1) and math.abs(i) <= 1 then
					name = (j == 0 and "A" or "B") .. (i < 0 and "L" or i > 0 and "R" or "")
				else
					name = i .. "," .. j
				end
				return raft, name, f * CFrame.new(i * G, 0, j * G), i, j
			end
		end
	end
	return nil
end
-- (2026-12-05, user: "do the one triangle on raft cuz rn u cant build triangles") a triangle platform on a moored raft
-- (or the one being built on as it sails): on the outer edge of one of its square cells -> raft, the host cell's socket,
-- i, j (the host's), the edge's way out (dx, dz). The cell past that edge must hold none of the raft's platforms
-- (Shared.check) - it hangs off its host and goes with it (BuildingServer, raftOrphans)
function Shared.raftTriAt(pos)
	for _, raft in CollectionService:GetTagged("Raft") do
		local root = raft:FindFirstChild("RootPart")
		local a = raft:GetAttribute("RaftCellA")
		if root and (raft:GetAttribute("Moored") == true or raft == Shared.space) and typeof(a) == "CFrame" then
			local f = raftFrame(raft, root) * a
			local l = f:PointToObjectSpace(pos)
			if math.abs(l.Y) < 0.1 then
				for _, dir in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					local hx, hz = l.X - dir[1] * (G / 2 + TRI_A), l.Z - dir[2] * (G / 2 + TRI_A)
					local i, j = math.round(hx / G), math.round(hz / G)
					if math.abs(hx - i * G) < 0.1 and math.abs(hz - j * G) < 0.1
						and math.abs(i) <= RAFT_REACH and j >= -RAFT_REACH and j <= 1 + RAFT_REACH then
						return raft, f * CFrame.new(i * G, 0, j * G), i, j, dir[1], dir[2]
					end
				end
			end
		end
	end
	return nil
end
-- the raft whose deck area (and the space over it) holds pos -> raft, moored
function Shared.raftAt(pos)
	for _, raft in CollectionService:GetTagged("Raft") do
		local root = raft:FindFirstChild("RootPart")
		if root then
			local c = raftFrame(raft, root):PointToObjectSpace(pos)
			local lo, hi = raft:GetAttribute("RaftBoxMin"), raft:GetAttribute("RaftBoxMax")
			if typeof(lo) ~= "Vector3" or typeof(hi) ~= "Vector3" then
				lo, hi = Vector3.new(-19, -3, -13), Vector3.new(19, 60, 17)
			end
			if c.X >= lo.X and c.X <= hi.X and c.Z >= lo.Z and c.Z <= hi.Z and c.Y >= lo.Y and c.Y <= hi.Y then
				return raft, raft:GetAttribute("Moored") == true or raft == Shared.space
			end
		end
	end
	return nil
end

function Shared.candidates(d, reg, near, radius)
	local out = {}
	local cat = d.cat
	for _, e in reg:near(near, radius) do
		local ed, ecat = e.def, e.def.cat
		if cat == "foundation" then
			-- (2026-12-05, user video 14_49_44: "the triangles ... its grid is broken") not off a raft's triangle: a raft
			-- platform goes only on its grid and a triangle only off a square one - those spots were all refused ("Can't
			-- build on water") yet stood nearest the aim, so the good ones beside them weren't offered
			if ecat == "foundation" and not (e.model and e.model:GetAttribute("RaftTri")) then
				for _, eg in Shared.edges(ed, e.cf) do
					table.insert(out, attach(d, eg.mid, eg.n))
				end
			end
		elseif cat == "wall" then
			if ecat == "foundation" or ecat == "floor" then
				for _, eg in Shared.edges(ed, e.cf) do
					table.insert(out, wallSocket(eg.mid, eg.n))
				end
			elseif ecat == "wall" and ed.height == H then
				table.insert(out, e.cf + UP)
			elseif ecat == "mahmoud" then
				for _, eg in Shared.edges(ed, e.cf + UP) do
					table.insert(out, wallSocket(eg.mid, eg.n))
				end
			end
		elseif cat == "floor" or cat == "roof" then
			if ecat == "wall" and (ed.height == H or (cat == "roof" and ed.height == HALF)) then
				local mid, n = wallEdge(e.cf) + Vector3.new(0, ed.height, 0), e.cf.LookVector
				table.insert(out, attach(d, mid, n))
				table.insert(out, attach(d, mid, -n))
			elseif ecat == "mahmoud" then
				table.insert(out, e.cf + UP)
				if cat == "floor" then
					for _, eg in Shared.edges(ed, e.cf + UP) do
						table.insert(out, attach(d, eg.mid, eg.n))
					end
				end
			elseif cat == "roof" and ecat == "roof" then
				for _, s in Shared.roofLinks(reg, e) do
					table.insert(out, s)
				end
			elseif ecat == "floor" or ecat == "roof" then
				for _, eg in Shared.edges(ed, e.cf) do
					table.insert(out, attach(d, eg.mid, eg.n))
				end
			end
		elseif cat == "stairs" or cat == "mahmoud" then
			if (ecat == "foundation" or ecat == "floor") and ed.shape == "square" then
				table.insert(out, e.cf)
			elseif ecat == "mahmoud" then
				-- raised platforms stack: one stands on the deck of the one below
				-- (2026-12-06, user image: "i cant place stairs ontop of rp" - rp = raised platform) stairs stand there too
				table.insert(out, e.cf + UP)
			end
		elseif cat == "door" or cat == "window" then
			if ecat == "wall" and ed.opening == cat then
				table.insert(out, e.cf)
			end
		end
	end
	if cat == "foundation" and d.shape == "square" then
		for _, raft in CollectionService:GetTagged("Raft") do
			local root = raft:FindFirstChild("RootPart")
			if root and (raft:GetAttribute("Moored") == true or raft == Shared.space)
				and (raftFrame(raft, root).Position - near).Magnitude <= radius + 20 then
				for _, s in raftSockets(raft, root) do
					if not reg:find(s.Position, function(e)
						return e.def.cat == "foundation" and not e.model:GetAttribute("RaftDeck")
					end) then
						table.insert(out, s)
					end
				end
			end
		end
	end
	return out
end

function Shared.matchSocket(d, reg, cf)
	for _, c in Shared.candidates(d, reg, cf.Position, 16) do
		if (c.Position - cf.Position).Magnitude < 0.05
			and c.LookVector:Dot(cf.LookVector) > 0.999
			and c.UpVector:Dot(cf.UpVector) > 0.999
		then
			return c
		end
	end
	return nil
end

local Registry = {}
Registry.__index = Registry
local BUCKET = 16

local function bucketKey(x, y, z)
	return x .. "," .. y .. "," .. z
end

function Shared.newRegistry()
	return setmetatable({ buckets = {}, entries = {} }, Registry)
end

function Registry:add(model)
	local id = model:GetAttribute("Piece")
	local cf = model:GetAttribute("CF")
	local d = id and Shared.Pieces[id]
	if not d or typeof(cf) ~= "CFrame" then
		return nil
	end
	self:remove(model)
	local p = cf.Position
	local key = bucketKey(math.floor(p.X / BUCKET), math.floor(p.Y / BUCKET), math.floor(p.Z / BUCKET))
	local e = { model = model, id = id, def = d, cf = cf, rot = model:GetAttribute("Rot") or 0, key = key }
	-- (2026-12-05, multiplayer scan) e.sail = the raft it sails on (OnRaft) - kept up to date here, read by near()
	e.sail = model:GetAttribute("OnRaft")
	e.conn = model:GetAttributeChangedSignal("OnRaft"):Connect(function()
		e.sail = model:GetAttribute("OnRaft")
	end)
	self.entries[model] = e
	local b = self.buckets[key]
	if not b then
		b = {}
		self.buckets[key] = b
	end
	b[model] = e
	return e
end

function Registry:remove(model)
	local e = self.entries[model]
	if not e then
		return
	end
	self.entries[model] = nil
	if e.conn then
		e.conn:Disconnect()
	end
	local b = self.buckets[e.key]
	if b then
		b[model] = nil
		if next(b) == nil then
			self.buckets[e.key] = nil -- (2026-12-05, scan: an emptied bucket isn't kept)
		end
	end
end

-- (2026-12-05, multiplayer scan: "1-10 players") a raft that sails keeps its pieces in the registry where it moored (their
-- CFs, till it moors again): that empty spot - a dock, the beach - refused everyone else's building ("Stop the raft to
-- build") and offered snap points on nothing for as long as it sailed. They're left out now, except while working on that
-- raft itself (Shared.space = it: building on it as it sails)
local function sailingAway(e)
	return e.sail ~= nil and not (Shared.space and Shared.space:GetAttribute("RaftId") == e.sail)
end
Shared.sailingAway = sailingAway
function Registry:near(pos, r)
	local out = {}
	local x0, x1 = math.floor((pos.X - r) / BUCKET), math.floor((pos.X + r) / BUCKET)
	local y0, y1 = math.floor((pos.Y - r) / BUCKET), math.floor((pos.Y + r) / BUCKET)
	local z0, z1 = math.floor((pos.Z - r) / BUCKET), math.floor((pos.Z + r) / BUCKET)
	for x = x0, x1 do
		for y = y0, y1 do
			for z = z0, z1 do
				local b = self.buckets[bucketKey(x, y, z)]
				if b then
					for _, e in b do
						if (e.cf.Position - pos).Magnitude <= r and not (e.sail ~= nil and sailingAway(e)) then
							table.insert(out, e)
						end
					end
				end
			end
		end
	end
	return out
end

function Registry:find(pos, pred)
	for _, e in self:near(pos, TOL) do
		if pred(e) then
			return e
		end
	end
	return nil
end

local function isFullWall(e)
	return e.def.cat == "wall" and e.def.height == H
end

local function isStairs(e)
	return e.def.cat == "stairs"
end

local function isSquareDeck(e)
	return (e.def.cat == "foundation" or e.def.cat == "floor") and e.def.shape == "square"
end

local function isCeiling(e)
	return e.def.cat == "floor" or e.def.cat == "roof"
end

local function deckUnderWall(reg, pos)
	for _, e in reg:near(pos, 8) do
		if e.def.cat == "foundation" or e.def.cat == "floor" then
			for _, eg in Shared.edges(e.def, e.cf) do
				if (eg.mid - eg.n * INSET - pos).Magnitude < TOL then
					return e
				end
			end
		end
	end
	for _, e in reg:near(pos - UP, 8) do
		if e.def.cat == "mahmoud" then
			for _, eg in Shared.edges(e.def, e.cf + UP) do
				if (eg.mid - eg.n * INSET - pos).Magnitude < TOL then
					return e
				end
			end
		end
	end
	return nil
end

local function wallOnEdge(reg, edgeMid, self)
	for _, e in reg:near(edgeMid, INSET + 0.5) do
		if e.def.cat == "wall" and e.model ~= self and (wallEdge(e.cf) - edgeMid).Magnitude < TOL then
			return e
		end
	end
	return nil
end
Shared.wallOnEdge = wallOnEdge

local function isMahmoud(e)
	return e.def.cat == "mahmoud"
end
Shared.isMahmoud = isMahmoud

local function wallTopUnder(reg, mid, n, half)
	for _, h in (half and { H, HALF } or { H }) do
		local base = mid - Vector3.new(0, h, 0)
		local function tall(e)
			return e.def.cat == "wall" and e.def.height == h
		end
		local w = reg:find(base - n * INSET, tall) or reg:find(base + n * INSET, tall)
		if w then
			return w
		end
	end
	return nil
end

-- a raised platform whose top edge is this edge (its deck is level with the ceiling next to it)
local function platformEdge(reg, mid)
	for _, e in reg:near(mid - UP, 9) do
		if isMahmoud(e) then
			for _, eg in Shared.edges(e.def, e.cf + UP) do
				if (eg.mid - mid).Magnitude < TOL then
					return e
				end
			end
		end
	end
	return nil
end
Shared.platformEdge = platformEdge

local function walledBelow(reg, d, cf)
	if reg:find(cf.Position - UP, isMahmoud) then
		return true
	end
	for _, eg in Shared.edges(d, cf) do
		if wallTopUnder(reg, eg.mid, eg.n, d.cat == "roof") or (d.cat == "floor" and platformEdge(reg, eg.mid)) then
			return true
		end
	end
	return false
end

local function ceilingSupported(reg, d, cf)
	if walledBelow(reg, d, cf) then
		return true
	end
	for _, eg in Shared.edges(d, cf) do
		for _, e in reg:near(eg.mid, 8) do
			if isCeiling(e) and (e.cf.Position - cf.Position).Magnitude > TOL then
				for _, eg2 in Shared.edges(e.def, e.cf) do
					if (eg2.mid - eg.mid).Magnitude < TOL and walledBelow(reg, e.def, e.cf) then
						return true
					end
				end
			end
		end
	end
	return false
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { Workspace.Terrain }
groundParams.IgnoreWater = false

local function groundAt(p, fromY)
	local r = Workspace:Raycast(Vector3.new(p.X, fromY, p.Z), Vector3.new(0, -120, 0), groundParams)
	if not r then
		return nil, "No ground under it"
	end
	if r.Material == Enum.Material.Water then
		return nil, "Can't build on water"
	end
	return r.Position.Y
end

local SQ_SAMPLES, TRI_SAMPLES = {}, {}
for _, x in { -5.6, 0, 5.6 } do
	for _, z in { -5.6, 0, 5.6 } do
		table.insert(SQ_SAMPLES, Vector3.new(x, 0, z))
	end
end
local TRI_CORNERS = { Vector3.new(-G / 2, 0, -TRI_A), Vector3.new(G / 2, 0, -TRI_A), Vector3.new(0, 0, TRI_R) }
table.insert(TRI_SAMPLES, Vector3.zero)
for i, v in TRI_CORNERS do
	table.insert(TRI_SAMPLES, v * 0.85)
	table.insert(TRI_SAMPLES, (v + TRI_CORNERS[i % 3 + 1]) / 2 * 0.9)
end

local SQ_LEGS = { Vector3.new(-5, 0, -5), Vector3.new(5, 0, -5), Vector3.new(5, 0, 5), Vector3.new(-5, 0, 5) }
local TRI_LEGS = {}
for _, v in TRI_CORNERS do
	table.insert(TRI_LEGS, v * ((TRI_R - 1.6) / TRI_R))
end

local function onFarm(d, cf)
	local farms = Workspace:FindFirstChild("Farms")
	if not farms then
		return false
	end
	local pts = {}
	for _, s in (d.shape == "tri" and TRI_SAMPLES or SQ_SAMPLES) do
		table.insert(pts, cf:PointToWorldSpace(s))
	end
	for _, plot in farms:GetChildren() do
		local pcf = plot:GetAttribute("CF")
		if typeof(pcf) == "CFrame" and (pcf.Position - cf.Position).Magnitude < 30 then
			for _, p in pts do
				local l = pcf:PointToObjectSpace(p)
				if math.abs(l.X) < 9 and math.abs(l.Z) < 7 and l.Y > -6 and l.Y < 16 then
					return true
				end
			end
		end
	end
	return false
end

function Shared.fitFree(d, pos, yaw)
	local base = CFrame.new(pos.X, 0, pos.Z) * CFrame.Angles(0, yaw, 0)
	local top = -math.huge
	for _, s in (d.shape == "tri" and TRI_SAMPLES or SQ_SAMPLES) do
		local g, why = groundAt(base * s, pos.Y + 14)
		if not g then
			return nil, why
		end
		top = math.max(top, g)
	end
	return CFrame.new(pos.X, top + 0.25 + d.D, pos.Z) * CFrame.Angles(0, yaw, 0)
end

local GRID_REACH = 48
function Shared.gridSnap(reg, d, pos, yaw)
	local best, bestD = nil, GRID_REACH
	for _, e in reg:near(pos, GRID_REACH) do
		local m = e.model
		if e.def.cat == "foundation" and e.def.shape == "square"
			and not (m and (m:GetAttribute("Raft") ~= nil or m:GetAttribute("OnRaft") ~= nil or m:GetAttribute("RaftDeck"))) then
			local dist = Vector2.new(e.cf.X - pos.X, e.cf.Z - pos.Z).Magnitude
			local a = math.atan2(-e.cf.LookVector.X, -e.cf.LookVector.Z) / (math.pi / 2)
			if dist < bestD and math.abs(a - math.round(a)) < 0.02 then
				best, bestD = e, dist
			end
		end
	end
	local base, frame = 0, CFrame.identity
	if best then
		local look = best.cf.LookVector
		base = math.atan2(-look.X, -look.Z)
		frame = CFrame.new(best.cf.X, 0, best.cf.Z) * CFrame.Angles(0, base, 0)
	end
	local step = math.pi / 2
	local turned = base + math.round((yaw - base) / step) * step
	if d.shape ~= "square" then
		return pos, turned
	end
	local l = frame:PointToObjectSpace(Vector3.new(pos.X, 0, pos.Z))
	local p = frame * Vector3.new(math.round(l.X / G) * G, 0, math.round(l.Z / G) * G)
	return Vector3.new(p.X, pos.Y, p.Z), turned
end

function Shared.legs(d, cf)
	local out = {}
	local bottom = cf.Y - d.D
	for _, s in (d.shape == "tri" and TRI_SAMPLES or SQ_SAMPLES) do
		local g, why = groundAt(cf * s, cf.Y + 2)
		if not g then
			return nil, why
		end
		if g > cf.Y - 0.2 then
			return nil, "The ground is in the way"
		end
	end
	for _, o in (d.shape == "tri" and TRI_LEGS or SQ_LEGS) do
		local g, why = groundAt(cf * o, cf.Y + 2)
		if not g then
			return nil, why
		end
		local len = bottom - g
		if len > Shared.MAX_LEG then
			return nil, "Too steep here"
		end
		if len > 0.1 then
			table.insert(out, { x = o.X, z = o.Z, top = bottom + 0.25 - cf.Y, bottom = g - 0.8 - cf.Y })
		end
	end
	return out
end

function Shared.makeLeg(d, cf, leg, part)
	local p = part or Instance.new("Part")
	p.Name = "Leg"
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(d.legW, leg.top - leg.bottom, d.legW)
	p.CFrame = cf * CFrame.new(leg.x, (leg.top + leg.bottom) / 2, leg.z)
	if not part then
		local role = Shared.Roles[d.legRole]
		p.Material = role.material
		p.MaterialVariant = role.variant or ""
		p.Color = role.color
	end
	return p
end

local probeBlock = Instance.new("Part")
local probeWedge = Instance.new("WedgePart")
for _, p in { probeBlock, probeWedge } do
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
end

local function overlap(shapes, cf, params)
	for _, s in shapes do
		local p = s.kind == "Wedge" and probeWedge or probeBlock
		p.Size = s.size
		p.CFrame = cf * s.cf
		local hits = Workspace:GetPartsInPart(p, params)
		if hits[1] then
			return hits[1]
		end
	end
	return nil
end

local function reasonFor(part)
	local nature = Workspace:FindFirstChild("Nature")
	local trees = nature and nature:FindFirstChild("Trees")
	local rocks = nature and nature:FindFirstChild("Rocks")
	local swamp = Workspace:FindFirstChild("Swamp")
	if (trees and part:IsDescendantOf(trees)) or (swamp and part:IsDescendantOf(swamp)) then
		return "A tree is in the way"
	elseif rocks and part:IsDescendantOf(rocks) then
		return "A rock is in the way"
	end
	local biomes = Workspace:FindFirstChild("Biomes")
	if biomes and part:IsDescendantOf(biomes) then
		local kind = part:FindFirstAncestorOfClass("Folder")
		if kind and kind.Name == "Trees" then
			return "A tree is in the way"
		elseif kind and kind.Name == "Rocks" then
			return "A rock is in the way"
		end
	end
	local buildings = Workspace:FindFirstChild("Buildings")
	if buildings and part:IsDescendantOf(buildings) then
		return "Something is already built there"
	end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then
		return "Someone is standing there"
	end
	return "Something is in the way"
end

local function inDeck(e, p, margin)
	local l = e.cf:PointToObjectSpace(p)
	if math.abs(l.Y) > 1 then
		return false
	end
	if e.def.shape == "tri" then
		for _, eg in TRI_EDGES do
			if Vector3.new(l.X, 0, l.Z):Dot(eg[2]) > TRI_A - margin then
				return false
			end
		end
		return true
	end
	return math.abs(l.X) < G / 2 - margin and math.abs(l.Z) < G / 2 - margin
end

local function footprintSamples(d, cf)
	local out = { cf.Position }
	if d.shape == "tri" then
		for _, c in TRI_CORNERS do
			table.insert(out, cf:PointToWorldSpace(c * 0.6))
		end
	else
		for _, x in { -4, 4 } do
			for _, z in { -4, 4 } do
				table.insert(out, cf:PointToWorldSpace(Vector3.new(x, 0, z)))
			end
		end
	end
	return out
end

local function deckBelow(reg, d, socket)
	local samples = footprintSamples(d, socket)
	for k = 1, 8 do
		local drop = Vector3.new(0, k * H, 0)
		for _, e in reg:near(socket.Position - drop, 10) do
			local ecat = e.def.cat
			if (ecat == "foundation" or ecat == "floor") and math.abs(e.cf.Y - (socket.Y - k * H)) < 0.5 then
				for _, p in samples do
					if inDeck(e, p - drop, 0.3) then
						return e, drop
					end
				end
			end
		end
	end
	return nil
end

local function sameCell(e, d, socket, drop)
	if e.def.shape ~= d.shape then
		return false
	end
	local a = e.cf
	local b = socket - drop
	if (a.Position - b.Position).Magnitude > TOL then
		return false
	end
	if d.shape == "tri" then
		local p = b:PointToWorldSpace(TRI_CORNERS[3])
		for _, c in TRI_CORNERS do
			if (a:PointToWorldSpace(c) - p).Magnitude < TOL then
				return true
			end
		end
		return false
	end
	return true
end

Shared.SLAB_ROLES = { wood = { Plank = true, PlankB = true }, stone = { Stone = true, StoneB = true }, metal = { Plate = true, PlateB = true } }
-- (stone 0.09 -> 0.11 2026-12-02: its stones stood only 0.03 out from the mortar on an open side - flicker)
Shared.SLAB_EXT = { wood = 0.055, stone = 0.16, metal = 0.085 }
-- deck frames (beam / mortar) reach 0.02 past the cell edge; pulled back to it where another deck is beside it
Shared.FRAME_ROLES = { wood = "Beam", stone = "Mortar", metal = "Steel" }
-- (2026-12-02) a wooden foundation's planks keep their edge on an open side (pulled in, they met a wall's face)
Shared.FOUND_PLANK_IN = 0
Shared.FRAME_EXT = 0.02
Shared.FRAME_OPEN = { wood = 0, stone = 0, metal = 0 }

function Shared.facadeEdges(reg, e)
	local out = {}
	for i, eg in Shared.edges(e.def, e.cf) do
		local open = true
		for _, o in reg:near(eg.mid, 8) do
			local oc = o.def.cat
			if o ~= e and (oc == "foundation" or oc == "floor") and math.abs(o.cf.Y - e.cf.Y) < 0.1 then
				for _, eg2 in Shared.edges(o.def, o.cf) do
					if (eg2.mid - eg.mid).Magnitude < TOL and eg2.n:Dot(eg.n) < -0.99 then
						open = false
					end
				end
			end
		end
		out[i] = open
	end
	return out
end

-- (2026-12-03, user video: "the ceiling when built it can be shown from the outside wall") an open deck edge over a
-- full wall standing in the deck's own cell: the wall's outside face is 0.05 in from the cell edge (stone: 0.055, moved
-- in under a deck), but the deck's planks / stones and frame reached 0.055 / 0.16 and 0.02 past the edge - a strip of
-- ceiling showed along the outside between the floors. Over such a wall the edge ends 0.1 inside the cell edge, in the
-- wall's thickness (planks / stones and frame alike), so only the wall shows outside.
Shared.WALL_DECK_EDGE = 0.1
-- (2026-12-04, user video 06_50_06: "make the ceiling doesnt show from outside") a wood wall's frame face is at 5.90,
-- not 5.95 (its box): planks and beam ending at 5.90 were flush with it - their ends showed as a dotted light strip
-- in the seam between the wall and the wall on it, and flickered. They end at 5.75, inside the frame.
Shared.WALL_DECK_SLAB = { wood = -0.25, stone = -0.06, metal = -0.22 } -- (planks end at 6.0, stones at 5.96, metal plates at 5.97 in the templates - a metal wall is as thick as a wood one: they end at 5.75 too)
-- (beam / mortar end at 6.02; a stone deck's mortar goes on into the wall's mortar core (5.80 out) - at 5.90 it met
-- the rough stone faces (flicker))
Shared.WALL_DECK_FRAME = { wood = -0.27, stone = -0.25, metal = -0.27 }
function Shared.wallUnderEdge(reg, e, eg)
	local spot = eg.mid - eg.n * INSET
	for _, o in reg:near(spot - Vector3.new(0, H, 0), 4) do
		local h = o.def.height or H
		if o.def.cat == "wall" and h >= H - 0.01 and math.abs(o.cf.Y + h - e.cf.Y) < 0.5 then
			local dv = o.cf.Position - spot
			if math.abs(dv.X) < 0.5 and math.abs(dv.Z) < 0.5 then
				return o
			end
		end
	end
	return nil
end

function Shared.slabStretch(d, disp)
	if d.shape == "tri" then
		local k1 = (disp[1] + disp[2] + disp[3]) / (3 * TRI_A)
		local n1, n2 = TRI_EDGES[1][2], TRI_EDGES[2][2]
		local r1, r2 = disp[1] - k1 * TRI_A, disp[2] - k1 * TRI_A
		local a, b, c, e = n1.X, n1.Z, n2.X, n2.Z
		local det = a * e - b * c
		return 1 + k1, 1 + k1, (r1 * e - b * r2) / det, (a * r2 - r1 * c) / det
	end
	local f, r, b, l = disp[1], disp[2], disp[3], disp[4]
	return (G + l + r) / G, (G + f + b) / G, (r - l) / 2, (b - f) / 2
end

-- (2026-12-02 sweep 3) a ceiling reaching into a raised platform's square at its deck's height (a triangle off the next
-- cell): the overlap test leaves platforms out for ceilings (their pillars stand in the box), so the two decks
-- overlapped flush and fought. Points of the deck strictly inside the platform's square (0.2 in) count.
local function deckIntoPlatform(reg, deck, plat)
	local pts = { deck.cf.Position }
	for _, c in Shared.deckCorners(deck) do
		table.insert(pts, c)
	end
	if #pts == 4 then
		table.insert(pts, (pts[2] + pts[3] + pts[4]) / 3)
	end
	for _, p in pts do
		local o = plat.cf:PointToObjectSpace(p)
		if math.abs(o.X) < Shared.G / 2 - 0.2 and math.abs(o.Z) < Shared.G / 2 - 0.2 then
			return true
		end
	end
	return false
end

function Shared.check(d, socket, rot, reg, ctx)
	ctx = ctx or {}
	local cf = Shared.pivot(d, socket, rot or 0)
	if ctx.origin and (Shared.center(d, cf) - ctx.origin).Magnitude > (ctx.reach or Shared.REACH) then
		return false, "Too far away"
	end
	local cat = d.cat
	local onRaft, moored = Shared.raftAt(socket.Position)
	if onRaft and not moored then
		return false, "Stop the raft to build"
	end
	-- (building on a sailing raft: only on it - or a platform built out from it, on its grid)
	if ctx.space and onRaft ~= ctx.space and (cat ~= "foundation" or (Shared.raftCellAt(socket.Position)
		or (d.shape == "tri" and Shared.raftTriAt(socket.Position))) ~= ctx.space) then
		return false, "Build on the raft"
	end
	local sailingId = ctx.space and ctx.space:GetAttribute("RaftId")
	for _, e in reg:near(socket.Position, 14) do
		if e.model:GetAttribute("OnRaft") and e.model:GetAttribute("OnRaft") ~= sailingId then
			return false, "Stop the raft to build"
		end
	end
	-- (2026-12-03, user: nothing goes on the steering platform) the raft's helm cell (A - the tiller and the seat) stays
	-- clear: no platform, wall, stairs or anything else on it
	-- (2026-12-05, user screenshot: "its on top not on the steering wheel make it i can build") only its own storey: a
	-- ceiling over it (on the walls round it - wall height up) and whatever goes on that are fine
	if onRaft then
		local cellA, rp = onRaft:GetAttribute("RaftCellA"), onRaft:FindFirstChild("RootPart")
		if typeof(cellA) == "CFrame" and rp then
			local c = (raftFrame(onRaft, rp) * cellA):PointToObjectSpace(socket.Position)
			if math.abs(c.X) <= 6.05 and math.abs(c.Z) <= 6.05 and c.Y > -1 and c.Y < H - 0.5 then
				return false, "Can't build on the steering platform"
			end
			-- (2026-12-05, user screenshot: "add 3 walls ... height limit for the raft") RAFT_STOREYS walls high at most: the
			-- ceiling / roof on top of the last walls is fine, nothing goes on it
			local top = Shared.RAFT_STOREYS * H
			if c.Y > top + 0.5 or (c.Y > top - 0.5 and cat ~= "floor" and cat ~= "roof") then
				return false, "Max " .. Shared.RAFT_STOREYS .. " walls high on a raft"
			end
		end
	end
	local legs
	if cat == "foundation" then
		local why
		local raft, cell, rs = Shared.raftCellAt(socket.Position)
		-- (a platform already on that raft cell - the raft's own hidden deck platform doesn't count: a platform built
		-- on the deck takes its place)
		if raft and reg:find(socket.Position, function(e)
			return e.def.cat == "foundation" and e.model ~= ctx.self and not e.model:GetAttribute("RaftDeck")
		end) then
			return false, "There's already a platform here"
		end
		-- (a triangle on the edge of one of a raft's platforms - 2026-12-05: floats with it like the raft's cells)
		local triRaft, host, ti, tj, tdx, tdz
		if not raft and d.shape == "tri" then
			triRaft, host, ti, tj, tdx, tdz = Shared.raftTriAt(socket.Position)
		end
		if triRaft then
			local id = triRaft:GetAttribute("RaftId")
			if not reg:find(host.Position, function(e)
				return e.def.cat == "foundation" and e.def.shape == "square" and e.model:GetAttribute("Raft") == id
			end) then
				return false, "Build out from the raft"
			end
			-- (not into a cell with one of the raft's platforms - the deck's hidden one too: the helm / the planks)
			if reg:find(host:PointToWorldSpace(Vector3.new(tdx * G, 0, tdz * G)), function(e)
				return e.def.cat == "foundation" and e.model:GetAttribute("Raft") == id and e.model ~= ctx.self
			end) then
				return false, "Something is already built there"
			end
			onRaft = onRaft or triRaft
			legs = {}
		-- (a raft cell: it floats with the raft - no legs, no ground under it needed)
		elseif raft then
			if d.shape ~= "square" then
				return false, "Use a square platform on the raft"
			end
			-- (built out from the raft: next to one of its platforms)
			if cell ~= "A" and cell ~= "B" then
				local id = raft:GetAttribute("RaftId")
				local joined = false
				for _, o in { Vector3.new(G, 0, 0), Vector3.new(-G, 0, 0), Vector3.new(0, 0, G), Vector3.new(0, 0, -G) } do
					if reg:find(rs:PointToWorldSpace(o), function(e)
						return e.def.cat == "foundation" and e.model:GetAttribute("Raft") == id
					end) then
						joined = true
						break
					end
				end
				if not joined then
					return false, "Build out from the raft"
				end
			end
			onRaft = onRaft or raft -- (its hull doesn't block a platform built out over it)
			legs = {}
		elseif ctx.space then
			return false, "Build on the raft"
		else
			legs, why = Shared.legs(d, socket)
			if not legs then
				return false, why
			end
			if onFarm(d, socket) then
				return false, "Can't build on a farm plot"
			end
		end
	elseif cat == "wall" then
		if not (deckUnderWall(reg, socket.Position) or reg:find(socket.Position - UP, isFullWall)) then
			return false, "Needs a platform, ceiling or wall under it"
		end
		if wallOnEdge(reg, wallEdge(socket), ctx.self) then
			return false, "There's already a wall on this edge"
		end
	elseif cat == "floor" or cat == "roof" then
		if reg:find(socket.Position - UP, isStairs) then
			return false, "Stairs are in the way"
		end
		if cat == "floor" and reg:find(socket.Position - UP, isMahmoud) then
			return false, "A raised platform is already there"
		end
		if cat == "floor" then
			local me = { def = d, cf = socket, rot = rot or 0 }
			for _, e in reg:near(socket.Position - UP, 20) do
				if isMahmoud(e) and math.abs(socket.Y - H - e.cf.Y) < 0.5 and deckIntoPlatform(reg, me, e) then
					return false, "A raised platform is in the way"
				end
			end
		end
		local held
		-- (2026-12-03 sweep 3) a raised roof straight over a lower one in the same cell: the two cut through each other
		if cat == "roof" then
			for _, e in reg:near(socket.Position, 12) do
				local dp = e.cf.Position - socket.Position
				if e.def.cat == "roof" and e.model ~= ctx.self and Vector3.new(dp.X, 0, dp.Z).Magnitude < 0.5
					and math.abs(dp.Y) > 0.5 and math.abs(dp.Y) < H - 0.5 then
					return false, "Another roof is in the way"
				end
			end
		end
		if cat == "roof" then
			held = Shared.roofSupported(reg, d, Shared.pivot(d, socket, rot or 0), ctx.self)
		else
			held = ceilingSupported(reg, d, socket)
		end
		if not held then
			return false, "Needs walls to sit on"
		end
		if cat == "floor" then
			local below, drop = deckBelow(reg, d, socket)
			if below and not sameCell(below, d, socket, drop) then
				if below.def.shape == "tri" then
					return false, "Use a triangle ceiling over a triangle platform"
				end
				return false, d.shape == "tri" and "Use a square ceiling over a square platform"
					or "Doesn't line up with the platform below"
			end
		end
	elseif cat == "stairs" or cat == "mahmoud" then
		if not reg:find(socket.Position, isSquareDeck)
			and not reg:find(socket.Position - UP, function(e)
				return isMahmoud(e) and e.model ~= ctx.self
			end) then
			return false, "Needs a square platform or ceiling"
		end
		if cat == "mahmoud" and reg:find(socket.Position, function(e)
			return isMahmoud(e) and e.model ~= ctx.self
		end) then
			return false, "Something is in the way"
		end
		if cat == "mahmoud" then
			local me = { def = d, cf = socket }
			for _, e in reg:near(socket.Position + UP, 20) do
				if e.def.cat == "floor" and math.abs(e.cf.Y - H - socket.Y) < 0.5 and deckIntoPlatform(reg, e, me) then
					return false, "A ceiling is in the way"
				end
			end
		end
		if cat == "stairs" and reg:find(socket.Position + UP, isCeiling) then
			return false, "A ceiling is in the way"
		end
	end
	-- (2026-12-03, user: "under 20 percent make it cant build anymore") a platform built out on a raft needs RAFT_MIN
	if cat == "foundation" and (Shared.raftCellAt(socket.Position) or (d.shape == "tri" and Shared.raftTriAt(socket.Position))) then
		local st = Shared.stabilityAt(reg, d, socket, rot, ctx.stability, ctx.self)
		if st < Shared.RAFT_MIN then
			return false, ("Not stable enough (%d%%)"):format(math.floor(st * 100 + 0.5))
		end
	end
	if cat == "wall" or cat == "stairs" or cat == "mahmoud" or cat == "floor" or cat == "roof" then
		local st = Shared.stabilityAt(reg, d, socket, rot, ctx.stability, ctx.self)
		if st < Shared.STABLE_MIN then
			return false, ("Not stable enough (%d%%)"):format(math.floor(st * 100 + 0.5))
		end
	elseif cat == "door" or cat == "window" then
		if not reg:find(socket.Position, function(e)
			return e.def.cat == "wall" and e.def.opening == cat
		end) then
			return false, cat == "door" and "Needs a door wall" or "Needs a window wall"
		end
		-- (2026-12-05, multiplayer scan: an open door swings out of its own spot - a second door went into the doorway
		-- while the first stood open, the two in each other once it shut)
		if reg:find(socket.Position, function(e)
			return e.def.cat == cat and e.model ~= ctx.self
		end) then
			return false, "Something is already built there"
		end
	end

	local exclude = table.clone(ctx.exclude or {})
	if onRaft then
		table.insert(exclude, onRaft)
	end
	if cat ~= "wall" then
		for _, plr in Players:GetPlayers() do
			if plr.Character then
				table.insert(exclude, plr.Character)
			end
		end
	end
	if cat ~= "stairs" then
		for _, e in reg:near(socket.Position, 20) do
			if e.def.cat == "wall" then
				table.insert(exclude, e.model)
			end
		end
	end
	if cat == "wall" then
		for _, e in reg:near(socket.Position, 20) do
			if e.def.cat == "stairs" or e.def.cat == "mahmoud" then
				table.insert(exclude, e.model)
			end
		end
	elseif cat == "roof" or cat == "stairs" then
		local under = reg:find(socket.Position - UP, isMahmoud)
		if under then
			table.insert(exclude, under.model)
		end
	elseif cat == "floor" then
		-- raised platforms and stairs a level down or on this level (platform pillars stand on the cell border
		-- and the stairs' slope collider pokes past its cell edge, so both reach into this ceiling's box; stairs
		-- right under it were already refused above)
		for _, e in reg:near(socket.Position, 20) do
			local dy = socket.Y - e.cf.Y
			if (isMahmoud(e) or isStairs(e)) and (math.abs(dy) < 0.5 or math.abs(dy - H) < 0.5) then
				table.insert(exclude, e.model)
			end
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	params.RespectCanCollide = true
	params.MaxParts = 1
	local hit = overlap(Shared.hitboxes(d), (ctx.real or CFrame.identity) * cf, params)
	if not hit and legs then
		local shapes = {}
		for _, leg in legs do
			local len = leg.top - leg.bottom - 1.4
			if len > 0.3 then
				local mid = leg.bottom + 0.9 + len / 2
				table.insert(shapes, block(CFrame.new(leg.x, mid, leg.z), Vector3.new(d.legW - 0.3, len, d.legW - 0.3)))
			end
		end
		hit = overlap(shapes, socket, params)
	end
	if hit then
		return false, reasonFor(hit)
	end
	-- (not on top of an animal - its body doesn't collide. Client only: the server only knows where it started -
	-- BuildCover, 2026-12-01)
	if game:GetService("RunService"):IsClient() then
		local BC = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover"))
		local ap = OverlapParams.new()
		ap.FilterType = Enum.RaycastFilterType.Exclude
		ap.FilterDescendantsInstances = exclude
		for _, s in Shared.hitboxes(d) do
			local p = s.kind == "Wedge" and probeWedge or probeBlock
			p.Size = s.size
			p.CFrame = (ctx.real or CFrame.identity) * cf * s.cf
			for _, x in Workspace:GetPartsInPart(p, ap) do
				if BC.isAnimal(x) then
					return false, "An animal is in the way"
				end
			end
		end
	end
	return true, nil, legs
end

function Shared.needs(d)
	local cat = d.cat
	if cat == "foundation" then
		return "Aim at the ground"
	elseif cat == "wall" then
		return "Needs a platform, ceiling or wall under it"
	elseif cat == "floor" or cat == "roof" then
		return "Needs walls to sit on"
	elseif cat == "stairs" or cat == "mahmoud" then
		return "Needs a square platform or ceiling"
	elseif cat == "door" then
		return "Aim at a door wall"
	elseif cat == "window" then
		return "Aim at a window wall"
	end
	return ""
end

function Shared.wallLift(socket)
	local look = socket.LookVector
	local yaw = (math.atan2(-look.X, -look.Z) + math.pi / 12) % math.pi
	return 0.012 * math.min(2, math.floor(yaw / (math.pi / 3)))
end

function Shared.aimPoly(d, cf)
	local cat = d.cat
	local pts
	if cat == "wall" then
		local h = wallHeight(d)
		pts = { Vector3.new(-6, 0, 0), Vector3.new(6, 0, 0), Vector3.new(6, h, 0), Vector3.new(-6, h, 0) }
	elseif cat == "door" then
		pts = { Vector3.new(-2.4, 0, 0), Vector3.new(2.4, 0, 0), Vector3.new(2.4, 7.6, 0), Vector3.new(-2.4, 7.6, 0) }
	elseif cat == "window" then
		pts = { Vector3.new(-2.3, 3.6, 0), Vector3.new(2.3, 3.6, 0), Vector3.new(2.3, 7.6, 0), Vector3.new(-2.3, 7.6, 0) }
	elseif cat == "roof" then
		pts = { Vector3.new(-6, 0, -6), Vector3.new(6, 0, -6), Vector3.new(6, 6, 6), Vector3.new(-6, 6, 6) }
	elseif d.shape == "tri" then
		pts = table.clone(TRI_CORNERS)
	else
		pts = { Vector3.new(-6, 0, -6), Vector3.new(6, 0, -6), Vector3.new(6, 0, 6), Vector3.new(-6, 0, 6) }
	end
	for i, p in pts do
		pts[i] = cf:PointToWorldSpace(p)
	end
	return pts
end

function Shared.supported(reg, e)
	local d, s = e.def, e.cf
	local cat = d.cat
	if cat == "wall" then
		return deckUnderWall(reg, s.Position) ~= nil or reg:find(s.Position - UP, isFullWall) ~= nil
	elseif cat == "floor" then
		return ceilingSupported(reg, d, s)
	elseif cat == "roof" then
		return Shared.roofSupported(reg, d, Shared.pivot(d, s, e.rot), e.model)
	elseif cat == "stairs" or cat == "mahmoud" then
		if reg:find(s.Position, isSquareDeck) then
			return true
		end
		return reg:find(s.Position - UP, function(m)
			return isMahmoud(m) and m.model ~= e.model
		end) ~= nil
	elseif cat == "door" or cat == "window" then
		return reg:find(s.Position, function(w)
			return w.def.cat == "wall" and w.def.opening == cat
		end) ~= nil
	end
	return true
end

local JOINT_SHARP = math.cos(math.rad(85))
local FACE_OUT, FACE_IN = 0.09, 1.11
local GRIP, GRIP_OUT, GRIP_IN = 0.15, 0.12, 1.08
local CAP, CAP_REACH = 0.15, 0.04
local POST_BOT, MITER_MAX = -0.07, 1.75
Shared.JOINT_TOL = TOL

local function wallEnds(e)
	local cf = e.cf
	local mid, r, m = wallEdge(cf), cf.RightVector, -cf.LookVector
	return {
		{ e = e, i = 1, v = mid - r * 6, u = r, m = m },
		{ e = e, i = 2, v = mid + r * 6, u = -r, m = m },
	}
end
Shared.wallEnds = wallEnds

local function jointAt(reg, v)
	local out = {}
	for _, e in reg:near(v, 7) do
		if e.def.cat == "wall" then
			for _, en in wallEnds(e) do
				if (en.v - v).Magnitude < TOL then
					table.insert(out, en)
				end
			end
		end
	end
	table.sort(out, function(a, b)
		local pa, pb = a.e.cf.Position, b.e.cf.Position
		if math.abs(pa.X - pb.X) > 1e-3 then
			return pa.X < pb.X
		elseif math.abs(pa.Z - pb.Z) > 1e-3 then
			return pa.Z < pb.Z
		end
		return a.i < b.i
	end)
	return out
end
Shared.jointAt = jointAt

local function trimFor(alpha)
	return (1.15 * math.cos(alpha) + 0.05) / math.sin(alpha)
end

local function endTrim(members, a)
	local t = 0
	for _, b in members do
		if b.e ~= a.e then
			local c = math.clamp(a.u:Dot(b.u), -1, 1)
			if c > JOINT_SHARP and a.m:Dot(b.u) > 0.01 and b.m:Dot(a.u) > 0.01 then
				t = math.max(t, trimFor(math.acos(c)))
			end
		end
	end
	return t
end

-- (2026-12-05) short walls no longer end inside a raised platform's pillar: the pillar stands on their top (see
-- BuildingServer standPillar), and they meet at its corner as anywhere else

function Shared.wallTrims(reg, socket, self)
	local me = { cf = socket, def = { cat = "wall" }, model = self }
	local trims = {}
	for k, a in wallEnds(me) do
		local members = { a }
		for _, b in jointAt(reg, a.v) do
			if b.e.model ~= self then
				table.insert(members, b)
			end
		end
		-- a free end (no wall meets it) stops a little short, behind the edge of a ceiling or platform above
		if #members == 1 then
			trims[k] = Shared.FREE_END
			for _, s in reg:near(a.v, 10) do
				local d = s.cf.Position - a.v
				if s.def.cat == "stairs" and math.abs(d.Y) < 2 and Vector3.new(d.X, 0, d.Z).Magnitude < 8.7 then
					trims[k] = Shared.FREE_END_STAIRS
				end
			end
		else
			trims[k] = endTrim(members, a)
			-- (2026-12-02 sweep 2) only shorter walls meet this end, at an angle (a half/low wall at the corner): above
			-- their post the end stood 0.02 behind a ceiling's edge beam and flickered - it stops short like a free end
			local d = self and Shared.Pieces[self:GetAttribute("Piece") or ""]
			if d then
				local shorter = true
				for _, b in members do
					if b ~= a and b.e.def.height >= d.height - 1e-6 then
						shorter = false
					end
				end
				if shorter then
					trims[k] = math.max(trims[k], Shared.FREE_END)
					-- (2026-12-03 sweep 3) beside stairs the stairs' side stood flush with this end: it stops further short
					-- (not out like a free end - the joint's post stands there)
					for _, s in reg:near(a.v, 10) do
						local dd = s.cf.Position - a.v
						if s.def.cat == "stairs" and math.abs(dd.Y) < 2 and Vector3.new(dd.X, 0, dd.Z).Magnitude < 8.7 then
							trims[k] = math.max(trims[k], 0.12)
						end
					end
				end
			end
		end
	end
	return trims[1], trims[2]
end

local function faceMeet(v, ua, ma, ub, mb, depth)
	local rhs = (mb - ma) * depth
	local a, b, c, d = ua.X, -ub.X, ua.Z, -ub.Z
	local det = a * d - b * c
	if math.abs(det) < 1e-6 then
		return nil
	end
	local s = (rhs.X * d - b * rhs.Z) / det
	return v + ua * s + ma * depth
end

local function hull(points)
	local pts = {}
	for _, p in points do
		local dup = false
		for _, q in pts do
			if math.abs(p[1] - q[1]) < 1e-4 and math.abs(p[2] - q[2]) < 1e-4 then
				dup = true
				break
			end
		end
		if not dup then
			table.insert(pts, { p[1], p[2] })
		end
	end
	if #pts < 3 then
		return pts
	end
	table.sort(pts, function(a, b)
		return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2])
	end)
	local function cross(o, a, b)
		return (a[1] - o[1]) * (b[2] - o[2]) - (a[2] - o[2]) * (b[1] - o[1])
	end
	-- a corner less than 0.025 off the straight line is dropped: it only made sliver wedges that z-fight
	local function flat(o, a, p)
		local dx, dz = p[1] - o[1], p[2] - o[2]
		return cross(o, a, p) <= 0.025 * math.sqrt(dx * dx + dz * dz)
	end
	local lower, upper = {}, {}
	for _, p in pts do
		while #lower >= 2 and flat(lower[#lower - 1], lower[#lower], p) do
			table.remove(lower)
		end
		table.insert(lower, p)
	end
	for i = #pts, 1, -1 do
		local p = pts[i]
		while #upper >= 2 and flat(upper[#upper - 1], upper[#upper], p) do
			table.remove(upper)
		end
		table.insert(upper, p)
	end
	table.remove(lower)
	table.remove(upper)
	for _, p in upper do
		table.insert(lower, p)
	end
	return lower
end

local fillEndsAt

local PROUD, PROUD_IN, PROUD_BASE = 0.08, 1.28, 0
local CAP_UP, TOP_CLEAR, MORTAR_TOP = 0.05, 0.06, 0.11

local function jointMembers(reg, v)
	local walls = jointAt(reg, v)
	local members = {}
	for _, a in walls do
		local inset = 0
		if a.e.def.mat == "stone" then
			inset = math.abs(Shared.stoneIn(reg, a.e.def, Shared.pivot(a.e.def, a.e.cf, a.e.rot)))
		end
		table.insert(members, {
			v = a.v + a.m * inset, u = a.u, m = a.m, h = a.e.def.height, mat = a.e.def.mat, key = a.e,
			trim = endTrim(walls, a), lift = Shared.wallLift(a.e.cf), flat = true,
		})
	end
	for _, f in fillEndsAt(reg, v) do
		table.insert(members, f)
	end
	return members
end

local function deckCorners(e)
	local d = e.def
	if d.shape == "tri" then
		local out = {}
		for _, c in TRI_CORNERS do
			table.insert(out, e.cf:PointToWorldSpace(c))
		end
		return out
	end
	local p = Shared.pivot(d, e.cf, e.rot)
	if d.cat == "roof" then
		return { p:PointToWorldSpace(Vector3.new(-6, 0, -6)), p:PointToWorldSpace(Vector3.new(6, 0, -6)) }
	end
	return {
		p:PointToWorldSpace(Vector3.new(-6, 0, -6)), p:PointToWorldSpace(Vector3.new(6, 0, -6)),
		p:PointToWorldSpace(Vector3.new(6, 0, 6)), p:PointToWorldSpace(Vector3.new(-6, 0, 6)),
	}
end
Shared.deckCorners = deckCorners

local function coveredAt(reg, p)
	for _, e in reg:near(p, 9) do
		local cat = e.def.cat
		if cat == "floor" or cat == "roof" then
			for _, c in deckCorners(e) do
				if (c - p).Magnitude < TOL then
					return true
				end
			end
		end
	end
	return false
end
-- (2026-12-02 sweep 3) a deck only covers a corner's walls when it lies over them: a ceiling in the next cell (or a
-- triangle ceiling off its side) shares the corner, and the post was lowered under it with the walls' tops in the open
local function deckOver(e, members, any)
	if not members then
		return true
	end
	local poly
	if e.def.shape == "tri" then
		poly = deckCorners(e)
	else
		local p = Shared.pivot(e.def, e.cf, e.rot)
		poly = {
			p:PointToWorldSpace(Vector3.new(-6, 0, -6)), p:PointToWorldSpace(Vector3.new(6, 0, -6)),
			p:PointToWorldSpace(Vector3.new(6, 0, 6)), p:PointToWorldSpace(Vector3.new(-6, 0, 6)),
		}
	end
	for _, a in members do
		local q = a.v + a.u * 0.6 + a.m * 0.55
		local sgn, inside = 0, true
		for i = 1, #poly do
			local p1, p2 = poly[i], poly[i % #poly + 1]
			local c = (p2.X - p1.X) * (q.Z - p1.Z) - (p2.Z - p1.Z) * (q.X - p1.X)
			if math.abs(c) > 1e-3 then
				local s = c > 0 and 1 or -1
				if sgn == 0 then
					sgn = s
				elseif s ~= sgn then
					inside = false
				end
			end
		end
		-- (a corner where only one side's room has a ceiling: the post dropped under it and the open walls' tops and
		-- ends showed above - every wall must be under it, unless any is asked)
		if any and inside then
			return true
		elseif not any and not inside then
			return false
		end
	end
	return not any
end

-- (a ceiling wins over a roof built on top of it - 2026-12-02)
local function coveringDeck(reg, p, members, any)
	local roof
	for _, e in reg:near(p, 9) do
		local cat = e.def.cat
		if (cat == "floor" or cat == "roof") and deckOver(e, members, any) then
			for _, c in deckCorners(e) do
				if (c - p).Magnitude < TOL then
					if cat == "floor" then
						return e
					end
					roof = roof or e
				end
			end
		end
	end
	return roof
end

-- (2026-12-03, user video: on an outside corner where a square room's wall met a triangle room's wall, each wall
-- had its own ceiling over it but no single ceiling covered both - the post was treated as half open and its cap
-- stood 0.11 above the planks) a ceiling over every wall, one or several, covers the corner
local function ceilingOver(reg, p, members)
	local e = coveringDeck(reg, p, members)
	if e and e.def.cat == "floor" then
		return e
	end
	local first
	for _, a in members do
		local d = coveringDeck(reg, p, { a })
		if not (d and d.def.cat == "floor") then
			return nil
		end
		first = first or d
	end
	return first
end

local function memberTop(a)
	return a.h + (a.lift or 0) - (a.mat == "stone" and 0.035 or 0)
end

-- (2026-12-05, user screenshots: "look how the connecters glitch ontop of the ceiling") a corner where a ceiling covers
-- some of the walls only (an opening, stairs' hole or open room beside it): the post's cap stood 0.06 above the
-- ceiling's planks to cover the open walls' tops - a block on the floor upstairs. The ceilings' top parts (planks /
-- stones) round the corner, where they really are, as squares in plan, and the lowest top among them: the cap stays
-- under them and rises only beside them (jointPosts)
local function deckTops(reg, p)
	local rects, low = {}, math.huge
	for _, e in reg:near(p, 9) do
		local near = false
		if e.def.cat == "floor" and e.model then
			for _, c in deckCorners(e) do
				if (c - p).Magnitude < TOL then
					near = true
				end
			end
		end
		if near then
			for _, q in e.model:GetDescendants() do
				if q:IsA("BasePart") and q.Transparency < 1 and q.Name ~= "Collider" and math.abs(q.CFrame.UpVector.Y) > 0.999 then
					local cf, s = q.CFrame, q.Size
					-- (UPDATE 150, user video 09_35_44: "this connecter ontop bug is back") a merged slab is one part over two
					-- plank heights - TopDip (template attribute) is how far its lower planks sit under its top
					local t = cf.Y + s.Y / 2 - (q:GetAttribute("TopDip") or 0)
					if t - p.Y > -0.1 and t - p.Y < 0.25 then
						low = math.min(low, t)
						local r = {}
						for _, k in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
							local w = cf:PointToWorldSpace(Vector3.new(k[1] * s.X / 2, 0, k[2] * s.Z / 2))
							table.insert(r, { w.X, w.Z })
						end
						table.insert(rects, r)
					end
				end
			end
		end
	end
	return { rects = rects, low = low }
end

-- (the part of a convex outline outside a square: up to four convex pieces, none overlapping)
local function clipHalf(poly, a, b, keepLeft)
	local out = {}
	local function side(p)
		local c = (b[1] - a[1]) * (p[2] - a[2]) - (b[2] - a[2]) * (p[1] - a[1])
		return keepLeft and c or -c
	end
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		local sp, sq = side(p), side(q)
		if sp >= 0 then
			table.insert(out, p)
		end
		if (sp >= 0) ~= (sq >= 0) then
			local t = sp / (sp - sq)
			table.insert(out, { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t })
		end
	end
	return out
end
local function polyArea(poly)
	local a = 0
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		a += p[1] * q[2] - q[1] * p[2]
	end
	return a / 2
end
local function outsideOf(poly, rect)
	-- (the square's corners counter-clockwise: inside is left of each edge)
	if polyArea(rect) < 0 then
		rect = { rect[4], rect[3], rect[2], rect[1] }
	end
	local pieces, rest = {}, poly
	for i = 1, 4 do
		local a, b = rect[i], rect[i % 4 + 1]
		local piece = clipHalf(rest, a, b, false)
		if #piece >= 3 and math.abs(polyArea(piece)) > 1e-4 then
			table.insert(pieces, piece)
		end
		rest = clipHalf(rest, a, b, true)
		if #rest < 3 then
			break
		end
	end
	return pieces
end

local function topsOverlap(enders)
	for i = 1, #enders do
		for j = i + 1, #enders do
			local a, b = enders[i], enders[j]
			if a.flat and b.flat and a.u:Dot(b.u) > -0.999 then
				return true
			end
		end
	end
	return false
end

local function straightPair(tall)
	if #tall ~= 2 then
		return false
	end
	local a, b = tall[1], tall[2]
	return a.u:Dot(b.u) < -0.999 and a.m:Dot(b.m) > 0.999
end

local function bandPlan(reg, members)
	local v0 = members[1].v
	local heights, seen = {}, {}
	for _, a in members do
		if not seen[a.h] then
			seen[a.h] = true
			table.insert(heights, a.h)
		end
	end
	table.sort(heights)
	local plan = {}
	for _, h in heights do
		local tall, enders = {}, {}
		for _, a in members do
			if a.h >= h - 1e-6 then
				table.insert(tall, a)
				if math.abs(a.h - h) < 1e-6 then
					table.insert(enders, a)
				end
			end
		end
		local top, capFrom, covers
		if #tall >= 2 then
			-- (2026-12-02: only a ceiling hides the wall tops at a corner - under a roof's eave the tops showed above the
			-- lowered post and flickered, so there the post caps them like an open corner)
			-- (2026-12-02: also a shorter wall ending against a taller one - its top's end met the taller wall's face)
			if (topsOverlap(enders) or #enders < #tall) and not ceilingOver(reg, v0 + Vector3.new(0, h, 0), tall) then
				top = -math.huge
				for _, a in enders do
					top = math.max(top, memberTop(a))
				end
				top += CAP_UP
				-- a ceiling over some of these walls only: the cap reaches up clear of its top (0.06 above it), the post's
				-- body ending where it would anyway (raised whole, its top met the stone walls' tops)
				if (coveringDeck(reg, v0 + Vector3.new(0, h, 0), tall, true) or { def = {} }).def.cat == "floor" and top < h + 0.11 then
					capFrom = top - CAP
					covers = deckTops(reg, v0 + Vector3.new(0, h, 0))
					-- (2026-12-06, user screenshots: "the connectors show from on top of ceiling" at a stairs' hole) the pieces
					-- beside the planks ended 0.06 ABOVE them - a dark block on the floor upstairs at the hole's corner. Now
					-- level with the planks (a hair under the lowest), still over the open walls' tops (wall top + CAP_UP
					-- needed only 0.01 more than them); no planks found: as before
					local flush = covers.low < math.huge and covers.low - v0.Y - 0.005
					if flush and flush > top - CAP_UP + 0.01 then
						top = flush
					else
						top = h + 0.11
					end
				end
			else
				top = math.huge
				for _, a in enders do
					top = math.min(top, memberTop(a))
				end
				top -= TOP_CLEAR
				if math.abs(top - (h - MORTAR_TOP)) < 0.04 then
					top = h - MORTAR_TOP - 0.04
				end
			end
		end
		table.insert(plan, { h = h, tall = tall, top = top, capFrom = capFrom, covers = covers })
	end
	return plan
end

local function stackTop(reg, v)
	local members = jointMembers(reg, v)
	if #members < 2 then
		return nil
	end
	local top
	for _, band in bandPlan(reg, members) do
		if band.top then
			top = band.top
		end
	end
	return top
end

-- walls (and the windows in them) under a raised platform sit a little lower, so their tops end inside the deck
Shared.PLATFORM_DROP = 0.1
Shared.CEILING_DROP = 0.17
Shared.FREE_END = 0.06
-- (2026-12-02) a free end at a corner of a stairs' square: 0.06 short it stood exactly on one of the stairs' front
-- faces (they step from 5.5 to 5.92 out, flicker) - there it reaches 0.09 past the edge instead, over all of them
Shared.FREE_END_STAIRS = -0.09
-- corner posts that stick out past the walls stop under the platform's edge trims
Shared.PLATFORM_POST_TOP = 9.05
Shared.CEILING_POST_TOP = 9.72
Shared.CEILING_POST_TOP_STONE = 9.88
-- stone walls are thicker: under a platform they sit this much further in, behind the edge trims
Shared.PLATFORM_STONE_IN = 0.05
-- (2026-12-02 sweep 3) a platform with a ceiling or roof built on it hides its own deck, trims and pillars (the server's
-- shareMahmoud): the walls under it are then just walls under that ceiling / roof - lowered for a platform, their
-- ends showed above the short corner post, under the roof
local function platformCovered(reg, m)
	return reg:find(m.cf.Position + Vector3.new(0, H, 0), function(o)
		return o.def.cat == "floor" or o.def.cat == "roof"
	end) ~= nil
end
Shared.platformCovered = platformCovered

function Shared.underPlatform(reg, p)
	for _, m in reg:near(p, 10) do
		if isMahmoud(m) then
			local o = m.cf:PointToObjectSpace(p)
			if math.abs(o.Y) < 0.5 and math.abs(o.X) < 6 and math.abs(o.Z) < 6 and not platformCovered(reg, m) then
				return m
			end
		end
	end
	return nil
end

-- (2026-12-03, user: "close it from outside") a full wall under a ceiling with another wall standing straight on it:
-- lowered the whole CEILING_DROP it left a 0.13 (wood) - 0.17 (stone) slot under the wall above, outside. It drops only
-- as far as makes its top meet that wall's foot (its frame / stones) - its top still ends inside the ceiling's planks.
-- (template tops / feet of the visible frame: wood beam 10.0 / -0.04, stone stones 9.965 / -0.005)
Shared.WALL_TOP = { wood = 10, stone = 9.965, metal = 10 }
Shared.WALL_FOOT = { wood = -0.04, stone = -0.005, metal = -0.04 } -- (metal: its steel frame, as wood's beam)
function Shared.wallOnTop(reg, p)
	local me, above
	for _, o in reg:near(p, 3) do
		if o.def.cat == "wall" and (o.cf.Position - p).Magnitude < 0.05 then
			me = o
		end
	end
	if not me or (me.def.height or H) < H - 0.01 then
		return nil
	end
	for _, o in reg:near(p + UP, 3) do
		if o.def.cat == "wall" and (o.cf.Position - (p + UP)).Magnitude < 0.05 then
			above = o
		end
	end
	if not above then
		return nil
	end
	return math.max(0, (Shared.WALL_TOP[me.def.mat] or H) - (H + (Shared.WALL_FOOT[above.def.mat] or 0)))
end

function Shared.platformDrop(reg, p)
	if Shared.underPlatform(reg, p) then
		return Shared.PLATFORM_DROP
	end
	if not Shared.deckAbove(reg, p) then
		-- (2026-12-04, user video: "a wall and ceiling and 2 walls up look how bugged it is") with no ceiling over it
		-- (one built out beside it, or none) a wall with another standing straight on it overlapped that wall's foot
		-- 0.04 (wood) - its top edge showed as a light ledge at the seam: its top meets that foot there too
		return Shared.wallOnTop(reg, p) or 0
	end
	return Shared.wallOnTop(reg, p) or Shared.CEILING_DROP
end

-- a square ceiling whose deck covers the top of a wall standing at p
function Shared.deckAbove(reg, p)
	local q = p + UP
	for _, m in reg:near(q, 10) do
		-- (2026-12-02: triangle ceilings too - walls under them stood flush with their frame and planks)
		if m.def.cat == "floor" and math.abs(m.cf:PointToObjectSpace(q).Y) < 1 then
			local inside = true
			for _, eg in Shared.edges(m.def, m.cf) do
				if (q - eg.mid):Dot(eg.n) > -0.05 then
					inside = false
				end
			end
			if inside then
				return m
			end
		end
	end
	return nil
end

-- stone walls are thicker than wood: under a ceiling or a raised platform they move in, behind the deck's edge
function Shared.stoneIn(reg, d, base)
	if d.mat ~= "stone" then
		return 0
	end
	local deck = Shared.underPlatform(reg, base.Position) or Shared.deckAbove(reg, base.Position)
	if not deck then
		return 0
	end
	return base:PointToObjectSpace(deck.cf.Position).Z > 0 and Shared.PLATFORM_STONE_IN or -Shared.PLATFORM_STONE_IN
end

function Shared.jointPosts(reg, v)
	local members = jointMembers(reg, v)
	local owners, had = {}, {}
	for _, a in members do
		if a.key.model and not had[a.key.model] then
			had[a.key.model] = true
			table.insert(owners, a.key.model)
		end
	end
	if #members < 2 then
		return {}, owners
	end
	local v0 = members[1].v
	local function inWall(p, tall)
		for _, m in tall do
			local d = p - m.v
			local along, depth = d:Dot(m.u), d:Dot(m.m)
			if along > m.trim + 0.02 and along < 12 and depth > 0.02 and depth < 1.18 then
				return true
			end
		end
		return false
	end
	local bands = {}
	local bottom = POST_BOT
	-- the stack below: a full storey down, or (2026-12-02) a half / low wall's top - a roof's gables start there, and
	-- their post must sit on that wall's post, not overlap it
	local onStack = false
	for _, dh in { H, 5, 3.2 } do
		local below = stackTop(reg, v - Vector3.new(0, dh, 0))
		if below then
			bottom = math.max(POST_BOT, below - dh)
			onStack = true
			break
		end
	end
	-- (2026-12-02) walls all lowered under a raised platform or ceiling reach under the foundation's top: there the
	-- post goes down with them and stands proud from its foot, or the walls' faces met flush at the corner's foot and
	-- flickered
	local sunk = not onStack and #members > 0
	local sink = 0
	for _, a in members do
		local dr = Shared.platformDrop(reg, a.v + a.u * 6 + a.m * 0.55)
		if dr <= 0 then
			sunk = false
			break
		end
		sink = math.max(sink, dr)
	end
	if sunk then
		bottom = POST_BOT - sink
	end
	for _, band in bandPlan(reg, members) do
		local h, tall, top = band.h, band.tall, band.top
		if not top then
			bottom = h
			continue
		end
		local dropped = #tall > 0
		for _, a in tall do
			if not Shared.underPlatform(reg, a.v + a.u * 6 + a.m * 0.55) then
				dropped = false
				break
			end
		end
		if dropped then
			top = math.min(top, tall[1].v.Y - v0.Y + (straightPair(tall) and H - Shared.PLATFORM_DROP or Shared.PLATFORM_POST_TOP))
		elseif not straightPair(tall) and ceilingOver(reg, Vector3.new(v.X, tall[1].v.Y + H, v.Z), tall) then
			-- posts that stick out past the walls stop just under a ceiling's planks (they still cover its beam); under
			-- stone they reach up into the stones (past the lowered walls' tops, whose ends showed between the stones)
			local deck = ceilingOver(reg, Vector3.new(v.X, tall[1].v.Y + H, v.Z), tall)
			top = math.min(top, tall[1].v.Y - v0.Y + (deck.def.mat == "stone" and Shared.CEILING_POST_TOP_STONE or Shared.CEILING_POST_TOP))
		end
		local full, cap, proud = {}, {}, {}
		local stone = false
		local tier = 1 -- (the joint's posts in the highest tier among its walls)
		for _, a in tall do
			stone = stone or a.mat == "stone"
			tier = math.max(tier, Shared.Tier[a.mat] or 1)
			for _, g in {
				{ a.trim, FACE_OUT, FACE_IN, true, true },
				{ a.trim + CAP_REACH, FACE_OUT, FACE_IN, false, true },
				{ a.trim + GRIP, GRIP_OUT, GRIP_IN, true, false },
			} do
				for j = 2, 3 do
					local p = a.v + a.u * g[1] + a.m * g[j]
					if g[4] then
						table.insert(full, { p.X, p.Z })
					end
					if g[5] then
						table.insert(cap, { p.X, p.Z })
					end
				end
			end
		end
		if not straightPair(tall) then
			for _, a in tall do
				for _, dd in { -PROUD, PROUD_IN } do
					local p = a.v + a.u * (a.trim - PROUD) + a.m * dd
					table.insert(proud, { p.X, p.Z })
				end
			end
			-- and over the square where two walls cross, so their tops never show side by side
			for _, a in tall do
				for _, b in tall do
					if a.key ~= b.key and a.m:Dot(b.u) > 0.01 and b.m:Dot(a.u) > 0.01 then
						local p = faceMeet(v0, a.u, a.m, b.u, b.m, PROUD_IN)
						-- (2.5 -> 2.8 2026-12-02: a triangle's 60-degree corner crosses 2.56 out)
						if p and (p - v0).Magnitude <= 2.8 then
							table.insert(proud, { p.X, p.Z })
						end
					end
				end
			end
		end
		for _, a in tall do
			for _, b in tall do
				if a.key ~= b.key and a.m:Dot(b.u) < -0.01 and b.m:Dot(a.u) < -0.01 then
					local p = faceMeet(v0, a.u, a.m, b.u, b.m, FACE_IN)
					if p and (p - v0).Magnitude <= MITER_MAX and not inWall(p, tall) then
						table.insert(full, { p.X, p.Z })
						table.insert(cap, { p.X, p.Z })
					end
				end
			end
		end
		if top <= bottom + CAP + 0.01 then
			bottom = top
			continue
		end
		local mat = Shared.TierName[tier]
		if #proud > 0 and bottom < PROUD_BASE - 1e-6 and not sunk then
			table.insert(bands, { poly = hull(full), y0 = v0.Y + bottom, y1 = v0.Y + PROUD_BASE, mat = mat })
			bottom = PROUD_BASE
		end
		local fullP, capP = table.clone(full), table.clone(cap)
		for _, p in proud do
			table.insert(fullP, p)
			table.insert(capP, p)
		end
		local capFrom = band.capFrom and top == band.top and band.capFrom or top - CAP
		table.insert(bands, { poly = hull(fullP), y0 = v0.Y + bottom, y1 = v0.Y + capFrom, mat = mat })
		local covers = top == band.top and band.covers
		if covers and #covers.rects > 0 then
			-- (2026-12-05) under the ceiling the cap ends 0.06 below its planks; it rises to its full height only beside
			-- them, over the open walls' tops (see deckTops)
			local low = math.clamp(covers.low - TOP_CLEAR - v0.Y, capFrom, top)
			if low > capFrom + 0.01 then
				table.insert(bands, { poly = hull(capP), y0 = v0.Y + capFrom, y1 = v0.Y + low, mat = mat })
			end
			local pieces = { hull(capP) }
			for _, r in covers.rects do
				local left = {}
				for _, piece in pieces do
					for _, q in outsideOf(piece, r) do
						table.insert(left, q)
					end
				end
				pieces = left
			end
			for _, piece in pieces do
				local q = hull(piece)
				if #q >= 3 and math.abs(polyArea(q)) > 0.002 then
					table.insert(bands, { poly = q, y0 = v0.Y + low, y1 = v0.Y + top, mat = mat })
				end
			end
		else
			table.insert(bands, { poly = hull(capP), y0 = v0.Y + capFrom, y1 = v0.Y + top, mat = mat })
		end
		bottom = top
	end
	return bands, owners
end

local UP_AXIS = Vector3.yAxis
local POST_ROLES = { wood = "Beam", stone = "StoneB", metal = "Steel" }

local function postPart(parent, class, role, cf, size)
	local r = Shared.Roles[role]
	local p = Instance.new(class)
	p.Name = "Post"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = r.material
	p.MaterialVariant = r.variant or ""
	p.Color = r.color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
end

local function rightWedge(parent, role, r, p, q, y0, y1)
	local ry = Vector3.new(q.X - r.X, 0, q.Z - r.Z)
	local rz = Vector3.new(r.X - p.X, 0, r.Z - p.Z)
	local a, b = ry.Magnitude, rz.Magnitude
	if a < 0.002 or b < 0.002 then
		return
	end
	local vy = ry / a
	local vx = vy:Cross(rz / b).Unit
	local vz = vx:Cross(vy)
	local c = Vector3.new((p.X + q.X) / 2, (y0 + y1) / 2, (p.Z + q.Z) / 2)
	postPart(parent, "WedgePart", role, CFrame.fromMatrix(c, vx, vy, vz), Vector3.new(y1 - y0, a, b))
end

local function prismBand(parent, band)
	local role = POST_ROLES[band.mat]
	local poly = {}
	for _, p in band.poly do
		table.insert(poly, Vector3.new(p[1], 0, p[2]))
	end
	local n = #poly
	if n < 3 then
		return
	end
	if n == 4 then
		local square = true
		for i = 1, 4 do
			local e1 = poly[i % 4 + 1] - poly[i]
			local e2 = poly[(i + 1) % 4 + 1] - poly[i % 4 + 1]
			if math.abs(e1.Unit:Dot(e2.Unit)) > 1e-3 then
				square = false
			end
		end
		if square then
			local e1, e2 = poly[2] - poly[1], poly[3] - poly[2]
			local c = (poly[1] + poly[3]) / 2 + Vector3.new(0, (band.y0 + band.y1) / 2, 0)
			local vx = e1.Unit
			postPart(parent, "Part", role, CFrame.fromMatrix(c, vx, UP_AXIS, vx:Cross(UP_AXIS)),
				Vector3.new(e1.Magnitude, band.y1 - band.y0, e2.Magnitude))
			return
		end
	end
	for i = 2, n - 1 do
		local tri = { poly[1], poly[i], poly[i + 1] }
		local best, bi = -1, 1
		for k = 1, 3 do
			local l = (tri[k % 3 + 1] - tri[k]).Magnitude
			if l > best then
				best, bi = l, k
			end
		end
		local p1, p2, o = tri[bi], tri[bi % 3 + 1], tri[(bi + 1) % 3 + 1]
		local base = p2 - p1
		local f = p1 + base * ((o - p1):Dot(base) / base:Dot(base))
		rightWedge(parent, role, f, p1, o, band.y0, band.y1)
		rightWedge(parent, role, f, p2, o, band.y0, band.y1)
	end
end

function Shared.makeJoint(v, bands, signature)
	local joint = Instance.new("Model")
	joint.Name = "Joint"
	joint:SetAttribute("Joint", true)
	joint:SetAttribute("V", v)
	joint:SetAttribute("Sig", signature)
	for _, b in bands do
		prismBand(joint, b)
	end
	return joint
end

local ROOF_LINKS = {
	CFrame.new(12, 0, 0),
	CFrame.new(-12, 0, 0),
	CFrame.new(0, 0, 12) * CFrame.Angles(0, math.pi, 0),
	CFrame.new(0, 6, 12),
	CFrame.new(0, -6, -12),
}
local ROOF_CHAIN = 2
-- (lift 0.1 -> 0.15 2026-12-02: a stone roof beside a wooden one - their surfaces differ ~0.05, the 0.1 step left
-- them nearly flush and flickering)
local ROOF_LIFT, ROOF_SHIFT = 0.15, 0.02
local GABLE_RAISE = 0.45
local FILL_ENDS = {
	Back = { 5.7, 5.7 },
	Side = { -0.03 + GABLE_RAISE, 5.97 + GABLE_RAISE },
	Tall = { 5.97 + GABLE_RAISE, 11.97 + GABLE_RAISE },
}

local function samePlace(a, b)
	return (a.Position - b.Position).Magnitude < TOL and a.LookVector:Dot(b.LookVector) > 0.999
end

local function roofWallHeight(w)
	local d = w.def
	if d.cat == "wall" and (d.height == H or d.height == HALF) then
		return d.height
	end
	return nil
end

local function storeyRoof(reg, cf)
	for _, w in reg:near(cf.Position, 20) do
		local wh = roofWallHeight(w)
		if wh and math.abs(w.cf.Y + wh - cf.Y) < 0.1 then
			return true
		end
	end
	return false
end

function Shared.roofLinks(reg, roof)
	local p = Shared.pivot(roof.def, roof.cf, roof.rot)
	local storey = storeyRoof(reg, p)
	local out = {}
	for i, link in ROOF_LINKS do
		if i <= 3 or storey then
			table.insert(out, p * link)
		end
	end
	return out
end

function Shared.roofSupported(reg, d, pivot, self)
	local function based(p)
		return walledBelow(reg, d, p) or ceilingSupported(reg, d, p)
	end
	if based(pivot) then
		return true
	end
	local seen = {}
	local frontier = { pivot }
	for _ = 1, ROOF_CHAIN do
		local nextF = {}
		for _, p in frontier do
			for _, r in reg:near(p.Position, 20) do
				if r.def.cat == "roof" and r.model ~= self and not seen[r] then
					local rp = Shared.pivot(r.def, r.cf, r.rot)
					local linked = false
					for _, link in ROOF_LINKS do
						if samePlace(p * link, rp) then
							linked = true
							break
						end
					end
					if linked then
						seen[r] = true
						if based(rp) then
							return true
						end
						table.insert(nextF, rp)
					end
				end
			end
		end
		frontier = nextF
	end
	return false
end

function Shared.roofSkin(pivot)
	local k = math.floor(pivot.Position:Dot(pivot.RightVector) / 12 + 0.5)
		+ math.floor(pivot.Position:Dot(pivot.LookVector) / 12 + 0.5)
	local odd = k % 2
	return ROOF_LIFT * odd, ROOF_SHIFT * odd
end

function Shared.roofFills(reg, roof)
	local pivot = Shared.pivot(roof.def, roof.cf, roof.rot)
	local upslope = pivot:VectorToWorldSpace(Vector3.zAxis)
	local highMid = pivot:PointToWorldSpace(Vector3.new(0, 0, 6))
	local out = {}
	for _, w in reg:near(roof.cf.Position - UP, 9) do
		local wh = roofWallHeight(w)
		local lift = wh and roof.cf.Y - (w.cf.Y + wh) or 99
		local raised = math.abs(lift - 6) < 0.1
		if math.abs(lift) < 0.1 or raised then
			local rise = Vector3.new(0, wh, 0)
			local top = w.cf + rise
			local inside = pivot:PointToObjectSpace(top.Position)
			local edge = pivot:PointToObjectSpace(wallEdge(w.cf) + rise)
			-- a wall already stands in this gable's slot (built up on top of this wall): no fill
			if reg:find(top.Position, function(o)
				return o.def.cat == "wall" and (o.cf.Position - top.Position).Magnitude < 0.2
			end) then
				continue
			end
			local mat = Shared.MatPrefix[w.def.mat] or "Wood"
			if math.abs(inside.X) <= 6.01 and math.abs(inside.Z) <= 6.01 then
				if math.abs(edge.Z - 6) < 0.1 and math.abs(edge.X) < 0.1 then
					local ridge = false
					for _, r in reg:near(roof.cf.Position, 20) do
						if r.def.cat == "roof" and r.model ~= roof.model then
							local p2 = Shared.pivot(r.def, r.cf, r.rot)
							if (p2:PointToWorldSpace(Vector3.new(0, 0, 6)) - highMid).Magnitude < TOL then
								ridge = true
							end
						end
					end
					if not ridge and not raised then
						table.insert(out, { id = mat .. "GableBack", cf = top, wall = w })
					end
				elseif math.abs(math.abs(edge.X) - 6) < 0.1 and math.abs(edge.Z) < 0.1 then
					-- two roofs side by side over this wall: only one of them makes the fill (two copies z-fight)
					local twin = false
					for _, r in reg:near(roof.cf.Position, 20) do
						if r.def.cat == "roof" and r.model ~= roof.model and math.abs(r.cf.Y - roof.cf.Y) < 0.1 then
							local e2 = Shared.pivot(r.def, r.cf, r.rot):PointToObjectSpace(wallEdge(w.cf) + rise)
							local a, b = r.cf.Position, roof.cf.Position
							if math.abs(math.abs(e2.X) - 6) < 0.1 and math.abs(e2.Z) < 0.1
								and (a.X < b.X - 0.01 or (math.abs(a.X - b.X) <= 0.01 and a.Z < b.Z)) then
								twin = true
							end
						end
					end
					if twin then
						continue
					end
					local cf = top
					if top.RightVector:Dot(upslope) < 0 then
						cf = top * CFrame.Angles(0, math.pi, 0)
					end
					table.insert(out, { id = mat .. (raised and "GableTall" or "GableSide"), cf = cf, wall = w })
				end
			end
		end
	end
	return out
end

fillEndsAt = function(reg, v)
	local out = {}
	local seen = {}
	for _, r in reg:near(v, 22) do
		if r.def.cat == "roof" then
			for _, f in Shared.roofFills(reg, r) do
				local kind = Shared.Fills[f.id].kind
				local highPt = f.cf * Vector3.new(6, 0, 0)
				for _, en in wallEnds(f.wall) do
					local tv = en.v + Vector3.new(0, f.wall.def.height, 0)
					if (tv - v).Magnitude < TOL and not seen[f.wall] then
						seen[f.wall] = true
						local h = (tv - highPt).Magnitude < 3 and FILL_ENDS[kind][2] or FILL_ENDS[kind][1]
						if h > 0.5 then
							table.insert(out, { v = tv, u = en.u, m = en.m, h = h, mat = f.wall.def.mat, key = f.wall, trim = 0 })
						end
					end
				end
			end
		end
	end
	return out
end

function Shared.fillColliders(kind)
	if kind == "Side" then
		return { wedge(CFrame.new(0, 3, 0) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(1, 6, G)) }
	end
	if kind == "Tall" then
		return {
			block(CFrame.new(0, 3, 0), Vector3.new(G, 6, 1)),
			wedge(CFrame.new(0, 9, 0) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(1, 6, G)),
		}
	end
	return { block(CFrame.new(0, 2.85, 0), Vector3.new(G, 5.7, 1)) }
end

Shared.STABLE_MIN = 0.3
Shared.COLLAPSE = 0.1
local STOREY_KEEP = 0.8
local RAFT_STAB, RAFT_OUT = 1, 0.5 -- (the raft's own 3 x 2 cells; kept per cell built out past them - sharp)
Shared.RAFT_MIN = 0.2 -- (a raft platform under this can't be built: 2 cells out at most)
local STAIR_KEEP = 0.65
local OVERHANG_KEEP = 0.5
local ROOF_LINK_KEEP = 0.6
local ONE_WALL = 0.6

local function attrStability(e)
	local v = e.model and e.model:GetAttribute("Stability")
	return typeof(v) == "number" and v or 1
end

local function wallTerm(reg, d, cf, getS, self)
	local a, b, n = 0, 0, 0
	for _, eg in Shared.edges(d, cf) do
		local w = wallTopUnder(reg, eg.mid, eg.n, d.cat == "roof")
		if not w and d.cat == "floor" then
			w = platformEdge(reg, eg.mid)
		end
		if w and w.model ~= self then
			local v = getS(w)
			n += 1
			if v > a then
				a, b = v, a
			elseif v > b then
				b = v
			end
		end
	end
	local m = reg:find(cf.Position - UP, isMahmoud)
	local held = (m and m.model ~= self) and getS(m) or 0
	if n == 0 then
		return held
	elseif n == 1 then
		return math.max(held, a * ONE_WALL)
	end
	return math.max(held, (a + b) / 2)
end

local function sideTerm(reg, d, cf, getS, self)
	local best = 0
	for _, eg in Shared.edges(d, cf) do
		for _, e in reg:near(eg.mid, 8) do
			local ec = e.def.cat
			if e.model ~= self and (ec == "floor" or ec == "foundation") and math.abs(e.cf.Y - cf.Y) < 0.1 then
				for _, eg2 in Shared.edges(e.def, e.cf) do
					if (eg2.mid - eg.mid).Magnitude < TOL and eg2.n:Dot(eg.n) < -0.99 then
						best = math.max(best, getS(e))
					end
				end
			end
		end
	end
	return best * OVERHANG_KEEP
end

local function linkTerm(reg, pivot, getS, self)
	local best = 0
	for _, r in reg:near(pivot.Position, 20) do
		if r.def.cat == "roof" and r.model ~= self then
			local rp = Shared.pivot(r.def, r.cf, r.rot)
			for _, link in ROOF_LINKS do
				if samePlace(pivot * link, rp) or samePlace(rp * link, pivot) then
					best = math.max(best, getS(r))
					break
				end
			end
		end
	end
	return best * ROOF_LINK_KEEP
end

function Shared.stabilityAt(reg, d, socket, rot, getS, self)
	getS = getS or attrStability
	local cat = d.cat
	-- (2026-12-04, user image: stairs on a raft platform "Not stable enough (16%)" - "how the one on land works when there
	-- platforms? ... make it better") a raft platform's own percent only limits how far out platforms go (RAFT_OUT /
	-- RAFT_MIN below); what's built on it stands on it as on a platform on land (100%)
	if cat ~= "foundation" then
		local base = getS
		getS = function(e)
			if e.def.cat == "foundation" and e.model and e.model:GetAttribute("Raft") ~= nil then
				return 1
			end
			return base(e)
		end
	end
	if cat == "foundation" then
		-- (2026-12-03, user: "add stability so its limited on the boat") the raft's own 3 x 2 cells (deck + the nets /
		-- logs beside it) are full platforms (user: "this count as a platform so make it 100"); each cell built out
		-- past them holds less (RAFT_OUT), under RAFT_MIN it can't be built
		local raft, _, _, i, j = Shared.raftCellAt(socket.Position)
		if not raft and d.shape == "tri" then
			-- (a triangle on a raft: as a platform in the cell it juts into - one further out than its host. 2026-12-05,
			-- user: "the triangles always have 100 stability" - as its host, beside the deck that was always 100)
			local dx, dz
			raft, _, i, j, dx, dz = Shared.raftTriAt(socket.Position)
			if raft then
				i, j = i + dx, j + dz
			end
		end
		if raft then
			local out = math.max(math.abs(i) - 1, 0) + (j < 0 and -j or j > 1 and j - 1 or 0)
			return RAFT_STAB * RAFT_OUT ^ out
		end
		return 1
	elseif cat == "wall" then
		local pos = socket.Position
		local deck = deckUnderWall(reg, pos)
		local best = 0
		if deck and deck.model ~= self then
			best = getS(deck) * (deck.def.cat == "foundation" and 1 or STOREY_KEEP)
		end
		local below = reg:find(pos - UP, isFullWall)
		if below and below.model ~= self then
			best = math.max(best, getS(below) * STOREY_KEEP)
		end
		return best
	elseif cat == "floor" then
		return math.min(1, wallTerm(reg, d, socket, getS, self) + sideTerm(reg, d, socket, getS, self))
	elseif cat == "roof" then
		local pivot = Shared.pivot(d, socket, rot or 0)
		return math.min(1, wallTerm(reg, d, pivot, getS, self) + linkTerm(reg, pivot, getS, self))
	elseif cat == "stairs" or cat == "mahmoud" then
		local deck = reg:find(socket.Position, isSquareDeck)
		if not deck then
			deck = reg:find(socket.Position - UP, function(e)
				return isMahmoud(e) and e.model ~= self
			end)
		end
		return deck and getS(deck) * STAIR_KEEP or 0
	elseif cat == "door" or cat == "window" then
		local wall = reg:find(socket.Position, function(e)
			return e.def.cat == "wall" and e.def.opening == cat
		end)
		return wall and getS(wall) or 0
	end
	return 1
end

local RANK = { foundation = 0, floor = 1, roof = 2, wall = 3, stairs = 3, mahmoud = 3, door = 4, window = 4 }

Shared.MAH_IN = 5.4
Shared.MahCorners = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }
Shared.MahEdges = { Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0) }

function Shared.mahmoudParts()
	local out = {}
	for i, c in Shared.MahCorners do
		local home = Vector3.new(c[1] * Shared.MAH_IN, 0, c[2] * Shared.MAH_IN)
		table.insert(out, {
			name = "P" .. i,
			home = home,
			collider = block(CFrame.new(home + Vector3.new(0, 4.465, 0)), Vector3.new(1.3, 10.63, 1.3)),
		})
	end
	for i, n in Shared.MahEdges do
		table.insert(out, { name = "T" .. i, home = n * 6 })
	end
	return out
end

-- (2026-12-05) only: just these entries (the build joined to a change - BuildingServer), the rest keep prev's values
-- (they start from 0, as all do in a full run - so pieces only holding each other up still come out at 0)
function Shared.computeStability(reg, only, prev)
	local list = {}
	local inList = only and {} or nil
	local out = {}
	for _, e in only or reg.entries do
		if not only and e.sail ~= nil and sailingAway(e) then
			-- (2026-12-05: a raft that sails - its pieces keep what they had; its neighbours aren't seen from here)
			out[e.model] = prev and prev[e.model] or 0
			continue
		end
		table.insert(list, e)
		if inList then
			inList[e.model] = true
		end
	end
	table.sort(list, function(a, b)
		local ya, yb = a.cf.Y, b.cf.Y
		if math.abs(ya - yb) > 0.5 then
			return ya < yb
		end
		return (RANK[a.def.cat] or 5) < (RANK[b.def.cat] or 5)
	end)
	local function getS(e)
		if inList and not inList[e.model] then
			return prev and prev[e.model] or 0
		end
		return out[e.model] or 0
	end
	for pass = 1, 4 do
		local moved = 0
		for _, e in list do
			local v = Shared.stabilityAt(reg, e.def, e.cf, e.rot, getS, e.model)
			moved = math.max(moved, math.abs(v - (out[e.model] or 0)))
			out[e.model] = v
		end
		if pass > 1 and moved < 1e-3 then
			break
		end
	end
	return out
end

return Shared
