-- THE HIT, the six visits (H1 to H6): men, uses, looks and choices they share. Words: H_Words, places: maps/Map_Hideout.
local W = require(script.Parent.H_Words)

-- a word of these uses stands on the screen only while the flag on_<id> is set (H_Common.hand): one clear thing at a time
local GATED = { "shutter", "lamp", "cart", "cot", "tool", "tape", "van", "order", "news", "calendar", "phone", "phoneCot", "tito", "case", "canDoor", "pictures", "slat", "frame", "nail3", "notebook",
	"clock", "cap", "greaseL", "greaseR", "front", "stool", "pay_shoe", "pay_laundry", "pay_sal", "drawer", "vise", "photo4pin", "salDoor", "envelope", "bag", "bagDown", "food", "wrench", "nut", "bolt",
	"shutterDown", "seat", "light", "nail4", "nail5", "nail6", "wrenchWall", "write" }
local uses = {}
for _, id in ipairs(GATED) do
	uses[id] = { need = "on_" .. id, again = true }
end
uses.van.need = "on_van,van"
uses.frame.photo = "photo3" -- TAKE: it is in his hand, TURN shows the back
-- what can be read on the board, as soon as it hangs there
local function paper(at, id, need)
	return { at = at, verb = "READ", paper = id, need = need, again = true, always = true, reach = 6 }
end
uses.readNews = paper({ 29.8, 6.9, -73.1 }, "news_marco", "newsHung,!on_news")
uses.readCalendar = paper({ 25.6, 4.6, -65.9 }, "calendar", "calendarHung,!on_calendar")
uses.readBoard = paper({ 29.8, 5.0, -79.4 }, "nineteen", "pictures4,!notebookPinned,!on_notebook")
uses.readNotebook = paper({ 29.8, 5.0, -79.4 }, "tuesday", "notebookPinned")

local choices = {}
for _, scene in pairs(W.scenes) do
	for _, e in ipairs(scene.order) do
		if e.choice then
			choices[e.choice] = {}
			for i, o in ipairs(e.options) do
				choices[e.choice][i] = o.text
			end
		end
	end
end

local function on(mark, group)
	return { kind = "Actor", mark = mark, group = group or "friends" }
end
return {
	men = { ROSA = on("VanSeat"), ELENA = on("ElenaLaptop"), SAL = on("SalCurb", "street"), SPY = on("DinerWindow", "spy") },
	uses = uses,
	choices = choices,
	looks = {
		square = { at = Vector3.new(15.6, 0.2, -64), reach = 14, cone = 14, hold = 0.8 },
		hook = { at = Vector3.new(10.3, 5.5, -62.9), reach = 9, cone = 10, hold = 0.6 },
		ladder = { at = Vector3.new(9, 3, -50.3), reach = 20, cone = 12, hold = 0.6 },
		box = { at = Vector3.new(26, 3.4, -74), reach = 9, cone = 10, hold = 0.6 },
	},
}
