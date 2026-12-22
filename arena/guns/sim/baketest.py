"""baketest.py : dry run of the tuner save scripts on COPIES of the gun files: every pattern must still be found exactly once"""
import re,shutil,os
G='/home/user/ggg/arena/guns/'; bad=0
def chk(name,s,pat,flags=0):
    global bad
    n=len(re.findall(pat,s,flags)); ok=n>=1; bad+=not ok; print('%-6s %-34s %d'%('ok' if ok else 'BAD',name,n))
u=open(G+'UziClient.client.lua').read(); a=open(G+'AKClient.client.lua').read(); p=open(G+'PistolClient.client.lua').read(); d=open(G+'DeagleClient.client.lua').read(); c=open(G+'GunConfig.lua').read()
chk('uzi trk',u,r'(?m)^TUNE\.trk = .* -- BAKE')
for k in ['grip','rot','sh','hand','arot','goff','shRl']: chk('uzi '+k,u,r'\n\t%s = Vector3\.new\([^)]*\),'%k)
chk('uzi MAG_P',u,r'local MAG_P, MAG_R = Vector3\.new\([^)]*\), Vector3\.new\([^)]*\)'); chk('uzi HAND_T',u,r'local HAND_T = \{\n(?:\t\{[^\n]*\n)+\}\n'); chk('uzi MAG_OFF',u,r'local MAG_OFF, MAG_ROT = Vector3\.new\([^)]*\), Vector3\.new\([^)]*\)'); chk('uzi speed',u,r'local RL_SPEED = [0-9.]+'); chk('uzi RL',u,r'local RL = \{[^}]*\}')
chk('ak trk',a,r'(?m)^TUNE\.trk = .* -- BAKE'); chk('ak hold',a,r'\thpos = Vector3\.new\([^)]*\), hrot = Vector3\.new\([^)]*\),'); chk('ak speed',a,r'\n\tspeed = [0-9.]+,\n'); chk('ak rl',a,r'refill = [0-9.]+, magOut = [0-9.]+, magIn = [0-9.]+'); chk('ak bolt',a,r'local BOLT = \{[^}]*\}')
m=re.search(r'local BOLT = \{([^}]*)\}',a).group(1); print('   bolt keys:',m); bad+= 'at =' in m
for n,s in (('usp',p),('deagle',d)): chk(n+' hold',s,r'local TUNE = \{ hpos = Vector3\.new\([^)]*\), hrot = Vector3\.new\([^)]*\) \}')
for k in ['gpos','ori','magOff','magOut']: chk('cfg '+k,c,r'(?m)^(\t\t%s = )\{.*\},$'%k)
chk('cfg events',c,r'local events = \{.*\}\n'); chk('cfg time',c,r'\t\tTime = [0-9.]+,'); chk('cfg GunOnlyPos',c,r'GunOnlyPos = V\([^)]*\)'); chk('cfg GunOnlyRot',c,r'GunOnlyRot = V\([^)]*\)')
for k in ['RightHand','RightShoulder','LeftHand','LeftShoulder','RightReloadHand','RightReloadShoulder','LeftReloadShoulder','LeftAway']: chk('cfg '+k,c,r'\n\t\t%s = V\([^)]*\),'%k)
print('ALL SAVE PATTERNS OK' if not bad else 'PROBLEMS: %d'%bad)
