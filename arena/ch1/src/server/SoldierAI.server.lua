-- THE HIT: the brain of every man with a gun (ServerScriptService.SoldierAI). Solo game: one player per server.
-- It only decides. How he moves, shoots, falls is drawn by SoldierAnim out of the attributes written here. Eyes, ears, light and legs = Senses, alarm and cameras = Stealth, the director talks to him through EnemyHub.
--
-- KINDS (data.men[WHO].kind, or attribute Enemy of a part on a test ground): Soldier (AK) · Gunman (pistol) · Uzi · Heavy (shotgun, comes to you) · Bodyguard (never twice from the same place, lives in the dark) · Boss (Vargo: taps three times, shoots at where you were, three phases, gives up at the end).
-- NUMBERS of one man, all optional, fields of data.men[WHO]: gun (AKM USP UZI R870 DEAGLE DEAGLE_GOLD), model (name in RS.People), health, sees, k (how fast he notices, 1 = soldier), hearWalk, hearRun,
--	light = true (flashlight on) or "dark" (only where it is dark), belt = true (calm he has the gun in his belt, PeopleAnim draws him), area = "BOX" (he never leaves this area), post = studs (stays so near to his mark),
--	call = seconds until he has told the others, scared = true + exit = "Mark" (backs off, throws two wild shots, runs away), says = { spot = "M6", ... } (a line of the mission instead of the shout, once), fix = false (never goes to a lamp that went out)
--	voice = "V3" (whose words and voice he has, Barks.of). mumble, camera, car are only said by voices that have them. A model with Variants (X, X_2, X_3): the next one for every man, after a fall the same one again
--	Boss, Bodyguard: places = { marks } (where he can stand), dark = "ZONE" (he puts the lights of it out when it begins). Bodyguard: lamps = { ids of RS.Look } (he stays out of their light and puts them out, 3 s each; when all of them burn he has nowhere to stand).
--	Boss: last = "Mark" (there his last phase begins: he walks at you in the open). Attributes for the picture: Life 0..1, Phase, Tap 1 2 3 + TapAt (his ring on wood), Tell (0.8 s before the Bodyguard strikes: his watch glows)
--	data.kinds[kind] = other numbers for all men of a kind in this mission.
--	data.fix = { [lamp id or zone] = "Mark" }: where one stands to turn a lamp on again (else the mark Fix_<id>, Fix_<zone>, else under the lamp). 4 s, looking where the mark looks: his back is free
-- LOOPS: data.loops[WHO] = { { mark = "A1", from = 2, to = 5, ["do"] = "look" | "search" | "stand", line = "id", act = "name", speed = 3 }, ... }. Without a loop he stands guard where he was born. On a test ground: attribute Patrol = name of a folder with parts 1, 2, 3 or "MarkA MarkB".
-- STATES (attribute State): calm · suspicious (stops, looks) · curious (goes and looks) · alert (he knows, the gun comes up) · combat · search · flee · beaten (gave up: PeopleAnim draws him, he still walks and sits when he is told)
-- ORDERS (Hub.order(WHO or group, what, where, more), director: { "order", WHO, what, where, more }):
--	loop · guard mark · walk mark speed · run mark · search mark · attack [mark] (he knows where you are) · hold mark radius (fights from there) · area BOX | false · light on|off|"dark" · calm · stop
--	look "you"|mark|WHO|false · aim "you"|mark|false (without a shot) · shoot mark n · fire on|off · flee mark · leave mark (walks there and is gone) · phase n · places { marks } · draw on|off · arriveLoud mark · arriveQuiet mark
--	as in ActorAI: act name { len, hold, look, mood } · pose name · mood name · sit mark · stand
--	Arrived: Hub.reached(model, mark).
-- FAIR: at most 2 shoot at the same time (3 when five or more fight), the first two bullets of every man go past you, every fall at the same checkpoint makes them a little worse (never told), nobody shoots while somebody has him in his arms.
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Barks = require(RS:WaitForChild("Barks"))
local Moves = require(RS:WaitForChild("SoldierMoves"))
local Places = require(RS:WaitForChild("Places"))
local Hub = require(SSS:WaitForChild("EnemyHub")) -- knows who is held by the neck and who is gone
local Vitals = require(SSS:WaitForChild("Vitals"))
local Senses = require(SSS:WaitForChild("Senses"))
local Stealth = require(SSS:WaitForChild("Stealth"))
local Walker = require(SSS:WaitForChild("Walker"))

local V3 = Vector3.new
local now, folder = Hub.now, Senses.folder

local remote = RS:FindFirstChild("EnemyRemote") or Instance.new("RemoteEvent")
remote.Name, remote.Parent = "EnemyRemote", RS

-- ===== numbers =====
local BASE = { -- what every man is without a word
	gun = "AKM", body = "SOLDIER", style = "cover", health = 100, skill = 1,
	stroll = 3.1, walk = 4.5, slant = 3.6, side = 2.8, back = 4.0, run = 12.5, -- what the legs of SoldierLife can do without skating
	sight = 120, fov = 62, fovWide = 100, near = 3, k = 1, hearLoud = 160, hearQuiet = 16, hearRun = 38, hearWalk = 18, ear = 1,
	react = { 0.28, 0.48 }, call = 1.6, miss = 2, -- until he acts, until he has told the others, how many bullets go past you first
	keep = 11, knee = { 0.28, 0.40 }, forget = 7, search = 16, patience = { 2, 4.5 }, flinch = 0.35,
}
-- The user, 2026-12-30: "make all npcs good and skilled, like the ones at the crates" (Mission 2, dmg 11). So nobody is a bad shot any more: more damage for every gun, shorter pauses, faster hands.
-- What the gun does in anybody's hands. hit = of all bullets so many hit at the near and the far end of `reach` when you stand (the owner: 50 to 65 of 100 for the soldier)
local GUN = {
	AKM = { burst = { 8, 16 }, gap = 0.1, pause = { 0.25, 0.6 }, hit = { 0.66, 0.52 }, reach = { 15, 75 }, mag = 30, reload = 2.4, dmg = 9, limb = 6, head = 16, like = 28, blade = 14 },
	USP = { burst = { 4, 7 }, gap = 0.21, pause = { 0.4, 0.75 }, hit = { 0.62, 0.48 }, reach = { 15, 75 }, mag = 12, reload = 1.7, dmg = 11, limb = 8, head = 20, miss = 1, like = 26, blade = 6 },
	UZI = { burst = { 7, 13 }, gap = 0.075, pause = { 0.35, 0.65 }, hit = { 0.60, 0.32 }, reach = { 12, 60 }, mag = 32, reload = 1.9, dmg = 7, limb = 5, head = 13, like = 18, blade = 10 },
	R870 = { burst = { 1, 2 }, gap = 1.15, pause = { 1.0, 1.5 }, hit = { 0.82, 0.36 }, reach = { 9, 48 }, pellets = 8, dmg = 6, limb = 5, head = 9, mag = 6, reload = 0.62, like = 12, blade = 20, miss = 1 },
	DEAGLE = { burst = { 1, 3 }, gap = 0.45, pause = { 0.9, 1.5 }, hit = { 0.50, 0.34 }, reach = { 15, 70 }, mag = 7, reload = 2.2, dmg = 22, limb = 15, head = 32, like = 24, blade = 6, miss = 1 },
}
GUN.DEAGLE_GOLD = GUN.DEAGLE
-- What he is like
local KIND = {
	Soldier = {},
	Gunman = { gun = "USP", body = "GUARD_A", skill = 1, k = 0.6, sight = 70, hearWalk = 13, hearRun = 27, react = { 0.3, 0.5 }, forget = 8, search = 20, call = 1.5, run = 13, stroll = 3 },
	Uzi = { gun = "UZI", body = "GUARD_B", k = 0.8, sight = 90, react = { 0.26, 0.42 }, run = 13, restless = true },
	Heavy = { -- does not hide. Slow, and the pump tells you how long you have
		gun = "R870", body = "HEAVY", style = "walker", health = 260, k = 0.8, sight = 90, react = { 0.36, 0.55 }, walk = 3.6, side = 2.4, run = 7, keep = 7, call = 1.2, tough = 75, flinch = 0.25, forget = 10, noGrab = true,
	},
	Bodyguard = { -- in the dark he comes from behind and strikes without a shot, in the light he shoots and never stands still
		gun = "USP", body = "BODYGUARD", style = "runner", health = 220, phases = { 0.5 }, skill = 1.2, react = { 0.22, 0.36 }, pause = { 0.35, 0.7 }, blow = 32, run = 14, call = 0.6, tough = 45, forget = 14, noGrab = true,
	},
	Boss = {
		gun = "DEAGLE_GOLD", body = "VARGO", style = "boss", health = 450, phases = { 2 / 3, 1 / 3 }, beaten = true, skill = 1.3, react = { 0.5, 0.7 }, burst = { 1, 1 }, pause = { 0.8, 1.2 }, reload = 2.5, run = 9, stroll = 2.6, tough = 90, forget = 1e6, call = 1e6, noGrab = true,
	},
}
KIND.Vargo = KIND.Boss -- the script calls him so
local SPARE = 1000 -- a man with phases never dies of one bullet: his Humanoid has so much more than his life
local MERCY = { damage = 0.18, hit = 0.07, wait = 0.2 } -- for every fall at the same checkpoint, four times at most
local SHOTS = { first_shot = "react", miss_first = "miss", hit_near = false, hit_far = false, damage = "dmg", keep_away = "keep", near = false, far = false } -- names of data.shooters (Mission 1)

local function numbers(kind, sp)
	local C = table.clone(BASE)
	local function put(t)
		for k, v in pairs(t or {}) do
			C[k] = v
		end
	end
	local K = KIND[kind]
	local gun = sp:GetAttribute("gun") or K.gun or BASE.gun
	if kind == "Gunman" and gun == "UZI" then
		K = KIND.Uzi
	end
	put(GUN[gun] or GUN.AKM)
	put(K)
	local D = Senses.data()
	local s = kind == "Gunman" and gun == "USP" and D.shooters
	if s then
		for k, v in pairs(s) do
			local name = SHOTS[k]
			if name ~= false then
				C[name or k] = v
			end
		end
		C.near, C.skill = BASE.near, 1
		C.hit, C.reach = { s.hit_near or C.hit[1], s.hit_far or C.hit[2] }, { s.near or 15, s.far or 75 }
	end
	put(D.kinds and D.kinds[kind])
	for _, n in ipairs({ "health", "k", "hearWalk", "hearRun", "call", "ear", "model", "area", "post", "exit", "like", "reload", "dmg", "stroll", "last", "dark", "fix", "skill", "walk" }) do
		local v = sp:GetAttribute(n)
		if v ~= nil then
			C[n] = v
		end
	end
	C.gun, C.sight = gun, sp:GetAttribute("sees") or C.sight
	return C
end

-- ===== the men =====
local men = {} -- model -> E, only those of this brain
local order -- below

local function rnd(a, b)
	if type(a) == "table" then
		a, b = a[1], a[2]
	end
	return a + math.random() * (b - a)
end
local function flat(v)
	return V3(v.X, 0, v.Z)
end
local function falls()
	return math.min(workspace:GetAttribute("Falls") or 0, 4)
end
local function set(E, name, v)
	if E.sent[name] ~= v then
		E.sent[name] = v
		E.model:SetAttribute(name, v)
	end
end

-- ----- what he shouts. One man at a time
local lastBark = -9
local function bark(E, group, must)
	local t = now()
	if not E.alive or E.held or t - lastBark < (must and 0.5 or 1.2) or not must and t - E.barkAt < 3.5 then
		return
	end
	E.barkAt, lastBark = t, t
	local D = Senses.data()
	local man = E.who and D.men and D.men[E.who]
	local id = man and man.says and man.says[group]
	if id and not E.said[id] then
		E.said[id] = true
		Hub.say(E.model, id)
		return
	end
	E.model:SetAttribute("BarkGroup", group)
	E.model:SetAttribute("BarkAt", t)
end

local function has(E, group) -- some shouts only a few voices have
	local v = E.model:GetAttribute("Voice") or E.who
	local own, only = Barks.of and Barks.of[v], Barks.only and Barks.only[workspace:GetAttribute("Mission")]
	only = only and only[v]
	return own ~= nil and own[group] ~= nil or only ~= nil and only[group] ~= nil
end
local function mumble(E, t) -- alone at his post he talks to himself: you hear where he is before you see him
	if t < E.mumbleAt then
		return
	end
	E.mumbleAt = t + rnd(25, 40)
	local y = Senses.you()
	local at = E.hrp.Position
	if E.aware > 0 or not y or (y.at - at).Magnitude > 60 or not has(E, "mumble") then
		return
	end
	for _, o in pairs(men) do
		if o ~= E and o.alive and (o.hrp.Position - at).Magnitude < 16 then
			return
		end
	end
	local mine, last = E.barkAt, lastBark
	bark(E, "mumble")
	E.barkAt, lastBark, E.mumbled = mine, last, t -- it must not keep anybody from saying something important
end

-- ----- posture
local function crouch(E, on)
	E.crouch = on
	set(E, "Crouch", on or nil)
end
local function gun(E, on) -- up or down
	E.up = on
	set(E, "Aim", on)
end
local function draw(E, on) -- out of the belt
	if E.belt and E.drawn ~= on then
		E.drawn = on
		set(E, "Drawn", on)
		if on then
			E.fireAfter = math.max(E.fireAfter, now() + 0.8)
		end
	end
