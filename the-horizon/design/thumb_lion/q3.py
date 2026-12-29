exec(open('/tmp/claude-0/s/616169558719/scratchpad/thumb/sam/pin.py').read())
exec(open(T+'sam/qv.py').read()); k=os.environ['V']; X0=0
def frame(at,turn,tor): return R2B4@(Matrix.Translation(Vector((-at[0],at[2],at[1])))@Matrix.Rotation(math.radians(turn),4,'Y')@Matrix.Translation((0,3,0))@MN.rot(*tor))
def auto(v,ue,le):
    if 'rs' not in v: return
    th=math.atan2(ue.z-le.z,ue.x-le.x)*v.get('tk',.8); v['pose']['Torso']=(v['ln_'],0,-math.degrees(th)); F0=frame((0,0,0),v['mt'],v['pose']['Torso']); mid=(F0@Vector(MN.JOINT['Left Arm'])+F0@Vector(MN.JOINT['Right Arm']))/2
    p=(ue+le)/2+Vector((-math.sin(th)*v['rs'],v['bk'],math.cos(th)*v['rs']))-mid; v['x'],v['yy'],v['z']=p.x,p.y,p.z+2; print('auto tilt',round(math.degrees(th)),[round(q,2) for q in p])
for i,v in enumerate(V[k]):
    B4=set(bpy.data.objects)
    o=beast('lionM','Run',.3,(0,0,0),90,{'Jaw_M':(0,0,v.get('jaw',-76)),'Neck_M':(0,0,v['n']),'Head_M':(0,v.get('y',18),v['h']),**v.get('tw',{'Shoulder_L':(0,0,62)})},scale=v['sc'],roll=180+v.get('ro',0),pitch=-v['pt']); b=json.loads(o['bones']); W=lambda q:o.matrix_world@Vector(b[q])
    J=skinpts(o,*LN,'Jaw_M',.8); H=skinpts(o,*LN,'Head_M',.8); hd,jw=W('Head_M'),W('Jaw_M'); le=max(J,key=lambda p:(p-jw).length); d=(jw-hd).normalized(); ue=max(H,key=lambda p:(p-hd).dot(d))
    if v.get('pm'): part_mane(o,[(jw,le+(le-jw)*.25,v['pm'])])
    auto(v,ue,le); print(k,i,'nose',[round(q,2) for q in ue],'jaw',[round(q,2) for q in le]); posed((v['x'],v.get('yy',-.15),v['z']-2),v['mt'],v['pose'],{'Left Arm':ue+Vector(v['up']),'Right Arm':le+Vector(v['lo'])})
    bpy.context.view_layer.update(); M=Matrix.Translation((i*13-ue.x,0,-ue.z))
    for q in [q for q in bpy.data.objects if q not in B4 and q.parent is None]: q.matrix_world=M@q.matrix_world
light('SUN',(-8,-20,20),(0,0,0),4,(1,.95,.9),.1); world((.5,.6,.7),.8); n=len(V[k]); a=math.radians(AZ); c=Vector(((n-1)*6.5-1.2,0,-1.2))
camera((c.x+40*math.sin(a),c.y-40*math.cos(a),c.z+EL),c,36*40/(13*n)*.95); render(T+f'sam/q3{k}.png',700*n,620,10,th=2,bounces=2)
