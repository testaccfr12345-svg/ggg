-- M3 HIS EYES: the binoculars (client). Keep somebody in the middle, and what you see of him stands beside him in two words.
--   Glass.start(beat) -> play      three: 1.5 s for each of the three on the roofs · caps: 1 s for everybody on the square and for Marco's frame
-- Events: glass:<WHO>, once. Flags of the mission: lead = WHO the glass turns there by itself, near = WHO it gets nearer to him, print = the peak is in the sun
-- The picture of the glass belongs to Scope. As long as Scope shows nothing (its job is not done yet) the glass draws a simple one itself.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Control, Lines, Places, Ui = require(RS:WaitForChild("Control")), require(RS:WaitForChild("Lines")), require(RS:WaitForChild("Places")), require(RS:WaitForChild("Ui"))
local Late = require(RS:WaitForChild("Late"))
local Kit, data = require(script.Parent:WaitForChild("M3_Kit")), require(script.Parent:WaitForChild("M3_Data"))
local Scope, Mix = Late.get("Scope"), Late.get("Mix")
local Glass = {}
local FAR = { M3_1 = true, M3_2 = true, M3_3 = true }
local WIDE, CLOSE = 26, 13 -- degrees: looking for a roof, looking at a man
local SQUARE, FRAME = 15, 5

