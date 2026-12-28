-- THE HIT: two small jobs of the knife hand (ReplicatedStorage.KnifeJobs): pulling it out of the lid, cutting the rope. Only maths, eye space like KnifeKeys.
local RS = game:GetService("ReplicatedStorage")
local Motion = require(RS:WaitForChild("GunMotion"))
local Take = require(RS:WaitForChild("Takedown"))
local Keys = require(RS:WaitForChild("KnifeKeys"))

local Jobs = {}
local V3, smooth, path = Vector3.new, Motion.smooth, Motion.path
local GRIP = 0.13 -- middle of the handle, from the end of the hand
local function vec(k)
	return V3(k[1], k[2], k[3])
end
local I = Keys.idle
local SHR, SHL = vec(I.shoulderR), vec(I.shoulderL)
local function keys(list, from, add) -- the rest of a table from KnifeKeys, moved in time
	local o = {}
	for _, k in ipairs(list) do
		if k[1] > from then
			table.insert(o, { k[1] + add, V3(k[2], k[3], k[4]), k[5] })
		end
	end
	return o
end
local function join(a, b)
	for _, k in ipairs(b) do
		table.insert(a, k)
	end
	return path(a)
end
-- a thing in the world, brought to arm's length on the same line from the eye: on the screen it is at the same place
local function near(p, far)
	return p.Unit * far
end
local function pose(self, t, out)
	local r, l = self.hand:at(t), self.left:at(t)
	local R = Take.block(SHR, r, Vector3.xAxis, 2.157)
	out.R, out.L = R, Take.block(SHL, l, Vector3.xAxis, 2.157)
	out.knife = out.turn + R * V3(0, -2.157 / 2 + GRIP, 0)
	out.head = self.head:at(t)
	return out
end

-- ===== out of the lid =====
-- lies = the knife in the wood, seen from the eye when TAKE is pressed, size = its scale there, idle = { R = {..}, L = {..} } the bare hands.
-- Before `touch` the hand is empty, at `touch` the knife in the world goes and the one in the hand is there, at the same place with the same size.
local FAR, LOOK, JOIN = 1.75, 0.22, 0.60 -- arm's length, the first look goes on from its own time LOOK, JOIN = when it takes over
Jobs.TAKE = { touch = 0.17, out = 0.31, caption = 0.75, length = JOIN - LOOK + Keys.look.length }
local Out = {}
Out.__index = Out
function Jobs.take(lies, size, idle)
	local at = near(lies.Position, FAR)
	local h = at + (at - SHR).Unit * GRIP
	local add = JOIN - LOOK
	local r = { { 0, idle.R[1] }, { 0.17, h, "hit" }, { 0.25, h + V3(0.02, 0, 0) }, { 0.31, h + V3(0, 0.02, 0.02) }, { 0.39, h + V3(-0.02, 0.36, 0.26) } }
	local l = { { 0, idle.L[1] }, { 0.30, V3(-0.75, -2.3, -1.2) } }
	local lean = { { 0, Vector3.zero }, { 0.17, V3(-0.4, -0.2, 0) }, { 0.30, V3(-0.9, -0.3, -0.4) }, { 0.38, V3(0.9, 0.3, 0.5) }, { 0.52, V3(-0.3, 0, 0) } }
	return setmetatable({
		hand = join(r, keys(Keys.look.hand, LOOK, add)), left = join(l, keys(Keys.look.left, LOOK, add)), head = join(lean, keys(Keys.look.head, LOOK, add)),
		look = Take.turns(Keys.look.turn), add = add, turn = lies.Rotation, scale = size * FAR / lies.Position.Magnitude,
	}, Out)
end
function Out:at(t)
	local wiggle = math.sin((t - 0.17) / 0.12 * math.pi * 2) * (t > 0.17 and t < 0.29 and math.rad(3.5) or 0) -- it sits tight
	local turn = (CFrame.Angles(0, 0, wiggle) * self.turn):Lerp(Take.turn(self.look, math.max(t - self.add, LOOK)), smooth((t - 0.33) / 0.32))
	local s = self.scale + (1 - self.scale) * smooth((t - 0.31) / 0.28)
	return pose(self, t, { turn = turn, scale = s, shown = t >= 0.17 })
end

-- ===== the rope =====
-- rope = the place of the cut, seen from the eye. Three pulls, at 0.90 it gives. The left hand holds the rope UNDER the cut: the blade never points at it.
local CUT = Take.blade(V3(-0.90, 0.36, -0.24), V3(-0.22, -0.74, -0.64)) -- on a slant, so its flat side can be seen
Jobs.CUT = { pulls = { 0.14, 0.42, 0.67 }, gives = 0.90, length = 1.34 }
local Rope = {}
Rope.__index = Rope
function Jobs.cut(rope)
	local a = near(rope, 1.95)
	local right, left = vec(I.hand), vec(I.left)
	local far, back = a + V3(0.42, -0.13, 0.13), a + V3(0.78, -0.24, 0.23) -- heel of the blade on the rope, tip of the blade on the rope
	local low = a + V3(-0.07, -0.60, 0.06)
	return setmetatable({
		hand = path({ { 0, right }, { 0.14, far, "hit" }, { 0.32, back }, { 0.42, far + V3(0.03, 0, 0) }, { 0.58, back }, { 0.67, far + V3(0.03, -0.01, 0) }, { 0.86, back + V3(0.03, 0, 0) }, { 0.90, back + V3(0.05, 0, 0) }, { 0.97, a + V3(1.06, -0.38, 0.12) }, { 1.08, a + V3(1.0, -0.5, 0.25), "rest" }, { 1.34, right, "rest" } }),
		left = path({ { 0, left }, { 0.12, low, "hit" }, { 0.32, low + V3(0.05, 0, 0) }, { 0.42, low }, { 0.58, low + V3(0.05, 0, 0) }, { 0.67, low }, { 0.88, low + V3(0.07, 0.01, 0) }, { 0.97, low + V3(-0.16, -0.24, 0.12) }, { 1.30, left, "rest" } }),
		head = path({ { 0, Vector3.zero }, { 0.32, V3(-0.2, -0.5, -0.4) }, { 0.42, V3(0, 0.2, 0.2) }, { 0.58, V3(-0.2, -0.5, -0.4) }, { 0.67, V3(0, 0.2, 0.2) }, { 0.86, V3(-0.3, -0.7, -0.6) }, { 0.98, V3(0.5, 0.6, 0.9) }, { 1.30, Vector3.zero } }),
	}, Rope)
end
local HOLD = Take.blade(vec(I.tip), vec(I.edge))
function Rope:at(t)
	local on = smooth(t / 0.13) * (1 - smooth((t - 0.95) / 0.34))
	local saw = (t > 0.14 and t < 0.9) and math.sin((t - 0.14) / 0.255 * math.pi * 2) or 0 -- the wrist follows every pull a little
	return pose(self, t, { turn = HOLD:Lerp(CFrame.Angles(0, 0, math.rad(4) * saw) * CUT, on), scale = 1, shown = true })
end

return Jobs
