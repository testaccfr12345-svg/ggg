from tables import *
from smooth_tabs import smooth
E=smooth(E,1.4); X=smooth(X,1.4); LOOP=smooth(LOOP,1.4,True)
H=np.load('h_burst.npy')
tap=np.ones(len(H)); 
for k in range(len(H)): tap[k]=np.clip((30-k)/6,0,1) if k>=24 else 1
SHOT=[np.eye(4)]
for k in range(31):
    q=H[k]*tap[k]; M,e=fitM((q[0],q[1],1+q[2]/100,q[3]),IDLE,P_H,'H'); SHOT.append(M)
def armw_E(f): return float(sstep((f-108)/4))
def armw_X(f): return float(1-sstep((f-178)/14))
def cfs(M): 
    R=M[:3,:3]; t=M[:3,3]; return [t[0],t[1],t[2],R[0,0],R[0,1],R[0,2],R[1,0],R[1,1],R[1,2],R[2,0],R[2,1],R[2,2]]
inv=np.linalg.inv(np.load("idle_old.npy"))
def tab(Gs,ws=None,aw=None):
    rows=[]
    for i,G in enumerate(Gs):
        r=cfs(G@inv)
        if ws is not None: r+= [ws[i],aw[i]]
        rows.append('{'+','.join('%.4f'%v for v in r)+'}')
    return '{'+','.join(rows)+'}'
EWa=[armw_E(f) for f in E_fr]; XWa=[armw_X(f) for f in X_fr]
out='local HOLD = CFrame.new('+','.join('%.4f'%v for v in cfs(IDLE@inv))+')\nlocal ANIM = { Enter = %s, Exit = %s, Loop = %s, Shot = %s }\n'%(tab(E,EW,EWa),tab(X,XW,XWa),tab(LOOP),'{'+','.join('{'+','.join('%.4f'%v for v in cfs(M))+'}' for M in SHOT)+'}')
open('anim_tables.lua','w').write(out); print(len(out))
LD=np.eye(4)
