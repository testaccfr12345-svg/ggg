-- BoatClient (StarterPlayerScripts, LocalScript) - the raft's sail on this screen (2026-12-03): the sail bones
-- (RootPart.root."sail left" / "sail center" / "sail right") belly out toward the bow - a little in any breeze, full with
-- way on (BoatSpeed from BoatServer) - and flutter lightly; nothing while the sail is gone (a foundation built over its cell).
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local RANGE = 300
local t = 0
local fill = {} -- (per raft: how full the sail is, smoothed - + toward the bow, - back toward the stern)
RunService.RenderStepped:Connect(function(dt)
	t += dt
	local cam = workspace.CurrentCamera
	for _, model in ipairs(CollectionService:GetTagged("Raft")) do
		local root = model:FindFirstChild("RootPart")
		local sail = model:FindFirstChild("Sail")
		local bones = root and root:FindFirstChild("root")
		if not (root and sail and bones) then
			continue
		end
		if cam and (cam.CFrame.Position - root.Position).Magnitude > RANGE then
			continue
		end
		local speed = tonumber(model:GetAttribute("BoatSpeed")) or 0
		-- (2026-12-03, user: "add wind effect" / "make it go back as well ... smart wind moves") the wind has a direction
		-- that wanders (slow noise) and gusts that come and go. The sail bellies out downwind: toward the bow when the wind
		-- is from astern, back toward the stern when it's from ahead - swinging through slowly as the wind shifts or the
		-- raft turns. Side-on wind = it hangs slack and flaps; a ripple runs across it from the windward edge. Under way the
		-- sail is drawing: it fills toward the bow, fuller the faster it goes.
		local gust = math.clamp(0.55 + 0.45 * math.noise(t * 0.18, 3.1), 0.15, 1)
		local dir = t * 0.045 + math.noise(t * 0.035, 7.7) * 3 -- (it comes round from every side in turn, wandering)
		local wind = Vector3.new(math.sin(dir), 0, math.cos(dir)) * gust
		local bow = root.CFrame:VectorToWorldSpace(Vector3.zAxis)
		local across = root.CFrame:VectorToWorldSpace(Vector3.xAxis)
		local way = math.clamp(speed / 18, 0, 1)
		local along = math.clamp(wind:Dot(bow) * 1.35, -1, 1) * (1 - way) + (0.6 + 0.4 * gust) * way
		local f = fill[model] or along
		f += (along - f) * math.min(1, dt * 1.2)
		fill[model] = f
		local slack = 1.25 - math.abs(f)
		local hi = math.clamp((math.abs(speed) - 18) / 30, 0, 1) -- (fast: a quick tremble runs through the taut cloth)
		local side = wind:Dot(across)
		local from = side >= 0 and 1 or -1 -- (the windward edge: the ripple starts there)
		for _, bone in ipairs(bones:GetChildren()) do
			if bone:IsA("Bone") then
				local mid = bone.Name == "sail center"
				local edge = bone.Name == "sail left" and 1 or (bone.Name == "sail right" and -1 or 0)
				local phase = -1.1 * edge * from
				local belly = (mid and 1.5 or 0.85) * f
				local flutter = (math.sin(t * 6.2 + phase) * 0.16 + math.sin(t * 11.3 + phase * 1.7) * 0.06) * slack
					+ math.sin(t * 1.6 + phase) * 0.12 * gust
					+ (math.sin(t * 19 + phase * 2.3) * 0.07 + math.sin(t * 27.5 + phase * 3.1) * 0.035) * hi
				local sway = (math.sin(t * 2.3 + phase) * 0.12 * slack + side * 0.15 * (1 - way)) * (mid and 1 or 0.6)
				local world = bow * (belly + flutter) + across * sway
				local parentCf = bone.Parent:IsA("Bone") and bone.Parent.TransformedWorldCFrame or root.CFrame
				local boneRest = parentCf * bone.CFrame
				bone.Transform = CFrame.new(boneRest:VectorToObjectSpace(world))
			end
		end
	end
end)

