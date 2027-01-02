-- THE HIT: footsteps (ReplicatedStorage.Steps, client). Every kind of ground has its own real recordings, never the same step twice in a row.
-- Steps.mine(material, loud, slow, part)      the player's own feet. part = what he stands on
-- Steps.npc(root, speed)                      somebody else's, heard from where he is. The rifle on him rattles only if he has one (Model `Gun` in the man)
-- Steps.at(position, loud, who)               one foot that is set down right there (PeopleAnim). who = the model it belongs to
-- Steps.shards(position, seconds)             broken glass lies there: feet crunch on it (25 s)
-- A part whose material says something else than what one sees: attribute Step = wood, metal, tile, carpet, concrete, gravel, grass, dirt, sand, snow, water
-- Rain: outside every step gets a little water under it. ReplicatedStorage.Struck hears of every step: (part, "step" or "sneak", position)
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Mix = require(RS:WaitForChild("Mix"))
local City = require(RS:WaitForChild("City"))

local Steps = {}
local Start = require(RS:WaitForChild("Start"))
-- All of them lie in one file. LIST[kind] = { volume, where its 8 different steps begin in the file }, a new one starts every 0.8 s
local LIST = {
	concrete = { 0.50, 0.0 },
	tile = { 0.42, 6.4 },
	wood = { 0.45, 12.8 },
	metal = { 0.42, 19.2 },
	gravel = { 0.40, 25.6 },
	water = { 0.42, 32.0 },
	grass = { 0.62, 38.4 },
	dirt = { 0.65, 44.8 },
	sand = { 0.62, 51.2 },
	snow = { 0.48, 57.6 },
	carpet = { 0.70, 64.0 },
	gear = { 0.60, 70.4 },
}
Steps.LIST = LIST
local Cuts = require(RS:WaitForChild("Cuts"))
for _, d in LIST do -- which of the two files, and where in it
	local file, from = Cuts.find("HitSteps", d[2])
	d[2], d[3] = d[2] - from, Mix.url(file)
end
local TAKES, GRID, LONG = 8, 0.8, 0.6
local M = Enum.Material
local KIND = {
	[M.Concrete] = "concrete", [M.Asphalt] = "concrete", [M.Pavement] = "concrete", [M.Slate] = "concrete", [M.Granite] = "concrete", [M.Rock] = "concrete", [M.Basalt] = "concrete", [M.Limestone] = "concrete",
	[M.Sandstone] = "concrete", [M.Brick] = "concrete", [M.Cobblestone] = "concrete", [M.CrackedLava] = "concrete", [M.Plaster] = "concrete", [M.Cardboard] = "carpet", [M.RoofShingles] = "concrete", [M.ClayRoofTiles] = "tile",
	[M.Marble] = "tile", [M.CeramicTiles] = "tile", [M.Glass] = "tile", [M.Ice] = "tile", [M.Plastic] = "tile", [M.SmoothPlastic] = "tile", [M.Neon] = "tile", [M.ForceField] = "tile",
	[M.Wood] = "wood", [M.WoodPlanks] = "wood",
	[M.Metal] = "metal", [M.DiamondPlate] = "metal", [M.CorrodedMetal] = "metal", [M.Foil] = "metal",
	[M.Grass] = "grass", [M.LeafyGrass] = "grass",
	[M.Ground] = "dirt", [M.Mud] = "dirt", [M.Pebble] = "gravel", [M.Sand] = "sand", [M.Salt] = "snow", [M.Snow] = "snow", [M.Glacier] = "snow", -- salt crunches like hard snow
	[M.Fabric] = "carpet", [M.Carpet] = "carpet", [M.Leather] = "carpet", [M.Rubber] = "carpet",
	[M.Water] = "water",
}
local HARD = { concrete = true, tile = true, metal = true, wood = true } -- here one hears that it is wet
local function kindOf(material, part)
	local own = part and part:GetAttribute("Step")
	return own and LIST[own] and own or KIND[material] or "concrete"
end

local last, pools, stamp = {}, setmetatable({}, { __mode = "k" }), {}
local function sound(parent, kind) -- two for every kind of ground and whoever walks on it: a new step may start before the last one is over
	local mine = pools[parent]
	if not mine then
		mine = {}
		pools[parent] = mine
	end
	local p = mine[kind]
	if not p then
		p = { at = 1 }
		for i = 1, 2 do
			local s = Instance.new("Sound")
			s.Name, s.SoundId, s.SoundGroup = "Step", LIST[kind][3] or "", Mix.G.World
			s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 7, 70
			s.Parent = parent
			p[i] = s
		end
		mine[kind] = p
	end
	p.at = 3 - p.at
	p[p.at] = Start.fresh(p[p.at])
	return p[p.at]
