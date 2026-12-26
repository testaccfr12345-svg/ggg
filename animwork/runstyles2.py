import json, numpy as np
exec(open('runstyles.py').read().split("json.dump")[0])
B={'1':(0.025,0.02,2,1.5,1.5),'2':(0.04,0.035,4,3,3),'3':(0.035,0.03,3,2.5,2.5),'4':(0.015,0.012,1.2,1,1),'5':(0.03,0.025,2.5,2,2),'6':(0.018,0.015,1.5,1,1.2)}
out=[]
for n,g in V:
    ax,ay,ar,yw,pp=B[n[0]]
    for ph,lab in [(0,'L step'),(np.pi/2,'mid'),(np.pi,'R step')]:
        c=np.cos(ph); dn=(1+np.cos(2*ph))/2
        bob=piv(-pp*dn,yw*c,ar*c,ax*c,-ay*dn,0)
        out.append([n+' '+lab,cfs(TILT@bob@piv(*g)@HOLD),cfs(LA)])
json.dump(out,open('runstyles2.json','w')); print(len(out))
