import json, numpy as np, sys
r=json.load(open(sys.argv[1])); P=np.array([[346,191,1],[430,300,1]],float).T
a=int(sys.argv[2]) if len(sys.argv)>2 else -1; b=int(sys.argv[3]) if len(sys.argv)>3 else 99999
for n in sorted(r,key=int):
    if not a<=int(n)<b: continue
    W,cc=r[n]; W=np.array(W); q=W@P-P[:2]
    sc=np.sqrt(abs(np.linalg.det(W[:,:2]))); rot=np.degrees(np.arctan2(W[1,0],W[0,0]))
    print('%4s tip(%6.1f %6.1f) body(%6.1f %6.1f) sc %.3f rot %5.2f cc %.2f'%(n,q[0,0],q[1,0],q[0,1],q[1,1],sc,rot,cc))
