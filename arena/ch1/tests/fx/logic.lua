-- everything once, without pictures: no error, limits kept, nothing stays behind. Prints OK or what is wrong.  run.py logic --quick --secs 65
local RS, RunService = game:GetService("RunService") and game:GetService("ReplicatedStorage"), game:GetService("RunService")
local Graphics = require(RS.Graphics)
Stage.hall(false)
Graphics.look(Stage.map)
Graphics.set(LEVEL)
local Flames, Debris, Blast = require(RS.Flames), require(RS.Debris), require(RS.Blast)
local Fx = Flames.fx
local bad = 0
local function check(ok, what, ...)
	if not ok then
		bad += 1
	end
	print(ok and "OK " or "BAD", what, ...)
end
local most = 0
RunService.RenderStepped:Connect(function()
	most = math.max(most, Debris.count())
end)
local function kids()
	local f = workspace:FindFirstChild("Effects")
	return f and #f:GetDescendants() or 0
end
task.wait(0.5)
-- candles
local list = {}
for i = 1, 40 do
	list[i] = Vector3.new(i % 8, 4, math.floor(i / 8))
end
local c = Flames.candles(list)
task.wait(0.5)
check(c:lit() == 40 and c.power > 0.8, "40 candles burn", c.power)
c:draft(Vector3.new(1, 0, 0), 0.9, 1)
task.wait(0.5)
local lean = c.flames[1].lean.Magnitude
check(lean > 0.4, "they lean in the draft", lean)
task.wait(4.5)
check(c.flames[1].lean.Magnitude < 0.2, "and stand up again", c.flames[1].lean.Magnitude)
c:out(3)
task.wait(0.4)
check(c:lit() == 39 and not c.flames[3].beam.Enabled, "one is out")
c:light(3)
task.wait(0.8)
check(c.flames[3].beam.Enabled, "and lit again")
-- everything else
local pane = Stage.part("P1", Vector3.new(5, 4, 0.1), Vector3.new(0, 3, 20), Color3.new(0.8, 0.9, 0.9), Enum.Material.Glass, { Transparency = 0.5 })
pane:SetAttribute("Breaks", "glass")
for _ = 1, 6 do
	check(Debris.smash(pane, pane.Position + Vector3.new(math.random() - 0.5, math.random() - 0.5, 0), Vector3.new(0, 0, -1)), "glass")
	task.wait(0.15)
end
local crate = Stage.part("Crate", Vector3.new(3.2, 3, 3.2), Vector3.new(8, 1.5, 20), Color3.fromRGB(150, 116, 78), Enum.Material.WoodPlanks)
check(Debris.smash(crate, crate.Position + Vector3.new(0.3, 0.2, 1.6), Vector3.new(0, 0, -1), { kind = "crate", inside = "salt" }), "crate")
Debris.shatter(Vector3.new(4, 5, 20), { color = Color3.new(1, 1, 1), material = Enum.Material.Glass, count = 7, dir = Vector3.xAxis })
Debris.lamp(crate, crate.Position, Vector3.xAxis)
Debris.bottle(Stage.part("Bottle", Vector3.new(0.35, 1, 0.35), Vector3.new(4, 4, 20), Color3.new(0.7, 0.8, 0.9), Enum.Material.Glass, { Transparency = 0.5 }), Vector3.new(4, 4, 20), Vector3.xAxis)
Debris.carglass(pane, pane.Position, Vector3.zAxis)
Debris.plaster({ Position = Vector3.new(0, 5, -64), Normal = Vector3.zAxis, Instance = crate }, -Vector3.zAxis)
Flames.metal({ Position = Vector3.new(0, 3, 10), Normal = Vector3.zAxis }, -Vector3.zAxis)
local h = {
	Flames.fire(Vector3.new(0, 0, 0), 10, 8), Flames.fuse(CFrame.new(3, 5, 5)), Flames.dying(CFrame.new(6, 2, 5), { power = function(p) shared.power = p end, dark = function() shared.dark = true end }),
	Flames.steam(CFrame.new(9, 2, 5)), Flames.tyre(Vector3.new(12, 0, 5), { kind = "smoke" }), Flames.motes(Vector3.new(15, 9, 5)), Flames.papers(Vector3.new(18, 8, 5), { kind = "money", seconds = 1 }), Flames.papers(Vector3.new(18, 8, 5)),
	Flames.breath(nil), Flames.drops(pane), Flames.wisp(Vector3.new(0, 1, 1), 1), Flames.arc(Vector3.new(0, 1, 3), Vector3.new(1, 1, 3)),
}
h[5]:slip(1, Vector3.new(0, 0, 40))
h[10]:wipe(0.2) h[10]:wipe(0.7)
task.wait(1)
-- a pause holds everything
workspace:SetAttribute("PausedAt", workspace:GetServerTimeNow())
task.wait(0.1)
local t0, e = Fx.now, nil
for _, d in workspace.Effects:GetDescendants() do
	if d:IsA("ParticleEmitter") then
		e = d
		break
	end
