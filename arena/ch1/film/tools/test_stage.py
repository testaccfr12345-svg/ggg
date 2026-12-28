#!/usr/bin/env python3
"""test_stage.py [1 2 3 4 5] : plays the scenes of the LAB in the real engine without pictures and checks every way they can end:
1 to the end, 2 thrown away in the middle, 3 pause, 4 two keys skip, 5 two fingers skip. Prints TEST ok / TEST WRONG, exit code 1 when something is wrong"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE)); sys.path.insert(0, str(HERE.parents[1] / 'tools'))
import core, play, place
LONG = {1: 50, 2: 28, 3: 18, 4: 11, 5: 11}


def main():
    want = [int(x) for x in sys.argv[1:]] or list(LONG); P = place.make(quiet=True, map_='Map_LabB', sets=False); wrong = 0
    code = (HERE / 'test_stage.lua').read_text()
    for w in want:
        s = 'local s = Instance.new("LocalScript") s.Name = "StageTest" s.Source = [====[local WHICH = %d\n%s]====] s.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")' % (min(w, 4), code)
        o = dict(key=['Return@4.6', 'Return@5.3']) if w == 4 else dict(tap=['422,195@4.6', '422,195@5.3']) if w == 5 else {}
        r = play.run(P, secs=LONG[w], device='none', fps=30, quick=True, client=[s + '@0.4'], server=['require(game:GetService("ServerScriptService").Maps).load("Map_LabB")@0.3'], limit=3000, **o)
        L = [l.split('  —')[0].replace('[Client] ', '') for l in r['prints'] if 'TEST' in l]; print(f'--- {w}: {r["took"]:.0f} s'); print('\n'.join(L)); wrong += sum('WRONG' in l for l in L) + (not any('TEST done' in l for l in L))
        for k in ('errors', 'warnings'):
            for t, n in r[k][:8]: print(k[:-1].upper(), f'x{n}', t[:400]); wrong += k == 'errors'
    sys.exit(1 if wrong else 0)


if __name__ == '__main__':
    try: main()
    except core.Trouble as e: print('ERROR', e); sys.exit(2)
