"""look.py OUT name:from:to:count ... : contact sheet, one clip per two rows (from the side, from the front)"""
import sys,os; os.chdir('/tmp/claude-0/s/616169558719/scratchpad/npc/pose'); sys.path[:0]=['/tmp/claude-0/s/616169558719/scratchpad/npc/pose','/tmp/claude-0/s/616169558719/scratchpad/npc/mocap']
import numpy as np
from npcdraw import *
import r6
from mocap import clip
out=sys.argv[1]; J=[a.split(':') for a in sys.argv[2:]]; n=max(int(j[3]) for j in J); W,Hh=104,132; o=Image.new('RGB',((W+1)*n,(Hh+1)*2*len(J)),(16,16,20))
for a,j in enumerate(J):
    c=clip(j[0]); b=r6.body(c); idx=np.clip(np.linspace(float(j[1])*c['fps'],float(j[2])*c['fps'],int(j[3])).astype(int),0,c['T']-1); L,sp=r6.local(c,b,idx); fall=len(j)>4
    for i,r in enumerate(L):
        y=min((m@np.array([sx*.5,-1,sz*.5,1]))[1] for m in(r['rl'],r['ll']) for sx in(-1,1) for sz in(-1,1))
        for v,(az,el) in enumerate(((90,5),(8,8))):
            im=shot2(r,az,el,W=W,Hh=Hh,dist=13,fov=30,look=(0,2.7,0)); ImageDraw.Draw(im).text((2,1),('%s %.1fst/s'%(j[0],sp[idx[i]]) if i==0 and v==0 else '%.2f'%(idx[i]/c['fps']) if v==0 else ''),fill=(255,220,80),font=V.font(10)); o.paste(im,(i*(W+1),(a*2+v)*(Hh+1)))
o.save(out); print(o.size)
