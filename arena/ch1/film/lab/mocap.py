"""mocap.py : reads the CMU motion capture clips (BVH) and lays them on the soldier's six blocks.
clip(name) -> dict(P joints -> [T,3] metres, R joints -> [T,3,3], fps). r6(c) -> list of rigs (world matrices in studs) that npcdraw can draw.
Data: CMU Graphics Lab Motion Capture Database, BVH conversion by B. Hahne: free to use, also in products that are sold; only the data itself may not be resold."""
import numpy as np,os,re,paths
D=os.path.dirname(os.path.abspath(__file__))
def parse(f):
    s=open(f).read().split('MOTION'); J=[];stack=[];cur=None
    for l in s[0].split('\n'):
        w=l.split()
        if not w: continue
        if w[0] in('ROOT','JOINT'): J.append(dict(name=w[1],par=stack[-1] if stack else -1,ch=[])); cur=len(J)-1
        elif w[0]=='End': J.append(dict(name=J[cur]['name']+'_end',par=cur,ch=[])); cur=len(J)-1
        elif w[0]=='OFFSET': J[cur]['off']=np.array([float(x) for x in w[1:4]])
        elif w[0]=='CHANNELS': J[cur]['ch']=w[2:]
        elif w[0]=='{': stack.append(cur)
        elif w[0]=='}': stack.pop(); cur=stack[-1] if stack else None
    m=s[1].split('\n'); i=next(k for k,l in enumerate(m) if l.startswith('Frame Time')); dt=float(m[i].split(':')[1]); X=np.array([l.split() for l in m[i+1:] if l.strip()],float)
    return J,X,1/dt
def rot(ax,a):
    a=np.radians(a); c,s=np.cos(a),np.sin(a); o,z=np.ones_like(a),np.zeros_like(a)
    M={'X':[[o,z,z],[z,c,-s],[z,s,c]],'Y':[[c,z,s],[z,o,z],[-s,z,c]],'Z':[[c,-s,z],[s,c,z],[z,z,o]]}[ax]
    return np.stack([np.stack(r,-1) for r in M],-2)
def clip(name,step=2):
    J,X,fps=parse(paths.BVH+'/%s.bvh'%name); X=X[1::step]; fps/=step; T=len(X); P={};R={}; k=0; WP=[];WR=[]
    for j in J:
        L=np.tile(np.eye(3),(T,1,1)); off=np.tile(j['off'],(T,1)).astype(float)
        for c in j['ch']:
            v=X[:,k]; k+=1
            if c.endswith('position'): off[:,'XYZ'.index(c[0])]=v if j['par']<0 else off[:,'XYZ'.index(c[0])]+v
            else: L=L@rot(c[0],v)
        if j['par']<0: wp,wr=off,L
        else: p=j['par']; wp=WP[p]+np.einsum('tij,tj->ti',WR[p],off); wr=WR[p]@L
        WP.append(wp);WR.append(wr); P[j['name']]=wp; R[j['name']]=wr
    leg=np.linalg.norm(P['LeftLeg']-P['LeftUpLeg'],axis=1).mean()+np.linalg.norm(P['LeftFoot']-P['LeftLeg'],axis=1).mean()
    for n in P: P[n]=P[n]*(0.86/leg) # his legs are 86 cm from the hip to the ankle: metres
    return dict(P=P,R=R,fps=fps,T=T,name=name)
if __name__=='__main__':
    import sys
    for n in sys.argv[1:] or ['91_23','104_37','90_18','90_16']:
        c=clip(n); P=c['P']; h=P['Hips']; v=np.linalg.norm(np.diff(h[:,[0,2]],axis=0),axis=1)*c['fps']; print(n,'%.1f s'%(c['T']/c['fps']),'hips %.2f..%.2f m high, speed mean %.2f max %.2f m/s'%(h[:,1].min(),h[:,1].max(),v.mean(),v.max()),'head top',round(P['Head_end'][:,1].max(),2)); 
    print(list(P)[:40])