end
-- hidden: the gun comes down and close to him, else the barrel looks out of the wall. Out again: up, and only then he shoots
local function hide(E, on)
	E.hiding = on
	if on then
		E.hidAt = now()
	else
		E.fireAfter = math.max(E.fireAfter, now() + 0.3)
	end
	gun(E, not on)
end

-- ----- where he may go
local boxesOf, boxes = nil, nil
local function area(name)
	local id = (workspace:GetAttribute("MapReady") or "") .. (workspace:GetAttribute("Mission") or "")
	if boxesOf ~= id then
		boxesOf, boxes = id, Places.boxes()
	end
	return boxes[name]
end
local function allowed(E, p)
	if E.post and flat(p - E.post.at).Magnitude > E.post.r then
		return false
	end
	local list = E.area and area(E.area)
	if list then
		for _, b in ipairs(list) do
			local q = b.cf:PointToObjectSpace(p)
			if math.abs(q.X) <= b.half.X and math.abs(q.Z) <= b.half.Z then
				return true
			end
		end
		return false
	end
	return true
end
local function inside(E, p) -- the nearest place to p where he may go
	if allowed(E, p) then
		return p
	end
	if E.post then
		local d = flat(p - E.post.at)
		return d.Magnitude > 0.1 and E.post.at + d.Unit * (E.post.r - 0.3) or E.post.at
	end
	local best, near
	for _, b in ipairs(area(E.area) or {}) do
		local q = b.cf:PointToObjectSpace(p)
		local c = b.cf * V3(math.clamp(q.X, 1.5 - b.half.X, b.half.X - 1.5), q.Y, math.clamp(q.Z, 1.5 - b.half.Z, b.half.Z - 1.5))
		local d = (c - p).Magnitude
		if not near or d < near then
			best, near = c, d
		end
	end
	best = best or p
	return Senses.ground(best, 9) or best
end
local function pace(E, goal, threat) -- facing somebody he walks at him, slanting, sideways or away from him: each has its own speed
	local C = E.C
	local d, l = flat(goal - E.hrp.Position), flat(threat - E.hrp.Position)
	if d.Magnitude < 0.1 or l.Magnitude < 0.1 then
		return C.walk
	end
	local k = d.Unit:Dot(l.Unit)
	return k > 0.85 and C.walk or k > 0.45 and C.slant or k > -0.6 and C.side or C.back
end

-- ===== cover: tall with a free spot next to it to step out, or low to kneel behind and shoot over =====
local PEEK = { 2.6, -2.6, 4, -4 }
local RINGS = { 0, 4, 7, 11, 16, 22 }
local function findCover(E, threat, wantFlank, least)
	local here, C = E.hrp.Position, E.C
	local toThreat = flat(threat - here)
	local ahead = toThreat.Magnitude > 0.1 and toThreat.Unit or Vector3.zAxis
	local baseAng = math.atan2(toThreat.Z, toThreat.X)
	local best, bestScore
	for _, r in ipairs(RINGS) do
		if bestScore and bestScore <= r - (wantFlank and 16 or 2) then -- farther away it cannot get better
			break
		end
		for i = 0, r == 0 and 0 or 13 do
			local a = baseAng + i * math.pi / 7 + rnd(-0.12, 0.12)
			local s = Senses.ground(here + V3(math.cos(a), 0, math.sin(a)) * r, 5)
			local dist = s and (threat - s).Magnitude or 0
			if dist > 9 and allowed(E, s) then
				local low, high = s + V3(0, -0.5, 0), s + V3(0, 1.5, 0)
				local wallLow = Senses.ray(low, threat - low)
				if wallLow and wallLow.Distance > 1.6 and wallLow.Distance < 6 and Senses.room(s) then
					local wallHigh = Senses.ray(high, threat - high)
					local cover
					if not wallHigh then
						cover = { at = s, low = true, knee = Senses.clear(s + V3(0, 0.45, 0), threat) }
					elseif wallHigh.Distance > 1.6 and wallHigh.Distance < 7 then
						local side = flat((threat - s):Cross(Vector3.yAxis))
						side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
						for _, k in ipairs(PEEK) do
							local q = Senses.ground(s + side * k, 1.5)
							if q and allowed(E, q) and Senses.clear(q + V3(0, 1.4, 0), threat) and Senses.room(q) then
								cover = { at = s, peek = q }
								break
							end
						end
					end
					if cover then
						local score = r + math.abs(dist - C.like) * 0.35 - (cover.low and 2 or 0)
						if E.cover and (E.cover.at - s).Magnitude < 3 then
							score += least and 60 or 14 -- not the same place again
						end
						for _, o in pairs(men) do
							if o ~= E and o.alive and o.cover and (o.cover.at - s).Magnitude < 7 then
								score += 40
							end
						end
						if wantFlank and r > 0 then -- off to the side of the line to him
							score -= math.abs(flat(s - here).Unit:Dot(ahead:Cross(Vector3.yAxis))) * 14
						end
						if not bestScore or score < bestScore then
							best, bestScore = cover, score
						end
					end
				end
			end
		end
	end
	if best then
		best.used, best.limit = 0, least or math.random(2, 4) -- so many times he comes out here, then he moves on
	end
	return best
end
local function seesLow(E) -- would he still see you from down there?
	local y = Senses.you()
	if not y then
		return false
	end
	local eye = E.hrp.Position + V3(0, 0.5, 0)
	return Senses.clear(eye, y.head) or Senses.clear(eye, y.chest)
end

-- ===== shooting =====
local shooting, nShooting = {}, 0 -- who is in the middle of a burst
local fightAt, freeAt = -99, 0 -- when this fight began, when the next man may begin
local function limit()
	local n, D = 0, Senses.data()
	for _, E in pairs(men) do
		if E.alive and E.state == "combat" then
			n += 1
		elseif E.alive and E.model:GetAttribute("Duel") then
			return 1
		end
	end
	local most = D.shooters and D.shooters.shooting_at_once
	return now() - fightAt < 1.2 and 1 or most or n >= 5 and 3 or 2
end
local function endBurst(E, t)
	if shooting[E] then
		shooting[E] = nil
		nShooting -= 1
		freeAt = t + rnd(0.05, 0.25) -- a breath between two of them: one hears where they are
	end
	E.burst = 0
	E.nextBurst = t + rnd(E.C.pause)
end
local function facing(E)
	local y = Senses.yawTo(E, E.aimAt or E.hrp.Position)
	return y > math.rad(-30) and y < math.rad(58) -- as far as his arms take the gun
end
local function friendIn(E, from, to) -- nobody shoots through a friend
	local d = to - from
	local n = d.Magnitude
	if n < 1 then
		return false
	end
	local u = d / n
	for _, o in pairs(Senses.men) do
		if o ~= E and o.alive then
			local v = o.hrp.Position + V3(0, 0.5, 0) - from
			local along = v:Dot(u)
			if along > 1 and along < n - 1 and (v - u * along).Magnitude < 1.5 then
				return true
			end
		end
	end
	return false
end
local LIMBS = { V3(1.4, 0.2, 0), V3(-1.4, 0.2, 0), V3(0.5, -1.7, 0), V3(-0.5, -1.7, 0) }
local function bullet(E, y, origin, dist, p, right)
	local C = E.C
	if math.random() < p then
		local roll, at, dmg = math.random(), nil, C.dmg
		if roll < 0.08 then
			at, dmg = y.head, C.head
		elseif roll < 0.68 then
			at = y.chest + V3(0, y.crouch and 0.2 or 0.1, 0)
		else
			local l = LIMBS[math.random(1, 4)]
			at, dmg = y.at + right * l.X + V3(0, y.crouch and math.min(l.Y, -1.4) or l.Y, 0), C.limb
		end
		at += V3(rnd(-0.25, 0.25), rnd(-0.25, 0.25), rnd(-0.25, 0.25))
		local r = Senses.ray(origin, at - origin)
		if r then
			return r.Position, r, 0 -- something stands between them
		end
		return at, nil, dmg
	end
	-- near miss: off to a side and a little high, so that he sees them hit beside him
	local off = E.C.pellets and rnd(0.9, 2.6) or rnd(1.6, 3.8)
	local to = y.at + right * (math.random() < 0.5 and -off or off) + V3(0, rnd(-1.2, 2.2), 0)
	local dir = (to - origin).Unit * 450
	local r = Senses.ray(origin, dir)
	return r and r.Position or origin + dir, r, 0
end
local function fire(E, t, pin) -- pin: he does not see you but knows the corner, bullets into it keep you there
	local C, y = E.C, Senses.you()
	local origin = Senses.eye(E) + V3(0, -0.2, 0)
	local more, damage
	local to, r
	if pin or not y then
		local at = (E.lastKnown or E.hrp.Position + E.hrp.CFrame.LookVector * 20) + V3(rnd(-1.3, 1.3), rnd(0, 2.2), rnd(-1.3, 1.3))
		local dir = (at - origin).Unit * 450
		r = Senses.ray(origin, dir)
		if r and r.Distance < 6 then
			return false -- only his own cover
		end
		to = r and r.Position or origin + dir
	else
		E.shots += 1
		local d = y.chest - origin
		local dist = d.Magnitude
		local right = d:Cross(Vector3.yAxis)
		right = right.Magnitude > 0.1 and right.Unit or Vector3.xAxis
		local k = math.clamp((dist - C.reach[1]) / (C.reach[2] - C.reach[1]), 0, 1)
		local p = (C.hit[1] + (C.hit[2] - C.hit[1]) * k) * C.skill - MERCY.hit * falls()
		if y.plr:GetAttribute("Bag") then
			p *= 0.6 -- nobody wants to explain a hole in Vargo's money
		end
		p *= 1 - 0.42 * math.clamp(math.abs(y.vel:Dot(right)) / 18, 0, 1) -- who runs across is hard to hit
		p *= (y.takes and 0.5 or 1) * (E.sure or 1) -- he has a friend of theirs in his arms
		if E.shots <= C.miss or E.wild then
			p = 0
		end
		if C.pellets then -- a cloud: good or bad as a whole, thinner with the distance
			local good = math.random() < p and 1 or 0.25
			local n = 0
			damage, more = 0, {}
			for _ = 1, C.pellets do
				local at, hit, dmg = bullet(E, y, origin, dist, p > 0 and good * math.clamp(1.12 - dist / 50, 0.05, 0.95) or 0, right)
				damage += dmg
				if dmg == 0 and hit and n < 4 then
					n += 1
					more[n] = { hit.Position, hit.Normal, hit.Instance }
				end
				to, r = to or at, r or hit
			end
		else
			to, r, damage = bullet(E, y, origin, dist, p, right)
		end
		damage *= (1 - MERCY.damage * falls())
		if damage > 0 then
			Vitals.hurt(y.plr, damage, origin, "bullet") -- counts by itself that he holds somebody
		end
	end
	remote:FireAllClients("shot", E.model, origin, to, r and r.Normal, r and r.Instance, more)
	local n = Senses.count -- for the balance (tests/brains)
	n[pin and "pins" or "shots"] += 1
	n.hits += damage and damage > 0 and 1 or 0
	E.ammo -= 1
	E.firedAt = t
	return true
end
local function reload(E, t)
	if E.reloading then
		return
	end
	endBurst(E, t)
	E.reloading = true
	local C = E.C
	local long = C.pellets and 0.45 + (C.mag - E.ammo) * C.reload or C.reload -- a shotgun is loaded shell by shell
	E.reloadAt, E.reloadEnd = t, t + long
	E.model:SetAttribute("ReloadLen", long)
	E.model:SetAttribute("ReloadAt", t)
	if E.state == "combat" then
		bark(E, "empty")
	end
end
local function stepReload(E, t)
	local C = E.C
	if C.pellets then
		local n = math.clamp(math.floor((t - E.reloadAt - 0.45) / C.reload + 0.15), 0, C.mag)
		if n > (E.shells or 0) then
			E.ammo = math.min(C.mag, E.ammo + n - (E.shells or 0))
			E.shells = n
		end
		if E.ammo >= 2 and E.visible and E.lastKnown and (E.lastKnown - E.hrp.Position).Magnitude < 18 then -- you come close: he shoots with what he has
			E.reloadEnd = t
			E.model:SetAttribute("ReloadAt", nil)
		end
	end
	if t >= E.reloadEnd then
		E.reloading, E.shells = false, nil
		if not C.pellets then
			E.ammo = C.mag
		end
		E.fireAfter = math.max(E.fireAfter, t + 0.1)
	end
end
local wants = {}
local function shoot(E, t) -- every frame for everybody who fights
	local C = E.C
	if E.reloading then
		stepReload(E, t)
		return
	end
	local free = not E.running and not E.hiding and E.up and not E.quiet and not E.hush and t >= E.fireAfter and t > (E.dazzled or 0) and facing(E)
	if E.burst > 0 then
		if not free or E.ammo <= 0 or E.pin and E.visible or not E.pin and not E.visible and t - E.lastSeen > 0.25 then
			endBurst(E, t)
			return
		end
		while E.burst > 0 and E.nextShot <= t do
			if E.ammo <= 0 or not fire(E, t, E.pin) then
				E.burst = 0
				break
			end
			E.burst -= 1
			E.nextShot += C.gap
		end
		if E.burst <= 0 then
			endBurst(E, t)
		end
		return
	elseif not free then
		if E.ammo < C.mag * 0.4 and not E.visible and not E.running and E.state == "combat" then
			reload(E, t)
		end
		return
	elseif E.ammo <= 0 then
		reload(E, t)
		return
	elseif t < E.nextBurst then
		return
	end
	local gone = t - E.lastSeen
	if E.visible then
		E.waitsAt = E.waitsAt or t
		table.insert(wants, E)
	elseif not C.pellets and E.lastKnown and E.ammo > C.mag * 0.3 and gone > 0.25 and gone < 2.4 and nShooting == 0 and t > E.nextPin then
		E.nextPin = t + rnd(0.7, 1.6)
		if math.random() < 0.6 then
			E.waitsAt = E.waitsAt or t
			table.insert(wants, E)
		end
	end
