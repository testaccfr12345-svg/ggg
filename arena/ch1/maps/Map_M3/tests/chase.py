"""chase.py A.rbxl [perfect|normal|clumsy]: spy and player run together, nothing is drawn (30 s). Place: tools/build.py A.rbxl --map Map_M3"""
import re, sys, tempfile
from pathlib import Path
T = Path(__file__).resolve().parent; CH1 = T.parents[2]
sys.path.insert(0, str(CH1 / "tools"))
import play
how = sys.argv[2] if len(sys.argv) > 2 else "normal"
d = Path(tempfile.mkdtemp())
(d / "c.lua").write_text(f'shared.only, shared.spy, shared.how = "run", true, "{how}"\n' + (T / "player.lua").read_text())
code = (CH1 / "tests/actors/lib.lua").read_text() + (T / "chase_spy.lua").read_text()
(d / "s.lua").write_text('local s = Instance.new("Script") s.Name = "ActorTest" s.Source = [====[\n' + code + ']====] s.Parent = game:GetService("ServerScriptService")\n')
r = play.run(sys.argv[1], secs=80, quick=True, client=[str(d / "c.lua")], server=[str(d / "s.lua")])
for l in r["prints"]:
    if re.search(r"bot\] SPY|RUNS|FAIL", l): print(re.sub(r"  —.*|.*bot\] ", "", l))
print(len(r["errors"]), "script errors")
