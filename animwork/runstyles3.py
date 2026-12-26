import json, numpy as np
exec(open('runstyles.py').read().split("json.dump")[0])
B={'1':(0.06,0.05,5,4,4),'2':(0.09,0.08,9,7,6),'3':(0.08,0.07,7,6,5),'4':(0.04,0.03,3,2.5,2.5),'5':(0.07,0.06,6,5,5),'6':(0.045,0.04,3.5,3,3)}
N=12; out=[]
for k in range(N):
    ph=2*np.pi*k/N
    for n,g in V:
        ax,ay,ar,yw,pp=B[n[0]]
        c=np.cos(ph); dn=(1+np.cos(2*ph))/2
        bob=piv(-pp*dn,yw*c,ar*c,ax*c,-ay*dn+ay*0.5,0)
        out.append([n,cfs(TILT@bob@piv(*g)@HOLD),cfs(LA)])
json.dump(out,open('runstyles3.json','w')); print(len(out))
