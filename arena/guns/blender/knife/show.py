"""show.py OUT VIEW w h samples: nice light"""
from kit import *
import sys
out,view=sys.argv[1:3]; w,h,sp=map(int,sys.argv[3:6])
bpy.ops.wm.open_mainfile(filepath='out/%s.blend'%(sys.argv[6] if len(sys.argv)>6 else 'game')); sc=bpy.context.scene; W=bpy.data.worlds.new('w'); sc.world=W; W.use_nodes=True; nt=W.node_tree; bg=nt.nodes['Background']
# soft room: bright above, dark below, so that metal has something to mirror
tc=nt.nodes.new('ShaderNodeTexCoord'); sx=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'],sx.inputs[0]); rp=nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(sx.outputs[2],rp.inputs[0])
e=rp.color_ramp.elements; e[0].position=0; e[0].color=(.012,.013,.016,1); e[1].position=1; e[1].color=(.20,.22,.26,1); nt.links.new(rp.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=.9
def strip(loc,tgt,e,sx_,sy_,c):
    l=bpy.data.lights.new('a','AREA'); l.shape='RECTANGLE'; l.size=sx_; l.size_y=sy_; l.energy=e; l.color=c; o=link(bpy.data.objects.new('a',l)); o.location=loc; o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Z' if abs(loc[2])<900 else 'Y').to_euler()
T=(0,-100,0)
strip((90,-120,520),T,9.0e5,260,800,(1,.97,.93)); strip((560,-260,130),T,5.5e5,120,520,(1,.93,.84)); strip((330,-190,-260),T,2.4e5,60,520,(.85,.92,1)); strip((420,330,220),T,3.6e5,160,260,(.80,.89,1)); strip((-560,0,220),T,5e5,140,620,(.86,.92,1)); strip((260,-700,60),T,2.2e5,200,200,(.9,.95,1))
V=dict(cmp=((900,-104,0),(0,-104,0),0,360),hero=((430,-300,190),(0,-104,-2),39,0),blade=((330,-250,110),(0,-165,0),30,0),ser=((210,-60,-60),(0,-96,-4),27,0),grip=((280,150,130),(0,-8,0),30,0),top=((120,-60,420),(0,-100,0),42,0),edge=((190,-330,-190),(0,-150,-4),36,0))[view]
c=bpy.data.cameras.new('c'); o=link(bpy.data.objects.new('c',c)); o.location=V[0]; o.rotation_euler=(Vector(V[1])-Vector(V[0])).to_track_quat('-Z','Y').to_euler(); c.clip_start=1; c.clip_end=20000
if V[3]: c.type='ORTHO'; c.ortho_scale=V[3]
elif V[2]: c.sensor_fit='HORIZONTAL'; c.angle_x=math.radians(V[2])
else: c.sensor_fit='VERTICAL'; c.angle_y=math.radians(55)
sc.camera=o; r=sc.render; r.engine='CYCLES'; sc.cycles.samples=sp; sc.cycles.use_denoising=True; r.threads_mode='FIXED'; r.threads=3; r.resolution_x,r.resolution_y=w,h; r.film_transparent=True; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=1.5
r.image_settings.color_mode='RGBA'; r.filepath='/tmp/claude-0/s/616169558719/scratchpad/knife/'+out; bpy.ops.render.render(write_still=True)
from PIL import Image,ImageDraw,ImageFilter
im=Image.open('/tmp/claude-0/s/616169558719/scratchpad/knife/'+out).convert('RGBA'); yy,xx=np.mgrid[0:h,0:w]; d=np.hypot((xx-w*.5)/w,(yy-h*.45)/h*.8); g=np.clip(1-d*1.35,0,1)[...,None]; B=(np.array([24,26,30])+np.array([62,66,74])*g).astype(np.uint8)
bgim=Image.fromarray(B,'RGB').convert('RGBA'); bgim.alpha_composite(im); bgim.convert('RGB').save('/tmp/claude-0/s/616169558719/scratchpad/knife/'+out.replace('.png','.jpg'),quality=93)
