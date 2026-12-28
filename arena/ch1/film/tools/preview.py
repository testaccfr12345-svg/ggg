#!/usr/bin/env python3
"""preview.py: looks at a scene or at the film without playing the mission. Everything runs in the real engine, out of the real place.

  preview.py stills OUT.jpg S02@3.4 S14@2.7 61.0 ...          single pictures of the film (shot@second in it, or film second)
  preview.py film OUT.mp4 0 125.35 [--fps 15]                 the film as mp4 + contact sheet beside it
  preview.py scene ID OUT.mp4 [--fps 12] [--map Map_M4]       a scene of src/missions/*_Scenes.lua as mp4 + contact sheet, from its first to its last picture
  --size 660x300 (default 440x200)   --look fast|normal|best (fast = no lamps, best = everything, slow)   --place FILE = this place instead of a new one   --keep = the pictures stay
"""
import argparse, os, re, shutil, subprocess, sys, tempfile
from pathlib import Path
HERE = Path(__file__).resolve().parent; CH1 = HERE.parents[1]
sys.path.insert(0, str(HERE)); sys.path.insert(0, str(CH1 / 'tools'))
import core, play, place

PROBE = '''local s = Instance.new("LocalScript") s.Name = "ScenePreview"
s.Source = [==[
local RS = game:GetService("ReplicatedStorage")
local lp = game:GetService("Players").LocalPlayer
local t0 = %(t0)s
%(code)s
]==]
s.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
'''
STILLS = '''local Film = require(RS:WaitForChild("Film"))
local list = { %(list)s }
while time() < 0.5 do task.wait() end
Film.at(list[1])
while time() < t0 do task.wait() end
for i, T in list do
	Film.at(T)
	while time() < t0 + i * %(step)s do game:GetService("RunService").Heartbeat:Wait() end
end'''
PLAY = '''local ok, how = pcall(function() return require(RS:WaitForChild("%(mod)s")).play("%(id)s", %(opt)s) end)
print("PREVIEW over", ok, how, time())'''


def seconds(x):
    """S02@3.4 -> film second"""
    m = re.fullmatch(r'(S\d\d|HOME)@([\d.]+)', x)
    if not m: return float(x)
    t = (CH1 / 'src/shared/Shots.lua').read_text(); a = re.search(r'id = "%s", place = "\w+", at = ([\d.]+)' % m[1], t)
    return float(a[1]) + float(m[2])


def run(a, code, secs, shots, fps, out=None):
    P = a.place or place.make(quiet=True, map_=a.map) or place.OUT
    P = a.place or place.OUT
    r = play.run(P, secs=secs, device='none', size=a.size, shots=shots, fps=fps, client=[code + '@0.35'], look=a.look, out=out, limit=3000)
    for l in r['prints']:
        if 'PREVIEW' in l or a.all: print('  |', l[:300])
    for k in ('errors', 'warnings'):
        for t, n in r[k][:12]: print(k[:-1].upper(), f'x{n}', t[:500])
    print(f"{r['secs']:g} s in {r['took']:.0f} s, {r['mb']:.0f} MB, {r['folder']}")
    return r


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('what', choices=['stills', 'film', 'scene']); p.add_argument('rest', nargs='+')
    p.add_argument('--fps', type=int, default=15); p.add_argument('--size', default='440x200'); p.add_argument('--look', default='normal', choices=['fast', 'normal', 'best']); p.add_argument('--best', dest='look', action='store_const', const='best'); p.add_argument('--place'); p.add_argument('--map', default='Map_M1'); p.add_argument('--keep', action='store_true'); p.add_argument('--all', action='store_true'); p.add_argument('--cols', type=int, default=0)
    a = p.parse_args()
    if a.what == 'stills':
        out, T = a.rest[0], [seconds(x) for x in a.rest[1:]]; step = .4; t0 = 2.0
        code = PROBE % dict(t0=t0, code=STILLS % dict(list=', '.join('%.4f' % t for t in T), step=step))
        r = run(a, code, t0 + step * len(T) + .1, [round(t0 + step * (i + 1) - .06, 3) for i in range(len(T))], 20)
        play.sheet([f for _, f in r['shots']], out, width=(a.cols or min(3, len(T))) * int(a.size.split('x')[0]) + 40, labels=a.rest[1:]); print(out)
        if a.keep:
            d = Path(out).with_suffix(''); d.mkdir(exist_ok=True)
            for (_, f), n in zip(r['shots'], a.rest[1:]): shutil.copy(f, d / f'{n}.png')
        shutil.rmtree(r['folder'], ignore_errors=True)
    else:
        if a.what == 'film': out, T0, T1 = a.rest[0], seconds(a.rest[1]), seconds(a.rest[2]); mod, id_, opt, secs = 'Film', 'intro', '{ from = %g, to = %g }' % (T0, T1), T1 - T0
        else: id_, out = a.rest[:2]; mod, opt, secs = 'Stage', 'nil', float(a.rest[2]) if len(a.rest) > 2 else 60
        t0 = 1.6; code = PROBE % dict(t0=t0, code='require(RS:WaitForChild("%s")).warm("%s")\nwhile time() < t0 do game:GetService("RunService").Heartbeat:Wait() end\nprint("PREVIEW starts", time())\n' % (mod, id_) + PLAY % dict(mod=mod, id=id_, opt=opt))
        eng = a.fps * 2; shots = [round(t0 + (i + 1.5) / a.fps, 3) for i in range(int(secs * a.fps))]
        r = run(a, code, t0 + secs + .1, shots, eng)
        F = [f for _, f in r['shots']]; play.video(F, out, a.fps)
        n = min(60, len(F)); play.sheet([F[int(i * len(F) / n)] for i in range(n)], str(Path(out).with_suffix('.jpg')), labels=['%.1f' % ((int(i * len(F) / n)) / a.fps + (T0 if a.what == 'film' else 0)) for i in range(n)]); print(out, Path(out).with_suffix('.jpg'))
        if not a.keep: shutil.rmtree(r['folder'], ignore_errors=True)


if __name__ == '__main__':
    try: main()
    except core.Trouble as e: print('ERROR', e); sys.exit(2)
