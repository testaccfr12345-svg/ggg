"""fallcheck.py : speed of every part between frames (nothing may teleport), how he starts from a standing aim, mirrored falls"""
from npcdraw import *
for n in ('back','front','side','drop','sit'):
    for side in (1,-1):
        T=np.arange(0,1.8,1/60); R,d=frames([dict(fall=n,t=float(t),side=side) for t in T],'fc'); o=[]
        for a,y in (('head',.55),('ra',-1),('la',-1),('rl',-1),('ll',-1),('torso',0)): p=np.array([(r[a]@np.array([0,y,0,1]))[:3] for r in R]); v=np.linalg.norm(np.diff(p,axis=0),axis=1)*60; o.append('%s %.0f'%(a,v.max()))
        still=max(np.linalg.norm(R[-1][a][:3,3]-R[-13][a][:3,3]) for a in ('head','ra','la','rl','ll','torso')); print('%-6s %2d fastest (studs/s): %s | still at the end: moves %.3f'%(n,side,', '.join(o),still))
