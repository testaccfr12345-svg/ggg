-- THE HIT: the client half of the director (StarterPlayerScripts). The only one who listens to the remote Mission: everybody else is called from here.
-- SHOW has one small function per word of the director. It gets the words of the line and its options and may take its time; when it is through and the line had wait = true, "over" goes back.
-- Nothing in here can stop a mission: every function runs in its own thread, one that throws costs itself, "over" is sent all the same.
-- What the menus say to the director: RS.Mission:FireServer("play", id, goOn) · ("next") · ("restart", workspace.Run) AGAIN · ("retry", workspace.Run) LAST CHECKPOINT · ("quit"). The pause needs no word: an open menu is a pause
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local remote = RS:WaitForChild("Mission")

local Clock, Places, Lines, Drive = require(RS:WaitForChild("Clock")), require(RS:WaitForChild("Places")), require(RS:WaitForChild("Lines")), require(RS:WaitForChild("Drive"))
local Control = require(RS:WaitForChild("Control"))
-- a module that is missing, slow or broken costs what it shows, not the mission
local Late = require(RS:WaitForChild("Late"))
Late.wait({ "HudText", "Held", "Menus", "Loader", "Voice", "Stage", "Film", "Puzzle", "Scope", "Aware", "Wheel", "Settings" }, 10)
local HudText, Held, Menus, Loader, Voice = Late.get("HudText"), Late.get("Held"), Late.get("Menus"), Late.get("Loader"), Late.get("Voice")
local Stage, Puzzle, Scope = Late.get("Stage"), Late.get("Puzzle"), Late.get("Scope")
local function call(name, fn, ...) -- a function that the module may not have
	if Late.has(name, fn) then
		return Late.get(name)[fn](...)
	end
	return nil
end
Late.wait({ "Mix", "City", "Graphics", "GunFx", "Flames", "Foley" }, 0) -- sound, light and smoke come when they are ready

local session = 0 -- new with every start, fall and end: what belongs to an older one stops
local now = { phase = "menu", n = 0 }
local burst = 0 -- the messages on his phone that are being told right now
local shown -- the objective that is on
local scenes = 0 -- a scene is running
local seat, quiet -- functions that end the ride, the peace
local waking -- he still lies in the dark: words that need his body wait here until he has it back
local Contacts = require(game:GetService("ReplicatedStorage"):WaitForChild("Contacts"))
local threads, kept = {}, {} -- sender -> what he has written so far. kept: as it was at the checkpoint, nothing stands there twice after a fall
local reading, paused = false, false -- a paper or phone is up, a menu lies over the game

local function event(name)
	remote:FireServer("event", name)
end
local function safely(what, fn, ...)
	local ok, err = xpcall(fn, debug.traceback, ...)
	if not ok then
		warn("MissionClient " .. what .. ": " .. tostring(err))
	end
	return ok
end
local function nap(seconds, over) -- game time
	local t = Clock.now() + seconds
	while Clock.now() < t do
		if over and over() then
			return false
		end
		task.wait()
	end
	return not (over and over())
end
local function place(name) -- a spot in the air to hear something from, or a man
	if not name then
		return nil
	end
	local man = Places.man(name)
	if man then
		return man
	end
	local cf = Places.mark(name)
	local thing = not cf and Places.thing(name)
	if thing then
		return thing:IsA("BasePart") and thing or thing:FindFirstChildWhichIsA("BasePart", true)
	elseif not cf then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name, a.WorldPosition = "Mission_" .. name, cf.Position + Vector3.new(0, 4, 0)
	a.Parent = workspace.Terrain
	task.delay(20, a.Destroy, a)
	return a
end

-- ===== the words =====
local SHOW = {}
function SHOW.objective(a)
	local n = a[2] or false
	HudText.objective(n, shown ~= nil and shown ~= n)
	shown = n or nil
