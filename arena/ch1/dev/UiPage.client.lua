-- TEST PAGE (only with --dev): every state of HudText, Use and Held on the screen, one after the other. workspace attribute UiPage = name of a state, "next" = the next one, "" = nothing.
-- With the attribute UiPageGround = true a plain grey wall stands behind it, "photo" = nothing in the way of the map. On a computer: F8 = next state
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer
local Ui, HudText, Use, Held = require(RS:WaitForChild("Ui")), require(RS:WaitForChild("HudText")), require(RS:WaitForChild("Use")), require(RS:WaitForChild("Held"))
local Control, Lines = require(RS:WaitForChild("Control")), require(RS:WaitForChild("Lines"))
local T = HudText
local WORDS = { -- so that the page needs no mission
	objectives = { "CROSS THE STREET", "FIND THE KEY", "TAKE HIS GUN", "GET THE KEY FROM TITO" },
	captions = { knife = { title = "MARCO'S SHOP KNIFE", line = "He only cut zip ties with it." }, late = "THREE FRIDAYS LATER" },
	hints = { yard = { "Stay low behind something." } },
}
local LONG = 60
local men = {}
local function man(name, x, z) -- somebody to speak: only a head and a root, seen from the camera
	local cam = workspace.CurrentCamera
	local m = men[name]
	if not m then
		m = Instance.new("Model")
		m.Name = name
		for _, n in { "HumanoidRootPart", "Head" } do
			local p = Instance.new("Part")
			p.Name, p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = n, Vector3.new(1, 1, 1), true, false, false, 1
			p.Parent = m
		end
		m.PrimaryPart = m.HumanoidRootPart
		m:SetAttribute("Who", name)
		local crowd = workspace:FindFirstChild("Crowd") -- marks look for a man in here
		if not crowd then
			crowd = Instance.new("Folder")
			crowd.Name, crowd.Parent = "Crowd", workspace
		end
		m.Parent = crowd
		men[name] = m
	end
	m.Head.CFrame = cam.CFrame * CFrame.new(x, 0, z)
	m.HumanoidRootPart.CFrame = m.Head.CFrame * CFrame.new(0, -1.5, 0)
	return m
end
local function ahead(x, y, z)
	return (workspace.CurrentCamera.CFrame * CFrame.new(x, y, z)).Position
end
local function finger(down) -- as if the button USE was held
	local hud = player.PlayerGui:FindFirstChild("HitHUD")
	local bell = hud and hud:FindFirstChild(down and "UsePressed" or "UseReleased")
	if bell then
		bell:Fire()
	end
end
local handles = {}
local function use(id, o)
	table.insert(handles, Use.add(id, o))
end
local PAPER = { S1 = { title = "THE CARD", kind = "note", font = "IndieFlower", lines = { "Marco,", "in March you fixed my brakes", "and said pay me when you can.", "I can now.", "I came on Tuesday and there was no shop.", "So I leave it here.", "Mrs. Reyes, No. 14" } } }
local phone = Lines.phone
Lines.phone = function(id) -- a message that no mission has
	return id == "page" and { id = id, who = "UNKNOWN", text = "He turned his back. Go.", stay = LONG, gap = 2 } or phone(id)
