"""popcheck.py TAG [GUNS] : parts that appear / vanish / jump while they can be seen (share of the part inside the picture)"""
import json,sys,glob,os,numpy as np
import view as V
from concurrent.futures import ProcessPoolExecutor
ASP=896/414
def inside(st,c):
    t,_=V.geom(st); v=t[::max(1,len(t)//400)]; R,p=V.cf(c); q=v@R.T+p; z=-q[:,2]; ok=z>0.05; k=np.tan(np.radians(35)); y=np.abs(q[:,1])/np.maximum(z,1e-3)/k; x=np.abs(q[:,0])/np.maximum(z,1e-3)/k/ASP
    return float((ok&(x<1)&(y<1)).mean())
def one(f):
    d=json.load(open(f)); S=d['statics']; out=[]; prev=None; name=os.path.basename(f)[:-5]
    for fr in d['frames']:
        cur={pid:c for pid,c in fr['parts'] if not S[pid-1].get('world')}
        if prev is not None:
            gone=[p for p in prev if p not in cur]; new=[p for p in cur if p not in prev]
            for kind,L,src in(('vanishes',gone,prev),('appears',new,cur)):
                tot={}
                for p in L:
                    a=inside(S[p-1],src[p])
                    if a>0.04: tot[S[p-1]['name']]=max(tot.get(S[p-1]['name'],0),a)
                if tot: out.append('%s %.2f %s %s'%(name,fr['t'],kind,' '.join('%s:%.0f%%'%(k,v*100) for k,v in sorted(tot.items(),key=lambda q:-q[1])[:4])))
        prev=cur
    return out
if __name__=='__main__':
    fs=sorted(glob.glob('runs/%s/*.json'%sys.argv[1])); 
    if len(sys.argv)>2: fs=[f for f in fs if os.path.basename(f).split('_')[0] in sys.argv[2].split(',')]
    with ProcessPoolExecutor(4) as ex: R=[x for r in ex.map(one,fs) for x in r]
    print('\n'.join(R[:70])); print(len(R),'pops in',len(fs),'runs')
