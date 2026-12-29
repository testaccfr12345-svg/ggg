-- THE HIT, Mission 5: the one film (the hand on the switch, 6 s) and the hands of this mission on the client: the swinging lamp, the bag he carries and throws, what his hand finds in a scene.
-- Everything here only shows. What counts is decided in M5.lua out of the flags of the map: carry (1 2 3), bagfloor ("n x y z"), swing swingstop (clock), silent, tapon, deal, lift ..
local Scenes = {}

Scenes.m5_switch = {
	cast = {
		BIGMAN = { at = "BIGMAN", pose = "stand", mood = "calm" },
		M5_6 = { at = "CorridorIn", body = "SOLDIER", pose = "guard" },
		M5_7 = { at = { "CorridorIn", 2.6, 0, 1.4 }, body = "SOLDIER", pose = "guard" },
	},
	after = { tool = "Desert Eagle" },
	-- 1. close and low: the lever, a very big hand comes in from the right
	{ "shot", { "BIGMAN", 3.1, 3.2, -1.2 }, { "BIGMAN", 0.2, 4.4, -1.9 }, lens = 44, hand = 0.05, move = { { "BIGMAN", 2.7, 3.3, -1.2 }, { "BIGMAN", 0.2, 4.2, -1.9 }, secs = 1.8 } },
	{ "act", "BIGMAN", "take", 0.8, late = 0.35 },
	{ "flag", "dark_house", true, late = 0.75 },
	{ "flag", "press", false, late = 0.8 },
	{ "wait", 1.8 },
	-- 2. wide, over the press: dark, he steps beside the lamp and pushes it with the flat hand
	{ "put", "BIGMAN", "BigLamp" },
	{ "shot", { "BigYou", -3.4, 3.2, 1.5 }, { "BigLamp", 0, 4.2, 0 }, lens = 60, hand = 0.12 },
	{ "act", "BIGMAN", "bang", 1.2, late = 0.35 },
	{ "run", function()
		Scenes.pushed = true -- the lamp of this film: it starts here, the real one a moment later with the server
	end, late = 0.75 },
	{ "wait", 2.2 },
	-- 3. over his shoulder: the light goes over the place where you stand. Nobody says a word
	{ "shot", { "BigLamp", 2.4, 5.2, 4.2 }, { "BigYou", 0, 3.6, 0 }, lens = 56, hand = 0.1 },
	{ "look", "BIGMAN", "BigYou" },
	{ "wait", 2 },
	{ "run", function()
		Scenes.pushed = nil
	end },
}

