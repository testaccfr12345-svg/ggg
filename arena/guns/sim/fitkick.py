"""two springs (wrists + arms) fitted to the measured pitch curves; peak of the sum = 1"""
import numpy as np
from scipy.optimize import least_squares
def imp(t,f,z): # impulse response scaled to peak 1
    w=2*np.pi*f
    if z<0.999: wd=w*np.sqrt(1-z*z); y=np.exp(-z*w*t)*np.sin(wd*t); tp=np.arctan2(np.sqrt(1-z*z),z)/wd; return y/(np.exp(-z*w*tp)*np.sin(wd*tp))
    y=t*np.exp(-w*t); return y/(np.exp(-1)/w)
T=np.linspace(0,0.7,1401)
# target = between Modern Warfare 2019 (.50 GS) and the real 300 fps footage, relative to the peak
targets={
 'deagle':[(0.017,.62),(0.034,.93),(0.05,1.0),(0.067,.86),(0.09,.62),(0.11,.52),(0.14,.50),(0.17,.46),(0.21,.33),(0.26,.15),(0.31,.02),(0.36,-.04),(0.42,-.04),(0.55,0)],
 'usp':[(0.017,.72),(0.034,1.0),(0.05,.88),(0.067,.62),(0.09,.38),(0.12,.33),(0.15,.27),(0.19,.12),(0.23,.0),(0.28,-.05),(0.35,-.03),(0.45,0)],
}
for n,tg in targets.items():
    t=np.array([a for a,_ in tg]); y=np.array([b for _,b in tg]); best=None
    for f1 in (3,4,5,6):
        for f2 in (1.2,1.6,2.0):
            def res(p):
                a,f,z,b,g,q=p; return a*imp(t,f,z)+b*imp(t,g,q)-y
            r=least_squares(res,[.7,f1,.6,.5,f2,.6],bounds=([.2,2.0,.35,.05,.8,.4],[1.2,9,1,1.0,3.0,1]))
            if best is None or r.cost<best.cost: best=r
    p=best.x; s=p[0]*imp(T,p[1],p[2])+p[3]*imp(T,p[4],p[5]); pk=s.max()
    print(n,'wrist %.2f of peak, %.2f Hz z %.2f | arms %.2f, %.2f Hz z %.2f | peak at %.3f s, err %.3f'%(p[0]/pk,p[1],p[2],p[3]/pk,p[4],p[5],T[s.argmax()],np.sqrt(2*best.cost/len(t))))
    print('   ',' '.join('%.2f:%.2f'%(q,(p[0]*imp(np.array([q]),p[1],p[2])+p[3]*imp(np.array([q]),p[4],p[5]))[0]/pk) for q in (0.017,0.033,0.05,0.067,0.083,0.1,0.117,0.133,0.15,0.183,0.217,0.25,0.3,0.35,0.4,0.5)))
