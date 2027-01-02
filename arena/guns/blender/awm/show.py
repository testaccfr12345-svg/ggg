"""show.py OUT VIEW w h samples: nice light"""
from kit import *
import sys
out,view=sys.argv[1:3]; w,h,sp=map(int,sys.argv[3:6])
bpy.ops.wm.open_mainfile(filepath='out/game.blend'); sc=bpy.context.scene; W=bpy.data.worlds.new('w'); sc.world=W; W.use_nodes=True; nt=W.node_tree; bg=nt.nodes['Background']
# soft room: bright above, dark below, so that metal has something to mirror
tc=nt.nodes.new('ShaderNodeTexCoord'); sx=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'],sx.inputs[0]); rp=nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(sx.outputs[2],rp.inputs[0])
e=rp.color_ramp.elements; e[0].position=0; e[0].color=(.012,.013,.016,1); e[1].position=1; e[1].color=(.20,.22,.26,1); nt.links.new(rp.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=.9
def strip(loc,tgt,e,sx_,sy_,c):
    l=bpy.data.lights.new('a','AREA'); l.shape='RECTANGLE'; l.size=sx_; l.size_y=sy_; l.energy=e; l.color=c; o=link(bpy.data.objects.new('a',l)); o.location=loc; o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Z' if abs(loc[2])<900 else 'Y').to_euler()
T=(0,-150,0)
strip((250,-150,1300),T,1.0e7,900,2200,(1,.97,.93)); strip((1500,-500,350),T,5.5e6,300,1500,(1,.93,.84)); strip((1200,1100,500),T,4e6,400,700,(.80,.89,1)); strip((-1500,200,500),T,6e6,350,1800,(.86,.92,1)); strip((300,-2300,300),(0,-700,0),2e6,500,500,(.9,.95,1))
V=dict(hero=((1900,1050,560),(0,-235,-2),31,0),L=((2600,-260,30),(0,-260,0),0,1400),right=((-1250,820,620),(0,40,-10),34,0),fp=((150,330,150),(70,-900,95),0,0),muzzle=((760,-1750,330),(0,-690,10),25,0),butt=((1100,900,330),(0,150,-40),30,0))[view]
c=bpy.data.cameras.new('c'); o=link(bpy.data.objects.new('c',c)); o.location=V[0]; o.rotation_euler=(Vector(V[1])-Vector(V[0])).to_track_quat('-Z','Y').to_euler(); c.clip_start=1; c.clip_end=20000
if V[3]: c.type='ORTHO'; c.ortho_scale=V[3]
elif V[2]: c.sensor_fit='HORIZONTAL'; c.angle_x=math.radians(V[2])
else: c.sensor_fit='VERTICAL'; c.angle_y=math.radians(55)
sc.camera=o; r=sc.render; r.engine='CYCLES'; sc.cycles.samples=sp; sc.cycles.use_denoising=True; r.threads_mode='FIXED'; r.threads=3; r.resolution_x,r.resolution_y=w,h; r.film_transparent=True; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=.9
r.image_settings.color_mode='RGBA'; r.filepath='/tmp/claude-0/s/616169558719/scratchpad/awm/'+out; bpy.ops.render.render(write_still=True)
from PIL import Image,ImageDraw,ImageFilter
im=Image.open('/tmp/claude-0/s/616169558719/scratchpad/awm/'+out).convert('RGBA'); yy,xx=np.mgrid[0:h,0:w]; d=np.hypot((xx-w*.5)/w,(yy-h*.45)/h*.8); g=np.clip(1-d*1.35,0,1)[...,None]; B=(np.array([24,26,30])+np.array([62,66,74])*g).astype(np.uint8)
bgim=Image.fromarray(B,'RGB').convert('RGBA'); bgim.alpha_composite(im); bgim.convert('RGB').save('/tmp/claude-0/s/616169558719/scratchpad/awm/'+out.replace('.png','.jpg'),quality=93)
