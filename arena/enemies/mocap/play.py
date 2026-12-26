"""play.py OUT loop:speed:stretch[:pictures] ... : a loop played by the soldier at a game speed (studs/s), feet stay on the ground. Two rows each (side, front). Prints how much the feet slide"""
import sys,os; os.chdir('/tmp/claude-0/s/616169558719/scratchpad/npc/pose'); sys.path[:0]=['/tmp/claude-0/s/616169558719/scratchpad/npc/pose','/tmp/claude-0/s/616169558719/scratchpad/npc/mocap']
import numpy as np,json
from npcdraw import *
import r6
from loops import ev
from scipy.spatial.transform import Rotation as Ro
L=json.load(open('/tmp/claude-0/s/616169558719/scratchpad/npc/mocap/loops.json'))
eul=lambda x,y,z:Ro.from_euler('YXZ',[y,x,z]).as_matrix()
def leg(H,F,fwd): # from the hip joint H to the middle of the sole F: a straight block that slides up into the hip when the knee is bent
    d=F-H; n=np.linalg.norm(d); d=d/n; u=-d; r=np.cross(fwd,u); r/=np.linalg.norm(r); R=np.stack([r,u,np.cross(r,u)],-1); return r6.M(R,F+u*1.0),n
def pose(l,ph,k=1.0,chest=.5,amp=1.0):
    v={a:float(b) for a,b in ev(l,ph).items()}; R=eul(*[(1-chest)*v['pel_'+a]+chest*v['che_'+a] for a in 'xyz']); hip=np.array([v['hip_x'],2+v['hip_y'],v['hip_z']*k]); S={}
    for s,x in(('r',.5),('l',-.5)):
        F=hip+np.array([v['f%s_x'%s],v['f%s_y'%s]-.17,v['f%s_z'%s]*k]); F[1]=max(F[1],0); S[s]=F
    out={}
    for it in range(4): # the block's lower edge may not go into the ground, the hips come down when a standing leg is too short
        T=r6.M(R,hip+R@np.array([0,1,0])); need=0
        for s,x in(('r',.5),('l',-.5)):
            H=hip+R@np.array([x,0,0]); m,n=leg(H,S[s],np.array([0,0,-1.])); low=min((m@np.array([sx*.5,-1,sz*.5,1]))[1] for sx in(-1,1) for sz in(-1,1)); S[s][1]+=max(0,-low); out[s+'l']=m
            if low<.06 and n>2.02: need=max(need,n-2.0)
        hip[1]-=need*.9
    out['torso']=T; Hd=eul(v['head_x'],v['head_y'],v['head_z']); nk=hip+R@np.array([0,2.0,0]); out['head']=r6.M(Hd,nk+Hd@np.array([0,.5,0]))
    for s,x in(('r',1.5),('l',-1.5)):
        sh=hip+R@np.array([x,1.8,0]); h=hip+np.array([v['h%s_%s'%(s,a)] for a in 'xyz']); d=h-sh; d/=np.linalg.norm(d); out[s+'a']=r6.M(r6.frame(R[:,0],-d),sh+d*.8)
    return out
def slide(l,speed,k): # how far the touching edge of a foot moves over the ground while it carries him
    n=240; st=l['stride']*k; P=[pose(l,i/n,k) for i in range(n)]; res=[]
    for s in 'rl':
        E=np.array([[(p[s+'l']@np.array([0,-1,z,1]))[:3]+np.array([0,0,-st*i/n]) for z in(-.5,.5)] for i,p in enumerate(P)]); dn=E[:,:,1]<.05; mv=0
        for i in range(1,n):
            for e in(0,1):
                if dn[i,e] and dn[i-1,e] and E[i,e,1]<=E[i,1-e,1]+.02: mv+=np.linalg.norm((E[i,e]-E[i-1,e])[[0,2]])
        res.append(mv)
    return res
if __name__=='__main__':
    out=sys.argv[1]; J=[a.split(':') for a in sys.argv[2:]]; n=max(int(j[3]) if len(j)>3 else 12 for j in J); W,Hh=112,136; o=Image.new('RGB',((W+1)*n,(Hh+1)*2*len(J)),(16,16,20))
    for a,j in enumerate(J):
        l=L[j[0]]; sp,k=float(j[1]),float(j[2]); cyc=l['stride']*k/sp; sl=slide(l,sp,k); print('%s at %.1f studs/s: one stride %.2f s (%.1f steps/s, real one %.2f s), feet slide %.2f and %.2f studs per step'%(j[0],sp,cyc,2/cyc,l['cycle'],*sl))
        for i in range(n):
            r=pose(l,i/n,k)
            for v,(az,el) in enumerate(((90,5),(12,8))): im=shot2(r,az,el,W=W,Hh=Hh,dist=13,fov=30,look=(0,2.7,0)); ImageDraw.Draw(im).text((2,1),('%s %.2fs'%(j[0],cyc) if i==0 else '%.2f'%(i/n)) if v==0 else '',fill=(255,220,80),font=V.font(10)); o.paste(im,(i*(W+1),(a*2+v)*(Hh+1)))
    o.save(out); print(o.size)
