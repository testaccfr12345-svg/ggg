"""loops.py : cuts clean strides out of the clips, averages them, writes loops.json (Fourier curves, studs and radians, he walks to -z, phase 0 = right heel lands)"""
import numpy as np,json,sys
import r6
from mocap import clip
from scipy.spatial.transform import Rotation as Ro
N=64; K=7
CH=['hip_x','hip_y','hip_z','pel_x','pel_y','pel_z','che_x','che_y','che_z','head_x','head_y','head_z','fr_x','fr_y','fr_z','fl_x','fl_y','fl_z','hr_x','hr_y','hr_z','hl_x','hl_y','hl_z']
HALF={'103_07','93_07'} # recorded with 60 pictures a second, the file says 120
def series(name,b=None,c=None,win=.8):
    """every channel over time, seen from the walker (heading = smoothed way of the hips)"""
    c=c or clip(name); b=b or r6.body(c); fps=c['fps']/(2 if name in HALF else 1); hp=b['hips']; p=r6.smooth(hp[:,[0,2]],int(fps*win)|1); v=np.gradient(p,axis=0)*fps; sp=np.linalg.norm(v,axis=1)
    lk=r6.smooth(-b['torso'][:,:,2][:,[0,2]],int(fps*.8)|1); d=np.where(sp[:,None]>.8,v/np.maximum(sp,1e-6)[:,None],lk/np.linalg.norm(lk,axis=1)[:,None]); d/=np.linalg.norm(d,axis=1)[:,None]
    z=np.stack([-d[:,0],0*d[:,0],-d[:,1]],1); x=np.cross(np.tile([0.,1,0],(len(z),1)),z); Rm=np.stack([x,np.tile([0.,1,0],(len(z),1)),z],1); L=lambda q:np.einsum('tij,tj->ti',Rm,q); W=lambda R:np.einsum('tij,tjk->tik',Rm,R)
    ground=np.minimum(b['rank'][:,1],b['lank'][:,1]); g0=np.percentile(ground,8)
    pel=W(b['hip']); che=W(b['sho']); head=W(b['head']); rv=lambda R:Ro.from_matrix(R).as_euler('YXZ')[:,[1,0,2]] # pitch, yaw, roll like CFrame.fromOrientation
    o={}; off=hp.copy(); off[:,[0,2]]-=p; off[:,1]=0; hipl=L(off); o['hip_x'],o['hip_z']=hipl[:,0],hipl[:,2]; o['hip_y']=hp[:,1]-g0-(2-.17*1) # ankle joint is .17 studs over the sole
    for k,R in(('pel',pel),('che',che),('head',head)):
        e=rv(R)
        for i,a in enumerate('xyz'): o[k+'_'+a]=np.unwrap(e[:,i])
    for s in 'rl':
        f=b[s+'ank']-hp; f=L(f)
        for i,a in enumerate('xyz'): o['f%s_%s'%(s,a)]=f[:,i]
        h=c['P'][('Right' if s=='r' else 'Left')+'Hand']*r6.S-hp; h=L(h)
        for i,a in enumerate('xyz'): o['h%s_%s'%(s,a)]=h[:,i]
    turn=np.gradient(np.unwrap(np.arctan2(d[:,0],d[:,1])))*fps
    return o,sp,turn,fps,g0,b
def strides(o,sp,turn,fps,lo,hi,maxturn=55,near=.3):
    """right heel strikes = the foot is farthest in front of the hips"""
    z=r6.smooth(o['fr_z'],5); n=int(fps*(.17 if hi>50 and lo<3 else .1)); pk=[i for i in range(n,len(z)-n) if z[i]==z[i-n:i+n+1].min() and z[i]<-near]; q=[]
    for a,b in zip(pk,pk[1:]):
        if fps*.35<b-a<fps*2.2 and sp[a:b].min()>lo and sp[a:b].max()<hi and np.abs(np.degrees(turn[a:b])).mean()<maxturn: q.append((a,b))
    return q
def loop(name,lo=1.2,hi=99,win=.8):
    o,sp,turn,fps,g0,b=series(name,win=win); q=strides(o,sp,turn,fps,lo,hi)
    if not q: # a short clip: begin with the left foot, turn the phase by half
        o2=dict(o); o2['fr_z']=o['fl_z']; q=strides(o2,sp,turn,fps,lo,hi); half=True
    else: half=False
    if not q: return None
    C=[]
    for a,e in q:
        t=np.linspace(a,e,N+1); s=np.stack([np.interp(t,np.arange(len(sp)),o[k]) for k in CH],1); s-=np.linspace(0,1,N+1)[:,None]*(s[-1]-s[0]); C.append(s[:-1])
    C=np.array(C); m=np.median(C,0); d=np.sqrt(((C-m)**2)[:,:,:18].mean((1,2))); g=d<=np.percentile(d,70); m=C[g].mean(0); Q=[q[i] for i in np.nonzero(g)[0]]
    cyc=np.mean([(e-a)/fps for a,e in Q]); st=np.mean([sp[a:e].mean()*(e-a)/fps for a,e in Q])
    if half: m=np.roll(m,-int(np.argmin(m[:,CH.index('fr_z')])),axis=0)
    F=np.fft.rfft(m,axis=0)/N; H={k:[round(float(F[0,i].real),4)]+[round(float(x),4) for h in range(1,K+1) for x in(2*F[h,i].real,-2*F[h,i].imag)] for i,k in enumerate(CH)}
    return dict(name=name,cycle=round(float(cyc),3),stride=round(float(st),3),speed=round(float(st/cyc),2),strides=len(Q),spread=round(float(d[g].mean()),3),h=H)
