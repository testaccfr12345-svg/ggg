"""show.py OUT VIEW w h samples: nice light"""
from kit import *
import sys
out,view=sys.argv[1:3]; w,h,sp=map(int,sys.argv[3:6])
BL=sys.argv[6] if len(sys.argv)>6 else 'game'; bpy.ops.wm.open_mainfile(filepath='out/%s.blend'%BL); sc=bpy.context.scene
if len(sys.argv)<8:
    o=bpy.data.objects['DustCover']; p=Vector((-18.0,0,-9.6)); o.matrix_world=Matrix.Translation(p)@Matrix.Rotation(math.radians(-168),4,'Y')@Matrix.Translation(-p)@o.matrix_world
W=bpy.data.worlds.new('w'); sc.world=W; W.use_nodes=True; nt=W.node_tree; bg=nt.nodes['Background']
# soft room: bright above, dark below, so that metal has something to mirror
tc=nt.nodes.new('ShaderNodeTexCoord'); sx=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'],sx.inputs[0]); rp=nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(sx.outputs[2],rp.inputs[0])
e=rp.color_ramp.elements; e[0].position=0; e[0].color=(.012,.013,.016,1); e[1].position=1; e[1].color=(.20,.22,.26,1); nt.links.new(rp.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=.9
def strip(loc,tgt,e,sx_,sy_,c):
    l=bpy.data.lights.new('a','AREA'); l.shape='RECTANGLE'; l.size=sx_; l.size_y=sy_; l.energy=e; l.color=c; o=link(bpy.data.objects.new('a',l)); o.location=loc; o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Z' if abs(loc[2])<900 else 'Y').to_euler()
EXPLODE=dict(Magazine=(0,0,-75),Rounds=(-120,92,-92),BoltCarrier=(-95,-20,18),ChargingHandle=(0,150,48),DustCover=(-150,-10,-6),Trigger=(-62,-6,-26),Selector=(150,40,-20),MagButton=(-120,-10,-38),BoltCatch=(140,-40,-30),ForwardAssist=(-46,62,-4),Stock=(0,120,0),Grip=(0,36,-46),Handguard=(0,-70,0),Barrel=(0,-190,0),Muzzle=(0,-255,0),Foregrip=(0,-70,-60),RedDot=(0,-10,72),Glass=(0,-10,72),Dot=(0,-10,72),RearSight=(0,10,56))
if view.startswith('ex'):
    for n,v in EXPLODE.items(): bpy.data.objects[n].matrix_world=Matrix.Translation(v)@bpy.data.objects[n].matrix_world
T=(0,0,0)
strip((250,0,1300),T,1.0e7,900,2200,(1,.97,.93)); strip((1500,-500,350),T,5.5e6,300,1500,(1,.93,.84)); strip((1200,1100,500),T,4e6,400,700,(.80,.89,1)); strip((-1500,200,500),T,6e6,350,1800,(.86,.92,1)); strip((300,-2300,300),(0,-300,0),2e6,500,500,(.9,.95,1))
V=dict(ex=((-1750,560,620),(0,-20,-30),37,0),hero=((-1500,-700,330),(0,-20,-36),31,0),heroL=((1400,700,380),(0,-6,-36),31,0),cmp=((-2600,-10,-41),(0,-10,-41),0,800),left=((1500,560,330),(0,-15,-28),30,0),right=((-1450,520,340),(0,-15,-28),30,0),L=((2600,-8,-40),(0,-8,-40),0,840),R=((-2600,-8,-40),(0,-8,-40),0,840),
 recR=((-520,260,170),(-5,85,-14),27,0),recL=((520,250,150),(5,95,-20),27,0),front=((-620,-900,260),(0,-210,10),28,0),back=((-160,620,230),(0,60,10),36,0),fp=((105,250,150),(30,-900,70),0,0),mag=((-330,250,-260),(0,45,-80),30,0),top=((260,330,460),(0,0,20),40,0))[view]
c=bpy.data.cameras.new('c'); o=link(bpy.data.objects.new('c',c)); o.location=V[0]; o.rotation_euler=(Vector(V[1])-Vector(V[0])).to_track_quat('-Z','Y').to_euler(); c.clip_start=1; c.clip_end=20000
if V[3]: c.type='ORTHO'; c.ortho_scale=V[3]
elif V[2]: c.sensor_fit='HORIZONTAL'; c.angle_x=math.radians(V[2])
else: c.sensor_fit='VERTICAL'; c.angle_y=math.radians(55)
sc.camera=o; r=sc.render; r.engine='CYCLES'; sc.cycles.samples=sp; sc.cycles.use_denoising=True; r.threads_mode='FIXED'; r.threads=3; r.resolution_x,r.resolution_y=w,h; r.film_transparent=True; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=1.75 if view!='cmp' else .9
r.image_settings.color_mode='RGBA'; r.filepath='/tmp/claude-0/s/616169558719/scratchpad/m4/'+out; bpy.ops.render.render(write_still=True)
from PIL import Image,ImageDraw,ImageFilter
im=Image.open('/tmp/claude-0/s/616169558719/scratchpad/m4/'+out).convert('RGBA'); yy,xx=np.mgrid[0:h,0:w]; d=np.hypot((xx-w*.5)/w,(yy-h*.45)/h*.8); g=np.clip(1-d*1.35,0,1)[...,None]; B=(np.array([24,26,30])+np.array([62,66,74])*g).astype(np.uint8)
bgim=Image.fromarray(B,'RGB').convert('RGBA'); bgim.alpha_composite(im); bgim.convert('RGB').save('/tmp/claude-0/s/616169558719/scratchpad/m4/'+out.replace('.png','.jpg'),quality=93)
