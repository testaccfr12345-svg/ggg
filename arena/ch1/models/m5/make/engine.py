#!/usr/bin/env python3
"""shows models of this set in the real engine (Rustudio), like the maps use them. python3 engine.py OUT_FOLDER NAME[:yaw[:pitch[:zoom[:open]]]] ..   first: assets.py add (register5.py)"""
import json, math, subprocess, sys, os
from pathlib import Path
SET = Path(__file__).resolve().parents[1]; CH1 = SET.parents[1]; sys.path.insert(0, str(CH1 / 'tools')); sys.dont_write_bytecode = True
import core
ids = core.Table().d; D = json.loads((SET / 'models.json').read_text()); M = {m['name']: m for m in D['models']}
out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True); place = out / 'empty.rbxl'; W = 'mm5'
def sh(*a): return subprocess.run([sys.executable, str(CH1 / 'tools/studio.py'), *a], capture_output=True, text=True)
url = lambda n: 'rbxassetid://%d' % ids[n]['id']
def lua(m, op):
    L = ['local A=game:GetService("AssetService"); local f=workspace:FindFirstChild("Show"); if f then f:Destroy() end; f=Instance.new("Folder"); f.Name="Show"; f.Parent=workspace']
    H = {}
    if op:
        for h in reversed(m['hinges']):
            a = h['at']; o = h['open']; c = None
            if h['kind'] in ('turn', 'swing'): c = 'CFrame.new(%f,%f,%f)*CFrame.fromAxisAngle(Vector3.new(%f,%f,%f),math.rad(%f))*CFrame.new(%f,%f,%f)' % (*a, *h['axis'], o[1] or o[0], -a[0], -a[1], -a[2])
            elif h['kind'] == 'slide': c = 'CFrame.new(%f,%f,%f)' % tuple(x * o[1] for x in h['axis'])
            for n in [h['mesh'], *h.get('with', [])] if c else (): H[n] = c + ('*' + H[n] if n in H else '')
    for n, h in m['meshes'].items():
        e = ids[m['name'] + '/' + n]; s = h['size']; o = h['offset']
        L.append('do local p=A:CreateMeshPartAsync(Content.fromUri("rbxassetid://%d"),{CollisionFidelity=Enum.CollisionFidelity.Box}); p.Size=Vector3.new(%f,%f,%f); p.Anchored=true; p.CFrame=%sCFrame.new(%f,%f,%f); p.Material=Enum.Material.%s; p.Color=Color3.fromRGB(%d,%d,%d); p.Transparency=%f' % (e['id'], *s, H[n] + '*' if n in H else '', *o, h.get('material', 'SmoothPlastic'), *h.get('color', [255, 255, 255]), h.get('transparency', .02 if h.get('alpha') else 0)))
        if h.get('set'):
            q = h['set']; L.append('local a=Instance.new("SurfaceAppearance"); a.ColorMap="%s"; a.NormalMap="%s"; a.RoughnessMap="%s"; %s a.Parent=p' % (url(q + '_C'), url(q + '_N'), url(q + '_R'), 'a.AlphaMode=Enum.AlphaMode.Transparency;' if h.get('alpha') else ''))
        L.append('p.Parent=f end')
    return '\n'.join(L)
if not place.exists(): r = subprocess.run([sys.executable, str(CH1 / 'tools/build.py'), str(place), '--map', 'none'], capture_output=True, text=True); print(r.stdout[-300:], r.stderr[-300:])
r = sh('start', W, str(place), '--device', 'none', '--scale', '1'); print(r.stdout[-300:], r.stderr[-300:])
try:
    print(sh('lua', W, '-e', 'for _,c in workspace:GetChildren() do if not c:IsA("Terrain") and not c:IsA("Camera") then c:Destroy() end end local L=game.Lighting L.ClockTime=11 L.Brightness=2.2 L.Ambient=Color3.fromRGB(90,94,100) L.OutdoorAmbient=Color3.fromRGB(110,114,120) L.GeographicLatitude=30 for _,c in L:GetChildren() do if c:IsA("PostEffect") or c:IsA("Atmosphere") then c:Destroy() end end').stdout[-200:])
    for a in sys.argv[2:]:
        n, *k = a.split(':'); k = [float(x) for x in k]; yaw, pit, zoom, op = (k + [25, 10, 1, 0][len(k):])[:4]; m = M[n]; lo, hi = m['low'], m['high']; c = [(p + q) / 2 for p, q in zip(lo, hi)]; r = max(.4, math.dist(lo, hi) / 2) * 2.0 / zoom; y, p = math.radians(yaw), math.radians(pit); eye = [c[0] + r * math.sin(y) * math.cos(p), c[1] + r * math.sin(p), c[2] + r * math.cos(y) * math.cos(p)]
        f = out / 'show.lua'; f.write_text(lua(m, op)); q = sh('lua', W, str(f)); print(n, q.stdout[-200:], q.stderr[-300:]); fn = out / f'{n}{"_open" if op else ""}{int(yaw)}.png'; q = sh('shot', W, str(fn), '--at=' + ','.join('%.3f' % v for v in eye), '--look=' + ','.join('%.3f' % v for v in c), '--fov', '40'); print(q.stdout[-200:], q.stderr[-300:])
finally: print(sh('stop', W).stdout[-100:])