end
function SHOW.recall(a) -- nothing has happened for a while
	if not Held.up() and scenes == 0 then
		HudText.recall()
		if a[2] then
			HudText.mark(a[2], 6)
		end
	end
end
function SHOW.text(a, o) -- a new burst or a new beat ends the old one: what was not told yet is told at once
	burst += 1
	local my, mine = burst, session
	local function hurry()
		return burst ~= my or session ~= mine
	end
	local last
	for i = 2, #a do
		local m = Lines.phone(a[i])
		if not m then
			warn("MissionClient: no message " .. tostring(a[i]))
			continue
		end
		if last and burst == my then
			nap(last.gap, hurry)
		end
		if session ~= mine then
			return
		end
		local other = m.who ~= "YOU" and m.who or o.to or "UNKNOWN"
		threads[other] = threads[other] or {}
		if o.hand then
			if Held.up() ~= "phone" then
				Held.phone(table.clone(threads[other]), { who = other, now = o.now })
			end
			Held.add(m.who, m.text)
			table.insert(threads[other], { m.who, m.text })
		else -- it lies in his phone, nothing comes onto the screen
			table.insert(threads[other], { m.who, m.text })
			HudText.remember(m.who, m.text)
			Contacts.bind(threads)
			if m.who ~= "YOU" then
				Contacts.news(other)
			end
		end
		last = m
	end
	if o.wait and last then
		nap(last.stay, hurry)
	end
end
function SHOW.caption(a)
	HudText.caption(a[2])
end
function SHOW.toast(a)
	HudText.toast(a[2])
end
function SHOW.mark(a)
	HudText.mark(a[2], a[3] or 6)
end
function SHOW.hint(a)
	HudText.hint(a[2] or workspace:GetAttribute("Beat"))
end
-- one line of help about his own hands, once in his life: { "teach", "crouch" }. Key, word, pad (a finger sees only the word). The fists teach theirs by themselves
local TEACH = {
	look = { { "MOUSE", "LOOK", pad = "Thumbstick2", touch = "DRAG TO LOOK" } },
	walk = { { "W A S D", "WALK", pad = "Thumbstick1", touch = "LEFT THUMB TO WALK" }, { "LeftShift", "RUN", pad = "ButtonL3", touch = false } },
	crouch = { { "C", "CROUCH", pad = "ButtonB", touch = false } },
	gun = { { "LeftMouse", "FIRE", pad = "ButtonR2", touch = false }, { "RightMouse", "AIM", pad = "ButtonL2", touch = false }, { "R", "RELOAD", pad = "ButtonX", touch = false } },
	swap = { { "Q", "HOLD FOR ALL WEAPONS", pad = "ButtonY", touch = "HOLD THE GUN BUTTON FOR ALL WEAPONS" } },
}
local taught, knows = -9, {}
function SHOW.teach(a)
	local id = a[2]
	local list = TEACH[id]
	if not list then
		warn("MissionClient: nothing to teach about " .. tostring(id))
	elseif not knows[id] and not call("Settings", "seen", "teach_" .. id) and os.clock() - taught > 6 then -- never two within 6 s
		knows[id], taught = true, os.clock()
		call("Settings", "see", "teach_" .. id)
		task.spawn(function() -- never two strips under each other: it waits until nothing is read
			local quiet, till = 0, os.clock() + 25
			local function reads()
				local r = HudText.reading()
				return r ~= nil and r ~= "goal"
			end
			repeat
				quiet = reads() and 0 or quiet + task.wait(0.1)
				if quiet == 0 then
					task.wait(0.1)
				end
			until quiet > 0.6 or os.clock() > till
			taught = os.clock()
			HudText.keys(list, 5)
			for i = 1, 50 do
				task.wait(0.1)
				if i > 18 and call("Ui", "touch") and reads() then
					HudText.keys(nil)
					break
				end
			end
		end)
	end