end
local function deal(t) -- who may begin now: the one who has waited longest
	if #wants == 0 then
		return
	end
	if t >= freeAt and nShooting < limit() then
		table.sort(wants, function(a, b)
			return a.waitsAt < b.waitsAt
		end)
		for _, E in ipairs(wants) do
			local y = Senses.you()
			local to = E.visible and y and y.chest or E.lastKnown
			if friendIn(E, Senses.eye(E), to) then
				E.nextMove = math.min(E.nextMove, t) -- a friend in the way: he goes somewhere else
				E.nextBurst = t + 0.3
			else
				shooting[E] = true
				nShooting += 1
				E.waitsAt, E.pin = nil, not E.visible
				E.burst = E.pin and math.random(3, 6) or math.random(E.C.burst[1], E.C.burst[2])
				E.nextShot = t
				if E.pin then
					bark(E, "pin")
				end
				break
			end
		end
	end
	table.clear(wants)
end

-- ===== what he feels =====
local setState
local function told(E, pos, wait) -- somebody told him where
	if E.busy or E.state == "flee" or E.state == "beaten" then
		return
	end
	task.delay(wait or rnd(0.3, 0.9), function()
		if E.alive and not E.held and not E.busy and (E.state == "calm" or E.state == "suspicious" or E.state == "curious" or E.state == "search") then
			E.lastKnown = pos
			E.lastSeen = now() - 2.5 -- he goes there, he does not ask where you are
			setState(E, "alert")
		end
	end)
end
local function near(E, pos, reach) -- friends within earshot who do not know yet
	for _, o in pairs(men) do
		if o ~= E and o.alive and not o.held and (o.hrp.Position - E.hrp.Position).Magnitude < reach then
			told(o, pos)
		end
	end
end
local HUNTS = { alert = true, combat = true }
function setState(E, s)
	local was, t = E.state, now()
	if was == s then
		return
	end
	E.state, E.stateAt = s, t
	E.model:SetAttribute("State", s)
	Hub.state(E.model, s)
	crouch(E, false)
	E.hiding, E.hunting, E.arrives, E.check, E.cover = false, false, false, nil, nil
	E.hush, E.beat, E.dusk, E.shootAt = nil, nil, nil, nil
	set(E, "Tell", nil)
	set(E, "StrikeAt", nil)
	set(E, "Silent", nil)
	E.burst = E.burst > 0 and 0 or E.burst
	if shooting[E] then
		endBurst(E, t)
	end
	if s ~= "calm" and s ~= "suspicious" then
		draw(E, true)
		E.model:SetAttribute("Act", nil) -- whatever he was doing
	end
	if s == "calm" then
		gun(E, false)
		E.waitUntil, E.asked = t + rnd(0.6, 1.6), nil
		E.beltAt = t + 9
		set(E, "Wary", Stealth.level(E.group) > 0 or E.eager > 1.2 or nil)
	elseif s == "suspicious" then
		Senses.stop(E)
		gun(E, false)
		bark(E, "suspicious")
		if E.who then
			Stealth.tell("noticed:" .. E.who)
		end
	elseif s == "curious" then
		gun(E, false)
	elseif s == "alert" then
		Senses.stop(E)
		gun(E, true)
		E.reactUntil = t + rnd(E.C.react) + MERCY.wait * falls()
		if E.lastKnown then
			Senses.aim(E, E.lastKnown + V3(0, 1.4, 0))
		end
	elseif s == "combat" then
		local y = Senses.you()
		E.fireAfter = math.max(E.fireAfter, t + (E.up and 0.1 or 0.35) + (y and y.takes and 1.2 or 0)) -- the gun has to come up first. A friend in the line: he waits
		gun(E, true)
		E.shots, E.burst, E.nextBurst, E.waitsAt = 0, 0, t, nil
		E.nextMove = t + rnd(0.3, 1.2)
		E.callAt = t + E.C.call
		E.patience = rnd(E.C.patience)
		local first = true
		for _, o in pairs(men) do
			if o ~= E and o.alive and o.state == "combat" then
				first = false
			end
		end
		if first then
			fightAt = t
		end
		if E.visible then
			Stealth.tell("spotted")
			Stealth.tell("spotted:" .. (E.who or E.group or E.kind))
		end
	elseif s == "search" then
		E.aware = 0 -- he has to see him again, or he shouts "there he is" for ever
		gun(E, false) -- half up while he looks around (SoldierLife knows the state)
		E.searchUntil, E.searchLook, E.looked = t + E.C.search, 0, {}
		if was == "combat" then
			bark(E, "lost")
		end
	end
end
local function ghost(E, pos, why, lamp) -- a noise, a lamp, a shape: one of them goes and looks, the others only turn their heads
	if E.busy then
		return
	end
	setState(E, "curious")
	Senses.stop(E)
	E.check = { at = pos, goAt = now() + rnd(0.9, 1.5), why = why, lamp = lamp }
	Senses.aim(E, pos + V3(0, 1, 0))
	if why ~= "steps" then
		bark(E, why == "light" and "light" or "noise")
	end
end
local function lure(pos, reach, why, lamp)
	local best, bestD
	for _, E in pairs(men) do
		if E.alive and not E.held and not HUNTS[E.state] and E.state ~= "flee" and E.state ~= "beaten" and not (E.check and E.check.lamp) and not (lamp and E.C.fix == false) then
			local d = (pos - E.hrp.Position).Magnitude
			local hears = why == "light" and d < reach or why ~= "light" and Senses.hears(E, pos, reach) -- that it gets dark over there one sees also over the crates
			if hears then
				if E.state == "search" then
					E.lastKnown, E.searchLook = pos, 0
				else
					Senses.aim(E, pos + V3(0, 1, 0))
					E.lastKnown = pos
					if E.state == "calm" then
						E.aware = math.max(E.aware, 0.35)
						setState(E, "suspicious")
					end
					if (lamp or allowed(E, pos)) and not E.busy and not E.post and (not best or d < bestD) then
						best, bestD = E, d
					end
				end
			end
		end
	end
	if best then
		ghost(best, pos, why, lamp)
	end
end
Hub.Noise:Connect(function(pos, reach)
	lure(pos, reach, "noise")
end)
Stealth.Lure:Connect(function(pos, reach, why, lamp)
	if why == "power" then -- everything went dark at once
		local said = false
		for _, E in pairs(men) do
			if E.alive and not E.held and not HUNTS[E.state] then
				E.eager = math.max(E.eager, 1.3)
				if not said then
					said = true
					bark(E, "light", true)
				end
			end
		end
		return
	end
	lure(pos, reach, why, lamp)
end)
Stealth.Call:Connect(function(group, pos, by)
	local y = Senses.you()
	local seen = pos and y and (y.at - pos).Magnitude < 12 -- somebody sees you, or it is only a place
	if by == "camera" and pos then -- the one who is nearest says it to the others
		local best, d
		for _, E in pairs(men) do
			if E.alive and not E.held and not HUNTS[E.state] and (group == nil or E.group == group) and has(E, "camera") and (not best or (pos - E.hrp.Position).Magnitude < d) then
				best, d = E, (pos - E.hrp.Position).Magnitude
			end
		end
		if best then
			task.delay(rnd(0.2, 0.45), bark, best, "camera", true)
		end
	end
	for _, E in pairs(men) do
		if E.alive and not E.held and (group == nil or E.group == group) then
			if pos and not seen and not HUNTS[E.state] and E.state ~= "flee" and E.state ~= "beaten" and not E.busy then
				if E.state ~= "search" then
					task.delay(rnd(0.5, 1.8), function()
						if E.alive and not E.held and not HUNTS[E.state] and E.state ~= "search" then
							E.lastKnown = pos
							setState(E, "search")
							Senses.go(E, inside(E, Senses.ground(pos, 8) or pos), E.C.walk + 1)
						end
					end)
				end
			elseif pos then
				told(E, pos, rnd(0.5, 1.8))
			elseif E.state == "search" then -- it is over
				E.searchUntil = 0
			end
		end
	end
end)

-- ===== calm: his round, or his post =====
local function lookOut(E, base, wide) -- somewhere else, slowly
	local a = rnd(-wide, wide)
	Senses.aim(E, E.hrp.Position + (base * CFrame.Angles(0, a, 0)).LookVector * 20 + V3(0, rnd(0.2, 1.6), 0))
end
local function point(E, line, t) -- he has come to a point of his round
	E.waitUntil = t + rnd(line.from or 3, line.to or line.from or 8)
	E.atMark = line
	local cf = line.cf
	if cf then
		Senses.aim(E, E.hrp.Position + cf.LookVector * 20 + V3(0, 1.2, 0))
	end
	E.lookUntil = t + rnd(1.2, 2.4)
	if line.line then
		Hub.say(E.model, line.line)
	end
	if line.act and line.act ~= "" then
		E.model:SetAttribute("ActLen", E.waitUntil - t)
		E.model:SetAttribute("ActAt", t)
		E.model:SetAttribute("Act", line.act)
	end
end
local function calm(E, t)
	mumble(E, t)
	if E.belt and E.drawn and t > (E.beltAt or 0) then
		draw(E, false)
	end
	if E.moving then
		Senses.free(E)
		if t > (E.glanceAt or 0) then -- on his way he looks to the side now and then, with a lamp more often. Then ahead again
			local lamp = E.model:GetAttribute("Light")
			if E.aimAt or not lamp and math.random() < 0.55 then
				Senses.ahead(E)
				E.glanceAt = t + (lamp and rnd(0.7, 1.5) or rnd(1.5, 3))
			else
				local a = rnd(0.45, 1.05) * (math.random() < 0.5 and -1 or 1)
				Senses.aim(E, E.hrp.Position + (E.hrp.CFrame.Rotation * CFrame.Angles(0, a, 0)).LookVector * 40 + V3(0, 1, 0))
				E.glanceAt = t + rnd(0.9, 1.7)
			end
		end
		return
	elseif E.aimAt then
		Senses.follow(E, E.aimAt, math.rad(75)) -- the head looks around, he only steps around when it is behind him
	else
		Senses.free(E)
	end
	if E.lookAt then -- the director wants him to look at something
		local p = E.lookAt == "you" and Senses.you() and Senses.you().head or E.lookAt ~= "you" and E.lookAt() or nil
		if p then
			Senses.aim(E, p)
		end
	end
	if E.still then -- he was told to stay
		if not E.lookAt and t > (E.lookUntil or 0) then
			E.lookUntil = t + rnd(3, 6)
			lookOut(E, E.homeLook, 0.8)
		end
		return
	end
	if t < (E.waitUntil or 0) then
		local line = E.atMark
		if line and t > (E.lookUntil or 0) then
			local search = line["do"] == "search"
			E.lookUntil = t + (search and rnd(0.9, 1.6) or rnd(2, 4))
			if line["do"] ~= "stand" then
				lookOut(E, line.cf or E.homeLook, search and 1.2 or 0.7)
			end
		end
		return
	end
	local loop = E.loop
	if not loop or #loop == 0 then -- guard: stands at home, looks around now and then
		if flat(E.hrp.Position - E.home).Magnitude > 2 then
			Senses.go(E, E.homeLook - V3(0, 3, 0), E.C.stroll, function()
				E.lookUntil = now() + rnd(1, 3)
			end, true)
		elseif t > (E.lookUntil or 0) then
			E.lookUntil = t + rnd(3, 6)
			lookOut(E, E.homeLook, 1.2)
		end
		return
	end
	if E.atMark and E.model:GetAttribute("Act") then
		E.model:SetAttribute("Act", nil)
	end
	E.li = E.li % #loop + 1
	local line = loop[E.li]
	line.cf = Senses.mark(line.mark)
	if not line.cf then
		E.waitUntil = t + 1
		return
	end
	E.atMark = nil
	Senses.ahead(E)
	E.glanceAt = t + rnd(1, 2)
	local D = Senses.data()
	local m = D.marks and D.marks[line.mark]
	local stops = (line.to or line.from or 8) > 0.05 -- from = 0, to = 0: a corner he only walks round
	local turned = stops and not (m and m[4] == nil) -- a mark without a look: he stands there as he came
	Senses.go(E, turned and line.cf or line.cf.Position + V3(0, 3, 0), line.speed or E.C.stroll, function(ok)
		if E.alive and E.state == "calm" then
			if stops then
				point(E, line, now())
			end
			if line.reach then
				Hub.reached(E.model, tostring(line.mark))
			end
		end
	end, stops)
end

