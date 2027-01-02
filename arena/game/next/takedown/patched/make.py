"""make.py : takes today's scripts out of the repo, puts the lines of the takedowns in, writes the patched copy and a diff here.
A place that is not found (or found twice) stops everything: then somebody changed that script, look at it by hand."""
import difflib, os, sys
R = '/home/user/ggg/arena/'; H = os.path.dirname(os.path.abspath(__file__)) + '/'
P = {}
def patch(path, *pairs): P[path] = pairs

patch('enemies/SoldierAI.server.lua',
('''local RunService = game:GetService("RunService")
''', '''local RunService = game:GetService("RunService")
local Hub = require(game:GetService("ServerScriptService"):WaitForChild("EnemyHub")) -- knows who is held by the neck and who is gone
'''),
('''	local p = C.hit[1] + (C.hit[2] - C.hit[1]) * math.clamp((dist - 15) / 60, 0, 1)
''', '''	local takes = plr:GetAttribute("Takes") -- he has a friend of theirs in his arms: they shoot worse and it hurts less
	local p = (C.hit[1] + (C.hit[2] - C.hit[1]) * math.clamp((dist - 15) / 60, 0, 1)) * (takes and 0.5 or 1)
'''),
('''		pHum:TakeDamage(dmg)
		playerHit:FireClient(plr, origin, dmg)
''', '''		dmg *= takes or 1
		if dmg > 0 then
			pHum:TakeDamage(dmg)
			playerHit:FireClient(plr, origin, dmg)
		end
'''),
('''		if plr then
			hum:TakeDamage(E.C.dmgLimb)
			playerHit:FireClient(plr, origin, E.C.dmgLimb)
		end
''', '''		local dmg = plr and E.C.dmgLimb * (plr:GetAttribute("Takes") or 1) or 0
		if dmg > 0 then
			hum:TakeDamage(dmg)
			playerHit:FireClient(plr, origin, dmg)
		end
'''),
('''		local free = E.state == "combat" and plr''', '''		local free = not E.held and E.state == "combat" and plr'''),
('''				if not (E.alive and E.visible and E.ammo > 0 and not''', '''				if not (E.alive and not E.held and E.visible and E.ammo > 0 and not'''),
('''				if not E.alive or E.visible or E.running''', '''				if not E.alive or E.held or E.visible or E.running'''),
('''			local speed = flat(root.AssemblyLinearVelocity).Magnitude
			local seen = false
''', '''			local speed = plr:GetAttribute("Takes") and 0 or flat(root.AssemblyLinearVelocity).Magnitude -- while he holds somebody he stands still on his phone, but the server keeps the last speed it heard of
			local behind = Hub.now() - (plr:GetAttribute("BehindAt") or -9) < 0.8 -- the button to grab somebody is there: on a phone the thumb has to leave CROUCH for it, nobody hears that
			local seen = false
'''),
('''				if (dist < E.C.near or dot > cone)''', '''				if (dist < E.C.near and not behind or dot > cone)'''),
('''			local ear = speed > 15 and''', '''			local ear = behind and 0 or speed > 15 and'''),
('''(speed < 1 and 0.75 or speed > 15 and 1.4 or 1)
''', '''(speed < 1 and 0.75 or speed > 15 and 1.4 or 1)
				if plr:GetAttribute("Takes") then -- he sees how a friend is grabbed: no doubt any more
					E.notice = 12
				end
'''),
('''		if o ~= E and o.alive and (o.state == "calm"''', '''		if o ~= E and o.alive and not o.held and (o.state == "calm"'''),
('''				if o.alive and o.state ~= "combat" and''', '''				if o.alive and not o.held and o.state ~= "combat" and'''),
('''	E.model:SetAttribute("State", s)
''', '''	E.model:SetAttribute("State", s)
	Hub.state(E.model, s)
'''),
('''		E.fireAfter = now() + (E.model:GetAttribute("Aim") and 0.1 or 0.35) -- the gun has to come up first
''', '''		E.fireAfter = now() + (E.model:GetAttribute("Aim") and 0.1 or 0.35) + (E.target and E.target:GetAttribute("Takes") and 1.2 or 0) -- the gun has to come up first. A friend in the line: he waits
'''),
('''	hum.HealthChanged:Connect(function(hp)
''', '''	hum.HealthChanged:Connect(function(hp)
		if m:GetAttribute("Killed") then -- from behind, without a sound: he tells nobody anything
			return
		end
'''),
('''	hum.Died:Connect(function()
		if not E.alive then
			return
		end
		E.alive = false
		stopMove(E)
		enemies[m] = nil
		table.insert(bodies, { at = hrp.Position - Vector3.new(0, 2, 0), t = now(), found = {} })
''', '''	function E.finish()
		if not E.alive then
			return
		end
		E.alive = false
		stopMove(E)
		enemies[m] = nil
		Hub.gone(m, m:GetAttribute("Killed"))
		table.insert(bodies, { at = m:GetAttribute("Lies") or hrp.Position - Vector3.new(0, 2, 0), t = now(), found = {} })
'''),
('''					spawnAt(sp)
				end
			end)
		end
	end)
	task.spawn(gunLoop, E)
''', '''					spawnAt(sp)
				end
			end)
		end
	end
	hum.Died:Connect(E.finish)
	Hub.add(m, sp, function(on) -- somebody has him by the neck (on), or had to let him go
		if on then
			E.held = true
			stopMove(E)
			align.Enabled = false
			m:SetAttribute("Aim", false)
			hrp.Anchored = true -- the client draws him against this root: it may not move under him
			local words = head:FindFirstChild("Callout")
			if words then
				words:Destroy()
			end
			return
		elseif not (E.alive and E.held) then
			return
		end
		hrp.Anchored = false
		pcall(function() -- anchoring forgot that he belongs to the server: else my phone would move him, because I stand next to him
			hrp:SetNetworkOwner(nil)
		end)
		hum:MoveTo(hrp.Position) -- he stands somewhere else now: not back to where he was grabbed
		local wait = (m:GetAttribute("Stun") or 0) - Hub.now()
		if wait <= 0 then
			E.held = false
			return
		end
		task.delay(wait, function() -- dazed for a moment, then he knows very well who that was
			if not E.alive or Hub.held(m) then
				return
			end
			E.held = false
			for _, plr in ipairs(Players:GetPlayers()) do
				local _, _, root = playerParts(plr)
				if root then
					E.target, E.lastKnown, E.lastSeen, E.aware = plr, root.Position, now(), 1.2
					setState(E, "alert")
				end
			end
		end)
	end)
	task.spawn(gunLoop, E)
'''),
('''local function consider(d)
''', '''Hub.Died:Connect(function(m) -- the engine did not say Died for an anchored man: he is gone all the same
	local E = enemies[m]
	if E then
		E.finish()
	end
end)

local function consider(d)
'''),
('''		if E.alive and E.model.Parent then
			local ok, err''', '''		if E.alive and not E.held and E.model.Parent then
			local ok, err'''),
)

