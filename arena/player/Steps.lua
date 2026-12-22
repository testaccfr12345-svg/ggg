-- THE HIT: footsteps (ReplicatedStorage.Steps). Every kind of ground has its own real recordings, never the same step twice in a row.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Steps = {}
-- All of them lie in one file. LIST[kind] = { volume, where its 8 different steps begin in the file }, a new one starts every 0.8 s
local PACK = "rbxassetid://137459509372459"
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
local TAKES, GRID, LONG = 8, 0.8, 0.6
local M = Enum.Material
local KIND = {
	[M.Concrete] = "concrete", [M.Asphalt] = "concrete", [M.Pavement] = "concrete", [M.Slate] = "concrete", [M.Granite] = "concrete", [M.Rock] = "concrete", [M.Basalt] = "concrete", [M.Limestone] = "concrete",
	[M.Sandstone] = "concrete", [M.Brick] = "concrete", [M.Cobblestone] = "concrete", [M.CrackedLava] = "concrete", [M.Plaster] = "concrete", [M.Cardboard] = "carpet", [M.RoofShingles] = "concrete", [M.ClayRoofTiles] = "tile",
	[M.Marble] = "tile", [M.CeramicTiles] = "tile", [M.Glass] = "tile", [M.Ice] = "tile", [M.Plastic] = "tile", [M.SmoothPlastic] = "tile", [M.Neon] = "tile", [M.ForceField] = "tile",
	[M.Wood] = "wood", [M.WoodPlanks] = "wood",
	[M.Metal] = "metal", [M.DiamondPlate] = "metal", [M.CorrodedMetal] = "metal", [M.Foil] = "metal",
	[M.Grass] = "grass", [M.LeafyGrass] = "grass",
	[M.Ground] = "dirt", [M.Mud] = "dirt", [M.Pebble] = "gravel", [M.Sand] = "sand", [M.Salt] = "sand", [M.Snow] = "snow", [M.Glacier] = "snow",
	[M.Fabric] = "carpet", [M.Carpet] = "carpet", [M.Leather] = "carpet", [M.Rubber] = "carpet",
	[M.Water] = "water",
}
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
			s.Name, s.SoundId = "Step", PACK
			s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 7, 70
			s.Parent = parent
			p[i] = s
		end
		mine[kind] = p
	end
	p.at = 3 - p.at
	return p[p.at]
end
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
	s.TimePosition = LIST[kind][2] + (n - 1) * GRID
	s:Play()
	local mark = {}
	stamp[s] = mark
	task.delay(LONG / s.PlaybackSpeed, function() -- before the next step of the file begins
		if stamp[s] == mark then
			stamp[s] = nil
			s:Stop()
		end
	end)
	return s
end
function Steps.mine(material, loud, slow) -- the player's own feet
	play(SoundService, KIND[material] or "concrete", loud, slow)
	if loud > 0.8 and not slow then -- running with a gun
		play(SoundService, "gear", 0.6)
	end
end
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
function Steps.npc(root, speed) -- somebody else's: heard from where he is
	rays.FilterDescendantsInstances = { workspace:FindFirstChild("Enemies"), workspace.CurrentCamera, Players.LocalPlayer.Character }
	local ground = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), rays)
	if not ground then
		return
	end
	local run = speed > 12
	local s = play(root, KIND[ground.Material] or "concrete", run and 1.5 or speed > 6 and 1.05 or 0.8)
	if s then
		s.RollOffMaxDistance = run and 95 or 65
	end
	play(root, "gear", run and 1.2 or 0.7)
end

task.spawn(function()
	local s = Instance.new("Sound")
	s.SoundId = PACK
	ContentProvider:PreloadAsync({ s })
end)

return Steps
