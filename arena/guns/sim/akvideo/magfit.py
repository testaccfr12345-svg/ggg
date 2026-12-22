"""magfit.py : the whole way of the NEW magazine solved at once: corners and edges measured in his video + a hand moves smoothly + it ends hooked in the front lug"""
import sys; sys.argv=[sys.argv[0]]
from magtab import *
from rotofit2 import *
C=dict(tf=np.array([-.005,.19,-.47]),tb=np.array([-.005,.19,-.295]),bf=np.array([-.01,-.225,-.675]),bb=np.array([-.01,-.37,-.58]))
COR={.583:((-167,161),(-170,210),(58,109),(58,157)),.6:((-171,137),(-195,206),(-12,79),(29,116)),.633:((-210,164),(-217,222),(-58,68),(-40,88)),.667:((-225,219),(-211,257),(-112,88),(-104,106)),.7:((-236,247),(-219,284),(-139,102),(-133,120)),.767:((-254,302),(-228,337),(-127,160),(-116,171)),.833:((-211,288),(-211,341),(-69,185),(-48,203)),.867:((-178,268),(-181,313),(-54,161),(-19,192)),.9:((-148,230),(-159,288),(-24,153),(4,199)),.933:((-101,192),(-121,254),(23,139),(48,203)),.967:((-75,171),(-95,240),(43,137),(70,212)),1.0:((-24,164),(-51,237),None,None)}
EDG={.3:(((-33,257),(85,268)),None),.367:(((-28,245),(85,255)),((-30,397),(40,405))),.45:(((-28,240),(85,252)),((-32,392),(40,402))),.5:(((-25,220),(88,245)),((-55,375),(60,408))),.517:(((-40,192),(80,204)),((-65,316),(62,342))),.533:(((-69,175),(92,212)),((-90,281),(58,323))),.55:(((-81,171),(95,206)),((-102,268),(95,286))),.567:(((-95,167),(87,178)),((-117,247),(87,247)))}
def gv(t):
    T=sorted(GV); from scipy.spatial.transform import Slerp
    P=np.array([GV[k][:3,3] for k in T]); m=np.eye(4); m[:3,:3]=Slerp(T,Ro.from_matrix([GV[k][:3,:3] for k in T]))(np.clip(t,T[0],T[-1])).as_matrix(); m[:3,3]=[np.interp(t,T,P[:,k]) for k in range(3)]; return m
def run(tilt=24,verbose=True):
    T=sorted(set(COR)|set(EDG)); n=len(T); GG={t:gv(t) for t in T}; x0=[]
    import magtab as mt
    def init(t):
        e=min(TAB,key=lambda e:abs(e[0]-t)); m=pose(e).copy(); m[2,3]/=K1; return np.concatenate([m[:3,3],Ro.from_matrix(m[:3,:3]).as_rotvec()])
    X=[init(t) for t in T]; H=gv(1.0)@hook(tilt)@np.linalg.inv(M)
    for i in range(1,n): # keep the turn vectors on one branch
        a=X[i][3:]; an=np.linalg.norm(a); alt=a*(1-2*np.pi/an) if an>1e-6 else a
        if np.linalg.norm(alt-X[i-1][3:])<np.linalg.norm(a-X[i-1][3:]): X[i][3:]=alt
    pr=lambda q:np.array([F0*q[0]/max(-q[2],.05),-F0*q[1]/max(-q[2],.05)])
    def res(v):
        x=v.reshape(n,6); o=[]
        for i,t in enumerate(T):
            m=mat(x[i]); q={k:m[:3,:3]@p+m[:3,3] for k,p in C.items()}; u={k:pr(p) for k,p in q.items()}
            if t in COR:
                for k,c in zip(('bf','bb','tf','tb'),COR[t]):
                    if c: o+=list((u[k]-c)/9)
            if t in EDG:
                for (a,b),e in zip((('tf','bf'),('tb','bb')),EDG[t]):
                    if e:
                        d=u[b]-u[a]; L=np.linalg.norm(d)+1e-6; nn=np.array([-d[1],d[0]])/L
                        for p in e: o.append(((np.array(p)-u[a])@nn)/7)
            if t in EDG and t<=.5: ca=GG[t]@np.array([.02,.055,-.265,1]); o+=list((q['tf']-ca[:3])/.05)
            if t==.567: o+=list((u['tf']-np.array([100,180]))/20)+list((u['tb']-np.array([100,246]))/20)
            if t==1.0: o+=list((m[:3,3]-H[:3,3])/.004)+list(Ro.from_matrix(H[:3,:3].T@m[:3,:3]).as_rotvec()/.02)
        for i in range(1,n-1):
            a,b=T[i]-T[i-1],T[i+1]-T[i]; w=.6 if .47<T[i]<.6 else 1.; acc=((x[i+1]-x[i])/b-(x[i]-x[i-1])/a)*2/(a+b); o+=list(acc[:3]*w/90); o+=list(acc[3:]*w/260)
        for i in range(n-1):
            b=T[i+1]-T[i]; o+=list((x[i+1]-x[i])[:3]/b/14); o+=list((x[i+1]-x[i])[3:]/b/45)
        return np.array(o)
    s=least_squares(res,np.array(X).ravel(),loss='soft_l1',f_scale=1.5,max_nfev=150); x=s.x.reshape(n,6); out={}
    for i,t in enumerate(T):
        m=mat(x[i]); Mg=np.linalg.inv(GG[t])@m@M; out[t]=Mg
        if verbose:
            u={k:pr(m[:3,:3]@p+m[:3,3]) for k,p in C.items()}; e=[np.linalg.norm(u[k]-c) for k,c in zip(('bf','bb','tf','tb'),COR.get(t,()) ) if c]; p,r=split(Mg); print('%.3f'%t,'magP',np.round(p,3),'tilt %4.0f yaw %4.0f roll %4.0f'%tuple(r),'| ends depth base %.2f lips %.2f'%(-(m@np.r_[BB,1])[2],-(m@np.r_[LL,1])[2]),'px off',np.round(e))
    return out
if __name__=='__main__': o=run(); json.dump({str(k):v.tolist() for k,v in o.items()},open('rotomag.json','w'))
