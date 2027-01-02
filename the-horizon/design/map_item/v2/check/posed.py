# the map in any stage of rolling, close pictures; args: list of name:k:view
import sys,os;sys.path.insert(0,'/home/user/ggg/the-horizon/design/map_item/v2');sys.dont_write_bytecode=True
import anim as A
from anim import *
sc=start();M,SP,T0=setup();o=M.build('Open','Open');me=o.data;n=len(me.vertices);V=np.empty(n*3,np.float32);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);pi=np.empty(n,np.int32);me.attributes['part'].data.foreach_get('value',pi);WT=weights(V,[M.names[i] for i in pi],T0)
for r in range(n):WT[r,np.argsort(-WT[r])[4:]]=0
WT/=WT.sum(1,keepdims=True);V1=np.c_[V,np.ones(n)];I=Matrix.Identity(4);RW=int(os.environ.get('RW','620'));cam,cd=camera(sc);sc.render.resolution_x=sc.render.resolution_y=RW
bg=sc.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.05,.056,.06,1);light((-2.6,-4,3.6),300,1.2,(1,.92,.8));light((3.6,-2.5,.4),70,2,(.75,.85,1));light((1.2,3.2,3),190,1.6,(1,.86,.68));light((-2.5,3.6,1),120,1.6,(1,.92,.8))
VW={'full':((-1.4,-6.6,1.0),(0,0,-.18),72),'fullb':((2.6,6.2,1.0),(0,0,-.18),72),'top':((-1.1,-2.3,2.6),(0,0,.85),62),'topb':((1.2,2.3,2.4),(0,0,.85),62),'end':((.5,-1.6,3.0),(0,0,1.0),70)}
for j in mode.split(','):
    nm,k,vw=j.split(':');m,C,B=bones(lp(DC,DO,float(k)),I,I)
    for i in range(NT+1):m['T%d'%i]=m['LS']
    XX=np.array([[list(r) for r in m[q]] for q in BN]);v=np.einsum('vb,bij,vj->vi',WT,XX[:,:3,:],V1,optimize=True);v[:,1]-=C.y;me.vertices.foreach_set('co',v.astype(np.float32).ravel());me.update()
    p,t,l=VW[vw];cam.location=p;cam.rotation_euler=(Vector(t)-Vector(p)).to_track_quat('-Z','Y').to_euler();cd.lens=l;sc.render.filepath=W+'v_'+nm+'.png';bpy.ops.render.render(write_still=True)
