-- THE HIT, Mission 6: the film of the dark house (9 s) and the last talk in his own eyes, in three parts: between them his hand has to do something (HOLD OUT, ANSWER).
-- Lines and pauses come out of the script (M6_Words), here stands only what people and things do while they are said.
local RS = game:GetService("ReplicatedStorage")
local W = require(script.Parent.M6_Words)

-- the list of a scene from one point of the script to another. with = { [id of a line, or "after:" + id = the pause behind it, ":2" = the second one] = words before it }
local function script_(id, from, to, with)
	local order, list, on = W.scenes[id].order, {}, from == nil
	for i, e in ipairs(order) do
		local key, n, k = e.line, 1, i - 1
		if not key then
			while order[k] and not (order[k].line or order[k].choice) do
				n, k = n + 1, k - 1
			end
			key = (order[k] and "after:" .. (order[k].line or order[k].choice) or "start") .. (n > 1 and ":" .. n or "")
		end
		if e.choice == to and to then
			break
		end
		if on and not e.choice then
			for _, w in ipairs(with[key] or {}) do
				table.insert(list, w)
			end
			table.insert(list, e.line and { "line", e.line } or { "wait", e.wait })
		end
		on = on or e.choice == from
	end
	return list
end
local function scene(o, list)
	for _, w in ipairs(list) do
		table.insert(o, w)
	end
	return o
end
local function act(name, secs, more) -- VARGO does something
	local w = { "act", "VARGO", name, secs }
	for k, v in pairs(more or {}) do
		w[k] = v
	end
	return w
end
local function look(at)
	return { "look", "VARGO", at }
end
local function lead(at, secs, hold)
	return { "lead", at, secs = secs or 0.9, hold = hold or 0.6 }
end
local FACE, HAT = "VARGO", { "VargoChair", 0, 2.4, -1.4 }
local WINDOW = { "BALCONY", 0, 4.5, 0 }
local function people(cast) -- only who has a body already. Without one the man of the mission himself sits there
	local box, there = RS:FindFirstChild("People"), {}
	for who, o in pairs(cast) do
		there[who] = box and box:FindFirstChild(who) and o or nil
	end
	return there
end
local function eyes(cast)
	return { mode = "eyes", stand = "SceneYou", free = { 40, 22 }, cast = people(cast or { VARGO = { at = "VargoChair", pose = "sit_chair", mood = "tired" } }), skip = false }
end
local function bare() -- every part of the talk builds him anew: after hat_off his hat lies on his knee, not on his head too
	return { "run", function()
		local f = workspace:FindFirstChild("StageCast")
		local m = f and f:FindFirstChild("VARGO")
		local h = m and m:FindFirstChild("Hat")
		if h then
			h.Transparency = 1
		end
	end }
end
local function screen(on) -- the phone on the desk: who calls, and that the day is over
	return { "run", function()
		local phone = require(RS.Places).thing("VargoPhone")
		local part = phone and (phone:IsA("BasePart") and phone or phone:FindFirstChildWhichIsA("BasePart", true))
		local old = part and part:FindFirstChild("Calls")
		if old then
			old:Destroy()
		end
		if not part or not on then
			return
		end
		local size = part.Size
		local gui = Instance.new("SurfaceGui")
		gui.Name, gui.Face, gui.LightInfluence, gui.Brightness, gui.SizingMode, gui.PixelsPerStud = "Calls", Enum.NormalId.Top, 0, 1.6, Enum.SurfaceGuiSizingMode.PixelsPerStud, 260
		local back = Instance.new("Frame")
		back.Size, back.BackgroundColor3, back.BorderSizePixel, back.Parent = UDim2.fromScale(1, 1), Color3.fromRGB(16, 20, 26), 0, gui
		for i, words in ipairs({ "SATURDAY 0:00", "FRIDAY" }) do
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency, t.Position, t.Size = 1, UDim2.fromScale(0.05, i == 1 and 0.12 or 0.4), UDim2.fromScale(0.9, i == 1 and 0.16 or 0.24)
			t.Font, t.TextScaled, t.TextColor3, t.Text, t.Parent = Enum.Font.Oswald, true, i == 1 and Color3.fromRGB(150, 160, 170) or Color3.fromRGB(236, 238, 240), words, back
		end
		gui.Parent = part
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range, light.Shadows, light.Parent = Color3.fromRGB(176, 204, 236), 1.6 * math.min(1, size.Magnitude), 7, false, gui
	end }
end

-- from the hill through the wet glass, close on the key, then the tall windows: four lamps, three, two, one, none
local function darkHouse()
	local from = "RosaSeat" -- the driver's place in the van
	local cast = people({ ROSA = { at = from, pose = "drive", mood = "cold" } })
	local close = cast.ROSA and { "shot", close = "ROSA" } or { "shot", { from, 1.6, 4.4, -2.2 }, { from, 0, 4.2, 0 }, lens = 26 }
	return {
		cast = cast,
		{ "black", 1, 0 }, { "flag", "dark_house", false }, { "flag", "lamp1" }, { "flag", "lamp2" }, { "flag", "lamp3" }, { "flag", "lamp4" },
		{ "shot", { from, 1.1, 4.9, 2.4 }, { "CamHouse", 0, 12, -50 }, lens = 34, hand = 0.12, push = 0.04 },
		{ "black", 0, 0.35, wait = false },
		{ "flag", "dark_house", true, late = 1 },
		{ "wait", 2.5 },
		close,
		{ "act", "ROSA", "turn_thing", 1.2 },
		{ "wait", 1.5 },
		{ "shot", { "LAMPS", 0, 5, -1 }, { "Lamp4", 0, 4, 0 }, lens = 52, hand = 0.1, push = 0.06 },
		{ "flag", "lamp1", false, late = 1 }, { "flag", "lamp2", false, late = 1.9 }, { "flag", "lamp3", false, late = 2.8 }, { "flag", "lamp4", false, late = 3.8 },
		{ "wait", 4.6 },
		{ "black", 1, 0.4 },
	}
