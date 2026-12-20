import json,sys,re
sys.path.insert(0,'/tmp/claude-0/s/616169558719/scratchpad/mcp')
from vmshot import lua
# bake live Uzi tuner values into UziClient
t=lua('''local T=_G.UziTune if not T then return "none" end local function v(x) return string.format("Vector3.new(%.3f, %.3f, %.3f)",x.X,x.Y,x.Z) end
local k={} for i,e in ipairs(T.keys or {}) do k[i]={string.format("%.3f",e[1]),v(e[2])} end
return game:GetService("HttpService"):JSONEncode({grip=v(T.grip),rot=v(T.rot),sh=v(T.sh),hand=v(T.hand),arot=v(T.arot),goff=v(T.goff),shRl=T.shRl and v(T.shRl),magP=T.magP and v(T.magP),magR=T.magR and v(T.magR),keys=k,magOff=T.magOff and v(T.magOff),magRot=T.magRot and v(T.magRot),speed=T.speed,rl=T.rl and string.format("{ magOut = %.3f, drop = %.3f, newMag = %.3f, magIn = %.3f, refill = %.3f, slap = %.3f, done = %.3f }",T.rl.magOut,T.rl.drop,T.rl.newMag,T.rl.magIn,T.rl.refill,T.rl.slap,T.rl.done)})''','client')
d=json.loads(t,strict=False); r=d.get('returned',[None])[0]
if not r or r=='none': print('NO LIVE UZI TUNE'); sys.exit(1)
v=json.loads(r)
p='/home/user/ggg/arena/guns/UziClient.client.lua'; s=open(p).read()
for k in [x for x in ['grip','rot','sh','hand','arot','goff','shRl'] if v.get(x)]:
    s,n=re.subn(r'(\n\t%s = )Vector3\.new\([^)]*\),'%k, lambda m: m.group(1)+v[k]+',', s, count=1)
    print(k,v[k],n)
if v.get('magP'):
  s,n=re.subn(r'local MAG_P, MAG_R = Vector3\.new\([^)]*\), Vector3\.new\([^)]*\)', 'local MAG_P, MAG_R = %s, %s'%(v['magP'],v['magR']), s, count=1); print('mag',v['magP'],v['magR'],n)
keys=v['keys'] or []
m=re.search(r'local HAND_T = \{\n(?:\t\{[^\n]*\},\n)+\}\n',s)
lines=[]
for i,(tt,vv) in enumerate(keys):
    tt=tt.rstrip('0').rstrip('.') if '.' in tt else tt
    if tt=='' : tt='0'
    lines.append('\t{ %s, %s },\n'%(tt, 'PARK' if i in (0,len(keys)-1) else vv))
if keys: s=s[:m.start()]+'local HAND_T = {\n'+''.join(lines)+'}\n'+s[m.end():]
print('keys',len(keys))
if v.get('magOff'):
  s,n=re.subn(r'local MAG_OFF, MAG_ROT = Vector3\.new\([^)]*\), Vector3\.new\([^)]*\)','local MAG_OFF, MAG_ROT = %s, %s'%(v['magOff'],v['magRot']),s,count=1); print('magoff',n)
if v.get('speed'):
  s,n=re.subn(r'local RL_SPEED = [0-9.]+','local RL_SPEED = %g'%v['speed'],s,count=1); print('speed',n)
if v.get('rl'):
  s,n=re.subn(r'local RL = \{[^}]*\}','local RL = '+v['rl'],s,count=1); print('rl',n)
open(p,'w').write(s)
