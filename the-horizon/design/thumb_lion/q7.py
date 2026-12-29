exec(open('/tmp/claude-0/s/616169558719/scratchpad/thumb/sam/pin.py').read())
import time; t0=time.time(); R=[]
def frame(at,turn,tor): return R2B4@(Matrix.Translation(Vector((-at[0],at[2],at[1])))@Matrix.Rotation(math.radians(turn),4,'Y')@Matrix.Translation((0,3,0))@MN.rot(*tor))
F=frame((0,0,0),0,(0,0,0)); print('BEST facing',[round(v,2) for v in F@Vector((0,0,-1))-F@Vector((0,0,0))],'L',[round(v,2) for v in F@Vector(MN.JOINT['Left Arm'])],'R',[round(v,2) for v in F@Vector(MN.JOINT['Right Arm'])])
for sc in(1.35,1.6):
 for pt in(0,18):
  for n,h in((-45,-30),(-45,-45),(-34,-34),(-60,-30),(-60,-45),(-20,-45)):
   for y in(0,14):
    if time.time()-t0>42: break
    o=beast('lionM','Run',.3,(0,0,0),90,{'Jaw_M':(0,0,-88),'Neck_M':(0,0,n),'Head_M':(0,y,h),'Shoulder_L':(0,0,40)},scale=sc,roll=180,pitch=-pt); b=json.loads(o['bones']); W=lambda k:o.matrix_world@Vector(b[k])
    J=skinpts(o,*LN,'Jaw_M',.8); H=skinpts(o,*LN,'Head_M',.8); hd,jw=W('Head_M'),W('Jaw_M'); le=max(J,key=lambda p:(p-jw).length); d=(jw-hd).normalized(); ue=max(H,key=lambda p:(p-hd).dot(d)); md=(ue+le)/2; best=None
    for mt in(0,20):
     for lean in(-10,-25,-40):
      for tz in(0,-15,-30):
       F0=frame((0,0,0),mt,(lean,0,tz)); LJ,RJ=F0@Vector(MN.JOINT['Left Arm']),F0@Vector(MN.JOINT['Right Arm']); mid=(LJ+RJ)/2
       for up in(1.0,1.25,1.5):
        for bk in(.5,.9,1.2):
         PO=md+Vector((0,bk,up))-mid; a,c=(LJ+PO-ue).length,(RJ+PO-le).length
         co=sum(max(0,v-1.7)**2+max(0,1.45-v)**2 for v in(a,c))+.00005*tz*tz+.1*abs(ue.z-le.z)*0
         if best is None or co<best[0]: best=(co,mt,lean,tz,*PO,a,c)
    R.append((best[0]+.15*max(0,2.2-abs(ue.x-le.x)),sc,pt,n,h,y,best[1:],[round(float(v),1) for v in(*ue,*le)])); bpy.data.objects.remove(o)
R.sort(key=lambda r:r[0])
for r in R[:14]: print('BEST',[round(float(v),2) for v in(r[0],*r[1:6])],'mt lean tz x y z a c',[round(float(v),2) for v in r[6]],r[7])
print('BEST n',len(R),round(time.time()-t0))
