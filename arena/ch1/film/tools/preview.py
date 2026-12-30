#!/usr/bin/env python3
"""preview.py: looks at a scene or at the film without playing the mission. Everything runs in the real engine, out of the real place.

  preview.py stills OUT.jpg S02@3.4 S14@2.7 61.0 ...          single pictures of the film (shot@second in it, or film second)
                            S02@3.4+torch.bright=8+air.Exposure=.2+bulb.color=255,206,150   the same picture with other numbers of FilmLook: light is found by looking
  preview.py film OUT.mp4 0 125.35 [--fps 15]                 the film as mp4 + contact sheet beside it
  preview.py whole OUT.mp4 [--fps 15]                         the whole film in six runs, put together: OUT.mp4, OUT.jpg (one picture of every shot) and OUT_1.mp4 .. OUT_6.mp4. What is there already is not drawn again
  preview.py sound OUT.wav [T0 T1]                            what one hears of it, in real time without pictures. whole puts OUT.wav under the pictures when it lies beside OUT.mp4
  preview.py scene ID OUT.mp4 [SECONDS] [--map Map_M4]        a scene of src/missions/*_Scenes.lua as mp4 + contact sheet, from its first to its last picture. ID home = picture 5 of the film
  --size 660x300 (default 440x200)   --look fast|light|normal|best (fast = no lamps, light = lamps without shadows, best = everything, slow)   --place FILE = this place instead of a new one   --keep = the pictures stay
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
while not game:GetService("Players").LocalPlayer do task.wait() end
s.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
'''
STILLS = '''local Film = require(RS:WaitForChild("Film"))
local list, ends = { %(list)s }, { %(ends)s }
while time() < 0.5 do task.wait() end
Film.at(list[1])
if time() > t0 then warn("PREVIEW began late: the pictures do not fit their names", time()) end
while time() < t0 do task.wait() end
local Look = require(RS:WaitForChild("FilmLook"))
local change = { %(change)s } -- numbers tried out for one picture: lamp.field or air.Field
for i, T in list do
	if change[i] then
		change[i](Look)
	end
	Film.at(T)
	while time() < t0 + ends[i] do game:GetService("RunService").Heartbeat:Wait() end
end
print("PREVIEW over", true, "stills", time())'''
PLAY = '''local ok, how = pcall(function() return require(RS:WaitForChild("%(mod)s")).play("%(id)s", %(opt)s) end)
print("PREVIEW over", ok, how, time())'''


def tries(x):
    """S02@3.4+torch.bright=8+air.Exposure=.2 -> luau that writes these numbers into FilmLook. They stay for the pictures after it"""
    shot = re.match(r'(S\d\d)', x); out = []
    for q in x.split('+')[1:]:
        k, v = q.split('=', 1); a, f = k.split('.')
        v = 'Color3.fromRGB(%s)' % v if v.count(',') == 2 else v
        if a == 'air': out.append('Look.own["%s"] = Look.own["%s"] or {} Look.own["%s"].%s = %s' % (shot[1], shot[1], shot[1], f, v))
        else: out.append('for _, l in Look.lamps["%s"] do if l.name == "%s" then l.%s = %s end end' % (shot[1], a, f, v))
    return 'function(Look) ' + ' '.join(out) + ' end' if out else 'false'


def table():
    t = (CH1 / 'src/shared/Shots.lua').read_text(); return {m[1]: (float(m[3]), m[2]) for m in re.finditer(r'id = "(\w+)", place = "(\w+)", at = ([\d.]+)', t)}


def seconds(x):
    """S02@3.4 -> film second"""
    x = x.split('+')[0]; m = re.fullmatch(r'(S\d\d)@([\d.]+)', x); return table()[m[1]][0] + float(m[2]) if m else float(x)


def run(a, code, secs, shots, fps, out=None, sets=True, lead=None):
    P = a.place or place.make(quiet=True, map_=a.map, sets=sets)
    r = play.run(P, secs=secs, device='none', size=a.size, shots=shots, fps=fps, client=[code + '@0.35'] + ([os.environ['FILM_EXTRA'] + '@0.4'] if os.environ.get('FILM_EXTRA') else []), server=other(a), look=a.look, quick=a.quick, out=out, limit=3000, lead=lead)
    for l in r['prints']:
        if 'PREVIEW' in l or a.all: print('  |', l[:300])
    for k in ('errors', 'warnings'):
        for t, n in r[k][:12]: print(k[:-1].upper(), f'x{n}', t[:500])
    print(f"{r['secs']:g} s in {r['took']:.0f} s, {r['mb']:.0f} MB, {r['folder']}")
    return r


def other(a):
    """a map that is not the first one of its step: the server loads it"""
    return [f'require(game:GetService("ServerScriptService").Maps).load("{a.map}")@0.3'] if place.step_of(a.map) != a.map else []


def length(a, id_):
    """asks the game how long the scene is (a short run without pictures)"""
    P = place.make(quiet=True, map_=a.map, sets=False); r = play.run(P, secs=2.5, server=other(a), device='none', fps=20, quick=True, client=[PROBE % dict(t0=1, code='print("PREVIEW length", (require(RS:WaitForChild("Stage")).length("%s")))' % id_) + '@0.6'], limit=3000)
    m = [float(x) for l in r['prints'] for x in re.findall(r'PREVIEW length ([\d.]+)', l)]
    if not m: raise core.Trouble(f"no length for {id_}: " + '; '.join(t[:300] for t, _ in r['errors'][:3]))
    print(f'{id_}: {m[0]:.1f} s'); return m[0]


HUSH = '''local M = require(RS:WaitForChild("Mix"))
require(RS:WaitForChild("Film")).warm("intro")
M.slider("Sound", 0) M.slider("Voices", 0)
while time() < t0 do game:GetService("RunService").Heartbeat:Wait() end
M.slider("Sound", 8) M.slider("Voices", 9)
''' # silence until the film begins: so the first sound in the file is second 0


def sound(a):
    out = Path(a.rest[0]); T0, T1 = ([seconds(x) for x in a.rest[1:3]] + [0, 125.35])[:2] if len(a.rest) > 2 else (0, 125.35); raw = out.with_suffix('.raw.wav'); t0 = 6
    P = a.place or place.make(quiet=True); os.environ['RUSTUDIO_AUDIO_CAPTURE'] = str(raw.resolve())
    r = play.run(P, secs=t0 + T1 - T0 + 1.5, device='none', quick=True, real=True, client=[PROBE % dict(t0=t0, code=HUSH + PLAY % dict(mod='Film', id='intro', opt='{ from = %g, to = %g }' % (T0, T1))) + '@0.35'], limit=3000)
    os.environ.pop('RUSTUDIO_AUDIO_CAPTURE')
    for k in ('errors', 'warnings'):
        for t, n in r[k][:8]: print(k[:-1].upper(), f'x{n}', t[:300])
    v = subprocess.run(['ffmpeg', '-v', 'info', '-i', str(raw), '-af', 'silencedetect=noise=-58dB:d=1.5', '-f', 'null', '-'], capture_output=True, text=True).stderr; ends = [float(x) for x in re.findall(r'silence_end: ([\d.]+)', v)]; at = next((x for x in ends if x > 2), 0)
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-ss', f'{max(0, at - .02):.3f}', '-t', f'{T1 - T0:.2f}', '-i', str(raw), '-ac', '2', '-ar', '44100', str(out)], check=True); raw.unlink(); print(f'{out}: the film begins at {at:.2f} s of the recording, silences end at {ends[:6]}')


PIECES = [0, 23.7, 45.8, 68.85, 92.75, 106.05, 125.35] # cuts of the film


def whole(a):
    """six runs: a run that dies takes only its piece with it, and the memory stays small"""
    out = Path(a.rest[0]); a.place = a.place or place.make(quiet=True); parts = []
    for i, (x, y) in enumerate(zip(PIECES, PIECES[1:]), 1):
        f = out.with_name(f'{out.stem}_{i}.mp4'); parts.append(f)
        if not f.exists(): subprocess.run([sys.executable, __file__, 'film', str(f), str(x), str(y), '--fps', str(a.fps), '--size', a.size, '--look', a.look, '--place', str(a.place)], check=True)
    wav = out.with_suffix('.wav'); mute = out.with_name(out.stem + '_mute.mp4') if wav.exists() else out
    lst = out.with_suffix('.txt'); lst.write_text(''.join(f"file '{f.resolve()}'\n" for f in parts)); subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', str(lst), '-c', 'copy', str(mute)], check=True); lst.unlink()
    if wav.exists(): subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', str(mute), '-i', str(wav), '-c:v', 'copy', '-c:a', 'aac', '-b:a', '128k', '-shortest', str(out)], check=True); mute.unlink()
    d = Path(tempfile.mkdtemp()); F = []; N = []
    for m in re.finditer(r'id = "(S\d\d)", place = "\w+", at = ([\d.]+), len = ([\d.]+)', (CH1 / 'src/shared/Shots.lua').read_text()):
        if m[1] == 'S01': continue
        t = float(m[2]) + float(m[3]) * .62; f = d / (m[1] + '.png'); subprocess.run(['ffmpeg', '-y', '-v', 'error', '-ss', f'{t:.2f}', '-i', str(out), '-frames:v', '1', str(f)], check=True); F.append(f); N.append(f'{m[1]} {t:.1f}')
    play.sheet(F, str(out.with_suffix('.jpg')), width=4 * int(a.size.split('x')[0]) + 40, labels=N); shutil.rmtree(d); print(out, out.with_suffix('.jpg'))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('what', choices=['stills', 'film', 'whole', 'sound', 'scene']); p.add_argument('rest', nargs='+')
    p.add_argument('--fps', type=int, default=15); p.add_argument('--size', default='440x200'); p.add_argument('--look', default='normal', choices=['fast', 'light', 'normal', 'best']); p.add_argument('--best', dest='look', action='store_const', const='best'); p.add_argument('--place'); p.add_argument('--map', default='Map_M1'); p.add_argument('--keep', action='store_true'); p.add_argument('--quick', action='store_true', help='no pictures: only errors and prints'); p.add_argument('--all', action='store_true'); p.add_argument('--cols', type=int, default=0)
    a = p.parse_args()
    if a.what == 'whole': whole(a)
    elif a.what == 'sound': sound(a)
    elif a.what == 'stills':
        out, T = a.rest[0], [seconds(x) for x in a.rest[1:]]; t0 = 3.0; S = sorted((at, where) for at, where in table().values() if where != 'home'); ends = []; t = 0; old = None
        for x in T: # a new place needs a moment: smoke, fire and drops have to be there
            where = [w for at, w in S if at <= x + 1e-6][-1]; t += (1.6 if where in ('fire', 'room') else .6) if where != old else .3; ends.append(round(t, 3)); old = where
        code = PROBE % dict(t0=t0, code=STILLS % dict(list=', '.join('%.4f' % t for t in T), ends=', '.join(map(str, ends)), change=', '.join(map(tries, a.rest[1:]))))
        r = run(a, code, t0 + ends[-1] + .2, [round(t0 + e - .02, 3) for e in ends], 15, lead=.3) # under 15 frames a second the clock of the engine goes slower than ours
        play.sheet([f for _, f in r['shots']], out, width=(a.cols or min(3, len(T))) * int(a.size.split('x')[0]) + 40, labels=a.rest[1:]); print(out)
        if a.keep:
            d = Path(out).with_suffix(''); d.mkdir(exist_ok=True)
            for (_, f), n in zip(r['shots'], a.rest[1:]): shutil.copy(f, d / f'{n}.png')
        shutil.rmtree(r['folder'], ignore_errors=True)
    else:
        if a.what == 'film': out, T0, T1 = a.rest[0], seconds(a.rest[1]), seconds(a.rest[2]); mod, id_, opt, secs = 'Film', 'intro', '{ from = %g, to = %g }' % (T0, T1), T1 - T0
        elif a.rest[0] == 'home': id_, out = a.rest[:2]; a.what = 'film'; mod, opt, secs = 'Film', 'nil', float(a.rest[2]) if len(a.rest) > 2 else 8; T0 = 0
        else: id_, out = a.rest[:2]; mod, opt, secs = 'Stage', 'nil', float(a.rest[2]) if len(a.rest) > 2 else length(a, id_)
        t0 = 3; code = PROBE % dict(t0=t0, code='require(RS:WaitForChild("%s")).warm("%s")\nwhile time() < t0 do game:GetService("RunService").Heartbeat:Wait() end\nprint("PREVIEW starts", time())\n' % (mod, id_) + PLAY % dict(mod=mod, id=id_, opt=opt))
        shots = [round(t0 + (i + 1.5) / a.fps, 3) for i in range(int(round(secs * a.fps)))]
        r = run(a, code, t0 + secs + .1, shots, a.fps * 2, sets=a.what == 'film')  # twice as many engine frames: with the same number every second picture was missed
        if a.quick: return
        F = [f for _, f in r['shots']]; real = len(F) / secs; play.video(F, out, a.fps if abs(real - a.fps) < .4 else round(real, 3)); print(f'{len(F)} of {len(shots)} pictures')  # never faster than the film is
        n = min(60, len(F)); play.sheet([F[int(i * len(F) / n)] for i in range(n)], str(Path(out).with_suffix('.jpg')), labels=['%.1f' % ((int(i * len(F) / n)) / a.fps + (T0 if a.what == 'film' else 0)) for i in range(n)]); print(out, Path(out).with_suffix('.jpg'))
        if not a.keep: shutil.rmtree(r['folder'], ignore_errors=True)


if __name__ == '__main__':
    try: main()
    except core.Trouble as e: print('ERROR', e); sys.exit(2)
