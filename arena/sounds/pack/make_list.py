"""make_list.py [HANDLING id] [SHOTS id] [single.json] : writes arena/guns/GunSounds.lua out of base/guns/GunSounds.lua and pack.json. Without ids the two placeholders stay in it (once each)
single.json = { "ak_shot": id, ... } : these sounds were uploaded as files of their own (single/*.ogg), the rest stays in the packs"""
import json,os,re,sys
H=os.path.dirname(os.path.abspath(__file__))+'/'; P=json.load(open(H+'pack.json'))
# Volumes. The files are levelled already: every shot about -9, the handling as loud against each other as it should be. How these numbers were found: test/burst.py, volumes.py, echo.py
# AKM and Uzi: the loudest that full auto can be without going over full scale. Desert Eagle and shotgun: 2 to 3 ms of a shot are over it (nobody hears that, today it is 35 and 99 ms)
# Handling: loudest hit 4 to 10 dB under the shots of its gun. Clicks of an empty gun and magazines on the floor (heard from there) a little more, they are as loud as today
HAND=0.8
VOL=dict(ak_shot=.72,ak_shot_2=.72,ak_shot_3=.72,uzi_shot=.6,uzi_shot_2=.6,uzi_shot_3=.6,usp_shot=.75,usp_sd=.75,de_shot=1.35,sg_shot=1.4,ak_far=.65,tail_rifle=.25,tail_pistol=.25,tail_shotgun=.3,tail_room=.25,**{n:1. for n in P if n.startswith(('mag_floor','dry'))})
GROUP=[('AKM',r'ak_(?!shot|far)'),('Uzi',r'uzi_(?!shot)'),('USP',r'usp_(?!shot|sd)'),('Desert Eagle',r'de_(?!shot)'),('Remington 870',r'sg_(?!shot)'),('all guns',r'(mag_floor|dry|draw|holster|cloth)_'),('shots (more takes of one gun come in turn), the soldier far away, echoes',r'.*_(shot(_\d)?|sd|far)$|tail_')]
def rows(single):
    o=[]; seen=set()
    for title,pat in GROUP:
        o.append('	-- '+title)
        for n,p in P.items():
            if n in seen or not re.match(pat,n): continue
            seen.add(n); f='HANDLING' if p['file']=='handling' else 'SHOTS'
            o.append('	%s = { %s, %.2f, %s, %.2f%s },'%(n,single.get(n,f),VOL.get(n,HAND),('%.4f'%p['contact']).rstrip('0').rstrip('.'),p['wobble'],'' if n in single else ', %.2f, %.3f'%(p['start'],p['length'])))
    assert len(seen)==len(P),set(P)-seen; return '\n'.join(o)
def build(ids=('HANDLING_ID','SHOTS_ID'),single={}):
    s=open(H+'base/guns/GunSounds.lua').read()
    def r(a,b):
        nonlocal s; assert s.count(a)==1,(s.count(a),a[:90]); s=s.replace(a,b)
    r('-- name = { asset id, volume, seconds from the start of the file to the moment things touch, how much the speed may wobble }\n','''-- They lie one after the other in two files: HANDLING = everything the hands do, SHOTS = shots and echoes
-- name = { asset id, volume, seconds from the start of the sound to the moment things touch, how much the speed may wobble, where it starts in the file, how long it is }
''')
    s=re.sub(r'local LIST = \{.*?\n\}\n',lambda m:'local HANDLING, SHOTS = %s, %s\nlocal LIST = {\n%s\n}\n'%(ids[0],ids[1],rows(single)),s,count=1,flags=re.S)
    r('	s.PlaybackSpeed, s.Volume, s.TimePosition = speed(d), d[2] * (loud or 1), 0\n	s:Play()\nend\n','''	s.PlaybackSpeed, s.Volume = speed(d), d[2] * (loud or 1)
	Fx.piece(s, d[5], d[6])
end
-- a shot. More takes of the same gun come in turn, so a burst never repeats one recording
local TAKES = { ak_shot = { "ak_shot", "ak_shot_2", "ak_shot_3" }, uzi_shot = { "uzi_shot", "uzi_shot_2", "uzi_shot_3" } }
local turn = 0
function GunSounds.shot(name)
	turn += 1
	local t = TAKES[name]
	name = t and t[turn % #t + 1] or name
	local d = LIST[name]
	Fx.bang(hand(name)[1], speed(d), d[5], d[6])
end
-- the echo that rolls away after a shot, softer in a room. The next one cuts it
function GunSounds.echo(name, loud)
	local d, s = LIST[name], hand(name)[1]
	s.PlaybackSpeed, s.Volume = speed(d), Fx.echo(d[2] * (loud or 1))
	Fx.piece(s, d[5], d[6])
end
''')
    r('	s:Play()\n	Debris:AddItem(s, 5)\n','	Fx.piece(s, d[5], d[6])\n	Debris:AddItem(s, 5)\n'); return s
if __name__=='__main__':
    a=sys.argv[1:3]; s=build(a if len(a)==2 else ('HANDLING_ID','SHOTS_ID'),json.load(open(sys.argv[3])) if len(sys.argv)>3 else {}); open(H+'arena/guns/GunSounds.lua','w').write(s); print('GunSounds.lua',len(s),'HANDLING_ID x%d SHOTS_ID x%d'%(s.count('HANDLING_ID'),s.count('SHOTS_ID')))
