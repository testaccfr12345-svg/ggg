-- M3 HIS EYES: the binoculars (client). Scope has the picture, the thumb-free view and the seconds in the middle; here is what belongs to this mission: the two words that stay beside somebody,
-- the soft lead to a roof, the step nearer to Marco's frame.
--   Glass.start(beat) -> play      three: 1.5 s for each of the three on the roofs, the view stays up there · caps: 1 s for everybody on the square and for the frame
-- Events: glass:<WHO> (Scope.Spotted, MissionClient sends it on). Flags of the mission: lead = WHO the glass turns to by itself, near = WHO it gets nearer to
local RS = game:GetService("ReplicatedStorage")
local Control, Lines, Places, Ui = require(RS:WaitForChild("Control")), require(RS:WaitForChild("Lines")), require(RS:WaitForChild("Places")), require(RS:WaitForChild("Ui"))
local Late = require(RS:WaitForChild("Late"))
local Kit, data = require(script.Parent:WaitForChild("M3_Kit")), require(script.Parent:WaitForChild("M3_Data"))
local Scope = Late.get("Scope")
local Glass = {}
local HOW = {
	three = { zoom = { 3, 6 }, low = -6 }, -- wide to find the next roof, near to look at a man. Down there nobody gets words yet
	caps = { zoom = { 5 } },
}
local NEAR = 14 -- times, for the frame
local LEAD = 2.6 -- seconds the glass turns by itself, then it is his again

local function body(who) -- where somebody or something is, how high the words stand over the middle
	for _, name in ipairs({ "Enemies", "Crowd" }) do
		for _, m in ipairs(workspace:FindFirstChild(name) and workspace[name]:GetChildren() or {}) do
			if m:GetAttribute("Who") == who and not m:GetAttribute("Dead") then
				return m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
			end
		end
	end
	local thing = data.glass[who]
	return thing and Places.mark(thing.mark) or nil
end
local function words(who)
	local c = Lines.word("captions", who) or Lines.word("captions", (string.gsub(who, "%d$", ""))) -- the second one on the bench is the bench too
	return type(c) == "table" and (c.title == nil or c.title == "") and c.line or nil
end

function Glass.start(beat)
	local play = Kit.new()
	local gui = Kit.gui()
	local camera = workspace.CurrentCamera
	local how = HOW[beat]
	Scope.mark() -- whom he has seen in the beat before counts again
	Scope.on("glass", { zoom = how.zoom, low = how.low, hold = data.find[beat] })
	play:keep(function()
		Scope.off()
	end)
	if beat == "caps" and Late.has("Mix", "deaf") then
		Late.get("Mix").deaf(14, -9) -- your ears still ring
	end
	local known = {} -- WHO -> { text, part }
	play:on(Scope.Spotted.Event, function(who)
		local text = words(who)
		if text and not known[who] then
			local l = Ui.text(gui, { text = text, css = 17, weight = "Medium", color = Ui.C.SAY, shadow = true, align = "left", name = "Words" })
			l.gui.AnchorPoint = Vector2.new(0, 0.5)
			l.gui.Visible = false
			play:keep(l.gui)
			known[who] = { text = l }
		end
	end)
	local led, left, near = nil, 0, nil
	print("BOT DBGG start", beat, Scope.active())
	local dbg = 0
	play:keep(function() print("BOT DBGG stop", beat, debug.traceback()) end)
	play:step(function(dt)
		dbg += dt
		if dbg > 2 then dbg = 0 print("BOT DBGG", beat, Scope.active(), play.off, require(RS.Control).still()) end
		if Scope.active() == nil then -- something more important took it (a fall, a scene): the beat goes on, so it comes back
			play.off = (play.off or 0) + dt
			if play.off > 0.5 then
				play.off = 0
				Scope.on("glass", { zoom = how.zoom, low = how.low, hold = data.find[beat] })
			end
		end
		local eye = camera.CFrame
		local now = Kit.flag("near")
		if now ~= near then
			near = now
			Control.lens(2 * math.deg(math.atan(math.tan(math.rad(35)) / (near and NEAR or how.zoom[1]))), near and 1.3 or 0.6)
		end
		local lead = near or Kit.flag("lead")
		if lead ~= led then
			led, left = lead, LEAD
		end
		if lead and left > 0 then
			left -= dt
			local p = body(lead)
			if p then
				local y0, p0 = Kit.angles(eye.LookVector)
				local y1, p1 = Kit.angles(p.Position - eye.Position)
				local k = math.min(1, dt * 3.2)
				Control.turn(Kit.off(y0, y1) * k, (p1 - p0) * k)
			end
		end
		local size = camera.ViewportSize
		local round = size.Y * 0.47 -- words outside of the glass are not there
		for who, e in pairs(known) do
			local p = body(who)
			local at, seen
			if p then
				at, seen = camera:WorldToViewportPoint(p.Position + Vector3.new(0, 0.3, 0))
				local x, y = at.X - size.X / 2, at.Y - size.Y / 2
				seen = seen and x * x + y * y < round * round
			end
			e.text.gui.Visible = seen == true
			if seen then
				local shoulder = size.Y / (2 * math.tan(math.rad(camera.FieldOfView) / 2)) / at.Z * 1.6 -- 1.6 studs beside his middle, in points
				e.text.gui.Position = UDim2.new(0.5, at.X - size.X / 2 + shoulder + Ui.px(12), 0.5, at.Y - size.Y / 2)
			end
		end
	end)
	return play
end
return Glass
