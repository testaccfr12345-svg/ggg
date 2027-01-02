import json
import numpy as np
exec(open('styles.py').read().split('ST=[')[0])
G=gun((0.29,-0.54,-0.36),6,0,-6)
def cfs(M): return [*M[:3,3],*M[:3,:3].ravel()]
V=[('now',H,SH),('A',(0.0,-0.08,-1.25),(-0.45,-1.8,0.3)),('B',(0.02,-0.1,-1.2),(-0.25,-1.85,0.3)),('C',(0.03,-0.12,-1.15),(-0.05,-1.9,0.35))]
json.dump([[n,cfs(G@np.linalg.inv(IO)),cfs(arm(G,t,s))] for n,t,s in V],open('styles4.json','w'))
