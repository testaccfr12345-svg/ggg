-- THE HIT: plays recorded motion on six blocks (ReplicatedStorage.FightClip). Only maths, for every man without a rifle: fists, talks, falls.
-- Clip.get(name) -> piece (.length seconds, .hits), the pieces of FightData1 and FightData2 are there by themselves · Clip.add(data) more pieces in the same form · Clip.has(name) · Clip.warm() unpacks one piece per frame (yields)
-- Clip.sample(piece, t, nums) -> nums: the 29 numbers at time t. hip 1-3 · chest turn 4-6, head turn 7-9 (radians, fromOrientation) · right fist 10-12, left fist 13-15 (from the hip) · fist to arm end right 16-18, left 19-21 · right sole 22-24, left sole 25-27 · turn of the soles 28, 29
-- Clip.blocks(nums, out) -> out.torso head ra la rl ll. Clip.arm(torso, side, hand) one arm alone. Every layer (style, hits, look) changes the numbers before this is called
-- Everything is in the space of the piece: x right, y up, -z the way the blow goes, ground = 0, studs and radians.
local V3, CF = Vector3.new, CFrame.new
local Clip = {}
local AB, VALUE = {}, {}
for c = 35, 126 do
	if c ~= 92 and c ~= 93 then
		AB[#AB + 1] = c
		VALUE[c] = #AB - 1
	end
end
local N, WIDE = #AB, 29
local HALF = N * N // 2
local function unpackPiece(p) -- once per piece, the first time it is asked for
	local s, out = p.d, table.create(p.n * WIDE)
	for i = 1, p.n * WIDE do
		out[i] = (VALUE[s:byte(2 * i - 1)] * N + VALUE[s:byte(2 * i)] - HALF) / 100
	end
	p.v, p.d, p.length = out, nil, (p.n - 1) / p.fps
	return p
end
local pieces, own = {}, false
function Clip.add(data)
	for name, p in pairs(data) do
		pieces[name] = p
	end
end
local function load() -- our own pieces, the first time somebody asks
	for _, n in { "FightData1", "FightData2" } do
		local m = script and script.Parent:FindFirstChild(n)
		if m then
			Clip.add(require(m))
		end
	end
	own = true
end
function Clip.has(name)
	if not own then
		load()
	end
	return pieces[name] ~= nil
end
function Clip.get(name)
	if not Clip.has(name) then
		error("FightClip: no piece " .. tostring(name), 2)
	end
	local p = pieces[name]
	return p.v and p or unpackPiece(p)
end
function Clip.warm()
	if not own then
		load()
	end
	local names = {} -- (somebody may add more while we wait)
	for name in pairs(pieces) do
		table.insert(names, name)
	end
	for _, name in ipairs(names) do
		if not pieces[name].v then
			Clip.get(name)
			task.wait()
		end
	end
end
-- the 29 numbers at time t (Catmull-Rom between the samples). Writes into `out` so that nothing new is made every frame
function Clip.sample(p, t, out)
	local x = math.clamp(t * p.fps, 0, p.n - 1)
	local i = math.min(math.floor(x), p.n - 2)
	local u = x - i
	local a, b, c, d = math.max(i - 1, 0) * WIDE, i * WIDE, (i + 1) * WIDE, math.min(i + 2, p.n - 1) * WIDE
	local u2, u3, v = u * u, u * u * u, p.v
	local wa, wb, wc, wd = 0.5 * (-u + 2 * u2 - u3), 0.5 * (2 - 5 * u2 + 3 * u3), 0.5 * (u + 4 * u2 - 3 * u3), 0.5 * (u3 - u2)
	for k = 1, WIDE do
		out[k] = v[a + k] * wa + v[b + k] * wb + v[c + k] * wc + v[d + k] * wd
	end
	return out
end
-- an arm of a classic block man: it hangs in the shoulder and points to the fist. No elbow: a bent arm slides back through the shoulder, never farther than it does when he just stretches it out in front of him
local SHOULDER, SHORT, LONG = V3(1.5, 0.52, 0), 1.45, 2.02
function Clip.arm(torso, side, hand, short, long) -- side 1 right, -1 left, hand = where the fist is (same space as torso)
	local from = torso * V3(SHOULDER.X * side, SHOULDER.Y, 0)
	local d = hand - from
	local far = d.Magnitude
	d = far > 0.05 and d / far or -torso.UpVector
	local x = torso.RightVector
	x -= d * x:Dot(d)
	x = x.Magnitude > 0.1 and x.Unit or (torso.LookVector - d * torso.LookVector:Dot(d)).Unit
	return CFrame.fromMatrix(from + d * (math.clamp(far, short or SHORT, long or LONG) - 1), x, -d)
end
local function leg(joint, sole, yaw) -- bent knee = the block keeps its size and slides up into the hip. Its lower edge never goes into the ground
	local up = joint - sole
	up = up.Unit
	local right = V3(-math.sin(yaw), 0, -math.cos(yaw)):Cross(up)
	local cf = CFrame.fromMatrix(sole + up, right.Unit, up)
	local low = cf.Y - math.abs(cf.RightVector.Y) * 0.5 - cf.UpVector.Y - math.abs(cf.LookVector.Y) * 0.5
	return low < 0 and cf + V3(0, -low, 0) or cf
end
-- the six blocks for these numbers. More layers (guard style, hits, look) change the numbers before this is called
function Clip.blocks(s, out)
	local hip = V3(s[1], s[2], s[3])
	local chest = CFrame.fromOrientation(s[4], s[5], s[6])
	local torso = CF(hip) * chest * CF(0, 1, 0)
	out.torso = torso
	local neck = CF((torso * CF(0, 1, 0)).Position) * CFrame.fromOrientation(s[7], s[8], s[9])
	out.head = neck * CF(0, 0.5, 0)
	out.ra = Clip.arm(torso, 1, hip + V3(s[10], s[11], s[12]))
	out.la = Clip.arm(torso, -1, hip + V3(s[13], s[14], s[15]))
	out.rl = leg(hip + chest:VectorToWorldSpace(V3(0.5, 0, 0)), V3(s[22], math.max(s[23], 0), s[24]), s[28])
	out.ll = leg(hip + chest:VectorToWorldSpace(V3(-0.5, 0, 0)), V3(s[25], math.max(s[26], 0), s[27]), s[29])
	return out
end
return Clip
