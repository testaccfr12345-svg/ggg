-- THE HIT: every sound of the guns (ReplicatedStorage.GunSounds). Real CC0 recordings, cut and layered for these animations (how and from what: arena/sounds/make).
-- They lie one after the other in three files: HANDLING = everything the hands do, SHOTS = shots and echoes, LOUD = AKM and Desert Eagle, inside and outside (stereo, the room is in the recording)
-- name = { asset id, volume, seconds from the start of the sound to the moment things touch, how much the speed may wobble, where it starts in the file, how long it is, speed (nothing = 1) }
-- play(name, loud) · shot(name) · akm() eagle() m4() awm() · echo(name, loud) · before(name, at, rate) · at(parent, name, loud, near, far) · lands(part, name, ignore)
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Fetch = require(game:GetService("ReplicatedStorage"):WaitForChild("Fetch"))
local Fx = require(game:GetService("ReplicatedStorage"):WaitForChild("GunFx"))

local GunSounds = {}
local HANDLING, SHOTS, LOUD = 138773039946323, 97647817655256, 91967186502364
local LIST = {
	-- AKM
	ak_reach = { HANDLING, 0.80, 0.006, 0.03, 0.00, 0.302 },
	ak_tap = { HANDLING, 0.80, 0.0295, 0.03, 0.75, 0.105 },
	ak_knock = { HANDLING, 0.80, 0.0446, 0.03, 1.30, 0.281 },
	ak_hook = { HANDLING, 0.80, 0.045, 0.03, 2.00, 0.212 },
	ak_slam = { HANDLING, 0.80, 0.098, 0.03, 2.65, 0.263 },
	ak_grab = { HANDLING, 0.80, 0.1448, 0.03, 3.35, 0.257 },
	ak_bolt_back = { HANDLING, 0.80, 0.1225, 0.03, 4.05, 0.254 },
	ak_bolt_fwd = { HANDLING, 0.80, 0.041, 0.03, 4.75, 0.193 },
	-- Uzi
	uzi_reach = { HANDLING, 0.80, 0.1148, 0.03, 5.35, 0.182 },
	uzi_mag_out = { HANDLING, 0.80, 0.0496, 0.03, 5.95, 0.312 },
	uzi_mag_touch = { HANDLING, 0.80, 0.0206, 0.03, 6.70, 0.120 },
	uzi_mag_in = { HANDLING, 0.80, 0.1195, 0.03, 7.25, 0.274 },
	uzi_slap = { HANDLING, 0.80, 0.012, 0.03, 7.95, 0.125 },
	uzi_grab = { HANDLING, 0.80, 0.1337, 0.03, 8.50, 0.270 },
	-- USP
	usp_mag_out = { HANDLING, 0.80, 0.014, 0.03, 9.20, 0.202 },
	usp_mag_touch = { HANDLING, 0.80, 0.01, 0.03, 9.85, 0.134 },
	usp_mag_in = { HANDLING, 0.80, 0.125, 0.03, 10.40, 0.354 },
	usp_slide = { HANDLING, 0.80, 0.06, 0.03, 11.20, 0.257 },
	usp_slide_back = { HANDLING, 0.80, 0.085, 0.03, 11.90, 0.271 },
	usp_grip = { HANDLING, 0.80, 0.014, 0.03, 12.60, 0.170 },
	-- Desert Eagle
	de_mag_out = { HANDLING, 0.80, 0.014, 0.03, 13.20, 0.254 },
	de_mag_touch = { HANDLING, 0.80, 0.01, 0.03, 13.90, 0.154 },
	de_mag_in = { HANDLING, 0.80, 0.125, 0.03, 14.50, 0.390 },
	de_slide = { HANDLING, 0.80, 0.06, 0.03, 15.30, 0.376 },
	de_slide_back = { HANDLING, 0.80, 0.1, 0.03, 16.10, 0.333 },
	de_grip = { HANDLING, 0.80, 0.014, 0.03, 16.85, 0.205 },
	-- Remington 870
	sg_pump_back = { HANDLING, 0.80, 0.112, 0.03, 17.50, 0.260 },
	sg_pump_fwd = { HANDLING, 0.80, 0.097, 0.03, 18.20, 0.300 },
	sg_shell_a = { HANDLING, 0.80, 0.108, 0.03, 18.90, 0.310 },
	sg_shell_b = { HANDLING, 0.80, 0.108, 0.03, 19.65, 0.310 },
	sg_shell_c = { HANDLING, 0.80, 0.108, 0.03, 20.40, 0.310 },
	sg_shell_touch = { HANDLING, 0.80, 0.006, 0.05, 21.15, 0.130 },
	sg_grab = { HANDLING, 0.80, 0.006, 0.05, 21.70, 0.150 },
	sg_shell_pick = { HANDLING, 0.80, 0.09, 0.06, 22.25, 0.180 },
	-- all guns
	mag_floor_rifle = { HANDLING, 1.00, 0.003, 0.05, 22.85, 0.820 },
	mag_floor_rifle_b = { HANDLING, 1.00, 0.003, 0.05, 24.10, 0.880 },
	mag_floor_pistol = { HANDLING, 1.00, 0.003, 0.05, 25.40, 0.620 },
	mag_floor_uzi = { HANDLING, 1.00, 0.003, 0.05, 26.45, 0.580 },
	dry_rifle = { HANDLING, 1.00, 0.014, 0.03, 27.45, 0.180 },
	dry_pistol = { HANDLING, 1.00, 0.004, 0.03, 28.05, 0.150 },
	dry_shotgun = { HANDLING, 1.00, 0.012, 0.03, 28.60, 0.190 },
	draw_rifle = { HANDLING, 0.80, 0.342, 0.03, 29.20, 0.500 },
	draw_shotgun = { HANDLING, 0.80, 0.34, 0.03, 30.10, 0.480 },
	draw_pistol = { HANDLING, 0.80, 0.3, 0.03, 31.00, 0.400 },
	holster_rifle = { HANDLING, 0.80, 0.227, 0.04, 31.80, 0.310 },
	holster_pistol = { HANDLING, 0.80, 0.209, 0.04, 32.55, 0.279 },
	cloth_a = { HANDLING, 0.80, 0.196, 0.06, 33.25, 0.280 },
	cloth_b = { HANDLING, 0.80, 0.079, 0.06, 33.95, 0.280 },
	cloth_c = { HANDLING, 0.80, 0.108, 0.06, 34.65, 0.200 },
	-- shots (more takes of one gun come in turn), the soldier far away, echoes
	usp_shot = { SHOTS, 0.75, 0.001, 0.03, 3.75, 0.600 },
	sg_shot = { SHOTS, 1.40, 0.001, 0.03, 6.20, 1.200 },
	uzi_shot = { SHOTS, 0.60, 0.001, 0.03, 7.90, 0.500 },
	uzi_shot_2 = { SHOTS, 0.60, 0.001, 0.03, 8.90, 0.500 },
	uzi_shot_3 = { SHOTS, 0.60, 0.001, 0.03, 9.90, 0.500 },
	usp_sd = { SHOTS, 0.75, 0.001, 0.03, 10.90, 0.500 },
	ak_far = { SHOTS, 0.65, 0.0188, 0.03, 11.90, 1.200 },
	tail_rifle = { SHOTS, 0.25, 0, 0.03, 13.60, 3.100 },
	tail_pistol = { SHOTS, 0.25, 0, 0.03, 17.20, 2.600 },
	tail_shotgun = { SHOTS, 0.30, 0, 0.03, 20.30, 3.400 },
	tail_room = { SHOTS, 0.25, 0, 0.03, 24.20, 1.100 },
	-- AKM: ak_dry = the bang, ak_in / ak_out = the room under every shot, _end = what rolls on after the last one. Desert Eagle: bang and room in one piece
	ak_dry_1 = { LOUD, 0.730, 0.001, 0.03, 0.00, 0.240 },
	ak_dry_2 = { LOUD, 0.730, 0.001, 0.03, 0.75, 0.240 },
	ak_dry_3 = { LOUD, 0.730, 0.001, 0.03, 1.50, 0.240 },
	ak_dry_4 = { LOUD, 0.730, 0.001, 0.03, 2.25, 0.240 },
	ak_dry_5 = { LOUD, 0.730, 0.001, 0.03, 3.00, 0.240 },
	ak_in_1 = { LOUD, 0.425, 0.001, 0.03, 3.75, 1.300 },
	ak_in_2 = { LOUD, 0.425, 0.001, 0.03, 5.55, 1.300 },
	ak_in_3 = { LOUD, 0.425, 0.001, 0.03, 7.35, 1.300 },
	ak_in_end = { LOUD, 0.545, 0.001, 0.01, 9.15, 3.000 },
	ak_out_1 = { LOUD, 0.355, 0.001, 0.03, 12.65, 1.200 },
	ak_out_2 = { LOUD, 0.355, 0.001, 0.03, 14.35, 1.200 },
	ak_out_end = { LOUD, 0.530, 0.001, 0.01, 16.05, 3.400 },
	de_in_1 = { LOUD, 0.980, 0.001, 0.03, 19.95, 3.200 },
	de_in_2 = { LOUD, 0.980, 0.001, 0.03, 23.65, 3.200 },
	de_out_1 = { LOUD, 0.980, 0.001, 0.03, 27.35, 3.600 },
	de_out_2 = { LOUD, 0.980, 0.001, 0.03, 31.45, 3.600 },
}
-- The two new rifles have no recordings of their own: the same real ones, faster (small, light) or slower (big, heavy)
local function like(name, of, speed, loud)
	local d = LIST[of]
	LIST[name] = { d[1], d[2] * (loud or 1), d[3], d[4], d[5], d[6], speed }
