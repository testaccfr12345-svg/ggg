-- THE HIT: every sound of the guns (ReplicatedStorage.GunSounds). Real CC0 recordings, cut and layered for these animations (how and from what: arena/sounds/make).
-- name = { asset id, volume, seconds from the start of the file to the moment things touch, how much the speed may wobble }
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Fx = require(game:GetService("ReplicatedStorage"):WaitForChild("GunFx"))

local GunSounds = {}
local LIST = {
	-- TEMP: the old sounds under the new names, until the user has heard the new ones
	ak_knock = { 79353004725229, 0.80, 0.02, 0.03 },
	ak_slam = { 89348317732309, 0.90, 0.01, 0.03 },
	ak_bolt_back = { 125672379880361, 0.80, 0.10, 0.03 },
	ak_bolt_fwd = { 83017477788592, 0.85, 0.035, 0.03 },
	mag_floor_rifle = { 83449917197051, 0.70, 0, 0.08 },
	mag_floor_uzi = { 83449917197051, 0.70, 0, 0.08 },
	dry_rifle = { 79215911493437, 0.60, 0, 0.05 },
	dry_shotgun = { 79215911493437, 0.60, 0, 0.05 },
	dry_pistol = { 112461196875781, 0.60, 0, 0.05 },
	usp_mag_out = { 124552343108788, 0.70, 0, 0.03 },
	usp_mag_in = { 116536605285934, 0.80, 0, 0.03 },
	usp_slide = { 127004958396188, 0.75, 0, 0.03 },
	de_mag_out = { 124552343108788, 0.70, 0, 0.03 },
	de_mag_in = { 116536605285934, 0.80, 0, 0.03 },
	de_slide = { 127004958396188, 0.75, 0, 0.03 },
	sg_pump_back = { 93253659271157, 0.90, 0.10, 0.03 },
	sg_pump_fwd = { 119322001360049, 0.90, 0.105, 0.03 },
	sg_shell_a = { 115301073608375, 0.85, 0, 0.03 },
	sg_shell_b = { 115301073608375, 0.85, 0, 0.03 },
	sg_shell_c = { 115301073608375, 0.85, 0, 0.03 },
	uzi_mag_out = { 95331427148600, 0.80, 0, 0.03 },
	uzi_mag_in = { 105392527214989, 0.90, 0.01, 0.03 },
}
GunSounds.LIST = LIST

local function new(name, parent)
	local d = LIST[name]
	local s = Instance.new("Sound")
	s.Name, s.SoundId, s.Volume, s.Parent = name, "rbxassetid://" .. d[1], d[2], parent
	return s
end
local function speed(d)
	return 1 + (math.random() * 2 - 1) * (d[4] or 0.03)
end

-- in the player's hands. Two players per sound, so a quick second one does not cut the first
local hands = {}
local function hand(name)
	local v = hands[name]
	if not v then
		v = { n = 1, new(name, SoundService), new(name, SoundService) }
		v[1].SoundGroup, v[2].SoundGroup = Fx.Sounds, Fx.Sounds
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
	s.PlaybackSpeed, s.Volume, s.TimePosition = speed(d), d[2] * (loud or 1), 0
	s:Play()
end
-- when a sound has to start so that its hit lands on `at` (rate = how fast the clock of the animation runs). Half a frame early: a frame is always a little late
function GunSounds.before(name, at, rate)
	local d = LIST[name]
	return at - ((d and d[3] or 0) + 0.008) * (rate or 1)
end

-- out in the world, at a part or attachment
function GunSounds.at(parent, name, loud, near, far)
	local d = LIST[name]
	if not d then
		return
	end
	local s = new(name, parent)
	s.PlaybackSpeed, s.Volume = speed(d), d[2] * (loud or 1)
	s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, near or 4, far or 50
	s:Play()
	Debris:AddItem(s, 5)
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
	ContentProvider:PreloadAsync(all)
end)

return GunSounds