end
function SHOW.line(a, o) -- a voice from a place, the radio, the phone
	local where = a[3]
	if where and where ~= "radio" and where ~= "phone" and where ~= "head" then
		where = place(where)
	end
	local len, stay = Voice.play(a[2], where or "radio", o)
	if o.wait then
		nap(stay or len or (Lines.get(a[2]) or { stay = 1 }).stay)
	end
end
function SHOW.music(a)
	call("Mix", "music", a[2] or "none")
end
function SHOW.rain(a, o)
	workspace:SetAttribute("Rain", a[2]) -- the wind goes with it (Props)
	call("Graphics", "rain", a[2], o.seconds or 4)
	call("City", "rainTo", a[2], o.seconds or 4)
end
function SHOW.thunder(a)
	local n = a[2] or 1
	if require(RS.GameRules).Thunder ~= false then
		call("Graphics", "flash", ({ 0.5, 0.75, 1 })[n] or 1)
	end
	nap(1.3)
	call("City", "thunder", n)
end
function SHOW.sound(a, o)
	local where = a[3] and place(a[3]) or nil
	call("Mix", "at", typeof(where) == "Instance" and where:IsA("Model") and (where.PrimaryPart or where:FindFirstChildWhichIsA("BasePart")) or where, a[2], next(o) and o or nil)
end
function SHOW.fx(a) -- what burns, smokes, flies, falls: { "fx", "fuse", THING }, all its words stand at the top of Flames
	call("Flames", "word", a)
end
function SHOW.pocket() -- men come: the phone he still reads goes away by itself
	if Held.up() == "phone" then
		Held.close()
	end
end
function SHOW.warm(a) -- a scene that comes soon: its people and pictures are loaded before it begins
	call("Stage", "warm", a[2])
end
function SHOW.scene(a, o)
	local id = a[2]
	scenes += 1
	Held.close(true)
	local mine = session
	HudText.fade(0, 0) -- the scene begins with its own black
	Loader.away()
	local ok = safely("scene " .. tostring(id), Stage.play, id, o) -- the film LIGHT too: "intro", "home"
	if id == "intro" and session == mine then
		safely("Loader", Loader.after, {})
	end
	scenes -= 1
	if not ok and session == mine then
		HudText.fade(0, 0.2)
	end
end
function SHOW.drive(a, o) -- only a picture: the mission has its own collision box for it, if it needs one
	local car, path = a[2], a[3]
	if not path then
		Drive.hide(car)
		return
	end
	local there = false
	o.done = function()
		there = true
		event("car:" .. car)
	end
	local _, time = Drive.go(car, path, o)
	if o.wait then
		nap(time + 0.1, function()
			return there
		end)
	end
end
function SHOW.vehicle(a, o)
	local car, path = a[2], a[3]
	if not path then
		Drive.hide(car)
	elseif o.put then
		Drive.put(car, path, o)
	else
		o.point = function(n)
			event("car:" .. car .. ":" .. n)
		end
		Drive.go(car, path, o)
	end
end
function SHOW.door(a) -- { "door", "Van", "RL", 95, 0.5 }: degrees, a sliding door 0 to 1
	Drive.door(a[2], a[3], a[4] or 0, a[5])
end
function SHOW.lamps(a)
	Drive.lamps(Places.thing(a[2]), a[3] ~= "off" and a[3] ~= false)
end
function SHOW.ride(a, o)
	call("Foley", "ride", a[2] ~= "off" and a[2] ~= false)
	if seat then
		seat()
		seat = nil
	end
	if a[2] ~= "off" and a[2] ~= false then
		seat = Drive.ride(o.car, o.seat, o)
		return
	end
	local cf, c = o.at and Places.mark(o.at), player.Character
	local root = cf and c and c:FindFirstChild("HumanoidRootPart")
	if root then -- beside the car
		c:PivotTo((cf + Vector3.new(0, 3, 0)) * root.CFrame:ToObjectSpace(c:GetPivot()))
		root.AssemblyLinearVelocity = Vector3.zero
		SHOW.place(nil, { look = cf.LookVector })
	end
