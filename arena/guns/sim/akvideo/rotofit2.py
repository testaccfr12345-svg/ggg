"""rotofit2.py : like rotofit, but his rifle may have other proportions than mine (its points are solved too) and the lens of his game is solved as well"""
from rotofit import *
def solve(F0=720.,sg=.07,smooth=1.0,free=(('.5','.517'),),verbose=True):
    T=sorted(GUN); n=len(T); K=list(GP); P0=np.array([GP[k] for k in K]); idx=[np.array([K.index(k) for k in GUN[t]]) for t in T]; B=[np.array(list(GUN[t].values()),float) for t in T]; w=[np.array([W[k] for k in GUN[t]]) for t in T]
    x0=np.tile(np.concatenate([G0[:3,3]+[0,0,-.1],Ro.from_matrix(G0[:3,:3]@Ro.from_euler('YXZ',[3,15,-35],degrees=True).as_matrix()).as_rotvec()]),(n,1)); v0=np.concatenate([x0.ravel(),P0.ravel(),[1.]])
    sg_=np.full(P0.shape,sg); sg_[:,0]=.02
    def pj(q,f): z=np.minimum(q[:,2],-.05); return np.stack([f*q[:,0]/-z,-f*q[:,1]/-z],1)
    def res(v):
        x=v[:6*n].reshape(n,6); P=v[6*n:6*n+P0.size].reshape(P0.shape); f=F0*v[-1]; o=[]
        for i in range(n): m=mat(x[i]); o.append(((pj(P[idx[i]]@m[:3,:3].T+m[:3,3],f)-B[i])*w[i][:,None]).ravel()/8)
        for i in range(n-1):
            dt=T[i+1]-T[i]; k=smooth*np.sqrt(.0167/max(dt,.0167)); o.append((x[i+1]-x[i])*np.array([22]*3+[14]*3)*k)
        o.append(((P-P0)/sg_).ravel()); o.append([(v[-1]-1)/.12]); return np.concatenate(o)
    s=least_squares(res,v0,loss='soft_l1',f_scale=2.,max_nfev=80); x=s.x[:6*n].reshape(n,6); P=s.x[6*n:6*n+P0.size].reshape(P0.shape); f=F0*s.x[-1]; out={}
    if verbose: print('lens f %.0f px (mine 591)'%f,'cost',round(s.cost,1)); print({k:(np.round(p,2).tolist(),'mine',np.round(q,2).tolist()) for k,p,q in zip(K,P,P0)})
    for i,t in enumerate(T):
        m=mat(x[i]); e=np.linalg.norm(pj(P[idx[i]]@m[:3,:3].T+m[:3,3],f)-B[i],axis=1); out[t]=m
        if verbose: rel=np.linalg.inv(G0)[:3,:3]@m[:3,:3]; print('%.3f'%t,'turn p y r',np.round(yxz(rel),1),'pos',np.round(m[:3,3],3),'px off mean %.0f max %.0f'%(e.mean(),e.max()))
    return out,P,f
if __name__=='__main__': o,P,f=solve(); json.dump(dict(f=f,P=P.tolist(),m={str(k):v.tolist() for k,v in o.items()}),open('rotogun2.json','w'))
