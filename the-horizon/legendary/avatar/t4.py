import sys,json; sys.path.insert(0,'.'); import bpy
from bpy_extras.object_utils import world_to_camera_view as w2c
bpy.ops.wm.read_factory_settings(use_empty=True)
from man import *
s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=32; s.render.threads_mode='FIXED'; s.render.threads=4; s.cycles.use_denoising=True; s.cycles.max_bounces=2; s.render.film_transparent=True; s.render.use_persistent_data=True
TH=24
C=[('male',(.80,.78,.73),(.78,.55,.41),0,17.2,0,None,None,'spear',1.03),
 ('cave2',(.10,.09,.085),None,3.7,14.8,14,None,'cave2_face','club',1.05),
 ('male',(.33,.17,.09),(.72,.50,.37),-3.9,14.8,-14,None,'male_face','spear',1.0),
 ('male',(.07,.06,.055),(.62,.43,.31),6.3,12.0,24,'mc','cave2_face','spear',1.04),
 ('cave2',(.50,.48,.45),(.80,.58,.43),-6.7,12.0,-24,'mc2','male_face','club',1.04)]
G=[]; PIV=[]
for i,(k,h,sk,x,d,t,hat,fc,st,sc) in enumerate(C):
    pose={'Right Arm':(14,0,TH),'Left Arm':(5,0,-6),'Head':(-5,0,0)}; at=(-x,0,-(17.2-d))
    ob=man(k,h,skin=sk,pose=pose,at=at,turn=-t,hat=hat,face=fc,scale=sc)
    root=Matrix.Translation(Vector(at))@Matrix.Rotation(math.radians(-t),4,'Y')@Matrix.Scale(sc,4)@Matrix.Translation((0,3,0)); J=Matrix.Translation((1,.5,0)); hand=root@J@rot(14,0,TH)@Vector((.5,-1.35,-.62)); sh=root@Vector((1.15,.6,-.4))
    o=stick(st); zs=[v.co.y for v in o.data.vertices]; f=1.18 if st=='spear' else 1.0; ln=(max(zs)-min(zs))*f*sc
    w=Matrix.Translation((hand.x,ln/2+(0 if st=='spear' else .15),hand.z))@(Matrix.Rotation(math.pi,4,'X') if st=='club' else Matrix.Identity(4))@Matrix.Scale(f*sc,4); o.matrix_world=R2B@w
    G.append({'body':[q for q in ob if q['owner']!='Right Arm'],'arm':[q for q in ob if q['owner']=='Right Arm'],'stick':[o]}); PIV.append((R2B@sh.to_4d()).to_3d())
g=bpy.data.materials.new('g'); g.use_nodes=True; g.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.10,.075,.05,1)
bpy.ops.mesh.primitive_plane_add(size=80); gr=bpy.context.object; gr.data.materials.append(g)
def Lt(n,p,e,c,r):
    l=bpy.data.lights.new(n,'POINT'); l.energy=e; l.color=c; l.shadow_soft_size=r; o=bpy.data.objects.new(n,l); o.location=p; s.collection.objects.link(o); return o
F=[Lt('f1',(.3,-6.4,1.5),1000,(1,1,1),.5),Lt('f2',(-1.2,-8.6,2.4),260,(1,1,1),.8)]
l=bpy.data.lights.new('g1','AREA'); l.energy=5200; l.size=5; o=bpy.data.objects.new('g1',l); o.location=(0,7,9.5); o.rotation_euler=(Vector((0,-4,2.5))-Vector((0,7,9.5))).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o); K=[o,Lt('g2',(-8,3,7),500,(1,1,1),1.5),Lt('g3',(8,3,7),500,(1,1,1),1.5)]
c=bpy.data.cameras.new('c'); c.sensor_width=36; c.lens=36*1400/1642; o=bpy.data.objects.new('c',c); o.location=(0,-17.2,2.6); o.rotation_euler=(math.radians(90),0,0); c.shift_y=(625-379.5)/1642; s.collection.objects.link(o); s.camera=o
W,H=1200,555; s.render.resolution_x,s.render.resolution_y=W,H; c.lens*=1092/1200*1200/1092
im=s.render.image_settings; im.file_format='OPEN_EXR'; im.color_mode='RGBA'; bpy.context.view_layer.update()
info={'pivot':[list(w2c(s,o,p))[:2] for p in PIV],'box':{}}
allo=[q for g_ in G for L in g_.values() for q in L]+[gr]
for st,on,off in(('fire',F,K),('gold',K,F)):
    for q in on: q.hide_render=False
    for q in off: q.hide_render=True
    for i,g_ in enumerate(G):
        for p,L in g_.items():
            for q in allo: q.visible_camera=q in L
            co=[w2c(s,o,q.matrix_world@Vector(b)) for q in L for b in q.bound_box]; a=[max(0,min(v.x for v in co)-.01),max(0,min(v.y for v in co)-.015),min(1,max(v.x for v in co)+.01),min(1,max(v.y for v in co)+.015)]
            if (a[2]-a[0])*W<12 or (a[3]-a[1])*H<12: continue
            s.render.use_border=True; s.render.use_crop_to_border=False; s.render.border_min_x,s.render.border_min_y,s.render.border_max_x,s.render.border_max_y=a; info['box']['%d_%s'%(i,p)]=a
            s.render.filepath=A+'lay/%s_%d_%s.exr'%(st,i,p); bpy.ops.render.render(write_still=True); print('L',st,i,p,flush=True)
json.dump(info,open(A+'lay/info.json','w')); print('done')
