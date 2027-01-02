-- the salt hall goes up, seen from the quay. Second 2.5 of Play = second 0 of the blast. OPT_EYE=x,y,z OPT_AT=x,y,z OPT_FAR=1 (the far one, from the same place)
local RS = game:GetService("ReplicatedStorage")
local Graphics = require(RS.Graphics)
Stage.hall(DAY)
Stage.look(DAY)
Graphics.look(Stage.map)
Graphics.set(LEVEL)
Graphics.rain(0, 0)
local Blast = require(RS.Blast)
local function v3(t, d)
	if not t then
		return d
	end
	local n = string.split(t, ",")
	return Vector3.new(tonumber(n[1]), tonumber(n[2]), tonumber(n[3]))
end
local eye, at = v3(OPT.EYE, Vector3.new(4, 4.6, 50)), v3(OPT.AT, Vector3.new(0, 11, -65))
T.clean()
T.cam(eye, at, 70)
-- the shake of the head on top of our own camera, as a film has to do it
game:GetService("RunService"):BindToRenderStep("TestShake", 3001, function()
	local q = Blast.turn()
	local cam = workspace.CurrentCamera
	cam.CFrame *= CFrame.Angles(math.rad(q.X), math.rad(q.Y), math.rad(q.Z))
end)
task.wait(2.5 - T.now())
local h = (OPT.FAR and Blast.far or Blast.near)(CFrame.lookAlong(Vector3.new(0, 0, -110), Vector3.zAxis), 1, { snow = OPT.SNOW ~= "no" })
print(string.format("starts at %.3f, the wave arrives after %.3f", T.now(), h.arrives))

if OPT.DEBUG then
	for i = 1, 12 do
		task.wait(0.8)
		local t = {}
		for _, e in workspace.Effects:GetDescendants() do
			if e:IsA("ParticleEmitter") and e.Enabled then
				t[#t + 1] = string.format("%s %.1f/s x%.2f", string.sub(e.Texture, -3), e.Rate, e.TimeScale)
			end
		end
		print(string.format("%.2f fire %.2f level %d: %s", T.now(), h.fire, Graphics.level(), table.concat(t, " | ")))
	end
end
