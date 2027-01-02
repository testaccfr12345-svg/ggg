-- THE HIT: what the two rifles M4A1 and AWM share (ReplicatedStorage.GunRifle, only on the client). Built after the AKM he approved: the same springs, the same two bare hands,
-- the hand moves first and the gun answers a moment later, nothing is ever set directly. What is different stands in M4Client and AWMClient.
-- local R = Rifle.new(D)   D = { gun (key of GunConfig, name of the Tool), view (viewmodel), fx, title, pace (seconds between two shots), spread, spreadMove, spreadAir, calm (degrees, degrees a second),
--      hold = the gun in the picture, pivot = point it turns around, kickAt = point it kicks around (gun space), port = where shells come out,
--      left, right = { hand = V3 in gun space, shoulder = V3 in view space }, low = left hand out of the picture, far = function() -> how far he looks for people nobody shoots,
--      life, kick, knock, draw = { pos, rot, cfg }, drawTime, downTime, wall, climb = { Hz, damping } of the head after a shot,
--      parts = { [joint] = function(v) -> CFrame }  v = 0 at rest .. 1 }
-- ACT  one piece of work of the hands: { from, to, pos, rot (gun: view axes, degrees), head, L, R (hands in gun space, nothing = at their place), touchL, touchR (1 = rides on the gun,
--      0 = belongs to the body), help (weight on the left hand), eL, eR (how far the shoulder goes along), rollL, rollR (turn of the forearm, degrees),
--      mag = function(t) -> CFrame of the magazine in the hand or nil, second value = how much it still rides on the gun, parts = { name = path }, events = { { time, function } },
--      free = he can shoot while it runs, busy = the crosshair fades back }. A path is a GunMotion.path or a function(t)
--      R.play(act, at, done) · R.cut(fast) = drop it, everything runs back by itself · R.act, R.t
-- R.set(name, v) = a part stays there · R.seen(name) = where it stands in the picture · R.loose(fling, spin) = the magazine leaves the gun as a thing of its own · R.full(on) = rounds to be seen in the magazine
-- R.spread() · R.fire(eye, spread) = one bullet · R.busy() · R.drawing() · R.show() · R.dry() · Rifle.wob(a) · R.MC0 · R.knock, R.kick, R.head (GunMotion) · R.fx (GunFx) · R.S = the state (ammo, equipped, firing, tapAt ..)
-- R.go(o)  o = { think(now, dt, may) every frame, may = he can shoot now · up(new) in the hand, new = the first time · down() · off() = he died · reload() · aim(on or nil)
--      lean() -> CFrame that carries the gun in front of the eye · hidden() = the gun is not to be seen · count() = the number of rounds changed · loaded() = other rounds from outside }
local Rifle = {}

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = RS:WaitForChild("GunRemote")
local Motion = require(RS:WaitForChild("GunMotion"))
local Fx = require(RS:WaitForChild("GunFx"))
local Cross = require(RS:WaitForChild("Crosshair"))
local Sounds = require(RS:WaitForChild("GunSounds"))
local Kit = require(RS:WaitForChild("GunKit"))
local Control = require(RS:WaitForChild("Control"))
local Guns = require(RS:WaitForChild("GunConfig"))
local clock = Kit.now -- stands still in the pause

local V3, ZERO, IDENT, RAD = Vector3.new, Vector3.zero, CFrame.identity, math.rad(1)
local FIST_LEAD = 0.07 -- the fists go down first
local ARM_L, ARM_R = 0.50, 0.702 -- the arms of the AKM he approved
local AXIS_L, AXIS_R = V3(0.898, -0.439, 0.035), V3(0.986, 0.167, 0.006) -- how his forearms are turned there (view space)

local function val(p, t, none)
	if p == nil then
		return none
	end
	return type(p) == "function" and p(t) or p:at(t)
end
local function bobAmp(v)
	if v <= 12 then
		return v / 12
	end
	return math.max(0.7, 1 - (v - 12) / 8 * 0.3)
end
local function stepRate(v)
	local st = v <= 6 and 1.4 * v / 6 or (v <= 12 and 1.4 + (v - 6) / 12 or 1.9 + (v - 12) * 0.1)
	return st * math.pi