end
like("m4_mag_out", "uzi_mag_out", 0.96)
like("m4_mag_touch", "uzi_mag_touch", 1.06)
like("m4_mag_in", "uzi_mag_in", 0.92)
like("m4_catch", "ak_bolt_fwd", 1.16) -- the palm on the bolt catch, the carrier shuts
like("m4_charge_back", "ak_bolt_back", 1.14)
like("m4_charge_fwd", "ak_bolt_fwd", 1.20)
like("m4_cover", "ak_tap", 1.35, 0.45) -- the little door over the port springs open
like("m4_grab", "ak_grab", 1.06)
like("awm_lift", "usp_mag_out", 0.80) -- handle up
like("awm_back", "sg_pump_back", 0.86)
like("awm_fwd", "sg_pump_fwd", 0.88)
like("awm_down", "ak_hook", 0.84, 1.1) -- handle down, locked
like("awm_mag_out", "de_mag_out", 0.84)
like("awm_mag_touch", "de_mag_touch", 0.90)
like("awm_mag_in", "de_mag_in", 0.84)
like("awm_grab", "ak_grab", 0.92)
GunSounds.LIST = LIST

local function new(name, parent)
	local d = LIST[name]
	local s = Instance.new("Sound")
	local id = tostring(d[1]) -- a number, or a whole address (file for the phone)
	s.Name, s.SoundId, s.Volume, s.Parent = name, string.find(id, "://", 1, true) and id or "rbxassetid://" .. id, d[2], parent
	return s
