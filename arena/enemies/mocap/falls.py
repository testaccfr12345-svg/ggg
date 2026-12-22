"""falls.py OUT name:from:to:count ... : falls stay in the world (camera follows nothing), side and front of where he starts"""
import sys,os; os.chdir('/tmp/claude-0/s/616169558719/scratchpad/npc/pose'); sys.path[:0]=['/tmp/claude-0/s/616169558719/scratchpad/npc/pose','/tmp/claude-0/s/616169558719/scratchpad/npc/mocap']
import numpy as np
from npcdraw import *
import r6
from mocap import clip
out=sys.argv[1]; J=[a.split(':') for a in sys.argv[2:]]; n=max(int(j[3]) for j in J); W,Hh=118,112; o=Image.new('RGB',((W+1)*n,(Hh+1)*2*len(J)),(16,16,20))
for a,j in enumerate(J):
    c=clip(j[0]); b=r6.body(c); idx=np.clip(np.linspace(float(j[1])*c['fps'],float(j[2])*c['fps'],int(j[3])).astype(int),0,c['T']-1); R=r6.rigs(c,idx,b=b); z=R[0]['torso'][:3,2]*np.array([1,0,1]); z/=np.linalg.norm(z); Rm=np.stack([np.cross([0,1,0],z),[0,1,0],z],0); mid=R[len(R)//2]['torso'][:3,3]*np.array([1,0,1]); q=r6.M(Rm,-Rm@mid)
    for i,r in enumerate(R):
        r={k:q@m for k,m in r.items()}
        for v,(az,el) in enumerate(((90,8),(20,14))):
            im=shot2(r,az,el,W=W,Hh=Hh,dist=15,fov=34,look=(0,2.2,0)); ImageDraw.Draw(im).text((2,1),'%s%.2f'%(j[0]+' ' if i==0 else '',idx[i]/c['fps']) if v==0 else '',fill=(255,220,80),font=V.font(10)); o.paste(im,(i*(W+1),(a*2+v)*(Hh+1)))
o.save(out); print(o.size)
