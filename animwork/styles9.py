import json
import numpy as np
exec(open('styles8.py').read().split('\nV=[')[0])
V=[('1',(-0.15,-0.40,0.0),0.03),('2',(-0.08,-0.32,0.1),0.03),('3',(-0.22,-0.36,0.0),0.03),('4',(-0.12,-0.45,0.05),0.03)]
out=[]
for n,e,dy in V:
    E=campt(e)
    for y in np.arange(0.12,-0.3,-0.005):
        tip=np.array([-0.01,y,-1.0]); A=armL(tip,tip-E)
        if hits(A)==0: break
    tip=np.array([-0.01,y-dy,-1.0]); A=armL(tip,tip-E)
    print(n,round(y-dy,3),hits(A))
    out.append([n,cfs(G@np.linalg.inv(IO)),cfs(A)])
json.dump(out,open('styles9.json','w'))
