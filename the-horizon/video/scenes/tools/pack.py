import json,numpy as np,re
from scipy.spatial.transform import Rotation as Ro,Slerp
D='/tmp/claude-0/s/616169558719/scratchpad/promo/sc/';C=json.load(open(D+'clips.json'))
W={'Run':'Running/KeyframeSequence','Walk':'Walk/KeyframeSequence','FightingIdle':'Fighting Idle/KeyframeSequence','FistIdle':'Publish Fist/FistIdle','FistLeft':'Publish Fist/FistLeft','FistRight':'Publish Fist/FistRight','BowDraw':'Publish Bow/BowDraw','BowShot':'Publish Bow/BowShot','HammerIdle':'Publish Hammer/HammerIdle','HammerSwing':'Publish Hammer/HammerSwing','SwordIdle':'Publish Sword/SwordIdle','SwordRight':'Publish Sword/SwordRight'}
o='return {\n'
for k,n in W.items():
    c=C[n];N=max(2,int(round(c['len']*30))+1);T=np.linspace(0,c['len'],N);o+=f'{k}={{len={c["len"]:.4f},n={N},loop={"true" if c["loop"] else "false"},j={{'
    for j,r in c['j'].items():
        if j=='HumanoidRootPart':continue
        r=np.array(sorted(r));_,u=np.unique(r[:,0].round(5),return_index=True);r=r[u];t=r[:,0]
        if len(r)==1:r=np.vstack([r,r]);r[1,0]+=1;t=r[:,0]
        q=Slerp(t,Ro.from_matrix(r[:,4:].reshape(-1,3,3)))(np.clip(T,t[0],t[-1])).as_quat();p=np.stack([np.interp(T,t,r[:,1+i]) for i in range(3)],1)
        for i in range(1,N):
            if (q[i]*q[i-1]).sum()<0:q[i]*=-1
        o+=f'["{j}"]={{'+','.join(('%.4f'%v).rstrip('0').rstrip('.') if abs(v)>5e-5 else '0' for v in np.hstack([p,q]).ravel())+'},'
    o+='}},\n'
    print(k,N,{j:round(float(np.degrees(Ro.from_matrix(np.array(r[0][4:]).reshape(3,3)).magnitude())),0) for j,r in c['j'].items()}, 'torso move',np.array(c['j'].get('Torso',[[0]*13]))[:,1:4].min(0).round(2),np.array(c['j'].get('Torso',[[0]*13]))[:,1:4].max(0).round(2))
o+='}\n';open(D+'Clips.luau','w').write(o);print(len(o))
b='return {\n'
for n in('Run','Rear'):b+=f'{n}='+open(D+f'bear_{n}.luau').read().strip()[len('return'):]+',\n'
b+='}\n';open(D+'BearClips.luau','w').write(b);print(len(b))
