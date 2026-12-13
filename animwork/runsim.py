import json, numpy as np, math, random
exec(open('runstyles.py').read().split("json.dump")[0])
from scipy.spatial.transform import Rotation as R
RP=np.array([0.29,-0.54,-0.36])
def cf(pos,rx,ry,rz):
    M=np.eye(4); M[:3,:3]=R.from_euler('XYZ',[rx,ry,rz]).as_matrix(); M[:3,3]=pos; return M
def T(v): M=np.eye(4); M[:3,3]=v; return M
random.seed(3)
dt=1/60; hv=16; S=dict(gait=0,run=0,runA=0,amp=1,p=np.zeros(3),v=np.zeros(3))
out=[]
for f in range(120):
    t=f*dt
    runT=1; moveT=min(hv/16,1.3)
    S['run']+=(runT-S['run'])*min(1,dt*5)
    S['runA']+=(moveT-S['runA'])*min(1,dt*6)
    ps=math.floor(S['gait']); S['gait']+=dt*(2.2+hv*0.04)*min(S['runA']*3,1)
    if math.floor(S['gait'])!=ps: S['amp']=0.88+random.random()*0.24
    g=S['gait']; st=g%1; A=S['runA']*S['amp']
    body=np.array([0.05*A*math.sin(math.pi*g),-0.07*A*math.cos(2*math.pi*(st-0.25))-0.035*A*(st/0.04)*math.exp(1-st/0.04),0])
    fk=620; fc=2*0.6*math.sqrt(620); n=max(1,math.ceil(dt*240))
    for _ in range(n):
        S['v']=S['v']+((body-S['p'])*fk-S['v']*fc)*(dt/n); S['p']=S['p']+S['v']*(dt/n)
    rel=S['p']-body; sw=math.sin(math.pi*g)
    rb=cf(RP+np.array([rel[0]+0.02*A*sw,rel[1],0]),rel[1]*0.8,math.radians(2.5)*A*math.sin(math.pi*g+0.5),math.radians(2)*A*sw)@T(-RP)
    r=S['run']; lr=r*r*(3-2*r)
    low=cf(RP+np.array([-0.02,-0.035,0.03])*lr,math.radians(-14*lr),math.radians(8*lr),math.radians(-6*lr))@T(-RP)
    if f%2==0: out.append(['run',cfs(TILT@rb@low@HOLD),cfs(LA)])
json.dump(out,open('runsim.json','w')); print(len(out))
