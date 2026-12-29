-- M4 THE TRAP?: the scenes. Words and pauses come out of the script (M4_Words.scenes); here stands only what people, camera and light do meanwhile.
--   Scenes.say(line) · Scenes.list(id, { from, to, acts = { [number or line id] = words before it }, done = name | false }) -> list for the director. A choice of the script is left out: the beat asks for it
--   m4_van = film: she breaks in backwards · m4_church1 (before SEND) m4_church2 (to COIN) m4_church3 (to TAKE) = his own eyes. Between them only his hand counts: words can be skipped, a hand never
local W = require(script.Parent.M4_Words)
local RS = game:GetService("ReplicatedStorage")
local Scenes = {}

local function order(id)
	return W.scenes[id].order
end
local function at(id, line)
	if type(line) == "number" then
		return line
	end
	for i, e in ipairs(order(id)) do
		if e.line == line then
			return i
		end
	end
	error("M4_Scenes: " .. id .. " has no line " .. tostring(line))
end
function Scenes.say(line, state)
	return { "talk", W.lines[line].who, { line }, state = state }
end
function Scenes.list(id, o)
	o = o or {}
	local list, acts = {}, {}
	for k, v in pairs(o.acts or {}) do
		acts[at(id, k)] = v
	end
	for i = o.from and at(id, o.from) or 1, o.to and at(id, o.to) or #order(id) do
		local e = order(id)[i]
		for _, a in ipairs(acts[i] or {}) do
			table.insert(list, a)
		end
		if e.wait then
			table.insert(list, { "wait", e.wait })
		elseif e.line then
			table.insert(list, Scenes.say(e.line, o.state))
		end
	end
	if o.done ~= false then
		local name = "done:" .. (o.done or id)
		table.insert(list, function(G)
			G.event(name)
		end)
	end
	return list
end

-- ===== the van comes: 1.2 the arm · 1.3 the ramp · 1.6 the grille · 0.9 the doors. Car, arm and grille are driven by the director
Scenes.m4_van = {
	skip = false, cast = {},
	{ "shot", "CamVan1", { "CamVan1", 5, 0.4, -9 }, lens = 26, hand = 0.5, move = { "CamVan1", { "CamVan1", 5.5, -0.4, -5 }, lens = 26, secs = 1.2 } },
	{ "sound", "gate_creak", "SmallGate", late = 0.9 }, { "shake", 2, 0.5, late = 0.95 }, { "wait", 1.2 },
	{ "shot", "CamVan2", { -20, 9, -46 }, lens = 24, hand = 0.6, move = { "CamVan2", { -21, 5, -24 }, lens = 24, secs = 1.3 } },
	{ "sound", "sheet_clang", "CamVan2", late = 0.2 }, { "shake", 1.6, 1 }, { "wait", 1.3 },
	{ "shot", "CamVan3", { -18, 5, -1 }, lens = 30, hand = 0.4, push = 0.06 },
	{ "sound", "prop_drum", { -18, 5, 0 }, late = 1.15 }, { "shake", 3, 0.7, late = 1.2 }, { "wait", 1.6 },
	{ "shot", "CamVan4", { -21, 4.4, 9 }, lens = 24, hand = 0.3 },
	{ "shake", 2, 0.4, late = 0.3 }, { "wait", 0.9 },
}

-- ===== the church
local function tell(name) -- the lamp of the box and the coins belong to the world, the server switches them
	return { "run", function()
		RS.Mission:FireServer("event", name)
	end }
end
local function hands(name) -- the pistol comes up or goes away
	return { "run", function()
		local player = game:GetService("Players").LocalPlayer
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not hum then
			return
		end
		hum:UnequipTools()
		for _, tool in ipairs(name and { "USP Compact", "USP Compact SD" } or {}) do
			local t = player.Backpack:FindFirstChild(tool)
			if t then
				hum:EquipTool(t)
				return
			end
		end
	end }
end
local function church(from, to, o) -- a piece of m4_church as a scene of his own eyes
	local s = { mode = "eyes", stand = o.stand, free = { 25, 16 }, cast = { ELENA = o.elena, ROSA = o.rosa } }
	for i = from, to do
		local e = order("m4_church")[i]
		for _, a in ipairs(o.acts[i] or e.line and o.acts[e.line] or {}) do
			table.insert(s, a)
		end
		if e.line then
			table.insert(s, { "line", e.line })
		elseif e.wait then
			table.insert(s, { "wait", (o.longer or {})[i] or e.wait })
		end
	end
	return s
