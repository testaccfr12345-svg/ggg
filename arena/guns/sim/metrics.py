"""Motion quality numbers from simulator output.
python3 metrics.py runs/TAG [--guns ..] [--sc ..] [--full]     table: freezes, snaps, teleports, settle, idle life
"""
import json,sys,os,glob,argparse,numpy as np
FRAME={'AKM':'Gun','USP':'Frame','USPSD':'Frame','DEAGLE':'Frame','GOLD':'Frame','R870':'Gun','UZI':'Gun'}
MAG={'AKM':'Mag','USP':'Magazine','USPSD':'Magazine','DEAGLE':'Magazine','GOLD':'Magazine','R870':None,'UZI':'Mag'}
MUZ={'AKM':(0,.14,-1.74),'USP':(0,.29,-.5),'USPSD':(0,.29,-.5),'DEAGLE':(0,.2,-.5),'GOLD':(0,.2,-.5),'R870':(.01,.2,-1.55),'UZI':(0,.3,-.75)}
def cf(c): return np.array(c[:3]),np.array(c[3:12]).reshape(3,3)
GROUP={'AKM':'ViewModel','UZI':'ViewModel','R870':'ShotgunVM','USP':'PistolView','USPSD':'PistolView','DEAGLE':'DeagleView','GOLD':'DeagleView'}
def find(d,name,vm=True):
    out=[]
    for i,s in enumerate(d['statics'],1):
        if s['name']==name and not s.get('world') and s.get('group')==GROUP[d['gun']]: out.append(i)
    return out
def series(d,name,pt=(0,0,0),hidden=True):
    ids=set(find(d,name)); T=[];P=[];R=[];V=[]
    for f in d['frames']:
        hit=None
        for pid,c in f['parts']:
            if pid in ids: hit=(c,True); break
        if hit is None and hidden:
            for pid,c in f.get('hid',[]):
                if pid in ids: hit=(c,False); break
        if hit is None: continue
        p,r=cf(hit[0]); T.append(f['t']); P.append(p+r@np.array(pt)); R.append(r); V.append(hit[1])
    return np.array(T),np.array(P).reshape(-1,3),np.array(R).reshape(-1,3,3),np.array(V,bool)
def rotvec(R):
    """rotation vector (deg) of each frame relative to the previous one"""
    if len(R)<2: return np.zeros((0,3))
    D=np.einsum('nij,nik->njk',R[:-1],R[1:]); tr=np.clip((np.trace(D,axis1=1,axis2=2)-1)/2,-1,1); a=np.arccos(tr)
    w=np.stack([D[:,2,1]-D[:,1,2],D[:,0,2]-D[:,2,0],D[:,1,0]-D[:,0,1]],1)/2; s=np.sin(a); k=np.where(s>1e-6,a/np.maximum(s,1e-9),1)
    return np.degrees(w*k[:,None])
def relrot(R,R0):
    D=np.einsum('ji,njk->nik',R0,R); tr=np.clip((np.trace(D,axis1=1,axis2=2)-1)/2,-1,1); a=np.arccos(tr)
    w=np.stack([D[:,2,1]-D[:,1,2],D[:,0,2]-D[:,2,0],D[:,1,0]-D[:,0,1]],1)/2; s=np.sin(a); k=np.where(s>1e-6,a/np.maximum(s,1e-9),1)
    return np.degrees(w*k[:,None])
def handend(d,arm,gun):
    """hand end (nearest to the gun at first sight) of an arm block"""
    ids=find(d,arm)
    if not ids: return None
    st=d['statics'][ids[0]-1]; h=st['size'][1]/2
    T,P,R,V=series(d,arm); Tg,Pg,Rg,Vg=series(d,FRAME[gun])
    if len(T)==0 or len(Tg)==0: return None
    i=len(T)//4; j=np.argmin(np.abs(Tg-T[i])); a=P[i]+R[i]@np.array([0,h,0]); b=P[i]-R[i]@np.array([0,h,0]); s=1 if np.linalg.norm(a-Pg[j])<np.linalg.norm(b-Pg[j]) else -1
    return (0,s*(h-0.05),0)
def freezes(T,P,R,V,minlen=0.12,ev=0.0025,ew=0.12):
    """stretches where the part is visible and practically dead still: under ev studs/s and ew deg/s"""
    if len(T)<3: return []
    dt=np.diff(T); v=np.linalg.norm(np.diff(P,axis=0),axis=1)/dt; w=np.linalg.norm(rotvec(R),axis=1)/dt
    st=(v<ev)&(w<ew)&V[1:]&(dt<0.05); out=[];i=0
    while i<len(st):
        if st[i]:
            j=i
            while j+1<len(st) and st[j+1]: j+=1
            if T[j+1]-T[i]>=minlen: out.append((round(float(T[i]),2),round(float(T[j+1]),2)))
            i=j+1
        else: i+=1
    return out
