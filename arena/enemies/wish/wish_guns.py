"""wish_guns.py IN_DIR OUT_DIR : the five guns send their hits through GunHit and tell the server where a shot goes"""
import sys
I,O=sys.argv[1],sys.argv[2]
def edit(f,pairs):
    s=open(I+'/'+f).read()
    for p in pairs:
        a,b=p[0],p[1]; assert s.count(a)==1,(f,s.count(a),a[:160]); s=s.replace(a,b)
    open(O+'/'+f,'w').write(s); print(f,len(s))
REQ='local Sounds = require(ReplicatedStorage:WaitForChild("GunSounds")) -- everything but the shots\n'; NEW=REQ+'local GunHit = require(ReplicatedStorage:WaitForChild("GunHit")) -- what a bullet does to somebody\n'
for f,key in(('AKClient.client.lua','AKM'),('UziClient.client.lua','MiniUzi')):
    s=open(I+'/'+f).read(); has='require(ReplicatedStorage:WaitForChild("GunConfig"))' in s
    P=[(REQ,NEW+('' if has else 'local G = require(ReplicatedStorage:WaitForChild("GunConfig")).%s\n'%key))]
    P+=[('''			remote:FireServer("hit", model, hit.Instance.Name == "Head" or hit.Instance.Name == "HeadHitbox", cf.Position, endPos, hit.Instance, hit.Normal)
			if hum.Health > 0 then
				Fx.blood(hit.Position, cf.LookVector, hit.Instance.Name == "Head", model)
			end
''','''			GunHit.send(%s, model, hum, { hit }, cf.Position, cf.LookVector)
'''%('G' if not has else 'G')),('	remote:FireServer("shot")\n','	remote:FireServer("shot", camera.CFrame.LookVector)\n')]
    P.append(('	local endPos = hit and hit.Position or (cf.Position + dir)\n',''))
    edit(f,P)
for f in('PistolClient.client.lua','DeagleClient.client.lua'):
    edit(f,[(REQ,NEW),('''			remote:FireServer("hit", model, hit.Instance.Name == "Head", cam.Position, hit.Position, hit.Instance, hit.Normal)
			if h.Health > 0 then
				Fx.blood(hit.Position, dir, hit.Instance.Name == "Head", model)
			end
''','''			GunHit.send(G, model, h, { hit }, cam.Position, dir)
'''),('	remote:FireServer("shot")\n','	remote:FireServer("shot", camera.CFrame.LookVector)\n')])
edit('ShotgunClient.client.lua',[(REQ,NEW+'local G = require(ReplicatedStorage:WaitForChild("GunConfig")).R870\n'),
('''				local e = hits[model] or { n = 0, head = 0, hit = hit }
				e.n += 1
				if hit.Instance.Name == "Head" or hit.Instance.Name == "HeadHitbox" then e.head += 1 end
				hits[model] = e
''','''				local e = hits[model] or { hum = h }
				table.insert(e, hit)
				hits[model] = e
'''),('''		remote:FireServer("hit", model, e.head > 0, cf.Position, e.hit.Position, e.hit.Instance, e.hit.Normal, e.n, e.head)
		Fx.blood(e.hit.Position, cf.LookVector, e.n > 4, model)
''','''		GunHit.send(G, model, e.hum, e, cf.Position, cf.LookVector)
'''),('	remote:FireServer("shot")\n','	remote:FireServer("shot", camera.CFrame.LookVector)\n')])
