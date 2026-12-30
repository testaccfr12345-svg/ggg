import sys,re,base64,numpy as np; from scipy.spatial.transform import Rotation as R
S=[];cur=None;N={};L=[];w=False
for l in open(sys.argv[1],errors='replace'):
    m=re.search(r'HND (\w) ?(.*)',l)
    if m:
        k,x=m[1],re.sub(r'\s+—.*$','',m[2]).strip()
        if k=='N': N[int(x.split()[0])]=x.split()[1]
        elif k=='S': cur=[]
        elif k=='D' and cur is not None: cur.append(x)
        elif k=='F' and cur is not None:
            b=base64.b64decode(''.join(cur)); S.append(np.frombuffer(b[:len(b)//36*36],np.float32)); cur=None
    m=re.search(r'BOT\s+([\d.]+) (.*?)(\s+—|$)',l)
    if m: L.append((float(m[1]),m[2][:46]))
a=np.concatenate(S).reshape(-1,9).astype(float); print(N, len(a)); T=[q for q,_ in L]; out=[]
for i,n in N.items():
    d=a[a[:,0]==i]; t=d[:,1]
    if len(d)<10: continue
    P=d[:,2:5]; Q=R.from_rotvec(d[:,5:8])
    for s in (1,-1):
        q=P+Q.apply(np.c_[np.zeros(len(d)),s*d[:,8]/2,np.zeros(len(d))]); e=np.zeros(len(d))
        e[3:-3]=np.linalg.norm(q[3:-3]-((q[2:-4]+q[4:-2])*9-(q[:-6]+q[6:]))/16,axis=1); g=np.zeros(len(d),bool); g[3:-3]=(t[6:]-t[:-6])<.25; e[~g]=0
        vis=(q[:,2]<-.2)&(np.abs(q[:,0])<-q[:,2]*1.6+.3)&(np.abs(q[:,1])<-q[:,2]*.75+.3); e[~vis]=0
        for j in np.argsort(e)[::-1][:25]: out.append((e[j],n,'hand' if s<0 else 'elbow',t[j],q[j].round(2)))
out.sort(key=lambda r:-r[0]); seen=[]
for e,n,k,t,q in out:
    if e<.03 or any(abs(t-x)<.4 for x in seen): continue
    seen.append(t); j=np.searchsorted(T,t)-1; print('%.3f %s %s @%.2f %s | %s'%(e,n,k,t,q,L[j] if j>=0 else ''))
    if len(seen)>int(sys.argv[2]): break
