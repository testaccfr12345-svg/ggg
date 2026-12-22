"""measures the surface: position, material, shadow corners, sharp edges -> out/maps.npz"""
from kit import *
import time,sys; T0=time.time(); N=int(sys.argv[1])
bpy.ops.wm.open_mainfile(filepath='out/full.blend'); sc=bpy.context.scene; ob=list(bpy.data.objects); act(ob[0]); [o.select_set(True) for o in ob]; bpy.ops.object.join(); a=bpy.context.object
IDS=['Blade','Edge','GuardK','GripK','Cap','Screw']; sc.render.engine='CYCLES'; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.render.bake.margin=10; sc.world=bpy.data.worlds.new('w'); out={}
def bake(kind,spp):
    img=bpy.data.images.new(kind,N,N,alpha=False,float_buffer=True); img.colorspace_settings.name='Non-Color'
    for m in {s.material for s in a.material_slots if s.material}:
        t=m.node_tree; nd,lk=t.nodes,t.links; nd.clear(); im=nd.new('ShaderNodeTexImage'); im.image=img; nd.active=im; o=nd.new('ShaderNodeOutputMaterial'); e=nd.new('ShaderNodeEmission'); lk.new(e.outputs[0],o.inputs[0]); g=nd.new('ShaderNodeNewGeometry')
        if kind=='POS': lk.new(g.outputs['Position'],e.inputs[0])
        elif kind=='ID': i=IDS.index(m.name.split('.')[0])+1; e.inputs[0].default_value=(i,i,i,1)
        elif kind=='AO': n=nd.new('ShaderNodeAmbientOcclusion'); n.samples=8; n.inputs['Distance'].default_value=7; lk.new(n.outputs['AO'],e.inputs[0])
        else:
            b=nd.new('ShaderNodeBevel'); b.samples=8; b.inputs['Radius'].default_value={'C1':.35,'C2':1.1}[kind]; d=nd.new('ShaderNodeVectorMath'); d.operation='DOT_PRODUCT'; lk.new(b.outputs[0],d.inputs[0]); lk.new(g.outputs['Normal'],d.inputs[1]); lk.new(d.outputs['Value'],e.inputs[0])
    sc.cycles.samples=spp; sc.cycles.use_denoising=False; act(a); bpy.ops.object.bake(type='EMIT',use_clear=True); q=np.empty(N*N*4,np.float32); img.pixels.foreach_get(q); out[kind]=q.reshape(N,N,4)[...,:3] if kind=='POS' else q.reshape(N,N,4)[...,0]; print(kind,round(time.time()-T0,1),flush=True)
for k in sys.argv[2].split(','): bake(k,1 if k in('POS','ID') else 5); np.save('out/map_%s.npy'%k,out[k])