-- (2026-12-03, user: "make the boat float on water ... floats and moves as well, make sure when something is placed it
-- doesnt get frozen") moored, the raft still rides the swell on this screen: it and everything built on it heave, pitch
-- and roll a little round the spot it's moored at (RaftFrame - the building grid stays there, the server keeps it
-- anchored). A piece placed on it joins in at once; a piece the server moves (a door swinging) is followed, not frozen.
-- (2026-12-05, user: "lag when im near raft") 150: the swell is 0.2 stud - nothing to see further off, and every part of
-- the raft and its builds is moved each frame while it rides it
local BOB_RANGE = 150
-- (UPDATE 144, 2026-12-07, user: "fix this" - a big build rocking: each of ~840 parts moved every frame was ~5 ms a frame
-- on a fast PC, more on an iPad) a moored raft with more parts than this (its own and its builds') stops riding the swell:
-- it eases still over ~1 s and is then left where the server has it - nothing is moved per frame. Fewer again (pieces
-- taken down): it eases back onto the swell
local STILL_PARTS = 300
local bobs = {}
-- (2026-12-05, user video 08_40_31: "boat snaps and tweaks ... more aggresively tweaks when i sit to drive it") let go by
-- the server (someone took the helm): Moored went false while it was still anchored here a frame or two - it was rocked on
-- meanwhile, and the server's own setting-off place was taken as a piece moved on the raft and put on the swell again: the
-- swell twice (lag test: 0.24 stud and 0.7 deg in one frame, then drifting back; in the video the builds flew about for
-- two frames). Once a rocking raft is let go it's left to the server's places till it's unanchored here
local freed = {}
-- (and moored again - the helm left, it drifted to a stop) it was drawn where its physics had it, a little off the swell's
-- own pose (lag test: 0.1 stud and 0.3 deg - more with the server's physics shown late): from there it eases onto the
-- swell over 0.6 s instead of in one frame
local shown = {}
local EASE = 0.6
local function sameCF(a, b)
	return (a.Position - b.Position).Magnitude < 0.005 and a.LookVector:Dot(b.LookVector) > 0.99999
		and a.UpVector:Dot(b.UpVector) > 0.99999
end
local function track(b, p)
	if b.parts[p] or not p.Anchored then
		return
	end
	local e = { rel = b.base:ToObjectSpace(p.CFrame), set = p.CFrame }
	-- (UPDATE 143, 2026-12-06, user: "when theres so much build its so laggy" - Edit test, 840 parts: this listener ran for
	-- every part on every frame's swell move, ~3 ms a frame) it listens to Position: the swell's BulkMoveTo
	-- (FireCFrameChanged) fires only CFrame, a place the server writes fires Position as well (play test) - it runs only then
	e.conn = p:GetPropertyChangedSignal("Position"):Connect(function()
		if p.CFrame == e.set then
			return -- (this screen's own move: track / a server move put on the raft below)
		end
		if b.prov then
			return -- (just moored, its Moored not here yet: the server's level place arriving - see prov below)
		end
		if not p.Anchored or (b.attr and b.model:GetAttribute("Moored") ~= true) then
			return -- (let go: the server's place stands - see freed)
		end
		if not sameCF(p.CFrame, e.set) then
			e.rel = b.base:ToObjectSpace(p.CFrame) -- (moved by the server: a door swinging...)
			e.set = p.CFrame
			-- (2026-12-04, user: "when something gets alligned the walls glitchs") a piece placed reshapes the walls and
			-- posts round it on the server - each part came in where the raft is moored, still, and stood there a frame
			-- while the rest rocked: it goes onto the raft where it's shown at once
			if b.f then
				e.set = b.f * e.rel
				p.CFrame = e.set
			end
		end
	end)
	b.parts[p] = e
	if b.f then
		e.set = b.f * e.rel
		p.CFrame = e.set
	end
end
local function scan(model, b)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			track(b, p)
		end
	end
	-- the builds on it: the raft's own platforms and whatever stands in its area (BoatServer's RaftBoxMin / RaftBoxMax)
	local folder = workspace:FindFirstChild("Buildings")
	local lo, hi = model:GetAttribute("RaftBoxMin"), model:GetAttribute("RaftBoxMax")
	if folder and typeof(lo) == "Vector3" and typeof(hi) == "Vector3" then
		local id = model:GetAttribute("RaftId")
		for _, m in folder:GetChildren() do
			local on = id ~= nil and m:GetAttribute("Raft") == id
			-- (2026-12-05, multiplayer scan: two rafts moored side by side both rocked a build in both their areas - it shook
			-- and crept off its spot; another raft's builds aren't this one's)
			local other = m:GetAttribute("Raft") or m:GetAttribute("OnRaft")
			if not on and (other == nil or other == id) then
				-- (2026-12-05, scan: its stored place, not GetPivot on every build of the map; far off: not on it)
				local cfA = m:GetAttribute("CF")
				local pos = typeof(cfA) == "CFrame" and cfA.Position
					or (m:IsA("Model") and m:GetPivot().Position or (m:IsA("BasePart") and m.Position))
				if pos and (pos - b.base.Position).Magnitude > 150 then
					pos = nil
				end
				if pos then
					local c = b.base:PointToObjectSpace(pos)
					on = c.X >= lo.X and c.X <= hi.X and c.Z >= lo.Z and c.Z <= hi.Z and c.Y >= -2 and c.Y <= hi.Y
				end
			end
			if on then
				if m:IsA("BasePart") then
					track(b, m)
				end
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						track(b, p)
					end
				end
			end
		end
	end
	local deps = workspace:FindFirstChild("Deployables")
	local id = model:GetAttribute("RaftId")
	if deps and id ~= nil and typeof(lo) == "Vector3" and typeof(hi) == "Vector3" then
		for _, m in deps:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("Raft") == id then
				local c = b.base:PointToObjectSpace(m:GetPivot().Position)
				if c.X >= lo.X and c.X <= hi.X and c.Z >= lo.Z and c.Z <= hi.Z and c.Y >= -2 and c.Y <= hi.Y then
					for _, p in m:GetDescendants() do
						if p:IsA("BasePart") then
							track(b, p)
						end
					end
				end
			end
		end
	end
	local n = 0
	for p, e in b.parts do
		if not p:IsDescendantOf(workspace) or not p.Anchored then
			e.conn:Disconnect()
			b.parts[p] = nil
		else
			n += 1
		end
	end
	b.count = n -- (UPDATE 144: how big it is - STILL_PARTS)
end
local carryOn -- (below)
local function stopBob(model, restore)
	local b = bobs[model]
	if not b then
		return
	end
	bobs[model] = nil
	-- (2026-12-05, user video 16_42_51: "after im ontop of tall building i slide") put back still: whoever stands on it
	-- goes with it - high up that's half a stud
	if restore and b.f then
		carryOn(b, b.f, b.base)
	end
	local parts, cfs = {}, {}
	for p, e in b.parts do
		e.conn:Disconnect()
		if restore and p:IsDescendantOf(workspace) then
			table.insert(parts, p)
			table.insert(cfs, b.base * e.rel)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
local function dirtyAll()
	for _, b in bobs do
		b.dirty = true
	end
end
task.spawn(function()
	local deps = workspace:WaitForChild("Deployables", 60)
	if deps then
		deps.ChildAdded:Connect(function(m)
			if m:GetAttribute("Raft") ~= nil then
				task.defer(dirtyAll)
			end
		end)
	end
end)
task.spawn(function()
	local folder = workspace:WaitForChild("Buildings", 60)
	if folder then
		folder.ChildAdded:Connect(function(m)
			-- (a piece just placed: it rocks with the raft from the next frame - its parts come in through DescendantAdded
			-- below, which scans; only a piece without parts yet needs this - 2026-12-05, scan: it was a 2nd full scan)
			if not m:FindFirstChildWhichIsA("BasePart", true) and not m:IsA("BasePart") then
				task.defer(dirtyAll)
			end
		end)
		-- (2026-12-04) and a part added inside a piece (a corner post the server rebuilds as pieces go up) - it stood
		-- still up to half a second while the walls round it rocked
		local scanSoon = false
		folder.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") then
				-- (2026-12-05: no dirtyAll here too - it ran a second full scan the next frame after this one)
				-- (2026-12-04) and taken on before this frame is drawn (a post rebuilt as a piece goes up showed a frame
				-- where the raft is moored - "the walls glitch"), once for all the parts that came in together
				if not scanSoon then
					scanSoon = true
					task.defer(function()
						scanSoon = false
						for model, b in bobs do
							scan(model, b)
						end
					end)
				end
			end
		end)
	end
end)
-- (2026-12-05, user video 07_24_44: "while the boat is floating ... im ontop of builds i slide like this while standing
-- still") the swell is drawn by moving the raft's parts (no speed in them), so physics doesn't carry whoever stands on
-- them - high up on a build the floor swayed back and forth under a player standing still. Standing on one of them, this
-- screen's character goes with it: the same move as the part under its feet, each frame
local carryParams = RaycastParams.new()
carryParams.FilterType = Enum.RaycastFilterType.Exclude
carryParams.IgnoreWater = true
-- (2026-12-05, user video 10_05_34: "i still slide after theres like a lot of big build on boat") the floor under it
-- is found with a character-wide box, not one line from its middle - on a big build's upper floor that line often went
-- down a seam between two floor pieces (or past an edge) and found nothing near: not carried, it slid. And it's carried
-- whenever that floor is right under its feet, not only while Roblox calls it standing - the floor rocking up into
-- its feet made it "in the air" for a frame now and then high up, each such frame a bit of slide
carryOn = function(b, from, to)
	local char = game:GetService("Players").LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = hum and hum.RootPart
	-- (UPDATE 287: shared.SeatPredict - E on a raft seat sits you on this screen before the server's seat weld is here -
	-- counts as seated here and in the two holds below)
	if not hrp or hrp.Anchored or hum.Health <= 0 or hum.SeatPart or shared.SeatPredict then
		b.hold = nil
		return
	end
	carryParams.FilterDescendantsInstances = { char }
	local hit = workspace:Blockcast(hrp.CFrame, Vector3.new(1.8, 0.5, 0.9), Vector3.new(0, -(4.5 + hum.HipHeight), 0), carryParams)
	if hit and b.parts[hit.Instance] then
		local p = hrp.Position
		local np = (to * from:Inverse()) * p
		-- (2026-12-06, user screenshot + play test log: "look how much i slided" - standing still on the moored raft it
		-- crept ~0.6 stud in 40 s; sailing, where its place is kept in the raft's space, 0.000 in 22 s) standing still
		-- (not walking, on its feet), its place is now held in the swell's own space the same way - physics nudging it
		-- each sway can't add up. Walking, jumping or stepping off lets go
		if hum.MoveDirection.Magnitude < 0.01 and hum:GetState() == Enum.HumanoidStateType.Running then
			if not b.hold then
				-- (2026-12-06, user video 10_27_52: "my legs still go under ground" - play test: held 0.16 - 0.27 stud into the deck,
				-- taken from wherever physics had it the frame it stopped) taken at its standing height over the deck under it
				local leg = hum.RigType == Enum.HumanoidRigType.R6 and char:FindFirstChild("Left Leg")
				local stand = hrp.Size.Y / 2 + (leg and leg.Size.Y or hum.HipHeight)
				local floorY = ((to * from:Inverse()) * hit.Position).Y
				-- (2026-12-06, user video 10_38_41: "a bump when the boat stopped" - play test: put at that height from 0.018 stud over
				-- the deck to 0.044 in one frame, the view with it) only lifted when sunk into it; standing on it, it stays as it is
				b.hold = to:PointToObjectSpace(Vector3.new(np.X, math.max(np.Y, floorY + stand - 0.05), np.Z))
			end
			-- (2026-12-06, user video 09_52_28: "my camera twitching up and down and my body as well" - play test: standing
			-- still it dropped ~0.017 stud every ~0.27 s, physics catching it on the moved deck a hair late) its height is held
			-- too, its fall speed cleared: carried as a fixed point of the deck while it stands still
			np = to:PointToWorldSpace(b.hold)
			hrp.AssemblyLinearVelocity = Vector3.zero
		else
			b.hold = nil
		end
		hrp.CFrame += np - p
	else
		b.hold = nil
	end
end
-- (2026-12-06, user: "while i stand still my player tweaks out" - play test) the camera is placed before PreRender, from
-- where physics left the character this frame (dropping a hair under gravity, ~0.016 stud) - the hold below put it back
-- only after: the view bobbed every frame. Held standing still, it's put back on its spot (on last frame's swell) just
-- before the camera moves too
RunService:BindToRenderStep("RaftHoldBeforeCamera", Enum.RenderPriority.Camera.Value - 1, function()
	local char = game:GetService("Players").LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = hum and hum.RootPart
	if not hrp or hrp.Anchored or hum.SeatPart or shared.SeatPredict or hum.MoveDirection.Magnitude >= 0.01
		or hum:GetState() ~= Enum.HumanoidStateType.Running then
		return
	end
	for _, b in bobs do
		if b.hold and b.f then
			hrp.CFrame += b.f:PointToWorldSpace(b.hold) - hrp.Position
			hrp.AssemblyLinearVelocity = Vector3.zero
			break
		end
	end
end)
local scanAt = 0
-- (2026-12-04) before this frame is drawn (was after it: PreSimulation) - a raft just moored is drawn on the swell from
-- its first frame
RunService.PreRender:Connect(function()
	local cam = workspace.CurrentCamera
	local now = os.clock()
	local rescan = now - scanAt > 2 -- (2026-12-05: was 0.5 - every build in the map walked twice a second; pieces placed
	-- are taken on by the Buildings events below at once anyway)
	if rescan then
		scanAt = now
		-- (2026-12-05, scan: a raft taken away / streamed out was never forgotten - its pieces stayed watched, frozen on its
		-- last swell, and a new raft moored there fought it over them)
		for model in bobs do
			if not model.Parent or not CollectionService:HasTag(model, "Raft") then
				stopBob(model, false)
			end
		end
		for _, t in { freed, shown, fill } do
			for model in t do
				if not model.Parent then
					t[model] = nil
				end
			end
		end
	end
	for _, model in ipairs(CollectionService:GetTagged("Raft")) do
		local base = model:GetAttribute("RaftFrame")
		local moored = model:GetAttribute("Moored") == true
		local b = bobs[model]
		-- (2026-12-04, user video 09_04_25: "after it stopped and boat is calming down it twitch one last time") the server
		-- moors it level and anchored; that reached this screen a frame or two before its Moored / RaftFrame did, and it
		-- was drawn level - off the swell it had been riding - till then (play test: 0.8 deg and 0.1 stud, then back).
		-- Anchored is moored already: it rides the swell round the spot it was put at (its new RaftFrame) from that frame
		local rootPart = model:FindFirstChild("RootPart")
		local was = shown[model]
		if rootPart and not rootPart.Anchored then
			shown[model] = { cf = rootPart.CFrame, at = os.clock() }
		end
		if b and b.attr and not moored then
			freed[model] = true
		elseif moored or (rootPart and not rootPart.Anchored) then
			freed[model] = nil
		end
		local prov = false
		if not moored and typeof(base) == "CFrame" and rootPart and rootPart.Anchored and not freed[model] then
			moored, base = true, b and b.base or rootPart.CFrame
			prov = true
		end
		local on = moored and typeof(base) == "CFrame" and cam ~= nil
			and (cam.CFrame.Position - base.Position).Magnitude < BOB_RANGE
		if b and (not on or not sameCF(b.base, base)) then
			-- (out of range: put it back where it lies; set sail / moored elsewhere: the server's places take over)
			-- (the same spot = within sameCF: the RaftFrame that comes after it is the root's anchored spot it took)
			stopBob(model, model:GetAttribute("Moored") == true and sameCF(b.base, base))
			was = on and b.f and { cf = b.f, at = os.clock() } or was -- (put again round another spot: from where it was drawn)
			b = nil
		end
		if on then
			if not b then
				b = { base = base, parts = {}, model = model }
				bobs[model] = b
				scan(model, b)
				if was and os.clock() - was.at < 0.3 then
					b.easeFrom, b.easeAt = was.cf, os.clock()
				end
			elseif rescan or b.dirty then
				b.dirty = false
				scan(model, b)
			end
			if model:GetAttribute("Moored") == true then
				b.attr = true -- (moored by the server - not only anchored here for a build while it sails)
			end
			-- (2026-12-06, user video 10_24_54: "when the raft stopped it bugged" - play test log) the server anchors it and moves
			-- it level in one go, but here "Anchored" came a frame before that level place, and Moored / RaftFrame ~30 ms after:
			-- the level place was taken as the server moving each piece, and the raft was drawn 0.5 deg off for 4 frames, then
			-- snapped back. Till Moored is here, the server's place for its root moves the whole swell's centre with it (the
			-- pieces keep their places on it) and the ease goes on from where it was drawn - no jump
			b.prov = prov
			local re = prov and rootPart and b.parts[rootPart]
			if re and not sameCF(rootPart.CFrame, re.set) then
				b.base = rootPart.CFrame * re.rel:Inverse()
				base = b.base
				b.easeOff = nil
			end
			-- the swell: the very waves BoatServer rides it on under way (the server's clock + its SwellPhase) - so
			-- mooring / setting off never jumps (2026-12-03, user: "smoother float")
			-- (2026-12-04, user video 07_00_06: "the boat sometimes tweak ... it gets a jump a little bit snap ... by itself")
			-- the game froze a moment there (the sea's waves jumped too - half a second and more in one frame); the swell's
			-- clock went on meanwhile, so the raft jumped to where it had got to. After such a hitch it catches up within
			-- about half a second instead (2.5x speed), then rides the same clock again.
			local target = workspace:GetServerTimeNow() + (tonumber(model:GetAttribute("SwellPhase")) or 0)
			local now = os.clock()
			local step = math.min(now - (b.clock or now), 1 / 20)
			b.clock = now
			local st = b.st and b.st + step or target
			local behind = target - st
			st = (behind < 0 or behind > 10) and target or st + math.min(behind, step * 1.5)
			b.st = st
			local heave = math.sin(st * 0.9) * 0.2 + math.sin(st * 0.37 + 2) * 0.12
			local pitch = math.rad(0.8) * math.sin(st * 0.62) + math.rad(0.25) * math.sin(st * 1.15 + 1)
			local roll = math.rad(1.1) * math.sin(st * 0.5 + 0.5) + math.rad(0.3) * math.sin(st * 1.05 + 2)
			-- (2026-12-05) built out, it rocks less - BoatServer's SwellScale (roll, pitch), eased in over ~1 s when a
			-- platform changes it (its far edge stayed under the water: "platforms go down ... z clipping")
			local k = model:GetAttribute("SwellScale")
			if typeof(k) == "Vector2" then
				b.k = b.k and b.k:Lerp(k, math.min(1, step * 2)) or k
				pitch, roll = pitch * b.k.Y, roll * b.k.X
			end
			-- (UPDATE 144) a big one: the swell eases out (1 s), and back in when it's small again
			local want = (b.count or 0) > STILL_PARTS and 0 or 1
			b.amp = b.amp and (b.amp < want and math.min(want, b.amp + step) or math.max(want, b.amp - step)) or want
			heave, pitch, roll = heave * b.amp, pitch * b.amp, roll * b.amp
			local f = base * CFrame.new(0, heave, 0) * CFrame.Angles(pitch, 0, roll)
			if b.easeFrom then
				local k = (os.clock() - b.easeAt) / EASE
				if not b.easeOff then
					local off = f:Inverse() * b.easeFrom
					local _, angle = off:ToAxisAngle()
					if off.Position.Magnitude < 3 and math.abs(angle) < math.rad(10) then
						b.easeOff = off
					else
						b.easeFrom = nil -- (far off - a teleport, not a drift: no easing)
					end
				end
				if k >= 1 or not b.easeOff then
					b.easeFrom, b.easeOff = nil, nil
				else
					f = f * b.easeOff:Lerp(CFrame.identity, k * k * (3 - 2 * k))
				end
			end
			-- (2026-12-05, user video 16_42_51: "after im ontop of tall building i slide") its first frame on the swell too
			-- (it starts / starts again: the camera back in range, moored again) - the parts were where base puts them; the
			-- player wasn't carried that frame, ~0.5 stud off on a top floor (Edit test with this script)
			-- (2026-12-06, user: "when the boat slows down and stops it tweaks out for a second" - play test log) its first frame on
			-- the swell after mooring: the character stood on the raft where its physics had it (easeFrom), not on the level
			-- spot the server put it at - carried from level it went 0.22 stud down into the deck (the hold then kept it there)
			-- (UPDATE 144) still: put where the server has it once, then nothing to carry or move while it stays still
			if b.amp == 0 and not b.easeFrom then
				if b.f == base then
					-- (UPDATE 145, 2026-12-07, user: "i teleport back to my spot when i move" - play test: each time they stopped
					-- walking they were put back where they stood when it went still) carryOn doesn't run while it's still, so
					-- its hold (the standing spot) was never let go by walking and RaftHoldBeforeCamera kept putting them on it -
					-- still, nothing holds anyone
					b.hold = nil
					continue
				end
				f = base
			end
			carryOn(b, b.f or b.easeFrom or b.base, f)
			b.f = f
			local parts, cfs = {}, {}
			for p, e in b.parts do
				if p.Parent and p.Anchored then -- (2026-12-05, scan: one gone since the last scan is left out)
					local cf = f * e.rel
					e.set = cf
					table.insert(parts, p)
					table.insert(cfs, cf)
				else
					b.dirty = true
				end
			end
			if #parts > 0 then
				-- (2026-12-05, lag near the raft) the parts' listeners (track) don't run for this move (UPDATE 143: they
				-- listen to Position, which FireCFrameChanged doesn't fire)
				local moved = pcall(workspace.BulkMoveTo, workspace, parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
				if not moved then
					b.dirty = true
				end
			end
		end
	end
end)
-- (2026-12-04, user video 10_34_32: "when is it boat goes like that in water then goes up") the moment a moored raft is
-- let go (someone takes the helm), this screen put it somewhere else - its own old idea of where the loose raft was:
-- 3-4 studs down or 10-15 up in play tests with lag (in Studio's own play hardly at all). The driver's screen runs the
-- raft from there, so it sank (or rose) and the float brought it back at its 8 studs/s. For a moment after it's let go,
-- a raft found over 2 studs from where it was just shown moored is put back there, before physics runs.
local letGo = {}
RunService.PreSimulation:Connect(function()
	for _, model in ipairs(CollectionService:GetTagged("Raft")) do
		local rootPart = model:FindFirstChild("RootPart")
		if rootPart then
			local g = letGo[model]
			if rootPart.Anchored then
				if g then
					g.cf, g.since = rootPart.CFrame, nil
				else
					letGo[model] = { cf = rootPart.CFrame }
				end
			elseif g then
				local now = os.clock()
				g.since = g.since or now
				if now - g.since > 0.8 then
					letGo[model] = nil
				elseif (rootPart.Position - g.cf.Position).Magnitude > 2 then
					rootPart.CFrame = g.cf
					rootPart.AssemblyLinearVelocity, rootPart.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
				end
			end
		end
	end
	for model in letGo do
		if not model.Parent then
			letGo[model] = nil
		end
	end
end)

-- (2026-12-03) players standing on a raft are carried by Roblox's own physics (the raft is a real moving body while it
-- sails - play test: a stander slid under 1 stud in 14 s of driving and turning). A script moving the character on top of
-- that carried them twice and fought their falling (user: "the gravity its kinda bugged") - so there is none.

-- (2026-12-03) jumping / standing on a sailing raft - user: "when i jump i go back", "keep going in same speed like real
-- life", "sometimes it glitch", "now when i jump i go to front", "when i stand on a player i fall", "find how pro devs fix
-- this". Why every earlier try drifted a little: the raft is a PHYSICS body, so Roblox's physics already carries whoever
-- stands on it - but only well for the player whose screen runs the raft's physics (the driver); everyone else slides
-- (DevForum "Attaching players to moving physics-based parts"). Adding the raft's move on top (the Jailbreak train
-- script, made for CFrame-moved platforms) moves them twice, and switching between "physics carries" and "script
-- carries" at take-off / landing always left a bit behind or in front.
-- So now (as that thread concludes): while the character is on the raft, on another player who's on it, or in the air
-- above it after leaving it, its place is kept IN THE RAFT'S OWN SPACE and set every frame after physics (before the
-- frame is drawn) - never added on top of anything. Only its own walking (the move keys, at walk speed, exactly as on
-- still ground) changes that place, stopped / slid along by anything solid in the way (its own casts - physics doesn't
-- stop it reliably on a raft another screen runs: a sim walked through the mast); any other drift physics gives it -
-- sliding, being carried twice, the air braking a jump - is thrown away. Height is never touched (gravity, jumps
-- and landings are physics). It turns with the raft. Past the raft's edge (jumped or stepped off) it keeps the raft's
-- speed there (real momentum) until it lands. Let go when seated (the seat holds it), swimming, climbing, ragdolled,
-- dead, the raft moors (anchored), it stands on something else, something solid that isn't the raft is in the way, or
-- it's teleported.
local Players = game:GetService("Players")
local AIR = { [Enum.HumanoidStateType.Jumping] = true, [Enum.HumanoidStateType.Freefall] = true }
local NO_LOCK = {
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Physics] = true,
	[Enum.HumanoidStateType.Ragdoll] = true,
	[Enum.HumanoidStateType.FallingDown] = true,
	[Enum.HumanoidStateType.PlatformStanding] = true,
	[Enum.HumanoidStateType.Dead] = true,
}
local GRACE = 0.3 -- (s: on the raft / in its helm this recently = took off from it - a jump out of the helm, a step off)
local MAX_AIR = 6 -- (s: longest it keeps the momentum past the raft's edge)
local mom = { raft = nil, lastOnRaft = -1, lock = nil, vel = nil, since = 0, at = nil,
	SINK_GIVE = 0.1 } -- (stud: how far under its standing height over a sailing deck it may sink - see below, 2026-12-06)
local castParams = RaycastParams.new() -- (everything but characters)
castParams.FilterType = Enum.RaycastFilterType.Exclude
local footParams = RaycastParams.new() -- (everything but this character - other players count as footing)
footParams.FilterType = Enum.RaycastFilterType.Exclude
footParams.IgnoreWater = true -- (stepping off the edge over the water = nothing under it, not "on something else")
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.IgnoreWater = true
local stepParams = RaycastParams.new() -- (everything solid but this character - the raft's walls, the mast, other players)
stepParams.FilterType = Enum.RaycastFilterType.Exclude
stepParams.IgnoreWater = true
stepParams.RespectCanCollide = true
local XZ = Vector3.new(1, 0, 1)
function mom.chars()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	return list
end
function mom.raftRootOf(part)
	local r = part and part.AssemblyRootPart
	-- (2026-12-06, user video 16_30_27: "for the raft add the same gravity ... so when I jump I stay on it") the small log
	-- raft too (PaddleRaftServer tags it "PaddleRaft"; its root is RaftRoot)
	if r and r.Parent and (CollectionService:HasTag(r.Parent, "Raft") or CollectionService:HasTag(r.Parent, "PaddleRaft")) then
		return r
	end
end
function mom.under(cf, reach) -- (a character-wide box cast down: finds the raft even over a gap between the logs)
	local hit = workspace:Blockcast(cf, Vector3.new(1.8, 0.5, 0.9), Vector3.new(0, -reach, 0), castParams)
	return hit and mom.raftRootOf(hit.Instance)
end
function mom.footing(hrp)
	-- the raft it stands on - directly, or under another player it stands on (then also that player's root: on this screen
	-- that player moves by their own copies, a little apart from the raft's - it stays on them, not on the raft)
	local hit = workspace:Blockcast(hrp.CFrame, Vector3.new(1.8, 0.5, 0.9), Vector3.new(0, -4.5, 0), footParams)
	if not hit then
		return nil
	end
	local r = mom.raftRootOf(hit.Instance)
	if r then
		return r
	end
	local m = hit.Instance:FindFirstAncestorOfClass("Model")
	local who = m and m:FindFirstChildOfClass("Humanoid")
	if who and who.RootPart then
		local under = mom.under(CFrame.new(hit.Position + Vector3.new(0, 0.3, 0)), 12)
		if under then
			return under, nil, who.RootPart
		end
	end
	return nil, true -- (on something else)
end
function mom.blocked(hrp, move, raftModel) -- (something solid that isn't the raft or a character in the way)
	if move.Magnitude < 1e-3 then
		return false
	end
	local list = mom.chars()
	if raftModel then
		table.insert(list, raftModel)
	end
	wallParams.FilterDescendantsInstances = list
	return workspace:Blockcast(hrp.CFrame * CFrame.new(0, -0.6, 0), Vector3.new(1.6, 3.6, 0.8), move, wallParams) ~= nil
end
function mom.walkMove(hrp, at, move)
	-- its walk this frame from `at`, stopped by anything solid in the way (the raft's walls, the mast, other players) or
	-- slid along it. Two balls (knees up to the shoulders, so steps under ~1 stud / ramps are walked onto by physics);
	-- balls, so turning on the spot can't swing the check into a wall
	stepParams.FilterDescendantsInstances = { hrp.Parent }
	stepParams.CollisionGroup = hrp.CollisionGroup
	for _ = 1, 2 do -- (straight on - and if that's a wall, along it)
		local hit
		for _, y in ipairs({ -1, 0.9 }) do
			local h = workspace:Spherecast(at + Vector3.new(0, y, 0), 1, move.Unit * (move.Magnitude + 0.2), stepParams)
			if h and (not hit or h.Distance < hit.Distance) then
				hit = h
			end
		end
		if not hit or hit.Normal.Y > 0.5 then
			return move -- (clear, or a floor / ramp it can walk up)
		end
		local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
		if n.Magnitude < 0.1 then
			return move -- (an overhang above: not in the way of walking)
		end
		n = n.Unit
		local into = move:Dot(n)
		if into >= 0 then
			return move
		end
		move -= n * into
		if move.Magnitude < 1e-4 then
			return Vector3.zero
		end
	end
	return Vector3.zero
end
mom.hist = {} -- (the raft's CFrames as this screen saw them over the last ~0.2 s)
function mom.track(r)
	if mom.histRoot ~= r then
		mom.histRoot, mom.hist = r, {}
	end
	local t = os.clock()
	table.insert(mom.hist, { t, r.CFrame })
	while #mom.hist > 2 and t - mom.hist[2][1] > 0.2 do
		table.remove(mom.hist, 1)
	end
end
function mom.pointVel(root, pos, h) -- (the raft's / that player's speed at this point as this screen sees it move)
	h = h or (mom.histRoot == root and mom.hist)
	if h and #h >= 2 and h[#h][1] - h[1][1] > 0.05 then
		local a, b = h[1], h[#h]
		local v = ((b[2] * a[2]:Inverse()) * pos - pos) / (b[1] - a[1])
		return Vector3.new(v.X, 0, v.Z)
	end
	local v = root:GetVelocityAtPosition(pos)
	return Vector3.new(v.X, 0, v.Z)
end
function mom.release(hrp, hum, keepMomentum)
	-- let go of the raft: physics has it from here, at the raft's speed + its walk (so nothing jumps)
	local L = mom.lock
	if L and L.r.Parent then
		local v = hrp.AssemblyLinearVelocity
		local walk = hum.MoveDirection * hum.WalkSpeed
		local rv = L.r.Anchored and Vector3.zero or mom.pointVel(L.r, hrp.Position)
		if keepMomentum then
			-- out past the edge in the air: its own velocity is its walk, the raft's speed is kept up by mom.vel
			hrp.AssemblyLinearVelocity = Vector3.new(walk.X, v.Y, walk.Z)
			mom.vel, mom.since, mom.from = rv, os.clock(), L.r.Parent -- (that raft moves along with it: not in its way)
		else
			hrp.AssemblyLinearVelocity = Vector3.new(rv.X + walk.X, v.Y, rv.Z + walk.Z)
		end
	end
	mom.lock = nil
end
Players.LocalPlayer.CharacterAdded:Connect(function()
	mom.raft, mom.lastOnRaft, mom.lock, mom.vel, mom.at = nil, -1, nil, nil, nil
end)
RunService.PostSimulation:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local char = Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = hum and hum.RootPart
	if not hrp or hum.Health <= 0 or hrp.Anchored then
		mom.lock, mom.vel, mom.at = nil, nil, nil
		return
	end
	local now = os.clock()
	local state = hum:GetState()
	local air = AIR[state] == true
	if mom.at and (hrp.Position - mom.at).Magnitude > 30 then -- (teleported / respawned: let go)
		mom.lock, mom.vel = nil, nil
	end
	local seen = (mom.lock and mom.lock.r) or mom.raft
	if seen and seen.Parent then
		mom.track(seen)
	end
	-- seated (the helm holds it), swimming, climbing, ragdolled...: not ours
	local seatPart = hum.SeatPart or shared.SeatPredict
	if NO_LOCK[state] or seatPart then
		if seatPart then
			local r = mom.raftRootOf(seatPart)
			if r and not r.Anchored then
				mom.raft, mom.lastOnRaft = r, now
			end
		end
		if mom.lock then
			mom.release(hrp, hum, false)
		end
		if mom.vel then
			hrp.AssemblyLinearVelocity += mom.vel -- (fell into the water with the raft's speed: the water slows it down)
		end
		mom.vel, mom.at = nil, nil
		return
	end
	-- (2026-12-06, user video 16_41_51: "why the grappling hook doesnt pull me") the grappling hook's cable pulling you
	-- (GrappleClient sets shared.Grapple.pullAt): kept in the raft's space, the pull was thrown away every frame and you
	-- stayed where you stood - it moves you now (its velocity as the cable set it); held again once it stops pulling
	local G = shared.Grapple
	if G and G.pullAt and now - G.pullAt < 0.15 then
		mom.lock, mom.vel, mom.at = nil, nil, nil
		return
	end
	-- (2026-12-06, user: "fix all of them ... no lag ... same results") the casts' filters: set here, just before the
	-- first cast that uses them - not on the frames that stop above (seated, swimming, pulled by the hook)
	castParams.FilterDescendantsInstances = mom.chars()
	footParams.FilterDescendantsInstances = { char }
	-- which raft holds it this frame (and is it standing on another player on it)?
	local r, elsewhere, on
	if air then
		local L = mom.lock
		local below = mom.under(hrp.CFrame, 60)
		if L and below == L.r then
			r, on = L.r, L.on
		elseif not L and below and below == mom.raft and now - mom.lastOnRaft < GRACE then
			r = below -- (just jumped out of the helm / stepped off a rock onto it a moment ago)
		end
	else
		r, elsewhere, on = mom.footing(hrp)
		if not r and not elsewhere and mom.lock then
			r, on = mom.lock.r, mom.lock.on -- (stepping off its edge, still on its feet: once it falls the air rule decides)
		end
	end
	if on and not on.Parent then
		on = nil
	end
	if r and r.Anchored then
		r = nil -- (moored: it's still - the deck holds it)
	end
	if not r then
		if mom.lock then
			-- left it: past its edge (jumped or stepped off) = keep the raft's speed there; onto something else = just let go
			mom.release(hrp, hum, not elsewhere and not mom.lock.r.Anchored and mom.lock.r.Parent ~= nil)
		end
		if mom.vel then
			if elsewhere or now - mom.since > MAX_AIR then
				hrp.AssemblyLinearVelocity += mom.vel -- (landed on something: the momentum goes into its velocity)
				mom.vel = nil
			else
				local move = mom.vel * dt
				if mom.blocked(hrp, move, mom.from) then
					mom.vel = Vector3.zero -- (hit a wall / the shore: the momentum stops there)
				else
					hrp.CFrame += move
				end
			end
		end
		mom.at = mom.vel and hrp.Position or nil
		return
	end
	-- held by raft r: keep its place in the raft's space
	mom.raft, mom.lastOnRaft, mom.vel = r, now, nil
	local cf = on and CFrame.new(on.Position) * r.CFrame.Rotation or r.CFrame -- (on a player: where they are, the raft's way)
	local L = mom.lock
	if not L or L.r ~= r or L.on ~= on then
		L = { r = r, on = on, rel = cf:PointToObjectSpace(hrp.Position), prev = cf, hist = {} }
		mom.lock = L
	end
	if on then
		table.insert(L.hist, { now, cf })
		while #L.hist > 2 and now - L.hist[2][1] > 0.2 do
			table.remove(L.hist, 1)
		end
	end
	local p = hrp.Position
	local relNow = cf:PointToObjectSpace(p)
	local walk = hum.MoveDirection * hum.WalkSpeed
	-- its own move this frame, in the raft's space = its walk, exactly as on still ground (standing still = none at all),
	-- stopped / slid by walls
	local d = cf:VectorToObjectSpace(walk) * XZ * dt
	if d.Magnitude > 1e-4 then
		local at = cf:PointToWorldSpace(Vector3.new(L.rel.X, relNow.Y, L.rel.Z))
		d = cf:VectorToObjectSpace(mom.walkMove(hrp, at, cf:VectorToWorldSpace(d))) * XZ
	end
	L.rel = Vector3.new(L.rel.X + d.X, 0, L.rel.Z + d.Z)
	local want = cf:PointToWorldSpace(Vector3.new(L.rel.X, relNow.Y, L.rel.Z))
	local move = Vector3.new(want.X - p.X, 0, want.Z - p.Z)
	if mom.blocked(hrp, move, r.Parent) then
		mom.release(hrp, hum, false) -- (the shore / a rock that isn't the raft: physics sorts it out)
		return
	end
	local _, yaw = (cf * L.prev:Inverse()):ToEulerAnglesYXZ()
	L.prev = cf
	hrp.CFrame = CFrame.new(p + move) * CFrame.Angles(0, yaw, 0) * hrp.CFrame.Rotation
	-- (2026-12-06, user videos 11_17_24 / 11_21_52: "i crouched and stood still ... legs went in the deck" - play test log:
	-- crouched on a SAILING raft the body sank into the moving deck - ~0.5 stud standing still, down to 3.3 walking; on
	-- land and on a moored raft it stays at its 3.0) on its feet, it's never let sink more than SINK_GIVE below its
	-- standing height over the deck under it - only lifted back up to that line, a little each frame as it sinks (no bump)
	local lifted = false
	if not air and not on then
		local leg = hum.RigType == Enum.HumanoidRigType.R6 and char:FindFirstChild("Left Leg")
		local stand = hrp.Size.Y / 2 + (leg and leg.Size.Y or hum.HipHeight)
		local fh = workspace:Blockcast(hrp.CFrame + Vector3.new(0, 1, 0), Vector3.new(1.8, 0.2, 0.9), Vector3.new(0, -(stand + 2), 0), castParams)
		local low = fh and mom.raftRootOf(fh.Instance) == r and fh.Position.Y + stand - mom.SINK_GIVE - hrp.Position.Y or 0
		if low > 0 then
			hrp.CFrame += Vector3.new(0, low, 0)
			lifted = true
		end
	end
	-- and its velocity = the raft's there + its walk, so the next physics step barely has anything to undo
	local v = hrp.AssemblyLinearVelocity
	local rv = mom.pointVel(on or r, hrp.Position, on and L.hist)
	hrp.AssemblyLinearVelocity = Vector3.new(rv.X + walk.X, lifted and math.max(v.Y, 0) or v.Y, rv.Z + walk.Z)
	mom.at = hrp.Position
end)

-- (2026-12-03, user: "i cant hit fists or use tools in inventory at all while driving") sitting in the helm (a
-- VehicleSeat) Roblox points the camera at the seat, and the hotbar's arms / the fists (ToolViewModelClient) only work
-- with the camera on you - so at a raft's helm the camera is kept on your character (W / S / A / D still drive it).
-- (and "make it my hand while im driving is on the steer" / "the hand isnt fully on the pad") whoever is at a helm - you
-- or anyone else on this screen - has the hand on the tiller's side on it: as near its end as the arm reaches, sliding
-- along it as it swings; when it's out of reach (swung over) the body goes toward it - a small shift of the weight
-- (up to 0.6 stud), a turn (up to 40 deg) and a tilt (up to 15 deg); "the lean is too much ... make it on the front".
-- ("the hand twitching ... like a muscle spasm") the grip keeps its spot and only slides (never hops) when another is clearly better.
-- Let go while a tool is in hand or a punch / swing plays, and taken back after (blended, not snapped).
-- (and "make it more like the player original crouch ... one leg standing and one leg tilted to ground") at the helm
-- your own crouch idle (LocalScript's, played here at Action priority - it replicates) instead of the sit; the body is
-- set up / down (RootJoint) so the lowest foot / knee rests on what's under it - rays short and from just above the
-- leg, the tiller / rudder ignored (they swing over the legs - that was the "jumping when I move"); no hit keeps the
-- last height.
do
	local Players = game:GetService("Players")
	local CROUCH_IDLE = "rbxassetid://107065804871620" -- (LocalScript's crouchIdleAnimation)
	local HAND = Vector3.new(0, -0.9, 0) -- (an R6 arm's palm, in the arm's own space)
	local MAX_LEAN = 1 -- (how far toward the tiller the body goes, 0..1 of all three below)
	local LEAN_SHIFT, LEAN_TURN, LEAN_TILT = 0.6, math.rad(40), math.rad(15)
	local REACH = Vector3.new(0, -0.6, -0.8).Unit -- (an arm reaching forward-down, in the torso's space)
	-- (the shortest turn from one direction to another)
	local function arc(from, to)
		local axis = from:Cross(to)
		if axis.Magnitude < 1e-4 then
			return CFrame.identity
		end
		return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from:Dot(to), -1, 1)))
	end
	local grip = {} -- (per character: w = on the tiller 0..1, arm, raise, lean, rjOut / rjBase)
	local mine = { track = nil, animator = nil }
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local function helmOf(hum)
		local seat = hum and hum.SeatPart
		local model = seat and seat.Name == "Helm" and seat.Parent
		local tiller = model and model:FindFirstChild("Tiller")
		local post = model and model:FindFirstChild("TillerPost")
		if tiller and post then
			return seat, tiller, post
		end
	end
	local function swinging(animator)
		for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
			if not tr.Looped and tr.Priority.Value >= Enum.AnimationPriority.Action.Value and tr.WeightCurrent > 0.05 then
				return true
			end
		end
		return false
	end
	-- (your own crouch at the helm: played / stopped here)
	local function crouchMine(animator, on)
		if on and animator and mine.animator ~= animator then
			if mine.track then
				mine.track:Stop(0)
			end
			local anim = Instance.new("Animation")
			anim.AnimationId = CROUCH_IDLE
			mine.track = animator:LoadAnimation(anim)
			mine.track.Looped = true
			mine.track.Priority = Enum.AnimationPriority.Action
			mine.animator = animator
		end
		local tr = mine.track
		if tr then
			if on and not tr.IsPlaying then
				tr:Play(0.25)
			elseif not on and tr.IsPlaying then
				tr:Stop(0.25)
			end
		end
	end
	RunService.PreSimulation:Connect(function(dt)
		local cam = workspace.CurrentCamera
		local me = Players.LocalPlayer.Character
		local myHum = me and me:FindFirstChildOfClass("Humanoid")
		local mySeat = helmOf(myHum)
		if mySeat and cam and cam.CameraSubject == mySeat then
			cam.CameraSubject = myHum
		end
		crouchMine(myHum and myHum:FindFirstChildOfClass("Animator"), mySeat ~= nil and myHum.Health > 0)
		-- (2026-12-05, user: "when im driving i cant use any tool i cant click at the tool simply bec im driving") at the
		-- helm the hotbar is hidden (no clicking a tool, no number keys) and a tool in hand put away; back when you get up
		local driving = mySeat ~= nil and myHum.Health > 0
		if driving ~= (mine.driving or false) then
			mine.driving = driving
			pcall(game:GetService("StarterGui").SetCoreGuiEnabled, game:GetService("StarterGui"), Enum.CoreGuiType.Backpack, false)
		end
		if driving and me:FindFirstChildOfClass("Tool") then
			myHum:UnequipTools()
		end
		for c in grip do
			if not c.Parent then
				grip[c] = nil -- (2026-12-05, scan: a character gone - left / respawned at the helm)
			end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			-- (2026-12-06 lag pass, same results: not seated and nothing to undo - nothing else to look up)
			if not (hum and hum.SeatPart) and not (char and grip[char])
				and not (char and plr == Players.LocalPlayer and char:GetAttribute("HelmHand")) then
				continue
			end
			local torso = char and char:FindFirstChild("Torso")
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local rj = hrp and hrp:FindFirstChild("RootJoint")
			local seat, tiller, post = helmOf(hum)
			local st = char and grip[char]
			if not (seat and torso and rj) then
				if st then
					grip[char] = nil
					-- (up from the helm: the torso back where the animations had it, if nothing has moved it since)
					if rj and st.rjOut and rj.Transform == st.rjOut then
						rj.Transform = st.rjBase
					end
				end
				if char and plr == Players.LocalPlayer and char:GetAttribute("HelmHand") then
					char:SetAttribute("HelmHand", nil)
				end
				continue
			end
			local animator = hum:FindFirstChildOfClass("Animator")
			if not st then
				-- (the arm on the tiller's side)
				local l, r = torso:FindFirstChild("Left Shoulder"), torso:FindFirstChild("Right Shoulder")
				local dl = l and ((torso.CFrame * l.C0).Position - tiller.Position).Magnitude
				local dr = r and ((torso.CFrame * r.C0).Position - tiller.Position).Magnitude
				st = { w = 0, raise = nil, lean = CFrame.identity, arm = (dr and (not dl or dr < dl)) and "Right Shoulder" or "Left Shoulder" }
				grip[char] = st
			end
			-- (the animations' torso this frame - or, where none keys it, the one under what was set here last frame)
			local base = rj.Transform
			if st.rjOut and base == st.rjOut then
				base = st.rjBase
			end
			local up = hrp.CFrame:VectorToObjectSpace(Vector3.yAxis)
			-- the height: the crouch is made for standing - the root part its standing height above the ground, as on land
			-- (2026-12-03, user: "im not touching the ground im floating" - lifting till the lowest corner touched left the
			-- standing foot up in the air: on land the kneeling leg dips a little into the ground); the ground = the highest
			-- surface under the legs
			local lh, rh = torso:FindFirstChild("Left Hip"), torso:FindFirstChild("Right Hip")
			local t0 = rj.C0 * base * rj.C1:Inverse()
			local model = seat.Parent
			rayParams.FilterDescendantsInstances = { char, seat, tiller, model:FindFirstChild("Rudder") }
			local need
			for _, hip in ipairs({ lh, rh }) do
				local leg = hip and hip.Part1
				if leg then
					local cf, h = hrp.CFrame * t0 * hip.C0 * hip.Transform * hip.C1:Inverse(), leg.Size / 2
					local low
					for _, sx in ipairs({ -1, 1 }) do
						for _, sy in ipairs({ -1, 1 }) do
							for _, sz in ipairs({ -1, 1 }) do
								local p = cf:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z))
								if not low or p.Y < low.Y then
									low = p
								end
							end
						end
					end
					-- (from above the root part - the crouch can put the leg under the deck before it's lifted)
					local top = math.max(hrp.Position.Y, low.Y) + 1
					local hit = workspace:Raycast(Vector3.new(low.X, top, low.Z), Vector3.new(0, low.Y - 1.5 - top, 0), rayParams)
					if hit then
						need = math.max(need or -math.huge, hit.Position.Y)
					end
				end
			end
			if need then
				local stand = (hum.RigType == Enum.HumanoidRigType.R6 and 2 or 0) + hum.HipHeight + hrp.Size.Y / 2
				need = math.clamp((need + stand - hrp.Position.Y) / math.max(hrp.CFrame.UpVector.Y, 0.5), -1.5, 4)
				st.raise = st.raise and st.raise + (need - st.raise) * math.min(1, dt * 12) or need
			end
			local t1 = CFrame.new(up * (st.raise or 0)) * t0
			-- the hand on the tiller
			local joint = torso:FindFirstChild(st.arm)
			local busy = char:FindFirstChildOfClass("Tool") ~= nil or (animator and swinging(animator)) or not joint
			st.w += ((busy and 0 or 1) - st.w) * math.min(1, dt * 8)
			-- (2026-12-05, user video 17_38_38: "make the view model holding the steering wheel") your own hand on the
			-- tiller: FistViewModelClient shows this real arm in first person instead of its own fist on that side
			if plr == Players.LocalPlayer then
				local hand = st.w > 0.5 and (st.arm == "Right Shoulder" and "Right Arm" or "Left Arm") or nil
				if char:GetAttribute("HelmHand") ~= hand then
					char:SetAttribute("HelmHand", hand)
				end
			end
			local aim
			if not busy then
				-- (the tiller's free end: the end away from the post)
				local half = tiller.CFrame.LookVector * (tiller.Size.Z / 2)
				local tip, back = tiller.Position + half, tiller.Position - half
				if (tip - post.Position).Magnitude < (back - post.Position).Magnitude then
					tip, back = back, tip
				end
				local reach = (joint.C1:Inverse() * HAND).Magnitude * 0.97 -- (the palm from the shoulder, arm straight)
				-- (the hips, in the root part's space: the lean turns about them)
				local hipsAt = t1 * Vector3.new(0, -1, 0)
				local sh = (t1 * joint.C0).Position - hipsAt
				-- (the body toward a point on the tiller, ang = 0..1: the whole body shifted a little toward it, the upper
				-- body turned to face it, and tilted a little - about the hips; returns the lot and the shift alone)
				local shoulderAt = (t1 * joint.C0).Position
				local function leanTo(pl, ang)
					if ang <= 0 then
						return CFrame.identity, CFrame.identity
					end
					local h = Vector3.new(pl.X - shoulderAt.X, 0, pl.Z - shoulderAt.Z)
					local shift = h.Magnitude > 1e-3 and CFrame.new(h.Unit * (ang * LEAN_SHIFT)) or CFrame.identity
					local p2 = shift:PointToObjectSpace(pl)
					-- (which way to turn - fading through 0 when the tiller is straight out from the shoulder, never flipping)
					local ha, hb = Vector3.new(sh.X, 0, sh.Z), Vector3.new(p2.X - hipsAt.X, 0, p2.Z - hipsAt.Z)
					local turnSign = math.clamp(3 * ha:Cross(hb).Y / math.max(ha.Magnitude * hb.Magnitude, 1e-3), -1, 1)
					local cf = CFrame.new(hipsAt) * CFrame.Angles(0, turnSign * ang * LEAN_TURN, 0) * CFrame.new(-hipsAt)
					local ax = ((cf * t1 * joint.C0).Position - hipsAt):Cross(p2 - hipsAt)
					if ax.Magnitude > 1e-4 then
						cf = CFrame.new(hipsAt) * CFrame.fromAxisAngle(ax.Unit, ang * LEAN_TILT) * CFrame.new(-hipsAt) * cf
					end
					return shift * cf, shift
				end
				-- (how far the body must lean for the hand to reach u along the tiller - 0 = its end; smooth, not in steps)
				local function need(u)
					local pl = hrp.CFrame:PointToObjectSpace(tip:Lerp(back, u))
					local function ok(ang)
						return (pl - (leanTo(pl, ang) * t1 * joint.C0).Position).Magnitude <= reach
					end
					if ok(0) then
						return 0, pl, 0
					elseif not ok(MAX_LEAN) then
						-- (out of reach even leaning all the way: how far short the hand stays)
						return MAX_LEAN, pl, (pl - (leanTo(pl, MAX_LEAN) * t1 * joint.C0).Position).Magnitude - reach
					end
					local lo, hi = 0, MAX_LEAN
					for _ = 1, 8 do
						local mid = (lo + hi) / 2
						if ok(mid) then
							hi = mid
						else
							lo = mid
						end
					end
					return hi, pl, 0
				end
				-- (where to hold it: little lean first, then near the end - and the hand stays where it is unless another
				-- spot is clearly better, so the crouch's sway can't make it hop; it slides there, never jumps)
				-- (2026-12-03, user: "now i dont touch it sometimes") a spot the hand can't reach at all costs a lot - it used
				-- to score like one just in reach, and the hand kept holding on to it in the air
				local function cost(u)
					local ang, _, short = need(u)
					return ang * 4 + u + short * 20, short
				end
				st.uGoal = st.uGoal or 0
				local curC, curShort = cost(st.uGoal)
				local bestU, bestC = st.uGoal, curC - (curShort > 0 and 0 or 0.15)
				-- (2026-12-06, lag pass: the search along the tiller - 17 spots, each a lean search - was the costliest thing in this
				-- script, every frame; now ten times a second, and at once while the hand is short of it - the hand slides to it anyway)
				if curShort > 0 or not st.scanAt or os.clock() - st.scanAt >= 0.1 then
					st.scanAt = os.clock()
					for i = 0, 16 do
						local c = cost(i / 20)
						if c < bestC then
							bestU, bestC = i / 20, c
						end
					end
				end
				st.uGoal = bestU
				st.u = st.u and st.u + (bestU - st.u) * math.min(1, dt * (curShort > 0 and 10 or 4)) or bestU
				local ang, pl = need(st.u)
				-- (leaning in quickly - the hand mustn't lag short of it; back up slowly)
				st.ang = (st.ang or ang) + (ang - (st.ang or ang)) * math.min(1, dt * ((ang > (st.ang or ang)) and 14 or 6))
				st.lean, st.shift = leanTo(pl, st.ang)
				aim = tip:Lerp(back, st.u)
			else
				st.ang = nil
				st.lean = st.lean:Lerp(CFrame.identity, math.min(1, dt * 8))
				st.shift = (st.shift or CFrame.identity):Lerp(CFrame.identity, math.min(1, dt * 8))
			end
			local t2 = st.lean * t1
			local out = rj.C0:Inverse() * t2 * rj.C1
			rj.Transform = out
			st.rjBase, st.rjOut = base, out
			-- (the legs stay where the crouch put them: the lean turns only the body above the hips - the weight shift
			-- moves them along with it)
			local undo = t2:Inverse() * (st.shift or CFrame.identity) * t1
			for _, hip in ipairs({ lh, rh }) do
				if hip then
					hip.Transform = hip.C0:Inverse() * undo * hip.C0 * hip.Transform
				end
			end
			if aim and st.w > 0.01 then
				local pivot = hrp.CFrame * t2 * joint.C0
				local d0 = joint.C1:Inverse() * HAND
				local g = pivot:PointToObjectSpace(aim)
				if g.Magnitude > 0.2 then
					-- (2026-12-03, user: "the hand sometime twist") turned from an arm reaching forward-down, not from one
					-- hanging straight down - from hanging, the arm rolled about itself as the tiller went from in front to
					-- the side (up to ~35 deg/s); from forward-down that roll stays put (~5 deg/s)
					local ref = joint.C0.Rotation:Inverse() * REACH
					local rot = arc(ref, g.Unit) * arc(d0.Unit, ref)
					joint.Transform = joint.Transform:Lerp(rot, st.w)
				end
			end
		end
	end)
end
