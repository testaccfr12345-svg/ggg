"""fuzz.py FROM TO [--dir DIR] [--guns A,B] : random play with every gun (draw, shots, reloads, switching, jumping, lag spikes).
Finds script errors, parts that jump or pop inside the picture, impossible poses, and views that do not come back level."""
import json,os,sys,subprocess,random,argparse,numpy as np
from concurrent.futures import ThreadPoolExecutor
import suite, view as VW
A=argparse.ArgumentParser(); A.add_argument('lo',type=int); A.add_argument('hi',type=int); A.add_argument('--dir'); A.add_argument('--guns',default='AKM,USP,DEAGLE,R870,UZI'); A.add_argument('--show',type=int,default=30); A.add_argument('--jump',type=float,default=0.10); A.add_argument('-j',type=int,default=5); A=A.parse_args()
os.makedirs('runs/fuzz',exist_ok=True); GUNS=A.guns.split(',')
GR={'AKM_Fists':('AKM_RightArm','AKM_LeftArm'),'ViewModel':('Gun','Mag','LeftArm','RightArm'),'ShotgunVM':('Gun','LeftArm','RightArm'),'PistolView':('Frame','Slide','Magazine','LeftArm','RightArm','Silencer','Suppressor'),'DeagleView':('Frame','Slide','Magazine','LeftArm','RightArm')}
def make(seed):
    r=random.Random(seed); ev=[]; t=0.3; cur=None; dur=9.0; ev2=[]
    while t<dur-1.6:
        k=r.random()
        if cur is None: cur=r.choice(GUNS); ev.append([t,'equip',suite.GUNS[cur]['tool']]); t+=r.choice([0.02,0.1,0.3,0.45,0.6,1.0])
        elif k<0.38:
            n=r.choice([0.03,0.1,0.3,0.8,2.0]); ev.append([t,'fire_down']); ev.append([t+n,'fire_up']); t+=n*r.choice([0.3,1,1])+r.choice([0.0,0.05,0.2])
        elif k>=0.94: t+=0.3
        elif k<0.70: ev.append([t,'reload']); t+=r.choice([0.02,0.1,0.35,0.5,0.75,0.9,1.3,1.6,2.0,2.65,2.9])
        elif k<0.85:
            ev.append([t,'unequip']); cur=None; t+=r.choice([0.0,0.03,0.1,0.18,0.26,0.6])
        else:
            cur=r.choice(GUNS); ev.append([t,'equip',suite.GUNS[cur]['tool']]); t+=r.choice([0.05,0.3,0.6,1.0])
    t=0.8
    while t<dur-1.6:
        k=r.random()
        if k<0.4: ev2.append([t,'move',r.choice([-1,0,1]),r.choice([-1,0,1])])
        elif k<0.7: ev2.append([t,'look',r.uniform(-90,90),r.uniform(-20,20),r.choice([0.1,0.3])])
        else: ev2.append([t,'jump'])
        if os.environ.get('WALL') and r.random()<.4: ev2.append([t+.01,'wall',round(r.uniform(.5,3.5),2),round(r.uniform(.05,.5),2)])
        t+=r.uniform(0.3,1.2)
    ev2.append([dur-1.5,'move',0,0]); ev2.append([dur-1.45,'fire_up'])
    H=[[r.uniform(0.5,dur-2),r.choice([0.1,0.1,0.3])] for _ in range(r.randint(0,3))]
    return sorted(ev+ev2,key=lambda e:e[0]),H,r.choice([30,60,60,60,120]),r.choice([0,0,0.3]),dur
def run(seed):
    ev,H,fps,jit,dur=make(seed); p=lambda n,sub: os.path.join(A.dir,n) if A.dir and os.path.exists(os.path.join(A.dir,n)) else os.path.join(suite.REPO,sub,n)
    sc=[p('PlayerController.client.lua','player'),p('AKM_Fists.client.lua','player')]+[p(s,'guns') for s in sorted({suite.GUNS[g]['script'] for g in GUNS})]
    mods={'GunConfig':p('GunConfig.lua','guns'),'R870_AnimData':p('R870_AnimData.lua','guns')}
    if not A.dir or os.path.exists(os.path.join(A.dir,'GunMotion.lua')): mods['GunMotion']=p('GunMotion.lua','guns'); mods['GunFx']=p('GunFx.lua','guns')
    s=dict(name='fz%d'%seed,gun=GUNS[0],fps=fps,jitter=jit,dur=dur,seed=seed,events=ev,scripts=sc,modules=mods,hitches=H); b='runs/fuzz/%s%d'%('o' if A.dir else 'n',seed)
    open(b+'.sc','w').write(json.dumps(s))
    try: q=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=80)
    except subprocess.TimeoutExpired: return seed,[(0,'','TIMEOUT','')],s
    if not os.path.exists(b+'.json'): return seed,[(0,'','NO OUTPUT',q.stderr[-300:])],s
    d=json.load(open(b+'.json')); os.remove(b+'.json'); return seed,scan(d),s