patch('enemies/SoldierAnim.client.lua',
('''local Steps = require(RS:WaitForChild("Steps"))
''', '''local Steps = require(RS:WaitForChild("Steps"))
local Grabbed = require(RS:WaitForChild("Grabbed")) -- who draws a man right now: a takedown, or this script
'''),
('''local function deadFace(r)
''', '''local SHUT = { { -0.20, 0.07, 5, 0.20, 0.04 }, { 0.20, 0.07, -5, 0.20, 0.04 }, { 0, -0.25, 0, 0.17, 0.035 } } -- grabbed from behind: eyes shut, a straight mouth
local function deadFace(r, shut)
'''),
('''	for i, f in ipairs(FACE) do
''', '''	for i, f in ipairs(shut and SHUT or FACE) do
'''),
('''local function stepDead(r, now, dt)
	local t = now - r.fellAt
''', '''-- a takedown laid him down: he lies exactly like that. No fall, nothing under him, the rifle stays on its sling
local function keep(r, mild)
	local parts = {}
	for k, n in pairs(LIMBS) do
		parts[k] = r.m[n].CFrame
	end
	rays.FilterDescendantsInstances = { folder, workspace.CurrentCamera, Players.LocalPlayer.Character }
	endReload(r)
	r.fx:gone()
	r.fall, r.fellAt, r.rest, r.kept, r.chest = { parts = parts }, os.clock(), true, mild and "sleeps" or "lies", parts.torso
	deadFace(r, true)
	rigs[r.m], dead[r.m] = nil, r
end
local function stepDead(r, now, dt)
	local t = now - r.fellAt
	if r.kept == "sleeps" then -- he only sleeps: he breathes
		r.fall.parts.torso = r.chest + V3(0, 0.018 * math.sin(t * 2 * math.pi * 0.23), 0)
		showFall(r)
	elseif r.kept and r.hrp.CFrame ~= r.rootAt then -- the root comes late from the server: the body does not follow it
		r.rootAt = r.hrp.CFrame
		showFall(r)
	end
'''),
('''				if d:IsA("BasePart") and not d:IsDescendantOf(r.ak) then
''', '''				if d:IsA("BasePart") and (r.kept or not d:IsDescendantOf(r.ak)) then
'''),
('''		GunHit.alive(r.m)
		r.fall, r.fx = nil,''', '''		GunHit.alive(r.m)
		if r.j.gun.Part0 ~= r.m["Right Arm"] then -- it hangs in front of his chest: back to his hand, from where it is
			local gun, ra = r.handle.CFrame, r.m["Right Arm"]
			r.j.gun.Part0, r.j.gun.C0 = ra, ra.CFrame:Inverse() * gun * r.j.gun.C1
		end
		r.kept = nil
		Grabbed.give(r.m, "keep") -- or nobody would draw him any more
		r.fall, r.fx = nil,'''),
('''	if r.fall then
		r.fall:hit(''', '''	if r.fall then
		if r.kept then -- the first bullet into a man who was laid down: from now on his weight does the rest
			r.kept = nil
			r.fall = Fall.new(r.fall.parts, ZERO, { limp = true, part = SHORT[part] or "torso", point = point, dir = dir, power = 0 }, world, math.random(1, 1e6))
		end
		r.fall:hit('''),
('''-- ===== every frame =====
''', '''Grabbed.changed:Connect(function(m, who, _, _, more)
	if who == "keep" and rigs[m] then
		keep(rigs[m], more and more.mild)
	end
end)

-- ===== every frame =====
'''),
('''	local m = r.m
	local aiming = m:GetAttribute("Aim") == true
''', '''	local m = r.m
	if r.away then -- he got loose: from where the blocks are now back into his own life
		r.away, r.back = nil, { t = 0 }
		for n, jt in pairs(r.j) do
			r.back[n] = jt.C0
		end
		r.back.held = r.back.rs * r.back.gun -- the rifle in front of his chest: it comes up on the short way, whatever his arm does
	end
	local aiming = m:GetAttribute("Aim") == true
'''),
('''	for n, jt in pairs(r.j) do
		jt.C0 = J[n]
	end
''', '''	local b, k = r.back, 1
	if b then
		b.t += dt / 0.25
		k = b.t * b.t * (3 - 2 * b.t)
		r.back = b.t < 1 and b or nil
	end
	for n, jt in pairs(r.j) do
		jt.C0 = r.back and b[n]:Lerp(J[n], k) or J[n]
	end
	if r.back then
		r.j.gun.C0 = r.j.rs.C0:Inverse() * b.held:Lerp(J.rs * J.gun, k)
	end
'''),
('''		if not m.Parent then
			rigs[m] = nil
''', '''		if not m.Parent then
			rigs[m] = nil
		elseif Grabbed.who(m) then -- somebody else draws him
			if not r.away then
				r.away, r.yaw = true, nil
				endReload(r)
			end
'''),
)

