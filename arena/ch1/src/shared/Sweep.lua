-- THE HIT: how a guard camera turns (ReplicatedStorage.Sweep). Server and client ask the same clock, so nothing has to be sent while it only swings to and fro
-- numbers of a camera, attributes on its Model: Sweep = degrees to each side, Turn = degrees a second, Wait = seconds at each end, Start = 0..1 where in its round it begins
local Clock = require(script.Parent:WaitForChild("Clock"))
local Sweep = {}

function Sweep.numbers(model)
	return { sweep = model:GetAttribute("Sweep") or 35, turn = math.max(model:GetAttribute("Turn") or 14, 1), wait = model:GetAttribute("Wait") or 1.6, start = model:GetAttribute("Start") or 0 }
end
function Sweep.yaw(n, t) -- degrees from its middle, + = to its left. It starts and stops soft, like a small motor
	local way = 2 * n.sweep / n.turn
	local round = 2 * (way + n.wait)
	if way <= 0.01 then
		return 0
	end
	local u = ((t or Clock.now()) + n.start * round) % round
	local back = u >= round / 2
	if back then
		u -= round / 2
	end
	local k = math.clamp(u / way, 0, 1)
	k = k < 0.08 and k * k / 0.16 or k > 0.92 and 1 - (1 - k) * (1 - k) / 0.16 or 0.04 + (k - 0.08) * 0.92 / 0.84
	local yaw = -n.sweep + 2 * n.sweep * k
	return back and -yaw or yaw
end

return Sweep