def ev(L,ph): # value of every channel at a phase 0..1
    w=2*np.pi*np.asarray(ph); return {k:v[0]+sum(v[2*h-1]*np.cos(h*w)+v[2*h]*np.sin(h*w) for h in range(1,(len(v)-1)//2+1)) for k,v in L['h'].items()}
def oneshot(name,t0,t1,fixed,note):
    """a piece of a clip, 20 pictures a second. fixed: seen from where and how he stood at the start (falls), else seen from the walker (hip_x, hip_z = away from his smooth way) with his speed"""
    o,sp,turn,fps,g0,b=series(name,win=.35); a,e=int(t0*fps),min(int(t1*fps),len(sp)-1); idx=np.arange(a,e+1,fps/20); g=lambda v:np.round(np.interp(idx,np.arange(len(v)),v),3).tolist()
    if fixed:
        hp=b['hips']; z=b['torso'][a][:,2]*np.array([1,0,1]); z/=np.linalg.norm(z); Rm=np.stack([np.cross([0,1,0],z),[0,1,0],z],0); L=lambda q:q@Rm.T; W=lambda R:np.einsum('ij,tjk->tik',Rm,R); o={}; h=L(hp-hp[a]*np.array([1,0,1])); o['hip_x'],o['hip_y'],o['hip_z']=h[:,0],h[:,1]-g0-1.83,h[:,2]
        for k,R in(('pel',b['hip']),('che',b['sho']),('head',b['head'])):
            q=Ro.from_matrix(W(R)).as_quat(); q*=np.sign((q*np.roll(q,1,0)).sum(1)).cumprod()[:,None] if len(q)>1 else 1
            for i,x in enumerate(('qx','qy','qz','qw')): o[k+'_'+x]=q[:,i]
        P=clip(name)['P']
        for s in 'rl':
            S='Right' if s=='r' else 'Left'
            for n,j in(('f','Foot'),('k','Leg'),('h','Hand'),('e','ForeArm')):
                q=L(P[S+j]*r6.S-hp)
                for i,x in enumerate('xyz'): o[n+s+'_'+x]=q[:,i]
    return dict(clip=name,t0=t0,t1=t1,fps=20,fixed=fixed,note=note,speed=g(sp),turn=g(turn),ch={k:g(v) for k,v in o.items()})
SHOTS={'start_run':('104_53',.6,2.4,0,'stands, leans, runs off'),'start_run2':('104_54',.4,2.4,0,'the same man again'),'run_stop':('104_56',0,99,0,'runs and stops'),'run_stop2':('104_57',0,99,0,'runs and stops'),'run_quick_stop':('127_05',.2,2.6,0,'runs, stops hard, low, comes up'),'walk_stop':('16_33',0,99,0,'slow walk, stops'),
'wait_bus':('40_10',0,40,0,'waits for a bus: weight from leg to leg, looks'),'wait':('137_28',0,20,0,'normal waiting'),'stand':('111_28',0,20,0,'stands still: breathing and tiny shifts'),'stand2':('113_21',0,20,0,'stands still'),'look_around':('77_04',0,99,0,'looks around'),'look_around2':('77_01',0,99,0,'looks around, bends down'),'careful':('105_18',0,20,0,'careful walk, looks around'),
'fall_back':('90_18',.45,2.2,1,'the feet are pulled away: on the back. 0.72 balance lost, 1.18 on the ground'),'fall_face':('90_16',2.9,5.0,1,'flat on the face out of a jump'),'fall_knees':('85_15',2.2,4.2,1,'sinks on his knees and hands'),'fall_side':('88_04',7.8,9.2,1,'lands badly, sits'),'stumble':('104_13',.2,3.4,0,'stumbles forward, catches himself, bent low'),'hurt_stomach':('105_26',0,8,0,'walks with a hurt stomach'),'hurt_leg':('105_24',0,8,0,'walks with a hurt leg'),'bumped':('22_12',0,99,0,'one man stumbles into the other'),'bumped2':('23_12',0,99,0,'the other man')}
if __name__=='__main__':
    WALK='91_23 91_12 91_33 105_12 105_23 105_33 105_28 105_11 105_18 104_28 104_29 104_44 104_45 104_35 104_19 103_07 93_07 105_26 105_24 136_09 136_11 82_08'.split(); RUN='104_37 104_48 09_01 09_05 09_07 35_17 127_03 104_56'.split(); out={}
    for n in WALK+RUN:
        try: l=loop(n,.7,99,.8) if n in WALK else loop(n,4,99,.45)
        except FileNotFoundError: continue
        if l: out[n]=l; h=ev(l,np.linspace(0,1,40)); print('%-7s cycle %.2f s, stride %.2f studs, %.2f studs/s, %d strides (spread %.3f) | hips up/down %.2f side %.2f | pelvis turn %.0f roll %.0f | chest turn %.0f roll %.0f lean %.0f | head turn %.0f | foot swing %.2f'%(n,l['cycle'],l['stride'],l['speed'],l['strides'],l['spread'],np.ptp(h['hip_y']),np.ptp(h['hip_x']),*[np.degrees(np.ptp(h[k])) for k in('pel_y','pel_z','che_y','che_z')],np.degrees(np.mean(h['che_x'])),np.degrees(np.ptp(h['head_y'])),np.ptp(h['fr_z'])))
        else: print(n,'no clean stride')
    json.dump(out,open('loops.json','w'))
    sh={}
    for k,(n,a,e,f,note) in SHOTS.items():
        try: sh[k]=oneshot(n,a,e,f,note); print(k,n,len(sh[k]['speed'])/20,'s, speed %.1f..%.1f studs/s'%(min(sh[k]['speed']),max(sh[k]['speed'])))
        except Exception as x: print(k,n,'ERR',x)
    json.dump(sh,open('shots.json','w'))
