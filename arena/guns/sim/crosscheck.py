"""does every bullet land inside the crosshair the player saw when the shot went off? all guns: standing, full auto, walking, jumping"""
import os,json,subprocess,numpy as np,suite
from concurrent.futures import ThreadPoolExecutor
G=suite.REPO+'/guns'
P='''local g = player.PlayerGui:FindFirstChild("Crosshair") if not g then return { -1, 0, 0, 0 } end local m = g.Middle local r = 0
if m.Ring.Visible then for _, c in m.Ring:GetChildren() do for _, x in c:GetChildren() do if x.ClassName == "Frame" then r = math.max(r, x.Size.X.Offset / 2) end end end else for _, x in m.Cross:GetChildren() do r = math.max(r, math.abs(x.Position.X.Offset) - (x.Size.X.Offset - 2) / 2) end end
return { g.Enabled and 1 or 0, m.Position.X.Offset, m.Position.Y.Offset, r }'''
def job(k):
    g=suite.GUNS[k]; ev=[[0.1,'equip',g['tool']]]; auto=k in('AKM','UZI'); t=1.7
    def burst(t0,n):
        if auto: return [[t0,'fire_down'],[t0+.55,'fire_up']]
        gap={'R870':1.1,'DEAGLE':.4}.get(k,.2); return [x for i in range(n) for x in([t0+i*gap,'fire_down'],[t0+i*gap+.05,'fire_up'])]
    n=2 if k=='R870' else 5; L=2.6 if k=='R870' else 2.0
    ev+=burst(t,n); ev+=[[t+L,'move',0,-1]]+burst(t+L+.3,n)+[[t+2*L+.2,'move',0,0]]; tj=t+2*L+.7; ev+=[[tj,'jump']]+burst(tj+.08,1)
    b='runs/cc_'+k; sc=dict(name='cc',gun=k,fps=60,dur=tj+1.6,rays=True,probe='local player = game.Players.LocalPlayer '+P,events=sorted(ev,key=lambda e:e[0]),scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',G+'/'+g['script']],modules={x:G+'/%s.lua'%x for x in('GunConfig','GunMotion','R870_AnimData','GunFx')}); open(b+'.sc','w').write(json.dumps(sc)); r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=50); d=json.load(open(b+'.json')); os.remove(b+'.json')
    E=[l[2][:260] for l in d['logs'] if l[1]=='error']; F=[f for f in d['frames'] if f.get('probe')]; T=np.array([f['t'] for f in F]); f0=207/np.tan(np.radians(35)); out=0; tot=0; worst=-99; rs=[]; gaps={}
    for l in d['logs']:
        if l[1]!='ray': continue
        i=np.searchsorted(T,l[0]-1e-4)-1; f=F[i]; c=np.array(f['cam']); R=c[3:].reshape(3,3); q=R.T@np.array(l[3]); x,y=448+f0*q[0]/-q[2],207-f0*q[1]/-q[2]; en,mx,my,r=f['probe']; e=np.hypot(x-mx,y-my); tot+=1; m=e-r*(1.42 if k in('AKM','UZI') else 1); worst=max(worst,m); out+=m>1.5; rs.append((r,abs(mx-448),abs(my-207)))
    rest=min(F,key=lambda f:abs(f['t']-1.6))['probe']; hid=min(F,key=lambda f:abs(f['t']-.05))['probe']; rs=np.array(rs); return '%-6s bullets %3d outside %d, worst %.1f px over the edge | gap at rest %.0f, biggest %.0f px | middle moves up to %.0f px with the shake | hidden without a gun: %s | %s'%(k,tot,out,worst,rest[3],max(f['probe'][3] for f in F),max(rs[:,1].max(),rs[:,2].max()),hid[0]==0,E[:1] or 'no errors')
with ThreadPoolExecutor(4) as ex: print('\n'.join(ex.map(job,('AKM','UZI','USP','USPSD','DEAGLE','R870'))))