patch('enemies/SoldierFall.lua',
('''		b.hold, b.limp = 0.36 / b.tip, 0.36 / b.tip + 0.2
	end
''', '''		b.hold, b.limp = 0.36 / b.tip, 0.36 / b.tip + 0.2
	end
	if hit.limp then -- he lies there already (a takedown): no reaction, no muscles, only weight from the first frame on
		b.give, b.hold, b.limp, b.push, b.slump, b.goes[3], b.goes[4], b.under, b.down, step = 0, 0, 0.02, 0, 0, 0, 0, false, 0.12, false
		b.mode[3], b.mode[4], power = 1, 1, 0
	end
'''),
('''	local i = LIMB[part]
	if i then
		local k = (i == 5 and 16 or 13) * power ^ 0.5
''', '''	local i = LIMB[part]
	if i and not hit.limp then
		local k = (i == 5 and 16 or 13) * power ^ 0.5
'''),
('''	if not i or isArm then
		local k = min(1.5,''', '''	if not hit.limp and (not i or isArm) then
		local k = min(1.5,'''),
)

patch('player/PlayerController.client.lua',
('''local stance = RS:WaitForChild("PlayerStance")
''', '''local stance = RS:WaitForChild("PlayerStance")
local Control = require(RS:WaitForChild("Control")) -- who has the camera and the legs right now
'''),
('''	local want = alive and forward and''', '''	local may = Control.free("move")
	local want = alive and may and forward and'''),
('''	local jh = cr and 0 or JUMP
''', '''	local jh = (cr or not may) and 0 or JUMP
'''),
('''	local target = (S.sprint and moving) and RUN_FOV or FOV
''', '''	if not Control.free("camera") then -- a takedown shows its own picture
		return
	end
	local target = (S.sprint and moving) and RUN_FOV or FOV
'''),
)

