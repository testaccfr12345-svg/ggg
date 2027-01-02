import sys,os,pickle,json;F0='/home/user/ggg/the-horizon/design/map_item/v2';sys.path.insert(0,F0);sys.dont_write_bytecode=True
import anim as A
from anim import *
S='/tmp/claude-0/s/616169558719/scratchpad/map/v2w/';fr,rest,cam=pickle.load(open(S+'g.pkl','rb'));R=json.load(open(S+'rig.json'));KK=.25
lo,hi=np.array(R['min']),np.array(R['max']);m=(lo+hi)/2;perm=np.array([[-1,0,0],[0,0,1],[0,1,0.]]);L=np.eye(4);L[:3,:3]=perm*KK;L[:3,3]=-perm@m*KK
G=np.eye(4);G[:3,:3]=[[1,0,0],[0,0,-1],[0,1,0]];U=np.diag([1/KK,1/KK,1/KK,1.]);ci=np.linalg.inv(cam);inv={k:np.linalg.inv(v) for k,v in rest.items()}
def conv():
    out=[]
    for f in fr:
        P=G@ci@f['part'];bm={k:Matrix((U@P@rest[k]@f['b:'+k]@inv[k]@L).tolist()) for k in BN};a=[]
        for s in('R','L'):q=G@ci@f[s];q[:3,3]/=KK;a.append(Matrix(q.tolist()))
        o=f['t']-.55;c=o-3.3;mk=sm((o-.87-.06)/.26) if c<0 else 1-sm(c/.10);out.append((bm,a[0],a[1],mk,None))
    return out
A.simulate=conv;A.main()
