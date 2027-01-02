-- THE HIT: sounds of hands, cloth, bodies and the knife (ReplicatedStorage.MoveSounds, only on the client). Everybody asks for them by the names of SoundData (cloth_grab, knife_out ...).
-- When the module Mix knows a name it plays the real one. Else the name takes a piece of the gun or step sounds that are in the place already, or stays silent.
--   play(name, where, loud)   where = the part it comes from, nil = my own hands, my own body
--   before(name, at) -> when it has to start so that the contact in it falls on `at`
--   scuff(root)               a boot that slides
local RS = game:GetService("ReplicatedStorage")
local GunSounds = require(RS:WaitForChild("GunSounds"))
local Steps = require(RS:WaitForChild("Steps"))
local Mix, Data
task.spawn(function() -- it loads its files first: nobody waits for that, a grab must work at once
	local data, mix = RS:WaitForChild("SoundData", 20), RS:WaitForChild("Mix", 20)
	if data and mix then
		Data, Mix = require(data), require(mix)
	end
end)

local MoveSounds = {}
-- name = { pieces of GunSounds that take turns, loud }. No piece fits these, they are silent without Mix: leather_creak knife_stone knife_wood knife_wood_out rope_cut
local STAND_IN = {
	hit_me = { { "holster_rifle" }, 1.5 }, -- a bullet hits me: a dull knock into cloth
	cloth_grab = { { "cloth_a" }, 1.3 },
	cloth_struggle = { { "cloth_b", "cloth_c" }, 2.0 },
	fight_block = { { "holster_rifle" }, 1.1 }, -- my back against a wall
	fight_fall = { { "cloth_a", "cloth_b" }, 2.0 }, -- a body on the ground, together with a step on that ground
	knife_out = { { "draw_pistol" }, 1.0 },
	knife_in = { { "holster_pistol" }, 1.2 },
	knife_grip = { { "usp_grip" }, 1.0 },
	knife_pull = { { "cloth_c" }, 1.5 },
	knife_swish = { { "cloth_c" }, 0.7 },
	knife_metal = { { "usp_mag_touch" }, 1.4 },
	knife_body = { { "cloth_b" }, 1.4 },
}
MoveSounds.STAND_IN = STAND_IN
local function real(name) -- Mix has a recording of it
	return Mix ~= nil and Data.pack ~= nil and Data.pack[name] ~= nil
end
local turn = 0
function MoveSounds.play(name, where, loud)
	if real(name) then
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
function MoveSounds.before(name, at)
	if real(name) then
		return at - (Mix.lead and Mix.lead(name) or 0) -- Mix starts at once, so I have to call it earlier
	end
	local s = STAND_IN[name]
	return s and GunSounds.before(s[1][1], at) or at
end
function MoveSounds.scuff(root)
	if real("shoe_scuff") then
		Mix.at(root, "shoe_scuff", { loud = 0.3 })
	else
		Steps.npc(root, 3)
	end
end
return MoveSounds
