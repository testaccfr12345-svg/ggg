-- ToolViewModelClient (LocalScript, StarterPlayerScripts) - 2026-11-25
-- First-person arms for the hotbar tools. A Tool with a "ViewModel" attribute (e.g. "PickaxeSwingAnim1") swaps the
-- bare fists for that tool's arms view model from ReplicatedStorage.ToolViewModels; clicking plays its swing.
-- Shield and bow are held: hold the click to block / draw, let go to lower / shoot.
-- The animations are the pack's KeyframeSequences baked into each rig's "Clips" module (30 fps, "Part0>Part1"
-- joints), played here by setting the Motor6D.Transforms - nothing has to be published.
-- No tool in hand: the fists (BareFistAnim1 - the pack's idle / Lpunch / Rpunch), the same way - each click a punch,
-- left and right in turn (2026-11-26; FistViewModelClient is switched off).
-- The spear: Q throws it (2026-11-26 - THROW below; BowClient draws its flight, BowServer flies it, ReplicatedStorage
-- .SpearThrow has its numbers).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
-- (the swords - they swing in third person too: nothing was hit in third person before, 2026-11-30)
local THIRD_PERSON_SWORDS = { SwordSwingAnim1 = true, IronSwordSwingAnim1 = true, CutlassSwingAnim1 = true, CaptainCutlassSwingAnim1 = true,
	-- (the axes too - their own third-person animations: Tool3P below, 2026-12-02)
	AxeChopAnim1 = true, MetalAxeChopAnim1 = true,
	-- (and the pickaxes - 2026-12-02)
	PickaxeSwingAnim1 = true, MetalPickaxeSwingAnim1 = true,
	-- (and the spears' thrust - 2026-12-02)
	SpearStabAnim1 = true, IronSpearStabAnim1 = true,
	-- (and the club - 2026-12-02)
	ClubSwingAnim1 = true,
	-- (and the knife - 2026-12-02)
	KnifeSwingAnim1 = true }

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("ToolViewModels")
-- (the arms in the player's own skin colour and shirt, a little bigger; smooth sway / walk bob - ViewModelLook)
local Look = require(ReplicatedStorage:WaitForChild("ViewModelLook"))
-- (2026-12-05) driving a raft in first person: the fists' hands on the tiller / knee, the camera with the raft - HelmFeel
local HelmFeel = require(ReplicatedStorage:WaitForChild("HelmFeel"))
-- (the grappling hook's crossbow: posed every frame - ReplicatedStorage.CrossbowPose, 2026-11-29)
local CrossbowPose = require(ReplicatedStorage:WaitForChild("CrossbowPose"))
-- (the fishing rod: posed every frame - ReplicatedStorage.FishingRodPose, 2026-12-01)
local FishingRodPose = require(ReplicatedStorage:WaitForChild("FishingRodPose"))
local BucketPose = require(ReplicatedStorage:WaitForChild("BucketPose"))
-- (the tools as everyone sees them - the user's own third-person animations (the axe's idle + swing) played on the
-- character: ReplicatedStorage.Tool3P, 2026-12-02)
local Tool3P = require(ReplicatedStorage:WaitForChild("Tool3P"))
Tool3P.start()

-- what each view model does: its idle, its swings (taken in turn), or a hold (into -> loop while held -> out)
local MODES = {
	-- (the pickaxes - 2026-11-27: the swing hits like the axe's, weakly (BowServer); down through the middle of the view
	-- at 0.44 s - measured; at most every 1.2 s - the whole clip; the axe's whoosh)
	PickaxeSwingAnim1 = { idle = "idle", swings = { "swing" },
		blade = { strike = { swing = 0.44 }, arc = { swing = "down" }, reach = 6.5, cooldown = 1.2,
			whoosh = { { 6767836089, 0.32, 2.0 }, { 101128276867864, 0.28, 1.7 } } } },
	-- (the axes - 2026-11-27: the chop hits like a sword's, weakly (BowServer); down through the middle of the view at
	-- 0.42 s - measured; a chop at most every `cooldown` s - the whole clip)
	-- (seamless: its idle loop's end eased onto its start - it jumped back each second)
	AxeChopAnim1 = { idle = "AxeIdle", swings = { "AxeSwing" }, seamless = { "AxeIdle" },
		blade = { strike = { AxeSwing = 0.42 }, arc = { AxeSwing = "down" }, reach = 6.5, cooldown = 1.05,
			-- (its own whoosh - { id, loudest at (s), volume }: an axe swing, not the sword's)
			whoosh = { { 6767836089, 0.32, 2.0 }, { 101128276867864, 0.28, 1.7 } } } },
	-- (spear: each click its own "spearstab" clip; at `strike` s - the point furthest out - whatever the point reaches
	-- (`reach` studs from the eye, measured on the clip) is hit (BowServer "stab"))
	SpearStabAnim1 = { idle = "idle", swings = { "spearstab" }, spear = { strike = 0.6, reach = 8.3 } },
	-- (the bare fists: no tool in hand - FISTS below)
	BareFistAnim1 = { idle = "idle", swings = { "Lpunch", "Rpunch" } },
	-- (the club - 2026-11-27: its view model has the sword's clips - the sword's 3-hit combo and timing, a little
	-- slower, a heavy whoosh (the axe's), no blade ring; BowServer: blunt, its finisher never takes a head off)
	ClubSwingAnim1 = { idle = "idle", swings = { "SSwing", "TSwing", "BSwing" },
		blade = { strike = { SSwing = 0.46, TSwing = 0.36, BSwing = 0.36 }, arc = { SSwing = "side", TSwing = "down", BSwing = "down" },
			finisher = 3, reach = 6.5, cooldown = 1.05,
			whoosh = { { 6767836089, 0.32, 2.0 }, { 101128276867864, 0.28, 1.7 } } } },
	-- (the sword - 2026-11-27: the slash and the chop in turn; at `strike` s into each - the blade passing the middle of the
	-- view, measured on the clips - whatever its arc reaches (`reach` studs from the eye) is hit: BowServer "slash")
	-- (a 3-hit combo - 2026-11-27: slash, chop, then the finisher BSwing - the chop tipped into a diagonal (below,
	-- FINISHER); `finisher` = which swing of the chain it is)
	SwordSwingAnim1 = { idle = "idle", swings = { "SSwing", "TSwing", "BSwing" },
		blade = { strike = { SSwing = 0.46, TSwing = 0.36, BSwing = 0.36 }, arc = { SSwing = "side", TSwing = "down", BSwing = "down" },
			finisher = 3, reach = 6.5 } },
	-- (the knife - 2026-11-27: the sword's view model with the knife in it - its slash and chop in turn, 1.4x as fast,
	-- a swing every 0.55 s, a shorter reach; no finisher; the sword's whoosh)
	KnifeSwingAnim1 = { idle = "idle", swings = { "SSwing", "TSwing" },
		blade = { strike = { SSwing = 0.46, TSwing = 0.36 }, arc = { SSwing = "side", TSwing = "down" }, reach = 5.5, cooldown = 0.55,
			speed = { SSwing = 1.4, TSwing = 1.4 } } },
	-- (the building hammer - 2026-11-27: a click is a light tap - the axe's chop 1.25x as fast (its view model is the
	-- Metal Axe's with the hammer in it), a light whoosh, no damage; at `strike` s (clip time - the head through the
	-- middle of the view) ReplicatedStorage.BuildHammerHit fires on this client with what the aim reaches within
	-- `reach` studs: (part or nil, position or nil, normal or nil, the tool) - for the building scripts)
	BuildHammerAnim1 = { idle = "AxeIdle", swings = { "AxeSwing" }, seamless = { "AxeIdle" },
		tap = { strike = 0.42, speed = 1.25, cooldown = 0.75, reach = 10,
			whoosh = { { 6767836089, 0.32, 1.1 }, { 101128276867864, 0.28, 0.9 } } } },
	ShieldAnim1 = { idle = "idle1", hold = { into = "intoblock", loop = "idleblock", out = "blocktobase" } },
	-- (posed: the bow is not animated from the pack's clips - see BOW below; recoil: a short kick of the whole bow at
	-- the release, degrees up / studs back, dying away in ~0.3 s)
	BowShotAnim2 = { idle = "idle", hold = { into = "draw", loop = "drawnidle", out = "shot" }, posed = true,
		recoil = { pitch = 2.5, back = 0.06 } },
	-- (the grappling hook - 2026-11-29: its crossbow is posed by CrossbowPose; GrappleClient shoots and reels)
	CrossbowGrappleAnim1 = { idle = "idle", grapple = true },
	-- (the fishing rod - 2026-12-01: posed by FishingRodPose; FishingClient casts and reels)
	FishingRodAnim1 = { idle = "idle", rod = true },
	TorchHoldAnim1 = { idle = "held", torch = true },
	BucketHoldAnim1 = { idle = "held", bucket = true },
}
-- (the Iron Sword - 2026-11-27: the stone one's view model with the iron blade in it - the same swings and combo)
MODES.IronSwordSwingAnim1 = MODES.SwordSwingAnim1
MODES.CutlassSwingAnim1 = MODES.SwordSwingAnim1 -- (the Cutlass - 2026-11-27: the same, the cutlass blade in it)
MODES.CaptainCutlassSwingAnim1 = MODES.SwordSwingAnim1 -- (the Captain Cutlass - the same)
MODES.IronSpearStabAnim1 = MODES.SpearStabAnim1 -- (the Iron Spear - 2026-11-27: the stone one's, the iron pike in it)
MODES.MetalAxeChopAnim1 = MODES.AxeChopAnim1 -- (the Metal Axe - 2026-11-27: the stone one's, the metal axe in it)
MODES.MetalPickaxeSwingAnim1 = MODES.PickaxeSwingAnim1 -- (the Metal Pickaxe - 2026-11-27: the stone one's, the metal pick in it)
-- rig helper parts that are never shown (the grey "Grip" box, the camera / aim points, the bow's string anchors)
local HELPERS = {
	HumanoidRootPart = true, FakeCamera = true, MainHolder = true, AimPoint = true, Handle1 = true, Grip = true,
	Grip4 = true, Handle = true, ArrowHandle = true, StringHandle = true, Top1 = true, Bottom1 = true, String = true,
}
local FADE = 0.12 -- crossfade between clips (s)

-- ---- the bow: its own poses. The pack's clips were no good for a first-person bow (arms swept across the view, the
-- arrow went through the bow, the shot turned the bow upside down, the string / drawing hand out of sight), so every
-- frame the whole rig is built from a few numbers (camera space: x right, y up, -z ahead):
--   R  the point on the bow where the arrow rests        A  the arrow's direction
--   C  the bow's tilt, degrees clockwise from upright    D  how far the string is pulled (nock to R; 0.13 = at rest)
--   H  the drawing hand on the string (1) or at Relax (0)
--   SL / SR  where the arms come from (shoulders)
-- The arrow always lies the same way against the bow (SIDE off its plane, on the bow hand) - it can't pass through.
-- Drawn: the arrowhead sits on the crosshair (the arrow, 2.32 long, from the nock low right to the middle).
local BOW = {
	-- (rest: a lowered, relaxed version of the drawn pose - the bow low and tilted 70 deg so its face shows, the
	-- arrow on top of the bow hand at the arrow rest, pointing ahead, the drawing hand lightly on the string. The pack's
	-- idle clip is not used: blending out of it swept an arm through the view and its arrow lay under the hand)
	rest = { R = Vector3.new(0.1000, -0.8000, -2.4500), A = Vector3.new(-0.0796, -0.0597, -0.9950), C = 70, D = 0.13, H = 1,
		Relax = Vector3.new(0.7500, -1.4500, -1.1500), SL = Vector3.new(-1.5000, -2.2000, -0.4000), SR = Vector3.new(1.3000, -2.1000, 0.2000),
		LH = Vector3.new(0.0000, 0.0000, 0.0000), W = 0.7 },
	-- (drawn: the arrowhead a little below the crosshair, the bow arm from further out so it doesn't cover the view)
	drawn = { R = Vector3.new(0.0929, -0.4191, -2.9957), A = Vector3.new(-0.1207, 0.2329, -0.9650), C = 62, D = 1.55, H = 1,
		Relax = Vector3.new(0.8500, -1.2500, -1.1000), SL = Vector3.new(-1.4000, -2.3000, -0.8000), SR = Vector3.new(1.5000, -1.6000, 0.2000),
		LH = Vector3.new(0, 0, 0), W = 0.62 },
	-- the draw (s, and each number's share of it): the bow comes up, the hand takes the string, then pulls it back
	draw = { time = 0.65, phase = { R = { 0, 0.6 }, A = { 0, 0.6 }, C = { 0, 0.6 }, SL = { 0, 0.6 }, H = { 0, 0.35 },
		Relax = { 0, 0.35 }, D = { 0.35, 1 }, SR = { 0, 1 }, LH = { 0, 0.6 }, W = { 0, 0.6 } } },
	-- the release: the string snaps forward and the hand flies back off it (FLY from the nock) ...
	snap = { time = 0.12, phase = { D = { 0, 0.4 }, H = { 0, 0.5 } } },
	FLY = Vector3.new(0.40, -0.70, 0.45), -- (back and DOWN out of view; it comes up again onto the string late in the settle - H)
	-- ... then everything settles back to rest
	settle = { time = 0.7, phase = { R = { 0.1, 1 }, A = { 0.1, 1 }, C = { 0.1, 1 }, H = { 0.5, 1 } } },
	SIDE = -0.09, -- (studs: the bow's plane from the arrow, the bow hand's side)
	DROP = 0.16, -- (studs: the grip below the arrow - the arrow lies on the bow hand)
}
local ARROW_AX = Vector3.new(0, 1, 1).Unit -- (the arrow mesh's length, its own space; nock at -, head at +)
local ARROW_SPACE = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, ARROW_AX, Vector3.xAxis:Cross(ARROW_AX)):Inverse()

local function bowCopy(s)
	local c = {}
	for k, v in pairs(s) do
		c[k] = v
	end
	return c
end

local function bowEase(x)
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

local function bowLerp(a, b, t, phase)
	local s = {}
	for k, v in pairs(b) do
		local ph = phase[k] or { 0, 1 }
		local u = bowEase((t - ph[1]) / (ph[2] - ph[1]))
		local from = a[k]
		s[k] = type(v) == "number" and from + (v - from) * u or from:Lerp(v, u)
	end
	return s
end

-- an arm: its hand end on `hand`, lying back towards `shoulder`. The hand is the arm's -Y end (as on the packs' rigs - and
-- where a shirt's cuff is drawn: it used to be +Y, which put the player's shirt on upside down)
local function armAt(hand, shoulder)
	local up = (hand - shoulder).Unit
	local right = up:Cross(Vector3.zAxis)
	if right.Magnitude < 0.1 then
		right = up:Cross(Vector3.xAxis)
	end
	right = right.Unit
	local rot = CFrame.fromMatrix(Vector3.zero, right, up, right:Cross(up)) * CFrame.Angles(0, 0, math.pi)
	return rot + (hand - rot * Vector3.new(0, -2.2, 0))
end

-- every joint's Transform for state `s` (+ `sway` on the bow)
local function buildBow(vm, s, sway)
	local J = vm.joints
	local a = s.A.Unit
	local U0 = Vector3.new(math.sin(math.rad(s.C)), math.cos(math.rad(s.C)), 0)
	local U = (U0 - a * U0:Dot(a)).Unit
	local X = U:Cross(-a)
	local R = s.R + sway
	local N = R - a * s.D
	local G = R - U * BOW.DROP - X * BOW.SIDE
	local rot = CFrame.fromMatrix(Vector3.zero, X, U, -a) * vm.bowSpace
	local gw = J["Bow>Grip"]
	local bow = rot + (G - rot * gw.C0.Position)
	local grip = bow * gw.C0 * gw.C1:Inverse()
	local stringPoint = grip.Rotation + N
	local arot = CFrame.fromMatrix(Vector3.zero, X, a, X:Cross(a)) * ARROW_SPACE
	local arrow = arot + (N + arot * (ARROW_AX * vm.arrowHalf))
	local aw = J["ARrow>ArrowHandle"]
	local arrowHandle = arrow * aw.C0 * aw.C1:Inverse()
	local hand = s.Relax:Lerp(N - U * 0.18 + X * 0.04, s.H)
	local leftArm = armAt(G - U * 0.05 + s.LH, s.SL) -- (the bow hand on the grip, its top just under the arrow)
	local rightArm = armAt(hand, s.SR)
	local hm = J["HumanoidRootPart>MainHolder"]
	hm.Transform = CFrame.identity
	local holder = vm.offset * hm.C0 * hm.C1:Inverse()
	local function set(key, parent, child)
		local m = J[key]
		m.Transform = (parent * m.C0):Inverse() * child * m.C1
	end
	set("MainHolder>Left Arm", holder, leftArm)
	set("Left Arm>Grip", leftArm, grip)
	set("Grip>StringHandle", grip, stringPoint)
	set("MainHolder>Right Arm", holder, rightArm)
	-- (the arms' thickness: the pack's 0.55 at rest, slimmer drawn so they don't fill the view)
	if vm.armW ~= s.W then
		vm.armW = s.W
		for _, arm in ipairs(vm.arms) do
			arm.Size = Vector3.new(s.W * vm.rig.scale, arm.Size.Y, s.W * vm.rig.scale)
		end
	end
	set("Right Arm>ArrowHandle", rightArm, arrowHandle)
end

local function bowTo(vm, to, spec, name, onEnd)
	vm.bow.anim = { t = 0, time = spec.time, from = bowCopy(vm.bow.state), to = to, phase = spec.phase, onEnd = onEnd }
	vm.clipName = name
end

local function bowStep(vm, dt)
	local b = vm.bow
	local an = b.anim
	if an then
		an.t += dt
		local p = math.min(1, an.t / an.time)
		b.state = bowLerp(an.from, an.to, p, an.phase)
		if p >= 1 then
			b.anim = nil
			if an.onEnd then
				an.onEnd()
			end
		end
	end
	-- (breathing: a slow, small sway of the bow - half as much while drawn and aiming)
	b.clock += dt
	local k = vm.clipName == "drawnidle" and 0.5 or 1
	buildBow(vm, b.state, Vector3.new(math.sin(b.clock * 1.1) * 0.006, math.sin(b.clock * 1.7) * 0.01, 0) * k)
	vm.raw, vm.fadeFrom = nil, nil -- (no clip runs for the bow)
end

-- (the spear's thrust: what its point meets along the aim, within `reach` of the eye - an animal (alive or a body: by
-- its bones - a bone's flesh is thick on the trunk, thinner on the head, thin on legs / tail), or a person / zombie.
-- Animals move only on this screen, so this screen says which one, which bone and where. A tree / rock in between
-- stops it. Returns { t = distance, model, body, pos, bone } or { t, npc = true } or nil)
local THRUST_LEG = { "hip", "thigh", "knee", "ankle", "toe", "foot", "hoof", "paw", "leg", "elbow", "wrist", "finger", "hand", "heel" }
local THRUST_HEAD = { "head", "jaw", "eye", "ear", "horn", "nose", "mouth", "beak", "skull", "neck" }
-- (from: where the line starts - the camera's eye in first person; in third person the sword's swing is measured from
-- the character's own head, the camera being studs behind it)
local function spearTarget(look, reach, from)
	local camera = workspace.CurrentCamera
	local eye = from or camera.CFrame.Position
	local corpses = workspace:FindFirstChild("AnimalCorpses")
	local models = {}
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m.Name:sub(1, 4) == "SKM_" then
			table.insert(models, m)
		end
	end
	if corpses then
		for _, m in ipairs(corpses:GetChildren()) do
			if m:IsA("Model") then
				table.insert(models, m)
			end
		end
	end
	local best
	for _, m in ipairs(models) do
		local alive = m.Parent == workspace
		if not (alive and (m:GetAttribute("Dying") or (m:GetAttribute("Health") or 1) <= 0)) then
			local pivot = m:GetPivot().Position
			local size = m:GetExtentsSize()
			if (pivot - eye).Magnitude < reach + size.Magnitude * 0.6 then
				local body
				for _, p in ipairs(m:GetChildren()) do
					if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
						body = p
						break
					end
				end
				if body then
					local flesh = math.clamp(math.min(size.X, size.Y, size.Z) * 0.45, m.Name == "SKM_Fish" and 0.5 or 0.35, 3.5)
					for _, bone in ipairs(body:GetDescendants()) do
						if bone:IsA("Bone") then
							local bp = bone.TransformedWorldCFrame.Position
							local t = (bp - eye):Dot(look)
							if t > 0.5 then
								local n = bone.Name:lower()
								local r = flesh
								for _, w in ipairs(THRUST_LEG) do
									if n:find(w) then
										r = flesh * 0.45
										break
									end
								end
								if r == flesh then
									for _, w in ipairs(THRUST_HEAD) do
										if n:find(w) then
											r = flesh * 0.75
											break
										end
									end
								end
								if n:find("tail") then
									r = flesh * 0.4
								end
								local d = (eye + look * t - bp).Magnitude
								if d <= r then
									local tIn = t - math.sqrt(r * r - d * d) -- (where the line meets that bone's flesh)
									if tIn <= reach and (not best or tIn < best.t) then
										best = { t = math.max(tIn, 0.5), model = m, body = body, bone = bone, alive = alive }
									end
								end
							end
						end
					end
				end
			end
		end
	end
	-- (a tree / rock / wall - or a person / zombie - first along the line)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true -- (the point goes on under the surface: spearfishing)
	local skip = { player.Character, camera, workspace:FindFirstChild("BowFx"), workspace:FindFirstChild("StuckArrows"), corpses }
	for _, m in ipairs(models) do
		table.insert(skip, m)
	end
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(eye, look * reach, params)
	-- (a zombie lying dead still takes the spear - its body gives under it)
	local function npcOf(inst)
		local m = inst:FindFirstAncestorOfClass("Model")
		local hum = m and m ~= workspace and m:FindFirstChildOfClass("Humanoid")
		return hum and (hum.Health > 0 or m:GetAttribute("Ragdolled")) and not Players:GetPlayerFromCharacter(m) and m or nil
	end
	-- (2026-12-06) a zombie / person a little to the side of the line still counts - as the server's 0.6 stud sphere did
	if not hit or not npcOf(hit.Instance) then
		local wide = workspace:Spherecast(eye, 0.6, look * reach, params)
		if wide and npcOf(wide.Instance) and (not hit or wide.Distance <= hit.Distance + 0.6) then
			hit = wide
		end
	end
	if hit and (not best or (hit.Position - eye).Magnitude < best.t) then
		local m = npcOf(hit.Instance)
		if m then
			-- (which one, which part and where - this screen says, as for animals: npcStrike)
			return { t = (hit.Position - eye).Magnitude, npc = true, npcModel = m, npcPart = hit.Instance, npcPos = hit.Position }
		end
		return nil -- (blocked)
	end
	if best then
		best.pos = eye + look * best.t
	end
	return best
end

-- (2026-12-06, user: "make the fighting not ping based ... if someone hits late the zombie gets hit, dmg registers like 2
-- seconds") a hit lands on THIS screen the moment the blade / point / fist gets there: its blood, sound and marker
-- (BowClient) and the zombie's flinch and grunt (ZombieClient) here at once - MeleeLocalHit, a BindableEvent on this
-- screen only - and the server is told which zombie / animal, which part and where; it checks the reach and does the
-- damage (BowServer), and shows the hit to everyone else
local function meleeLocalHit()
	local e = ReplicatedStorage:FindFirstChild("MeleeLocalHit")
	if not e then
		e = Instance.new("BindableEvent")
		e.Name = "MeleeLocalHit"
		e.Parent = ReplicatedStorage
	end
	return e
end
-- (the hit's sound, as BowServer picks it: the axes / pickaxes chop, the club thuds, the fists punch)
local function hitKind(action, vm)
	if action ~= "slash" then
		return action
	end
	local name = vm.tool and vm.tool:GetAttribute("ViewModel") or ""
	return (name:find("axe") or name:find("Axe")) and "chop" or name:find("Club") and "bash" or "slash"
end
-- a zombie / NPC hit here (spearTarget's npc): to the server, and shown here now
local function npcStrike(ev, action, look, tg, finisher, vm)
	local part = tg.npcPart
	local rel = part.CFrame:ToObjectSpace(CFrame.lookAt(tg.npcPos, tg.npcPos + look))
	ev:FireServer(action, look, tg.npcModel, part, nil, nil, nil, rel, finisher)
	meleeLocalHit():Fire(tg.npcModel, part, part.Name == "Head" and "Head" or nil, rel, false, true, hitKind(action, vm))
end
-- a breakable barrel hit here: its knock / break shown here now (BarrelClient), the server does the rest
local function barrelStrike(look, reach, viewModel)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local folder = workspace:FindFirstChild("BreakableBarrels")
	local e = ReplicatedStorage:FindFirstChild("BarrelLocalHit")
	if not head then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, workspace.CurrentCamera }
	local hit = workspace:Spherecast(head.Position, 0.6, look * reach, params)
	if hit and folder and e and hit.Instance:IsDescendantOf(folder) then
		local barrel = hit.Instance
		while barrel.Parent ~= folder do
			barrel = barrel.Parent
		end
		e:Fire(barrel, viewModel)
	elseif hit then
		-- (UPDATE 286: a metal boulder - MiningClient shows the ore now)
		local mine = ReplicatedStorage:FindFirstChild("BoulderLocalHit")
		if mine then
			mine:Fire(hit.Instance, viewModel)
		end
	end
end
-- an animal hit here (already named to the server): shown here now
local function animalShown(action, tg, boneRel, vm)
	meleeLocalHit():Fire(tg.model, tg.body, tg.bone.Name, boneRel, not tg.alive, false, hitKind(action, vm))
end
local ROCK = { HIT = "rbxassetid://9125573400", TEXTURE = "rbxasset://textures/particles/smoke_main.dds", GAP = 0.7, lastAt = -10 }
task.spawn(function()
	local s = Instance.new("Sound")
	s.SoundId = ROCK.HIT
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync({ s })
	end)
	s:Destroy()
end)
local function rockOf(part)
	local template = workspace:FindFirstChild("Folder")
	local a = part.Parent
	while a and a ~= workspace do
		if a:IsA("Model") and a.Name:lower():sub(1, 13) == "metal boulder" then
			if template and a:IsDescendantOf(template) then
				return nil
			end
			return a
		end
		a = a.Parent
	end
	return nil
end
local function rockStrike(eye, look, reach)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, workspace:FindFirstChild("BowFx"), workspace:FindFirstChild("StuckArrows") }
	local hit = workspace:Spherecast(eye, 0.6, look * reach, params)
	local rock = hit and rockOf(hit.Instance)
	if not rock then
		return
	end
	local los = workspace:Raycast(eye, hit.Position - eye, params)
	if los and not los.Instance:IsDescendantOf(rock) then
		return
	end
	local now = os.clock()
	local gapOk = now - ROCK.lastAt >= ROCK.GAP
	if gapOk then
		ROCK.lastAt = now
	end
	local left = rock:GetAttribute("OreLeft")
	local ore = gapOk and not (type(left) == "number" and left <= 0)
	local normal = hit.Normal
	local at = Instance.new("Attachment")
	at.Parent = workspace.Terrain
	at.WorldCFrame = CFrame.lookAt(hit.Position, hit.Position + normal, math.abs(normal.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis) + normal * 0.15
	local s = Instance.new("Sound")
	s.SoundId = ROCK.HIT
	s.Volume = ore and 0.85 or 0.55
	s.PlaybackSpeed = (ore and 0.9 or 0.72) + math.random() * 0.08
	s.RollOffMinDistance = 6
	s.RollOffMaxDistance = 80
	s.Parent = at
	s:Play()
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = ROCK.TEXTURE
	dust.Color = ColorSequence.new(Color3.fromRGB(196, 190, 178))
	dust.LightInfluence = 1
	dust.EmissionDirection = Enum.NormalId.Front
	dust.SpreadAngle = Vector2.new(50, 50)
	dust.Speed = NumberRange.new(2, 5)
	dust.Drag = 4
	dust.Acceleration = Vector3.new(0, 1, 0)
	dust.Lifetime = NumberRange.new(0.35, 0.6)
	dust.Rotation = NumberRange.new(0, 360)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.4) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	dust.Rate = 0
	dust.Parent = at
	dust:Emit(ore and 4 or 2)
	local chips = Instance.new("ParticleEmitter")
	chips.Texture = ROCK.TEXTURE
	chips.Color = ColorSequence.new(Color3.fromRGB(146, 142, 134))
	chips.LightInfluence = 1
	chips.EmissionDirection = Enum.NormalId.Front
	chips.SpreadAngle = Vector2.new(40, 40)
	chips.Speed = NumberRange.new(6, 11)
	chips.Acceleration = Vector3.new(0, -40, 0)
	chips.Lifetime = NumberRange.new(0.3, 0.5)
	chips.Size = NumberSequence.new(0.14)
	chips.Rate = 0
	chips.Parent = at
	chips:Emit(ore and 5 or 3)
	game:GetService("Debris"):AddItem(at, 3)
end

-- (attack grunt in the player's chosen voice - VoiceServer)
-- (the spear's whoosh: the shaft cutting the air as it drives out - your own, every thrust. ProSound "Racquet Swish"
-- takes (quiet - turned up) and a weapon swing whoosh, a little slow for a heavy spear; { id, its loudest moment s,
-- volume } (measured with an AudioAnalyzer), timed so that moment falls at WHOOSH_AT s into the stab clip - the
-- point drives out 0.47-0.6 s)
local SPEAR_WHOOSH = { { 9118004736, 0.32, 4.5 }, { 9118006783, 0.21, 7 }, { 140069465157517, 0.13, 0.5 } }
local WHOOSH_AT = 0.54
local function spearWhoosh(clipSpeed)
	local w = SPEAR_WHOOSH[math.random(#SPEAR_WHOOSH)]
	local speed = 0.85 + math.random() * 0.1
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. w[1]
	s.Volume = w[3]
	s.PlaybackSpeed = speed
	s.Parent = workspace.CurrentCamera or workspace
	task.delay(math.max(0, WHOOSH_AT / (clipSpeed or 1) - w[2] / speed), function()
		s:Play()
	end)
	task.delay(2, function()
		s:Destroy()
	end)
end

-- (the spear's cooldown - user 2026-11-26, instead of stamina: a thrust at most every SPEAR_COOLDOWN s (the stab clip
-- is 1.38 s); the crosshair's bar shows it filling back - BowClient reads the player's "SpearCharge" (0 just thrust .. 1
-- ready; set here, on this screen only))
local SPEAR_COOLDOWN = 1.6
-- (the sword: a new swing at most every SWORD_COOLDOWN s - it blends out of the last one's recovery; the crosshair's bar
-- shows it filling back - "SwordCharge". The blade's arc: the directions (yaw, pitch rad, from the view) it sweeps through
-- at the strike - side to side for the slash, top to bottom for the chop; the nearest thing on any of them is hit.
-- Its whoosh: a blade whoosh with a ring / a short swing, { id, loudest at, volume }, loudest at the strike)
-- (the building hammer's tap delay, kept per tool - not on the view model, made new each time it's equipped: switching
-- tools and back made it ready at once, user 2026-11-30)
local TAP_READY = setmetatable({}, { __mode = "k" })
local SWORD = {
	COOLDOWN = 0.95, readyAt = 0, startAt = nil,
	-- (the combo: a swing within CHAIN s of the last one's start goes on to the next; FINISH_REST s after the finisher)
	CHAIN = 1.55, lastAt = -10, step = 0, FINISH_REST = 1.05,
	ARC = {
		side = { { 0.55, -0.1 }, { 0.3, -0.08 }, { 0, -0.06 }, { -0.3, -0.08 }, { -0.55, -0.1 }, { 0, -0.3 } },
		down = { { 0, 0.25 }, { 0, 0.05 }, { 0, -0.15 }, { 0, -0.35 }, { 0, -0.55 }, { 0.15, -0.2 }, { -0.15, -0.2 } },
	},
	WHOOSH = { { 5789211405, 0.10, 1.4 }, { 107298977365340, 0.07, 1.0 } },
}
-- (under water - user 2026-11-26: the thrust drives through water, slower: WATER_SPEED x the clip / the strike / the
-- whoosh, and WATER_COOLDOWN s before the next; going in / coming out it eases between dry and wet over WATER_EASE s,
-- mid-thrust and mid-cooldown too. "In the water" = your head or your body's middle in the terrain's water)
local WATER_SPEED, WATER_COOLDOWN, WATER_EASE = 0.6, 2.6, 0.35
local spearState = { charge = 1, wet = 0 }
function spearState.inWater()
	local character = player.Character
	for _, name in ipairs({ "Head", "HumanoidRootPart" }) do
		local part = character and character:FindFirstChild(name)
		if part then
			local p = part.Position
			local ok, m = pcall(function()
				return workspace.Terrain:ReadVoxels(Region3.new(p - Vector3.new(0.5, 0.5, 0.5), p + Vector3.new(0.5, 0.5, 0.5)):ExpandToGrid(4), 4)
			end)
			if ok and m[1] and m[1][1] and m[1][1][1] == Enum.Material.Water then
				return true
			end
		end
	end
	return false
end
-- (how fast the spear moves now: 1 dry .. WATER_SPEED under water)
function spearState.speed()
	return 1 + (WATER_SPEED - 1) * spearState.wet
end
-- (the view model's spear part: the one held by the Grip4 joint)
local function vmSpear(vm)
	if vm.spearPart == nil then
		vm.spearPart = false
		for key, m in pairs(vm.joints) do
			if key:sub(1, 6) == "Grip4>" then
				vm.spearPart = m.Part1
			end
		end
	end
	return vm.spearPart or nil
end
-- (a fish caught - BowServer "caught": run through its side just behind the stone head, the point out the far side,
-- the fish across the shaft at its real size next to the spear; it flaps a moment, weaker and weaker, then it's in the
-- bag - user 2026-11-26: it was huge and sat on the point)
local function showCatch(vm, fish)
	local spear = vmSpear(vm)
	if not spear or not fish then
		return
	end
	-- (one fish on the spear at a time: a second catch hard on the first - lag bunching them up - takes the first off)
	if vm.onSpear then
		vm.onSpear()
	end
	local len = math.sqrt(spear.Size.Y ^ 2 + spear.Size.Z ^ 2) -- (as drawn)
	local axis = spear.CFrame:VectorToWorldSpace(Vector3.new(0, 1, 1).Unit)
	-- (its real size: a 2.1-stud fish on an 8.7-stud spear - at the view model's drawn scale)
	local worldAt = fish.Position
	local k = vm.rig.scale
	fish.Size *= k
	-- (a skinned mesh: its bones shrink with it - left full size they stretched it back out, fins torn off - and start
	-- from its rest pose, not mid-swim)
	local spine = {}
	for _, b in ipairs(fish:GetDescendants()) do
		if b:IsA("Bone") then
			b.CFrame = b.CFrame.Rotation + b.CFrame.Position * k
			b.Transform = CFrame.identity
		end
	end
	-- (the tail: the spine from behind the head to the tip - joint3 .. joint6 - each bending round the fish's own up
	-- axis, the wave running down to the tail)
	for i, name in ipairs({ "joint3", "joint4", "joint5", "joint6" }) do
		local b = fish:FindFirstChild(name, true)
		if b and b:IsA("Bone") then
			local up = fish.CFrame:ToObjectSpace(b.WorldCFrame):VectorToObjectSpace(Vector3.yAxis)
			table.insert(spine, { bone = b, axis = up.Unit, amp = 0.18 + 0.1 * i, lag = i * 0.9 })
		end
	end
	fish.Anchored, fish.CanCollide, fish.CanQuery, fish.CanTouch, fish.CastShadow, fish.Massless = false, false, false, false, false, true
	-- (its length (mesh X) across the shaft, its thin side (mesh Z) along it - the shaft through its middle)
	local across = axis:Cross(Vector3.yAxis)
	across = across.Magnitude > 0.05 and across.Unit or spear.CFrame.RightVector
	local at = spear.CFrame.Position + axis * len * 0.27
	local rel = spear.CFrame:ToObjectSpace(CFrame.fromMatrix(at, across, axis:Cross(across).Unit))
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = spear, fish
	w.C0 = rel
	w.Parent = fish
	fish.LocalTransparencyModifier = 0
	fish.Parent = vm.model
	-- (in the water: a little blood - a small cloud left where it was run through, like the other sea animals' but
	-- small, and a faint one coming off it on the spear)
	local function wet(p)
		local ok, m = pcall(function()
			return workspace.Terrain:ReadVoxels(Region3.new(p - Vector3.new(0.5, 0.5, 0.5), p + Vector3.new(0.5, 0.5, 0.5)):ExpandToGrid(4), 4)
		end)
		return ok and m[1] and m[1][1] and m[1][1][1] == Enum.Material.Water
	end
	local function cloud(parent, size, speed, life, locked)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxassetid://81497968078344"
		e.Color = ColorSequence.new(Color3.fromRGB(185, 18, 24), Color3.fromRGB(122, 8, 12))
		e.Speed = NumberRange.new(speed * 0.3, speed)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 1.5
		e.Lifetime = NumberRange.new(life * 0.7, life)
		e.Rotation = NumberRange.new(0, 360)
		e.LockedToPart = locked
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.15), NumberSequenceKeypoint.new(1, size) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		e.Rate = 0
		e.Parent = parent
		return e
	end
	if wet(worldAt) then
		local p = Instance.new("Part")
		p.Name = "FishBlood"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
		p.Size = Vector3.new(0.1, 0.1, 0.1)
		p.CFrame = CFrame.new(worldAt)
		p.Parent = workspace
		cloud(p, 1.1, 0.6, 3.5, false):Emit(3)
		game:GetService("Debris"):AddItem(p, 4)
	end
	if wet(workspace.CurrentCamera.CFrame.Position) then
		local a = Instance.new("Attachment")
		a.Parent = fish
		local e = cloud(a, 0.9 * vm.rig.scale, 0.25 * vm.rig.scale, 1.2, true)
		e:Emit(2)
		task.delay(0.35, function()
			if e.Parent then
				e:Emit(1)
			end
		end)
	end
	local t0 = os.clock()
	local conn
	local function done()
		conn:Disconnect()
		fish:Destroy()
		if vm.onSpear == done then
			vm.onSpear = nil
		end
	end
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 1.4 or not fish.Parent then
			done()
			return
		end
		-- (it struggles: the tail beats, the wave running down the body, the whole fish twisting a little on the shaft
		-- - weaker and slower as it dies)
		local life = math.exp(-t * 1.8)
		local beat = t * (14 + 10 * life)
		for _, s in ipairs(spine) do
			s.bone.Transform = CFrame.fromAxisAngle(s.axis, math.sin(beat - s.lag) * s.amp * life)
		end
		w.C0 = rel * CFrame.Angles(0, math.sin(beat + 1.2) * 0.12 * life, math.sin(t * 9) * 0.06 * life)
	end)
	vm.onSpear = done
end

local function fireAttack()
	local voiceEvent = ReplicatedStorage:FindFirstChild("VoiceEvent")
	if voiceEvent then
		voiceEvent:FireServer("attack")
	end
end

-- (the sword's finisher, BSwing - remade 2026-11-27 after the user's video: the backhand swung far left and through the
-- left arm. Now the chop tipped over into a diagonal - a mirrored chop: the sword arm turned about its shoulder by ROLL
-- deg (the raise goes up over the head a little left of the middle, the cut comes down across the middle to the lower
-- right) and the raise kept a little higher (PITCH deg, so the blade over the head stays out of the way). Everything
-- else is the chop's own: its timing, speed and the left hand - the blade never comes near the left arm)
local FINISHER = { ROLL = 50, PITCH = -20 }
local function finisherClip(chop, shoulderC0)
	local s = shoulderC0.Position
	local inv = shoulderC0:Inverse()
	local arm = table.find(chop.joints, "MainHolder>Right Arm")
	local function sm(u)
		u = math.clamp(u, 0, 1)
		return u * u * (3 - 2 * u)
	end
	local frames = {}
	for i, src in ipairs(chop.frames) do
		local t = (i - 1) / chop.fps
		-- (tipped over through the raise and the cut, back upright through the recovery; lifted during the raise only)
		local roll = t < 0.6 and sm(t / 0.2) or 1 - sm((t - 0.6) / 0.6)
		local lift = t < 0.22 and sm(t / 0.2) or 1 - sm((t - 0.22) / 0.14)
		local f = table.clone(src)
		if arm then
			local k = (arm - 1) * 7
			local turn = CFrame.new(s) * CFrame.Angles(math.rad(FINISHER.PITCH * lift), 0, math.rad(FINISHER.ROLL * roll)) * CFrame.new(-s)
			local cf = inv * turn * shoulderC0 * CFrame.new(src[k + 1], src[k + 2], src[k + 3], src[k + 4], src[k + 5], src[k + 6], src[k + 7])
			local axis, angle = cf:ToAxisAngle()
			local h = math.sin(angle / 2)
			f[k + 1], f[k + 2], f[k + 3] = cf.X, cf.Y, cf.Z
			f[k + 4], f[k + 5], f[k + 6], f[k + 7] = axis.X * h, axis.Y * h, axis.Z * h, math.cos(angle / 2)
		end
		frames[i] = f
	end
	return { len = chop.len, fps = chop.fps, joints = chop.joints, frames = frames }
end

-- (the sword's slash - 2026-11-27: as made, its blade went behind / into the left arm as it swept across. The left hand
-- dips out of the way - SLASH_DIP studs (down, back) - from 0.3 s, while the blade sweeps across, and comes back from
-- 0.97 s; the sword arm and blade as made)
local SLASH_DIP = Vector3.new(0, -0.4, 0.4)
local function slashClear(slash, leftC0)
	local arm = table.find(slash.joints, "MainHolder>Left Arm")
	if not arm then
		return slash
	end
	local inv = leftC0:Inverse()
	local function sm(u)
		u = math.clamp(u, 0, 1)
		return u * u * (3 - 2 * u)
	end
	local frames = {}
	for i, src in ipairs(slash.frames) do
		local t = (i - 1) / slash.fps
		local e = t < 0.42 and sm((t - 0.3) / 0.12) or (t < 0.97 and 1 or 1 - sm((t - 0.97) / 0.15))
		local f = table.clone(src)
		local k = (arm - 1) * 7
		local cf = inv * CFrame.new(SLASH_DIP * e) * leftC0 * CFrame.new(src[k + 1], src[k + 2], src[k + 3], src[k + 4], src[k + 5], src[k + 6], src[k + 7])
		local axis, angle = cf:ToAxisAngle()
		local h = math.sin(angle / 2)
		f[k + 1], f[k + 2], f[k + 3] = cf.X, cf.Y, cf.Z
		f[k + 4], f[k + 5], f[k + 6], f[k + 7] = axis.X * h, axis.Y * h, axis.Z * h, math.cos(angle / 2)
		frames[i] = f
	end
	return { len = slash.len, fps = slash.fps, joints = slash.joints, frames = frames }
end

local clipCache = {}
local function getClips(name)
	if clipCache[name] == nil then
		local template = folder:FindFirstChild(name)
		local module = template and template:FindFirstChild("Clips")
		local ok, clips = false, nil
		if module then
			ok, clips = pcall(require, module)
		end
		clipCache[name] = ok and clips or false
		-- (a looped clip whose end doesn't meet its start - the axes' idle jumped back each second, 2026-11-27: its last
		-- third eased onto its first frame)
		local loopMode = MODES[name]
		if ok and clips and loopMode and loopMode.seamless then
			for _, cn in ipairs(loopMode.seamless) do
				local c = clips[cn]
				if c and c.frames and not c.seamFixed and #c.frames > 3 then
					c.seamFixed = true
					local n = #c.frames
					local k = math.max(2, math.floor(n * 0.35))
					local first = c.frames[1]
					for i = n - k + 1, n do
						local u = (i - (n - k)) / k
						u = u * u * (3 - 2 * u)
						local fr = table.clone(c.frames[i])
						for j = 1, #c.joints do
							local q = (j - 1) * 7
							local a = CFrame.new(fr[q + 1], fr[q + 2], fr[q + 3], fr[q + 4], fr[q + 5], fr[q + 6], fr[q + 7])
							local b = CFrame.new(first[q + 1], first[q + 2], first[q + 3], first[q + 4], first[q + 5], first[q + 6], first[q + 7])
							local m = a:Lerp(b, u)
							local axis, angle = m:ToAxisAngle()
							local h = math.sin(angle / 2)
							fr[q + 1], fr[q + 2], fr[q + 3] = m.X, m.Y, m.Z
							fr[q + 4], fr[q + 5], fr[q + 6], fr[q + 7] = axis.X * h, axis.Y * h, axis.Z * h, math.cos(angle / 2)
						end
						c.frames[i] = fr
					end
				end
			end
		end
		-- (a blade with the sword's swings: the finisher - made from its chop, turned about the sword arm's shoulder joint -
		-- where it has one; the side swing's left hand out of the way)
		local bladeMode = MODES[name] and MODES[name].blade
		if ok and clips and bladeMode and clips.SSwing and clips.TSwing and not clips.BSwing then
			local shoulder, leftShoulder
			for _, m in ipairs(template:GetDescendants()) do
				if m:IsA("Motor6D") and m.Part0 and m.Part1 and m.Part0.Name == "MainHolder" then
					if m.Part1.Name == "Right Arm" then
						shoulder = m.C0
					elseif m.Part1.Name == "Left Arm" then
						leftShoulder = m.C0
					end
				end
			end
			if bladeMode.finisher then
				clips.BSwing = shoulder and finisherClip(clips.TSwing, shoulder) or clips.TSwing
			end
			-- (the slash: the left hand out of its blade's way)
			if leftShoulder and clips.SSwing then
				clips.SSwing = slashClear(clips.SSwing, leftShoulder)
			end
		end
	end
	return clipCache[name] or nil
end

local current -- the shown view model: { tool, model, root, rootToPivot, offset, motors, clips, mode, ... }
local visible = false

local function smoother(x)
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

local function sampleClip(clip, t)
	-- (a glide - see MODES: every joint eased from its pose at the start to the target pose, on its own timing)
	if clip.glide then
		local p = clip.len > 0 and t / clip.len or 1
		local pose = {}
		for key, to in pairs(clip.to) do
			local ph = clip.phase[key] or clip.phase.default
			pose[key] = (clip.from[key] or CFrame.identity):Lerp(to, smoother((p - ph[1]) / (ph[2] - ph[1])))
		end
		return pose
	end
	local f = t * clip.fps
	local i = math.floor(f)
	local n = #clip.frames
	local a = clip.frames[math.clamp(i + 1, 1, n)]
	local b = clip.frames[math.clamp(i + 2, 1, n)]
	local w = math.clamp(f - i, 0, 1)
	local pose = {}
	for j, key in ipairs(clip.joints) do
		local k = (j - 1) * 7
		local ca = CFrame.new(a[k + 1], a[k + 2], a[k + 3], a[k + 4], a[k + 5], a[k + 6], a[k + 7])
		local cb = CFrame.new(b[k + 1], b[k + 2], b[k + 3], b[k + 4], b[k + 5], b[k + 6], b[k + 7])
		pose[key] = ca:Lerp(cb, w)
	end
	return pose
end

-- start a clip; looped clips run until replaced, others call onEnd when they finish
local function play(name, looped, onEnd)
	local vm = current
	local clip = vm and vm.clips[name]
	if not clip then
		return
	end
	-- (fade from wherever the joints are now - their pose before the arrow's nudge)
	local from = {}
	for key, motor in pairs(vm.motors) do
		from[key] = vm.raw and vm.raw[key] or motor.Transform
	end
	vm.clip, vm.clipName, vm.t, vm.looped, vm.onEnd = clip, name, 0, looped, onEnd
	vm.clipSpeed = 1
	vm.fadeFrom, vm.fadeT = from, 0
end

-- glide from wherever the joints are now into the first pose of clip `name` (then onEnd); it counts as `asName`
local function glideTo(name, asName, spec, onEnd)
	local vm = current
	local target = vm and vm.clips[name]
	if not target then
		return
	end
	local from = {}
	for key, motor in pairs(vm.motors) do
		from[key] = vm.raw and vm.raw[key] or motor.Transform
	end
	vm.clip = { glide = true, len = spec.time, from = from, to = sampleClip(target, 0), phase = spec.phase }
	vm.clipName, vm.t, vm.looped, vm.onEnd = asName, 0, false, onEnd
	vm.fadeFrom = nil
end

local function playIdle()
	if current then
		current.busy = false
		play(current.mode.idle, true)
	end
end

local function setVisible(value)
	if visible == value then
		return
	end
	visible = value
	if current then
		for part, transparency in pairs(current.shown) do
			part.Transparency = transparency
			part.LocalTransparencyModifier = value and 0 or 1
		end
		-- (the tool in the character's hand is hidden on this screen while the arms show it)
		for _, part in ipairs(current.tool:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = value and 1 or 0
			elseif part:IsA("ParticleEmitter") and part.Parent.Name == "FlamePoint" then
				part.Enabled = not value
			end
		end
		for _, fx in ipairs(current.model:GetDescendants()) do
			if fx:IsA("ParticleEmitter") and fx.Parent.Name == "FlamePoint" then
				fx.Enabled = value
			end
		end
	end
end

local function unequip()
	if not current then
		return
	end
	if current.throw then
		player:SetAttribute("SpearThrowCharge", nil)
	end
	setVisible(false)
	shared.GrappleVMMuzzle = nil
	for _, connection in ipairs(current.connections) do
		connection:Disconnect()
	end
	current.model:Destroy()
	current = nil
	visible = false
end

-- (the fists: a stand-in for a tool - its "click" is the left mouse button while nothing is in hand)
local UserInputService = game:GetService("UserInputService")
local fistClick, fistRelease = Instance.new("BindableEvent"), Instance.new("BindableEvent")
local FISTS = { Activated = fistClick.Event, Deactivated = fistRelease.Event }
function FISTS:GetAttribute(n)
	if n == "ViewModel" then
		return "BareFistAnim1"
	end
end
function FISTS:GetDescendants()
	return {}
end
function FISTS:FindFirstChild()
	return nil
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 or UserInputService:GetFocusedTextBox() then
		return
	end
	if current and current.tool == FISTS and not current.heldId then
		fistClick:Fire()
	end
end)

-- ---- the throw (Q with the spear - user 2026-11-26; studied from javelin / spear throwing: the arm drawn back with the
-- spear over the shoulder, its point on the target, the other arm out in front; then the arm whips through - most of
-- the speed in the last moment - and lets go, and follows through down and across)
-- Every pose in camera space, full size (x right, y up, -z ahead): H the right hand, d the spear's direction, s which
-- way the arm runs back from the hand (to the shoulder); L the left hand, sL its arm. The throw starts from wherever the
-- idle clip has the arms that frame and goes through: lift (on the way back) -> cocked (held while Q is held) ->
-- release (the spear leaves at THROW.letGo of the way there) -> follow -> away (out of view, until the spear's tool goes
-- and the bare hands come up). Under water it all runs at spearState.speed().
local Spear = require(ReplicatedStorage:WaitForChild("SpearThrow"))
local THROW = {
	-- (s, on land. The draw-back unhurried - a big swing done fast jumps from frame to frame; the whip stays quick)
	time = { windup = 0.55, deliver = 0.15, follow = 0.45 },
	letGo = 0.72, -- (the spear leaves the hand this far through the delivery)
	lift = { H = Vector3.new(1.05, -0.55, -2.3), d = Vector3.new(0.10, 0.45, -0.89), s = Vector3.new(0.35, -0.8, 0.48),
		L = Vector3.new(-0.5, -1.4, -2.2), sL = Vector3.new(-0.25, -0.6, 0.76) },
	-- (the forearm rising from below to the hand - the elbow low - not lying back past your face)
	cocked = { H = Vector3.new(0.95, 0.05, -1.55), d = Vector3.new(-0.10, 0.12, -0.99), s = Vector3.new(0.22, -0.93, 0.3),
		L = Vector3.new(-0.85, -0.8, -2.4), sL = Vector3.new(-0.3, -0.75, 0.6) },
	-- (fully charged: drawn further back and a little up, the point still on the target, the off hand reaching further)
	full = { H = Vector3.new(1.02, 0.16, -0.98), d = Vector3.new(-0.08, 0.15, -0.985), s = Vector3.new(0.25, -0.93, 0.27),
		L = Vector3.new(-0.78, -0.74, -2.6), sL = Vector3.new(-0.3, -0.75, 0.6) },
	release = { H = Vector3.new(0.5, -0.45, -3.3), d = Vector3.new(-0.02, 0.05, -1), s = Vector3.new(0.28, -0.62, 0.73),
		L = Vector3.new(-1.1, -1.6, -1.6), sL = Vector3.new(-0.4, -0.2, 0.9) },
	follow = { H = Vector3.new(0.15, -1.9, -2.6), d = Vector3.new(-0.1, -0.5, -0.86), s = Vector3.new(0.4, 0.1, 0.9),
		L = Vector3.new(-1.25, -2.6, -0.9), sL = Vector3.new(-0.4, 0, 0.92) },
	away = { H = Vector3.new(0.5, -3.4, -1.2), d = Vector3.new(0, -0.8, -0.6), s = Vector3.new(0.4, 0.3, 0.87),
		L = Vector3.new(-1.3, -3.4, -0.4), sL = Vector3.new(-0.4, 0.1, 0.91) },
	HAND = Vector3.new(0, -2.2, 0), -- (an arm's hand end, its own space)
	RAISE = 0.45, -- s: the bare hands coming up after the throw
	-- (sounds: a cloth rustle drawing back (a soft one again at full charge), a real javelin whoosh at the whip -
	-- { id, loudest at (s), volume } measured with an AudioAnalyzer)
	RUSTLE = { 128785182972086, 0.1, 0.45 }, -- "cloth movement_2" (drawing back; softer at full charge)
	WHOOSH = { 608600954, 0.1, 1.3 }, -- "javelin_throw"
	-- (no creak while charging - it sounded like a bowstring; no sway / shaking - a spear is held steady)
}
-- (a sound on the arms - not in the world, gone with them)
function THROW.sound(vm, s, volume, speed, looped)
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxassetid://" .. s[1]
	snd.Volume = volume
	snd.PlaybackSpeed = speed
	snd.Looped = looped == true
	snd.Parent = vm.model
	snd:Play()
	if not looped then
		task.delay(3, function()
			snd:Destroy()
		end)
	end
	return snd
end
local throwRaiseAt = -10
local FIELDS = { "H", "d", "s", "L", "sL" }
local DIRS = { d = true, s = true, sL = true }
-- (a smooth path from a through b - passed half way - to c)
function THROW.curve(a, b, c, u)
	local out = {}
	for _, k in ipairs(FIELDS) do
		local ctrl = b[k] * 2 - (a[k] + c[k]) / 2
		local v = a[k] * (1 - u) ^ 2 + ctrl * (2 * u * (1 - u)) + c[k] * (u * u)
		out[k] = DIRS[k] and v.Unit or v
	end
	return out
end
function THROW.lerp(a, b, u)
	local out = {}
	for _, k in ipairs(FIELDS) do
		local v = a[k]:Lerp(b[k], u)
		out[k] = DIRS[k] and v.Unit or v
	end
	return out
end
-- (held back: drawn further back by the charge `k` - steady, no sway)
function THROW.held(k)
	return THROW.lerp(THROW.cocked, THROW.full, k)
end
-- (the right arm: its hand on H, the spear in it - held as the clip holds it - pointing d, the arm back along s)
function THROW.setRight(vm, holder, dArm, H, d, sDir)
	local ra = vm.joints["MainHolder>Right Arm"]
	local cosPhi = math.clamp(dArm:Dot(Vector3.yAxis), -1, 1)
	local w = sDir - d * sDir:Dot(d)
	if w.Magnitude < 1e-3 then
		w = d:Cross(Vector3.xAxis)
	end
	local v2 = d * cosPhi + w.Unit * math.sqrt(math.max(0, 1 - cosPhi * cosPhi))
	local function frame(a, b)
		local n = a:Cross(b).Unit
		return CFrame.fromMatrix(Vector3.zero, a, n, a:Cross(n))
	end
	local R = frame(d, v2) * frame(dArm, Vector3.yAxis):Inverse()
	local arm = R + (H - R * THROW.HAND)
	ra.Transform = (holder * ra.C0):Inverse() * arm * ra.C1
end
-- (the left arm: its hand on L, the arm back along sL - turned from how it was when the throw began)
function THROW.setLeft(vm, holder, base, H, sL)
	local la = vm.joints["MainHolder>Left Arm"]
	local y0 = base.UpVector
	local axis = y0:Cross(sL)
	local R = base.Rotation
	if axis.Magnitude > 1e-4 then
		R = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(y0:Dot(sL), -1, 1))) * R
	end
	local arm = R + (H - R * THROW.HAND)
	la.Transform = (holder * la.C0):Inverse() * arm * la.C1
end
-- (where the throw goes: through the crosshair - first person - or the mouse, from the head)
local throwRay = RaycastParams.new()
throwRay.FilterType = Enum.RaycastFilterType.Exclude
function THROW.aim(head, camera)
	local firstPerson = (camera.CFrame.Position - head.Position).Magnitude < 1.5
	-- (2026-12-04, user: "center the cursor for the mobile players in middle so the cursor cant move") a phone / tablet (touch, no mouse): the middle of the screen, like first person
	local screen = (firstPerson or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)) and camera.ViewportSize / 2 or UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	throwRay.FilterDescendantsInstances = { player.Character, camera, workspace:FindFirstChild("BowFx"),
		workspace:FindFirstChild("StuckArrows"), workspace:FindFirstChild("ThrownSpears") }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, throwRay)
	local target = hit and hit.Position or ray.Origin + ray.Direction * 1000
	local dir = target - head.Position
	return dir.Magnitude > 0.1 and dir.Unit or camera.CFrame.LookVector
end
-- the spear leaves the hand: to the server ("throw"), and its flight drawn here at once (BowClient), from where the spear
-- in your hand is, gliding onto its real line
function THROW.fire(vm)
	local th = vm.throw
	th.released = true
	throwRaiseAt = os.clock()
	local camera = workspace.CurrentCamera
	local head = player.Character and player.Character:FindFirstChild("Head")
	local ev = ReplicatedStorage:FindFirstChild("BowEvent")
	if not (camera and head and ev) then
		return
	end
	local dir = THROW.aim(head, camera)
	local token = math.random(1, 2 ^ 30)
	ev:FireServer("throw", dir, token)
	-- (charged from pressing Q until now - the server times it the same way)
	local charge = Spear.chargeAt(os.clock() - th.pressAt)
	player:SetAttribute("SpearThrowCharge", nil)
	local speed = Spear.speedFor(charge) * (Spear.isWater(head.Position) and Spear.WATER_SPEED or 1)
	local pos = head.Position + dir * Spear.START
	local vis = Vector3.zero
	local sp = vmSpear(vm)
	if sp and visible then
		local rel = camera.CFrame:ToObjectSpace(sp.CFrame)
		vis = camera.CFrame:PointToWorldSpace(rel.Position / vm.rig.scale) - pos
	end
	local bind = player:FindFirstChild("SpearThrowLocal")
	if bind then
		bind:Fire(pos, dir * speed, token, vis, charge, vm.tool and vm.tool.Name)
	end
	-- (the spear in your hand flies on off it - along itself, at the throw's speed - until the real one is wholly in front
	-- of your face (BowClient hides that one until then): its butt 1.5 studs ahead of the eye)
	if sp then
		local handle = vm.tool and vm.tool.FindFirstChild and vm.tool:FindFirstChild("Handle")
		local half = handle and select(2, Spear.axis(handle)) or 4.35
		local rel = camera.CFrame:ToObjectSpace(sp.CFrame)
		th.launch = {
			at = os.clock(), rel = rel, speed = speed,
			dir = rel:VectorToWorldSpace((Spear.axis(sp))),
			time = math.max(0.03, (half + 1.5 - Spear.START) / math.max(speed, 1)),
		}
	end
end
-- every frame of a throw: after the idle clip has posed the arms (step)
function THROW.step(vm, dt)
	local th = vm.throw
	local J = vm.joints
	local hm, ra, la, g = J["HumanoidRootPart>MainHolder"], J["MainHolder>Right Arm"], J["MainHolder>Left Arm"], J["Right Arm>Grip4"]
	local sj
	for key, m in pairs(J) do
		if key:sub(1, 6) == "Grip4>" then
			sj = m
		end
	end
	if not (hm and ra and la and g and sj) then
		vm.throw, vm.busy = nil, false
		return
	end
	local holder = vm.offset * hm.C0 * hm.Transform * hm.C1:Inverse()
	local rArm = holder * ra.C0 * ra.Transform * ra.C1:Inverse()
	local lArm = holder * la.C0 * la.Transform * la.C1:Inverse()
	local dArm = (g.C0 * g.Transform * g.C1:Inverse() * sj.C0 * sj.C1:Inverse()):VectorToWorldSpace((Spear.axis(sj.Part1))) -- (its direction only)
	if not th.k0 then
		th.k0 = { H = rArm:PointToWorldSpace(THROW.HAND), d = rArm:VectorToWorldSpace(dArm), s = rArm.UpVector,
			L = lArm:PointToWorldSpace(THROW.HAND), sL = lArm.UpVector }
		th.lBase = lArm
	end
	th.t += dt * spearState.speed()
	-- (the charge while Q is held - the crosshair's bar shows it: "SpearThrowCharge")
	if th.held then
		th.charge = Spear.chargeAt(os.clock() - th.pressAt)
		player:SetAttribute("SpearThrowCharge", th.charge)
	end
	local function whip(pose)
		th.phase, th.t, th.from = "deliver", 0, pose
		th.deliverTime = THROW.time.deliver * (1.15 - 0.3 * th.charge) -- (harder: a faster whip)
		-- (third person: the user's throw lets go when this one does - Tool3P)
		Tool3P.throw(player.Character, vm.tool:GetAttribute("ViewModel"), "whip", th.deliverTime * THROW.letGo / spearState.speed())
		-- (its whoosh, loudest at the release)
		THROW.sound(vm, THROW.WHOOSH, THROW.WHOOSH[3] * (0.6 + 0.4 * th.charge), (1.05 - 0.12 * th.charge) * spearState.speed())
	end
	local pose
	if th.phase == "windup" then
		local u = math.clamp(th.t / THROW.time.windup, 0, 1)
		-- (a gentle ease in and out: its fastest moment only ~1.6x its average - no big jumps between frames)
		pose = THROW.curve(th.k0, THROW.lift, THROW.cocked, 0.5 - 0.5 * math.cos(math.pi * u))
		if u >= 1 then
			if th.held then
				th.phase, th.t = "charging", 0
			else
				whip(pose)
			end
		end
	elseif th.phase == "charging" then
		pose = THROW.held(smoother(th.charge))
		-- (fully drawn: a soft shift of the arm, heard once)
		if th.charge >= 1 and not th.fullSound then
			th.fullSound = true
			THROW.sound(vm, THROW.RUSTLE, THROW.RUSTLE[3] * 0.45, 0.82 * spearState.speed())
		end
		if not th.held then
			whip(pose)
		end
	elseif th.phase == "deliver" then
		-- (speeding up all the way to the release - the whip)
		local u = math.clamp(th.t / th.deliverTime, 0, 1)
		pose = THROW.lerp(th.from, THROW.release, u ^ 2.2)
		if u >= THROW.letGo and not th.released then
			THROW.fire(vm)
		end
		if u >= 1 then
			th.phase, th.t = "follow", 0
		end
	elseif th.phase == "follow" then
		-- (carrying on through, slowing, down and out of view)
		local u = math.clamp(th.t / THROW.time.follow, 0, 1)
		pose = THROW.curve(THROW.release, THROW.follow, THROW.away, 1 - (1 - u) ^ 2)
		if u >= 1 then
			th.phase, th.t = "gone", 0
		end
	else
		pose = THROW.away
		-- (the server didn't take the throw - the spear is still in hand: back up, as it was)
		if th.t > 1.2 / math.max(spearState.speed(), 0.1) and vm.tool and vm.tool.Parent and not vm.tool:GetAttribute("Thrown") then
			vm.throw, vm.busy = nil, false
			vm.raise = 0
			local sp = vmSpear(vm)
			if sp then
				sp.LocalTransparencyModifier = visible and 0 or 1
			end
			playIdle()
			return
		end
	end
	THROW.setRight(vm, holder, dArm, pose.H, pose.d, pose.s)
	THROW.setLeft(vm, holder, th.lBase, pose.L, pose.sL)
end
-- Q: draw back (tap: it flies as soon as it's back; hold: it waits until you let go)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode ~= Spear.KEY or processed or UserInputService:GetFocusedTextBox() then
		return
	end
	local vm = current
	if not vm or not vm.mode.spear or vm.tool == FISTS or vm.busy or vm.throw or vm.tool:GetAttribute("Thrown") then
		return
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or player:GetAttribute("Sleeping") then
		return
	end
	vm.busy = true
	vm.throw = { phase = "windup", t = 0, held = true, pressAt = os.clock(), charge = 0 }
	-- (third person: the user's throw draws back with this one - Tool3P)
	Tool3P.throw(player.Character, vm.tool:GetAttribute("ViewModel"), "draw", THROW.time.windup / spearState.speed())
	local ev = ReplicatedStorage:FindFirstChild("BowEvent")
	if ev then
		ev:FireServer("throwDraw")
	end
	THROW.sound(vm, THROW.RUSTLE, THROW.RUSTLE[3], (0.95 + math.random() * 0.1) * spearState.speed())
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Spear.KEY and current and current.throw then
		current.throw.held = false
	end
end)

-- the building hammer's tap (2026-12-02): played when BuildingClient asks (ReplicatedStorage.BuildHammerSwing) - only
-- when the hammer / the Building Plan does something (a piece placed, hit or upgraded - user: "when I click M2 play it
-- but only if I upgrade something"), first person and third alike; false (nothing) while it cools down - the action
-- waits for it, so its cooldown is the building's too
local function tapNow(vm)
	-- (the building hammer's tap: no damage, nothing sent to the server - BuildHammerHit for the building
	-- scripts)
	local tap = vm.mode.tap
	-- (swimming: no hammer - only the spear in the water, user 2026-12-03)
	local swimHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if swimHum and swimHum:GetState() == Enum.HumanoidStateType.Swimming then
		return false
	end
	local now = os.clock()
	if now < (TAP_READY[vm.tool] or 0) then
		return false
	end
	TAP_READY[vm.tool] = now + tap.cooldown
	vm.busy = true
	local clipName = vm.mode.swings[1]
	play(clipName, false, playIdle)
	vm.clipSpeed = tap.speed
	-- (third person: the user's Hammer Swing, landing with this one - Tool3P)
	Tool3P.swing(player.Character, vm.tool:GetAttribute("ViewModel"), tap.speed)
	local w = tap.whoosh[math.random(#tap.whoosh)]
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxassetid://" .. w[1]
	snd.Volume = w[3]
	snd.PlaybackSpeed = 1.05 + math.random() * 0.1
	snd.Parent = vm.model
	task.delay(math.max(0, tap.strike / tap.speed - w[2] / snd.PlaybackSpeed), function()
		if snd.Parent then
			snd:Play()
		end
	end)
	task.delay(2, function()
		snd:Destroy()
	end)
	task.spawn(function()
		while current == vm and vm.clipName == clipName and vm.t < tap.strike do
			task.wait()
		end
		local camera = workspace.CurrentCamera
		local hook = ReplicatedStorage:FindFirstChild("BuildHammerHit")
		if current ~= vm or vm.clipName ~= clipName or not camera or not hook then
			return
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { camera, player.Character }
		local hit = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * tap.reach, params)
		hook:Fire(hit and hit.Instance, hit and hit.Position, hit and hit.Normal, vm.tool)
	end)
	return true
end
local hammerSwing = ReplicatedStorage:FindFirstChild("BuildHammerSwing")
if hammerSwing then
	hammerSwing:Destroy()
end
hammerSwing = Instance.new("BindableFunction")
hammerSwing.Name = "BuildHammerSwing"
hammerSwing.OnInvoke = function()
	return current ~= nil and current.mode.tap ~= nil and tapNow(current)
end
hammerSwing.Parent = ReplicatedStorage

local function heldItemId(character)
	local predict = player:GetAttribute("HeldPredict")
	local at = player:GetAttribute("HeldPredictAt")
	if type(predict) == "string" and type(at) == "number" and os.clock() - at < 1 then
		return predict ~= "" and predict or nil
	end
	return character:GetAttribute("HeldItem")
end

local function equip(tool)
	unequip()
	local name = tool:GetAttribute("ViewModel")
	local template = name and folder:FindFirstChild(name)
	local clips = name and getClips(name)
	local mode = name and MODES[name]
	if not (template and clips and mode) then
		return
	end
	local model = template:Clone()
	local module = model:FindFirstChild("Clips")
	if module then
		module:Destroy()
	end
	local heldId = tool == FISTS and player.Character and heldItemId(player.Character) or nil
	local heldTemplate = heldId and ReplicatedStorage:FindFirstChild("HeldItems") and ReplicatedStorage.HeldItems:FindFirstChild(heldId)
	local heldArm = heldTemplate and heldTemplate.PrimaryPart and model:FindFirstChild("Right Arm")
	if heldArm then
		local item = heldTemplate:Clone()
		local grip = item.PrimaryPart
		local main, vol = nil, 0
		for _, d in ipairs(item:GetDescendants()) do
			if d:IsA("BasePart") and d ~= grip and d.Size.X * d.Size.Y * d.Size.Z > vol then
				main, vol = d, d.Size.X * d.Size.Y * d.Size.Z
			end
		end
		local rel = main and grip.CFrame:ToObjectSpace(main.CFrame) or CFrame.identity
		local ax = { rel.RightVector, rel.UpVector, -rel.LookVector }
		local dims = main and { main.Size.X, main.Size.Y, main.Size.Z } or { 1, 1, 1 }
		local order = { 1, 2, 3 }
		table.sort(order, function(a, b)
			return dims[a] > dims[b]
		end)
		local long = dims[order[1]]
		local upright = heldTemplate:GetAttribute("Upright")
		local holdUp, holdFront = heldTemplate:GetAttribute("HoldUp"), heldTemplate:GetAttribute("HoldFront")
		local thin = not upright and long >= 3 * dims[order[2]]
		local toCam = Vector3.new(-0.49, 0.55, -0.68)
		local len = upright and 0.62 or thin and math.clamp(0.5 + 0.7 * long, 0.75, 1.7) or math.clamp(0.35 + 0.75 * long, 0.6, 1.15) * (dims[order[3]] > long * 0.5 and 0.85 or 1)
		local scale = len / long * (holdUp and 0.82 or 1) * (heldTemplate:GetAttribute("InFist") or 1)
		local aL = upright and ax[2] or ax[order[1]]
		local aS = upright and ax[3] or ax[order[3]]
		local ld = (upright and Vector3.new(0, 0, -1) + toCam * 0.4 or Vector3.new(0.8, -0.6, thin and -0.1 or 0)).Unit
		local face = upright and Vector3.new(-1, 0, 0) or Vector3.new(0, 0, -1)
		local fn = (face - ld * face:Dot(ld)).Unit
		local turn = CFrame.fromMatrix(Vector3.zero, ld, fn:Cross(ld), fn) * CFrame.fromMatrix(Vector3.zero, aL, aS:Cross(aL), aS):Inverse()
		local camUp, camBack = Vector3.new(-0.106, -0.59, -0.8).Unit, Vector3.new(-0.029, 0.807, -0.59)
		if holdUp then
			camBack = (camBack - camUp * camBack:Dot(camUp)).Unit
			local front = CFrame.fromAxisAngle(camUp, math.rad(25)):VectorToWorldSpace(camBack)
			turn = CFrame.fromMatrix(Vector3.zero, camUp, front, camUp:Cross(front)) * CFrame.fromMatrix(Vector3.zero, holdUp, holdFront, holdUp:Cross(holdFront)):Inverse()
		end
		local gloved = 0
		local armorFolder = player.Character and player.Character:FindFirstChild("Armor")
		for _, d in ipairs(armorFolder and armorFolder:GetDescendants() or {}) do
			local o = d:GetAttribute("Offset")
			if d:GetAttribute("Limb") == heldArm.Name and typeof(o) == "CFrame" and o.Y < 0 then
				gloved = 0.1
			end
		end
		local spot
		if upright then
			spot = Vector3.new(-0.32, -1.95, -0.33 - gloved) + ld * (dims[2] * scale / 2) - turn:VectorToWorldSpace(rel.Position * scale)
		else
			local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
			local top, near, far = -1e9, 1e9, -1e9
			for _, d in ipairs(item:GetDescendants()) do
				if d:IsA("BasePart") and d ~= grip and d.Transparency < 1 then
					local r = grip.CFrame:ToObjectSpace(d.CFrame)
					for c = 0, 7 do
						local p = turn:VectorToWorldSpace(r:PointToWorldSpace(d.Size * Vector3.new(c % 2 * 2 - 1, c // 2 % 2 * 2 - 1, c // 4 * 2 - 1) / 2) * scale)
						lo, hi = lo:Min(p), hi:Max(p)
						top = math.max(top, p:Dot(camUp))
						near, far = math.min(near, p:Dot(camBack)), math.max(far, p:Dot(camBack))
					end
				end
			end
			spot = Vector3.new(-0.3 - (lo.X + hi.X) / 2, (thin and -2.05 or -1.95) - (lo.Y + hi.Y) / 2, -0.35 - gloved - hi.Z)
			if holdUp then
				local x = -0.23 - hi.X
				local u = Vector3.new(0, -2.2, -0.35):Dot(camUp) + 0.05 - top - camUp.X * x
				local b = Vector3.new(0, -1.95, 0):Dot(camBack) - (near + far) / 2 - camBack.X * x
				local det = camUp.Y * camBack.Z - camUp.Z * camBack.Y
				spot = Vector3.new(x, (u * camBack.Z - camUp.Z * b) / det, (camUp.Y * b - u * camBack.Y) / det)
			end
			if heldTemplate:GetAttribute("InFist") then
				spot = Vector3.new(-0.08, -1.96, -0.37) - (lo + hi) / 2
			end
		end
		for _, d in ipairs(item:GetDescendants()) do
			if d:IsA("WeldConstraint") then
				d:Destroy()
			elseif d:IsA("BasePart") and d ~= grip then
				local r = grip.CFrame:ToObjectSpace(d.CFrame)
				d.Size *= scale
				local weld = Instance.new("Weld")
				weld.Part0 = grip
				weld.Part1 = d
				weld.C0 = r.Rotation + r.Position * scale
				weld.Parent = d
			end
		end
		local weld = Instance.new("Weld")
		weld.Part0 = heldArm
		weld.Part1 = grip
		weld.C0 = CFrame.new(spot) * turn
		weld.Parent = grip
		item.Parent = model
	end
	local root = model:WaitForChild("HumanoidRootPart")
	local offset = CFrame.new(0.05, -0.01, 0.1)
	local offsetModule = template:FindFirstChild("offset")
	if offsetModule and offsetModule:IsA("ModuleScript") then
		local ok, value = pcall(require, offsetModule)
		if ok and typeof(value) == "CFrame" then
			offset = value
		end
	end
	local shown = {}
	local motors = {}
	local joints = {}
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Anchored = item == root
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			item.CastShadow = false
			item.Massless = true
			if HELPERS[item.Name] or item.Transparency >= 1 then
				item.Transparency = 1
			else
				shown[item] = item.Transparency
			end
			item.LocalTransparencyModifier = 1
		elseif item:IsA("Motor6D") and item.Part0 and item.Part1 then
			motors[item.Part0.Name .. ">" .. item.Part1.Name] = item
			joints[item.Part0.Name .. ">" .. item.Part1.Name] = item
		elseif item:IsA("Weld") and item.Part0 and item.Part1 then
			joints[item.Part0.Name .. ">" .. item.Part1.Name] = item
		elseif item:IsA("BaseScript") then
			item.Enabled = false
		elseif item:IsA("ParticleEmitter") and item.Parent.Name == "FlamePoint" then
			item.Enabled = false
		end
	end
	current = {
		tool = tool,
		shirt = player.Character and player.Character:FindFirstChildOfClass("Shirt"),
		colors = player.Character and player.Character:FindFirstChildOfClass("BodyColors"),
		armor = player.Character and player.Character:GetAttribute("ArmorSet") or "",
		model = model,
		root = root,
		rootToPivot = root.CFrame:ToObjectSpace(model:GetPivot()),
		offset = offset,
		motors = motors,
		joints = joints,
		clips = clips,
		mode = mode,
		shown = shown,
		swingIndex = 0,
		motion = Look.newMotion(),
		busy = false,
		holding = false,
		heldId = heldId,
		connections = {},
	}
	visible = false
	model.Parent = workspace.CurrentCamera or workspace
	-- (the bow's nocked arrow: shown only while there are arrows, and not during the shot)
	local nock = model:FindFirstChild("ARrow", true)
	current.nock = nock and nock:IsA("BasePart") and nock or nil
	-- (and while it's nocked the bowstring runs to the arrow's nock - where the hand holds it, at rest and drawn;
	-- during the shot and with no arrow it goes back to its own point)
	if current.nock then
		local ropes = {}
		for _, r in ipairs(model:GetDescendants()) do
			if r:IsA("RopeConstraint") and r.Attachment0 then
				table.insert(ropes, r)
			end
		end
		if #ropes > 0 then
			local half = (current.nock.Size.Y + current.nock.Size.Z) / 2 * math.sqrt(0.5)
			local nockAtt = Instance.new("Attachment")
			nockAtt.Name = "Nock"
			nockAtt.Position = -Vector3.new(0, 1, 1).Unit * half
			nockAtt.Parent = current.nock
			current.ropes, current.nockAtt, current.stringAtt = ropes, nockAtt, ropes[1].Attachment0
		end
	end
	-- (the arms: the player's skin colour and shirt, Look.ARM thick - the bow sets its own thickness, BOW W)
	Look.dress(model, player.Character, not mode.posed and Look.ARM or nil)
	for _, piece in ipairs(model:GetChildren()) do
		if piece:GetAttribute("VMArmor") then
			shown[piece] = piece.Transparency
			piece.LocalTransparencyModifier = 1
		end
	end
	-- (drawn small and close: never into the ground / walls / bodies - ViewModelLook.shrink / present)
	current.rig = Look.shrink(model, root, Look.VM_SCALE)
	current.raise = 0
	playIdle()
	-- (the grappling hook's crossbow: its own poses - CrossbowPose)
	if mode.grapple then
		current.xbow = CrossbowPose.setup(current)
	end
	-- (the fishing rod: its own poses - FishingRodPose)
	if mode.rod then
		current.rod = FishingRodPose.setup(current)
	end
	if mode.bucket then
		current.bucket = BucketPose.setup(current)
	end
	-- (the bow's own poses - BOW: it starts at rest)
	if mode.posed and current.nock then
		current.arrowHalf = (current.nock.Size.Y + current.nock.Size.Z) / 2 * math.sqrt(0.5) / current.rig.scale -- (full size)
		-- (the bow mesh's own axes: flat in its YZ, the limbs along its two string anchors, the string side across)
		local limb = (joints["Bow>Top1"].C0.Position - joints["Bow>Bottom1"].C0.Position).Unit
		current.bowSpace = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, limb, Vector3.xAxis:Cross(limb)):Inverse()
		current.bow = { state = bowCopy(BOW.rest), clock = 0 }
		current.arms = {}
		for _, name in ipairs({ "Left Arm", "Right Arm" }) do
			local arm = model:FindFirstChild(name)
			if arm then
				table.insert(current.arms, arm)
			end
		end
	end

	local vm = current
	local function hold(down)
		if current ~= vm or (down and not visible) then
			return
		end
		local h = vm.mode.hold
		if down then
			-- (no arrows, no draw - BowServer / BowClient)
			if h.into == "draw" and (player:GetAttribute("Arrows") or 0) <= 0 then
				return
			end
			vm.holding = true
			vm.busy = true
			local function drawn()
				play(h.loop, true)
			end
			if vm.bow then
				bowTo(vm, BOW.drawn, BOW.draw, h.into, function()
					vm.clipName = h.loop
				end)
			elseif vm.mode.glide then
				glideTo(h.loop, h.into, vm.mode.glide, drawn)
			else
				play(h.into, false, drawn)
			end
		elseif vm.holding then
			vm.holding = false
			if vm.bow then
				-- (the string snaps forward, the hand flies back off it, then everything settles to rest; the arrow is
				-- hidden from now - it has flown - and the next one fades in at rest)
				local s0 = vm.bow.state
				local snapTo = bowCopy(s0)
				snapTo.D, snapTo.H = 0.13, 0
				snapTo.Relax = s0.R - s0.A.Unit * s0.D + BOW.FLY
				bowTo(vm, snapTo, BOW.snap, h.out, function()
					bowTo(vm, BOW.rest, BOW.settle, h.out, function()
						vm.clipName = vm.mode.idle
						vm.busy = false
					end)
				end)
				vm.recoilT = 0
			elseif vm.mode.release then
				glideTo(vm.mode.idle, h.out, vm.mode.release, playIdle)
				vm.recoilT = 0
			else
				play(h.out, false, playIdle)
			end
			if h.out == "shot" then
				fireAttack()
			end
		end
	end
	table.insert(vm.connections, tool.Activated:Connect(function()
		-- (third person: the sword still swings - nothing hit in third person before, 2026-11-30)
		-- (and the fists - their own third-person punches: Tool3P, 2026-12-03)
		if current ~= vm or player:GetAttribute("Sleeping") or (not visible and vm.tool ~= FISTS and not ((vm.mode.blade or vm.mode.spear) and THIRD_PERSON_SWORDS[vm.tool:GetAttribute("ViewModel")])) then
			return
		end
		if vm.mode.grapple or vm.mode.rod or vm.mode.torch or vm.mode.bucket then
			return -- (GrappleClient shoots / reels; FishingClient casts / reels)
		end
		-- (swimming: only the spear - user 2026-12-03, "spear only" in the water: no fists, no other tool)
		if not vm.mode.spear then
			local swimHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if swimHum and swimHum:GetState() == Enum.HumanoidStateType.Swimming then
				return
			end
		end
		if vm.tool == FISTS then
			local seatHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local seat = seatHum and seatHum.SeatPart
			if seat and (seat:IsA("VehicleSeat") or seat.Name == "Helm" or seat.Name == "PaddleSeat") then
				return
			end
		end
		if vm.mode.spear then
			-- (a thrust: its own clip; when the point is furthest out, whatever it reaches along the aim is hit)
			if not vm.busy and spearState.charge >= 1 then
				vm.busy = true
				spearState.charge = 0
				player:SetAttribute("SpearCharge", 0)
				-- (slower under water - and it follows the water through the thrust: SPEAR step below)
				local speed = spearState.speed()
				local clipName = vm.mode.swings[1]
				play(clipName, false, function()
					vm.thrusting = false
					playIdle()
				end)
				vm.clipSpeed = speed
				vm.thrusting = true
				Tool3P.swing(player.Character, vm.tool:GetAttribute("ViewModel"), speed)
				fireAttack()
				spearWhoosh(speed)
				-- (the point is out when the clip gets there - however fast it's been going)
				task.spawn(function()
					while current == vm and vm.thrusting and vm.clipName == clipName and vm.t < vm.mode.spear.strike do
						task.wait()
					end
					local ev = ReplicatedStorage:FindFirstChild("BowEvent")
					local camera = workspace.CurrentCamera
					if current ~= vm or not ev or not camera then
						return
					end
					local look = camera.CFrame.LookVector
					-- (third person: the way the character faces - tipped up / down with the camera, so a fish below can
					-- still be speared - from its head, 2026-12-02)
					local from
					local tpRoot = not visible and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					local tpHead = not visible and player.Character and player.Character:FindFirstChild("Head")
					if tpRoot and tpHead then
						local flat = Vector3.new(tpRoot.CFrame.LookVector.X, 0, tpRoot.CFrame.LookVector.Z).Unit
						local y = math.clamp(look.Y, -0.95, 0.95)
						look = (flat * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
						from = tpHead.Position
					end
					local tg = spearTarget(look, vm.mode.spear.reach, from)
					if tg and tg.model then
						if tg.model.Name == "SKM_Fish" then
							local mesh = tg.model:FindFirstChildWhichIsA("MeshPart")
							if vm.fishCopy then
								vm.fishCopy:Destroy() -- (an old thrust's, never caught)
							end
							vm.fishCopy = mesh and mesh:Clone() or nil
							vm.fishCopyAt = os.clock()
						end
						local at = CFrame.lookAt(tg.pos, tg.pos + look)
						local boneRel = tg.bone.TransformedWorldCFrame:ToObjectSpace(at)
						ev:FireServer("stab", look, tg.model, tg.body, tg.body.CFrame, tg.bone.Name,
							boneRel, tg.body.CFrame:ToObjectSpace(at))
						animalShown("stab", tg, boneRel, vm)
					elseif tg and tg.npcModel then
						npcStrike(ev, "stab", look, tg, nil, vm)
					elseif not tg or tg.npc then
						ev:FireServer("stab", look) -- (the server looks for a person / zombie along the aim)
					end
				end)
			end
			return
		end
		if vm.mode.tap then
			return -- (BuildingClient plays the tap when the click does something - tapNow)
		end
		if vm.mode.blade then
			local now = os.clock()
			if now < SWORD.readyAt then
				return
			end
			vm.busy = true
			-- (the combo: in rhythm - the next of the three; a pause - from the first again)
			SWORD.step = (now - SWORD.lastAt <= SWORD.CHAIN) and (SWORD.step % #vm.mode.swings + 1) or 1
			SWORD.lastAt = now
			local blade = vm.mode.blade
			local finisher = SWORD.step == blade.finisher
			SWORD.span = finisher and SWORD.FINISH_REST or blade.cooldown or SWORD.COOLDOWN -- (the crosshair's bar fills over it)
			SWORD.readyAt, SWORD.startAt = now + SWORD.span, now
			player:SetAttribute("SwordCharge", 0)
			local clipName = vm.mode.swings[SWORD.step]
			play(clipName, false, playIdle)
			vm.clipSpeed = blade.speed and blade.speed[clipName] or 1
			Tool3P.swing(player.Character, vm.tool:GetAttribute("ViewModel"), vm.clipSpeed, SWORD.step)
			fireAttack()
			local strike = blade.strike[clipName] or 0.4
			local clipSpeed = vm.clipSpeed or 1
			-- (its whoosh, loudest as the blade passes - the finisher's heavier)
			local whooshes = blade.whoosh or SWORD.WHOOSH
			local w = whooshes[math.random(#whooshes)]
			local snd = Instance.new("Sound")
			snd.SoundId = "rbxassetid://" .. w[1]
			snd.Volume = w[3] * (finisher and 1.25 or 1)
			snd.PlaybackSpeed = (finisher and 0.82 or 0.95) + math.random() * 0.1
			snd.Parent = vm.model
			task.delay(math.max(0, strike / clipSpeed - w[2] / snd.PlaybackSpeed), function()
				if snd.Parent then
					snd:Play()
				end
			end)
			task.delay(2, function()
				snd:Destroy()
			end)
			-- (the strike: the nearest thing along the blade's arc)
			task.spawn(function()
				while current == vm and vm.clipName == clipName and vm.t < strike do
					task.wait()
				end
				local camera = workspace.CurrentCamera
				local ev = ReplicatedStorage:FindFirstChild("BowEvent")
				if current ~= vm or vm.clipName ~= clipName or not camera or not ev then
					return
				end
				-- (first person: the arc round the view; third person: round the way the character faces, from its head)
				local basis, from = camera.CFrame, nil
				local tpRoot = not visible and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local tpHead = not visible and player.Character and player.Character:FindFirstChild("Head")
				if tpRoot and tpHead then
					-- (tipped up / down with the camera, as the spear - the arms swing that way too: Tool3P AIM, 2026-12-06)
					local flat = Vector3.new(tpRoot.CFrame.LookVector.X, 0, tpRoot.CFrame.LookVector.Z).Unit
					local y = math.clamp(camera.CFrame.LookVector.Y, -0.95, 0.95)
					basis = CFrame.lookAt(tpHead.Position, tpHead.Position + flat * math.sqrt(1 - y * y) + Vector3.new(0, y, 0))
					from = tpHead.Position
				end
				local best, bestDir
				for _, a in ipairs(SWORD.ARC[blade.arc[clipName]] or SWORD.ARC.side) do
					local dir = (basis * CFrame.Angles(a[2], a[1], 0)).LookVector
					local tg = spearTarget(dir, blade.reach, from)
					if tg and (not best or tg.t < best.t) then
						best, bestDir = tg, dir
					end
				end
				local look = bestDir or basis.LookVector
				if best and best.model then
					local at = CFrame.lookAt(best.pos, best.pos + look)
					local boneRel = best.bone.TransformedWorldCFrame:ToObjectSpace(at)
					ev:FireServer("slash", look, best.model, best.body, best.body.CFrame, best.bone.Name,
						boneRel, best.body.CFrame:ToObjectSpace(at), finisher)
					animalShown("slash", best, boneRel, vm)
				elseif best and best.npcModel then
					npcStrike(ev, "slash", look, best, finisher, vm)
				else
					-- (the server looks for a person / zombie along it)
					ev:FireServer("slash", look, nil, nil, nil, nil, nil, nil, finisher)
					if vm.mode == MODES.PickaxeSwingAnim1 then
						rockStrike(from or camera.CFrame.Position, look, blade.reach)
					end
					barrelStrike(look, 7.5, vm.tool and vm.tool:GetAttribute("ViewModel"))
				end
			end)
			return
		end
		if vm.mode.hold then
			hold(true)
		elseif not vm.busy then
			vm.busy = true
			vm.swingIndex = vm.swingIndex % #vm.mode.swings + 1
			play(vm.mode.swings[vm.swingIndex], false, playIdle)
			-- (third person: the fists' punch for this click, landing with this one - Tool3P)
			if vm.tool == FISTS then
				Tool3P.swing(player.Character, "BareFistAnim1", 1, vm.swingIndex)
				-- (2026-12-06: the punch hits - when the fist is furthest out (Lpunch 0.22 s, Rpunch 0.26 s), along where the
				-- player looks (third person: the way the character faces, tipped with the camera); BowServer "punch" finds
				-- the zombie / NPC along it from the head and does the damage)
				local swingIndex = vm.swingIndex
				task.delay(swingIndex == 1 and 0.22 or 0.26, function()
					local camera = workspace.CurrentCamera
					local ev = ReplicatedStorage:FindFirstChild("BowEvent")
					if current ~= vm or not camera or not ev then
						return
					end
					local look = camera.CFrame.LookVector
					local tpRoot = not visible and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					local tpHead = tpRoot and player.Character:FindFirstChild("Head")
					if tpRoot then
						local flat = Vector3.new(tpRoot.CFrame.LookVector.X, 0, tpRoot.CFrame.LookVector.Z).Unit
						local y = math.clamp(look.Y, -0.95, 0.95)
						look = (flat * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
					end
					-- (2026-12-06: the zombie the fist reaches on this screen - shown at once, the server checks it)
					local tg = spearTarget(look, 5, tpHead and tpHead.Position or nil)
					if tg and tg.npcModel then
						npcStrike(ev, "punch", look, tg, nil, vm)
						return
					end
					if tg and tg.model then
						local at = CFrame.lookAt(tg.pos, tg.pos + look)
						local boneRel = tg.bone.TransformedWorldCFrame:ToObjectSpace(at)
						ev:FireServer("punch", look, tg.model, tg.body, tg.body.CFrame, tg.bone.Name, boneRel, tg.body.CFrame:ToObjectSpace(at))
						animalShown("punch", tg, boneRel, vm)
						return
					end
					ev:FireServer("punch", look)
					barrelStrike(look, 5, "Fists")
				end)
			end
			fireAttack()
		end
	end))
	table.insert(vm.connections, tool.Deactivated:Connect(function()
		if vm.mode.spear or vm.mode.grapple or vm.mode.rod then
			return
		end
		if vm.mode.hold then
			hold(false)
		end
	end))
end

-- (SWORD: the swing's cooldown filling back - the crosshair's bar)
RunService.Heartbeat:Connect(function()
	if SWORD.startAt then
		local k = math.clamp((os.clock() - SWORD.startAt) / (SWORD.span or SWORD.COOLDOWN), 0, 1)
		player:SetAttribute("SwordCharge", k)
		if k >= 1 then
			SWORD.startAt = nil
		end
	end
end)

-- (SPEAR: the water eases in / out; the cooldown fills back at the dry / wet rate; a thrust going on follows the water)
RunService.Heartbeat:Connect(function(dt)
	local holding = current and current.mode and current.mode.spear
	if not holding and spearState.charge >= 1 and spearState.wet == 0 then
		return
	end
	local target = spearState.inWater() and 1 or 0
	spearState.wet += (target - spearState.wet) * math.min(1, dt / WATER_EASE)
	if math.abs(spearState.wet - target) < 0.002 then
		spearState.wet = target
	end
	if spearState.charge < 1 then
		local cooldown = SPEAR_COOLDOWN + (WATER_COOLDOWN - SPEAR_COOLDOWN) * spearState.wet
		spearState.charge = math.min(1, spearState.charge + dt / cooldown)
		player:SetAttribute("SpearCharge", spearState.charge)
	end
	if holding and current.thrusting then
		current.clipSpeed = spearState.speed()
	end
end)

-- (BowServer: your spear caught a fish - on the point for a moment)
task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("BowEvent", 30)
	if ev then
		ev.OnClientEvent:Connect(function(action)
			if action == "caught" and current and current.mode.spear then
				local fish = current.fishCopy
				current.fishCopy = nil
				-- (only this thrust's fish: a copy from a thrust long ago is dropped, not shown)
				if fish and os.clock() - (current.fishCopyAt or 0) > 3 then
					fish:Destroy()
					fish = nil
				end
				showCatch(current, fish)
			end
		end)
	end
end)

-- ---- swimming (2026-12-04, user: "make a view model when im swimming tho when im swimming only dont apply when im
-- holding spear and when spear js make it jiggle a little bit"): in the water the first-person arms do what the
-- character's own (hidden) arms do in the game's swim animations - the crawl (each hand over the top, in ahead, pulled
-- down and back - the left hand in at 0 s, the right at 0.7 s of its 1.43 s) and the treading (hands sculling in front)
-- - read off the character every frame, so they keep time with the strokes, their sounds and splashes. Nothing in hand
-- or any tool but the spear: the bare arms swim (the tool's own view model is put away in the water). The spear stays
-- in hand and bobs a little with the water (SWIM.bob).
local SWIM = {
	-- (the rig's shoulders while swimming - camera space, full size: a little higher than the tools' - the head is low
	-- at the water - so the hands come into view)
	SHOULDER = { ["Left Arm"] = Vector3.new(-1.3, -1.3, -0.2), ["Right Arm"] = Vector3.new(1.3, -1.3, -0.2) },
	JOINT = { ["Left Arm"] = "Left Shoulder", ["Right Arm"] = "Right Shoulder" },
	REACH = 0.85, -- (the character's hand from its shoulder (studs) -> the rig's)
	LIFT = Vector3.new(0, 0.9, -0.8), -- (every hand up and ahead: in view (2026-12-05, user: "they are so down i can barely see them" - was (0, 0.45, -0.25)))
	FADE = 0.25, -- (s into / out of the swimming arms)
	hidden = nil, -- (the tool in the hand, hidden on this screen while the bare arms swim)
	-- (2026-12-05, user video 06_58_10: "when im swimming there like some body parts comes and i can see them in the
	-- middle of the screen") the crawl takes each hand over the head and back past the shoulder - the arm swept right
	-- past the camera (big sleeve blocks, thin slivers cut by the camera) and the reach brought the hand to the middle.
	-- A hand coming in nearer than NEAR_FROM (camera space Z) sinks down out of view (TUCK) - all the way by NEAR_TO -
	-- and comes back up as it reaches ahead again; each hand stays SIDE out on its own side
	NEAR_FROM = -2.1,
	NEAR_TO = -1.4,
	TUCK = Vector3.new(1.4, -1.2, -1.7), -- (X: x the shoulder's; just under the screen's bottom edge - the forearm still shows)
	SIDE = 0.6,
	-- (2026-12-05, user video 09_32_17: an arm block swept up the side of the screen and past the top, cut by the camera)
	-- in the water the character lies flat ("Swim rotation"), so the crawl takes each hand straight up over the shoulder:
	-- coming in ahead again from there the hand was high and near - the whole arm stood up beside the camera (35% of the
	-- screen, its top off the screen's top). Over the top (the character's hand OVER_FROM above its shoulder, all the way
	-- by OVER_FROM + OVER_SPAN) a hand comes in no higher than RISE per stud ahead of the shoulder: the arm reaches in low
	-- at the side (lower half of the screen). The treading (hands never that high) is as it was
	RISE = 0.3,
	OVER_FROM = 0.2,
	OVER_SPAN = 0.4,
	-- (2026-12-05, user: "i dont like it remember the first time ... the hand movements back then were kinda good make
	-- something like that like a real swimming sway for hands and when i swim faster it gets faster") swimming along (the
	-- crawl clips) the hands no longer copy the character's - lying flat, its hands go up over the shoulder and behind the
	-- camera (UPDATE 69 / 76 tucked and capped that: the hands popped up and dropped). Each hand goes round its own
	-- first-person crawl stroke instead, a smooth loop (camera space, the right hand's - the left's mirrored): in ahead
	-- (STROKE[1]), glides, pulls down under the screen and back, swings out round the side and reaches in ahead again -
	-- always on its own side, in the lower half, never nearer the camera than ~1 stud. Timed by the character's crawl
	-- clip (in time with its strokes and splashes - each hand in at ENTRY of the clip, where the character's hand is
	-- furthest ahead), which LocalScript plays faster the faster you swim. Treading is copied from the character as before
	-- (2026-12-05, user video 09_53_45: "the arm stretch too much forward ... tehres no blend smooth animation so when i
	-- stop theidlecomes in and it looks like cutting") the stroke is closer in - the hand at most 2.4 studs from the
	-- shoulder (was 3.1: the arm a long stick into the screen) - and stopping / starting blends over CRAWL_EASE 0.3 s, the
	-- stroke going on round meanwhile (the crawl clip's place is kept and moved on at its last speed once the clip has
	-- stopped - without it the stroke was dropped the moment the clip ended: both arms jumped in one frame)
	STROKE = {
		Vector3.new(1.0, -0.6, -2.5), -- (in ahead)
		Vector3.new(0.95, -0.85, -2.45), -- (the glide / catch)
		Vector3.new(1.1, -1.3, -2.1), -- (the pull)
		Vector3.new(1.35, -1.85, -1.6), -- (the push - under the screen)
		Vector3.new(2.0, -2.0, -1.3), -- (out)
		Vector3.new(2.5, -1.45, -1.45), -- (round the side)
		Vector3.new(2.2, -0.9, -2.0), -- (swinging in)
		Vector3.new(1.5, -0.6, -2.4), -- (reaching)
	},
	ENTRY = { ["Right Arm"] = 0.657, ["Left Arm"] = 0.16 },
	CRAWL = { ["88755426558295"] = true, ["105647010089731"] = true },
	CRAWL_EASE = 0.3,
}
-- (the crawl stroke's hand at phase p (0-1, 0 = in ahead) - a smooth closed curve through STROKE, mirrored for the left)
function SWIM.stroke(p, sh)
	local P, n = SWIM.STROKE, #SWIM.STROKE
	local f = (p % 1) * n
	local i = math.floor(f)
	local u = f - i
	local p0, p1, p2, p3 = P[(i - 1) % n + 1], P[i % n + 1], P[(i + 1) % n + 1], P[(i + 2) % n + 1]
	local h = 0.5 * (2 * p1 + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (3 * p1 - p0 - 3 * p2 + p3) * u * u * u)
	return sh.X < 0 and Vector3.new(-h.X, h.Y, h.Z) or h
end
-- (how much the character's crawl clips play (0-1), the playing one's place in its loop (0-1) and its loops a second)
function SWIM.crawling(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return 0, nil
	end
	local weight, best, phase, rate = 0, 0, nil, nil
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		local id = track.Animation and track.Animation.AnimationId:match("%d+")
		if id and SWIM.CRAWL[id] then
			weight += track.WeightCurrent
			if track.WeightCurrent > best and track.Length > 0 then
				best, phase, rate = track.WeightCurrent, track.TimePosition / track.Length, track.Speed / track.Length
			end
		end
	end
	return math.clamp(weight, 0, 1), phase, rate
end
-- (where the rig's hand goes for the character's hand at `hand` - SWIM.NEAR_FROM)
function SWIM.keep(hand, sh, over)
	local s = sh.X < 0 and -1 or 1
	if hand.X * s < SWIM.SIDE then
		hand = Vector3.new(s * SWIM.SIDE, hand.Y, hand.Z)
	end
	local k = math.clamp((hand.Z - SWIM.NEAR_FROM) / (SWIM.NEAR_TO - SWIM.NEAR_FROM), 0, 1)
	k = k * k * (3 - 2 * k)
	hand = hand:Lerp(Vector3.new(sh.X * SWIM.TUCK.X, SWIM.TUCK.Y, SWIM.TUCK.Z), k)
	local z = math.min(hand.Z, SWIM.NEAR_TO)
	local y, cap = hand.Y, sh.Y + (sh.Z - z) * SWIM.RISE
	local o = math.clamp(((over or 0) - SWIM.OVER_FROM) / SWIM.OVER_SPAN, 0, 1)
	if y > cap then
		y = y + (cap - y) * o * o * (3 - 2 * o)
	end
	return Vector3.new(hand.X, y, z)
end
-- (armAt with no sudden roll: pointing ahead its side stays level - armAt's flips over there, an edge flashed across)
function SWIM.armAt(hand, shoulder)
	local up = (hand - shoulder).Unit
	local right = up:Cross(Vector3.zAxis * math.abs(up.Y) - Vector3.yAxis * math.abs(up.Z))
	if right.Magnitude < 0.05 then
		return armAt(hand, shoulder)
	end
	right = right.Unit
	local rot = CFrame.fromMatrix(Vector3.zero, right, up, right:Cross(up)) * CFrame.Angles(0, 0, math.pi)
	return rot + (hand - rot * Vector3.new(0, -2.2, 0))
end
function SWIM.isSwimming(humanoid)
	if humanoid ~= nil and humanoid.Health > 0 and humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		SWIM.wetAt = os.clock()
		return true
	end
	return humanoid ~= nil and humanoid.Health > 0 and os.clock() - (SWIM.wetAt or -1) < 0.35
end
-- the rig's arms posed like the character's own, w of the way from how the clip has them (0) to swimming (1)
function SWIM.pose(vm, character, w, dt)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local torso = character and character:FindFirstChild("Torso")
	local hm = vm.joints["HumanoidRootPart>MainHolder"]
	if not (root and torso and hm) then
		return
	end
	local holder = vm.offset * hm.C0 * hm.Transform * hm.C1:Inverse()
	-- (how much the crawl plays, eased over CRAWL_EASE s - the clip's own crossfade is a quick 0.1 s - and where it is)
	local crawl, phase, rate = SWIM.crawling(character)
	dt = math.min(dt or 0, 0.1)
	vm.swimCrawl = vm.swimCrawl or crawl
	vm.swimCrawl += (crawl - vm.swimCrawl) * (1 - math.exp(-dt / SWIM.CRAWL_EASE))
	if phase then
		vm.swimPhase, vm.swimRate = phase, rate
	elseif vm.swimPhase and vm.swimCrawl > 0.001 then
		vm.swimPhase = (vm.swimPhase + dt * (vm.swimRate or 0)) % 1 -- (the clip has stopped: the stroke goes on round as it fades)
	else
		vm.swimPhase = nil
	end
	phase = vm.swimPhase
	for name, sh in pairs(SWIM.SHOULDER) do
		local arm = character:FindFirstChild(name)
		local joint = torso:FindFirstChild(SWIM.JOINT[name])
		local m = vm.joints["MainHolder>" .. name]
		if arm and joint and joint:IsA("Motor6D") and m and m:IsA("Motor6D") then
			local shoulder = torso.CFrame * joint.C0.Position
			local hand = arm.CFrame * Vector3.new(0, -arm.Size.Y / 2, 0)
			local d = root.CFrame:VectorToObjectSpace(hand - shoulder) * SWIM.REACH
			local goal = SWIM.keep(sh + d + SWIM.LIFT, sh, d.Y)
			if phase and vm.swimCrawl > 0.001 then
				goal = goal:Lerp(SWIM.stroke(phase - SWIM.ENTRY[name], sh), math.min(vm.swimCrawl, 1))
			end
			local target = (holder * m.C0):Inverse() * SWIM.armAt(goal, sh) * m.C1
			m.Transform = w >= 1 and target or m.Transform:Lerp(target, w)
		end
	end
end
-- (the spear in the water: a small, slow bob and roll - more while swimming along)
function SWIM.bob(vm, dt, inWater, moving)
	vm.bobW = (vm.bobW or 0) + ((inWater and 1 or 0) - (vm.bobW or 0)) * math.min(1, dt * 3)
	if vm.bobW < 0.001 then
		return CFrame.identity
	end
	vm.bobT = (vm.bobT or 0) + dt * (moving and 1.5 or 1)
	local t, k = vm.bobT, vm.bobW * (moving and 1.5 or 1)
	return CFrame.new(math.sin(t * 1.9) * 0.025 * k, (math.sin(t * 2.6) * 0.04 + math.sin(t * 1.1) * 0.02) * k, 0)
		* CFrame.Angles(math.sin(t * 1.7) * 0.03 * k, math.sin(t * 1.3) * 0.02 * k, math.sin(t * 2.1) * 0.045 * k)
end

local function step(dt)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	-- (a tool with arms - or, nothing in hand, the fists; a tool without arms (the fish...) shows none)
	local want = (tool and tool:GetAttribute("ViewModel") and tool) or (character and not tool and FISTS) or nil
	-- (swimming with anything in hand but the spear: the bare arms swim - SWIM)
	local inWater = SWIM.isSwimming(character and character:FindFirstChildOfClass("Humanoid"))
	local spearOut = want ~= nil and want ~= FISTS and MODES[want:GetAttribute("ViewModel")] ~= nil and MODES[want:GetAttribute("ViewModel")].spear ~= nil
	if inWater and character and not spearOut then
		want = FISTS
	end
	-- (a tool put away for the swim: shown again on this screen once it's not)
	if SWIM.hidden and (SWIM.hidden ~= tool or want ~= FISTS) then
		for _, part in ipairs(SWIM.hidden:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = 0
			end
		end
		SWIM.hidden = nil
	end
	if want then
		-- (dressed again when the shirt / colours turn up after it was made)
		local stale = current and current.tool == want and (current.shirt ~= character:FindFirstChildOfClass("Shirt")
			or current.colors ~= character:FindFirstChildOfClass("BodyColors")
			or current.armor ~= (character:GetAttribute("ArmorSet") or "")
			or current.heldId ~= (want == FISTS and heldItemId(character) or nil)) and not current.busy
		if not current or current.tool ~= want or stale then
			equip(want)
		end
	elseif current then
		unequip()
	end
	local vm = current
	if not vm then
		return
	end
	local camera = workspace.CurrentCamera
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	-- (first person: the camera on its focus - sprinting leans the head away from the camera, so the head alone
	-- isn't enough)
	local firstPerson = camera and head and ((camera.CFrame.Position - camera.Focus.Position).Magnitude < 1
		or (camera.CFrame.Position - head.Position).Magnitude < 1)
	local show = firstPerson and humanoid and humanoid.Health > 0 and camera.CameraSubject == humanoid and not player:GetAttribute("Sleeping")
	if vm.model.Parent ~= camera and camera then
		vm.model.Parent = camera
	end

	-- the animation
	-- (the bow is always built - BOW; the pack's idle clip made the arms sweep through the view when blended)
	local clip = not vm.bow and not vm.xbow and not vm.rod and not vm.bucket and vm.clip
	if vm.bow then
		bowStep(vm, dt)
	end
	if vm.xbow then
		CrossbowPose.step(vm, dt, shared.Grapple, visible, camera)
	end
	if vm.rod then
		FishingRodPose.step(vm, dt, shared.Fishing, visible, camera)
	end
	if vm.bucket then
		BucketPose.step(vm, dt, shared.Bucket, visible, shared.BucketKind and shared.BucketKind(vm.tool) or vm.tool:GetAttribute("Bucket"))
	end
	if clip then
		vm.t += dt * (vm.clipSpeed or 1)
		if vm.t >= clip.len then
			if vm.looped then
				vm.t = clip.len > 0 and vm.t % clip.len or 0
			else
				vm.t = clip.len
				local onEnd = vm.onEnd
				vm.onEnd = nil
				if onEnd then
					onEnd()
					clip = vm.clip
				end
			end
		end
		local pose = sampleClip(clip, vm.t)
		local w = 1
		if vm.fadeFrom then
			vm.fadeT += dt
			w = smoother(vm.fadeT / (vm.mode.fade and vm.mode.fade[vm.clipName] or FADE))
		end
		-- (the arrow's nudge - see MODES: full at rest, along the draw by how far the glide is, none once drawn)
		local nudge, nv = vm.mode.nudge, nil
		if nudge then
			if vm.clipName == vm.mode.idle then
				nv = nudge.draw[1]
			elseif clip.glide and vm.mode.hold and vm.clipName == vm.mode.hold.into then
				local k = math.clamp(vm.t / clip.len, 0, 1) * (#nudge.draw - 1)
				local a = math.floor(k)
				nv = nudge.draw[a + 1]:Lerp(nudge.draw[math.min(#nudge.draw, a + 2)], k - a)
			end
		end
		vm.raw = vm.raw or {}
		for key, motor in pairs(vm.motors) do
			local target = pose[key] or CFrame.identity
			if w < 1 then
				target = (vm.fadeFrom[key] or CFrame.identity):Lerp(target, w)
			end
			vm.raw[key] = target
			if nv and key == nudge.key then
				target = target * CFrame.new(nv)
			end
			motor.Transform = target
		end
		if w >= 1 then
			vm.fadeFrom = nil
		end
	end
	-- (a throw: over the idle clip's arms - THROW)
	if vm.throw then
		THROW.step(vm, dt)
	end
	-- (swimming: the bare arms swim like the character's own - SWIM; eased in and out)
	if vm.tool == FISTS then
		vm.swimW = math.clamp((vm.swimW or 0) + (inWater and dt or -dt) / SWIM.FADE, 0, 1)
		if vm.swimW > 0 then
			SWIM.pose(vm, character, vm.swimW * vm.swimW * (3 - 2 * vm.swimW), dt)
		end
	end

	-- (the bow: raised a little while drawn so the arrow points at the crosshair - eased in over the draw, held through
	-- the shot, eased back down to rest)
	local aimCF = CFrame.identity
	local aim = vm.mode.aim
	if aim then
		-- (through the first moment of the release, then down together with the bow)
		local want = (vm.holding or (vm.clipName == "shot" and vm.t < 0.15)) and 1 or 0
		vm.aimW = (vm.aimW or 0) + (want - (vm.aimW or 0)) * math.min(1, dt * (want > 0 and 5 or 4))
		local e = vm.aimW * vm.aimW * (3 - 2 * vm.aimW)
		aimCF = CFrame.new(0, 0, (aim.dolly or 0) * e) * CFrame.Angles(0, 0, math.rad(aim.roll or 0) * e)
			* CFrame.Angles(0, math.rad(aim.yaw) * e, 0) * CFrame.Angles(math.rad(aim.pitch) * e, 0, 0)
	end
	-- (the release's kick: up and back in 0.04 s, dying away)
	local recoil = vm.mode.recoil
	if recoil and vm.recoilT then
		vm.recoilT += dt
		local k = math.exp(-vm.recoilT * 9) * math.min(1, vm.recoilT / 0.04)
		aimCF = aimCF * CFrame.new(0, 0, recoil.back * k) * CFrame.Angles(math.rad(recoil.pitch) * k, 0, 0)
		if vm.recoilT > 1 then
			vm.recoilT = nil
		end
	end
	-- (smooth: sway behind a turn, walk / back-up bob and lean, landing dip - calmer while drawing / aiming)
	local sway = camera and Look.motion(vm.motion, dt, camera, character, vm.throw and 0 or (vm.holding and vm.bow) and 0.3 or 1) or CFrame.identity
	if show then
		-- (coming up into view - after a throw)
		local raiseCF = CFrame.identity
		if vm.raise then
			vm.raise = math.min(1, vm.raise + dt / THROW.RAISE)
			local k = 1 - smoother(vm.raise)
			raiseCF = CFrame.new(0, -1.5 * k, 0.4 * k) * CFrame.Angles(-0.4 * k, 0, 0)
			if vm.raise >= 1 then
				vm.raise = nil
			end
		end
		-- (the spear bobbing in the water - SWIM.bob)
		local bobCF = vm.mode.spear and SWIM.bob(vm, dt, inWater, humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0.1) or CFrame.identity
		-- (2026-12-05, user videos 17_38_38 / 17_41_48: "make the view model holding the steering wheel" -> "do these") at
		-- a raft's helm: one hand grips the tiller and leads its swing, the other rests on the knee - HelmFeel
		if vm.tool == FISTS then
			HelmFeel.pose(vm, dt, character, camera, sway * aimCF * raiseCF * bobCF * vm.offset)
			-- (2026-12-06, user video 16_30_27) on the log raft's paddle: both hands on its shaft, with every stroke
			HelmFeel.paddlePose(vm, dt, character, camera, sway * aimCF * raiseCF * bobCF * vm.offset)
		end
		Look.present(vm.rig, camera.CFrame, sway * aimCF * raiseCF * bobCF * vm.offset)
	end
	setVisible(show == true)
	-- (the tool in the character's hand while the bare arms swim: hidden on this screen - Roblox's first-person fade
	-- leaves tools alone, and it would float where the hidden hand is)
	if inWater and vm.tool == FISTS and tool and visible then
		for _, part in ipairs(tool:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = 1
			end
		end
		SWIM.hidden = tool
	elseif SWIM.hidden then
		for _, part in ipairs(SWIM.hidden:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = 0
			end
		end
		SWIM.hidden = nil
	end
	-- (the spear has left the hand: flying on off it for a moment, then gone - the real one is out in front by then)
	if vm.throw and vm.throw.released then
		local sp = vmSpear(vm)
		local la = vm.throw.launch
		if sp then
			local age = la and os.clock() - la.at or math.huge
			if la and age < la.time and camera and visible then
				sp.CFrame = camera.CFrame * (la.rel + la.dir * (la.speed * age * vm.rig.scale))
				sp.LocalTransparencyModifier = 0
			else
				sp.LocalTransparencyModifier = 1
			end
		end
	end
	if vm.nock then
		local hide = not visible or (player:GetAttribute("Arrows") or 0) <= 0 or vm.clipName == "shot"

		-- (a new arrow fades in once the bow is back at rest - nocked again - rather than popping in)
		vm.arrowA = hide and 0 or math.min(1, (vm.arrowA or 0) + dt * 4)
		vm.nock.LocalTransparencyModifier = 1 - vm.arrowA
		if vm.ropes then
			local att = hide and vm.stringAtt or vm.nockAtt
			for _, r in ipairs(vm.ropes) do
				if r.Attachment0 ~= att then
					r.Attachment0 = att
				end
			end
		end
	end
end

-- (Camera + 3: after Roblox's camera and FirstPersonBody's lean at + 1 - the arms are placed where the eye really is)
RunService:BindToRenderStep("ToolViewModel", Enum.RenderPriority.Camera.Value + 3, step)

player.CharacterRemoving:Connect(function()
	unequip()
end)

script.Destroying:Connect(function()
	RunService:UnbindFromRenderStep("ToolViewModel")
	unequip()
end)