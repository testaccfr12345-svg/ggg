import json, numpy as np
d=json.load(open('up6.json'))
V={k:(v if all(isinstance(x,(int,float)) for x in v) else [np.nan]*3) for k,v in d['V'].items()}
F=d['F']
ids=list(V.keys()); P=np.array([V[i] for i in ids],float); idx={k:n for n,k in enumerate(ids)}
ok=~np.isnan(P).any(1)
print('bbox',np.nanmin(P,0).round(2),np.nanmax(P,0).round(2),'nan',(~ok).sum())
key={}; rep=np.full(len(P),-1)
for n,p in enumerate(P):
    if ok[n]: rep[n]=key.setdefault(tuple(np.round(p,3)),len(key))
par=list(range(len(key)))
def f(a):
    while par[a]!=a: par[a]=par[par[a]]; a=par[a]
    return a
tris=[]
for fi,fc in enumerate(F):
    vs=[rep[idx[v]] for v in fc[:3]]
    if min(vs)<0: tris.append(None); continue
    tris.append(vs)
    for a in vs[1:]:
        ra,rb=f(vs[0]),f(a)
        if ra!=rb: par[ra]=rb
WP=np.zeros((len(key),3))
for n,p in enumerate(P):
    if ok[n]: WP[rep[n]]=p
comp={}
for t_i,t in enumerate(tris):
    if t: comp.setdefault(f(t[0]),[]).append(t_i)
res=[]
for c,ts in comp.items():
    vs=np.unique(np.array([tris[t] for t in ts]).ravel()); q=WP[vs]
    res.append((len(ts),q.min(0),q.max(0),ts))
res.sort(key=lambda r:-r[0])
import pickle; pickle.dump([(n,mn,mx,ts) for n,mn,mx,ts in res],open('comps.pkl','wb'))
print(len(res),'components')
for i,(n,mn,mx,_) in enumerate(res[:60]): print(i,n,mn.round(2),mx.round(2))