patch('player/HurtFlash.client.lua',
('''local RunService = game:GetService("RunService")
''', '''local Control = require(RS:WaitForChild("Control"))
local RunService = game:GetService("RunService")
'''),
('''local applied = CFrame.identity
''', ''),
('''	if p.Magnitude > 0.002 or applied ~= CFrame.identity then
		local kick = p.Magnitude > 0.002 and CFrame.Angles(math.rad(p.X), math.rad(-p.Y), math.rad(p.Z)) or CFrame.identity
		camera.CFrame *= applied:Inverse() * kick
		applied = kick
	end
''', '''	Control.lean("hurt", p.Magnitude > 0.002 and Vector3.new(p.X, -p.Y, p.Z) or nil) -- taken off again before the camera reads its own picture: the aim never drifts, also when a takedown breaks off
'''),
)

patch('player/AKM_Fists.client.lua',
('''local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("GunMotion"))
''', '''local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("GunMotion"))
local Control = require(game:GetService("ReplicatedStorage"):WaitForChild("Control"))
local Arms = require(game:GetService("ReplicatedStorage"):WaitForChild("Arms")) -- Arms.rest: where my hands are, a takedown starts and ends exactly there
'''),
('''local S = { bob = 0, bobA = 0, crouch = 0, hideAt = nil }
''', '''local S = { bob = 0, bobA = 0, crouch = 0, hideAt = nil, ready = Motion.num(), near = 1, mine = true }
R.lift, L.lift = V3(0.06, 0.12, -0.14), V3(-0.04, 0.14, -0.16) -- somebody can be grabbed: the hands come up a little, without a word
R.roll, L.roll = -18, 18
'''),
('''local function lower(now)
''', '''local function lower(now)
	if not folder.Parent then -- out of the picture already: nothing to put down
		S.hideAt = now - 1
		return
	end
'''),
('''	else
		raise(os.clock())
	end
end)

local function bobAmp(v)
''', '''	elseif Control.free("arms") then
		raise(os.clock())
	end
end)
Control.onChange(function(thing, who) -- a takedown is over. With bare hands they are simply there again, a gun that was put away comes back first
	if thing == "arms" and who == "play" and S.hideAt then
		task.delay(0.12, function()
			if Control.free("arms") and not player:GetAttribute("Holding") then
				raise(os.clock())
			end
		end)
	end
end)

local function bobAmp(v)
'''),
('''	folder.Parent = camera
	local cam = camera.CFrame
''', '''	local mine = Control.free("arms")
	if mine and not S.mine then
		Arms.pose("play", nil, nil) -- the arms of the takedown go in the same frame in which these come
	end
	S.mine = mine
	folder.Parent = mine and camera or nil
	local cam = camera.CFrame
	local ready = Motion.spring(S.ready, mine and Arms.ready or 0, 2.4, 0.8, dt)
	local near = mine and Arms.near or 1
	S.near = math.min(near, S.near + (near - S.near) * (1 - math.exp(-dt * 16))) -- right behind his back: smaller and nearer, on the screen it is the same. Nearer at once, back slowly
'''),
('''		local fist = h.fist + p + step + d + V3(0, -0.06 * S.crouch, 0)
		h.part.CFrame = cam * Motion.arm(h.rest, -HALF, h.elbow, V3(d.X, d.Y * 0.35, d.Z) + p * 0.3, fist)
''', '''		local fist = h.fist + p + step + d + V3(0, -0.06 * S.crouch, 0) + h.lift * ready
		local arm = Motion.arm(h.rest, -HALF, h.elbow, V3(d.X, d.Y * 0.35, d.Z) + p * 0.3 + h.lift * (0.5 * ready), fist)
		h.part.CFrame = cam * (arm.Rotation + arm.Position * S.near)
		if math.abs(h.shown - S.near) > 0.002 then
			h.shown = S.near
			h.part.Mesh.Scale = V3(SIZE.X, SIZE.Y / 2, SIZE.Z) * S.near
		end
		Arms.rest[i == 1 and "R" or "L"] = { arm * V3(0, -HALF, 0), arm * V3(0, HALF, 0), h.roll }
'''),
('''		part = part, fist = fist, rest = rest,''', '''		part = part, shown = 1, fist = fist, rest = rest,'''),
('''	m.Scale = V3(SIZE.X, SIZE.Y / 2, SIZE.Z)
''', '''	m.Name = "Mesh"
	m.Scale = V3(SIZE.X, SIZE.Y / 2, SIZE.Z)
'''),
)

