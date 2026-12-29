-- ReplicatedStorage.UiIds: the numbers of all pictures of the screen (names Icon_*, Ui_*, Photo_* and Menu_* of assets/ids.json). Ui.image("Run") reads them
local names = {}
for name, e in K.ids do
	if e.kind == "image" and (string.match(name, "^Icon_") or string.match(name, "^Ui_") or string.match(name, "^Photo_") or string.match(name, "^Menu_")) then
		table.insert(names, name)
	end
end
table.sort(names)
local lines = { "-- made by build/25_ui.lua out of assets/ids.json", "return {" }
for _, name in names do
	table.insert(lines, string.format("\t%s = %d,", name, K.id(name)))
end
table.insert(lines, "}")
K.fresh(game:GetService("ReplicatedStorage"), "ModuleScript", "UiIds", { Source = table.concat(lines, "\n") })
K.say(#names, "pictures of the screen")