-- ===== curious: he goes and looks what that was =====
local function curious(E, t)
	local c = E.check
	if not c then
		setState(E, "calm")
		return
	end
	if E.moving then
		Senses.free(E)
		return
	end
	if E.aimAt and not c.fixing then
		Senses.follow(E, E.aimAt, math.rad(40))
	end
	if t < c.goAt then
		return
	elseif not c.went then
		c.went = true
		local here = E.hrp.Position
		if c.lamp then -- he knows where the switch is
			local l = c.lamp
			local named = Senses.data().fix or {}
			local mark = named[l.id] or named[l.zone or ""] or l.fix
			local cf = mark and Senses.mark(mark) or Senses.mark("Fix_" .. l.id) or l.zone and Senses.mark("Fix_" .. l.zone)
			local under = cf or Senses.under(l.at) or c.at
			Senses.go(E, under, E.C.walk, function()
				if E.check ~= c then
					return
				end
				local look = cf and cf.LookVector or flat(E.hrp.Position - here)
				look = look.Magnitude > 0.1 and look.Unit or E.hrp.CFrame.LookVector
				c.until_, c.fixing = now() + 4, true -- his back to the room, his eyes on the lamp
				Senses.aim(E, cf and E.hrp.Position + look * 2 + V3(0, 1.6, 0) or l.at + look * 3)
				Senses.face(E, E.hrp.Position + look * 10)
			end, cf ~= nil)
			return
		end
		local d = flat(c.at - here)
		if d.Magnitude > 7 then
			local goal = Senses.ground(c.at - d.Unit * 4.5, 8) or c.at -- a few steps before it he stops
			Senses.go(E, inside(E, goal), E.C.walk, function()
				if E.check == c then
					c.until_ = now() + rnd(3, 4.5)
					E.lookUntil = 0
				end
			end)
		else
			c.until_ = t + rnd(2.4, 3.6)
		end
		E.lookUntil = 0
		return
	end
	c.until_ = c.until_ or t + 3
	if c.fixing then
		if t < c.until_ then
			return
		elseif not Stealth.fix(c.lamp) then
			E.eager = math.min(E.eager * 1.12, 1.5) -- somebody broke it
		end
		setState(E, "calm")
		return
	elseif t > c.until_ then
		E.eager = math.min(E.eager * 1.12, 1.5)
		bark(E, "calm", true)
		setState(E, "calm")
		return
	elseif t > (E.lookUntil or 0) then
		E.lookUntil = t + rnd(0.9, 1.5)
		local to = flat(c.at - E.hrp.Position)
		local base = CFrame.lookAt(Vector3.zero, to.Magnitude > 0.5 and to.Unit or E.hrp.CFrame.LookVector)
		lookOut(E, base, 1.3)
	end
end

-- ===== search: from where he lost you outward, places one cannot see from here first =====
local function nextPlace(E)
	local base = E.lastKnown or E.hrp.Position
	local eye = E.hrp.Position + V3(0, 1.4, 0)
	local run = E.lastVel and flat(E.lastVel) or Vector3.zero
	local best, bestScore
	for i = 1, 12 do
		local a = i * math.pi / 6 + rnd(-0.2, 0.2)
		local r = ({ 5, 9, 14, 19 })[math.random(1, 4)]
		local d = V3(math.cos(a), 0, math.sin(a))
		local s = Senses.ground(base + d * r + run * 0.4, 6)
		if s and allowed(E, s) and Senses.room(s) then
			local score = r * 0.4 + (s - E.hrp.Position).Magnitude * 0.25 - (Senses.clear(eye, s) and 0 or 9)
			for _, p in ipairs(E.looked) do
				score += (p - s).Magnitude < 8 and 12 or 0
			end
			for _, o in pairs(men) do
				if o ~= E and o.alive and o.moving and (o.moveGoal - s).Magnitude < 9 then
					score += 14
				end
			end
			if not bestScore or score < bestScore then
				best, bestScore = s, score
			end
		end
	end
	if best then
		table.insert(E.looked, best)
	end
	return best
end
local function search(E, t)
	if t > E.searchUntil and not E.moving then
		E.eager = math.min(E.eager * 1.5, 1.6) -- from now on he notices faster
		bark(E, "quit", true)
		setState(E, "calm")
		return
	end
	if E.heardAt > E.stateAt and t - E.heardAt < 0.3 then -- there!
		E.lastKnown = E.heard
		E.searchUntil = math.max(E.searchUntil, t + 7)
		Senses.stop(E)
		Senses.aim(E, E.heard + V3(0, 1.4, 0))
		Senses.face(E, E.heard)
		E.searchLook = t + 1.1
		table.clear(E.looked)
	end
	if E.moving then
		Senses.free(E)
		return
	end
	if E.aimAt then
		Senses.follow(E, E.aimAt, math.rad(40))
	end
	if t > E.searchLook then
		E.searchLook = t + rnd(1.0, 1.9)
		E.turns = (E.turns or 0) + 1
		if E.turns % 3 == 0 or #E.looked == 0 then
			local s = E.post == nil and nextPlace(E)
			if s then
				if math.random() < 0.3 then
					bark(E, "search")
				end
				Senses.go(E, s, E.C.walk)
				return
			end
		end
		lookOut(E, E.hrp.CFrame.Rotation, 1.7)
	end
end

-- ===== fighting =====
local searchedAt = -9
local function hunters()
	local n = 0
	for _, o in pairs(men) do
		if o.alive and o.hunting then
			n += 1
		end
	end
	return n
end
local function squad()
	local n = 0
	for _, o in pairs(men) do
		if o.alive and o.state == "combat" then
			n += 1
		end
	end
	return n
end
local function strafe(E, threat, t) -- nothing to hide behind: he never stands still for long, he walks sideways and keeps shooting, or goes down on one knee
	local C, here = E.C, E.hrp.Position
	local dist = (threat - here).Magnitude
	if not E.crouch and dist > 15 and E.visible and t - E.hurtAt > 1 and math.random() < C.knee[1] and seesLow(E) then
		crouch(E, true)
		E.fireAfter = math.max(E.fireAfter, t + 0.45)
		E.nextMove = t + rnd(1.8, 3.4)
		return
	end
	crouch(E, false)
	local away = flat(here - threat)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.xAxis
	E.sideways = math.random() < 0.65 and -(E.sideways or 1) or (E.sideways or 1)
	local close, far = dist < C.keep + 2, dist > C.like * 1.8
	for i = 1, 2 do
		local k = i == 1 and E.sideways or -E.sideways
		local s = Senses.ground(here + away:Cross(Vector3.yAxis) * k * rnd(3, 6) + (close and away * 4 or far and away * -5 or Vector3.zero), 3)
		if s and allowed(E, s) and Senses.room(s) then
			Senses.go(E, s, pace(E, s, threat))
			break
		end
	end
	E.nextMove = t + rnd(1.4, 2.6)
end
local function lost(E, threat, t) -- first the gun stays on the corner, then he goes and looks
	local C, gone = E.C, t - E.lastSeen
	if E.visible or gone <= E.patience or E.reloading then
		return false
	end
	if not E.hunting then
		if hunters() >= 2 and gone < C.forget + 6 then
			E.patience = gone + rnd(1, 2)
			return false
		end
		E.hunting, E.cover = true, nil
		crouch(E, false)
		hide(E, false)
		local far = (threat - E.hrp.Position).Magnitude
		local goal = inside(E, threat)
		local function there()
			E.hunting = false
			if E.alive and E.state == "combat" and not E.visible then
				setState(E, "search")
			end
		end
		if far > 45 then -- a long way: he runs until he is near, the last part he walks with the gun up
			local s = Senses.ground(goal + flat(E.hrp.Position - goal).Unit * 24, 9)
			Senses.go(E, s and allowed(E, s) and s or goal, C.run, function()
				if E.alive and E.state == "combat" and not E.visible and E.hunting then
					Senses.go(E, goal, C.walk, there)
				end
			end)
		else
			Senses.go(E, goal, C.walk, there)
		end
	elseif gone > C.forget + 4 and not E.moving then
		setState(E, "search")
	end
	return true
end
local STYLE = {}
function STYLE.cover(E, threat, tHead, t)
	local C, here = E.C, E.hrp.Position
	if lost(E, threat, t) then
		return
	end
	if E.moving then
		-- walking toward him and he is in sight and close: stop, hold distance
		if E.visible and not E.running and (threat - here).Magnitude < C.keep and (E.moveGoal - threat).Magnitude < (here - threat).Magnitude then
			Senses.stop(E)
			E.hunting = false
		end
		return
	end
	E.hunting = false

	local c = E.cover
	local inCover = c and ((here - c.at).Magnitude < 2.2 or c.peek and (here - c.peek).Magnitude < 2.2)
	local hot = t - E.hurtAt < 1.2 or t - (E.nearMissAt or -9) < 0.6
	-- a place to fight from: at once when he is shot at in the open, or when this one is used up or does not hide him any more
	local open = not inCover and (hot or E.reloading or t >= E.nextMove)
	local bad = inCover and (c.used >= c.limit and not E.hiding or E.hiding and E.visible and t - E.hidAt > 0.5)
	if (open or bad) and t >= (E.lookAgain or 0) and t - searchedAt > 0.05 then -- one after the other, every search costs up to 300 rays
		searchedAt = t
		local flank = squad() > 1 and math.random() < (C.restless and 0.7 or 0.5) and not E.post
		local cov = findCover(E, tHead, flank, C.restless and 1 or nil)
		E.lookAgain = t + 0.7
		E.cover = cov
		crouch(E, false)
		if cov then
			local far = (cov.at - here).Magnitude > 7
			if flank and far then
				bark(E, "around")
			end
			E.nextMove = t + rnd(5, 9)
			E.arrives = true
			hide(E, false)
			Senses.go(E, cov.at, (far or hot) and C.run or pace(E, cov.at, threat))
		else
			hide(E, false)
			strafe(E, threat, t)
		end
		return
	end
	if not inCover then
		if E.visible and (threat - here).Magnitude < C.keep - 2 then
			strafe(E, threat, t)
		end
		return
	end

	-- behind it: hide, come out and shoot, hide again
	if E.arrives then
		E.arrives = false
		hide(E, true)
		E.hideUntil = t + rnd(0.4, 1.1)
	end
	if E.hiding then
		if c.low and not E.crouch then
			crouch(E, true)
		end
		if not E.reloading and t > E.hideUntil then
			hide(E, false)
			c.used += 1
			E.outUntil = t + rnd(3, 5.5)
			if c.low then
				if not (c.knee and math.random() < 0.6) then -- over a low edge he shoots from the knee, or he stands up
					crouch(E, false)
				end
			else
				local low = math.random() < C.knee[2]
				Senses.go(E, c.peek, pace(E, c.peek, threat), function()
					if low and E.alive and E.state == "combat" and not E.hiding and seesLow(E) then -- now and then round the corner on one knee
						crouch(E, true)
						E.fireAfter = math.max(E.fireAfter, now() + 0.4)
					end
				end)
			end
		end
	elseif E.reloading or t > E.outUntil or hot and math.random() < 0.25 or not E.visible and t - E.lastSeen > 1.6 and math.random() < 0.2 then
		hide(E, true)
		E.hideUntil = t + rnd(0.5, 1.2) * (E.hum.Health < 45 and 1.8 or 1)
		if c.low then
			crouch(E, true)
		else
			crouch(E, false)
			Senses.go(E, c.at, pace(E, c.at, threat))
		end
	end
end
-- the big man: he does not hide. He walks to where he can see behind your cover, stops, shoots, pumps, walks on
function STYLE.walker(E, threat, tHead, t)
	local C, here = E.C, E.hrp.Position
	local dist = (threat - here).Magnitude
	if not E.pushed then
		E.pushed = true
		bark(E, "push", true)
	end
	if E.reloading then -- the only time he stands or gives way
		if E.moving and not E.backing then
			Senses.stop(E)
		end
		if not E.moving and dist < 10 and not E.backing then
			local s = Senses.ground(here + flat(here - threat).Unit * 4, 3)
			if s and allowed(E, s) and Senses.room(s) then
				E.backing = true
				Senses.go(E, s, C.back * 0.7)
			end
		end
		return
	end
	E.backing = false
	if E.visible then
		if E.moving then
			if dist < C.like or t > (E.walkUntil or 0) then -- some steps, then he stands for a shot or two
				Senses.stop(E)
				E.standUntil = t + rnd(1.4, 2.4)
			end
		elseif t >= (E.standUntil or 0) then
			local goal = dist > C.like + 2 and Senses.ground(threat + flat(here - threat).Unit * (C.like - 1), 6)
			if goal then
				E.walkUntil = t + rnd(1.6, 2.8)
				Senses.go(E, inside(E, goal), C.walk)
			else
				E.standUntil = t + rnd(1.4, 2.4)
			end
		end
		return
	end
	if t - E.lastSeen < 1.0 or E.moving then
		return
	end
	if t - E.lastSeen > C.forget + 6 then
		setState(E, "search")
		return
	end
	-- round your cover: a place eight to twelve studs from where you were, from which he can see that spot
	local best, bestScore
	local a0 = math.atan2(here.Z - threat.Z, here.X - threat.X)
	for i = 0, 11 do
		local a = a0 + (i % 2 == 0 and 1 or -1) * math.ceil(i / 2) * math.pi / 6
		for _, r in ipairs({ 9, 6 }) do
			local s = Senses.ground(threat + V3(math.cos(a), 0, math.sin(a)) * r, 6)
			if s and allowed(E, s) and Senses.room(s) and Senses.clear(s + V3(0, 1.4, 0), threat + V3(0, -1, 0)) then
				local score = (s - here).Magnitude + math.ceil(i / 2) * 1.5
				if not bestScore or score < bestScore then
					best, bestScore = s, score
				end
			end
		end
	end
	Senses.go(E, best or inside(E, threat), C.walk, function()
		if E.alive and E.state == "combat" and not E.visible then
			E.lastKnown = E.lastKnown and E.lastKnown + V3(rnd(-6, 6), 0, rnd(-6, 6))
		end
	end)
