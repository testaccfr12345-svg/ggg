import json
import numpy as np
exec(open('styles.py').read().split('ST=[')[0].replace('L=3.072*0.4493','L=3.072*0.50'))
G=gun((0.29,-0.54,-0.36),6,0,-6)
def cfs(M): return [*M[:3,3],*M[:3,:3].ravel()]
json.dump(cfs(arm(G,(0.0,-0.08,-1.25),(-0.45,-1.8,0.3))),open('styles5.json','w'))