-- ===== the client half. M5.lua starts it once, it works only while Map_M5 stands in the world =====
function Scenes.hands(data)
	local RS, Players, RunService = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("RunService")
	local function need(name)
		return require(RS:WaitForChild(name))
	end
	local Clock, Places, Use, Held, Voice, Control, Lines, HudText = need("Clock"), need("Places"), need("Use"), need("Held"), need("Voice"), need("Control"), need("Lines"), need("HudText")
	if workspace:FindFirstChild("M5Hands") then -- somebody else has asked for this module a second time (a test): one pair of hands is enough
		return
	end
	local Rules = need("FightRules")
	for name, man in pairs(data.fists.man) do
		Rules.MAN[name] = Rules.MAN[name] or man
	end
	for name, mood in pairs(data.fists.mood) do
		Rules.MOOD[name] = Rules.MOOD[name] or mood
	end
	local player = Players.LocalPlayer
	local remote = RS:WaitForChild("Mission")
	local map, lamp, light, wide, far -- far = the cone and reach the map gave the light
	local handles, bells = {}, {}
	local bag, seen, hand -- the bag in his hand, on the floor, the invisible place in front of his eyes for things that have no place
	local flying = {}
	local room = Instance.new("Folder") -- not in the camera: a film clears what hangs there
	room.Name, room.Parent = "M5Hands", workspace
	local pace = false
	local belt -- his hands are empty in the van
	local quiet = false -- she is silent: three dots as long as it lasts
	local was = {}

	local function flag(name)
		return map ~= nil and map:GetAttribute("F_" .. name) or nil
	end
	local function event(name)
		remote:FireServer("event", name)
	end
	local function root()
		local c = player.Character
		return c and c:FindFirstChild("HumanoidRootPart")
	end
	local function box(name) -- one more bag, made like the ones in the store
		local from = map.Moving:FindFirstChild("Bag1")
		local m = from:Clone()
		for _, k in ipairs({ "Kind", "Id", "Flag" }) do
			m:SetAttribute(k, nil)
		end
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.LocalTransparencyModifier = true, false, false, false, false, 0
			end
		end
		m.Name = name
		return m
	end
	local function away(m)
		if m then
			m:Destroy()
		end
		return nil
	end
	local function fly(to) -- out of his hand into two arms: 0.45 s, a low arc
		if not bag then
			return
		end
		local b = box("BagFlies")
		b.Parent = workspace:FindFirstChild("Loose") or workspace
		table.insert(flying, { b = b, from = bag:GetPivot(), to = to, at = os.clock() })
	end
	local function chest(who)
		local m = Places.man(who)
		local t = m and (m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart"))
		return t and t.Position
	end
	local function within(who, reach)
		local r, at = root(), chest(who)
		return r ~= nil and at ~= nil and (at - r.Position).Magnitude < reach
	end

	local function prompts()
		local uses = map:FindFirstChild("Uses")
		local function at(name)
			return uses and uses:FindFirstChild(name)
		end
		local function add(id, o)
			if o.part or o.at then
				o.rank = o.rank or 14
				table.insert(handles, Use.add(id, o))
			end
		end
		-- the door drags: lifted it is silent, let go too early it scrapes
		add("m5lift", { part = at("lock"), verb = "LIFT", label = "THE DOOR", hold = 0.8, reach = 6, test = function()
			return flag("picked") and not flag("backdoor")
		end, cancel = function()
			event("scrape")
		end, press = function()
			event("lift")
		end })
		add("m5eight", { part = at("friday"), verb = "TAKE", label = "EIGHT ENVELOPES", reach = 7, test = function()
			return flag("eighton")
		end, press = function()
			event("eight")
		end })
		add("m5close", { part = at("book"), verb = "CLOSE", label = "HIS BOOK", reach = 6, test = function()
			return flag("closeon")
		end, press = function()
			event("closed")
		end })
		if at("sheet") == nil then -- a sheet of paper on the floor beside the press, until the map has one of its own
			local cf = Places.mark("PressLook")
			add("m5sheet", { at = cf and cf.Position + Vector3.new(0, 0.6, 0), verb = "READ", label = "A SHEET", reach = 7, test = function()
				return flag("press") and workspace:GetAttribute("Beat") == "press" and not Held.up() and not flag("sheet")
			end, press = function()
				Held.paper("sheet")
				event("sheet")
			end })
		end
		-- things without a place of their own: in front of his eyes
		add("m5tap", { part = hand, verb = "TAP TAP", reach = 8, cone = 180, rank = 26, free = true, test = function()
			return flag("tapon")
		end, press = function()
			Voice.stop("ELENA") -- at once, his hand is on the radio
			event("tap")
		end })
		add("m5put", { part = hand, verb = "PUT DOWN", label = "BAG", reach = 8, cone = 180, rank = 27, free = true, test = function()
			return flag("deal") and flag("carry")
		end, press = function()
			event("putdown")
		end })
		add("m5throw", { part = hand, verb = "THROW", label = "BAG", reach = 8, cone = 180, rank = 24, free = true, test = function()
			local beat = workspace:GetAttribute("Beat")
			return flag("carry") and (beat == "bigman" and within("BIGMAN", data.big.throw) or flag("yarddoor") and beat ~= "bigman" and within("ROSA", 17))
		end, press = function()
			local big = workspace:GetAttribute("Beat") == "bigman"
			local to = chest(big and "BIGMAN" or "ROSA")
			if to then
				fly(to)
				event(big and "throw" or "handover")
			end
		end })
		add("m5bag", { part = seen, verb = "TAKE", label = "BAG", reach = 7, cone = 60, rank = 16, test = function()
			return flag("bagfloor") and not flag("carry")
		end, press = function()
			event("bagup")
		end })
	end

	local function guns() -- one hand for the bag, one for the Desert Eagle: nothing else comes up
		local c = player.Character
		local tool = c and c:FindFirstChildOfClass("Tool")
		if flag("carry") and not (tool and tool.Name == "Desert Eagle") and Control.free("arms") and os.clock() - (was.handAt or -9) > 0.6 then
			was.handAt = os.clock()
			Control.hand("Desert Eagle")
		end
	end
	local function changed(name, v)
		if name == "carry" then
			bag = away(bag)
			if v then
				bag = box("BagInHand")
				bag.Parent = room
				if Control.free("arms") then
					Control.hand("Desert Eagle")
				end
			end
		elseif name == "silent" then
			if v and not quiet then
				quiet = true
				local c = Lines.word("captions", "silence") or {}
				Voice.play(c.line or "...", "radio", { who = "ELENA", name = c.title or "ELENA", words = c.line or "...", stay = 60, radio = true })
			elseif not v and quiet then
				quiet = false
				Voice.stop("ELENA")
			end
		elseif name == "photo" and v then
			Held.photo("photo5")
		elseif name == "photo" and Held.up() then
			Held.close()
		end
	end

	local function swing()
		local t, from, stop = Clock.now(), flag("swing"), flag("swingstop")
		if not from and Scenes.pushed then -- in the film
			Scenes.pushed = Scenes.pushed == true and t or Scenes.pushed
			from = Scenes.pushed
		end
		local a = data.lamp.angle(t, from, stop)
		if lamp.now ~= a then
			lamp.now = a
			lamp.model:PivotTo(data.lamp.turn(lamp.hook, lamp.push, a))
		end
		if light then
			local angle = from and data.lamp.CONE or wide
			if light.Angle ~= angle then
				light.Angle = angle
			end
		end
	end
	local WATCH = { "carry", "silent", "photo" }
	local function frame()
		if not map or not map.Parent then
			return
		end
		swing()
		local cam = workspace.CurrentCamera.CFrame
		local sits = workspace:GetAttribute("Beat") == "run" and workspace:GetAttribute("Phase") == "play"
		if sits ~= (belt ~= nil) then -- beside Rosa nothing is in his hands
			if belt then
				belt:free()
				belt = nil
			else
				belt = Control.take("talk", { "act", "arms" }, { tag = "m5van", stay = true })
				HudText.count("bags", false) -- counted
			end
		end
		hand.CFrame = cam * CFrame.new(0.5, -1.05, -3) -- under the middle: the word must not cover the man he aims at
		for _, name in ipairs(WATCH) do
			local v = flag(name)
			if was[name] ~= v then
				was[name] = v
				changed(name, v)
			end
		end
		local r = root()
		if bag then -- it hangs on his left arm and swings a little behind every step
			local v = r and (r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude or 0
			local s = math.min(1, v / 9)
			local t = os.clock() * 7.4
			local show = Control.free("camera")
			bag:PivotTo(cam * CFrame.new(-1.95, -2.5 + 0.05 * s * math.sin(t * 2), -2.5) * CFrame.Angles(0.05 * s * math.sin(t), 0.12, 0.04 * s * math.cos(t)))
			for _, p in ipairs(bag:GetDescendants()) do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = show and 0 or 1
				end
			end
			guns()
		end
		local slow = flag("carry") and data.pace or nil
		if slow or pace then
			Control.pace = slow
			pace = slow ~= nil
		end
		local down = flag("bagfloor")
		if was.floor ~= down then
			was.floor = down
			was.lies = away(was.lies)
			if down then
				local _, x, y, z = string.match(down, "^(%S+) (%S+) (%S+) (%S+)$")
				local at = Vector3.new(tonumber(x), tonumber(y), tonumber(z))
				was.lies = box("BagLies")
				was.lies:PivotTo(CFrame.new(at) * CFrame.Angles(0, 0.7, 0))
				was.lies.Parent = workspace:FindFirstChild("Loose") or workspace
				seen.CFrame = CFrame.new(at + Vector3.new(0, 0.9, 0))
			end
		end
		for i = #flying, 1, -1 do
			local f = flying[i]
			local u = (os.clock() - f.at) / 0.45
			if u >= 1 then
				f.b:Destroy()
				table.remove(flying, i)
			else
				f.b:PivotTo(CFrame.new(f.from.Position:Lerp(f.to, u) + Vector3.new(0, 5 * u * (1 - u), 0)) * f.from.Rotation * CFrame.Angles(u * 1.4, u * 0.6, 0))
			end
		end
	end
	local function invisible(name)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = name, true, false, false, false, 1, Vector3.new(0.2, 0.2, 0.2)
		p.Parent = room
		return p
	end
	local function leave()
		RunService:UnbindFromRenderStep("M5Hands")
		for _, h in ipairs(handles) do
			h.remove(h)
		end
		table.clear(handles)
		for _, b in ipairs(bells) do
			b:Disconnect()
		end
		table.clear(bells)
		bag = away(bag)
		was.lies = away(was.lies)
		hand, seen = away(hand), away(seen)
		for _, f in ipairs(flying) do
			f.b:Destroy()
		end
		table.clear(flying)
		if pace then
			Control.pace = nil
			pace = false
		end
		table.clear(was)
		if belt then
			belt:free()
			belt = nil
		end
		quiet, map, lamp, light = false, nil, nil, nil
	end
	local turn = 0
	local function come()
		leave()
		turn += 1
		local mine = turn
		if workspace:GetAttribute("MapReady") ~= "Map_M5" then
			return
		end
		local new = Places.whole("Map_M5", 40, function() -- the word MapReady may be here before the map itself: then none of his prompts would ever come
			return mine ~= turn
		end)
		if mine ~= turn or not new or new.Name ~= "Map_M5" then
			return
		end
		map = new
		lamp = data.lamp.of(new)
		if not lamp then
			warn("M5_Scenes: the map has no lamp, his prompts do not come")
			return
		end
		light = lamp.model:FindFirstChildWhichIsA("SpotLight", true)
		wide = light and light.Angle
		hand, seen = invisible("M5Hand"), invisible("M5Bag")
		prompts()
		RunService:BindToRenderStep("M5Hands", Enum.RenderPriority.Camera.Value + 6, frame)
	end
	workspace:GetAttributeChangedSignal("MapReady"):Connect(come)
	come()
	-- the more bullets he has, the sooner his fists are through: his life in the fight follows the one of the server
	local Duel = need("Duel")
	RunService.Heartbeat:Connect(function()
		local m = map and workspace:GetAttribute("Beat") == "bigman" and Places.man("BIGMAN")
		local F = m and Duel.of(m)
		local share = m and m:GetAttribute("Life")
		if F and share then
			F.life = math.min(F.life, F.R.life * math.max(share, 0.02))
		end
	end)
end

return Scenes
