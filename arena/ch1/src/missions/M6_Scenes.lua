-- THE HIT, Mission 6: the film of the dark house (9 s) and the last talk in his own eyes: he takes the necklace back (TAKE IT BACK), then he decides (FOR MARCO is right, TAKE THE MONEY gets him shot).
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
		if e.choice and e.choice == to then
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
local function lead(at, secs, hold)
	return { "lead", at, secs = secs or 0.9, hold = hold or 0.6 }
end
local FACE = "VARGO"
local function people(cast) -- only who has a body already. Without one the man of the mission himself sits there
	local box, there = RS:FindFirstChild("People"), {}
	for who, o in pairs(cast) do
		there[who] = box and box:FindFirstChild(who) and o or nil
	end
	return there
end
local function eyes() -- he sits on the floor before you
	return { mode = "eyes", stand = "EndVargoYou", free = { 34, 20 }, stay = true, skip = false, cast = people({ VARGO = { at = "VargoFloor", pose = "sit_floor", mood = "tired" } }) }
end
local function bare() -- every part of the talk builds him anew: after hat_off his hat lies on his knee, not on his head too
	return { "run", function()
		local f = workspace:FindFirstChild("StageCast")
		local m = f and f:FindFirstChild("VARGO")
		local h = m and m:FindFirstChild("Hat")
		if h then
			h.Transparency = 1
		end
		local root = m and (m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso"))
		if root and not root:FindFirstChild("SceneLight") then -- the lamps of the study may be shot out by now: his last talk has a face all the same
			local at = Instance.new("Attachment")
			at.Name, at.Position = "SceneLight", Vector3.new(-1.6, 2.4, -3.6)
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range, l.Shadows, l.Parent = Color3.fromRGB(222, 212, 200), 1.25, 12, false, at
			at.Parent = root
		end
	end }
end
local function chain(on, late) -- Marco's necklace round his neck: gone from the moment you have it
	return { "run", late = late, function()
		local f = workspace:FindFirstChild("StageCast")
		local c = f and f:FindFirstChild("Extra_Chain", true)
		if c then
			c.Transparency = on and 0 or 1
		end
	end }
end
local function myGun() -- the pistol he carries comes up
	return { "run", function()
		local player = game:GetService("Players").LocalPlayer
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		for _, tool in ipairs({ "Desert Eagle", "USP Compact SD", "USP Compact" }) do
			local t = hum and player.Backpack:FindFirstChild(tool)
			if t then
				hum:EquipTool(t)
				return
			end
		end
	end }
end
local function shot(late) -- one shot in the black, nothing is seen
	return { "run", function()
		require(RS.GunSounds).eagle()
	end, late = late }
end

-- from the hill through the wet glass, close on the key, then the tall windows: four lamps, three, two, one, none
local function darkHouse()
	local from = "RosaSeat" -- the driver's place in the van
	local cast = people({ ROSA = { at = from, pose = "drive", mood = "cold" } })
	local close = cast.ROSA and { "shot", close = "ROSA" } or { "shot", { from, 1.6, 4.4, -2.2 }, { from, 0, 4.2, 0 }, lens = 26 }
	return {
		cast = cast,
		{ "black", 1, 0 }, { "flag", "dark_house", false }, { "flag", "lamp1" }, { "flag", "lamp2" }, { "flag", "lamp3" }, { "flag", "lamp4" },
		{ "shot", { from, 2.1, 4.9, 2.2 }, { "CamHouse", 0, 12, -50 }, lens = 34, hand = 0.12, push = 0.04 },
		{ "black", 0, 0.35, wait = false },
		{ "flag", "dark_house", true, late = 1 },
		{ "wait", 2.5 },
		{ "run", function() -- a little light from the dashboard: her face was black on black
			local man = require(RS.Stage).man("ROSA")
			local head = man and man:FindFirstChild("Head")
			if head then
				local p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = true, false, false, false, false, 1, Vector3.one * 0.1
				p.CFrame = head.CFrame * CFrame.new(0.9, -0.5, -2.4)
				local l = Instance.new("PointLight")
				l.Color, l.Brightness, l.Range, l.Parent = Color3.fromRGB(176, 198, 222), 1.3, 7, p
				p.Parent = workspace.CurrentCamera
				task.delay(2.6, p.Destroy, p)
			end
		end },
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
	-- all of him is a recording (film/lab/payback.py): VDOWN, VTAKEN, VGUN. He looks at the window in VTAKEN at 5 s, shakes his head at 8 s, reaches behind him at 11.5 s
	friday1 = function() return scene(scene(eyes(), { bare(), { "clip", "VARGO", "VDOWN", now = true }, { "slide", "VargoHat", { "VargoFloor", 2.6, 0.5, -0.8 }, 0 }, lead(FACE, 0.3, 3), { "black", 0, 0.8, wait = false } }), script_("m6_friday", nil, "hold_out", {
		M6_YOU_13 = { lead({ "VargoFloor", 0, 2.2, -0.6 }, 0.8, 1.2) }, -- the nut on his chest
		M6_VARGO_18 = { lead(FACE) },
		M6_VARGO_19 = { { "mood", "VARGO", "cold" }, lead(FACE) },
	})) end,
	friday2 = function() return scene(scene(eyes(), { bare(), { "clip", "VARGO", "VTAKEN", now = true }, { "slide", "VargoHat", { "VargoFloor", 2.6, 0.5, -0.8 }, 0 }, { "sound", "ring_touch", "VARGO", 0.6, late = 0.25 }, { "sound", "cloth_grab", "VARGO", 0.5 }, chain(false, 0.28), lead(FACE, 0.4, 1.2) }), script_("m6_friday", "hold_out", "last", {
		M6_YOU_15 = { lead(FACE) },
		M6_VARGO_20 = { { "mood", "VARGO", "calm" } },
		["after:M6_VARGO_20"] = { { "sound", "van_idle", "BALCONY", 0.5 } },
		M6_VARGO_21 = { lead(FACE) },
		M6_VARGO_22 = { lead({ "VargoChair", 4, 3.2, 0 }, 1, 0.8), { "lead", FACE, secs = 0.8, hold = 1, late = 2 } },
	})) end,
	-- FOR MARCO: your gun comes up, black, one shot. Nothing is shown
	vargo_right = function() return scene(scene(eyes(), { bare(), chain(false), { "clip", "VARGO", "VTAKEN", now = true, from = 13.5 }, { "slide", "VargoHat", { "VargoFloor", 2.6, 0.5, -0.8 }, 0 } }), { myGun(), lead(FACE, 0.5, 1), { "wait", 1.5 }, { "black", 1, 0.03 }, shot(), { "wait", 2.4 } }) end,
	-- TAKE THE MONEY: you look at the desk, he does not
	vargo_wrong = function() return scene(scene(eyes(), { bare(), chain(false), { "clip", "VARGO", "VGUN", now = true }, { "slide", "VargoHat", { "VargoFloor", 2.6, 0.5, -0.8 }, 0 } }), { lead({ "VargoChair", 4, 3.2, 0 }, 0.5, 0.6), { "hold", "VARGO", "pistol", late = 0.6 }, { "mood", "VARGO", "cold" }, { "lead", FACE, secs = 0.25, hold = 1, late = 0.9 }, { "wait", 1.75 }, { "black", 1, 0.03 }, shot(), { "wait", 1.4 } }) end,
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