end
local STATE = {
	-- the pictures of ui/final/img (say_ = say_FINAL.jpg), the same words
	{ "say_one", function() T.say(man("BETO", 0, -12), "BETO", "Go back to your side of the street.", LONG, {}) end },
	{ "say_bright", function() T.say(man("SPY", 0, -9), "RED CAP", "He thought I was waiting for the bus.", LONG, {}) end },
	{ "say_two", function() T.say(man("CONTA", 0, -9), "CONTA", "Sundays at noon he gets his money. The square.", LONG, {}) end },
	{ "order_new", function() T.objective("FIND THE *KEY*") end },
	{ "order_done", function() T.objective("FIND THE *KEY*") task.wait(0.6) T.objective("TAKE HIS *GUN*", true) end },
	{ "both", function() T.objective("FIND THE *MAN* WHO COUNTS") T.say(man("BETO", 0, -12), "MAN", "Half of them are rust.", LONG, {}) end },
	{ "message", function() T.tell("He turned his back. Go.", "UNKNOWN", LONG) end },
	{ "message_dots", function() task.wait(0.78) T.text("page") end },
	{ "take", function() use("a", { at = ahead(-0.42, 0.02, -3), verb = "TAKE" }) end },
	{ "hold", function() use("a", { at = ahead(0, 0, -3), verb = "LIFT", hold = 3 }) task.wait(0.6) finger(true) end },
	{ "answers", function() T.say(nil, "ELENA", "Eleven. That's him.", LONG, { radio = true }) task.spawn(T.choice, { "Two fourteen.", "Two fourteen three.", "Two forty-one three." }) end },
	{ "hud_all", function() T.objective("GET THE *KEY* FROM TITO") T.say(man("FLACO", 9, 6), "FLACO", "It's the brother!", LONG, { shout = true }) end },
	-- everything else
	{ "say_long", function() T.say(man("SAL", 2, -9), "SAL", "The first morning he had it on. I served him coffee, and he paid, and he said nothing.", LONG, {}) end },
	{ "talk", function() T.say(man("BETO", 2, -12), "BETO", "Tito? You're late.", LONG, {}) T.say(man("TITO", -3, -10), "TITO", "He told me to wait at the fire.", LONG, {}) end },
	{ "say_side", function() T.say(man("RAFA", -9, 6), "RAFA", "Over there.", LONG, {}) end },
	{ "say_you", function() T.say(nil, "YOU", "They know the van.", LONG, { ghost = true }) end },
	{ "say_ghost", function() T.say(nil, "MARCO", "Lights off, little brother.", LONG, { ghost = true }) end },
	{ "caption", function() T.caption("knife") end },
	{ "film", function() T.caption("late") end },
	{ "hint", function() T.hint("yard") end },
	{ "toast", function() T.count("bags", 1, 3, "BAGS") T.toast("+24") end },
	{ "timer", function() T.timer(200) end },
	{ "timer_red", function() T.timer(24) end },
	{ "boss", function() local m = man("BIGMAN", 0, -12) m:SetAttribute("Life", 0.8) T.boss("BIGMAN", m) task.wait(0.6) m:SetAttribute("Life", 0.55) end },
	{ "boss_three", function() local m = man("VARGO", 0, -12) m:SetAttribute("Life", 1) T.boss("VARGO", m) task.wait(0.6) m:SetAttribute("Life", 0.55) end },
	{ "wave", function() T.wave(2, 3) end },
	{ "mark", function() man("BETO", 3, -60) man("TITO", -40, -4) T.mark("BETO", LONG) T.mark("TITO", LONG) end },
	{ "keys", function() T.keys({ { "RightMouse", "BLOCK", pad = "ButtonL2" }, { "F", "SHOVE", pad = "ButtonB" } }, LONG) end },
	{ "use", function() use("a", { at = ahead(0.4, -0.3, -3), verb = "TAKE", label = "THE CLEAN ONE" }) end },
	{ "use_hold", function() use("a", { at = ahead(0.4, -0.3, -3), verb = "LIFT", hold = 100000 }) end },
	{ "choice", function() task.spawn(T.choice, { "he read your message", "who are you" }) end },
	{ "choice_quiet", function() task.spawn(T.choice, { "Two hundred.", "..." }) end },
	{ "skip", function() T.bars(true) T.skip(true) T.say(nil, "ROSA", "Hold on.", LONG, {}) end },
	{ "down", function() T.fade(1, 0) T.down("Stay low behind something.") end },
	{ "phone", function() Held.phone({ { "UNKNOWN", "I know who killed Marco.", "22:41" }, { "UNKNOWN", "I can help you get him.", "22:41" }, { "YOU", "why are you helping me", "22:46" } }, { who = "UNKNOWN", stay = true, now = "22:46" }) end },
	{ "phone_dots", function() Held.phone({ { "UNKNOWN", "I know who killed Marco.", "22:41" } }, { who = "UNKNOWN", stay = true, now = "22:46" }) task.wait(0.8) Held.add("UNKNOWN", "I can help you get him.") end },
	{ "paper", function() Held.paper("S1") end },
}
local n, on = 0, nil
local function clear()
	for _, h in handles do
		h:remove()
	end
	table.clear(handles)
	T.clear()
	T.down(false)
	T.fade(0, 0)
	T.bars(false, 0)
	Held.close(true)
	finger(false)
end
local wall
local function show(name)
	clear()
	on = name
	T.use(WORDS)
	local real = Lines.word
	Lines.word = function(kind, id) -- the papers of the page
		return kind == "papers" and PAPER[id] or real(kind, id)
	end
	for i, s in STATE do
		if s[1] == name then
			n = i
			task.wait(0.35)
			if on == name then
				s[2]()
				task.wait(1)
				print("UIPAGE", name, "arms:", Control.owner("arms"), "act:", Control.owner("act"), "in his hand:", Held.up())
			end
		end
	end
end
local function ground()
	local want = workspace:GetAttribute("UiPageGround")
	if want == true and not wall then
		wall = Instance.new("ScreenGui")
		wall.Name, wall.ScreenInsets, wall.DisplayOrder, wall.ResetOnSpawn = "UiPageGround", Enum.ScreenInsets.None, -5, false
		local f = Instance.new("Frame")
		f.Size, f.BorderSizePixel, f.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.fromRGB(90, 90, 92)
		f.Parent = wall
		wall.Parent = player:WaitForChild("PlayerGui")
	elseif not want and wall then
		wall:Destroy()
		wall = nil
	end
end
workspace:GetAttributeChangedSignal("UiPageGround"):Connect(ground)
ground()
local function change()
	local name = workspace:GetAttribute("UiPage")
	if name == "next" then
		workspace:SetAttribute("UiPage", STATE[n % #STATE + 1][1])
	elseif name then
		show(name)
	end
end
workspace:GetAttributeChangedSignal("UiPage"):Connect(change)
change()
UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.F8 then
		workspace:SetAttribute("UiPage", "next")
	end
end)
local names = {}
for i, s in STATE do
	names[i] = s[1]
end
workspace:SetAttribute("UiPages", table.concat(names, ","))