patch('player/HitHUD.client.lua',
('''	local _, _, paint = tracked(content, "Label",''', '''	local _, setWord, paint = tracked(content, "Label",'''),
('''icon = icon, paint = paint, fire = fire }
''', '''icon = icon, paint = paint, setWord = setWord, fire = fire }
'''),
('''	local on = player:GetAttribute("GunName") ~= nil
	buttons.Fire.button.Visible = on
	buttons.Reload.button.Visible = on
	if not on then
		releases.Fire()
		releases.Reload()
	end
end
player:GetAttributeChangedSignal("GunName"):Connect(showGunButtons)
''', '''	local on = player:GetAttribute("GunName") ~= nil
	local word = player:GetAttribute("MainWord") -- something else than a gun in the hand: the knife
	buttons.Fire.button.Visible = on or word ~= nil
	buttons.Fire.setWord(word or LAYOUT.Fire.label)
	buttons.Fire.icon.Visible = word == nil
	buttons.Reload.button.Visible = on
	if not on then
		releases.Reload()
	end
	if not on and not word then
		releases.Fire()
	end
end
player:GetAttributeChangedSignal("GunName"):Connect(showGunButtons)
player:GetAttributeChangedSignal("MainWord"):Connect(showGunButtons)
'''),
)

patch('guns/GunConfig.lua',
('''-- What a bullet does to somebody with 100 health.''', '''-- Marco's knife. A slash and a stab. From behind the stab counts as head (KnifeClient)
Guns.Knife = { Name = "Knife", Damage = { Head = 60, Torso = 34, Limb = 24 }, Fade = { 50, 60, 1 }, Push = 0.5, Range = 9, FireGap = 0.30, Blade = true }
Guns.KnifeStab = { Name = "KnifeStab", Damage = { Head = 300, Torso = 80, Limb = 45 }, Fade = { 50, 60, 1 }, Push = 0.9, Range = 9, FireGap = 0.30, Blade = true }

-- What a bullet does to somebody with 100 health.'''),
)
patch('guns/GunServer.server.lua',
('''["Gold Desert Eagle"] = Guns.DesertEagle }
''', '''["Gold Desert Eagle"] = Guns.DesertEagle, Knife = Guns.Knife }
'''),
('''remote.OnServerEvent:Connect(function(player, kind, model, zones, from)
''', '''remote.OnServerEvent:Connect(function(player, kind, model, zones, from, how)
'''),
('''	if not G then
		return
	end
	local now = os.clock()
''', '''	if not G then
		return
	end
	if G == Guns.Knife and how == "KnifeStab" then
		G = Guns.KnifeStab
	end
	local now = os.clock()
'''),
('''	local key = G.Pellets and model or "shot"
''', '''	local key = (G.Pellets or G.Blade) and model or "shot" -- one slash can reach two men
'''),
)
patch('guns/GunHit.lua',
('''		local zone = Guns.zone(hit.Instance.Name)
		if zone == "Limb" and not lies then
''', '''		local zone = hit.Zone or Guns.zone(hit.Instance.Name)
		if zone == "Limb" and not lies and not (G.Blade and (hit.Instance.Name:find("Arm") or hit.Instance.Name:find("Leg"))) then -- a blade stops at the arm
'''),
('''		if i <= 4 then
			Fx.blood(''', '''		if G.Blade then
			Fx.nick(hit, dir)
		elseif i <= 4 then
			Fx.blood('''),
('''	remote:FireServer("hit", model, zones, from)
''', '''	remote:FireServer("hit", model, zones, from, G.Name)
'''),
)
patch('guns/GunFx.lua',
('''local function stepBlood(dt)
''', '''-- a blade: one puff as big as a coin for a tenth of a second. No drops, nothing lands
local nick
function GunFx.nick(hit, dir)
	if not GunFx.BLOOD then
		return
	end
	if not nick then
		local a = Instance.new("Attachment")
		a.Parent = host
		nick = emitter(a, "rbxasset://textures/particles/smoke_main.dds", { Color = ColorSequence.new(MIST), Rotation = TURN, Lifetime = NumberRange.new(0.10), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(60, 60), Drag = 8, Size = seq(0, 0.10, 1, 0.22), Transparency = seq(0, 0.5, 1, 1), LightEmission = 0, LightInfluence = 1 })
	end
	local at = skin(hit.Instance, hit.Position, hit.Normal, dir)
	nick.Parent.WorldCFrame = CFrame.new(hit.Instance.CFrame * at - dir * 0.1)
	nick:Emit(3)
end
local function stepBlood(dt)
'''),
)

only = sys.argv[1:]
for path, pairs in P.items():
    old = open(R + path).read(); new = old
    for a, b in pairs:
        if new.count(a) != 1: raise SystemExit('%s: found %d times:\n%s' % (path, new.count(a), a))
        new = new.replace(a, b)
    n = os.path.basename(path); open(H + n, 'w').write(new)
    d = ''.join(difflib.unified_diff(old.splitlines(True), new.splitlines(True), 'a/arena/' + path, 'b/arena/' + path))
    open(H + n.replace('.lua', '.diff'), 'w').write(d)
    print('%-28s +%d -%d' % (n, sum(l[0] == '+' and l[:3] != '+++' for l in d.splitlines()), sum(l[0] == '-' and l[:3] != '---' for l in d.splitlines())))
