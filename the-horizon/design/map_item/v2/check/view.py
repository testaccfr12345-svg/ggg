# close pictures of the model
import sys,os;sys.path.insert(0,os.environ.get('SRC','/home/user/ggg/the-horizon/design/map_item/v2'));sys.dont_write_bytecode=True
from rig import *
sc=start();M,SP,T0=build_mesh();o=M.build('Open','Open');cam,cd=camera(sc);RW=int(os.environ.get('RW','700'));sc.render.resolution_x=RW;sc.render.resolution_y=int(RW*float(os.environ.get('ASP','1')))
bg=sc.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.05,.056,.06,1);light((-2.6,-4,3.6),300,1.2,(1,.92,.8));light((3.6,-2.5,.4),70,2,(.75,.85,1));light((1.2,3.2,3),190,1.6,(1,.86,.68));light((-2.5,3.6,1),120,1.6,(1,.92,.8))
VIEWS={'front':((-1.6,-6.2,.6),(0,0,-.18),66),'back':((2.4,6.0,.8),(0,0,-.18),66),'laceL':((-2.6,-1.9,1.0),(-1.05,0,.62),70),'laceLf':((-.95,-2.4,.55),(-1.0,0,.55),80),'laceB':((-2.3,2.0,.9),(-1.05,0,.60),70),'top':((-2.2,-1.7,1.9),(-1.1,0,1.02),80),'tie':((-2.0,-2.2,.9),(-1.15,0,.85),62),'corner':((.3,-2.2,1.9),(.72,0,.82),70),'low':((1.9,-2.2,-1.0),(1.1,0,-1.25),70),'laceRf':((1.9,-1.8,.2),(1.02,0,0),75)}
for v in mode.split(','):
    p,t,l=VIEWS[v];cam.location=p;cam.rotation_euler=(Vector(t)-Vector(p)).to_track_quat('-Z','Y').to_euler();cd.lens=l;sc.render.filepath=W+'v_'+v+'.png';bpy.ops.render.render(write_still=True)