end
function SHOW.peace(a, o) -- no gun, no fist, no running: among friends
	if quiet then
		quiet:free()
		quiet = nil
	end
	if a[2] ~= "off" and a[2] ~= false then
		quiet = Control.take("talk", { "act" }, { tag = "peace", stay = true, pace = o.pace or 9 })
	end
end
function SHOW.place(_, o) -- he stands somewhere else now, his eyes look along the mark
	if o.look then
		if rawget(Control, "face") then
			Control.face(o.look, 0)
		else
			local cam = workspace.CurrentCamera
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + o.look)
		end
	end
end
function SHOW.blink(a)
	local s = a[2] or 0.3
	HudText.lids(1, math.min(0.12, s * 0.3))
	nap(s * 0.6)
	HudText.lids(0, math.min(0.3, s * 0.5))
	nap(s * 0.4)
end
function SHOW.fade(a)
	local s = a[3] or 0.3
	HudText.fade((a[2] == "out" or a[2] == 1) and 1 or 0, s)
	nap(s)
end
-- the right answer is yellow, the wrong one black. Not in here: every answer is a good one, all of them are yellow
local RIGHT = { last = 1, count = 2, deal = 1 }
function SHOW.choice(a, o) -- none = seconds: he may also say nothing, then n = 0
	local id = a[2]
	local list = type(a[3]) == "table" and a[3] or o.list or Lines.word("choices", id)
	if not list then
		warn("MissionClient: no choice " .. tostring(id))
		list = { "..." }
	end
	local begun, mine = os.clock(), session
	while Held.up() == "paper" and os.clock() - begun < 40 and session == mine do -- he still reads: the answer does not lie on his page
		task.wait(0.1)
	end
	event("chose:" .. id .. ":" .. (HudText.choice(list, (function()
		o = o or {}
		o.right = o.right or RIGHT[id]
		return o
	end)()) or 1))
end
function SHOW.timer(a)
	HudText.timer(a[2] or false, a[3])
end
function SHOW.count(a)
	HudText.count(a[2], a[3], a[4], a[5]) -- key, how many, of how many, what
end
function SHOW.boss(a)
	if a[3] then
		HudText.boss(a[3], Places.man(a[2]))
	else
		HudText.boss(false)
	end
end
function SHOW.wave(a)
	HudText.wave(a[2], a[3])
end
function SHOW.ring(a) -- a thin ring closes around the cross: { "ring", seconds, how long it stays shut }
	call("Scope", "ring", a[2] or 1, a[3])
end
function SHOW.sign(a) -- he has been seen through the glass: { "sign", WHO, "on" | "off" }, { "sign" } = nobody has one
	call("Scope", "mark", a[2], a[3] ~= "off" and a[3] ~= false)
end
for _, name in ipairs({ "hack", "pick", "dial" }) do
	SHOW[name] = function(a, o)
		local mine = session
		local good = Puzzle[name](a[2], o.level or a[3], o)
		if session == mine then
			event((good and name or "left") .. ":" .. a[2])
		end
	end
end
function SHOW.scope(a, o)
	if a[2] == "off" or a[2] == false then
		Scope.off()
	else
		Scope.on(o.kind or "awm", o)
	end
end
function SHOW.glass(a, o)
	if a[2] == "off" or a[2] == false then
		Scope.off()
	else
		Scope.on("glass", o)
	end
end
function SHOW.card(a)
	Menus.card(a[2])
