-- M2 HIS GUNS: the one film. Everything else is played by the director (M2.lua), he keeps control there.
--   salt_snow, 20 s: from the back of the van the tin roof lifts, a wall of light, then it snows salt. Wipers, an empty red light, black.
local RS = game:GetService("ReplicatedStorage")

local blast
local function boom() -- the roof, the light, the pressure, the salt that comes down
	blast = require(RS:WaitForChild("Blast")).far(Vector3.new(0, 4, 0), 1, { late = 0.8, seconds = 25 })
end
local function quiet()
	if blast then
		blast:stop()
		blast = nil
	end
end

return {
	salt_snow = {
		mode = "film", skip = false, cast = {},
		-- the quay gets small
		{ "shot", { 58, 9.5, -60 }, { 0, 14, -30 }, lens = 40, hand = 0.5, move = { { 74, 9.5, -60.5 }, { 0, 16, -30 }, lens = 40, secs = 5.5 } },
		{ "wait", 5.5 },
		{ "shot", { 130, 42, -100 }, { 0, 20, -10 }, lens = 38, hand = 0.2 },
		{ "run", boom }, { "wait", 4.5 },
		{ "shot", { 145, 48, -112 }, { 0, 24, -10 }, lens = 44, hand = 0.25 },
		{ "wait", 3.5 },
		{ "shot", { 219, 8.9, -60 }, { 240, 8, -60.5 }, lens = 34, hand = 0.1 },
		{ "wait", 4 },
		{ "black", 1, 0.4 }, { "run", quiet }, { "wait", 2.5 },
	},
}
