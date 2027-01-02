import numpy as np, json
V=np.load('V.npy'); W=np.load('W.npy'); h=json.load(open('hum.json'))
B=h['bones']; piv={k:np.array(v) for k,v in h['piv'].items()}
body=h['faces']['body']; eyeF=h['faces']['helper-l-eye']+h['faces']['helper-r-eye']
N=np.zeros_like(V)
for f in body:
    p=V[f]; n=np.cross(p[1]-p[0],p[2]-p[0])+(np.cross(p[2]-p[0],p[3]-p[0]) if len(f)==4 else 0)
    N[f]+=n
N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); N=-N if False else N
bi=lambda n:B.index(n)
dom=W.argmax(1)
bodyV=sorted(set(i for f in body for i in f))
hv=[i for i in bodyV if dom[i]==bi('Head')]
top=V[hv,1].max()
eL=V[sorted(set(i for f in h['faces']['helper-l-eye'] for i in f))].mean(0)
eR=V[sorted(set(i for f in h['faces']['helper-r-eye'] for i in f))].mean(0)
eyeY=(eL[1]+eR[1])/2; eyeZ=(eL[2]+eR[2])/2; Hh=top-eyeY
zF=V[hv,2].min(); zB=V[hv,2].max()
belt=piv['UpperLegL'][1]+0.2
ankle=piv['FootL'][1]+0.16
reg=np.array(['skin']*len(V),dtype=object)
for i in bodyV:
    v=V[i]; d=B[dom[i]]
    if d in('Chest','Hips') or d.startswith('UpperArm'):
        if d.startswith('UpperArm'):
            s=d[-1]; a=piv['UpperArm'+s]; b=piv['LowerArm'+s]; t=(v-a)@(b-a)/((b-a)@(b-a))
            if t<0.5: reg[i]='shirt'
        elif v[1]>belt: reg[i]='shirt'
        else: reg[i]='pants'
    if d.startswith('UpperLeg') or d.startswith('LowerLeg'): reg[i]='pants'
    if d=='Chest' and v[1]>piv['Neck'][1]-0.02 and abs(v[0])<0.28: reg[i]='skin'
    if d.startswith('Foot') or (v[1]<ankle and (d.startswith('LowerLeg') or d.startswith('Foot'))): reg[i]='shoes'
    if d in('Head','Neck'):
        t=np.clip((v[2]-zF)/(zB-zF),0,1)
        line=eyeY+Hh*(0.52-1.3*max(0,t-0.3)-0.25*max(0,abs(v[0])-0.12))
        ear=abs(v[0])>0.255 and v[1]<eyeY+0.2*Hh and v[1]>eyeY-0.45*Hh
        if v[1]>line and not ear and (d=='Head' or t>0.6): reg[i]='hair'
        for e in(eL,eR):
            if eyeY+0.115*Hh+0.25*max(0,abs(v[0])-abs(e[0]))<v[1]<eyeY+0.175*Hh+0.25*max(0,abs(v[0])-abs(e[0])) and abs(v[0]-e[0])<0.095 and v[2]<eyeZ+0.02 and abs(v[0])>0.025: reg[i]='brow'
infl={'shirt':0.02,'pants':0.028,'shoes':0.05,'hair':0.012,'brow':0.006,'skin':0}
COL={'skin':(0.78,0.58,0.46),'shirt':(0.25,0.28,0.25),'pants':(0.21,0.24,0.30),'shoes':(0.12,0.11,0.10),'hair':(0.16,0.12,0.09),'brow':(0.15,0.10,0.07),'sclera':(0.92,0.9,0.86),'iris':(0.30,0.19,0.10),'pupil':(0.02,0.02,0.02)}
groups={}
for f in body:
    rs=[reg[i] for i in f]; r=max(set(rs),key=rs.count)
    groups.setdefault(r,[]).append(f)
for e,side in((eL,'l'),(eR,'r')):
    ef=h['faces']['helper-%s-eye'%side]; ev=sorted(set(i for f in ef for i in f)); c=V[ev].mean(0); r=np.abs(V[ev]-c).max()
    for f in ef:
        z=(V[f][:,2].mean()-c[2])/r; rr=np.hypot(*(V[f][:,:2].mean(0)-c[:2]))/r
        k='pupil' if z<-0.6 and rr<0.17 else 'iris' if z<-0.6 and rr<0.42 else 'sclera'
        groups.setdefault(k,[]).append(f)
for i in range(len(V)):
    V[i]+=N[i]*infl.get(reg[i],0)
np.save('V2.npy',V); np.save('N.npy',N)
json.dump({'groups':groups,'col':COL},open('groups.json','w'))
print({k:len(v) for k,v in groups.items()})
meshes={}
for k,fs in groups.items():
    used=sorted(set(i for f in fs for i in f)); m={v:i for i,v in enumerate(used)}
    meshes[k]=[V[used].tolist(),[[m[i] for i in f] for f in fs],COL[k]]
json.dump({'meshes':meshes,'views':[[[0,0,-12],[0,-0.3,0]],[[-12,0,-4],[0,-0.3,0]],[[0.6,1.9,-2.6],[0,1.85,0]],[[1.6,1.9,1.6],[0,1.8,0]]],'out':'/tmp/claude-0/s/616169558719/scratchpad/human/q','lens':50},open('pv.json','w'))
