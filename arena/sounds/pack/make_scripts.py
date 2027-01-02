"""make_scripts.py [folder] : base/ (the scripts as they are in the repo) -> arena/ (the changed ones)
Every replaced text must be there exactly once, so with a newer copy of the repo it either works or complains. GunSounds.lua is made by make_list.py"""
import os,sys
H=os.path.dirname(os.path.abspath(__file__))+'/'; B=sys.argv[1].rstrip('/')+'/' if len(sys.argv)>1 else H+'base/'
class F:
    def __init__(s,p): s.p=p; s.t=open(B+p).read()
    def r(s,a,b,n=1): assert s.t.count(a)==n,(s.p,s.t.count(a),a[:150]); s.t=s.t.replace(a,b); return s
    def cut(s,a,b,new=''): # from a up to (not with) b
        assert s.t.count(a)==1,(s.p,s.t.count(a),a[:90]); i=s.t.index(a); j=s.t.index(b,i); s.t=s.t[:i]+new+s.t[j:]; return s
    def done(s): os.makedirs(os.path.dirname(H+'arena/'+s.p),exist_ok=True); open(H+'arena/'+s.p,'w').write(s.t); print(s.p,len(s.t))
SS='local SoundService = game:GetService("SoundService")\n'
WAS='(ReplicatedStorage:WaitForChild("GunSounds")) -- everything but the shots\n'; NOW='(ReplicatedStorage:WaitForChild("GunSounds")) -- everything you hear\n'
# ---------------- GunFx: plays one piece of a packed file, stops it in the silence behind it
f=F('guns/GunFx.lua')
f.r('''local voices = {} -- sound -> eight copies that take turns, so nothing piles up in full auto
function GunFx.bang(sound, pitch) -- plays a shot
''','''-- Many sounds lie one after the other in one file (few uploads). This plays one of them and stops it in the silence before the next one
local over = {} -- sound -> when to stop. A newer play of the same sound moves it, so that one is never cut
function GunFx.piece(s, start, length)
	s.TimePosition = start or 0
	s:Play()
	over[s] = length and os.clock() + length / s.PlaybackSpeed + 0.1 or nil -- 0.1: a phone may begin a little late
end
local voices = {} -- sound -> eight copies that take turns, so nothing piles up in full auto
function GunFx.bang(sound, pitch, start, length) -- plays a shot
''').r('''	s.PlaybackSpeed, s.Volume, s.TimePosition = pitch, sound.Volume, 0
	s:Play()
''','''	s.PlaybackSpeed, s.Volume = pitch, sound.Volume
	GunFx.piece(s, start, length)
''').r('''		host.Parent = camera
	end
	local g = held
''','''		host.Parent = camera
	end
	for s, t in pairs(over) do
		if now > t then
			over[s] = nil
			s:Stop()
		end
	end
	local g = held
''').done()
# ---------------- AKM
f=F('guns/AKClient.client.lua'); f.r(SS,'').r(WAS,NOW)
f.r('	Sounds = { Shot = { "rbxassetid://92548218332516", 1.5 }, Tail = { "rbxassetid://128307833126881", 0.15 } },\n','')
f.cut('local sounds = {}\n','S.bloom, S.clickAt = 0, 0\n').cut('local TAIL_VOLUME','local GUN_NAME')
f.r('			play("Tail", 0.97 + math.random() * 0.06)\n','			Sounds.echo("tail_rifle")\n').r('	play("Shot", 0.96 + math.random() * 0.08)\n','	Sounds.shot("ak_shot")\n')
# the bolt is pulled in the empty reload (clock 1.15) and in the first draw (clock 1): each gets its own start, so both hits land in both
f.r('''	{ Sounds.before("ak_bolt_back", BOLT_AT + 0.455, 1.07), function() Sounds.play("ak_bolt_back") end }, -- 1.07: between the clock of the reload and the one of the first draw
	{ Sounds.before("ak_bolt_fwd", BOLT_AT + BOLT.slam, 1.07), function() Sounds.play("ak_bolt_fwd") end },
}
table.sort(BOLT_EV, function(a, b) return a[1] < b[1] end)
''','}\n').r('local BOLT_EV = { -- what is heard and felt when the bolt is pulled\n','local BOLT_EV = { -- what is felt when the bolt is pulled\n').r('''	if S.empty then
		for i, e in ipairs(BOLT_EV) do
''','''	if S.empty then
		heard("ak_bolt_back", BOLT_AT + 0.455)
		heard("ak_bolt_fwd", BOLT_AT + BOLT.slam)
		for i, e in ipairs(BOLT_EV) do
''').r('''-- a gun that was just picked up: the hand comes from below straight to the bolt and pulls it
''','''-- a gun that was just picked up: the hand comes from below straight to the bolt and pulls it
local FIRST_EV = {
	BOLT_EV[1], BOLT_EV[2],
	{ Sounds.before("ak_bolt_back", BOLT_AT + 0.455), function() Sounds.play("ak_bolt_back") end },
	{ Sounds.before("ak_bolt_fwd", BOLT_AT + BOLT.slam), function() Sounds.play("ak_bolt_fwd") end },
}
table.sort(FIRST_EV, function(a, b) return a[1] < b[1] end)
''').r('elbow = PATH.elbow, events = BOLT_EV }','elbow = PATH.elbow, events = FIRST_EV }').done()
# ---------------- Uzi
f=F('guns/UziClient.client.lua'); f.r(SS,'').r(WAS,NOW)
f.cut('	-- TEMP: AK sounds pitched up','}\n').cut('local sounds = {}\n','S.bloom, S.clickAt = 0, 0\n').cut('local TAIL_VOLUME','local GUN_NAME')
f.r('			play("Tail", 1.12 + math.random() * 0.06)\n','			Sounds.echo("tail_rifle", 0.7)\n').r('	play("Shot", CFG.ShotPitch * (0.96 + math.random() * 0.08))\n','	Sounds.shot("uzi_shot")\n')
f.r('''	events = { { Sounds.before("uzi_mag_in", 0.42), function()
		Sounds.play("uzi_mag_in", 0.8)
	end }, {''','''	events = { { Sounds.before("uzi_slap", 0.42), function()
		Sounds.play("uzi_slap")
	end }, {''')
