from rlay import lua,call
import re,sys,base64
m=re.search(r'"mode": "(\w+)"',str(call('session_info',{},8))).group(1);d='server' if m=='play' else 'edit';print('mode',m)
b=base64.b64encode(open('../map/out/HorizonMap.rbxm','rb').read()).decode()
U='''local function un(s) local A="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" local M={} for i=1,64 do M[A:byte(i)]=i-1 end local pad=s:sub(-2)=="==" and 2 or s:sub(-1)=="=" and 1 or 0 local n=#s/4*3-pad local o=buffer.create(n) local p=0 for i=1,#s,4 do local a,b,c,e=s:byte(i,i+3) local v=M[a]*262144+M[b]*4096+(M[c] or 0)*64+(M[e] or 0) for k=2,0,-1 do if p<n then buffer.writeu8(o,p,math.floor(v/256^k)%256) p+=1 end end end return o end '''
G='''local F=game:GetService("SerializationService"):DeserializeInstancesAsync(un("'''+b+'''"))[1] '''
if sys.argv[1]=='check':
    print(re.sub(r'https?://\S+','URL',str(lua(U+G+'''
local P={"ClassName","Name","Size","MeshId","TextureID","CastShadow","CanCollide","CanTouch","CanQuery","Massless","Anchored","Transparency","DoubleSided","Material","Color","CFrame","HasSkinnedMesh","RequiresHandle","CanBeDropped","Grip","ColorMap","NormalMap","RoughnessMap","MetalnessMap","AlphaMode"}
local bad,n={},0 local function cmp(a,b) n+=1 for _,k in ipairs(P) do local o1,x=pcall(function() return a[k] end) local o2,y=pcall(function() return b[k] end) if o1~=o2 or (o1 and x~=y and tostring(x)~=tostring(y)) then table.insert(bad,a.Name.."."..k.." "..tostring(x).." / "..tostring(y)) end end local q=b:GetChildren() if #a:GetChildren()~=#q then table.insert(bad,"kids "..a.Name) end for _,c in ipairs(a:GetChildren()) do local e=b:FindFirstChild(c.Name) if e then cmp(c,e) else table.insert(bad,"missing "..c.Name) end end end
local S=F["1 - Move into StarterPlayerScripts"].HorizonMap cmp(S.MapRig,game.ReplicatedStorage.MapRig) cmp(F["2 - Move to your tools"].Map,game.StarterPack.Map)
return "compared "..n.." differences "..#bad.." "..table.concat(bad," | ",1,math.min(#bad,8)).." | script letters "..#S.Source.." disabled "..tostring(S.Disabled)''',d,25)))[:900])
else:
    print(re.sub(r'https?://\S+','URL',str(lua(U+G+'''
local SP=game.StarterPlayer.StarterPlayerScripts for _,o in ipairs({SP:FindFirstChild("HorizonMap"),game.ReplicatedStorage:FindFirstChild("MapRig"),game.StarterPack:FindFirstChild("Map")}) do o:Destroy() end
F["1 - Move into StarterPlayerScripts"].HorizonMap.Parent=SP F["2 - Move to your tools"].Map.Parent=game.StarterPack return "placed from the file "..tostring(SP.HorizonMap:FindFirstChild("MapRig")~=nil).." old rig gone "..tostring(game.ReplicatedStorage:FindFirstChild("MapRig")==nil)''','edit',25)))[:500])