end
local function over(s, mark) -- before the next step of the file begins
	if stamp[s] == mark then
		stamp[s] = nil
		s:Stop()
	end
end
local count = 0
local function play(parent, kind, loud, slow)
	if not LIST[kind] then
		return
	end
	local s = sound(parent, kind)
	local n = math.random(1, TAKES)
	if n == last[kind] then
		n = n % TAKES + 1
	end
	last[kind] = n
	s.Volume = LIST[kind][1] * loud * (0.88 + 0.24 * math.random())
	s.PlaybackSpeed = (0.95 + 0.10 * math.random()) * (slow and 0.86 or 1)
	count += 1
	local mine, long = count, LONG / s.PlaybackSpeed
	stamp[s] = mine
	Start.play(s, LIST[kind][2] + (n - 1) * GRID, long, function()
		task.delay(long, over, s, mine)
	end)
	return s
end

local struck
local function tell(part, how, at) -- things may react to a foot: a loose sheet, a creaking board
	struck = struck or RS:FindFirstChild("Struck")
	if struck and part then
		struck:Fire(part, how, at)
	end
end
local glass = {} -- { position, until }
function Steps.shards(at, seconds)
	table.insert(glass, { at, os.clock() + (seconds or 25) })
	if #glass > 12 then
		table.remove(glass, 1)
	end
end
local function crunch(at) -- is there glass under this foot?
	for i = #glass, 1, -1 do
		if os.clock() > glass[i][2] then
			table.remove(glass, i)
		elseif (glass[i][1] - at).Magnitude < 3.2 then
			return true
		end
	end
	return false
end

function Steps.mine(material, loud, slow, part) -- the player's own feet
	local kind = kindOf(material, part)
	play(SoundService, kind, loud, slow)
	if HARD[kind] and City.wet > 0.05 then
		play(SoundService, "water", loud * 0.24 * City.wet, slow)
	end
	if loud > 0.8 and not slow then -- running with a gun
		play(SoundService, "gear", 0.6)
	end
	if part or #glass > 0 then
		local me = Players.LocalPlayer.Character
		local root = me and me:FindFirstChild("HumanoidRootPart")
		local at = root and root.Position - Vector3.new(0, 3, 0)
		if at then
			tell(part, loud < 0.4 and "sneak" or "step", at)
			if #glass > 0 and crunch(at) then
				Mix.at(nil, "prop_shards", { loud = math.min(1, loud * 1.3) })
			end
		end
	end
end

local rays = RaycastParams.new()
rays.FilterType, rays.IgnoreWater = Enum.RaycastFilterType.Exclude, false
local function ground(from, deep)
	rays.FilterDescendantsInstances = Mix.soft()
	return workspace:Raycast(from, Vector3.new(0, -deep, 0), rays)
end
local function near(at, reach)
	return (workspace.CurrentCamera.CFrame.Position - at).Magnitude < reach
end
function Steps.npc(root, speed) -- somebody else's: heard from where he is
	local run = speed > 12
	if not near(root.Position, run and 95 or 65) then
		return
	end
	local hit = ground(root.Position, 4.5)
	if not hit then
		return
	end
	local kind = kindOf(hit.Material, hit.Instance)
	local loud = run and 1.5 or speed > 6 and 1.05 or 0.8
	local s = play(root, kind, loud)
	if s then
		s.RollOffMaxDistance = run and 95 or 65
	end
	if #glass > 0 and crunch(hit.Position) then
		Mix.at(hit.Position, "prop_shards", { loud = 1.4 })
	end
	local man = root.Parent
	if man and man:FindFirstChild("Gun") then
		play(root, "gear", run and 1.2 or 0.7)
	end
end
function Steps.at(at, loud, who)
	if not near(at, 60) then
		return
	end
	local hit = ground(at + Vector3.new(0, 1, 0), 3)
	local parent = who and (who.PrimaryPart or who:FindFirstChild("HumanoidRootPart"))
	if hit and parent then
		local s = play(parent, kindOf(hit.Material, hit.Instance), loud or 0.8)
		if s then
			s.RollOffMaxDistance = 60
		end
	end
end

task.spawn(function()
	local s = Instance.new("Sound")
	s.SoundId = LIST.concrete[3] or ""
	ContentProvider:PreloadAsync({ s })
end)

return Steps
