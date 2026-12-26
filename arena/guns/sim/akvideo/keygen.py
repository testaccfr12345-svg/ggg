"""keygen.py : turns the solved poses into key lists for AKClient (writes keys.json, prints them). Gun keys are bent beforehand so that the springs of the script put the gun where his is at that moment"""
import sys; POS=eval(sys.argv[1]) if len(sys.argv)>1 else (1,1,1); KF=sys.argv[2] if len(sys.argv)>2 else "keys.json"; sys.argv=[sys.argv[0]]
import numpy as np,json
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Ro
from reloadgen import *
D=np.load('facts.npz'); G,M=D['G'],D['M']; SP=1.15
# --- TILT of the script (only its turn matters for gunP)
rx=lambda a:Ro.from_euler('x',a,degrees=True).as_matrix(); ry=lambda a:Ro.from_euler('y',a,degrees=True).as_matrix(); rz=lambda a:Ro.from_euler('z',a,degrees=True).as_matrix()
ang=lambda x,y,z:rx(x)@ry(y)@rz(z)
TI=ang(2,2,0)@ang(-1,-5,0)@rz(-5)
def togun(m): return TI.T@(m[:3,3]-G[:3,3]),yxz(np.linalg.inv(G)[:3,:3]@m[:3,:3])
# --- python copy of Motion.path / Motion.spring
def slope(K,i):
    k,a,b=K[i],K[i-1] if i>0 else None,K[i+1] if i+1<len(K) else None; z=k[1]*0; kind=k[2] if len(k)>2 else None
    sa=(k[1]-a[1])/max(1e-4,k[0]-a[0]) if a else None
    if kind=='hit': return (sa if sa is not None else z)*.9,z
    if kind=='rest' or a is None or b is None: return z,z
    sb=(b[1]-k[1])/max(1e-4,b[0]-k[0]); da,db=k[0]-a[0],b[0]-k[0]
    if max(da,db)>8*min(da,db): da,db=db,da
    m=(sa*db+sb*da)/(da+db); return m,m
def at(K,t):
    if t<=K[0][0]: return K[0][1]
    for i in range(len(K)-1):
        a,b=K[i],K[i+1]
        if t<=b[0]:
            m0=slope(K,i)[1]; m1=slope(K,i+1)[0]; d=b[0]-a[0]; u=(t-a[0])/d if d>0 else 1; u2,u3=u*u,u*u*u
            return a[1]*(2*u3-3*u2+1)+m0*(d*(u3-2*u2+u))+b[1]*(3*u2-2*u3)+m1*(d*(u3-u2))
    return K[-1][1]
def spring(p,v,goal,hz,z,dt):
    w=hz*2*np.pi; x=p-goal; e=np.exp(-z*w*dt); wd=w*np.sqrt(1-z*z); c,n=np.cos(wd*dt),np.sin(wd*dt)/wd; return goal+(x*(c+z*w*n)+v*n)*e,(v*(c-z*w*n)-x*(w*w*n))*e
def played(K,hz,z,T1,dt=1/60):
    p,v=np.zeros(3),np.zeros(3); o=[]
    for i in range(int(T1/SP/dt)+1): p,v=spring(p,v,at(K,i*dt*SP),hz,z,dt); o.append(p.copy())
    return np.array(o)