def snaps(T,P,R,V,sv=2.2,sw=260,shots=()):
    """frames where speed jumps instantly: linear (studs/s in one frame) or angular (deg/s in one frame); shots excluded"""
    if len(T)<4: return []
    dt=np.diff(T); ok=dt<0.05; v=np.diff(P,axis=0)/dt[:,None]; w=rotvec(R)/dt[:,None]; out=[]
    for i in range(1,len(v)):
        if not (ok[i] and ok[i-1]) or not (V[i-1] and V[i] and V[i+1]): continue
        if any(-0.02<T[i]-s<0.06 for s in shots): continue
        a=np.linalg.norm(v[i]-v[i-1]); b=np.linalg.norm(w[i]-w[i-1])
        if a>sv or b>sw: out.append((round(float(T[i]),3),round(float(a),1),int(b)))
    return out
def cluster(s,gap=0.05):
    out=[]
    for x in s:
        if out and x[0]-out[-1][-1][0]<gap: out[-1].append(x)
        else: out.append([x])
    return [max(c,key=lambda q:q[1]+q[2]/120) for c in out]
def shots(d): return [l[0] for l in d['logs'] if l[1]=='remote' and l[2]=='shot']
def report(path,full=False):
    d=json.load(open(path)); g=d['gun']; sc=d['scenario']; F=FRAME[g]; L=[]
    T,P,R,V=series(d,F,hidden=(F=='Gun')); sh=shots(d)
    if F=='Gun': V[:]=True
    if len(T)<5: return '%-7s %-9s gun never visible'%(g,sc),{}
    m={}
    tr=[('gun',T,P,R,V)]+([('muzzle',)+series(d,F,MUZ[g],hidden=(F=='Gun'))[:3]+(V,)] )
    for a in ('LeftArm','RightArm'):
        h=handend(d,a,g)
        if h:
            Ta,Pa,Ra,Va=series(d,a,h); tr.append((a[0]+' hand',Ta,Pa,Ra,Va))
    if MAG[g]:
        Tm,Pm,Rm,Vm=series(d,MAG[g]); tr.append(('mag',Tm,Pm,Rm,Vm))
    fz=freezes(T,P,R,V); m['freeze']=sum(b-a for a,b in fz); m['freeze_list']=fz
    allsn={}
    for n,t,p,r,v in tr:
        s=cluster(snaps(t,p,r,v,shots=sh)); allsn[n]=s
    m['snaps']={k:len(v) for k,v in allsn.items()}; m['snap_list']=allsn
    vis=T[-1]-T[0]; m['visible']=vis
    # idle life after everything settled
    k=(T>T[-1]-1.2) if sc in('idle',) else None
    if k is not None and k.sum()>10:
        k=(T>2.0); q=P[k]-P[k].mean(0); rr=relrot(R[k],R[k][0]); rr=rr-rr.mean(0)
        m['idle_mm']=float(np.sqrt((q**2).sum(1).mean())); m['idle_deg']=float(np.sqrt((rr**2).sum(1).mean()))
    s='%-7s %-9s frozen %4.1fs/%4.1fs  snaps '%(g,sc,m['freeze'],vis)+' '.join('%s:%d'%(k,v) for k,v in m['snaps'].items() if v)
    if 'idle_mm' in m: s+='  idle rms %.4f studs %.3f deg'%(m['idle_mm'],m['idle_deg'])
    if full:
        s+='\n      frozen: '+' '.join('%.2f-%.2f'%f for f in fz)
        for n,v in allsn.items():
            if v: s+='\n      %s: '%n+' '.join('%.2f(%.1f,%d)'%q for q in v[:14])
    return s,m
if __name__=='__main__':
    a=argparse.ArgumentParser(); a.add_argument('dir'); a.add_argument('--guns',default=''); a.add_argument('--sc',default=''); a.add_argument('--full',action='store_true'); a=a.parse_args()
    from concurrent.futures import ProcessPoolExecutor
    fs=[f for f in sorted(glob.glob(a.dir+'/*.json')) if (not a.guns or os.path.basename(f).split('_')[0] in a.guns.split(',')) and (not a.sc or os.path.basename(f)[:-5].split('_',1)[1] in a.sc.split(','))]
    with ProcessPoolExecutor(4) as ex: R=list(ex.map(report,fs,[a.full]*len(fs)))
    print('\n'.join(r[0] for r in R))
