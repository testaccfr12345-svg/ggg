-- patch.luau IN.rbxl OUT.rbxl [src folder]: puts the newest scripts of arena/ch1/src into a place that is built already. One second, no engine, no waiting for a slot.
-- lune run arena/ch1/anim/tools/patch.luau old.rbxl new.rbxl          (only scripts: when models, maps or settings changed, build.py has to run)
local fs, process, R = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local input, output = process.args[1], process.args[2]
local here = string.gsub(debug.info(1, "s"), "[^/]*$", "")
local src = process.args[3] or here .. "../../src"
local game = R.deserializePlace(fs.readFile(input))
local n = 0
local function put(dir, parent)
	if not fs.isDir(dir) or not parent then
		return
	end
	for _, f in fs.readDir(dir) do
		local name, kind = string.match(f, "^(.-)%.(%a+)%.lua$")
		name = name or string.match(f, "^(.-)%.lua$")
		if name then
			local class = kind == "client" and "LocalScript" or kind == "server" and "Script" or "ModuleScript"
			local x = parent:FindFirstChild(name)
			if x and x.ClassName ~= class then
				x:Destroy()
				x = nil
			end
			if not x then
				x = R.Instance.new(class)
				x.Name = name
				x.Parent = parent
			end
			x.Source = fs.readFile(dir .. "/" .. f)
			n += 1
		end
	end
end
local RS = game:GetService("ReplicatedStorage")
put(src .. "/shared", RS)
put(src .. "/client", game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"))
put(src .. "/server", game:GetService("ServerScriptService"))
put(src .. "/missions", RS:FindFirstChild("Missions"))
fs.writeFile(output, R.serializePlace(game))
print(n .. " scripts -> " .. output)
