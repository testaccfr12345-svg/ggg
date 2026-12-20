# bake live GunTuner values for Uzi, AKM and USP into the scripts (run before stopping Play)
import json,sys,re,subprocess
sys.path.insert(0,'/tmp/claude-0/s/616169558719/scratchpad/mcp')
from vmshot import lua
subprocess.run(['python3','/tmp/claude-0/s/616169558719/scratchpad/mcp/uzi_bake.py'])
SER=r'''local function v(x) return string.format("Vector3.new(%.3f, %.3f, %.3f)",x.X,x.Y,x.Z) end
local function V(x) return string.format("V(%.3f, %.3f, %.3f)",x.X,x.Y,x.Z) end
local function ser(trk, order) local parts={} for _,n in ipairs(order) do local ks={} for _,k in ipairs(trk[n]) do table.insert(ks,string.format("{ %.3f, %s }",k[1],v(k[2]))) end table.insert(parts,n.." = { "..table.concat(ks,", ")..(#ks>0 and " " or "").."}") end return "{ "..table.concat(parts,", ").." }" end
local function track(tr) local ks={} for _,k in ipairs(tr) do local val=typeof(k[2])=="Vector3" and V(k[2]) or string.format("%.3f",k[2]) table.insert(ks,string.format("{ %.3f, %s%s }",k[1],val,k[3] and (', "'..k[3]..'"') or "")) end return "{ "..table.concat(ks,", ").." }" end
'''
def get(code):
    t=lua(SER+code,'client'); d=json.loads(t,strict=False); r=d.get('returned',[None])[0]
    return json.loads(r) if r and r!='none' else None
# Uzi tracks
u=get('''local T=_G.UziTune if not T or not T.trk then return "none" end return game:GetService("HttpService"):JSONEncode({trk=ser(T.trk,{"hand","mag","magR","gun","gunR"})})''')
if u:
    p='/home/user/ggg/arena/guns/UziClient.client.lua'; s=open(p).read()
    s,n=re.subn(r'(?m)^TUNE\.trk = .* -- BAKE', lambda m:'TUNE.trk = '+u['trk']+' -- BAKE', s); print('uzi trk',n); open(p,'w').write(s)
# AK
a=get('''local T=_G.AKTune if not T then return "none" end return game:GetService("HttpService"):JSONEncode({trk=ser(T.trk,{"gun","gunR","hand","mag","rhand"}),hpos=v(T.hpos),hrot=v(T.hrot),speed=T.speed,rl=string.format("refill = %.3f, magOut = %.3f, magIn = %.3f",T.rl.refill,T.rl.magOut,T.rl.magIn),bolt=string.format("local BOLT = { T = %.3f, pull = %.3f, release = %.3f, slam = %.3f }",T.bolt.T,T.bolt.pull,T.bolt.release,T.bolt.slam)})''')
if a:
    p='/home/user/ggg/arena/guns/AKClient.client.lua'; s=open(p).read()
    s,n1=re.subn(r'(?m)^TUNE\.trk = .* -- BAKE', lambda m:'TUNE.trk = '+a['trk']+' -- BAKE', s)
    s,n2=re.subn(r'\thpos = Vector3\.new\([^)]*\), hrot = Vector3\.new\([^)]*\),', lambda m:'\thpos = %s, hrot = %s,'%(a['hpos'],a['hrot']), s, count=1)
    s,n3=re.subn(r'\n\tspeed = [0-9.]+,\n', lambda m:'\n\tspeed = %g,\n'%a['speed'], s, count=1)
    s,n4=re.subn(r'refill = [0-9.]+, magOut = [0-9.]+, magIn = [0-9.]+', lambda m:a['rl'], s, count=1)
    s,n5=re.subn(r'local BOLT = \{[^}]*\}', lambda m:a['bolt'], s, count=1)
    print('ak',n1,n2,n3,n4,n5); open(p,'w').write(s)
# USP
pz=get('''local T=_G.PistolTune if not T then return "none" end local A=T.anims.ReloadTactical local Vw=T.V
local ev={} for i,e in ipairs(A.events) do ev[i]=string.format('{ %.3f, "%s" }',e[1],e[2]) end
return game:GetService("HttpService"):JSONEncode({hpos=v(T.hpos),hrot=v(T.hrot),gpos=track(A.gpos),ori=track(A.ori),magOff=track(A.magOff),magOut=track(A.magOut),ev=ev,Time=A.Time,gop=V(A.GunOnlyPos),gor=V(A.GunOnlyRot),
RightHand=V(Vw.RightHand),RightShoulder=V(Vw.RightShoulder),LeftHand=V(Vw.LeftHand),LeftShoulder=V(Vw.LeftShoulder),RightReloadHand=V(Vw.RightReloadHand),RightReloadShoulder=V(Vw.RightReloadShoulder),LeftReloadShoulder=V(Vw.LeftReloadShoulder),LeftAway=V(Vw.LeftAway)})''')
if pz:
    p='/home/user/ggg/arena/guns/PistolClient.client.lua'; s=open(p).read()
    s,n=re.subn(r'local TUNE = \{ hpos = Vector3\.new\([^)]*\), hrot = Vector3\.new\([^)]*\) \}', lambda m:'local TUNE = { hpos = %s, hrot = %s }'%(pz['hpos'],pz['hrot']), s, count=1); print('usp hold',n); open(p,'w').write(s)
    p='/home/user/ggg/arena/guns/GunConfig.lua'; s=open(p).read()
    for k in ['gpos','ori','magOff','magOut']:
        s,n=re.subn(r'(?m)^(\t\t%s = )\{.*\},$'%k, lambda m:m.group(1)+pz[k]+',', s, count=1); print(k,n)
    s,n=re.subn(r'local events = \{.*\}\n', lambda m:'local events = { '+', '.join(pz['ev'][:3])+' }\n', s, count=1); print('ev',n)
    if len(pz['ev'])>3:
        s,n=re.subn(r'table\.insert\(events, \{ [0-9.]+, "SlideHome" \}\)', lambda m:'table.insert(events, '+pz['ev'][3]+')', s, count=1); print('slidehome',n)
    s,n=re.subn(r'\t\tTime = [0-9.]+,', lambda m:'\t\tTime = %g,'%pz['Time'], s, count=1); print('time',n)
    s,n=re.subn(r'GunOnlyPos = V\([^)]*\)', lambda m:'GunOnlyPos = '+pz['gop'], s, count=1)
    s,n=re.subn(r'GunOnlyRot = V\([^)]*\)', lambda m:'GunOnlyRot = '+pz['gor'], s, count=1)
    for k in ['RightHand','RightShoulder','LeftHand','LeftShoulder','RightReloadHand','RightReloadShoulder','LeftReloadShoulder','LeftAway']:
        s,n=re.subn(r'(\n\t\t%s = )V\([^)]*\),'%k, lambda m:m.group(1)+pz[k]+',', s, count=1); print(k,n)
    open(p,'w').write(s)
