import json, numpy as np, math, itertools, sys
D=json.load(open('pts.json')); P=np.array(D['pts'])
def lookAt(f,up):
    z=-f; x=np.cross(up,z); x/=np.linalg.norm(x); y=np.cross(z,x); return np.stack([x,y,z],1)
def armFrame(d):
    Y=-d; X=np.cross(Y,np.array([0,0,-1.0]))
    if np.linalg.norm(X)<0.1: X=np.array([1.0,0,0])
    X/=np.linalg.norm(X)
    if X[0]<0: X=-X
    return np.stack([X,Y,np.cross(X,Y)],1)
def inside(R,c,half,w): return np.all(np.abs((w-c)@R)<half,axis=1)
pivot=np.array([1.5,0.5,0.0]); stop=np.array([1.1,1.05,0.0])
head_c=np.array([0,1.5,0.0]); larm_c=np.array([-1.5,0,0.0]); I=np.eye(3)
best=(1e9,None)
for pitch,yaw,gz,rx,ry,rz,roll,sl in itertools.product(range(20,71,5),range(0,41,10),(-0.6,-0.5,-0.35),np.arange(0.85,1.36,0.1),np.arange(1.05,1.36,0.1),np.arange(-0.2,0.41,0.15),(-20,0,20,40),(-0.3,0,0.3)):
    pr,yr=math.radians(pitch),math.radians(yaw)
    d=np.array([-math.sin(yr)*math.cos(pr),-math.sin(pr),-math.cos(yr)*math.cos(pr)])
    AR=armFrame(d); ac=pivot+d*(1+sl)
    grip=ac+AR@np.array([0,-1.0,gz]); hend=ac+AR@np.array([0,-1.0,0])
    f=np.array([rx,ry,rz])-grip; f/=np.linalg.norm(f)
    if f[1]<0.3: continue
    up=np.array([0,1.0,0])-f*f[1]; up/=np.linalg.norm(up)
    rr=math.radians(roll); Rz=np.array([[math.cos(rr),-math.sin(rr),0],[math.sin(rr),math.cos(rr),0],[0,0,1]])
    W=P@(lookAt(f,up)@Rz).T+grip
    n=int(inside(AR,ac+AR@np.array([0,0.2,0]),np.array([.5,.8,.5]),W).sum()+inside(I,np.zeros(3),np.array([1,1,.5]),W).sum()+inside(I,head_c,np.array([.62,.62,.62]),W).sum()+inside(I,larm_c,np.array([.5,1,.5]),W).sum())
    restMin=float(np.min(np.linalg.norm(W-stop,axis=1))); handMin=float(np.min(np.linalg.norm(W-hend,axis=1)))
    score=n*2+(40 if restMin>0.35 else restMin*5)+(40 if handMin>0.6 else 0)
    if score<best[0]: best=(score,dict(pitch=pitch,yaw=yaw,gz=gz,sl=sl,rest=[round(float(rx),2),round(float(ry),2),round(float(rz),2)],roll=roll,inside=n,restMin=round(restMin,3),handMin=round(handMin,3)))
print(best)
