-- THE HIT, the visits: the one picture that is a film, h6_curb (no cut, rain only). Shop space of the script + (18.05, 0, -60) = map.
local RS = game:GetService("ReplicatedStorage")

local people = RS:FindFirstChild("People")
local cast = people and people:FindFirstChild("FRIDAY") and { FRIDAY = { at = "FridayFrom", hold = "umbrella" } } or {}
local function shop(x, y, z)
	return { x + 18.05, y, z - 60 }
end
local function paper(id) -- it is in his hand, he puts it away when he has read it
	return { mode = "free", cast = {}, { "run", function()
		require(RS.Held).paper(id)
	end } }
end
return {
	h_unsent = paper("unsent"), h_crooked = paper("crooked"),
	h6_curb = {
		mode = "film", skip = false, cast = cast,
		{ "black", 1, 0 }, { "rain", 1, 0 },
		{ "shot", shop(0.6, 4.3, 38.2), shop(0.6, 6.6, 0), lens = 26 },
		{ "black", 0, 1.2, wait = false },
		{ "move", shop(0.6, 4.6, 58.5), shop(0.6, 6.6, 0), lens = 38, secs = 10, ease = "soft" },
		{ "wait", 10 },
		{ "walk", "FRIDAY", "Curb", "calm" },
		{ "wait", 5 },
		{ "flag", "camOff", true },
		{ "wait", 5 },
		{ "walk", "FRIDAY", "CurbStep", "calm" },
		{ "wait", 1.5 },
		{ "black", 1, 1 },
		{ "wait", 3 },
	},
}