end
local function speed(d)
	return (d[7] or 1) * (1 + (math.random() * 2 - 1) * (d[4] or 0.03))
end

-- in the player's hands. Two players per sound, so a quick second one does not cut the first
local hands = {}
local function hand(name)
	local v = hands[name]
	if not v then
		v = { n = 1, new(name, SoundService), new(name, SoundService) }
		local group = LIST[name][1] == LOUD and Fx.Loud or Fx.Sounds
		v[1].SoundGroup, v[2].SoundGroup = group, group
		hands[name] = v
	end
	return v
end
function GunSounds.play(name, loud)
	local d = LIST[name]
	if not d then
		return
	end
	local v = hand(name)
	v.n = 3 - v.n
	local s = v[v.n]
	s.PlaybackSpeed, s.Volume = speed(d), d[2] * (loud or 1)
	Fx.piece(s, d[5], d[6])
end
-- a shot. More takes of the same gun come in turn, so a burst never repeats one recording
local TAKES = { uzi_shot = { "uzi_shot", "uzi_shot_2", "uzi_shot_3" } }
local turn = 0
function GunSounds.shot(name)
	turn += 1
	local t = TAKES[name]
	name = t and t[turn % #t + 1] or name
	local d = LIST[name]
	Fx.bang(hand(name)[1], speed(d), d[5], d[6])
end
-- The loud guns. Room and end tail start with EVERY shot, on one voice each: in full auto the next shot takes them over before the end tail opens (0.1 s),
-- after the last one it opens by itself. So nothing has to be told that the burst is over, and old echoes never pile up
local function take(voice, name, loud, rate)
	local d, s = LIST[name], hand(voice)[1]
	s.PlaybackSpeed, s.Volume = speed(d) * (rate or 1), d[2] * loud
	Fx.piece(s, d[5], d[6])
end
local akAt, akRow = 0, 0
function GunSounds.akm()
	local now = os.clock()
	akRow = now - akAt < 0.25 and akRow + 1 or 0 -- the wall grows with the burst
	akAt = now
	turn += 1
	local inside = Fx.inside()
	local dry = "ak_dry_" .. turn % 5 + 1
	take(dry, dry, 1)
	take("ak_in_1", inside and "ak_in_" .. turn % 3 + 1 or "ak_out_" .. turn % 2 + 1, math.min(1, 0.6 + 0.08 * akRow))
	take("ak_in_end", inside and "ak_in_end" or "ak_out_end", math.min(1, 0.62 + 0.05 * akRow))
end
function GunSounds.eagle()
	turn += 1
	take("de_in_1", (Fx.inside() and "de_in_" or "de_out_") .. turn % 2 + 1, 1)
end
-- M4A1: the same bang as the AKM, but a small fast round: higher and drier, the room answers less
local m4At, m4Row = 0, 0
function GunSounds.m4()
	local now = os.clock()
	m4Row = now - m4At < 0.2 and m4Row + 1 or 0
	m4At = now
	turn += 1
	local inside = Fx.inside()
	local dry = "ak_dry_" .. turn % 5 + 1
	take(dry, dry, 0.92, 1.17)
	take("ak_in_1", inside and "ak_in_" .. turn % 3 + 1 or "ak_out_" .. turn % 2 + 1, math.min(0.86, 0.50 + 0.06 * m4Row), 1.12)
	take("ak_in_end", inside and "ak_in_end" or "ak_out_end", math.min(0.88, 0.54 + 0.04 * m4Row), 1.06)
end
-- AWM: one single shot over the roofs. The crack comes first, then the boom of a round four times as heavy, then the houses give it back
function GunSounds.awm()
	turn += 1
	local inside = Fx.inside()
	local dry = "ak_dry_" .. turn % 5 + 1
	take(dry, dry, 1, 0.84)
	take("de_in_1", (inside and "de_in_" or "de_out_") .. turn % 2 + 1, 1, 0.70)
	take("ak_in_end", inside and "ak_in_end" or "ak_out_end", 1, 0.80)
end
-- the echo that rolls away after a shot, softer in a room. The next one cuts it
function GunSounds.echo(name, loud)
	local d, s = LIST[name], hand(name)[1]
	s.PlaybackSpeed, s.Volume = speed(d), Fx.echo(d[2] * (loud or 1))
	Fx.piece(s, d[5], d[6])
end
-- when a sound has to start so that its hit lands on `at` (rate = how fast the clock of the animation runs). Half a frame early: a frame is always a little late
function GunSounds.before(name, at, rate)
	local d = LIST[name]
	return at - ((d and d[3] / (d[7] or 1) or 0) + 0.008) * (rate or 1)
end

-- out in the world, at a part or attachment. They belong to the group World of Mix: the slider SOUND, the pause and dull ears count for them too
local function world()
	local box = SoundService:FindFirstChild("Sound")
	return box and box:FindFirstChild("World")
end
function GunSounds.at(parent, name, loud, near, far)
	local d = LIST[name]
	if not d then
		return
	end
	local s = new(name, parent)
	s.PlaybackSpeed, s.Volume, s.SoundGroup = speed(d), d[2] * (loud or 1), world()
	s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, near or 4, far or 50
	Fx.piece(s, d[5], d[6])
	Debris:AddItem(s, 5)
end
-- for the opening film: the group of the guns is shut while it runs, so these go into the group of the film. holds(parent) = both files, for the loading picture
function GunSounds.film(name, loud, group)
	local d = LIST[name]
	if d then
		local s = new(name, SoundService)
		s.PlaybackSpeed, s.Volume, s.SoundGroup = d[7] or 1, d[2] * (loud or 1), group
		Fx.piece(s, d[5], d[6])
		Debris:AddItem(s, 6)
	end
end
function GunSounds.holds(parent)
	new("de_in_1", parent)
	new("de_grip", parent)
end
-- a magazine that falls: heard when it reaches something solid (ignore = whoever threw it)
function GunSounds.lands(part, name, ignore)
	part.CanTouch = true
	local touch
	touch = part.Touched:Connect(function(hit)
		local ch = Players.LocalPlayer.Character
		if hit.CanCollide and hit.Name ~= "Casing" and not (ch and hit:IsDescendantOf(ch)) and not (ignore and hit:IsDescendantOf(ignore)) and part.Parent then
			touch:Disconnect()
			GunSounds.at(part, name)
		end
	end)
end

task.spawn(function() -- load all of them once, or the first reload is silent
	local all = {}
	for name in pairs(LIST) do
		all[#all + 1] = hand(name)[1]
	end
	Fetch.job(all, 5) -- after the picture he looks at
end)

return GunSounds