end

local MAKE = {
	dark_house = darkHouse,
	friday1 = function() return scene(eyes(), script_("m6_friday", nil, "hold_out", {
		start = { act("hat_off", 1.8), lead(FACE, 1.2, 1.2), look(false) },
		M6_VARGO_03 = { look("you"), lead(FACE) },
	})) end,
	friday2 = function() return scene(scene(eyes(), { bare() }), script_("m6_friday", "hold_out", "answer", {
		M6_VARGO_04 = { act("lift_nut", 1.8), { "sound", "ring_touch", "VARGO", 0.5 }, look({ "SceneYou", 0, 3.6, -1.5 }), lead({ "VargoChair", 0, 3.4, -3 }, 0.8, 1) },
		M6_VARGO_06 = { act("wipe_face", 1.6), lead(FACE) },
		M6_VARGO_07 = { look({ "VargoChair", 0.6, 2.4, -1.6 }) },
		["after:M6_YOU_07"] = { look({ "SceneYou", 0, 0.2, 0 }) },
		M6_VARGO_09 = { act("shake_head", 1.6) },
		M6_VARGO_10 = { look("you"), lead(FACE) },
		M6_VARGO_11 = { look(WINDOW) },
		["after:M6_YOU_09"] = { look(HAT) },
		M6_VARGO_12 = { act("sigh", 1.4), lead(FACE, 0.8, 1.2) },
		M6_VARGO_13 = { look({ "VargoChair", 0, 2.6, -3 }) },
		["after:M6_VARGO_13"] = { { "sound", "clock_strike", "HALLM", 0.6 }, { "sound", "phone_buzz", "VargoPhone", 0.7, late = 1.2 }, { "sound", "phone_buzz", "VargoPhone", 0.7, late = 2.8 }, screen(true), { "lead", "VargoPhone", secs = 0.9, hold = 2, late = 1.2 } },
		M6_VARGO_14 = { look(WINDOW), { "mood", "VARGO", "afraid" }, lead(FACE) },
		["after:M6_VARGO_14"] = { act("button", 1.5) },
		M6_VARGO_15 = { look("you"), lead(FACE) },
		["after:M6_VARGO_15"] = { { "sound", "ring_tap", "VARGO", 0.7 }, { "caption", "tik" }, { "lead", { "VargoChair", 0.8, 2, -1.4 }, secs = 0.8, hold = 1.6 } },
		["after:M6_VARGO_15:2"] = { { "sound", "ring_tap", "VARGO", 0.7 }, { "caption", "tik" } },
		["after:M6_VARGO_15:3"] = { { "slide", "VargoHat", { "VargoChair", 1.8, 0.5, -1.6 }, 0.7, late = 0.9 }, { "pose", "VARGO", "sit_back" }, look(false) },
	})) end,
	friday3 = function() return scene(scene(eyes({ VARGO = { at = "VargoChair", pose = "sit_back" }, ROSA = { at = "RosaIn", pose = "stand", mood = "sad" } }), { bare() }), script_("m6_friday", "answer", nil, {
		M6_FRIDAY_01 = { { "slide", "VargoHat", { "VargoChair", 1.8, 0.5, -1.6 }, 0 }, lead(FACE, 1, 1) },
		["after:M6_YOU_11"] = { { "thunder", 3 }, { "sound", "thunder_near", nil, 0.9, late = 0.6 }, { "sound", "thunder", nil, 0.35, late = 1.6 } },
		M6_FRIDAY_02 = { lead(WINDOW, 1.1, 1.8) },
		["after:M6_FRIDAY_02"] = { screen(false), { "sound", "torch_click", nil, 0.4 } },
		M6_ELENA_03 = { { "sound", "prop_wood", nil, 0.3, late = 0.4 } },
		M6_ELENA_04 = { { "walk", "ROSA", "RosaChair", "calm" }, lead(FACE, 1, 0.8) },
		["after:M6_ELENA_04"] = { { "lead", { "RosaChair", 0, 4.4, 0 }, secs = 0.8, hold = 2.4 }, { "act", "ROSA", "take", 1 }, { "slide", "VargoHat", { "VargoChair", 0, 4.4, -0.75 }, 1.6, late = 1.1 }, { "black", 1, 1.6, wait = false, late = 3.4 } },
	})) end,
}
local function glance(who) -- nothing is taken from him, only his eyes go there once
	return function()
		return { mode = "free", cast = {}, { "run", function()
			local man = require(RS.Places).man(who)
			local head = man and man:FindFirstChild("Head")
			local way = head and head.Position - workspace.CurrentCamera.CFrame.Position
			if way and way.Magnitude > 1 then
				require(RS.Control).face(way, 0.9)
			end
		end }, { "wait", 1 } }
	end
end
MAKE.glance_window, MAKE.glance_rosa, MAKE.glance_nuevo = glance("M6_6"), glance("ROSA"), glance("NUEVO")
local scenes = {}
for id, make in pairs(MAKE) do
	scenes[id] = make()
end
return scenes
