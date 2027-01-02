-- ReplicatedStorage.SoundIds: the numbers of all sound files of this chapter (names Hit* and V_* of assets/ids.json). Mix, City and Voice read them. After an upload only assets/ids.json changes
local names = {}
local cut = {} -- a long file that lies there in pieces of a minute (audio/tools/cut.py): its pieces go in, the old one does not
for name in K.ids do
	local old = string.match(name, "^(.+)_%d%d$")
	if old then
		cut[old] = true
	end
end
for name, e in K.ids do
	if e.kind == "sound" and (string.match(name, "^Hit%u") or string.match(name, "^V_X_")) and not cut[name] then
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
