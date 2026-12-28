-- THE HIT: what he takes into his hands (client, ReplicatedStorage.Wheel). Roblox's own tool row is off, this is the only way to change.
-- Tap SWAP (Q, Y) = the thing he held before. Hold it = everything he has stands around the middle: slide the finger (move the mouse, push the right stick) to one, let go = it is in his hand.
-- 1 to 9 = the same things from the top on, clockwise. Mouse wheel = the next one. The game does not wait meanwhile.
--   Wheel.enable(on)                     MissionClient: only while he plays
--   Wheel.down(finger) Wheel.up()        HitHUD: the button or the key goes down, comes up. finger = InputObject or nil
--   Wheel.pick(n) Wheel.step(-1 | 1)     HitHUD: number keys, mouse wheel
--   Wheel.next() -> icon, word           what a tap would give, nil = he has nothing to change to
--   Wheel.list() -> { names }            what he has, in the order of the ring, "" = bare hands
--   Wheel.open() -> boolean
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Control = require(RS:WaitForChild("Control"))
local Ui = require(RS:WaitForChild("Ui"))

-- name of the tool -> icon of the button, short word for it. The order is the order of the ring
local THINGS = {
	{ "", "Fist", "FISTS" },
	{ "Knife", "Knife", "KNIFE" },
	{ "USP Compact", "Gun_USP", "USP" },
	{ "USP Compact SD", "Gun_USPSD", "USP SD" },
	{ "Desert Eagle", "Gun_Deagle", "DEAGLE" },
	{ "Gold Desert Eagle", "Gun_Deagle", "GOLD" },
	{ "Mini Uzi", "Gun_Uzi", "UZI" },
	{ "Remington 870", "Gun_R870", "870" },
	{ "AKM", "Gun_AKM", "AKM" },
	{ "M4A1", "Gun_M4A1", "M4A1" },
	{ "AWM", "Gun_AWM", "AWM" },
}
local HOLD = 0.22 -- s until a tap is a hold
local AGAIN = 0.25 -- s between two changes: the hands need them
local SLIDE = 16 -- points from where the finger went down until it points somewhere
local MOUSE = { 10, 60 } -- the same for the mouse, and how far it can run away
local STICK = 0.5

local Wheel = {}
local info, order = {}, {}
for i, t in THINGS do
	info[t[1]], order[t[1]] = t, i
end

-- ============================================================ what he has
local list, now, last, newest = { "" }, "", nil, nil
local tap = nil -- what a tap takes
local on = true
local function tools(fn)
	for _, box in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		for _, t in box:GetChildren() do
			if t:IsA("Tool") and info[t.Name] then
				fn(t)
			end
		end
	end
end
local waiting = false
local function look() -- something came or went: many news in one frame are one
	waiting = false
	table.clear(list)
	table.insert(list, "")
	local held = ""
	tools(function(t)
		if not table.find(list, t.Name) then
			table.insert(list, t.Name)
		end
		if t.Parent == player.Character then
			held = t.Name
		end
	end)
	table.sort(list, function(a, b)
		return order[a] < order[b]
	end)
	if held ~= now and Control.free("arms") then -- a tool that somebody put away for a moment is still his choice
		last, now = now, held
	end
	if newest and not table.find(list, newest) then
		newest = nil
	end
	tap = nil
	for _, name in { last or false, newest or false, list[#list], list[1] } do
		if name and name ~= now and table.find(list, name) then
			tap = name
			break
		end
	end
end
local function news()
	if not waiting then
		waiting = true
		task.delay(0.05, look)
	end
end
local function watch(box, bag)
	if not box then
		return
	end
	box.ChildAdded:Connect(function(t)
		if t:IsA("Tool") then
			if bag and info[t.Name] and not table.find(list, t.Name) then
				newest = t.Name
			end
			news()
		end
	end)
	box.ChildRemoved:Connect(function(t)
		if t:IsA("Tool") then
			news()
		end
	end)
	news()
end
player.ChildAdded:Connect(function(o)
	if o:IsA("Backpack") then
		watch(o, true)
	end
end)
player.CharacterAdded:Connect(function(c)
	now, last = "", nil
	watch(c)
end)
watch(player:FindFirstChildOfClass("Backpack"), true)
watch(player.Character)
Control.onChange(function(thing)
	if thing == "arms" then
		news()
	end
end)

local changed = -9
local function take(name)
	if on and name and name ~= now and os.clock() - changed >= AGAIN and Control.free("arms") and Control.free("act") and table.find(list, name) then
		changed = os.clock()
		Control.hand(name ~= "" and name or false)
	end
end
function Wheel.next()
	if on and tap then
		return info[tap][2], info[tap][3]
	end
	return nil
end
function Wheel.list()
	return table.clone(list)
end
function Wheel.pick(n)
	take(list[n])
end
function Wheel.step(by)
	take(list[((table.find(list, now) or 1) - 1 + by) % #list + 1])
end

return Wheel
