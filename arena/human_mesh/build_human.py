import numpy as np, json
D='dl/'
V=[];G={};faces=[];cur=None
for line in open(D+'base.obj'):
    if line.startswith('v '): V.append([float(x) for x in line.split()[1:4]])
    elif line.startswith('g '): cur=line.split()[1]
    elif line.startswith('f '):
        idx=[int(t.split('/')[0])-1 for t in line.split()[1:]]
        G.setdefault(cur,[]).append(idx)
V=np.array(V)
def target(fn,w):
    for l in open(D+fn):
        if l[0]=='#' or not l.strip(): continue
        p=l.split(); V[int(p[0])]+=w*np.array([float(x) for x in p[1:4]])
target('caucasian-male-young.target',1.0)
target('universal-male-young-maxmuscle-averageweight.target',0.25)
target('male-young-averagemuscle-averageweight-idealproportions.target',0.5)
sk=json.load(open(D+'default.mhskel')); J=sk['joints']
def jp(name): return V[J[name]].mean(0)
def bh(b): return jp(sk['bones'][b]['head'])
BONES=['Hips','Chest','Neck','Head','UpperArmL','LowerArmL','HandL','UpperArmR','LowerArmR','HandR','UpperLegL','LowerLegL','FootL','UpperLegR','LowerLegR','FootR']
PAR=[-1,0,1,2,1,4,5,1,7,8,0,10,11,0,13,14]
piv={'Hips':bh('spine05'),'Chest':bh('spine03'),'Neck':bh('neck01'),'Head':bh('head')}
for s,S in (('L','.L'),('R','.R')):
    piv['UpperArm'+s]=bh('upperarm01'+S); piv['LowerArm'+s]=bh('lowerarm01'+S); piv['Hand'+s]=bh('wrist'+S)
    piv['UpperLeg'+s]=bh('upperleg01'+S); piv['LowerLeg'+s]=bh('lowerleg01'+S); piv['Foot'+s]=bh('foot'+S)
def mapb(n):
    s='L' if n.endswith('.L') else 'R' if n.endswith('.R') else ''
    b=n.split('.')[0]
    if b in('root','spine05','spine04') or b.startswith('pelvis'): return {'Hips':1}
    if b in('spine03','spine02','spine01','clavicle','breast'): return {'Chest':1}
    if b=='shoulder01': return {'Chest':0.5,'UpperArm'+s:0.5}
    if b.startswith('neck'): return {'Neck':1}
    if b.startswith('upperarm'): return {'UpperArm'+s:1}
    if b.startswith('lowerarm'): return {'LowerArm'+s:1}
    if b in('wrist',) or b.startswith('metacarpal') or b.startswith('finger'): return {'Hand'+s:1}
    if b.startswith('upperleg'): return {'UpperLeg'+s:1}
    if b.startswith('lowerleg'): return {'LowerLeg'+s:1}
    if b=='foot' or b.startswith('toe'): return {'Foot'+s:1}
    return {'Head':1}
W=np.zeros((len(V),len(BONES)))
for b,vw in json.load(open(D+'default_weights.mhw'))['weights'].items():
    m=mapb(b)
    for vi,w in vw:
        for k,f in m.items(): W[vi,BONES.index(k)]+=w*f
used=np.unique(np.concatenate([np.array(f).ravel() for g in ('body','helper-l-eye','helper-r-eye') for f in G[g]]))
eyes=set(np.unique(np.concatenate([np.array(f).ravel() for g in ('helper-l-eye','helper-r-eye') for f in G[g]])))
for vi in eyes: W[vi]=0; W[vi,3]=1
z=W.sum(1)==0; W[z,3]=1
W/=W.sum(1,keepdims=True)
def rot(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
for s,sx in (('L',1),('R',-1)):
    ia=[BONES.index(n+s) for n in('UpperArm','LowerArm','Hand')]
    p=piv['UpperArm'+s]; d=piv['LowerArm'+s]-p
    R=rot(d,np.array([0.2*sx,-1,0.02]))
    w=W[:,ia].sum(1)
    V=V+w[:,None]*((V-p)@R.T+p-V)
    for n in('LowerArm','Hand'): piv[n+s]=(piv[n+s]-p)@R.T+p
    ib=[BONES.index(n+s) for n in('LowerArm','Hand')]
    e=piv['LowerArm'+s]; up=e-p
    R2=rot(piv['Hand'+s]-e, up/np.linalg.norm(up)+np.array([0,0,0.18]))
    w2=W[:,ib].sum(1)
    V=V+w2[:,None]*((V-e)@R2.T+e-V)
    piv['Hand'+s]=(piv['Hand'+s]-e)@R2.T+e
V=V[:,[0,1,2]]*np.array([-1,1,-1])
for k in piv: piv[k]=piv[k]*np.array([-1,1,-1])
bv=V[list(set(used)-eyes)]
mn,mx=bv.min(0),bv.max(0); H=5.45; sc=H/(mx[1]-mn[1])
off=np.array([(mn[0]+mx[0])/2, mn[1], 0])
V=(V-off)*sc; V[:,1]-=3
for k in piv: piv[k]=(piv[k]-off)*sc; piv[k][1]-=3
ctr=V[list(set(used)-eyes)]; zc=(ctr[:,2].min()+ctr[:,2].max())/2
V[:,2]-=zc
for k in piv: piv[k][2]-=zc
np.save('V.npy',V); np.save('W.npy',W)
json.dump({'bones':BONES,'par':PAR,'piv':{k:list(map(float,v)) for k,v in piv.items()},'faces':{g:G[g] for g in('body','helper-l-eye','helper-r-eye')}},open('hum.json','w'))
print('height',V[list(set(used)-eyes)][:,1].min(),V[list(set(used)-eyes)][:,1].max(), {k:np.round(v,2).tolist() for k,v in piv.items()})