function Glass.hole(play, shape) -- black around a hole: "pill" for two eyes, "round" for one. Used only while Scope has no picture of its own
	local gui = Kit.gui()
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency, f.AnchorPoint, f.Position, f.ZIndex = "Hole", 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 0
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0.5, 0), f
	local black = Instance.new("UIStroke")
	black.Color, black.Thickness, black.Parent = Color3.new(0, 0, 0), 700, f
	local soft = Instance.new("Frame")
	soft.BackgroundTransparency, soft.Size, soft.Parent = 1, UDim2.fromScale(1, 1), f
	local c2 = c:Clone()
	c2.Parent = soft
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness, edge.Transparency, edge.Parent = Color3.new(0, 0, 0), 10, 0.5, soft
	pcall(function()
		edge.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	f.Parent = gui
	play:keep(f)
	local function fit()
		local w, h = Ui.screen()
		f.Size = shape == "pill" and UDim2.fromOffset(math.min(w * 0.86, h * 1.75), h * 0.94) or UDim2.fromOffset(h * 0.94, h * 0.94)
	end
	fit()
	play:on(Ui.changed, fit)
	return f
end

local function people(beat) -- who can be looked at now: { who, where his head is }
	local list = {}
	local function add(folder, only)
		for _, m in ipairs(workspace:FindFirstChild(folder) and workspace[folder]:GetChildren() or {}) do
			local who = m:IsA("Model") and m:GetAttribute("Who")
			local head = who and (m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart"))
			if head and only(who) and not m:GetAttribute("Dead") then
				table.insert(list, { who = who, part = head, up = 1.1 })
			end
		end
	end
	if beat == "three" then
		add("Enemies", function(who)
			return FAR[who]
		end)
	else
		add("Enemies", function(who)
			return who == "SPY" or who == "ELENA"
		end)
		add("Crowd", function()
			return true
		end)
		local frame = Places.thing("MarcoFrame")
		if frame and frame:IsA("BasePart") then
			table.insert(list, { who = "MarcoFrame", part = frame, up = 0.4 })
		end
	end
	return list
end
local function words(who)
	local c = Lines.word("captions", who) or Lines.word("captions", (string.gsub(who, "%d$", ""))) -- the second one on the bench is the bench too
	return type(c) == "table" and c.title == nil and c.line or nil
end

function Glass.start(beat)
	local play = Kit.new()
	local gui = Kit.gui()
	local camera = workspace.CurrentCamera
	play:keep(Control.take("talk", { "act", "arms", "hud" }, { tag = "glass", stay = true, pace = 7 }) or function() end)
	task.wait() -- the director turns Scope on in the same moment
	if not play.alive then
		return play
	end
	if Scope.active() == nil then
		Glass.hole(play, "pill")
		play:keep(function()
			Control.lens(nil, 0.25)
		end)
		play.own = true
	end
	if beat == "caps" and Late.has("Mix", "deaf") then
		Mix.deaf(14, -9) -- your ears still ring
	end
	-- a thin line under him fills while you stay on him, then the words are there
	local line = Ui.line(gui, { w = 46, h = 2, color = Ui.C.SAY })
	play:keep(line.gui)
	line.gui.AnchorPoint, line.gui.Visible = Vector2.new(0.5, 0), false
	local labels, known, told = {}, {}, {}
	local on, since, lens = nil, 0, nil
	local need = data.find[beat] or 1
	local shake, led = 0, nil
	play:step(function(dt)
		local eye = camera.CFrame
		local fov = camera.FieldOfView
		-- who is in the middle
		local best, least, around = nil, fov * 0.13, 99
		local list = people(beat)
		for _, p in ipairs(list) do
			local d = p.part.Position - eye.Position
			local a = math.deg(math.acos(math.clamp(d.Unit:Dot(eye.LookVector), -1, 1)))
			around = math.min(around, a)
			if a < least and Kit.clear(eye.Position, p.part.Position) then
				best, least = p, a
			end
		end
		-- the glass gets closer by itself when a man is near the middle, wide it finds the next roof fast
		local near = Kit.flag("near")
		if play.own then
			local want = beat == "caps" and (near and FRAME or SQUARE) or around < (lens == CLOSE and 8 or 4.5) and CLOSE or WIDE
			if want ~= lens then
				lens = want
				Control.lens(want, near and 1.2 or 0.35)
			end
		end
		-- led there softly: it turns, he can still turn it away
		local lead = near or Kit.flag("lead")
		if lead ~= led then
			led, since = lead, best == on and since or 0
			play.leadFor = 2.6
		end
		if lead and play.leadFor > 0 then
			play.leadFor -= dt
			for _, p in ipairs(list) do
				if p.who == lead then
					local y0, p0 = Kit.angles(eye.LookVector)
					local y1, p1 = Kit.angles(p.part.Position - eye.Position)
					local k = math.min(1, dt * 3.2)
					Control.turn(Kit.off(y0, y1) * k, (p1 - p0) * k)
				end
			end
		end
		-- he breathes: hands are never quite still
		shake += dt
		Control.lean("m3glass", Vector3.new(math.sin(shake * 1.3) * 0.5 + math.sin(shake * 3.1) * 0.16, math.sin(shake * 0.9 + 1) * 0.6, 0) * fov * 0.006)
		if best and on and best.who == on.who then
			since += dt
		else
			on, since = best, 0
		end
		local who = on and on.who
		if who and not told[who] and since >= need then
			told[who] = true
			known[who] = words(who)
			Kit.event("glass:" .. who)
		end
		-- words beside everybody he knows, as long as he is in the picture
		local w, h = camera.ViewportSize.X, camera.ViewportSize.Y
		local bar = nil
		for _, p in ipairs(list) do
			local text = known[p.who]
			local waits = on and p.part == on.part and not told[p.who] and since > 0.12
			if text or waits then
				local at, seen = camera:WorldToViewportPoint(p.part.Position + Vector3.new(0, p.up, 0))
				seen = seen and at.X > w * 0.1 and at.X < w * 0.9 and at.Y > h * 0.08 and at.Y < h * 0.92
				if waits and seen then
					bar = at
				end
				if text then
					local l = labels[p.part]
					if not l then
						l = Ui.text(gui, { text = text, css = 17, weight = "Medium", color = Ui.C.SAY, shadow = true, align = "left", name = "Words" })
						l.gui.AnchorPoint = Vector2.new(0, 0.5)
						labels[p.part] = l
						play:keep(l.gui)
						Ui.show(l.gui, 0.25)
					end
					l.gui.Visible = seen
					local side = 90 / fov * Ui.px(4) + Ui.px(8) -- beside his shoulder, however near he is
					l.gui.Position = UDim2.fromOffset(at.X + side, at.Y + Ui.px(4))
				end
			end
		end
		line.gui.Visible = bar ~= nil
		if bar then
			line:to(math.clamp(since / need, 0, 1), 0)
			line.gui.Position = UDim2.fromOffset(bar.X, bar.Y - Ui.px(10))
		end
	end)
	play:keep(function()
		Control.lean("m3glass", nil)
	end)
	return play
end
return Glass