if __name__=='__main__':
    TG=sorted(GV); tg={t:(lambda q:(q[0]*np.array(POS),q[1]))(togun(tomine(GV[t])[0])) for t in TG}
    # what the gun shall do (tau): out of the hold with the hand, his poses, back; shaken values smoothed a little
    want=[(0,np.zeros(3),np.zeros(3)),(.05,np.array([.004,-.012,.006]),np.array([-1.2,0,.4])),(.10,tg[.2][0]*.22,tg[.2][1]*.22),(.15,tg[.2][0]*.62,tg[.2][1]*.60)]
    for t in TG:
        if t<=1.6: 
            n=[u for u in TG if abs(u-t)<=(.02 if (.5<t<.6 or 1.3<t<1.42) else .04)]; want.append((t,np.mean([tg[u][0] for u in n],0),np.mean([tg[u][1] for u in n],0)))
    e=want[-1]; P0,R0=want[0][1],want[0][2]
    want+=[(1.65,e[1]*.90,e[2]*[.92,.8,.42]),(1.685,e[1]*.66+np.array([0,0,-.02]),e[2]*[.70,.5,.05]),(1.72,e[1]*.34+np.array([0,0,-.05]),e[2]*[.38,.3,0]+[0,0,-.8]),(1.78,np.array([-.012,.010,-.066]),np.array([1.0,.5,-1.6])),(1.85,np.array([-.001,-.012,-.030]),np.array([-.9,-.4,1.3])),(1.94,np.array([.002,-.010,.012]),np.array([-.6,-.2,.8])),(2.02,np.zeros(3),np.zeros(3))]
    Kp=[(a,b) for a,b,_ in want]; Kr=[(a,c) for a,_,c in want]; fr=np.arange(0,2.02,1/60); wp=np.array([at(Kp,t) for t in fr]); wr=np.array([at(Kr,t) for t in fr])
    KT=[0,.05,.10,.15,.20,.267,.367,.45,.5,.54,.60,.667,.733,.80,.867,.933,1.0,1.067,1.133,1.2,1.283,1.33,1.367,1.42,1.5,1.565,1.61,1.65,1.70,1.76,1.83,1.90,2.0]
    out={}
    for name,w,hz,z,sc in (('gunP',wp,4.8,.8,.004),('gunR',wr,4.4,.74,.25)):
        x0=np.array([at(Kp if name=='gunP' else Kr,min(t+.05,2.0)) for t in KT[1:-1]])
        def res(v):
            K=[(0,np.zeros(3))]+[(t*SP,q) for t,q in zip(KT[1:-1],v.reshape(-1,3))]+[(2.0*SP,np.zeros(3))]; y=played(K,hz,z,2.0*SP)[:len(fr)]; n=min(len(y),len(w)); r=((y[:n]-w[:n])/sc).ravel(); vv=np.vstack([[0,0,0],v.reshape(-1,3),[0,0,0]]); return np.concatenate([r,(np.diff(vv,2,axis=0)/sc*.05).ravel()])
        s=least_squares(res,x0.ravel(),max_nfev=12); v=s.x.reshape(-1,3); K=[(0,np.zeros(3))]+[(round(t*SP,3),q) for t,q in zip(KT[1:-1],v)]+[(2.3,np.zeros(3))]; y=played(K,hz,z,2.3); n=min(len(y),len(w)); print(name,'biggest miss',np.round(np.abs(y[:n]-w[:n]).max(0),3),'mean',np.round(np.abs(y[:n]-w[:n]).mean(0),4)); out[name]=[(k[0],np.round(k[1],3 if name=='gunP' else 1).tolist()) for k in K]
    # magazine
    MG={float(k):np.array(v) for k,v in json.load(open('rotomag.json')).items()}; Ri=M[:3,:3].T; prev=None; mp=[]
    for t in sorted(MG):
        v=Ro.from_matrix(MG[t][:3,:3]@Ri).as_rotvec(degrees=True)
        if prev is not None:
            a=np.linalg.norm(v); alt=v*(1-360/a) if a>1 else v; v=alt if np.linalg.norm(alt-prev)<np.linalg.norm(v-prev) else v
        prev=v; mp.append((t,MG[t][:3,3]-M[:3,3],v))
    for t,p,v in mp: print('%.3f T %.3f'%(t,t*SP),'magP',np.round(p,3),'magV',np.round(v,1),'|%.0f|'%np.linalg.norm(v))
    out['mag']=[(t,p.tolist(),v.tolist()) for t,p,v in mp]; json.dump(out,open(KF,'w'))
    for n in('gunP','gunR'): print(n,out[n])