end

-- a list of marks, or cover he finds himself: the next place that is not the last one
local function place(E, threat, hidden)
	local best, bestScore
	for _, name in ipairs(E.places or {}) do
		local cf = Senses.mark(name)
		if cf and name ~= E.placeWas then
			local s = cf.Position + V3(0, 3, 0)
			local d = (s - threat).Magnitude
			local open = Senses.clear(s + V3(0, 1.4, 0), threat + V3(0, 1, 0))
			local score = math.abs(d - E.C.like) * 0.3 + rnd(0, 8) + ((hidden and open or not hidden and not open) and 12 or 0) + (d < 7 and 20 or 0)
			if not bestScore or score < bestScore then
				best, bestScore, E.placeNext = s, score, name
			end
		end
	end
	if best then
		E.placeWas = E.placeNext
		return { at = best, named = true, used = 0, limit = 1 }
	end
	return findCover(E, threat, true, 1)
end
-- The bodyguard in a room with lamps (data.men[WHO].lamps): he never steps into their light. Out of the dark he comes from behind, his watch glows for 0.8 s, then the blow. Whoever steps into the light, or turns round and hits him, is rid of him for the moment.
-- A lamp that burns he puts out when you are more than 20 studs away from it: 3 s at the edge of its light. When all of them burn there is no dark left: then he shoots like everybody and dies like everybody
local function lampsOf(E)
	if E.lampList == nil and E.lampIds then
		E.lampList = {}
		for _, l in ipairs(Senses.lamps()) do
			if table.find(E.lampIds, l.id) then
				table.insert(E.lampList, l)
			end
		end
	end
	return E.lampList