end
task.wait(0.5)
check(Fx.now == t0 and e.TimeScale == 0, "the pause holds everything", Fx.now - t0)
workspace:SetAttribute("PausedAt", nil)
task.wait(0.1)
check(Fx.now > t0 and e.TimeScale == 1, "and it goes on")
task.wait(2)
check(shared.dark and shared.power == 0, "the generator is dead", shared.power)
for _, x in h do
	x:stop()
end
c:stop()
task.wait(16)
check(Fx.count() <= 3, "all of it died away", Fx.count())
check(Debris.count() == 0, "no piece left", Debris.count())
check(most <= 40, "never more than 40 pieces", most)
-- the blast, and a fall in the middle of it
local cf = CFrame.lookAlong(Vector3.new(0, 0, -110), Vector3.zAxis)
local slab, leaf = Stage.map.RoofSlab, Stage.map.RollDoor
local lay = slab.CFrame
local b = Blast.near(cf, 1)
check(b.arrives > 0.05 and b.arrives < 0.6, "the wave arrives after", b.arrives)
local tmax = Vector3.zero
for _ = 1, 40 do
	task.wait()
	tmax = tmax:Max(Blast.turn():Abs())
end
check(tmax.Magnitude > 0.5 and tmax.Magnitude < 6, "the head", tmax)
check(slab.Position.Y - lay.Y > 2 and leaf.LocalTransparencyModifier == 1, "the roof is in the air, the door leaf flies", slab.Position.Y - lay.Y)
task.wait(1)
workspace:SetAttribute("Run", 7)
task.wait(0.2)
check(Fx.count() == 0 and kids() == 0 and Debris.count() == 0, "a new try clears everything", Fx.count(), kids(), Debris.count())
check(Blast.turn() == Vector3.zero, "the head is still")
check((slab.Position - lay.Position).Magnitude < 1e-3 and leaf.LocalTransparencyModifier == 0, "roof and door are whole again")
local hang = Stage.map.HangLamp
check((hang.Cord.Position - Vector3.new(16.4, 9.5, 30.6)).Magnitude < 1e-3, "the lamp hangs as before")
-- far, to its very end
b = Blast.far(cf, Vector3.new(120, 26, 90), { seconds = 6 })
task.wait(6 + 13.5)
check(b.dead and Fx.count() <= 1, "the far one is over, only its sheets still lie there", Fx.count())
check(slab.Position.Y - lay.Y < 1 and (slab.CFrame.RightVector - lay.RightVector).Magnitude > 0.02, "the roof lies there, crooked", slab.Position.Y - lay.Y)
Stage.map:Destroy()
task.wait(0.2)
check(kids() == 0, "map gone, everything gone", kids())
print(bad == 0 and "ALL GOOD" or bad .. " BAD")
