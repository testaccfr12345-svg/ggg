-- ReplicatedStorage.SoundIds: the numbers of all sound files of this chapter (names Hit* and V_* of assets/ids.json). Mix, City and Voice read them. After an upload only assets/ids.json changes
local names = {}
for name, e in K.ids do
	if e.kind == "sound" and (string.match(name, "^Hit%u") or string.match(name, "^V_")) then
		table.insert(names, name)
	end
end
table.sort(names)
local lines = { "-- made by build/27_sound.lua out of assets/ids.json", "return {" }
for _, name in names do
	table.insert(lines, string.format("\t[%q] = %d,", name, K.id(name)))
end
table.insert(lines, "}")
K.fresh(game:GetService("ReplicatedStorage"), "ModuleScript", "SoundIds", { Source = table.concat(lines, "\n") })
K.say(#names, "sound files")