end
local function darkPlace(E, you, look, near_, far) -- a dark place where you do not see him
	local here = E.hrp.Position
	local best, bestScore
	local boxes_ = E.area and area(E.area)
	for i = 1, boxes_ and 24 or 16 do
		local p
		if i > 16 then -- anywhere in his room
			local b = boxes_[math.random(1, #boxes_)]
			p = b.cf * V3(rnd(1.6 - b.half.X, b.half.X - 1.6), 0, rnd(1.6 - b.half.Z, b.half.Z - 1.6))
			p = V3(p.X, here.Y, p.Z)
		else
			local a = i * math.pi / 8 + rnd(-0.2, 0.2)
			p = you + V3(math.cos(a), 0, math.sin(a)) * rnd(near_, far)
		end
		local s = Senses.ground(p, 5)
		if s and allowed(E, s) and Senses.lit(s) < 0.3 and Senses.room(s) then
			local d = flat(s - you)
			local score = (s - here).Magnitude * 0.12 + rnd(0, 5) + (Senses.clear(s + V3(0, 1.4, 0), you) and 7 or 0) + (d.Magnitude > 0.1 and 5 * math.max(0, d.Unit:Dot(look)) or 0) + (d.Magnitude < 9 and 12 or 0)
			if Senses.lit(here:Lerp(s, 0.5)) > 0.4 then
				score += 6
			end
			if not bestScore or score < bestScore then
				best, bestScore = s, score
			end
		end
	end
	return best
end
local function breakOff(E) -- away from you, now
	set(E, "StrikeAt", nil)
	set(E, "Tell", nil)
	E.dusk = nil
	Senses.stop(E)
end
local function inDark(E, threat, t) -- true = he lives in the dark now, this is all he does
	local lamps = lampsOf(E)
	if not lamps or #lamps == 0 then
		return false
	end
	local map, on, good = Senses.map(), {}, 0
	for _, l in ipairs(lamps) do
		if Senses.burns(l, map) then
			table.insert(on, l)
		end
		good += map:GetAttribute("F_broke_" .. l.id) and 0 or 1
	end
	if #on > 0 and #on >= good then
		if not E.bare then
			breakOff(E)
			E.bare, E.hush = true, nil
			set(E, "Silent", nil)
			hide(E, false)
			crouch(E, false)
			Stealth.tell("boss:" .. (E.who or E.kind) .. ":light")
		end
		return false
	end
	E.bare = nil
	local C, y, here = E.C, Senses.you(), E.hrp.Position
	local you = y and y.at or threat
	local look = y and flat(y.root.CFrame.LookVector) or V3(0, 0, -1)
	look = look.Magnitude > 0.1 and look.Unit or V3(0, 0, -1)
	local dist = flat(you - here).Magnitude
	local lit = y and y.lit > 0.45 -- in the light nobody touches you
	local d = E.dusk
	if not d then
		d = { step = "wait", at = t + rnd(1.4, 2.8) * (E.phase and E.phase > 1 and 0.6 or 1) }
		E.dusk, E.hush = d, true
		set(E, "Silent", true) -- one does not hear him walk
		hide(E, true)
		crouch(E, false)
	end
	if d.step == "lamp" then
		if not Senses.burns(d.lamp, map) or E.visible and dist < 9 or t - E.hurtAt < 0.3 then
			crouch(E, false)
			breakOff(E)
		elseif not E.moving then
			if not d.till then
				d.till = t + 3
				Senses.aim(E, d.lamp.at)
				Senses.face(E, d.lamp.at)
				crouch(E, true)
			elseif t > d.till then
				if d.lamp.flag then
					Stealth.flag(d.lamp.flag, false)
				elseif d.lamp.zone then
					Stealth.flag("dark_" .. d.lamp.zone, true)
				end
				crouch(E, false)
				E.dusk = nil
			end
		end
	elseif d.step == "wait" then
		local caught = Senses.lit(here) > 0.45 or E.visible and dist < 9 or t - E.hurtAt < 0.4
		if not d.placed or caught and t > (E.lookAgain or 0) then -- a light falls on him, or you are too close
			E.lookAgain, d.placed = t + 0.6, true
			local s = darkPlace(E, you, look, 13, 26)
			if s then
				Senses.go(E, s, C.run)
			end
		elseif E.moving then
			return true
		elseif t > d.at then
			local best, far
			if (E.lampAt or 0) < t then
				for _, l in ipairs(on) do
					local n = flat(l.at - you).Magnitude
					if n > 20 and (not far or n > far) then
						best, far = l, n
					end
				end
			end
			if best then -- on the side of the lamp that is away from you, just outside of its light
				local s = Senses.ground(V3(best.at.X, here.Y, best.at.Z) + flat(best.at - you).Unit * ((best.lit or 8) + 1.2), 5)
				E.lampAt = t + 7
				s = s and inside(E, s)
				if s and Senses.room(s) then
					d.step, d.lamp = "lamp", best
					Senses.go(E, s, C.run)
					return true
				end
			end
			if y and not lit then
				d.step, d.till, d.at = "come", t + 5, 0
			end
		end
	elseif d.step == "come" then -- round behind you
		if not y or lit or t > d.till or t - E.hurtAt < 0.4 then
			breakOff(E)
		elseif dist < 7 and Senses.clear(here, you) then
			d.step, d.at, d.till = "blow", t + Moves.STRIKE.contact, t + Moves.STRIKE.contact + 0.12
			set(E, "StrikeAt", t)
			set(E, "Tell", true) -- whoever watches for it knows now
			gun(E, true)
			Senses.go(E, you + (here - you).Unit * 2.9, 9)
		elseif t > d.at then
			d.at = t + 0.3
			local behind_ = you - look * 4.5
			local s = Senses.ground(behind_, 4)
			if not s or Senses.lit(s) > 0.4 or not Senses.room(s) then
				s = Senses.ground(you + flat(here - you).Unit * 4.5, 4)
			end
			if s and Senses.lit(s) < 0.45 then
				Senses.go(E, inside(E, s), C.run)
			else
				breakOff(E)
			end
		end
	else -- the blow
		if t < d.at then
			Senses.face(E, you)
			if lit or t - E.hurtAt < 0.2 then
				breakOff(E)
			elseif t > (d.step2 or 0) and dist > 3.4 then
				d.step2 = t + 0.2
				Senses.go(E, you + flat(here - you).Unit * 2.9, 9)
			end
		elseif not d.done then
			d.done = true
			set(E, "Tell", nil)
			if y and not lit and dist < 5.6 and Senses.clear(here, you) then
				Vitals.hurt(y.plr, C.blow * (1 - MERCY.damage * falls()), here, "fist")
				Senses.count.hits += 1
			end
		elseif t > d.till then
			E.dusk = nil -- gone again, before you have turned round
			set(E, "Tell", nil)
		end
	end
	return true
end
-- the bodyguard: one short burst from here, the next one from somewhere else. Wounded he is gone for a while, and comes from close by
function STYLE.runner(E, threat, tHead, t)
	local C, here = E.C, E.hrp.Position
	if inDark(E, threat, t) then
		return
	end
	if E.gone then -- second half: he waits where you do not see him, then he comes
		if E.moving then
			if E.visible and not E.running and (threat - here).Magnitude < 9 then
				Senses.stop(E)
			end
			return
		elseif not E.gone.there then
			E.gone.there, E.gone.at = true, t + rnd(2.2, 4.5)
			hide(E, true)
			return
		elseif t > E.gone.at - 1.2 and not E.gone.tell then
			E.gone.tell = true
			set(E, "Tell", true) -- 1.2 s before: whoever watches for it knows (light on his wrist, a floorboard)
			return
		elseif t > E.gone.at then
			E.gone = nil
			set(E, "Tell", nil)
			hide(E, false)
			local y = Senses.you()
			local at = y and y.at or threat
			local s = Senses.ground(at + flat(here - at).Unit * 10, 6)
			E.shots = C.miss
			Senses.go(E, s and inside(E, s) or here, C.run)
			E.nextMove = t + rnd(2.4, 3.6)
		end
		return
	end
	if lost(E, threat, t) or E.moving then
		return
	end
	local hot = t - E.hurtAt < 0.6
	if t >= E.nextMove or hot or E.reloading and not E.hiding then
		if t < (E.lookAgain or 0) or t - searchedAt < 0.05 then
			return
		end
		searchedAt, E.lookAgain = t, t + 0.5
		crouch(E, false)
		local vanish = (E.phase or 1) > 1 and math.random() < 0.55
		local c = place(E, tHead, vanish or E.reloading)
		if c then
			E.cover = c
			hide(E, false)
			if vanish then
				E.gone = {}
			end
			Senses.go(E, c.peek and not vanish and not E.reloading and c.peek or c.at, C.run)
			E.nextMove = t + rnd(1.6, 2.8)
		else
			strafe(E, threat, t)
			E.nextMove = t + rnd(1.0, 1.8)
		end
		return
	end
	if E.reloading and E.cover and E.cover.low then
		crouch(E, true)
	elseif E.crouch and not E.reloading then
		crouch(E, false)
	end
end
-- The boss: an old man in his own room. He does not run after you. Hidden in the dark he taps three times with his ring: that is where he sits. 2.5 s after the third tap he stands up and shoots twice at the place where you were then.
-- After his seventh bullet he loads, slowly: that is your time. The second third of him goes faster. For the last one he comes out to `last` and walks at you until he has nothing left
local function atPlace(E, t, at) -- a bullet to where you were. It only finds you if you are still there
	local y = Senses.you()
	Senses.aim(E, at + V3(0, 0.4, 0))
	E.lastKnown = at
	local there = y and flat(y.at - at).Magnitude < 2.8 and Senses.clear(Senses.eye(E), y.chest)
	E.sure = 1.35
	fire(E, t, not there)
	E.sure = nil
end
function STYLE.boss(E, threat, tHead, t)
	local C, here = E.C, E.hrp.Position
	local y = Senses.you()
	if not E.began then
		E.began = true
		if C.dark then
			Stealth.flag("dark_" .. C.dark, true)
		end
	end
	if E.phase >= 3 then -- in the open: he walks at you, one bullet after the other
		if not E.out then
			E.beat, E.out, E.hush = nil, {}, nil
			crouch(E, false)
			hide(E, false)
			local cf = C.last and Senses.mark(C.last)
			if cf and flat(cf.Position - here).Magnitude > 6 then
				Senses.go(E, cf, C.run, function()
					E.out.there = true
				end)
				return
			end
			E.out.there = true
		end
		if not E.out.there then
			return
		elseif E.moving then
			if E.reloading or y and (y.at - here).Magnitude < 9 then
				Senses.stop(E)
			end
		elseif not E.reloading and t > E.nextMove and (threat - here).Magnitude > 11 then
			local s = Senses.ground(here + flat(threat - here).Unit * rnd(3, 5), 4)
			E.nextMove = t + rnd(0.5, 1.0)
			if s and allowed(E, s) then
				Senses.go(E, s, C.stroll)
			end
		end
		return
	end
	E.hush = true -- he does not shoot like the others
	if E.moving then
		return
	end
	local fast = E.phase > 1
	if y and E.visible and (y.at - here).Magnitude < 9 and not E.reloading and t > (E.closeAt or 0) then -- you stand in front of him: no more games
		E.closeAt = t + 1.1
		crouch(E, false)
		if E.hiding then
			hide(E, false)
			E.closeAt = t + 0.5
		elseif E.ammo > 0 then
			atPlace(E, t, y.at)
		else
			reload(E, t)
		end
		return
	end
	if E.reloading then
		if not E.hiding then
			hide(E, true)
			crouch(E, true)
		end
		return
	end
	local b = E.beat
	if not b then -- he has just sat down here
		b = { step = 0, at = t + (fast and rnd(0.7, 1.3) or rnd(1.2, 2.2)) }
		E.beat = b
		hide(E, true)
		crouch(E, true)
		if E.ammo < 2 then
			reload(E, t)
		end
	end
	if t < b.at then
		return
	end
	if b.step < 3 then -- tap, tap, tap
		b.step += 1
		b.at = t + 0.62
		E.model:SetAttribute("Tap", b.step)
		E.model:SetAttribute("TapAt", t)
		if b.step == 3 then
			b.where = y and y.at or E.lastKnown or threat
			b.at = t + (fast and 1.6 or 2.15)
		end
	elseif b.step == 3 then -- up
		b.step, b.at = 4, t + 0.35
		crouch(E, false)
		hide(E, false)
		Senses.aim(E, b.where)
		Senses.face(E, b.where)
	elseif b.step < 6 then
		b.step += 1
		b.at = t + (b.step == 6 and 0.55 or 0.45)
		if E.ammo > 0 then
			atPlace(E, t, b.where)
		end
	else -- somewhere else
		E.beat = nil
		hide(E, true)
		crouch(E, false)
		local c = place(E, tHead, not fast)
		if c then
			E.cover = c
			Senses.go(E, c.at, fast and C.run or C.walk)
		end
	end
end
local function combat(E, t)
	if not E.visible and t - E.heardAt < 0.3 then
		E.lastKnown = E.heard
	end
	local threat = E.lastKnown or E.hrp.Position
	local y = E.visible and Senses.you()
	local tHead = y and y.chest + V3(0, 0.6, 0) or threat + V3(0, 1.2, 0)
	if E.beat and E.beat.where then -- the boss shoots at where you were
		threat = E.beat.where
	elseif not (E.dusk and E.dusk.till and E.dusk.lamp) then
		Senses.aim(E, tHead)
	end
	-- running, or walking to where he lost you: he looks where he goes. Else he faces you
	if E.moving and (E.running or E.hunting and not E.visible) then
		Senses.free(E)
	else
		Senses.follow(E, threat, math.rad(26))
	end
	if E.callAt and t >= E.callAt then -- he had the time to call the others
		E.callAt = nil
		if t - E.lastSeen < 2 then -- only who has seen you with his own eyes: who was only told does not tell it back
			bark(E, "alarm")
			if E.group then
				Stealth.alarm(true, E.group, threat)
			end
			near(E, threat, 65)
		end
	elseif E.visible and t - (E.toldAt or -9) > 4 and not E.callAt and E.group then
		E.toldAt = t
		Stealth.alarm(true, E.group, threat)
	end
	if E.C.scared and not E.fleeing and E.shots > 0 and (E.hum.Health < 50 or t - E.stateAt > 14) then
		order(E, "flee", E.C.exit)
		return
	end
	if E.seated or E.model:GetAttribute("Seat") then
		return -- he sits in a car: he only shoots
	end
	STYLE[E.C.style](E, threat, tHead, t)
end

-- ===== he has had enough =====
local function flee(E, t)
	local f = E.fleeing
	if not f then
		setState(E, "calm")
		return
	end
	local you = Senses.you()
	local from = you and you.at or E.lastKnown or E.hrp.Position + E.hrp.CFrame.LookVector * 10
	if f.step == 1 then -- backwards, the gun still on you
		Senses.aim(E, from + V3(0, 0.6, 0))
		Senses.follow(E, from, math.rad(20))
		if E.visible and f.shots > 0 and t > f.shotAt then
			f.shots -= 1
			f.shotAt = t + rnd(0.5, 0.9)
			E.wild = true
			if E.ammo > 0 then
				fire(E, t)
			end
			E.wild = nil
		end
		if not E.moving and t > f.at then
			f.step = 2
			gun(E, false)
			for _, p in ipairs(E.model:GetChildren()) do -- from here on nobody shoots him in the back
				if p:IsA("BasePart") then
					p.CanQuery = false
				end
			end
			E.model:SetAttribute("NoGrab", true)
			Hub.reached(E.model, (E.who and string.upper(string.sub(E.who, 1, 1)) .. string.lower(string.sub(E.who, 2)) or "Man") .. "Turns")
			local cf = Senses.mark(f.to)
			Senses.go(E, cf and cf.Position + V3(0, 3, 0) or E.home, E.C.run + 1, function()
				if E.alive then
					f.step = 3
					Hub.reached(E.model, tostring(f.to))
				end
			end)
		end
	else
		Senses.free(E)
	end
end

-- ===== one thought, ten times a second =====
local function thing(E, t) -- the director wants a hole in something: a lamp, a lock, a window
	local w = E.shootAt
	Senses.aim(E, w.pos)
	Senses.follow(E, w.pos, math.rad(26))
	if t < w.at or not facing(E) then
		return
	end
	w.at, w.n = t + math.max(E.C.gap, 0.12), w.n - 1
	local origin = Senses.eye(E) + V3(0, -0.2, 0)
	local dir = (w.pos + V3(rnd(-0.3, 0.3), rnd(-0.3, 0.3), rnd(-0.3, 0.3)) - origin).Unit * 450
	local r = Senses.ray(origin, dir)
	remote:FireAllClients("shot", E.model, origin, r and r.Position or origin + dir, r and r.Normal, r and r.Instance)
	if w.n <= 0 then
		E.shootAt = nil
		gun(E, HUNTS[E.state] == true)
	end
end
local function think(E, dt)
	local t = now()
	if E.actEnd and t > E.actEnd then -- done with it: SoldierAnim has him again
		E.actEnd = nil
		E.model:SetAttribute("Act", nil)
	end
	if E.state == "beaten" then
		return
	end
	Senses.perceive(E, dt)
	if E.dazzled and t < E.dazzled then -- headlights in his face
		E.fireAfter = math.max(E.fireAfter, E.dazzled + 0.25)
		if E.burst > 0 then
			endBurst(E, t)
		end
		if E.blinked ~= E.dazzled then
			E.blinked = E.dazzled
			if has(E, "car") then
				bark(E, "car", true)
			end
		end
	end
	if E.mumbled and E.state ~= "calm" then -- he noticed something: he breaks off in the middle of it
		if t - E.mumbled < 5 and E.barkAt < E.mumbled then
			E.model:SetAttribute("BarkGroup", "hush")
			E.model:SetAttribute("BarkAt", t)
		end
		E.mumbled = nil
	end
	if E.shootAt then
		thing(E, t)
		return
	end
	if E.state == "combat" and (E.dazzled and t < E.dazzled or E.busy and E.lowTill and t < E.lowTill) then -- blind, or told to keep his head down: he stays where he is, also the big man
		Senses.stop(E)
		return
	end
	if E.lightMode == "dark" and t > (E.lightAt or 0) then -- he switches it on where it is dark
		E.lightAt = t + 0.8
		local lit = Senses.lit(E.hrp.Position + V3(0, 1, 0))
		E.darkFor = lit < 0.35 and (E.darkFor or 0) + 1 or 0
		if E.darkFor >= 2 or lit > 0.6 then
			Senses.light(E, E.darkFor >= 2)
		end
	end
	local s = E.state
	if s == "flee" then
		flee(E, t)
		return
	end
	local shot = E.heardKind == "shot" and t - E.heardAt < 0.3
	if not HUNTS[s] then
		if E.aware >= 1 then
			bark(E, "spot", true)
			setState(E, "alert")
		elseif shot and s ~= "search" then -- gunfire: he goes there, ready to fight
			E.lastKnown, E.lastSeen = E.heard, t - 4.5
			bark(E, "shots", true)
			setState(E, "combat")
			near(E, E.heard, 45)
		elseif s == "calm" and E.aware > 0.3 then
			setState(E, "suspicious")
		else
			local dead, at = Senses.body(E)
			if dead then
				bark(E, "body", true)
				Stealth.tell("found:" .. tostring(dead:GetAttribute("Who") or dead:GetAttribute("Group") or "body"))
				E.lastKnown = at
				E.eager = math.max(E.eager, 1.4)
				if s ~= "search" then
					setState(E, "search")
				end
				E.searchLook = t + 2.2
				table.insert(E.looked, at)
				Senses.aim(E, at)
				local d = flat(E.hrp.Position - at)
				Senses.go(E, inside(E, Senses.ground(at + (d.Magnitude > 0.1 and d.Unit or Vector3.xAxis) * 3, 8) or at), E.C.walk + 1)
				if E.group and Hub.alive(E.group) > 1 then -- a man alone only looks around, and hears better from now on
					task.delay(E.C.call + 1, function() -- if nobody stops him he tells it: they come and search there. Nobody knows where you are
						if E.alive and not E.held then
							Stealth.alarm(true, E.group, at)
						end
					end)
				end
			end
		end
	else
		Senses.body(E) -- he sees who falls beside him, later he does not find him again
	end

	s = E.state
	if s == "calm" then
		calm(E, t)
	elseif s == "suspicious" then
		if E.lastKnown then
			Senses.aim(E, E.lastKnown + V3(0, 1.2, 0))
			Senses.follow(E, E.lastKnown, math.rad(45))
		end
		if E.aware <= 0.05 then
			Senses.free(E)
			if t - E.stateAt > 3 and math.random() < 0.6 then
				bark(E, "calm")
			end
			setState(E, "calm")
		elseif t - E.stateAt > 2.4 and E.lastKnown and not E.asked and allowed(E, E.lastKnown) and not E.post then
			E.asked = true
			ghost(E, E.lastKnown, "steps")
		end
	elseif s == "curious" then
		curious(E, t)
	elseif s == "alert" then
		if E.lastKnown then
			Senses.aim(E, E.lastKnown + V3(0, 1.2, 0))
			Senses.follow(E, E.lastKnown, math.rad(26))
		end
		if t >= E.reactUntil then
			setState(E, "combat")
		end
	elseif s == "combat" then
		combat(E, t)
	elseif s == "search" then
		search(E, t)
	end
	Stealth.dress(E.model, HUNTS[E.state] and 1 or E.state == "search" and math.max(E.aware, 0.3) or E.aware)
end

local function health(E, v, most) -- set by the brain itself: nobody hit him
	E.setting = true
	if most then
		E.hum.MaxHealth = most
	end
	E.hum.Health = v
	E.lastHp, E.setting = E.hum.Health, nil
end
-- ===== orders of the director =====
local ORDERS = {}
local function clean(E) -- a new order ends the old one
	E.busy, E.still, E.quiet, E.lookAt, E.shootAt = nil, nil, nil, nil, nil
	if E.model:GetAttribute("Seat") then
		E.model:SetAttribute("Seat", nil)
	end
end
local function settle(E) -- calm, whatever he was doing. One who gave up stays like that
	if E.state ~= "beaten" then
		setState(E, "calm")
	end
end
local function walkTo(E, where, speed, after)
	local cf = Senses.mark(where)
	if not cf then
		warn("SoldierAI: no mark " .. tostring(where) .. " for " .. E.model.Name)
		return
	end
	local name = typeof(where) == "Instance" and where.Name or tostring(where)
	Senses.go(E, cf, speed, function(ok)
		if E.alive then
			E.home, E.homeLook = E.hrp.Position, CFrame.lookAt(E.hrp.Position, E.hrp.Position + cf.LookVector)
			Senses.aim(E, E.hrp.Position + cf.LookVector * 20 + V3(0, 1.2, 0))
			if after then
				after(ok, cf)
			end
			Hub.reached(E.model, name)
		end
	end, true)
end
function ORDERS.loop(E)
	clean(E)
	if HUNTS[E.state] or E.state == "search" then
		return
	end
	E.loop = E.loop or E.who and Senses.loop(E.who)
	setState(E, "calm")
	E.waitUntil = now() + 0.3
end
function ORDERS.guard(E, where)
	clean(E)
	E.loop = nil
	settle(E)
	E.waitUntil = now() + 1e6
	walkTo(E, where, E.C.stroll, function()
		E.waitUntil, E.still = 0, true
	end)
end
function ORDERS.stand(E, where) -- gets up. With a mark he goes there and stays
	if where then
		ORDERS.guard(E, where)
	else
		clean(E)
		E.model:SetAttribute("Pose", nil)
		E.still = true
	end
end
function ORDERS.walk(E, where, more)
	clean(E)
	settle(E)
	E.waitUntil, E.still = now() + 1e6, true
	Senses.ahead(E)
	walkTo(E, where, type(more) == "table" and more.speed or tonumber(more) or E.C.stroll, function()
		E.waitUntil = 0
	end)
end
function ORDERS.run(E, where, more)
	ORDERS.walk(E, where, more or E.C.run)
end
function ORDERS.search(E, where)
	clean(E)
	local cf = Senses.mark(where)
	E.lastKnown = cf and cf.Position + V3(0, 3, 0) or E.lastKnown or E.hrp.Position
	draw(E, true)
	setState(E, "search")
	E.searchUntil = now() + E.C.search + 12
	if cf then
		Senses.go(E, inside(E, E.lastKnown), E.C.walk)
	end
end
function ORDERS.attack(E, where)
	clean(E)
	local cf = where and Senses.mark(where)
	local y = Senses.you()
	E.lastKnown = cf and cf.Position + V3(0, 3, 0) or y and y.at or E.lastKnown
	E.lastSeen = now() - 2.5
	if E.state ~= "combat" then
		setState(E, "alert")
	end
end
ORDERS.alarm = ORDERS.attack
function ORDERS.arriveLoud(E, where) -- he comes because of a shot: where it was fired, else that mark
	local y = Senses.you()
	local at = y and y.plr:GetAttribute("ShotPos")
	ORDERS.attack(E, typeof(at) == "Vector3" and at or where)
end
function ORDERS.arriveQuiet(E, where)
	ORDERS.walk(E, where, 4.5)
end
local function bound(E) -- new borders: what he had in mind out there does not count any more
	E.cover, E.hunting, E.arrives = nil, false, false
	if E.moving and not allowed(E, E.moveGoal) then
		Senses.stop(E)
	end
	if not allowed(E, E.hrp.Position) then
		local back = inside(E, E.hrp.Position)
		Senses.go(E, back, HUNTS[E.state] and E.C.run or E.C.walk)
	end
end
local THINGS = { none = true, knife = true, phone = true, box = true, pistol = true, rifle = true, shotgun = true, light = true, lightpistol = true, bag = true, laptop = true, book = true, key = true }
function ORDERS.hold(E, where, more) -- a place to fight from, or (as ActorAI) what he has in his hand
	if THINGS[where] then
		E.model:SetAttribute("Hold", where ~= "none" and where or nil)
		return
	end
	local cf = Senses.mark(where)
	local r = type(more) == "table" and more.radius or tonumber(more) or 5
	if cf then
		E.post = { at = cf.Position + V3(0, 3, 0), r = r }
		E.home, E.homeLook, E.loop = E.post.at, CFrame.lookAt(E.post.at, E.post.at + cf.LookVector), nil
		bound(E)
	else
		E.post = nil
	end
end
function ORDERS.area(E, where)
	E.area = type(where) == "string" and where or nil
	bound(E)
end
function ORDERS.light(E, where, more)
	local v = where == nil and more or where
	E.lightMode = v
	if v ~= "dark" then
		Senses.light(E, v == true or v == "on")
	end
end
function ORDERS.calm(E)
	clean(E)
	E.aware, E.lastKnown = 0, nil
	Senses.stop(E)
	setState(E, "calm")
end
function ORDERS.stop(E)
	clean(E)
	Senses.stop(E)
	E.still = true
	E.home, E.homeLook = E.hrp.Position, E.hrp.CFrame
end
function ORDERS.look(E, where)
	if not where then
		E.lookAt = nil
	elseif where == "you" then
		E.lookAt = "you"
	else
		E.lookAt = function()
			local cf = type(where) ~= "string" and Senses.mark(where)
			local m = type(where) == "string" and Hub.first(where)
			local root = m and m:FindFirstChild("HumanoidRootPart")
			cf = cf or not root and Senses.mark(where)
			return root and root.Position + V3(0, 1.4, 0) or cf and cf.Position + V3(0, 3.5, 0) or nil
		end
	end
end
ORDERS.turn = ORDERS.look
function ORDERS.aim(E, where) -- the gun on somebody, nobody shoots (a talk that may go wrong)
	ORDERS.look(E, where)
	E.quiet = where and true or nil
	E.still = where and true or E.still
	draw(E, true)
	gun(E, where and true or false)
end
function ORDERS.shoot(E, where, more) -- some bullets into a thing: a lamp, a door
	local cf = Senses.mark(where)
	if cf then
		draw(E, true)
		gun(E, true)
		E.shootAt = { pos = cf.Position, n = math.min(tonumber(more) or 3, E.C.mag), at = now() + 0.45 }
	end
end
function ORDERS.down(E, where, more) -- keeps his head down for so many seconds, wherever he is
	local n = tonumber(where) or tonumber(more) or 8
	clean(E)
	Senses.stop(E)
	crouch(E, true)
	gun(E, false)
	E.still, E.busy = true, true
	local at = now() + n
	E.lowTill = at
	task.delay(n, function()
		if E.alive and E.lowTill == at and E.busy then
			clean(E)
			if E.state ~= "combat" then
				crouch(E, false)
			end
		end
	end)
end
function ORDERS.sit(E, where, more)
	clean(E)
	settle(E)
	E.waitUntil, E.still = now() + 1e6, true
	local name = typeof(where) == "Instance" and where.Name or where
	walkTo(E, where, type(more) == "table" and more.speed or E.C.stroll, function()
		if type(name) == "string" then
			E.model:SetAttribute("Seat", name)
		end
	end)
end
function ORDERS.place(E, where, more) -- at once, nobody sees it
	local cf = Senses.mark(where)
	if cf then
		clean(E)
		settle(E)
		E.hrp.CFrame = cf + V3(0, 3 * E.model:GetScale(), 0)
		Senses.stop(E) -- (his legs forget where they were going, seen from here)
		Senses.aim(E, E.hrp.Position + cf.LookVector * 20 + V3(0, 1.2, 0))
		Senses.face(E, E.aimAt)
		E.home, E.homeLook, E.still, E.waitUntil = E.hrp.Position, E.hrp.CFrame, true, 0
		E.lookUntil = now() + rnd(2, 4)
		if type(more) == "string" then
			E.model:SetAttribute("Pose", more)
		end
	end
end
function ORDERS.act(E, what, more) -- PeopleAnim plays it, then he is a man with a gun again
	local len = type(more) == "table" and more.len or tonumber(more)
	E.actEnd = what and now() + (len or 2) or nil
	E.model:SetAttribute("ActLen", len)
	E.model:SetAttribute("ActAt", now())
	E.model:SetAttribute("Act", what or nil)
end
function ORDERS.pose(E, what)
	E.model:SetAttribute("Pose", what or nil)
end
function ORDERS.mood(E, what)
	E.model:SetAttribute("Mood", what or nil)
end
function ORDERS.fire(E, where, more)
	local v = where == nil and more or where
	E.quiet = (v == false or v == "off") or nil
end
function ORDERS.flee(E, where)
	clean(E)
	local t = now()
	setState(E, "flee")
	draw(E, true)
	gun(E, true)
	bark(E, "flee", true)
	E.fleeing = { step = 1, shots = 2, shotAt = t + 0.4, at = t + 1.2, to = where or E.C.exit }
	local y = Senses.you()
	local d = flat(E.hrp.Position - (y and y.at or E.lastKnown or E.home))
	local s = Senses.ground(E.hrp.Position + (d.Magnitude > 0.1 and d.Unit or -E.hrp.CFrame.LookVector) * 8, 4)
	if s and Senses.room(s) then
		Senses.go(E, s, E.C.back)
	end
end
function ORDERS.leave(E, where, more)
	ORDERS.walk(E, where, more)
	E.leaving, E.busy = true, true -- nobody calls him back. Only when he sees you himself
end
function ORDERS.phase(E, where, more) -- after a fall: a phase that was won stays won
	local n = tonumber(where) or tonumber(more)
	local P = E.C.phases
	if n and P and E.phase then
		E.phase = math.clamp(math.floor(n), 1, #P + 1)
		E.floor = (P[E.phase] or 0) * E.C.health
		E.beat, E.dusk, E.out, E.hush = nil, nil, nil, nil
		local life = E.phase > 1 and P[E.phase - 1] or 1
		health(E, E.spare + life * E.C.health)
		E.model:SetAttribute("Life", life)
		E.model:SetAttribute("Phase", E.phase)
	end
end
function ORDERS.places(E, where, more)
	local list = type(where) == "table" and where or type(more) == "table" and more or type(where) == "string" and string.split(where, " ")
	E.places = list or nil
end
function ORDERS.draw(E, where, more)
	local v = where == nil and more or where
	E.belt = true
	draw(E, not (v == false or v == "off"))
	E.beltAt = now() + 1e6
end
local AFTER = { walk = true, run = true, sit = true, stand = true, guard = true, look = true, turn = true, act = true, pose = true, hold = true, mood = true, place = true, leave = true, stop = true, light = true }
function order(E, what, where, more)
	local f = ORDERS[what]
	if not f then
		warn("SoldierAI: no order " .. tostring(what))
	elseif E.alive and (E.state ~= "beaten" or AFTER[what]) and (E.state ~= "flee" or what == "stop") then
		f(E, where, more)
	end
end

-- ===== phases of a man who is more than one bullet =====
local function beaten(E)
	E.up, E.burst = false, 0
	endBurst(E, now())
	Senses.stop(E)
	E.state = "beaten"
	E.model:SetAttribute("State", "beaten")
	Hub.state(E.model, "beaten")
	crouch(E, false)
	gun(E, false)
	for _, p in ipairs(E.model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CollisionGroup = "Held" -- one walks over somebody who lies there
		end
	end
	E.model:SetAttribute("NoGrab", true)
	E.model:SetAttribute("Disarmed", true) -- the gun leaves his hand
	Senses.light(E, false)
	Stealth.dress(E.model, 0)
	Stealth.tell("beaten:" .. (E.who or E.kind))
end
local function nextPhase(E)
	local t = now()
	E.phase += 1
	E.floor = E.C.phases[E.phase] and E.C.phases[E.phase] * E.C.health or 0
	E.model:SetAttribute("Phase", E.phase)
	E.fireAfter, E.nextMove, E.gone, E.dusk = t + 1.4, t, nil, nil
	E.beat = E.C.style == "boss" and { step = 9, at = t + 0.25 } or nil -- not from here any more
	set(E, "Tell", nil)
	set(E, "StrikeAt", nil)
	E.safeUntil = t + 0.9 -- the bullet that ended the last phase ends nothing more
	Stealth.tell("boss:" .. (E.who or E.kind) .. ":" .. E.phase)
	if E.C.style == "runner" then
		bark(E, "hit", true)
		E.C.hit = { E.C.hit[1] + 0.05, E.C.hit[2] }
		if not E.C.beaten and E.phase > #E.C.phases then -- his last half: from here on he dies like everybody
			local life = math.max(1, E.hum.Health - SPARE)
			E.spare, E.floor = 0, nil
			health(E, life, E.C.health)
			E.model:SetAttribute("Floor", nil)
		end
	end
end

-- ===== birth =====
local spawned = setmetatable({}, { __mode = "k" })
local function hands(m, name) -- the gun into his right hand: the light model for men, or the old one
	local G = Moves.GUNS[name]
	local box, old = RS:FindFirstChild("MenGuns"), RS:FindFirstChild("Guns")
	local from = box and box:FindFirstChild(name)
	local light = from ~= nil
	from = from or old and old:FindFirstChild(G.old)
	if not from then
		warn("SoldierAI: there is no gun " .. name .. " for men")
		return
	end
	local g = from:Clone()
	for _, d in ipairs(g:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
	local body = g.PrimaryPart
	if not body then
		body = Instance.new("Part")
		body.Name, body.Size, body.Transparency, body.CFrame, body.Parent = "Handle", V3(0.1, 0.1, 0.1), 1, g:GetPivot(), g
		g.PrimaryPart = body
	end
	local big = m:GetScale() -- the big man is 1.12: so are his joints and his gun
	local function scaled(cf)
		return big == 1 and cf or CFrame.new(cf.Position * big) * cf.Rotation
	end
	g:ScaleTo(G.scale * big * g:GetScale())
	local arm = m:FindFirstChild("Right Arm")
	local J = Moves.pose({ aim = 0, twist = 0, pitch = 0, breath = 0 })
	local grip = Instance.new("Motor6D")
	grip.Name, grip.C0, grip.C1 = "Grip", scaled(J.gun), CFrame.new(light and Vector3.zero or G.at * G.scale * big)
	g.Name = "Gun"
	g:PivotTo(arm.CFrame * grip.C0 * grip.C1:Inverse() * body.CFrame:ToObjectSpace(g:GetPivot())) -- all of it into his hand, then the welds: they keep what they find
	g.Parent = m
	for _, p in ipairs(g:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
			if p ~= body then
				local w = Instance.new("WeldConstraint")
				w.Parent = p
				w.Part0, w.Part1 = body, p
			end
		end
	end
	grip.Parent = body
	grip.Part0, grip.Part1 = arm, body
	-- the server's own copy stands in the same straight pose the clients draw, else its old one shines through on the screen
	local torso, root = m:FindFirstChild("Torso"), m:FindFirstChild("HumanoidRootPart")
	for n, jt in pairs({ root = root:FindFirstChild("RootJoint"), neck = torso:FindFirstChild("Neck"), rs = torso:FindFirstChild("Right Shoulder"), ls = torso:FindFirstChild("Left Shoulder"), rh = torso:FindFirstChild("Right Hip"), lh = torso:FindFirstChild("Left Hip") }) do
		jt.C0, jt.C1 = scaled(J[n]), CFrame.identity
	end
end
local function fallen(E) -- the server only turns him into a still thing that nothing bumps into. How he falls is shown by SoldierAnim (attribute Dead)
	local m = E.model
	E.align.Enabled = false
	E.hum.PlatformStand = true
	E.hum.AutoRotate = false
	E.hrp.Anchored = true
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			p.CollisionGroup = "Held" -- a Humanoid makes its head and chest solid again: then the player slid off the body
		end
	end
	m:SetAttribute("Aim", false)
	m:SetAttribute("Aware", nil)
	m:SetAttribute("Dead", true)
	CollectionService:RemoveTag(m, "Watcher")
end
local turns, faces = {}, {} -- some models have three men (attribute Variants, names X, X_2, X_3): the next one every time, and after a fall everybody is the man he was
local function brother(people, body, who)
	local first = people and people:FindFirstChild(body)
	local n = first and first:GetAttribute("Variants")
	if type(n) ~= "number" or n < 2 then
		return body
	end
	local key = who and body .. "/" .. who
	local i = key and faces[key]
	if not i then
		i = (turns[body] or 0) % n + 1
		turns[body] = i
		if key then
			faces[key] = i
		end
	end
	local name = body .. "_" .. i
	return i > 1 and people:FindFirstChild(name) and name or body
end
local function spawnAt(sp)
	local kind = sp:GetAttribute("Enemy")
	if not KIND[kind] then
		return nil
	end
	local C = numbers(kind, sp)
	local who = sp:GetAttribute("Who")
	local people = RS:FindFirstChild("People")
	local body = C.model or who and people and people:FindFirstChild(who) and who or C.body
	if people and not people:FindFirstChild(body) and people:FindFirstChild("SOLDIER") then
		body = "SOLDIER" -- his own model is not in the game yet
	end
	body = brother(people, body, who)
	if not Moves.GUNS[C.gun] then
		warn("SoldierAI: no gun " .. tostring(C.gun))
		C.gun = "AKM"
	end
	local m = Walker.body(body, sp.CFrame * CFrame.new(0, -sp.Size.Y / 2, 0), nil, C.health)
	m.Name = kind
	local hum, hrp = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
	if m:GetScale() ~= 1 then -- the big man's middle is higher over his boots
		m:PivotTo((sp.CFrame + V3(0, 3 * m:GetScale() - sp.Size.Y / 2, 0)) * hrp.CFrame:ToObjectSpace(m:GetPivot()))
	end
	hum.AutoRotate, hum.WalkSpeed = true, C.stroll
	hands(m, C.gun)
	local phases = C.phases
	if phases then
		hum.MaxHealth = C.health + SPARE
		hum.Health = hum.MaxHealth
		m:SetAttribute("Floor", true) -- the client does not let him fall by its own sum
		m:SetAttribute("Life", 1)
		m:SetAttribute("Phase", 1)
	end
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Gun", C.gun)
	m:SetAttribute("State", "calm")
	m:SetAttribute("Aim", false)
	m:SetAttribute("NoGrab", C.noGrab)
	local voice = sp:GetAttribute("voice")
	if voice then
		m:SetAttribute("Voice", voice)
	end
	m.Parent = folder
	pcall(function()
		hrp:SetNetworkOwner(nil)
	end)

	local E = Senses.new(m, sp, C)
	E.kind, E.who, E.group = kind, who, sp:GetAttribute("Group")
	E.sent, E.said = {}, {}
	E.mumbleAt = now() + rnd(6, 25)
	E.blade = math.rad(C.blade)
	E.ammo, E.barkAt, E.fireAfter, E.shots, E.burst, E.nextShot, E.nextBurst, E.nextPin, E.nextMove = C.mag, -9, 0, 0, 0, 0, 0, 0, 0
	E.hideUntil, E.outUntil, E.hidAt, E.hurtAt, E.patience, E.hiding, E.reloading, E.li = 0, 0, 0, -9, rnd(C.patience), false, false, 0
	E.nextThink = now() + math.random() * 0.1
	C.stroll *= rnd(0.95, 1.06)
	E.area = C.area
	E.spare = phases and SPARE or 0
	E.phase, E.floor = phases and 1 or nil, phases and phases[1] * C.health or nil
	E.C.scared = sp:GetAttribute("scared")
	if C.post then
		E.post = { at = hrp.Position, r = C.post }
	end
	local D = Senses.data()
	local man = who and D.men and D.men[who]
	E.places, E.lampIds = man and man.places, man and man.lamps
	E.belt = sp:GetAttribute("belt") == true
	if E.belt then
		E.drawn = false
		set(E, "Drawn", false)
	end
	E.loop = who and Senses.loop(who)
	local round = sp:GetAttribute("Patrol")
	if not E.loop and type(round) == "string" then -- a folder beside him with parts 1, 2, 3, or names of marks
		local f = sp.Parent and sp.Parent:FindFirstChild(round)
		E.loop = {}
		if f then
			local parts = {}
			for _, p in ipairs(f:GetChildren()) do
				if p:IsA("BasePart") then
					table.insert(parts, p)
				end
			end
			table.sort(parts, function(a, b)
				return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
			end)
			for _, p in ipairs(parts) do
				table.insert(E.loop, { mark = p, from = p:GetAttribute("From") or 3, to = p:GetAttribute("To") or 8, ["do"] = p:GetAttribute("Do") })
			end
		else
			for name in string.gmatch(round, "%S+") do
				table.insert(E.loop, { mark = name, from = 3, to = 8 })
			end
		end
	end
	men[m] = E
	CollectionService:AddTag(m, "Watcher")
	local light = sp:GetAttribute("light")
	if light then
		order(E, "light", light)
	end

	E.lastHp = hum.Health
	hum.HealthChanged:Connect(function(hp)
		if E.setting then
			return
		end
		local was = E.lastHp
		E.lastHp = hp
		if not E.alive or hp >= was or m:GetAttribute("Killed") then -- killed from behind, without a sound: he tells nobody anything
			return
		end
		if E.state == "beaten" then -- nobody shoots an old man who has given up
			health(E, was)
			return
		end
		local t = now()
		if E.floor then
			local life = hp - E.spare
			if E.safeUntil and t < E.safeUntil then
				health(E, was)
				return
			end
			if life <= E.floor then
				health(E, E.spare + E.floor)
				m:SetAttribute("Life", math.max(0, E.floor / C.health))
				if E.phase > #C.phases and C.beaten then
					beaten(E)
					return
				end
				nextPhase(E)
			else
				m:SetAttribute("Life", life / C.health)
			end
		elseif phases then
			m:SetAttribute("Life", math.max(0, hp / C.health))
		end
		if hp <= 0 then
			task.delay(0.15, function() -- the engine forgets to say Died now and then (anchored, just born)
				if E.alive and hum.Health <= 0 then
					E.finish()
				end
			end)
			return -- this blow ends him: he learns nothing any more, a man who never saw you has not seen you
		end
		E.hurtAt = t
		local from = m:GetAttribute("HitFrom")
		if typeof(from) == "Vector3" then
			E.lastKnown = from
			if E.state ~= "combat" and E.state ~= "flee" then
				E.lastSeen = t - 1
				bark(E, "hit", true)
				setState(E, "combat")
			elseif math.random() < 0.35 then
				bark(E, "hit")
			end
		end
		-- a short pause in his fire. The big ones only when it adds up
		E.pain = (t - (E.painAt or -9) < 0.7 and E.pain or 0) + was - hp
		E.painAt = t
		if E.pain >= (C.tough or 1) then
			E.fireAfter = math.max(E.fireAfter, t + (C.tough and 0.8 or C.flinch))
			if C.tough then
				E.pain = 0
				if E.moving and not E.running then
					Senses.stop(E)
				end
			end
		end
	end)
	function E.finish()
		if not E.alive then
			return
		end
		endBurst(E, now())
		Senses.stop(E)
		E.alive = false
		men[m] = nil
		Senses.light(E, false)
		Senses.forget(E)
		Hub.gone(m, m:GetAttribute("Killed"))
		fallen(E)
		-- who sees it says so, and the last one stands alone
		local left = 0
		for _, o in pairs(men) do
			if o.alive and (o.group == E.group or not E.group) then
				left += 1
				if o.state == "combat" and (o.hrp.Position - hrp.Position).Magnitude < 60 and Senses.clear(Senses.eye(o), hrp.Position) then
					o.model:SetAttribute("BarkName", who and string.match(who, "^%a+$") and string.upper(string.sub(who, 1, 1)) .. string.lower(string.sub(who, 2)) or nil) -- M2_3 is no name
					bark(o, "down")
				end
			end
		end
		if left == 1 and E.group then
			for _, o in pairs(men) do
				if o.alive and o.group == E.group and o.state == "combat" and not o.said.alone then
					o.said.alone = true
					task.delay(2.5, bark, o, "alone", true)
				end
			end
		end
		if not workspace:GetAttribute("Mission") then -- in a mission they stay where they lie
			task.delay(20, function()
				if m.Parent then
					m:Destroy()
				end
			end)
		end
		local respawn = sp:GetAttribute("Respawn")
		if respawn and sp.Parent then
			task.delay(respawn, function()
				if sp.Parent then
					spawnAt(sp)
				end
			end)
		end
	end
	hum.Died:Connect(E.finish)
	m.Destroying:Connect(function() -- taken away for a retry
		if E.alive then
			endBurst(E, now())
			men[m] = nil
			Senses.forget(E)
		end
	end)
	Hub.add(m, sp, function(on) -- paused, or somebody has him by the neck (on), or had to let him go
		if on then
			E.held = true
			endBurst(E, now())
			E.align.Enabled = false
			if Hub.held(m) then
				Senses.stop(E)
				gun(E, false)
				Senses.light(E, false)
			end
			hrp.Anchored = true -- the client draws him against this root: it may not move under him
			return
		elseif not (E.alive and E.held) then
			return
		end
		local duel = m:GetAttribute("Duel") == true
		hrp.Anchored = duel
		pcall(function() -- anchoring forgot that he belongs to the server: else my phone would move him, because I stand next to him
			hrp:SetNetworkOwner(nil)
		end)
		if not E.way then
			hum:MoveTo(hrp.Position) -- he stands somewhere else now: not back to where he was grabbed
		end
		local wait = (m:GetAttribute("Stun") or 0) - now()
		if wait <= 0 then
			E.held = duel
			return
		end
		task.delay(wait, function() -- dazed for a moment, then he knows very well who that was
			if not E.alive or Hub.held(m) then
				return
			end
			E.held = false
			local y = Senses.you()
			if y then
				E.lastKnown, E.lastSeen, E.aware = y.at, now(), 1.2
				setState(E, "alert")
			end
		end)
	end, function(what, where, more)
		order(E, what, where, more)
	end)
	return m
end
for kind in pairs(KIND) do
	Hub.register(kind, spawnAt)
end
Hub.Died:Connect(function(m) -- the engine did not say Died for an anchored man: he is gone all the same
	local E = men[m]
	if E then
		E.finish()
	end
end)
Hub.Reached:Connect(function(m)
	local E = men[m]
	if E and E.leaving then
		task.defer(function()
			if m.Parent then
				m:Destroy() -- the hub forgets him by itself
			end
		end)
	end
end)

local function consider(d) -- test grounds: a part with the attribute Enemy. In a mission the director calls them
	if d:IsA("BasePart") and d:GetAttribute("Enemy") and KIND[d:GetAttribute("Enemy")] and not workspace:GetAttribute("Mission") and not spawned[d] then
		spawned[d] = true
		d.Transparency, d.CanCollide, d.CanQuery, d.Anchored = 1, false, false, true
		task.defer(spawnAt, d)
	end
end
for _, d in ipairs(workspace:GetDescendants()) do
	consider(d)
end
workspace.DescendantAdded:Connect(consider)

-- ===== the clock: thoughts one after the other, shots every frame =====
RunService.Heartbeat:Connect(function()
	if Hub.paused then
		return
	end
	debug.profilebegin("Men think")
	local t = now()
	local n = 0
	for _, E in pairs(men) do
		if E.alive and not E.held and E.model.Parent then
			if t >= E.nextThink and (n < 3 or t > E.nextThink + 0.1) then -- never all of them in the same frame, but nobody is forgotten
				n += 1
				local dt = math.min(t - (E.thoughtAt or t - 0.1), 0.4)
				E.thoughtAt = t
				E.nextThink = t + (E.state == "calm" and (E.visible or E.aware > 0) and 0.1 or E.state == "calm" and 0.13 or 0.1)
				local ok, err = xpcall(think, debug.traceback, E, dt)
				if not ok then
					warn("SoldierAI", err)
				end
			end
			if E.state == "combat" then
				shoot(E, t)
			elseif E.reloading then
				stepReload(E, t)
			end
		end
	end
	deal(t)
	debug.profileend()
end)

-- you are down: they stop, look, and one says it
local function won(plr)
	local best, near_
	local y = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	for _, E in pairs(men) do
		if E.alive and E.state == "combat" then
			E.lastSeen = -100
			setState(E, "search")
			E.searchUntil = now() + 3
			local d = y and (y.Position - E.hrp.Position).Magnitude or 0
			if not near_ or d < near_ then
				best, near_ = E, d
			end
		end
	end
	if best then
		bark(best, "won", true)
	end
end
Vitals.Down:Connect(won)
local function hook(plr)
	local function onChar(c)
		c:WaitForChild("Humanoid").Died:Connect(function()
			won(plr)
		end)
	end
	plr.CharacterAdded:Connect(onChar)
	if plr.Character then
		task.spawn(onChar, plr.Character)
	end
end
Players.PlayerAdded:Connect(hook)
for _, plr in ipairs(Players:GetPlayers()) do
	hook(plr)
end
