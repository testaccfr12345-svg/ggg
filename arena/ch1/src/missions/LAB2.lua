-- LAB2: what comes after LAB: he still has the pistol and what he decided, and the part ends by itself, without a result screen
return {
	id = "LAB2", version = 1, map = "Map_LabB", place = "Church", start = "one", guns = { "USP Compact" }, data = { objectives = { "GO TO THE FRONT" } },
	beats = {
		one = {
			enter = { { "checkpoint", "Church" }, { "objective", 1 }, function(G)
				if G.facts.paid then
					G.run({ { "flag", "paid" } })
				end
			end },
			on = { ["enter:ALTAR"] = { { "next" } } }, -- nothing comes after it: back to the menu
		},
	},
}
