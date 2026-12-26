import bpy,sys,math
from mathutils import Vector
S,RX,W,H,SM,OUT=sys.argv[-6],float(sys.argv[-5]),int(sys.argv[-4]),int(sys.argv[-3]),int(sys.argv[-2]),sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=S+'/map/v2w/MapOpen.fbx')
ob=[o for o in bpy.context.scene.objects if o.type=='MESH'];sc=bpy.context.scene
V=[o.matrix_world@v.co for o in ob for v in o.data.vertices];mn=Vector(map(min,zip(*V)));mx=Vector(map(max,zip(*V)));print('BOX',mn,mx,[o.name for o in ob])
m=bpy.data.materials.new('m');m.use_nodes=True;nt=m.node_tree;p=nt.nodes['Principled BSDF'];p.inputs['Specular IOR Level'].default_value=.25
def T(n,cs):
    i=nt.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(S+'/map/blank/'+n);i.image.colorspace_settings.name=cs;return i.outputs[0]
nt.links.new(T('OpenColor.png','sRGB'),p.inputs['Base Color']);nt.links.new(T('OpenRoughness.png','Non-Color'),p.inputs['Roughness']);nm=nt.nodes.new('ShaderNodeNormalMap');nm.inputs[0].default_value=1.4;nt.links.new(T('OpenNormal.png','Non-Color'),nm.inputs[1]);nt.links.new(nm.outputs[0],p.inputs['Normal'])
for o in ob:o.data.materials.clear();o.data.materials.append(m)
c=(mn+mx)/2;L=max(mx-mn);d=[mx[i]-mn[i] for i in range(3)];ax=d.index(min(d));print('thin axis',ax,d)
cam=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cam);sc.collection.objects.link(co);sc.camera=co;cam.type='ORTHO'
out=Vector((0,0,0));out[ax]=float(RX);co.location=c+out*L*3;up=2 if ax!=2 else 1
q=(-out).to_track_quat('-Z','Y' if ax!=2 else 'Y');co.rotation_euler=(q@__import__('mathutils').Quaternion((0,0,1),math.pi/2)).to_euler();cam.ortho_scale=max(d)*1.06
bpy.context.view_layer.update();R=co.matrix_world.to_3x3()
def A(pos,e,s,col):
    l=bpy.data.lights.new('a','AREA');l.energy=e*L*L;l.size=s*L;l.color=col;o=bpy.data.objects.new('a',l);sc.collection.objects.link(o);o.location=c+R@(Vector(pos)*L);o.rotation_euler=(c-o.location).to_track_quat('-Z','Y').to_euler()
A((-1.3,1.2,1.1),62,.5,(1,.80,.55));A((1.5,-.4,1.6),12,1.6,(.75,.86,1))
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.45,.4,1);w.node_tree.nodes['Background'].inputs[1].default_value=.12
sc.render.engine='CYCLES';sc.cycles.samples=SM;sc.cycles.use_denoising=True;sc.render.threads_mode='FIXED';sc.render.threads=4;sc.render.film_transparent=True;sc.view_settings.view_transform='Standard';sc.render.resolution_x=W;sc.render.resolution_y=H;sc.render.filepath=OUT;sc.render.image_settings.color_mode='RGBA';bpy.ops.render.render(write_still=True)
