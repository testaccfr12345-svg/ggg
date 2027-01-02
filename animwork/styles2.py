import json, sys
import numpy as np
exec(open('styles.py').read().split('ST=[')[0])
ST=[('8 Tucked close',gun((0.24,-0.4,-0.36),6,0,-6),(H,SH))]+[('8 down %s'%n,gun((0.24,y,-0.36),6,0,-6),(H,SH)) for n,y in (('A',-0.47),('B',-0.54),('C',-0.61))]
def cfs(M): return [*M[:3,3],*M[:3,:3].ravel()]
json.dump([[n,cfs(G@np.linalg.inv(IO)),cfs(arm(G,*a))] for n,G,a in ST],open('styles2.json','w'))
