import sys, re, base64, collections, os, numpy as np; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../film/lab/calm"))
from calm import deep; from scipy.spatial.transform import Rotation as R
def load(path):
    S=[];cur=None;names={};A=collections.defaultdict(list);B=[]
    for l in open(path,errors='replace'):
        m=re.search(r'REC (\w) ?(.*)',l)
        if not m: continue
        k,x=m[1],re.sub(r'\s+—.*$','',m[2]).strip()
        if k=='S': cur=[]
        elif k=='D' and cur is not None: cur.append(re.sub(r'\s+E$','',x).strip())
        elif k=='F' and cur is not None:
            try: S.append(np.frombuffer(base64.b64decode(''.join(cur)),np.float32))
            except Exception as e: print('lost',e)
            cur=None
        elif k=='N': p=x.split(); names[int(p[0])]=p[1]+('' if p[2]=='Enemies' else '@'+p[2])
        elif k=='A': p=x.split(None,2); A[int(p[0])].append((float(p[1]),p[2] if len(p)>2 else ''))
        elif k=='B': p=x.split(None,1); B.append((float(p[0]),p[1] if len(p)>1 else ''))
    a=np.concatenate(S).reshape(-1,39).astype(float); return a,names,A,B
if __name__=='__main__':
    a,names,A,B=load(sys.argv[1]); cam=a[a[:,0]==0]; ct=cam[:,1]; P=['torso','head','ra','la','rl','ll']; rows=[]; pen=collections.defaultdict(lambda:[0,0,0]); sl=collections.defaultdict(lambda:[0,0,0]); beat=lambda t:[b for q,b in B if q<=t][-1:] or ['']
    H={0:(1.0,1.0,.5),1:(.5,.5,.5),2:(.5,1,.5),3:(.5,1,.5),4:(.5,1,.5),5:(.5,1,.5)}
    for i,n in names.items():
        d=a[a[:,0]==i]; t=d[:,1]
        if len(d)<30: continue
        st=[(q,s) for q,s in A[i]]; tt=[q for q,_ in st]; lab=lambda x:(lambda k:re.sub(r'LookAt=\S+ ?|Talk=\S+ ?','',st[k][1]).strip() if k>=0 else '')(np.searchsorted(tt,x+1e-4)-1)
        X=d[:,3:].reshape(-1,6,6); ok=np.concatenate([[False],np.diff(t)<.05]); O=[X[:,k,:3] for k in range(6)]; Rm=[R.from_rotvec(X[:,k,3:]) for k in range(6)]; far=d[:,2]
        ci=np.clip(np.searchsorted(ct,t-1e-4),0,len(ct)-1); cp=cam[ci,3:6]; cr=R.from_rotvec(cam[ci,6:9]); lp=cr.inv().apply(O[0]-cp); hf_=np.tan(np.radians(np.clip(cam[ci,9],1,120)/2)); vis=(-lp[:,2]>.3)&(np.abs(lp[:,0])<-lp[:,2]*hf_*2.17+1)&(np.abs(lp[:,1])<-lp[:,2]*hf_+2.5)
        still=np.array([not re.search('State=(dead|down)',lab(q)) for q in t]); vis&=still; good=np.zeros(len(t),bool); good[3:-3]=[(t[j+3]-t[j-3])<.25 for j in range(3,len(t)-3)]
        for k in range(6):
            for c in ([.5,H[k][1],.5],[-.5,-H[k][1],-.5]):
                q=O[k]+Rm[k].apply(c); e=np.zeros(len(t)); e[3:-3]=np.linalg.norm(q[3:-3]-((q[2:-4]+q[4:-2])*9-(q[:-6]+q[6:]))/16,axis=1); e[~good]=0; e[~vis]=0; e[1:]*=vis[:-1]; e[:-1]*=vis[1:]
                for j in np.argsort(e)[::-1][:6]: rows.append((e[j],n,P[k],round(t[j],2),lab(t[j]),beat(t[j])[0],round(far[j],1)))
                hf=e*(far<45)
                for s in range(0,len(t),15): # half seconds of shaking
                    v=np.sqrt((hf[s:s+15]**2).mean())
                    if v>.02: pen[('shake',n,P[k],lab(t[min(s+7,len(t)-1)]))][0]+=1; z=pen[('shake',n,P[k],lab(t[min(s+7,len(t)-1)]))]; z[1]=max(z[1],v); z[2]=t[s]
        M=[r.as_matrix() for r in Rm]; ch=np.linalg.norm
        for nm,x,y,hx,hy in (('ra/chest',2,0,(.5,1,.5),(1,1,.5)),('la/chest',3,0,(.5,1,.5),(1,1,.5)),('ra/head',2,1,(.5,1,.5),(.5,.5,.5)),('la/head',3,1,(.5,1,.5),(.5,.5,.5)),('ra/la',2,3,(.5,1,.5),(.5,1,.5)),('ra/rl',2,4,(.5,1,.5),(.48,.95,.48)),('la/ll',3,5,(.5,1,.5),(.48,.95,.48))):
            g=deep(O[x],M[x],hx,O[y],M[y],hy)
            for s in range(0,len(t),6):
                if not vis[s]: continue
                if g[s]>.12: z=pen[('in '+nm,n,'',lab(t[s]))]; z[0]+=1; 
                if g[s]>.12 and g[s]>z[1]: z[1]=g[s]; z[2]=t[s]
        foot=[O[k]+Rm[k].apply([0,-1,0]) for k in (4,5)]; lo=np.minimum(foot[0][:,1],foot[1][:,1]); w=np.where(foot[0][:,1]<foot[1][:,1],0,1)
        v=[np.concatenate([[0],ch(np.diff(f[:,[0,2]],axis=0),axis=1)/np.maximum(np.diff(t),1e-3)]) for f in foot]; vs=np.where(w==0,v[0],v[1]); body=np.concatenate([[0],ch(np.diff(O[0][:,[0,2]],axis=0),axis=1)/np.maximum(np.diff(t),1e-3)])
        for s in range(0,len(t)):
            if ok[s] and vis[s]: z=sl[(n,lab(t[s]),'moving' if body[s]>.8 else 'standing')]; z[0]+=1; z[1]+=vs[s]; z[2]+=body[s]
    rows.sort(key=lambda r:-r[0]); seen=collections.Counter(); print('== jumps (studs off a smooth line)')
    for r in rows:
        if r[0]<.06: break
        k=(r[1],r[4]); seen[k]+=1
        if seen[k]<=2: print('%.2f'%r[0],*r[1:])
    print('== shaking / parts inside each other: times, worst, at')
    for k,z in sorted(pen.items(),key=lambda x:-x[1][0]*x[1][1])[:45]: print(*k,'|',z[0],'%.2f'%z[1],'@%.1f'%z[2])
    print('== lower foot speed (slide) against body speed')
    for k,z in sorted(sl.items(),key=lambda x:-x[1][1]):
        if z[0]>15 and z[1]/z[0]>.35: print(*k,'| frames',z[0],'foot %.1f'%(z[1]/z[0]),'body %.1f'%(z[2]/z[0]))
