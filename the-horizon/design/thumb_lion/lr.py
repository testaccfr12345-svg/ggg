import os
exec(open('/tmp/claude-0/s/616169558719/scratchpad/thumb/sam/lib.py').read())
LN=('SKM_Lion_Male_Animations','SKM_Lion_Male')
def ride(cl,fr,tw,sc,sit,man_turn,pose,up,lo,jaw=-62,lturn=90,pitch=0,roll=0,near='up',face=None,z0=0):
    """caveman on the lion's shoulders. sit = (x,y,z) from the lion's neck bone to his seat"""
    o=beast('lionM',cl,fr,(0,0,z0),lturn,{'Jaw_M':(0,0,jaw),**tw},scale=sc,pitch=pitch,roll=roll); b=json.loads(o['bones']); W=lambda k:o.matrix_world@Vector(b[k])
    J=skinpts(o,*LN,'Jaw_M',.8); H=skinpts(o,*LN,'Head_M',.8); hd,jw,nk=W('Head_M'),W('Jaw_M'),W('Neck_M')
    le=max(J,key=lambda p:(p-jw).length); H2=sorted(H,key=lambda p:(p-jw).length); E=[p for p in H]; 
    fwd=(o.matrix_world.to_3x3()@Vector((0,-1,0))).normalized(); s0=Vector((nk.x+sit[0],nk.y+sit[1],nk.z+sit[2])); at=(s0.x,s0.y,s0.z-2)
    return o,b,W,J,H,le,at,nk,hd,jw
if __name__=='__main__':
    for i,(tw) in enumerate(({'Neck_M':(0,0,20),'Head_M':(0,0,20)},{'Neck_M':(0,0,20),'Head_M':(0,0,40)},{'Neck_M':(0,0,-20),'Head_M':(0,0,-20)},{'Neck_M':(0,0,20),'Head_M':(0,20,30)},{'Neck_M':(0,0,20),'Head_M':(0,-20,30)},{'Neck_M':(0,0,20),'Head_M':(20,0,30)})):
        o=animal(*LN,'LieDown',.95,{'Jaw_M':(0,0,-62),**tw},at=((i%3)*13,0,-(i//3)*10),turn=90); 
        b=json.loads(o['bones']); print(i,{k:[round(v,2) for v in (o.matrix_world@Vector(b[k]))-o.matrix_world.translation] for k in('Head_M','Neck_M','Jaw_M','Chest_M')})
    light('SUN',(-10,-20,30),(0,0,0),4,(1,.95,.9),.1); world((.5,.6,.7),.8); camera((16,-70,-4),(15,0,-4),62); render(T+'sam/lr.png',1400,800,10,th=4,bounces=2)
