#!/usr/bin/env python3
"""M5_run.py [RUN ...] [--real] [--place FILE] ..: the bots of Mission 5 (M5_bot.lua) in the real engine, options as in run.py.
quiet door way, everything read, "Eight." · roof flag roof, "One." · loud seen everywhere, wrong number, all three bags, KEEP IT · wrong wrong order of everything, leaves with one bag · falls a fall in every beat · put PUT DOWN, two bags"""
import sys
import run
run.RUNS = {"m5": ("M5_bot.lua", ["quiet", "roof", "loud", "wrong", "falls", "put"], [["", ""]])}
play_run = run.play.run
ROSA = """T.script([[ -- a puppet does not know the order "place": Rosa stands where the mission puts her
while true do task.wait(0.5)
	local b, m = workspace:GetAttribute("Beat"), workspace:FindFirstChild("Enemies") and workspace.Enemies:FindFirstChild("ROSA")
	if m and workspace:GetAttribute("Bot") == "puppets" and (b == "bags" or b == "bag2" or b == "bag3") then m:PivotTo(workspace.Map_M5.Marks.PipeFoot.CFrame + Vector3.new(0, 2.8, 0)) end
end ]])@2"""
def with_start(place, **k):
    k["server"] = [*k["server"], ROSA]
    if '"Run_", "roof"' in k["server"][0]:  # the choice of H4: it is a fact of the chapter, so the part starts from a point that knows it
        k["server"][0] = 'workspace:SetAttribute("Start", "M5:ROOF")\n' + k["server"][0].replace("@0.05", "@0")
    return play_run(place, **k)
run.play.run = with_start
if __name__ == "__main__":
    sys.argv.insert(1, "m5")
    try:
        sys.exit(run.main())
    except run.core.Trouble as e:
        print("ERROR", e)
        sys.exit(2)