end
function SHOW.ammo() end -- the gun hears it by itself, what he reads is a toast of the mission
local shock, shaking = 0, false
function SHOW.shake(a) -- strength 0 to 1: far explosion 0.3, near 1. Turns only, and Control takes them out of the aim again
	shock = math.min(1, math.max(shock, a[2] or 0.5))
	if shaking then
		return
	end
	shaking = true
	local t = 0
	while shock > 0 do
		local dt = RunService.RenderStepped:Wait()
		if not Control.still or not Control.still() then
			t += dt
			shock = math.max(0, shock - dt * 0.9)
			local k = shock * shock
			Control.lean("mission", Vector3.new(math.sin(t * 41) + 0.5 * math.sin(t * 67 + 1), 0.6 * math.sin(t * 37 + 2), 1.3 * math.sin(t * 29 + 4)) * k)
		end
	end
	Control.lean("mission", nil)
	shaking = false
end

-- ===== somebody speaks =====
local HEAR = {}
local BODY = { ride = true, peace = true, scope = true, glass = true, place = true } -- the new start gives him his hands and eyes back: what was said before that would be thrown away
HEAR["do"] = function(a, o)
	local word = a[1]
	if waking and BODY[word] then
		table.insert(waking, { a, o })
		return
	end
	local fn = SHOW[word]
	local mine = session
	if not fn then
		warn("MissionClient: nobody knows the word " .. tostring(word))
	else
		safely(tostring(word), fn, a, o)
	end
	if o.wait and session == mine then
		remote:FireServer("over", word .. ":" .. tostring(a[#a]))
	end
end
function HEAR.say(m, id, how, where)
	local l = Lines.get(id)
	if l then
		local o = { alone = how == "alone", shout = l.shout, quiet = l.quiet }
		m = m or not where and l.who and Places.man(l.who) or nil -- his body was not here yet when the message came
		Voice.play(id, where or m or "radio", o)
	elseif m then -- words without a voice: a shout of his brain
		HudText.say(m, nil, tostring(id), math.max(1.2, 0.6 + #tostring(id) / 14), { bark = true })
	end
end
function HEAR.hush(who) -- the talk was cut off
	Voice.stop(Places.man(who) or who) -- the words go with the voice
end
local function ammo() -- how much is left in every gun, the guns count it
	local t = {}
	for _, box in ipairs({ player:FindFirstChild("Backpack") or false, player.Character or false }) do
		for _, tool in ipairs(box and box:GetChildren() or {}) do
			local l = tool:IsA("Tool") and tool:GetAttribute("Left")
			if l then
				t[tool.Name] = { l.X, l.Y }
			end
		end
	end
	remote:FireServer("ammo", t)
end
local function copied(from)
	local out = {}
	for who, list in pairs(from) do
		out[who] = table.clone(list)
	end
	return out
end
function HEAR.cp()
	kept = copied(threads)
	ammo()
end
local lately -- the paper he has just found
function HEAR.secret(id)
	lately = id
end
function HEAR.beat() -- messages of the old beat are told at once
	burst += 1
end

-- ===== phases =====
local ALL = { "camera", "look", "move", "act", "arms", "hud" }
local down -- the token of a fall
local function clean() -- everything that belonged to the try before
	burst += 1
	shown = nil
	if seat then
		seat()
		seat = nil
	end
	quiet, shock = nil, 0
	for _, e in ipairs({ { "Voice", "stop" }, { "Stage", "stop" }, { "Film", "stop" }, { "HudText", "clear" }, { "Held", "close", true }, { "Scope", "off" }, { "GunFx", "clear" } }) do
		safely(e[1], call, table.unpack(e)) -- one that throws keeps nobody from the others
	end
	Drive.reset()
	local loose = workspace:FindFirstChild("Loose")
	if loose then
		loose:ClearAllChildren()
	end
end
local PHASE = {}
function PHASE.loading(info)
	local mine = session
	ammo()
	-- a new place in the middle of a part has no title: only black
	local o = { title = info.title or " ", day = info.day, line = info.line, short = info.short or info.goOn, kind = info.kind, n = info.n, map = info.map }
	if Late.has("Loader", "begin") then
		safely("Loader", Loader.begin, o)
	else
		HudText.fade(1, 0.3)
	end
	task.wait(0.36)
	call("Menus", "close") -- the page he came from: an open menu would be a pause
	safely("clean", clean)
	if Menus.open() == true then -- he began by himself (a test, CONTINUE): a menu that stays open is a pause for ever
		call("Menus", "close")
	end
	Control.reset()
	remote:FireServer("dark")
	Places.whole(info.map, 40, function()
		return session ~= mine
	end)
	if session ~= mine then
		return
	end
	local through, warm = false, info.warm == nil
	task.spawn(function()
		safely("Loader", Loader.run, o)
		through = true
	end)
	if info.warm then -- the scene this part begins with, behind the same picture
		task.spawn(function()
			for _, id in ipairs(info.warm) do
				safely("warm " .. tostring(id), Stage.warm, id)
			end
			warm = true
		end)
	end
	local begun = os.clock()
	while session == mine and (not through and os.clock() - begun < 350 or not warm and os.clock() - begun < 40) do -- the limit of the Loader itself is 80 s
		task.wait()
	end
	if session == mine then
		remote:FireServer("ready")
	end
end
local looks = {} -- what somebody waits for him to look at
local function watch()
	table.clear(looks)
	for name, l in pairs(Places.data().looks or {}) do
		table.insert(looks, { name = name, at = l.at and Vector3.new(l.at[1], l.at[2], l.at[3]), mark = l.mark, reach = l.reach or 30, cone = math.cos(math.rad(l.cone or 12)), hold = l.hold or 0.4, t = 0 })
	end
end
function PHASE.play(info)
	local mine = session
	waking = (down or info.again) and {} or nil
	if info.again then -- after a fall, or from the save
		safely("clean", clean)
		threads = copied(kept)
		Contacts.bind(threads)
	end
	safely("HudText.use", HudText.use, Places.data())
	watch()
	call("Aware", "enable", true)
	call("Wheel", "enable", true)
	call("Mix", "state", "play")
	if down then -- he lies there in the dark until 2.1 s after the fall
		local d = down
		down = nil
		while os.clock() - d.at < 2.1 and session == mine do
			task.wait()
		end
		call("HudText", "down", false)
		Control.reset()
		if d.token then
			d.token:free({ look = info.look, blend = 0 })
		end
	else
		Control.reset()
	end
	if session ~= mine then
		return
	end
	SHOW.place(nil, { look = info.look })
	local list = waking or {}
	waking = nil
	for _, e in ipairs(list) do
		task.spawn(HEAR["do"], e[1], e[2])
	end
	if info.moved or info.again then
		Loader.away()
		HudText.fade(0, 0.25)
		return
	end
	task.wait(0.15) -- a scene that comes now begins with its own picture
	if scenes == 0 and session == mine then
		safely("Film", call, "Film", "stop") -- the Loader makes the film at the beginning ready every time: he knows it already, so its men and sets go again
		Loader.away()
		HudText.fade(0, 0.25)
	end
end
function PHASE.down(info)
	local mine = session
	burst += 1
	HudText.clear()
	local cam = workspace.CurrentCamera
	local from = cam.CFrame
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local floor = (root and root.Position.Y - 3 or from.Y - 4.5) + 0.55
	local flat = from.LookVector * Vector3.new(1, 0, 1)
	flat = flat.Magnitude > 0.05 and flat.Unit or -Vector3.zAxis
	local side = math.random() < 0.5 and -1 or 1
	local right = flat:Cross(Vector3.yAxis)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character, workspace:FindFirstChild("Enemies") }
	local wall = workspace:Raycast(from.Position, right * side * 1.6, params)
	local far = wall and math.max(0, wall.Distance - 0.7) or 0.9
	local pitch = math.asin(math.clamp(from.LookVector.Y, -1, 1))
	local t = 0
	down = { at = os.clock() }
	down.token = Control.take("down", ALL, { tag = "fall", noStick = true, longest = 60, cam = function(dt)
		if info.kind == "lost" then -- nothing hit him: the picture only stops
			return from, 70
		end
		t += dt
		local u = math.min(1, t / 0.7)
		local k = u * u * (1.55 - 0.55 * u) -- knees first, then all of it
		local rest = t > 0.7 and math.exp(-(t - 0.7) * 11) * math.sin((t - 0.7) * 26) or 0 -- the head comes to rest
		local at = Vector3.new(from.X, from.Y + (floor - from.Y) * k, from.Z) + right * side * far * k
		return CFrame.lookAt(at, at + flat) * CFrame.Angles(pitch * (1 - k) + 0.12 * k, 0, 0) * CFrame.Angles(0, 0, -side * math.rad(62) * (k + rest * 0.05)), 70
	end })
	call("Aware", "enable", false)
	call("Mix", "state", "down")
	Voice.stop()
	task.wait(info.kind == "lost" and 0.05 or 0.55)
	if session ~= mine then
		return
	end
	HudText.fade(1, 0.35)
	task.wait(0.35)
	if session ~= mine then
		return
	end
	local function again()
		if session ~= mine then
			return
		end
		remote:FireServer("retry", workspace:GetAttribute("Run"))
		task.wait(3)
		if session == mine then -- it got lost: once more, a double one does nothing
			remote:FireServer("retry", workspace:GetAttribute("Run"))
		end
	end
	if workspace:GetAttribute("BotReady") then -- tests: nobody is there to press it
		return again()
	end
	if down and down.token then
		down.token:free()
	end
	Menus.fell(again)
end
PHASE["end"] = function(info)
	ammo()
	burst += 1
	Voice.stop()
	Held.close(true)
	HudText.clear()
	call("Aware", "enable", false)
	call("Wheel", "enable", false)
	call("Mix", "state", "end")
	Loader.away()
	remote:FireServer("next") -- no page at the end of a mission, the story goes on
end
function PHASE.menu()
	safely("clean", clean)
	Control.reset()
	threads, kept = {}, {}
	call("Aware", "enable", false)
	call("Wheel", "enable", false)
	call("Mix", "state", "menu")
	Loader.away()
	HudText.fade(0, 0)
	Menus.main()
end
function PHASE.free() -- a map without a mission (tests)
	Loader.away()
	HudText.fade(0, 0)
	call("Wheel", "enable", true)
end
local first = true
function HEAR.phase(p, info, n)
	if n and n <= now.n then -- told twice because we were late
		return
	end
	session += 1
	now = { phase = p, n = n or now.n }
	paused, reading = false, false
	if p == "menu" and first then -- the game has just begun: the main menu is on the screen already
		first = false
		return
	end
	first = false
	if PHASE[p] then
		safely("phase " .. tostring(p), PHASE[p], info or {})
	end
end

remote.OnClientEvent:Connect(function(what, ...)
	local f = HEAR[what]
	if f then
		safely(tostring(what), f, ...)
	end
end)
remote:FireServer("hello")

-- ===== what he does without a word =====
local function bell(name, key, fn) -- a BindableEvent of a module, also when the module comes late (a slow phone)
	task.spawn(function()
		Late.wait({ name }, 120)
		local e = Late.get(name)[key]
		if typeof(e) == "Instance" and e:IsA("BindableEvent") then
			e.Event:Connect(fn)
		end
	end)
end
bell("Held", "Away", function(id)
	event("away:" .. tostring(id))
	if id == lately then -- a paper of this part: how many he has now
		lately = nil
		local map, M, n = Places.map(), Places.mission(), 0
		local list = M and M.papers or Lines.papers()
		for _, paper in ipairs(list) do
			n += map and map:GetAttribute("T_" .. paper) and 1 or 0
		end
		if table.find(list, id) then
			HudText.toast(n .. " / " .. #list)
		end
	end
end)
bell("Held", "Answer", function(n)
	event("answer:" .. tostring(n))
end)
bell("Puzzle", "Step", function(_, id, n) -- a number of the safe has fallen, a pin stands
	event("step:" .. tostring(id) .. ":" .. tostring(n))
end)
bell("Puzzle", "Slip", function(_, id, n) -- a mistake one could hear
	event("slip:" .. tostring(id) .. ":" .. tostring(n))
end)
bell("Scope", "Spotted", function(who)
	event("glass:" .. tostring(who))
end)
bell("Scope", "Away", function(kind) -- he has put the binoculars down himself
	event("away:" .. tostring(kind))
end)

local ray = RaycastParams.new()
pcall(function()
	ray.CollisionGroup = "Sight"
end)
local function looksAt(l, eye, dt)
	local at = l.at
	if l.mark then
		local man = Places.man(l.mark)
		local head = man and man:FindFirstChild("Head")
		local cf = not head and Places.mark(l.mark)
		at = head and head.Position or cf and cf.Position + Vector3.new(0, 3, 0)
	end
	local d = at and at - eye.Position
	if d and d.Magnitude < l.reach and d.Unit:Dot(eye.LookVector) > l.cone then
		local hit = workspace:Raycast(eye.Position, d * 0.98, ray)
		if not hit or (hit.Position - at).Magnitude < 1.2 then
			l.t += dt
			return l.t >= l.hold
		end
	end
	l.t = 0
	return false
end
local lastHere, lastLook = 0, 0
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	local p = now.phase
	if (p == "play" or p == "down") and t - lastHere >= 0.5 then
		lastHere = t
		remote:FireServer("here")
	end
	local dt = t - lastLook
	if dt < 0.1 or p ~= "play" then
		return
	end
	lastLook = t
	local open = Menus.open() == true
	if open ~= paused then
		paused = open
		remote:FireServer("pause", open)
		if not open then
			HudText.recall()
		end
	end
	local up = Held.up() and true or false
	if up ~= reading then
		reading = up
		remote:FireServer("reading", up)
	end
	if paused or not Control.free("camera") or #looks == 0 then
		return
	end
	ray.FilterDescendantsInstances = { player.Character, workspace:FindFirstChild("Enemies") }
	local eye = workspace.CurrentCamera.CFrame
	for i = #looks, 1, -1 do -- once per try
		if looksAt(looks[i], eye, math.min(dt, 0.2)) then
			event("look:" .. looks[i].name)
			table.remove(looks, i)
		end
	end
end)
-- in a mission Roblox never kills him. His body belongs to this side, so it is said here too (Vitals says it on the server)
local function tough(c)
	local hum = c:WaitForChild("Humanoid", 20)
	if not hum then
		return
	end
	local function mode()
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, workspace:GetAttribute("Mission") == nil)
	end
	mode()
	local watch = workspace:GetAttributeChangedSignal("Mission"):Connect(mode)
	c.Destroying:Once(function()
		watch:Disconnect()
	end)
end
player.CharacterAdded:Connect(tough)
if player.Character then
	task.spawn(tough, player.Character)
end
player:GetAttributeChangedSignal("Down"):Connect(function() -- phase down comes a moment later, his eyes may already fall
	if player:GetAttribute("Down") and Held.up() then
		Held.close(true)
	end
end)

-- ===== pause =====
local function pause()
	if now.phase == "play" and not paused and Menus.open() ~= true and scenes == 0 then
		Menus.pause(true)
	end
end
task.spawn(function()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 60)
	local press = hud and hud:WaitForChild("PausePressed", 60)
	if press then
		press.Event:Connect(pause)
	end
end)
GuiService.MenuOpened:Connect(pause) -- Roblox's own menu
UserInputService.WindowFocusReleased:Connect(pause) -- another window
