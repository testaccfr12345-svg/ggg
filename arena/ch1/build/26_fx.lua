-- ReplicatedStorage.FxIds: the numbers of the pictures of the effects (names Fx* of assets/ids.json, drawn by fx/make/make.py). Flames.fx.picture("FxSmoke") reads them
local names = {}
for name, e in K.ids do
	if e.kind == "image" and string.match(name, "^Fx%u") then
		table.insert(names, name)
	end
end
table.sort(names)
local lines = { "-- made by build/26_fx.lua out of assets/ids.json", "return {" }
for _, name in names do
	table.insert(lines, string.format("\t%s = %d,", name, K.id(name)))
end
table.insert(lines, "}")
K.fresh(game:GetService("ReplicatedStorage"), "ModuleScript", "FxIds", { Source = table.concat(lines, "\n") })
K.say(#names, "pictures of the effects")
