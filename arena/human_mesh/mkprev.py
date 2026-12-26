import numpy as np, json, sys
V=np.load('V.npy'); h=json.load(open('hum.json'))
tris=lambda fs:[f for f in fs]
body=h['faces']['body']
used=sorted(set(i for f in body for i in f)); m={v:i for i,v in enumerate(used)}
meshes={'body':[V[used].tolist(),[[m[i] for i in f] for f in body],(0.75,0.55,0.45)]}
json.dump({'meshes':meshes,'views':[[[0,0,-12],[0,-0.3,0]],[[-12,0,0],[0,-0.3,0]],[[0,1.8,-3.2],[0,1.8,0]]],'out':'/tmp/claude-0/s/616169558719/scratchpad/human/p','lens':50},open('pv.json','w'))
