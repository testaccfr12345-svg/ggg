-- all scripts of src/ (and dev/ with --dev). build.py makes the list: where, class, name, source, off
local n, off = 0, {}
for _, s in K.data("scripts") do
	local o = game
	for _, w in s.parent do
		local class = if o == game then nil else "Folder"
		o = if class then K.folder(o, w, class) else game:GetService(w)
	end
	local old = o:FindFirstChild(s.name)
	if old and old.ClassName ~= s.class then
		old:Destroy()
		old = nil
	end
	local x = old or Instance.new(s.class)
	x.Name = s.name
	x.Source = s.source
	if s.class ~= "ModuleScript" then
		x.Disabled = s.off ~= nil
	end
	x.Parent = o
	n += 1
	if s.off then
		table.insert(off, s.name .. " (" .. s.off .. ")")
	end
end
K.say(n, "scripts")
if #off > 0 then
	K.say("switched off:", table.concat(off, ", "))
end
