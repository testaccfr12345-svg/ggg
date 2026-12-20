-- GrappleClient (LocalScript, StarterPlayerScripts) - 2026-11-29 (user: "make our grappling hook like ARK's - the shot,
-- boosts etc, just like in the video").
-- The "Grappling Hook" tool (a crossbow that shoots a hook on a cable), the way ARK's works:
--   click            shoot the hook at the crosshair (it flies fast, dropping a little; up to RANGE studs)
--   hold the click   reel yourself in (up a cliff / wall / tree, or across to it)
--   hold right-click let the cable out (lower yourself)
--   jump             let go with a boost: up and in toward the hook - stronger near the top, to get over the edge
--   C                let go and drop (C is crouch; it doesn't crouch while you let go)
-- Hooked into an animal or another player, the hook stays in them: they drag you about.
-- Hanging, you swing on the cable (the camera / moving still work); landing, the cable goes slack.
-- When it lets go (or misses), the hook is wound back into the crossbow, and the reload puts it on the rail.
-- First person: ToolViewModelClient + CrossbowPose draw the arms and the crossbow (this script tells them what is going
-- on through shared.Grapple); third person: the crossbow in the hand. Everyone sees everyone's hook and cable:
-- GrappleServer passes each shot / hit / let-go on to the other players, whose screens draw it the same way.
-- Nothing here does damage. No hooks are used up (there is no inventory yet).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local event = ReplicatedStorage:WaitForChild("GrappleEvent")
local hookTemplate = ReplicatedStorage:WaitForChild("GrappleHookModel")

local VM_NAME = "CrossbowGrappleAnim1" -- (the tool's ViewModel attribute)
local C = {
	RANGE = 150, -- studs the hook flies before it gives up
	HOOK_SPEED = 110, -- studs a second (you see it fly - faster looked like a jump)
	HOOK_GRAVITY = 16, -- (it drops a little over long shots)
	REEL_SPEED = 18, -- studs a second, reeling in
	LOWER_SPEED = 14, -- studs a second, letting out
	MIN_LEN = 3.5, -- (the cable never shorter: you hang just under the hook)
	MAX_LEN = 165,
	RETURN_SPEED = 80, -- (the hook wound back in - you see it come back; 170 was gone in a few frames)
	RETURN_EASE = 5, -- (how fast it gets to that speed / turns round: a miss slows at full stretch and swings back)
	HOME = Vector3.new(0.6, 1.2, -1.6), -- (where it comes back to: by the chest, on the right - in the body's frame)
	HOME_R = 3, -- (studs from there: home - it goes into the crossbow)
	RELOAD = 0.6, -- s (as CrossbowPose.RELOAD)
	COOLDOWN = 1.5, -- s from the hook getting back to the next shot (the reload plays in it) - the crosshair's bar
	PULL_FIX = 8, -- (how hard a stretched cable pulls back, per stud over)
	PULL_MAX = 45,
	BOOST_UP_LOW = 85, -- studs a second up, letting go with a jump (a plain jump is ~50: this throws you ~18 studs up)
	CLEAR = 10, -- near the top: up at least this far over the hook's height ...
	BOOST_MAX = 100, -- ... at most this fast
	BOOST_IN = 36, -- studs a second in toward the hook, once over the edge's height ...
	BOOST_HOLD = 1, -- ... for this long (the humanoid's own air control would stop it)
	NEAR_TOP = 9, -- studs from the hook: "at the top"
	CABLE_W = 0.09, -- (the rope's thickness)
	CABLE_REST = 0.4, -- studs off the ground where it lies on it (the ground is drawn up to ~0.35 over where rays meet it)
	CABLE_LIE = 0.15, -- not pulled (standing, not reeling): drawn this much (x the gap) longer - it falls onto the ground
	CABLE_N = 48, -- points the drawn cable has (spread evenly along it)
	CABLE_EASE = 7, -- /s: how fast the drawn cable swings into a new shape (falling onto the ground, pulled up) - never a jump
	SLACK_TAKE = 90, -- studs a second: reeling with slack out, the slack is wound in this fast first (not in one frame)
	CABLE_COLOR = BrickColor.new("Dark taupe"),
	VM_SCALE = 0.25, -- (ViewModelLook.VM_SCALE: the first-person crossbow is drawn this small, this close to the eye)
}
local SOUNDS = {
	shot = { 132994445499364, 0.9, 1 }, -- (crossbow twang)
	fly = { 109834909805935, 0.6, 1.05 }, -- (the hook and cable whipping out)
	hit = { 135577483608941, 0.9, 1 }, -- (the hook biting in)
	reel = { 91159774426415, 0.55, 1.15 }, -- (the reel turning - looped while reeling / letting out)
	release = { 113898870192130, 0.9, 1 }, -- (let go)
	reload = { 8545699159, 0.7, 1.1 }, -- (the ratchet clicking the hook home)
}

-- ---- the effects (this screen only)
local fx = Instance.new("Folder")
fx.Name = "GrappleFx"
fx.Parent = workspace
local holder = Instance.new("Part")
holder.Name = "GrappleAnchor"
holder.Anchored = true
holder.CanCollide = false
holder.CanQuery = false
holder.CanTouch = false
holder.Transparency = 1
holder.Size = Vector3.new(0.1, 0.1, 0.1)
holder.CFrame = CFrame.new()
holder.Parent = fx

local function playAt(pos, key, looped)
	local s = SOUNDS[key]
	if not s or typeof(pos) ~= "Vector3" then
		return nil
	end
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = holder
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxassetid://" .. s[1]
	snd.Volume = s[2]
	snd.PlaybackSpeed = s[3] * (0.95 + math.random() * 0.1)
	snd.RollOffMinDistance = 8
	snd.RollOffMaxDistance = 120
	snd.Looped = looped == true
	snd.Parent = a
	snd:Play()
	if not looped then
		Debris:AddItem(a, 4)
	end
	return snd, a
end

-- a hook and its cable for one grappler (you or anyone else)
-- (the cable: a chain of thin rods along the rope's real shape - it hangs by its slack, and lies over the ground / a
-- crest / an edge instead of going through it; a RopeConstraint is one straight curve that cut through hills)
local ROD = Instance.new("Part")
ROD.Name = "Cable"
ROD.Shape = Enum.PartType.Cylinder
ROD.Anchored = true
ROD.CanCollide = false
ROD.CanQuery = false
ROD.CanTouch = false
ROD.CastShadow = false
ROD.BrickColor = C.CABLE_COLOR
ROD.Size = Vector3.new(1, C.CABLE_W, C.CABLE_W)
-- (a ball the cable's thickness at every bend: the rods end right at the bend and the ball rounds it - rods made a bit
-- longer to close the gaps showed their flat round ends sticking out at the bends, close up)
local KNOT = ROD:Clone()
KNOT.Name = "CableBend"
KNOT.Shape = Enum.PartType.Ball
KNOT.Size = Vector3.new(C.CABLE_W, C.CABLE_W, C.CABLE_W)
local function newRig()
	local r = {}
	r.hook = hookTemplate:Clone()
	for _, p in ipairs(r.hook:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	r.hook.Parent = fx
	r.cable = Instance.new("Folder")
	r.cable.Name = "GrappleCable"
	r.rods, r.used, r.shown = {}, 0, false
	r.knots = {}
	return r
end
local function hideRig(r)
	r.shown, r.slack, r.rot, r.lie, r.off = false, nil, nil, nil, nil
	r.cable.Parent = nil
	r.hook.Parent = nil
end

-- ---- the cable's shape: a hanging rope (it sags by its slack), laid over anything it would go through
local ropeParams = RaycastParams.new()
ropeParams.FilterType = Enum.RaycastFilterType.Exclude
ropeParams.IgnoreWater = true
local function ropeFilter()
	local list = { fx, workspace.CurrentCamera }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, n in ipairs({ "BowFx", "StuckArrows" }) do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(list, f)
		end
	end
	ropeParams.FilterDescendantsInstances = list
end
local groundParams = RaycastParams.new() -- (the ground only)
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.IgnoreWater = true
groundParams.FilterDescendantsInstances = { workspace.Terrain }
local LIFT = { 2, 6, 15, 35, 80 } -- (studs out from a point inside the ground it looks for the ground's outside)
local UP = Vector3.new(0, 150, 0)
-- (under the ground - e.g. on the baseplate under the island: ground above it, and looking up from it nothing (a ray
-- from inside the ground sees nothing; under an overhang it sees the overhang's underside))
local function buried(p)
	local col = workspace:Raycast(p + UP, -UP, groundParams)
	if not col or col.Position.Y < p.Y + 0.5 then
		return false
	end
	return workspace:Raycast(p, col.Position - p, groundParams) == nil
end
-- the points of a cable from a to b, slack studs longer than the gap; out: the way the hook went in, backward
local function ropePoints(a, b, slack, outHint, lie)
	local ab = b - a
	local len = ab.Magnitude
	if len < 0.05 then
		return { a, b }
	end
	local c = ab / len
	local down = Vector3.new(0, -1, 0)
	local sagDir = down - c * down:Dot(c) -- (down, across the cable: nothing for a cable hanging straight down)
	local sag = math.min(math.sqrt(3 * len * math.max(slack, 0) / 8), (len + slack) * 0.45)
	-- (lifted off what it would go through: up off the cable's line - hanging down a face, back out of the face)
	local out = -sagDir
	if outHint then
		out += (outHint - c * outHint:Dot(c)) * 0.3
	end
	out = out.Magnitude > 1e-3 and out.Unit or c:Cross(Vector3.xAxis).Unit
	local n = math.clamp(math.ceil(len / 1.5), 6, 64)
	local rad = C.CABLE_REST
	local pts = { a }
	local q = a
	for i = 1, n do
		local t = i / n
		local p = a + ab * t + sagDir * (4 * sag * t * (1 - t))
		-- (where the next point is looked at from: on the surface the cable lies a hair off it, and a ray from there
		-- can start inside the ground and see nothing - so a little further out)
		local seen = p
		local hit = workspace:Raycast(q, p - q, ropeParams)
		if hit then
			local back = workspace:Raycast(p, q - p, ropeParams)
			if i == n or (back and (back.Position - q).Magnitude > hit.Distance + 0.1 and not buried(p)) then
				-- (p is out in the open past something - a crest / an edge between: the cable bends over it)
				table.insert(pts, hit.Position + hit.Normal * rad)
			else
				-- (p is in the ground / a rock - a ray from inside sees nothing: lifted onto its outside; the last
				-- point in the open stays the one the next is seen from)
				seen = nil
				for _, h in ipairs(LIFT) do
					local o = p + out * h
					local top = workspace:Raycast(o, p - o, ropeParams)
					if top and top.Instance ~= workspace.Terrain and (top.Position - p).Magnitude > 4 then
						-- (a tree / an animal well above it: onto the ground, not up on that)
						top = workspace:Raycast(o, p - o, groundParams)
					end
					if top then
						local np = top.Position + top.Normal * rad
						if not buried(np) then
							p, seen = np, top.Position + top.Normal * (rad + 0.3)
							break
						end
					end
				end
				if not seen then
					local top = workspace:Raycast(p + UP, -UP, groundParams)
					if top then
						p, seen = top.Position + top.Normal * rad, top.Position + top.Normal * (rad + 0.3)
					end
				end
			end
		end
		table.insert(pts, p)
		if seen then
			q = seen
		end
	end
	-- (lying - not pulled: laid along the ground between the ends, down into the dips too; from the hands it comes
	-- down about as steeply as a rope hangs, and the same up to a hook in a face)
	if lie and lie > 0.01 then
		local function floorOf(p)
			local r = workspace:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), ropeParams)
			return r and r.Position.Y + rad
		end
		local fa, fb = floorOf(a), floorOf(b)
		local hangA = fa and math.max(a.Y - fa, 0.5) * 1.2 or 0.6
		local hangB = fb and math.max(b.Y - fb, 0.5) * 1.2 or 0.6
		local at, total = { 0 }, 0
		for k = 2, #pts do
			total += (pts[k] - pts[k - 1]).Magnitude
			at[k] = total
		end
		local drop = {}
		for k = 2, #pts - 1 do
			local p = pts[k]
			local f = floorOf(p)
			drop[k] = 0
			if f and f < p.Y then
				local w = math.min(math.clamp(at[k] / hangA, 0, 1), math.clamp((total - at[k]) / hangB, 0, 1))
				drop[k] = (f - p.Y) * w * w * (3 - 2 * w)
			end
		end
		-- (only as far down as its length lets it: a hook up on a cliff - the cable can't run down the face and along
		-- the ground to you, it's not that long; it stays hanging from the crossbow to the hook)
		local room = len + slack
		local function lengthAt(g)
			local l, prev = 0, pts[1]
			for k = 2, #pts do
				local p = pts[k]
				if drop[k] then
					p = Vector3.new(p.X, p.Y + drop[k] * g, p.Z)
				end
				l += (p - prev).Magnitude
				prev = p
			end
			return l
		end
		local g = 1
		if lengthAt(1) > room then
			local lo, hi = 0, 1
			for _ = 1, 8 do
				local mid = (lo + hi) / 2
				if lengthAt(mid) > room then
					hi = mid
				else
					lo = mid
				end
			end
			g = lo
		end
		g *= lie
		for k = 2, #pts - 1 do
			if drop[k] ~= 0 then
				pts[k] = Vector3.new(pts[k].X, pts[k].Y + drop[k] * g, pts[k].Z)
			end
		end
	end
	-- (and every point between the ends at least that far off the ground - straight down and the lift way: points
	-- just over the ground the rays don't count as in it, but the drawn ground covers them)
	for i = 2, #pts - 1 do
		local p = pts[i]
		for _, dir in ipairs({ down, -out }) do
			local r = workspace:Raycast(p - dir * 0.05, dir * (rad + 0.05), groundParams)
			if r then
				p = r.Position + r.Normal * rad
			end
		end
		pts[i] = p
	end
	return pts
end

-- slack: how much longer the rope is than the gap (it sags by that) - eased, so the cable never jumps to a new shape;
-- the hook turns round smoothly too (let go, it doesn't flip to face home in one frame)
local function drawRig(r, from, tipCF, slack, dt, lie)
	if not from or not tipCF then
		hideRig(r)
		return
	end
	if r.hook.Parent ~= fx then
		r.hook.Parent = fx
	end
	dt = dt or 0
	r.rot = r.rot and r.rot:Lerp(tipCF.Rotation, math.min(1, dt * 14)) or tipCF.Rotation
	local cf = CFrame.new(tipCF.Position) * r.rot
	r.hook:PivotTo(cf)
	slack = math.max(0.05, slack or 0)
	r.slack = r.slack and r.slack + (slack - r.slack) * math.min(1, dt * 10) or slack
	-- (the cable runs into the hook's shaft, just behind the point)
	-- (lying on the ground or pulled up off it - eased, never in one frame)
	r.lie = (r.lie or 0) + ((lie and 1 or 0) - (r.lie or 0)) * math.min(1, dt * 6)
	local want = ropePoints(from, cf * Vector3.new(0, 0, 0.9), r.slack, -cf.LookVector, r.lie)
	-- (the drawn cable follows that shape smoothly: CABLE_N points spread evenly along it, each kept as its offset off
	-- the straight line between the ends and eased toward the new one - the hook biting, lying down, pulled up, a
	-- point lifted over a bump: a quick swing, never a jump; the ends (the crossbow, the hook) never lag)
	local N = C.CABLE_N
	local A, B = want[1], want[#want]
	local cum, total = { 0 }, 0
	for i = 2, #want do
		total += (want[i] - want[i - 1]).Magnitude
		cum[i] = total
	end
	local k = math.min(1, dt * C.CABLE_EASE)
	local fresh = r.off == nil
	r.off = r.off or {}
	local pts = {}
	local seg = 2
	for i = 1, N do
		local t = (i - 1) / (N - 1)
		local s = total * t
		while seg < #want and cum[seg] < s do
			seg += 1
		end
		local span = cum[seg] - cum[seg - 1]
		local at = span > 1e-4 and want[seg - 1]:Lerp(want[seg], (s - cum[seg - 1]) / span) or want[seg]
		local base = A:Lerp(B, t)
		local o = at - base
		if not fresh and r.off[i] then
			o = r.off[i] + (o - r.off[i]) * k
		end
		if i == 1 or i == N then
			o = Vector3.zero
		end
		r.off[i] = o
		pts[i] = base + o
	end
	local count = #pts - 1
	for i = 1, count do
		local rod = r.rods[i]
		if not rod then
			rod = ROD:Clone()
			rod.Parent = r.cable
			r.rods[i] = rod
		elseif i > r.used then
			rod.Transparency = 0
		end
		local p0, p1 = pts[i], pts[i + 1]
		local d = (p1 - p0).Magnitude
		rod.Size = Vector3.new(math.max(d, 0.001), C.CABLE_W, C.CABLE_W) -- (end to end: the bends are rounded by a ball)
		rod.CFrame = d > 1e-3 and CFrame.lookAt((p0 + p1) / 2, p1) * CFrame.Angles(0, math.pi / 2, 0) or CFrame.new(p0)
		if i > 1 then
			local knot = r.knots[i]
			if not knot then
				knot = KNOT:Clone()
				knot.Parent = r.cable
				r.knots[i] = knot
			elseif i > r.used then
				knot.Transparency = 0
			end
			knot.CFrame = CFrame.new(p0)
		end
	end
	for i = count + 1, r.used do
		r.rods[i].Transparency = 1
		if r.knots[i] then
			r.knots[i].Transparency = 1
		end
	end
	r.used = count
	if not r.shown then
		r.shown = true
		r.cable.Parent = fx
	end
end

-- ---- where the cable leaves a crossbow: the first-person one (CrossbowPose), else the one in the hand
local function toolMuzzle(character)
	local tool = character and character:FindFirstChildOfClass("Tool")
	local h = tool and tool:GetAttribute("ViewModel") == VM_NAME and tool:FindFirstChild("Handle")
	local m = h and h:FindFirstChild("Muzzle")
	if m then
		return m.WorldPosition
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position + Vector3.new(0, 1, 0) or nil
end
local function myMuzzle()
	local vm = shared.GrappleVMMuzzle
	local cam = workspace.CurrentCamera
	if vm and vm.Parent and cam then
		-- (where the crossbow really is: the view model is drawn VM_SCALE size, that close to the eye - the same spot on
		-- the screen, a real distance off; the rope / hook start there, not against the camera)
		local eye = cam.CFrame.Position
		local at = eye + (vm.WorldPosition - eye) / C.VM_SCALE
		-- (facing up a slope / at a wall that point is in the ground: brought back along the eye's line to where it
		-- meets it - the same spot on the screen; from inside the ground the cable couldn't be laid over it)
		ropeFilter()
		local block = workspace:Raycast(eye, at - eye, ropeParams)
		if block then
			at = block.Position + (eye - block.Position).Unit * 0.25
		end
		return at, true
	end
	return toolMuzzle(player.Character), false
end

-- ---- you
local S = { state = "loaded", reel = 0, reelRate = 0, firedAt = nil, reloadAt = nil, hookWorld = nil }
shared.Grapple = S
local H = {} -- the hook in flight / in something: pos, vel, travelled, part, offset, len, dir
local mine = newRig()
hideRig(mine)
local reelHeld, lowerHeld = false, false
local boostT -- (the jump boost going on: { untilT, dir, overY })
local reelSound
local tool, toolConns = nil, {}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false
local function refreshRay()
	local list = { fx, workspace.CurrentCamera }
	if player.Character then
		table.insert(list, player.Character)
	end
	for _, n in ipairs({ "BowFx", "StuckArrows", "GrappleFx" }) do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(list, f)
		end
	end
	rayParams.FilterDescendantsInstances = list
end

local function setState(st)
	S.state = st
	player:SetAttribute("Grappling", st == "attached" or nil)
end

local function stopReel()
	if reelSound then
		reelSound.Parent:Destroy()
		reelSound = nil
	end
end

-- where a hook comes back to: a steady point on that player's body (not the camera - it swung with the view)
local function homeOf(character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.CFrame * C.HOME or nil, root and root.AssemblyLinearVelocity or nil
end

-- the hook wound back in, one step: its speed eases toward RETURN_SPEED, straight at the crossbow - true once home
-- (dragged over the ground / a crest it slides along it, not through it; held up in a hollow, it comes on through)
local function windStep(t, to, dt, carry)
	local d = to - t.pos
	local dist = d.Magnitude
	local want = (dist > 0.01 and d / dist * C.RETURN_SPEED or Vector3.zero) + (carry or Vector3.zero)
	t.rvel = (t.rvel or Vector3.zero):Lerp(want, math.min(1, dt * C.RETURN_EASE))
	local step = t.rvel * dt
	if dist <= math.max(step.Magnitude, 0.5) + C.HOME_R then
		return true
	end
	if (t.stuck or 0) < 0.8 and step.Magnitude > 1e-3 then
		local hit = workspace:Raycast(t.pos, step, ropeParams)
		if hit then
			local nrm = hit.Normal
			t.rvel -= nrm * math.min(0, t.rvel:Dot(nrm))
			local rest = step - nrm * step:Dot(nrm)
			local p = hit.Position + nrm * 0.3
			local hit2 = workspace:Raycast(p, rest, ropeParams)
			t.pos = hit2 and hit2.Position + hit2.Normal * 0.3 or p + rest
			local gain = dist - (to - t.pos).Magnitude
			t.stuck = gain < C.RETURN_SPEED * dt * 0.15 and (t.stuck or 0) + dt or math.max(0, (t.stuck or 0) - dt)
			return false
		end
	end
	t.pos += step
	return false
end

local function anchorCF()
	if H.part then
		if not H.part.Parent or not H.part:IsDescendantOf(workspace) then
			return nil
		end
		return H.part.CFrame * H.offset
	end
	return H.tipCF
end

-- the hook gives up (missed / let go / the thing it was in is gone): wound back in
local function windBack(tell)
	if S.state ~= "flying" and S.state ~= "attached" then
		return
	end
	stopReel()
	-- (it keeps its flight for a moment - at full stretch it slows and turns round; from a hold it starts from still,
	-- pulled out of what it was in)
	H.rvel = S.state == "flying" and H.vel * 0.25 or Vector3.zero -- (the cable jerks it at full stretch)
	H.stuck = 0
	local a = S.state == "attached" and anchorCF()
	if a then
		H.pos = a.Position - a.LookVector * 0.35
	end
	setState("returning")
	S.reel, S.reelRate = 0, -30
	H.part, H.offset = nil, nil
	if tell then
		event:FireServer("release")
	end
end

-- straight back to loaded, nothing shown (unequipped / died)
local function reset()
	local was = S.state
	stopReel()
	setState("loaded")
	S.reel, S.reelRate, S.hookWorld = 0, 0, nil
	H = {}
	hideRig(mine)
	reelHeld, lowerHeld = false, false
	if was ~= "loaded" then
		event:FireServer("loaded")
	end
end
-- put away (another tool / nothing in hand): a hook out is let go - its cable can't stay without the crossbow - but the
-- cooldown runs on from where it was: switching tools no longer makes it ready at once (user 2026-11-30). A reload
-- already going keeps going (its own timer sets "loaded")
local function putAway()
	reelHeld, lowerHeld = false, false
	if S.state == "loaded" or S.state == "reload" then
		return
	end
	stopReel()
	S.reel, S.reelRate, S.hookWorld = 0, 0, nil
	H = {}
	hideRig(mine)
	setState("reload")
	S.reloadAt = os.clock()
	event:FireServer("loaded") -- (everyone else: the hook gone, as reset)
	local at = S.reloadAt
	task.delay(C.COOLDOWN, function()
		if S.state == "reload" and S.reloadAt == at then
			setState("loaded")
		end
	end)
end

-- where the crosshair points: the middle of the screen in first person, the mouse otherwise (as BowClient's crosshair)
local function aimRay()
	local cam = workspace.CurrentCamera
	local first = shared.GrappleVMMuzzle ~= nil
	-- (2026-12-04, user: "center the cursor for the mobile players in middle so the cursor cant move") a phone / tablet (touch, no mouse): the middle of the screen, like first person
	local at = (first or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)) and cam.ViewportSize / 2 or UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(at.X, at.Y)
	return ray.Origin, ray.Direction
end

local function fire()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	-- (not while knocked down by an animal / sitting - it pulled a ragdolled body out of a maul, 2026-11-30)
	if S.state ~= "loaded" or not root or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Ragdolled") == true
		or humanoid.Sit then
		return
	end
	refreshRay()
	local o, d = aimRay()
	local reach = C.RANGE + (o - root.Position).Magnitude
	local hit = workspace:Raycast(o, d * reach, rayParams)
	local target = hit and hit.Position or (o + d * reach)
	local from = myMuzzle()
	if not from then
		return
	end
	-- (right against a wall the crossbow's front is inside it: the hook starts where the eye's line to it meets the wall)
	local block = workspace:Raycast(o, from - o, rayParams)
	if block then
		from = block.Position + (o - block.Position).Unit * 0.25
	end
	local dir = target - from
	dir = dir.Magnitude > 0.01 and dir.Unit or d
	H = { pos = from, vel = dir * C.HOOK_SPEED, travelled = 0, dir = dir }
	S.hookWorld = from
	S.firedAt = os.clock()
	S.reel, S.reelRate = 0, 30
	setState("flying")
	playAt(from, "shot")
	playAt(from, "fly")
	event:FireServer("fire", from, dir)
end

-- a live animal (an SKM_ model, or one its brain tags - the chimp), not a body lying dead (AnimalCorpses): the hook
-- doesn't hold in it - you were dragged along on them (user 2026-11-30)
local ANIMAL_TAGS = { "Chimp", "ChimpAI", "Cow", "Buffalo", "Reindeer", "Deer", "Hippo", "Lion", "Tiger", "Boar", "Pig",
	"Panda", "Bear", "Giraffe", "Elephant", "Wolf", "Starfish", "Shark", "Orca", "Hen", "Pigeon", "Whale", "Eagle" }
local function livingAnimal(part)
	local m = part and part:FindFirstAncestorOfClass("Model")
	local tags = game:GetService("CollectionService")
	while m and m ~= workspace do
		if m.Parent and m.Parent.Name:sub(1, 13) == "AnimalCorpses" then
			return false
		end
		if m.Name:sub(1, 4) == "SKM_" then
			return true
		end
		for _, t in ipairs(ANIMAL_TAGS) do
			if tags:HasTag(m, t) then
				return true
			end
		end
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
	end
	return false
end

local function attach(r)
	local part = r.Instance
	local dir = H.vel.Magnitude > 0.01 and H.vel.Unit or H.dir
	local tip = r.Position + dir * 0.15 -- (the point a little into it)
	local cf = CFrame.lookAt(tip, tip + dir)
	-- (it stays in moving things - an animal, a player, a boat: their part; the ground / a rock: just there)
	local model = part and part:FindFirstAncestorOfClass("Model")
	local moving = part ~= nil and part ~= workspace.Terrain
		and (not part.Anchored or (model ~= nil and model.Name:sub(1, 4) == "SKM_"))
	if moving then
		H.part, H.offset = part, part.CFrame:ToObjectSpace(cf)
		H.tipCF = nil
	else
		H.part, H.offset, H.tipCF = nil, nil, cf
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	H.len = root and math.min(C.MAX_LEN, (root.Position - tip).Magnitude + 0.5) or C.MAX_LEN
	H.pos = tip
	S.hookWorld = tip
	S.reel, S.reelRate = 0, 0
	setState("attached")
	playAt(tip, "hit")
	event:FireServer("attach", tip, dir, H.part, H.offset)
end

local function letGo(boost)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local a = anchorCF()
	if boost and root and humanoid and a then
		local toHook = a.Position - root.Position
		local flat = Vector3.new(toHook.X, 0, toHook.Z)
		-- (forward = where you look; the hook's way only when looking straight up / down)
		local cam = workspace.CurrentCamera
		local look = cam and Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) or Vector3.zero
		local dir = look.Magnitude > 0.2 and look.Unit or (flat.Magnitude > 0.5 and flat.Unit or nil)
		local near = toHook.Magnitude < C.NEAR_TOP
		-- (near the top: up enough for the legs to clear the hook's height, then in over the edge; lower down: a hop)
		local need = math.max(0, a.Position.Y + C.CLEAR - root.Position.Y)
		local up = near and math.clamp(math.sqrt(2 * workspace.Gravity * need) + 6, C.BOOST_UP_LOW, C.BOOST_MAX) or C.BOOST_UP_LOW
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		-- (straight up first: pushed into the face on the way up, its friction ate the climb)
		root.AssemblyLinearVelocity = Vector3.new(0, up, 0)
		boostT = { untilT = os.clock() + C.BOOST_HOLD, dir = dir, overY = near and a.Position.Y + 1.5 or -math.huge }
	end
	if root then
		playAt(root.Position, "release")
	end
	windBack(true)
	-- (C lets go: the crouch script skips this press - Grappling stays set a moment)
	player:SetAttribute("Grappling", true)
	task.delay(0.15, function()
		if S.state ~= "attached" then
			player:SetAttribute("Grappling", nil)
		end
	end)
end

-- ---- the tool
local function unhookTool()
	for _, c in ipairs(toolConns) do
		c:Disconnect()
	end
	toolConns = {}
	tool = nil
end
local function watchTool(t)
	unhookTool()
	tool = t
	table.insert(toolConns, t.Activated:Connect(function()
		if S.state == "loaded" then
			fire()
		end
		reelHeld = true
	end))
	table.insert(toolConns, t.Deactivated:Connect(function()
		reelHeld = false
	end))
end

UserInputService.InputBegan:Connect(function(input, processed)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
		lowerHeld = tool ~= nil
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 and tool and not processed then
		-- (a controller's right trigger: as the click)
		if S.state == "loaded" then
			fire()
		end
		reelHeld = true
	elseif input.KeyCode == (require(ReplicatedStorage:WaitForChild("HorizonSettings")).bind("Crouch") or Enum.KeyCode.C) and not processed and S.state == "attached" then
		letGo(false)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
		lowerHeld = false
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
		reelHeld = false
	end
end)
local lastJump = 0
UserInputService.JumpRequest:Connect(function()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if S.state ~= "attached" or not humanoid or os.clock() - lastJump < 0.3 then
		return
	end
	-- (standing on the ground with the cable slack it's an ordinary jump - the cable stays; hanging on it, or up at the
	-- hook with a foot on the edge, or pulled tight, it's the boost)
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	local a = anchorCF()
	local dist = root and a and (root.Position - a.Position).Magnitude or math.huge
	if humanoid.FloorMaterial == Enum.Material.Air or dist < C.NEAR_TOP + 2 or (H.len and dist > H.len - 0.6) then
		lastJump = os.clock()
		letGo(true)
	end
end)

-- ---- every physics step: the hook flying / held, the cable pulling you
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	-- (the tool in hand?)
	local held = character and character:FindFirstChildOfClass("Tool")
	if held and held:GetAttribute("ViewModel") ~= VM_NAME then
		held = nil
	end
	if held ~= tool then
		if held then
			watchTool(held)
		else
			unhookTool()
			putAway()
		end
	end
	if not root or not humanoid or humanoid.Health <= 0 then
		if S.state ~= "loaded" then
			reset()
		end
		return
	end
	-- (the jump boost: once over the edge's height, in toward the hook - onto the top)
	if boostT then
		if os.clock() > boostT.untilT or not boostT.dir then
			boostT = nil
		elseif root.Position.Y > boostT.overY and not workspace:Raycast(root.Position, boostT.dir * 2.5, rayParams)
			and not workspace:Raycast(root.Position - Vector3.new(0, 2.5, 0), boostT.dir * 2.5, rayParams) then
			-- (forward only with nothing right in front - chest and feet: pushed into a face, it stuck to it)
			local v = root.AssemblyLinearVelocity
			local along = v:Dot(boostT.dir)
			if along < C.BOOST_IN then
				root.AssemblyLinearVelocity = v + boostT.dir * (C.BOOST_IN - along)
			end
		end
	end

	-- (the crosshair's cooldown bar: 0 from the shot until the hook is back, then filling to 1 - ready)
	local charge = S.state == "loaded" and 1 or (S.state == "reload" and S.reloadAt and math.clamp((os.clock() - S.reloadAt) / C.COOLDOWN, 0, 1)) or 0
	if math.abs((player:GetAttribute("GrappleCharge") or 1) - charge) > 0.01 or (charge == 1 and player:GetAttribute("GrappleCharge") ~= 1) then
		player:SetAttribute("GrappleCharge", charge)
	end

	if S.state == "flying" then
		H.vel += Vector3.new(0, -C.HOOK_GRAVITY * dt, 0)
		local step = H.vel * dt
		local r = workspace:Raycast(H.pos, step, rayParams)
		if r and r.Material ~= Enum.Material.Water and livingAnimal(r.Instance) then
			-- (a live animal: it glances off and is wound back - no riding it)
			H.pos = r.Position - (H.vel.Magnitude > 0.01 and H.vel.Unit or H.dir) * 0.3
			playAt(r.Position, "hit")
			windBack(true)
		elseif r and r.Material ~= Enum.Material.Water then
			attach(r)
		elseif r then
			H.pos = r.Position
			windBack(true) -- (into the water: no hold - back it comes)
		else
			H.pos += step
			H.travelled += step.Magnitude
			if H.travelled > C.RANGE then
				windBack(true)
			end
		end
		S.hookWorld = H.pos
	elseif S.state == "attached" then
		local a = anchorCF()
		-- (knocked down / sat down while on it: it lets go and winds back)
		if not a or character:GetAttribute("Ragdolled") == true or (humanoid and humanoid.Sit) then
			windBack(true)
		else
			local P = root.Position
			local d = P - a.Position
			local dist = d.Magnitude
			if dist > C.MAX_LEN + 30 then
				windBack(true) -- (pulled far off - a respawn / a teleport)
			else
				local reelIn = reelHeld
				local letOut = lowerHeld and not reelHeld
				if reelIn then
					-- (slack out: wound in fast first - the cable comes up taut, it doesn't jump to it)
					local taut = dist + 0.5
					H.len = math.max(C.MIN_LEN, H.len > taut and math.max(taut, H.len - C.SLACK_TAKE * dt) or H.len - C.REEL_SPEED * dt)
				elseif letOut then
					H.len = math.min(C.MAX_LEN, H.len + C.LOWER_SPEED * dt)
				end
				S.reel = reelIn and 1 or (letOut and -1 or 0)
				S.reelRate = reelIn and -18 or (letOut and 14 or 0)
				-- (the reel's whirr while it turns)
				if S.reel ~= 0 and not reelSound then
					reelSound = playAt(P, "reel", true)
				elseif S.reel == 0 then
					stopReel()
				end
				if reelSound then
					reelSound.Parent.WorldPosition = P
					reelSound.PlaybackSpeed = SOUNDS.reel[3] * (reelIn and 1.15 or 0.85)
				end
				-- the cable: it can't stretch - moving away from the hook is taken out, a stretched cable pulls back in;
				-- reeling, it pulls you in at REEL_SPEED (a swing keeps its sideways speed)
				if dist > H.len and dist > 0.01 then
					S.pullAt = os.clock() -- (BoatClient: on a raft, it lets the cable move you meanwhile)
					local u = d / dist
					local v = root.AssemblyLinearVelocity
					local out = v:Dot(u)
					if out > 0 then
						v -= u * out
					end
					-- (pulled back in at most this fast - added every frame on top of the speed it already had, a big
					-- stretch stacked up to a catapult, 2026-11-30)
					local back = math.min((dist - H.len) * C.PULL_FIX, C.PULL_MAX)
					local inNow = -v:Dot(u)
					if inNow < back then
						v -= u * (back - inNow)
					end
					if reelIn then
						local inward = -v:Dot(u)
						if inward < C.REEL_SPEED then
							v -= u * (C.REEL_SPEED - inward)
						end
						-- (lifted off the ground when it pulls up)
						if humanoid.FloorMaterial ~= Enum.Material.Air and u.Y < -0.2 then
							humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
						elseif humanoid.FloorMaterial ~= Enum.Material.Air and u.Y < 0.5 then
							-- (2026-12-06, user video 16_41_51: "why the grappling hook doesnt pull me" - hooked into the
							-- deck, level with you) along the ground: a hair off it, or the walking feet hold you where
							-- you stand - dragged along it
							humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
							v = Vector3.new(v.X, math.max(v.Y, 4), v.Z)
						end
					end
					root.AssemblyLinearVelocity = v
				end
				S.hookWorld = a.Position
				H.pos = a.Position
			end
		end
	elseif S.state == "returning" then
		local to, carry = homeOf(player.Character)
		if not to then
			reset()
		else
			ropeFilter()
			if windStep(H, to, dt, carry) then
				-- home: the reload puts it on the rail
				hideRig(mine)
				setState("reload")
				S.reloadAt = os.clock()
				S.reel, S.reelRate, S.hookWorld = 0, 0, nil
				playAt(to, "reload")
				local at = S.reloadAt
				task.delay(C.COOLDOWN, function()
					if S.state == "reload" and S.reloadAt == at then
						setState("loaded")
						event:FireServer("loaded")
					end
				end)
			else
				S.hookWorld = H.pos
			end
		end
	end
end)

-- ---- everyone else's hooks (GrappleServer passes them on)
local others = {}
local function otherRig(p)
	local o = others[p]
	if not o then
		o = { rig = newRig() }
		hideRig(o.rig)
		others[p] = o
	end
	return o
end
event.OnClientEvent:Connect(function(action, who, a, b, c, d)
	if typeof(who) ~= "Instance" or not who:IsA("Player") or who == player then
		return
	end
	local o = otherRig(who)
	if action == "fire" and typeof(a) == "Vector3" and typeof(b) == "Vector3" then
		o.state, o.pos, o.vel, o.travelled, o.part, o.offset, o.tipCF = "flying", a, b.Unit * C.HOOK_SPEED, 0, nil, nil, nil
		o.stuck = 0
		playAt(a, "shot")
		playAt(a, "fly")
	elseif action == "attach" and typeof(a) == "Vector3" then
		local dir = typeof(b) == "Vector3" and b.Magnitude > 0.01 and b.Unit or Vector3.new(0, 0, -1)
		local cf = CFrame.lookAt(a, a + dir)
		if typeof(c) == "Instance" and c:IsA("BasePart") and typeof(d) == "CFrame" then
			o.part, o.offset, o.tipCF = c, d, nil
		else
			o.part, o.offset, o.tipCF = nil, nil, cf
		end
		o.state, o.pos = "attached", a
		playAt(a, "hit")
	elseif action == "release" then
		if o.state == "flying" or o.state == "attached" then
			o.rvel = o.state == "flying" and o.vel * 0.25 or Vector3.zero
			local cf = o.state == "attached" and (o.tipCF or (o.part and o.part.Parent and o.part.CFrame * o.offset))
			if cf then
				o.pos = cf.Position - cf.LookVector * 0.35 -- (pulled out of what it was in)
			end
			o.stuck = 0
			o.state = "returning"
		end
	elseif action == "loaded" then
		o.state = nil
		hideRig(o.rig)
	end
end)
Players.PlayerRemoving:Connect(function(p)
	local o = others[p]
	if o then
		o.rig.hook:Destroy()
		o.rig.cable:Destroy()
		others[p] = nil
	end
end)

-- ---- drawing: after the arms are placed (ToolViewModel is at Camera + 3)
RunService:BindToRenderStep("GrappleFx", Enum.RenderPriority.Camera.Value + 4, function(dt)
	dt = math.min(dt, 0.1)
	-- (2026-12-06, user: "fix all of them ... no lag ... same results") the rope's filter is only needed while a rope is
	-- out - yours or anyone's (everywhere else that casts with it sets it first)
	local ropeOut = S.state == "flying" or S.state == "attached" or S.state == "returning"
	if not ropeOut then
		for _, o in pairs(others) do
			if o.state then
				ropeOut = true
				break
			end
		end
	end
	if ropeOut then
		ropeFilter()
	end
	-- you
	if S.state == "flying" or S.state == "attached" or S.state == "returning" then
		local from, first = myMuzzle()
		local tipCF
		if S.state == "attached" then
			tipCF = anchorCF()
		elseif S.state == "flying" then
			tipCF = CFrame.lookAt(H.pos, H.pos + (H.vel.Magnitude > 0.01 and H.vel or H.dir))
		elseif from then
			tipCF = CFrame.lookAt(H.pos, H.pos + (H.pos - from))
		end
		local slack = 0.02 -- (paying out / wound in: taut - slack over a long cable sagged it out of view)
		local lie = false
		if S.state == "attached" and from and tipCF then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local s = root and H.len and H.len - (root.Position - tipCF.Position).Magnitude or 0
			slack = math.clamp(s, 0.05, 40)
			-- (standing and not reeling, the cable isn't pulled - it falls onto the ground from your hands and lies
			-- there up to the hook; reeling / hanging / at its full length it's pulled straight)
			local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.FloorMaterial ~= Enum.Material.Air and not reelHeld and s > 0.25 then
				slack = math.max(slack, (root.Position - tipCF.Position).Magnitude * C.CABLE_LIE)
				lie = true
			end
		end
		drawRig(mine, from, tipCF, slack, dt, lie)
	elseif mine.shown then
		hideRig(mine)
	end
	-- the others
	for p, o in pairs(others) do
		if o.state then
			local from = toolMuzzle(p.Character)
			if o.state == "flying" then
				o.vel += Vector3.new(0, -C.HOOK_GRAVITY * dt, 0)
				local step = o.vel * dt
				o.pos += step
				o.travelled += step.Magnitude
				if o.travelled > C.RANGE + 20 then
					o.rvel = o.vel * 0.25
					o.state = "returning"
				end
				drawRig(o.rig, from, CFrame.lookAt(o.pos, o.pos + o.vel), 0.02, dt)
			elseif o.state == "attached" then
				local cf = o.tipCF
				if o.part then
					cf = o.part.Parent and o.part.CFrame * o.offset or nil
				end
				if cf then
					o.pos = cf.Position
				end
				-- (standing on the ground the cable lies on it - as yours; hanging, it's pulled straight)
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				local onGround = root and workspace:Raycast(root.Position, Vector3.new(0, -3.6, 0), ropeParams)
				drawRig(o.rig, from, cf, (onGround and cf) and (root.Position - cf.Position).Magnitude * C.CABLE_LIE or 0.1, dt, onGround ~= nil)
			elseif o.state == "returning" then
				if from then
					local home, carry = homeOf(p.Character)
					if not home or windStep(o, home, dt, carry) then
						o.state = nil
						hideRig(o.rig)
					else
						drawRig(o.rig, from, CFrame.lookAt(o.pos, o.pos + (o.pos - from)), 0.02, dt)
					end
				else
					o.state = nil
					hideRig(o.rig)
				end
			end
		end
	end
end)

player.CharacterRemoving:Connect(function()
	unhookTool()
	reset()
end)
