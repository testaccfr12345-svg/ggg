import json, os
D = os.path.dirname(os.path.abspath(__file__))
rookie = open(os.path.join(D, "rookie_build.lua")).read()
ai = open(os.path.join(D, "EnemyAI.server.lua")).read()
anim = open(os.path.join(D, "EnemyAnim.client.lua")).read()
code = '''
local SP = game:GetService("StarterPlayer")
local SSS = game:GetService("ServerScriptService")
local function put(parent, cls, name, src)
	local s = parent:FindFirstChild(name)
	if s then s:Destroy() end
	s = Instance.new(cls)
	s.Name = name
	s.Source = src
	s.Parent = parent
end
local n = (function()
''' + rookie + '''
end)()
put(SSS, "Script", "EnemyAI", [==[''' + ai + ''']==])
put(SP.StarterPlayerScripts, "LocalScript", "EnemyAnim", [==[''' + anim + ''']==])
local old = workspace:FindFirstChild("Enemies")
if old then old:Destroy() end
local spawns = workspace:FindFirstChild("EnemySpawns") or Instance.new("Folder")
spawns.Name = "EnemySpawns"
spawns.Parent = workspace
local s = spawns:FindFirstChild("RookieSpawn") or Instance.new("Part")
s.Name = "RookieSpawn"
s.Size = Vector3.new(4, 1, 4)
s.CFrame = CFrame.lookAt(Vector3.new(0, 0.5, -30), Vector3.new(0, 0.5, -29))
s.Anchored = true
s.CanCollide = false
s.CanQuery = false
s.CanTouch = false
s.Transparency = 1
s:SetAttribute("Enemy", "Rookie")
s:SetAttribute("Respawn", 6)
s.Parent = spawns
return n
'''
print(json.dumps({"target": "edit", "code": code}))