ASP=896/414; K=np.tan(np.radians(35)); GEO={}
def inside(sid,st,c):
    key=(st.get('group'),st['name'],str(st.get('mesh')),tuple(st['size']))
    if key not in GEO: t,_=VW.geom(st); GEO[key]=t[::max(1,len(t)//300)]
    v=GEO[key]; R=np.array(c[3:12]).reshape(3,3); q=v@R.T+np.array(c[:3]); z=-q[:,2]; ok=z>0.05; y=np.abs(q[:,1])/np.maximum(z,1e-3)/K; x=np.abs(q[:,0])/np.maximum(z,1e-3)/K/ASP
    return float((ok&(x<1)&(y<1)).mean())
def scan(d):
    S=d['statics']; out=[]; 
    for l in d['logs']:
        if l[1]=='error': out.append((round(l[0],2),'','ERROR',str(l[2])[:200]))
    shot=[l[0] for l in d['logs'] if l[1]=='remote' and l[2]=='shot']; tr=[]
    born=[]; seen=set()
    for f in d['frames']:
        cur={}
        for pid,_ in f['parts']:
            if S[pid-1].get('world') and pid not in seen: seen.add(pid); born.append(f['t'])
        for vis,L in((True,f['parts']),(False,f.get('hid',[]))):
            for pid,c in L:
                s=S[pid-1]; g=s.get('group')
                if s.get('world') or g not in GR or s['name'] not in GR[g]: continue
                cur[pid]=(vis,c)
        tr.append((f['t'],cur,f['cam']))
    for i in range(1,len(tr)):
        t,cur,cam=tr[i]; tp,prev,_=tr[i-1]; dt=t-tp; sh=any(tp-0.075<x<=t+1e-6 for x in shot)
        lag=any(tr[j][0]-tr[j-1][0]>0.05 for j in range(max(1,i-14),i+1)); drop=any(abs(x-t)<0.02 for x in born)
        if lag: continue
        for k in set(cur)|set(prev):
            st=S[k-1]; n=st['group'][:4]+'/'+st['name']; a=cur.get(k); b=prev.get(k); va=a and a[0]; vb=b and b[0]
            if a and not np.isfinite(a[1]).all(): out.append((round(t,2),n,'NAN','')); continue
            if va and not vb:
                q=inside(k,st,a[1])
                if q>0.06: out.append((round(t,2),n,'APPEARS','%.0f%%'%(100*q)))
            elif vb and not va:
                q=inside(k,st,b[1])
                if q>0.06 and not (drop and st['name'] in('Mag','Magazine')): out.append((round(t,2),n,'VANISHES','%.0f%%'%(100*q)))
            elif va and vb and dt<0.05 and not sh:
                p,q=np.array(a[1][:3]),np.array(b[1][:3]); c=tr[i-2][1].get(k) if i>=2 else None; v0=(q-np.array(c[1][:3]))/max(1e-6,tp-tr[i-2][0]) if c and tp-tr[i-2][0]<0.05 else None
                if v0 is None: continue
                dev=float(np.linalg.norm((p-q)-v0*dt))
                if dev>A.jump*max(1,dt*60):
                    w=max(inside(k,st,a[1]),inside(k,st,b[1]))
                    if w>0.06: out.append((round(t,2),n,'JUMP','%.2f studs, %.0f%% in view'%(dev,100*w)))
            if va and st['name'] in('Gun','Frame'):
                R=np.array(a[1][3:12]).reshape(3,3); fw=-R[2,2] if st['name']=='Frame' else R[2,2]
                if fw<0.1: 
                    q=inside(k,st,a[1])
                    if q>0.05: out.append((round(t,2),n,'POINTS AT PLAYER','%.2f'%fw))
    c=np.array(tr[-1][2]); R=c[3:].reshape(3,3); roll=np.degrees(np.arctan2(R[1,0],R[1,1]))
    busy=[l[0] for l in d['logs'] if l[1]=='event' and l[2]=='reload' and l[0]>tr[-1][0]-7.5]
    if abs(roll)>0.15 and not busy: out.append((round(tr[-1][0],2),'camera','ROLL LEFT','%.2f deg'%roll))
    return out
if __name__=='__main__':
    from collections import Counter
    with ThreadPoolExecutor(A.j) as ex: R=list(ex.map(run,range(A.lo,A.hi)))
    C=Counter(); n=0
    for seed,o,s in R:
        for x in o:
            C[(x[1],x[2])]+=1
            if n<A.show:
                n+=1; near=[e[1:3] for e in s['events'] if x[0]-1.0<=e[0]<=x[0]+0.02 and e[1] in('equip','unequip','reload','fire_down')]; h=[z for z in s['hitches'] if abs(z[0]-x[0])<0.4]; print(seed,'fps',s['fps'],x,'| before:',near[-4:],'hitch' if h else '')
    print(len(R),'runs |',dict(C) if C else 'CLEAN')
