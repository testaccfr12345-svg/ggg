from armfit import *
LG=pos(ATT['LeftGrip'])
lgc=GREF[:3,:3]@LG+GREF[:3,3]; print('LeftGrip ref screen',project(lgc),'depth',-lgc[2])
TOP=np.array([0.525,0.603])
def hand(x):
    A=GREF@A_of(x); return A[:3,:3]@np.array([0,L/2,0])+A[:3,3]
def cost2(x):
    h=hand(x); e=np.linalg.norm(project(h)[0]-TOP)*20; dz=abs(-h[2]-(-lgc[2]))*2
    return 1-iou(arm_mask(GREF@A_of(x),x[6]))+e+dz
best=x0.copy()
for it in range(5):
    r=minimize(cost2,best,method='Powell',options={'xtol':1e-3,'ftol':1e-5,'maxfev':6000}); best=r.x
    print(it,'cost %.4f iou %.3f'%(r.fun,iou(arm_mask(GREF@A_of(best),best[6]))),'hand',project(hand(best)),-hand(best)[2],'w %.3f'%best[6])
np.save('armfit2.npy',best); print(np.round(A_of(best),4).tolist())
