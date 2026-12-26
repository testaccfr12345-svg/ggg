import json, numpy as np
from rig import *
gun = gun_from_anchor(HIP)
V=[((0.35,-2.4,1.2),(1.2,-2.5,0.9),(0.45,-3.0,1.5),(3,-3,0)),((0.4,-2.0,1.6),(1.2,-2.5,0.9),(0.45,-2.5,2.5),(3,-3,0)),((0.3,-2.8,0.8),(1.2,-2.5,0.9),(0.45,-2.2,1.2),(3,-3,0))]
frames=[]
for i,(lsh,rsh,lp,rp) in enumerate(V):
    fr = build(gun, lsh=np.array(lsh), rsh=np.array(rsh), lpole=np.array(lp), rpole=np.array(rp))
    frames.append(flat(fr,i))
json.dump({'frames':frames,'out':D+'out/idle','res':[480,270],'fov':80,'bolt_size':BOLT_SIZE,'arm_size':ARM_SIZE},open('job.json','w'))