end
local ELENA = { at = "Row3", pose = "sit_stool", mood = "tired" }
Scenes.m4_church1 = church(1, 1, { stand = "Row6", elena = ELENA, acts = { [1] = { { "lead", "CamBoxTo", secs = 0.9, hold = 0.4 }, { "lead", "ELENA", secs = 0.9, hold = 1.6, late = 1.2 } } } })
Scenes.m4_church2 = church(3, 24, { stand = "Row6", elena = ELENA, longer = { [14] = 3.4 }, acts = {
	[3] = { { "lead", "ELENA", secs = 0.6, hold = 1.5 }, { "sound", "phone_buzz", "ELENA", 0.7, late = 0.4 }, { "hold", "ELENA", "phone", late = 0.6 }, { "act", "ELENA", "read_phone", 1.4, late = 0.7 } },
	M4_ELENA_01 = { { "hold", "ELENA", "none" }, { "act", "ELENA", "put", 0.8 } },
	[7] = { { "pose", "ELENA", "sit_stool", seat = "Row3Side" }, { "look", "ELENA", "you", late = 0.2 }, { "lead", "ELENA", secs = 0.7, hold = 1.5 } },
	[9] = { tell("lampOut"), hands(true), -- only in the dark, toward the door: never at her
		 { "sound", "switch_big", "CamBoxTo" }, { "lead", "CamWindowTo", secs = 0.9, hold = 1.4, late = 0.3 } },
	[11] = { hands(false), { "sound", "steps_wet", "ElenaStep", 0.5, late = 0.2 }, { "put", "ELENA", "ElenaAtBox", late = 0.9 }, { "pose", "ELENA", "stand", late = 0.9 }, { "sound", "coin_drop", "CamSlotTo", late = 1.3 }, { "run", tell("lampOn1")[2], late = 1.7 },
		{ "sound", "switch_big", "CamBoxTo", late = 1.7 }, { "look", "ELENA", "you", late = 0.9 }, { "lead", "ELENA", secs = 0.5, hold = 1.2, late = 1.5 } },
	M4_YOU_12 = { { "lead", "ELENA", secs = 0.5, hold = 1 } },
	M4_ELENA_21 = { { "act", "ELENA", "shake_head", 1.2, late = 0.2 }, { "mood", "ELENA", "sad", late = 1.4 } },
	[14] = { { "look", "ELENA", false }, { "walk", "ELENA", { "ElenaStep", "Row3Side" }, "fast" }, { "lead", "ELENA", secs = 0.8, hold = 2 }, { "pose", "ELENA", "sit_stool", seat = "Row3Side", late = 3 } },
	M4_ELENA_05 = { { "step", "Row3End", 2.4 }, { "look", "ELENA", "CamBoxTo" }, { "lead", "ELENA", secs = 0.8, hold = 1 } },
	M4_ELENA_22 = { { "mood", "ELENA", "calm" }, { "act", "ELENA", "nod", 0.9, late = 1.2 } },
	M4_ELENA_23 = { { "mood", "ELENA", "sad" }, { "look", "ELENA", { "Row3Side", 0, 1.8, -1.2 } }, { "act", "ELENA", "take", 1.1, late = 0.3 }, { "hold", "ELENA", "shell", late = 0.9 } },
	[18] = { { "act", "ELENA", "hand_over", 2.4 }, { "look", "ELENA", "you", late = 0.6 }, { "lead", { "Row3Side", 0.3, 2.6, -1.4 }, secs = 0.7, hold = 1.8 }, { "sound", "ring_touch", "ELENA", 0.4, late = 0.5 } },
	M4_YOU_14 = { { "lead", "ELENA", secs = 0.7, hold = 1.4 } },
	M4_ELENA_24 = { { "mood", "ELENA", "cold" }, { "hold", "ELENA", "none", late = 1.2 }, { "act", "ELENA", "put", 0.9, late = 0.6 } },
	[22] = { tell("lampOut"), { "sound", "switch_big", "CamBoxTo" }, { "lead", "CamWindowTo", secs = 0.9, hold = 1, late = 0.3 }, { "run", tell("straight")[2], late = 1 }, { "sound", "coin_slide", "CamCoinsTo", late = 1 } },
	M4_ELENA_25 = { { "look", "ELENA", "you" }, { "lead", "ELENA", secs = 0.9, hold = 0.8 } },
	M4_ELENA_18 = { { "look", "ELENA", { "Row3Side", 0, 1.4, -1.5 } }, { "step", "CoinBox", 2.4 }, { "lead", "CamSlotTo", secs = 1, hold = 1 } },
} })
Scenes.m4_church3 = church(26, 31, { stand = "Folder", elena = { at = "Row3Side", pose = "sit_stool", mood = "sad" }, rosa = { at = "SideDoor", pose = "stand_wide", mood = "calm" }, acts = {
	M4_YOU_10 = { { "look", "ELENA", "you" }, { "lead", "ELENA", secs = 0.8, hold = 1 } },
	M4_ELENA_19 = { { "mood", "ELENA", "calm" } },
	M4_ELENA_26 = { { "lead", "ELENA", secs = 0.7, hold = 1 }, { "act", "ELENA", "nod", 0.9, late = 1.4 } },
	[29] = { tell("rosa"), { "lead", "CamDoorTo", secs = 0.8, hold = 1.6 }, { "look", "ROSA", "ELENA" } },
	[31] = { { "step", "Folder", 1.6 }, { "put", "ELENA", "ElenaStand", late = 0.05 }, { "pose", "ELENA", "stand" }, { "look", "ELENA", "you" }, { "hold", "ELENA", "book" }, { "act", "ELENA", "hand_over", 1.2, late = 0.2 }, { "lead", "ELENA", secs = 0.6, hold = 0.9 } },
}, longer = { [31] = 1.9 } })
return Scenes
