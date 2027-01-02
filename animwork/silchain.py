import sys, numpy as np, json
from silpose import *
frames=json.loads(sys.argv[1]); G=np.load(sys.argv[2]); out=sys.argv[3]
res={}
for n in frames:
    ref=refmask(n)
    def cost(x):
        Gx=G_of(x,G); m=sil(Gx); return 1-(m&ref).sum()/max((m|ref).sum(),1)
    r=minimize(cost,np.zeros(6),method='Powell',options={'xtol':1e-4,'ftol':1e-5,'maxfev':2500})
    G=G_of(r.x,G); res[n]=(G.tolist(),float(r.fun)); print(n,'%.3f'%r.fun,flush=True)
    json.dump(res,open(out,'w'))
