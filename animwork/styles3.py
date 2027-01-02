import json
import numpy as np
exec(open('styles.py').read().split('ST=[')[0])
G=gun((0.29,-0.54,-0.36),6,0,-6)
def cfs(M): return [*M[:3,3],*M[:3,:3].ravel()]
json.dump([cfs(G@np.linalg.inv(IO)),cfs(arm(G,H,SH))],open('styles3.json','w'))
