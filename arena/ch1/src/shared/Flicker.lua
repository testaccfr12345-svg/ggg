--!strict
-- how strong a lamp is at time t (seconds). 1 = as in the table. Same t = same value, so light, glass, glow and shine stay together.
-- Names: neon bad slow fire candle tv, anything else ("no", "swing") = steady
local Flicker = {}
type Step = { number } -- { from this second, factor }

local LOOPS: { [string]: { length: number, steps: { Step } } } = {
	neon = { length = 11, steps = { { 0, 1 }, { 4.20, 0.88 }, { 4.26, 1 }, { 4.33, 0.88 }, { 4.36, 1 } } }, -- the letter N is off while this is under 1
	bad = { length = 6.7, steps = { { 0, 1 }, { 2.10, 0.04 }, { 2.16, 1 }, { 2.26, 0.04 }, { 2.31, 1 }, { 2.91, 0.04 }, { 3.81, 0.9 }, { 3.86, 0.04 }, { 3.94, 0.9 }, { 3.99, 0.04 }, { 4.07, 1 } } },
}

local function noise(t: number, seed: number): number -- -1 to 1, soft
	return math.clamp(math.noise(t, seed * 7.31, 0.5) * 2, -1, 1)
end

function Flicker.at(name: string, t: number): number
	local loop = LOOPS[name]
	if loop then
		local u, v = t % loop.length, 1
		for _, s in loop.steps do
			if u >= s[1] then
				v = s[2]
			end
		end
		return v
	elseif name == "slow" then -- an old sodium lamp gets too hot, goes out and comes back
		local u = t % 23
		if u < 14 then
			return 1
		elseif u < 16 then
			return 1 - 0.75 * (u - 14) / 2
		elseif u < 19 then
			return 0.25
		end
		return 0.25 + 0.75 * ((u - 19) / 4) ^ 2
	elseif name == "fire" then
		return 1 + 0.18 * noise(t * 2.1, 1) + 0.10 * noise(t * 7.3, 2)
	elseif name == "candle" then
		return 1 + 0.12 * noise(t * 5, 3)
	elseif name == "tv" then -- a new picture every 0.15 to 0.9 s
		local i, at = 0, 0
		local u = t % 60
		repeat
			i += 1
			at += 0.15 + 0.75 * (0.5 + 0.5 * noise(i * 0.77, 4))
		until at > u
		return 0.85 + 0.35 * noise(i * 1.93, 5)
	end
	return 1
end

-- the first second after the power came back, 0 to 1. A tube blinks before it stands, everything else just gets warm
function Flicker.strike(kind: string, u: number): number
	if kind == "tube" then
		return if u < 0.07 then 0 elseif u < 0.13 then 0.7 elseif u < 0.42 then 0.03 elseif u < 0.48 then 0.8 elseif u < 0.6 then 0.1 else math.min(1, 0.75 + (u - 0.6) * 0.5)
	end
	return math.min(1, u / 0.12)
end

return Flicker
