import json,numpy as np
s={int(k):np.array(v) for k,v in json.load(open('sim_move.json')).items()}
segs=[(118,184),(243,332),(376,466),(1072,1141)]
for a,b in segs:
    ks=[k for k in range(a,b+1) if k in s and s[k][4]>0.7]
    X=np.array([s[k] for k in ks])
    print(a,b,len(ks),'cc min %.2f'%X[:,4].min())
    for k in ks[::3]: print('  %d dx %6.1f dy %6.1f s %.3f r %5.1f cc %.2f'%(k,*s[k]))
