local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local D = "/tmp/claude-0/s/616169558719/scratchpad/promo/sc/"
local P = "/home/user/ggg/the-horizon/video/scenes/"
local kit = roblox.deserializeModel(fs.readFile(D .. "kit.rbxm"))[1]
for _, n in { "Stone Axe", "chest", "torch ground", "campfire stacked burned", "Wooden Stairs", "Wooden Roof" } do local o = kit:FindFirstChild(n); if o then o:Destroy() end end
local function mod(cls, name, src, parent) local m = roblox.Instance.new(cls); m.Name = name; m.Source = src; m.Parent = parent; return m end
mod("ModuleScript", "Clips", fs.readFile(D .. "Clips.luau"), kit)
mod("ModuleScript", "BearClips", fs.readFile(D .. "BearClips.luau"), kit)
mod("ModuleScript", "Rig", fs.readFile(P .. "Rig.luau"), kit)
mod("ModuleScript", "Scenes", fs.readFile(P .. "Scenes.luau"), kit)
local game = roblox.Instance.new("DataModel")
local ws = game:GetService("Workspace")
local rs = game:GetService("ReplicatedStorage")
kit.Parent = rs
local sp = game:GetService("StarterPlayer")
local sps = roblox.Instance.new("StarterPlayerScripts")
sps.Parent = sp
mod("LocalScript", "VideoDirector", fs.readFile(P .. "Director.client.luau"), sps)
local pad = roblox.Instance.new("SpawnLocation")
pad.Anchored = true
pad.Size = roblox.Vector3.new(30, 1, 30)
pad.CFrame = roblox.CFrame.new(0, 890, -400)
pad.Parent = ws
game:GetService("StarterGui").ScreenOrientation = roblox.Enum.ScreenOrientation.Portrait
fs.writeFile(D .. "Horizon_Video.rbxl", roblox.serializePlace(game))
local back = roblox.deserializePlace(fs.readFile(D .. "Horizon_Video.rbxl"))
local n = 0
for _, s in back:GetChildren() do n += #s:GetDescendants() end
print("place bytes", #fs.readFile(D .. "Horizon_Video.rbxl"), "objects", n)
local h = roblox.Instance.new("Folder")
h.Name = "Pack"
kit.Parent = h
sps:FindFirstChild("VideoDirector").Parent = h
fs.writeFile(D .. "pack.rbxm", roblox.serializeModel({ h }))
print("pack bytes", #fs.readFile(D .. "pack.rbxm"))
