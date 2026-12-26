-- THE HIT: sounds of hands, cloth and the knife (ReplicatedStorage.MoveSounds). Everybody asks for them by the names of SoundData (cloth_grab, knife_out ...).
-- As soon as the module Mix is in the place it plays the real ones. Until then a name takes a piece of today's gun or step sounds, or stays silent.
local RS = game:GetService("ReplicatedStorage")
local GunSounds = require(RS:WaitForChild("GunSounds"))
local Steps = require(RS:WaitForChild("Steps"))
local found = RS:FindFirstChild("Mix")
local Mix = found and require(found)

local MoveSounds = {}
-- name = { pieces of GunSounds, loud }. Silent until the real ones are uploaded: leather_creak knife_stone knife_wood knife_wood_out rope_saw rope_snap
local STAND_IN = {
	cloth_grab = { { "cloth_a" }, 1.0 },
	cloth_struggle = { { "cloth_b", "cloth_c" }, 0.9 },
	fight_block = { { "holster_rifle" }, 0.9 }, -- my back against a wall
	fight_fall = { { "cloth_a", "cloth_b" }, 1.0 }, -- a body on the ground, together with a step on that ground
	knife_out = { { "draw_pistol" }, 0.55 },
	knife_in = { { "holster_pistol" }, 0.7 },
	knife_grip = { { "usp_grip" }, 0.5 },
	knife_pull = { { "cloth_c" }, 0.7 },
	knife_swish = { { "cloth_c" }, 0.45 },
	knife_metal = { { "usp_mag_touch" }, 1.0 },
	knife_body = { { "cloth_b" }, 1.0 },
}
MoveSounds.STAND_IN = STAND_IN
local turn = 0
-- where = part it comes from, nil = my own hands
function MoveSounds.play(name, where, loud)
	if Mix then
		Mix.at(where, name, { loud = loud })
		return
	end
	local s = STAND_IN[name]
	if not s then
		return
	end
	turn += 1
	local piece = s[1][turn % #s[1] + 1]
	if where then
		GunSounds.at(where, piece, s[2] * (loud or 1), 5, 30)
	else
		GunSounds.play(piece, s[2] * (loud or 1))
	end
end
-- when it has to start so that the hit in it lands on `at`
function MoveSounds.before(name, at)
	if Mix then
		return at -- Mix knows its own lead
	end
	local s = STAND_IN[name]
	return s and GunSounds.before(s[1][1], at) or at
end
function MoveSounds.scuff(root) -- a boot that slides
	if Mix then
		Mix.at(root, "shoe_scuff", nil)
	else
		Steps.npc(root, 3)
	end
end
return MoveSounds