f.r('	heard("uzi_mag_out", RL.magOut)\n','	heard("uzi_reach", 0.335)\n	heard("uzi_mag_out", RL.magOut)\n').r('	heard("uzi_grab", RL.done)\n','	heard("uzi_grab", 2.46) -- the gun stops in the hand\n')
f.r('		Sounds.play("draw_pistol")\n','		Sounds.play("draw_pistol", 0.7) -- only one hand\n').done()
# ---------------- pistols
for p,k,shot,late,why in(('PistolClient','usp','S.sd and "usp_sd" or "usp_shot"','',''),('DeagleClient','de','"de_shot"',' and now >= S.drawAt + 0.03',' -- heavy: the left hand arrives later')):
    f=F('guns/'+p+'.client.lua'); f.r(SS,'').r(WAS,NOW).cut('local FX = {\n','local function rad(v)\n','\n').cut('local shotSound = ','local S = { known')
    f.cut('	Fx.bang(S.sd and shotSoundSD','	if not S.sd then\n','	Sounds.shot(%s)\n'%shot)
    f.r('''			tailSound.PlaybackSpeed = 0.97 + math.random() * 0.06
			tailSound.Volume = Fx.echo(FX.Tail[2])
			tailSound.TimePosition = 0
			tailSound:Play()
''','			Sounds.echo("tail_pistol")\n')
    f.r('local HEARD = { %s_mag_out = 0.200, %s_mag_touch = 0.790,'%(k,k),'local HEARD = { %s_slide_back = 0.130, %s_mag_out = 0.200, %s_mag_touch = 0.690,'%(k,k,k))
    f.r('''	for sound, at in pairs(HEARD) do
		table.insert(S.events, { Sounds.before(sound, at), sound })
	end
''','''	for sound, at in pairs(HEARD) do
		if sound ~= "%s_slide_back" or name == "ReloadTactical" then -- empty: the slide is back already
			table.insert(S.events, { Sounds.before(sound, at), sound })
		end
	end
'''%k).r('''	if HEARD[name] then
		Sounds.play(name)
''','''	if HEARD[name] then
		Sounds.play(name, name == "%s_slide_back" and 0.56 or 1) -- softer than in the first draw
'''%k)
    f.r('''	draw:up(S.drawAt)
	grip:to''','''	draw:up(S.drawAt)
	S.rising = true
	grip:to''').r('			draw:up(now)\n','			draw:up(now)\n			S.rising = true\n')
    f.r('''	folder.Parent = camera
	if not TUNE.viewCF then camera''','''	folder.Parent = camera
	if S.rising%s then%s
		S.rising = false
		Sounds.play("draw_pistol")
	end
	if not TUNE.viewCF then camera'''%(late,why)).done()
# ---------------- shotgun
f=F('guns/ShotgunClient.client.lua'); f.r(SS,'').r(WAS,NOW).cut('local SFX = {\n','\nlocal S = { cam').cut('local function newSound(','local function dryClick()\n')
f.r('	Fx.bang(shotSound, 0.96 + math.random() * 0.08)\n','	Sounds.shot("sg_shot")\n').r('''		tailSound.PlaybackSpeed = 0.84 + math.random() * 0.05
		tailSound.Volume = Fx.echo(0.2)
		tailSound.TimePosition = 0
		tailSound:Play()
''','		Sounds.echo("tail_shotgun")\n').done()
# ---------------- soldier
f=F('enemies/SoldierAnim.client.lua'); f.cut('local SND = {\n','local LIMBS').cut('local function sound(id,','-- ===== finding the parts')
f.r('	sound(SND.shot, sp, 1.3, 0.97 + math.random() * 0.06, 450)\n','	Sounds.at(sp, "ak_far", 1, 8, 450)\n').done()
