import json, os, sys
D = os.path.dirname(os.path.abspath(__file__))
lib = open(os.path.join(D, "gun_model_lib.lua")).read()
names = sys.argv[1:] or ["USP_Compact", "AKM", "MiniUzi", "Remington870", "DesertEagle357", "DesertEagle357_Gold"]
code = lib + '''
local folder = workspace:FindFirstChild("TheHit_Guns_Rebuilt")
if folder then folder:Destroy() end
folder = Instance.new("Folder")
folder.Name = "TheHit_Guns_Rebuilt"
folder.Parent = workspace
local out = {}
'''
for i, n in enumerate(names):
    data = open(os.path.join(D, n + ".lua")).read().strip()
    assert data.startswith("return ")
    code += "do\n\tlocal data = " + data[len("return "):] + "\n\tlocal m = buildGunModel(data, CFrame.new(%d, 8, -12), folder)\n\ttable.insert(out, m.Name .. \"=\" .. #m:GetChildren())\nend\n" % (i * 4 - 8)
code += 'return table.concat(out, " ")\n'
print(json.dumps({"target": "edit", "code": code}))
