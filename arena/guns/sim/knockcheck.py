"""knockcheck.py : is the change from 'new magazine in the hand' to 'the magazine' invisible, does the hand stay on it, how many magazines are seen when, cancels in every phase"""
import strip as T,suite,numpy as np,kickcmp as K
def M(c): m=np.eye(4); m[:3,3]=c[:3]; m[:3,:3]=np.array(c[3:]).reshape(3,3); return m
r=T.run(suite.REPO+'/guns',False,2.6); S=r['statics']; ids={n:[i+1 for i,s in enumerate(S) if s['name']==n] for n in('Mag','NewMag','LeftArm')}
def pos(f,n): return [M(p[1]) for p in f['parts'] if p[0] in ids[n]]
F=[f for f in r['frames'] if -.05<=f['t']-2.5<=2.6]; vis=[]; prev={}
for f in F: vis.append((round(f['t']-2.5,3),len(pos(f,'Mag')),len(pos(f,'NewMag'))))
ch=[v for i,v in enumerate(vis) if i==0 or v[1:]!=vis[i-1][1:]]; print('magazines (time, main, new):',ch)
k=next(i for i,f in enumerate(F) if f['t']-2.5>=.7349); a=[f for f in F]
def last(n,i):
    while i>=0:
        q=pos(F[i],n)
        if q: return q[-1],i
        i-=1
b,i=last('NewMag',k-1); c=[m for m in pos(F[k+1],'Mag')]; d=min(np.linalg.norm(b[:3,3]-m[:3,3]) for m in c); b2,_=last('NewMag',i-1); print('step of the new magazine at the swap %.3f studs in 1-2 frames, the frame before %.3f'%(d,np.linalg.norm(b[:3,3]-b2[:3,3])))
bad=0
for at in(.05,.2,.35,.5,.6,.7,.72,.74,.8,1.0,1.3,1.6,1.7,2.0):
    q=K.run('AKM',suite.REPO+'/guns',[[0.1,'equip','AKM'],[1.3,'fire_down'],[1.33,'fire_up'],[2.5,'reload'],[2.5+at,'unequip'],[3.2+at,'equip','AKM'],[4.3+at,'fire_down'],[4.33+at,'fire_up']],5.0+at,'kc',False)
    ids2={n:[i+1 for i,s in enumerate(q['statics']) if s['name']==n] for n in('Mag','NewMag')}; g=[f for f in q['frames'] if f['t']>4.2+at]; n=[sum(p[0] in ids2['NewMag'] for p in f['parts']) for f in g]; m=[sum(p[0] in ids2['Mag'] for p in f['parts']) for f in g]; shots=sum(1 for l in q['logs'] if l[1]=='remote' and l[2]=='shot'); ok=max(n)==0 and min(m)>=1 and shots==2 and not q.get('errors'); bad+=not ok
    if not ok: print('cancel at',at,'new mag visible',max(n),'mag',min(m),'shots',shots,q.get('errors'))
print('cancelled in 14 phases, problems:',bad)
