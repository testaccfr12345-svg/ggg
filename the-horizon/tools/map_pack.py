from rlay import lua,call
import re,sys,base64,time
m=re.search(r'"mode": "(\w+)"',str(call('session_info',{},8)));print('mode',m and m.group(1));d='server' if m.group(1)=='play' else 'edit'
src=open('/home/user/ggg/the-horizon/roblox/HorizonMap.client.lua').read();assert ']==]' not in src
B='''local function b64(b) local n=buffer.len(b) local A="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" local o={} for i=0,n-1,3 do local x=buffer.readu8(b,i)*65536+(i+1<n and buffer.readu8(b,i+1) or 0)*256+(i+2<n and buffer.readu8(b,i+2) or 0) local function c(k) local v=math.floor(x/64^k)%64+1 return A:sub(v,v) end o[#o+1]=c(3)..c(2)..(i+1<n and c(1) or "=")..(i+2<n and c(0) or "=") end return table.concat(o) end '''
r=str(lua('''local SS=game:GetService("SerializationService") local rig=game.ReplicatedStorage:FindFirstChild("MapRig") or game.StarterPlayer.StarterPlayerScripts.HorizonMap:FindFirstChild("MapRig") local tool=game.StarterPack:FindFirstChild("Map")
local function N(c,n,p) local i=Instance.new(c) i.Name=n i.Parent=p return i end
local F=N("Folder","HorizonMap") local a=N("Folder","1 - Move into StarterPlayerScripts",F) local b=N("Folder","2 - Move to your tools",F)
local s=N("LocalScript","HorizonMap",a) s.Source=[==['''+src+''']==] rig:Clone().Parent=s tool:Clone().Parent=b
'''+B+'''local buf=SS:SerializeInstancesAsync({F}) return "B64:"..b64(buf)..":END"''',d,25))
x=re.search(r'B64:([A-Za-z0-9+/=]+):END',r)
if not x:print(re.sub(r'https?://\S+','URL',r)[:600],len(r));sys.exit()
raw=base64.b64decode(x.group(1));print('bytes',len(raw),raw[:16]);open('../map/out/HorizonMap.rbxm','wb').write(raw)