end
function Rifle.wob(a) -- small random turn in degrees, so no two are the same
	return (math.random() - 0.5) * 2 * a
end
local wob = Rifle.wob

function Rifle.new(D)
	local G = Guns[D.gun]
	local S = {
		ammo = G.MagSize, reserve = G.Reserve, equipped = false, firing = false, bloom = 0, bob = 0, bobA = 0, shake = IDENT, near = 0, sunk = 0,
		cam = Motion.vec(), vk = Motion.vec(), vkApplied = nil, lastShot = -10, drawAt = -10, holsterAt = nil, clickAt = -10,
	}
	local R = { S = S, G = G, act = nil, t = 0, at = {} }
	local o = {} -- what the client does itself

	-- ===== the thing in the hands =====
	local vm = RS:WaitForChild(D.view):Clone()
	vm.Name = "ViewModel"
	local root, handle = vm:WaitForChild("HumanoidRootPart"), vm:WaitForChild("Gun")
	local muzzle = handle:WaitForChild("Muzzle")
	root.Anchored = true
	local motors = {}
	for _, m in ipairs(handle:GetChildren()) do
		if m:IsA("Motor6D") then
			motors[m.Name] = m
		end
	end
	local fx = Fx.new(D.fx, muzzle)
	R.fx = fx
	local lArm, rArm = motors.LeftArm.Part1, motors.RightArm.Part1
	lArm.Size *= ARM_L
	rArm.Size *= ARM_R
	for _, a in ipairs({ lArm, rArm }) do
		a.Color, a.Material = Color3.fromRGB(234, 184, 146), Enum.Material.SmoothPlastic
		local m = a:FindFirstChildOfClass("SpecialMesh") or Instance.new("SpecialMesh")
		m.MeshType, m.MeshId, m.Scale, m.Parent = Enum.MeshType.FileMesh, "rbxasset://fonts/leftarm.mesh", a.Size * V3(1, 0.5, 1), a
	end

	-- ===== places. gun space = inside the invisible part Gun (0 = middle of the grip), view space = in front of the eye =====
	local HOLD, PIVOT = D.hold, D.pivot
	local L_HAND, R_HAND, L_LOW = D.left.hand, D.right.hand, D.low
	local L_SHOULDER, R_SHOULDER = D.left.shoulder, D.right.shoulder
	local L_HALF, R_HALF = lArm.Size.Y / 2 - 0.07, rArm.Size.Y / 2 -- the left block goes a little past the thing it holds
	local function armAt(hand, shoulder, axis, half) -- the forearm points from his shoulder to the hand
		local p = HOLD * hand
		local dir = (p - shoulder).Unit
		return CFrame.fromMatrix(p - dir * half, (axis - dir * axis:Dot(dir)).Unit, dir)
	end
	local L_REST, R_REST = armAt(L_HAND, L_SHOULDER, AXIS_L, L_HALF), armAt(R_HAND, R_SHOULDER, AXIS_R, R_HALF)
	local LC0_INV, RC0_INV = motors.LeftArm.C0:Inverse(), motors.RightArm.C0:Inverse()
	local magMotor = motors.Magazine
	local MC0, MC0_INV = magMotor.C0, magMotor.C0:Inverse()
	local magPart = magMotor.Part1
	local rounds = vm:FindFirstChild("Rounds")
	R.MC0 = MC0 -- where the magazine sits in the gun
	function R.full(on)
		if rounds then
			rounds.LocalTransparencyModifier = on and 0 or 1
		end
	end
	function R.set(name, v)
		R.at[name] = v
	end
	local shown, melts = {}, {}
	local function place(name, v, dt)
		local before = shown[name]
		if melts[name] and before ~= nil and v ~= before then -- the work was dropped: the part runs to its place instead of standing there at once
			local k = 1 - math.exp(-dt * 24)
			local new = before + (v - before) * k
			melts[name] = (typeof(v) == "Vector3" and (v - new).Magnitude or math.abs(v - new)) > 0.01 or nil
			v = melts[name] and new or v
		else
			melts[name] = nil
		end
		if before ~= v then
			shown[name] = v
			motors[name].Transform = D.parts[name](v)
		end
	end
	function R.seen(name) -- where the part stands in the picture
		return shown[name]
	end
	function R.loose(fling, spin, pull) -- the magazine goes on falling as a part of its own, from the place and with the turn it has right now
		local m = magPart:Clone()
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("Attachment") then
				d:Destroy()
			end
		end
		m.Anchored, m.CanCollide, m.CanQuery, m.CanTouch, m.Massless = false, true, false, true, false
		m.LocalTransparencyModifier, m.CFrame = 0, magPart.CFrame
		if rounds and rounds.LocalTransparencyModifier < 0.5 then
			local r, w = rounds:Clone(), Instance.new("WeldConstraint")
			for _, d in ipairs(r:GetChildren()) do
				if d:IsA("JointInstance") then
					d:Destroy()
				end
			end
			r.CFrame, r.CanCollide, r.CanQuery, r.CanTouch, r.Anchored, r.Massless = rounds.CFrame, false, false, false, false, true
			w.Part0, w.Part1 = m, r
			w.Parent, r.Parent = r, m
		end
		pcall(function()
			m.CollisionGroup = "GunDebris"
		end)
		m.Parent = Kit.loose()
		Sounds.lands(m, "mag_floor_rifle_b")
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		Motion.fall(m, (body and body.AssemblyLinearVelocity or ZERO) + camera.CFrame:VectorToWorldSpace(fling), camera.CFrame:VectorToWorldSpace(spin), pull or 45)
		task.delay(5, function()
			if m.Parent then
				for _, x in ipairs({ m, m:FindFirstChild("Rounds") }) do
					TweenService:Create(x, TweenInfo.new(0.8, Enum.EasingStyle.Sine), { Transparency = 1 }):Play()
				end
				task.delay(0.85, function()
					m:Destroy()
				end)
			end
		end)
	end

	-- ===== springs =====
	local life = Motion.life(D.life)
	local kick, knock, head = Motion.kick(D.kick), Motion.kick(D.knock or { posHz = 6.0, posZ = 0.42, rotHz = 5.4, rotZ = 0.42 }), Motion.head()
	local wall = Motion.wall(D.wall)
	local draw = Motion.draw(D.draw.pos, D.draw.rot, D.draw.cfg)
	local gunP, gunR, elbowL, elbowR = Motion.vec(), Motion.vec(), Motion.vec(), Motion.vec()
	local rollL, rollR = Motion.num(), Motion.num()
	local handL, handR, magB = Motion.blend(3.6), Motion.blend(3.6), Motion.blend(4.5)
	local grip = Motion.glide(0) -- left hand: 0 = below the picture, 1 = on the gun
	local climb = D.climb or { 2.36, 0.6 }
	R.kick, R.knock, R.head = kick, knock, head

	-- ===== work of the hands =====
	local nextEvent, started, onDone = 1, 0, nil
	local function melt() -- hands, magazine and parts run from where they are to where they belong
		handL:cut()
		handR:cut()
		magB:cut()
		for name in pairs(R.act and R.act.parts or {}) do
			melts[name] = true
		end
	end
	function R.play(act, at, done)
		melt()
		R.act, R.t, nextEvent, started, onDone = act, act.from or 0, 1, at or clock(), done
	end
	function R.cut(fast)
		if R.act then
			melt()
			R.act, onDone = nil, nil
			S.rush = fast and clock() + 0.25 or 0
		end
	end
	function R.busy()
		return R.act ~= nil and not R.act.free
	end
	function R.drawing()
		return S.holsterAt ~= nil or clock() - S.drawAt < D.drawTime * 0.8
	end
	function R.show()
		Kit.show(S, D.title or G.Name, G.MagSize)
	end
	function R.dry()
		if clock() - S.clickAt > 0.25 then
			S.clickAt = clock()
			Sounds.play("dry_rifle")
			knock:hit(V3(0, -0.003, 0.003), Motion.deg(-0.5, wob(0.2), 0.5))
		end
	end

	-- ===== the bullet =====
	function R.spread() -- degrees, from one side of the spread to the other
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local moving, air = hum and hum.MoveDirection.Magnitude > 0.1, hum and hum.FloorMaterial == Enum.Material.Air
		return D.spread + S.bloom + (moving and D.spreadMove or 0) + (air and D.spreadAir or 0)
	end
	function R.fire(eye, spread) -- eye = where it goes without spread
		local now, due = clock(), S.lastShot + D.pace
		S.lastShot = now - due < 0.035 and due or now -- count from the beat, not from the picture
		S.ammo -= 1
		R.show()
		remote:FireServer("shot", eye.LookVector)
		local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * spread / 2 * RAD
		local cf = Kit.bend(eye) * CFrame.Angles(math.sin(a) * r, math.cos(a) * r, 0)
		Kit.shot(G, cf.Position, cf.LookVector)
		if vm.Parent then -- not while he looks through the scope
			fx:shot()
		end
	end

	local function level() -- take the rest of the shake off the view, the aim stays where the player left it
		camera.CFrame *= S.shake:Inverse()
		S.shake = IDENT
		S.cam.p, S.cam.v, S.vk.p, S.vk.v, S.vkApplied = ZERO, ZERO, ZERO, ZERO, nil
		head:reset()
	end
	local function gone() -- it is out of the picture
		S.holsterAt, R.act, onDone = nil, nil, nil
		local ch = player.Character
		if not (ch and ch:FindFirstChildOfClass("Tool")) then
			player:SetAttribute("Holding", nil)
		end
	end
	local function rest() -- everything back in place while nobody can see it
		level()
		R.act, onDone = nil, nil
		for _, v in ipairs({ gunP, gunR, elbowL, elbowR }) do
			v.p, v.v = ZERO, ZERO
		end
		rollL.p, rollL.v, rollR.p, rollR.v = 0, 0, 0, 0
		for _, x in ipairs({ kick, knock, wall, life, handL, handR, magB }) do
			x:reset()
		end
		draw:hide()
		grip:set(0)
		table.clear(melts)
	end

	Kit.step(D.gun .. "View", function(dt)
		if not S.equipped and not S.holsterAt then
			return
		end
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			if S.here then
				S.here = false
				level()
				vm.Parent = nil
				if o.off then
					o.off()
				end
			end
			return
		end
		local now = clock()
		local holstered = S.holsterAt ~= nil and now - S.holsterAt >= D.downTime
		if holstered or (not S.holsterAt and now < S.drawAt) then
			if holstered then
				level()
				gone()
			end
			vm.Parent = nil
			return
		end
		S.here = true
		if S.rising then
			S.rising = false
			Sounds.play("draw_rifle")
		end
		local mine = Control.free("camera")
		if not mine then
			S.shake = IDENT -- a ride or a film sets the picture anew every frame, nothing of me is left in it
		end
		local view = Motion.eye(camera) * S.shake:Inverse()
		camera.CFrame *= S.shake:Inverse()
		local calm = camera.CFrame
		local sunk = Kit.spare(D.far and D.far()) and 1 or 0 -- somebody nobody shoots at: only the cross goes, the gun stays up (user, 2026-12-29)
		S.sunk = sunk
		S.bloom = math.max(0, S.bloom - D.calm * dt)
		o.think(now, dt, S.equipped and not S.holsterAt and Kit.may() and sunk < 0.3 and not R.drawing())
		Motion.spring(S.cam, ZERO, S.holsterAt and 4.5 or climb[1], S.holsterAt and 1 or climb[2], dt)
		Motion.spring(S.vk, ZERO, 1.95, 1, dt)

		-- walking: the small up and down he approved
		local body = ch:FindFirstChild("HumanoidRootPart")
		local rv = body and body.AssemblyLinearVelocity or ZERO
		local planar = V3(rv.X, 0, rv.Z).Magnitude
		local moving = (hum.MoveDirection.Magnitude > 0.1 or planar > 1) and hum.FloorMaterial ~= Enum.Material.Air
		S.bobA += ((moving and not R.busy() and bobAmp(planar) or 0) - S.bobA) * (1 - math.exp(-dt * 8))
		S.bob += dt * stepRate(planar)
		local bob = V3(math.sin(S.bob) * 0.0009 * S.bobA, (math.cos(2 * S.bob) - 1) * 0.0022 * S.bobA, 0)

		-- what the hands are doing
		local a, t = R.act, 0
		if a then
			if S.holsterAt then -- put away in the middle: the hands run out of speed where they are
				t = R.t + dt * math.max(0, 1 - (now - S.holsterAt) / 0.16)
			else
				t = math.max(a.from or 0, (a.from or 0) + now - started)
				local e = a.events and a.events[nextEvent]
				while e and t >= e[1] and R.act == a do
					nextEvent += 1
					e[2]()
					e = a.events[nextEvent]
				end
			end
			if R.act == a then
				R.t = t
				if t >= a.to and not S.holsterAt then -- done: the parts stay where the work left them
					for name, p in pairs(a.parts or {}) do
						R.at[name] = val(p, a.to, 0)
					end
					local done = onDone
					R.act, onDone = nil, nil
					if done then
						done()
					end
					a = R.act
					t = a and (a.from or 0) or 0
				end
			else
				a = R.act
				t = a and (a.from or 0) or 0
			end
		end
		local gp, gr, lean, help, touchL, touchR = ZERO, ZERO, ZERO, 1, 1, 1
		local hl, hr, mag, ride = L_HAND, R_HAND, nil, nil
		local eL, eR, rl, rr = ZERO, ZERO, 0, 0
		if a then
			gp, gr, lean, help = val(a.pos, t, ZERO), val(a.rot, t, ZERO), val(a.head, t, ZERO), val(a.help, t, 1)
			touchL, touchR = val(a.touchL, t, 1), val(a.touchR, t, 1)
			hl, hr = val(a.L, t, L_HAND), val(a.R, t, R_HAND)
			eL, eR, rl, rr = val(a.eL, t, ZERO), val(a.eR, t, ZERO), val(a.rollL, t, 0), val(a.rollR, t, 0)
			if a.mag then
				mag, ride = a.mag(t)
			end
			if a.busy then
				gr += S.vary * (Motion.smooth(t / 0.4) * (1 - Motion.smooth((t - a.to + 0.80) / 0.35)))
			end
		end
		local rush = now < (S.rush or 0) and 1.8 or 1
		Motion.spring(gunP, gp, 4.8 * rush, 0.8, dt)
		Motion.spring(gunR, gr, 4.4 * rush, 0.74, dt)
		Motion.spring(elbowL, eL, 7, 1, dt)
		Motion.spring(elbowR, eR, 7, 1, dt)
		Motion.spring(rollL, rl, 6, 1, dt)
		Motion.spring(rollR, rr, 6, 1, dt)

		-- the gun: hold > hands > draw > wall > body > recoil and knocks
		view *= calm:ToObjectSpace(camera.CFrame) -- the climb of a shot in this very frame
		local lp, lr = life:step(dt, view, body, hum, help)
		local dp, dr = draw:step(now, dt)
		local raise = o.lean and o.lean(dt) or IDENT
		local away, near = wall:step(dt, view, ch, now - S.lastShot < 0.45, R.busy())
		S.near = near
		local base = Motion.around(PIVOT, dp, dr) * away * raise * CFrame.new(gunP.p) * HOLD * Motion.euler(gunR.p * RAD)
		local kp, kr = kick:step(dt)
		local np, nr = knock:step(dt)
		local gun = Motion.around(PIVOT, lp + bob, lr) * base * Motion.around(D.kickAt, kp + np, kr + nr)
		root.CFrame = view * gun
		fx:place(view * gun * D.port, rv)
		for name in pairs(D.parts) do
			local p = a and a.parts and a.parts[name]
			place(name, p and val(p, t, 0) or R.at[name] or 0, dt)
		end

		-- the hands: on the gun they ride with it, away from the gun they belong to the body
		local heldL, heldR = base:Lerp(gun, math.clamp(touchL, 0, 1)), base:Lerp(gun, math.clamp(touchR, 0, 1))
		local left, right = heldL * hl, heldR * hr
		local up = grip:step(dt)
		if up < 1 then
			left = L_LOW:Lerp(left, up) + V3(-0.07, 0.05, 0.02) * math.sin(math.pi * math.clamp(up, 0, 1))
		end
		if up >= 1 and not S.grabbed and not S.holsterAt then
			S.grabbed = true
			if not (a and a.L) then -- the weight drops into the left palm
				knock:hit(V3(0.002, -0.011, 0.003), Motion.deg(-0.9, 0, 0.9))
				head:hit(0.12, 0, 0.08)
			end
		end
		left, right = handL:step(CFrame.new(left), dt).Position, handR:step(CFrame.new(right), dt).Position
		local inv = gun:Inverse()
		motors.LeftArm.Transform = LC0_INV * inv * Motion.arm(L_REST, L_HALF, L_SHOULDER, lp * 0.35 + elbowL.p, left, rollL.p * RAD)
		motors.RightArm.Transform = RC0_INV * inv * Motion.arm(R_REST, R_HALF, R_SHOULDER, lp * 0.35 + elbowR.p, right, rollR.p * RAD)
		local inGun = gun * MC0
		if mag then
			inGun = (ride and base:Lerp(gun, ride) or heldL) * mag
		end
		magMotor.Transform = magB:step(MC0_INV * inv * inGun, dt)

		local vkNow, vkLast = S.vk.p, S.vkApplied or ZERO
		S.vkApplied = vkNow
		local shake = S.cam.p * Motion.shake + head:step(lean, dt, S.holsterAt)
		S.shake = CFrame.Angles(shake.X, shake.Y, 0) -- taken off again next frame; the roll goes away by itself (the camera script rebuilds it level)
		if mine then
			camera.CFrame *= CFrame.Angles((vkNow.X - vkLast.X) * RAD, (vkNow.Y - vkLast.Y) * RAD, 0)
		end
		local hide = o.hidden and o.hidden() or false
		Cross.show("lines", R.spread() / 2, hide and 0 or (a and a.busy or R.drawing()) and 0.35 or (1 - 0.6 * near) * (1 - sunk)) -- fades back while it cannot shoot
		camera.CFrame *= S.shake * CFrame.Angles(0, 0, shake.Z)
		local parent = not hide and camera or nil
		if vm.Parent ~= parent then
			vm.Parent = parent
		end
	end)

	-- ===== into the hand and away =====
	local function equip(on)
		if on == S.equipped then
			return
		end
		S.equipped = on
		player:SetAttribute("Scope", on and o.aim ~= nil or nil) -- HitHUD shows AIM
		local now = clock()
		if on then
			local lead = player:GetAttribute("Holding") and 0 or FIST_LEAD
			player:SetAttribute("Holding", true)
			local again = S.holsterAt and now - S.holsterAt < D.downTime
			if again then -- same gun again while it is still going down: turn around from here
				melt()
				S.drawAt, R.act, onDone = now, nil, nil
			else
				rest()
				S.drawAt = math.max(now + lead, player:GetAttribute("GunHolsterUntil") or 0)
			end
			S.holsterAt, S.grabbed, S.firing, S.rising = nil, false, false, true
			draw:up(S.drawAt)
			grip:to(1, 0.30, 0.06) -- counts from the moment the gun starts to rise
			local new = not S.known
			S.known = true
			o.up(new, again)
		else
			S.holsterAt, S.firing = now, false
			player:SetAttribute("GunHolsterUntil", now + D.downTime)
			Sounds.play("holster_rifle")
			draw:down(now, D.downTime, (R.busy() and 1.14 or 1) + S.near * 0.8) -- a gun that is up at a wall has a longer way down
			grip:to(0, 0.22)
			if o.down then
				o.down()
			end
		end
		R.show()
	end

	function R.go(own)
		o = own
		Kit.buttons({
			out = function() return S.equipped end,
			down = function() S.firing, S.tapAt = true, clock() end,
			up = function() S.firing = false end,
			reload = o.reload,
			aim = o.aim,
		})
		Kit.carry(S, {
			names = { [D.gun] = true }, mag = G.MagSize, reserve = G.Reserve,
			show = function()
				if o.count then
					o.count()
				end
				R.show()
			end,
			stop = function() -- the server gave it other rounds
				if R.act and R.act.busy then
					R.cut()
				end
				if o.loaded then
					o.loaded()
				end
			end,
			up = function() equip(true) end,
			down = function() equip(false) end,
			gone = function()
				if S.equipped or S.holsterAt then
					equip(false)
					level()
					gone()
					vm.Parent = nil
				end
				R.show()
			end,
		})
	end
	return R
end

return Rifle
