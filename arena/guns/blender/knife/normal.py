"""turns the painted height into the normal picture"""
from kit import *
N=2048; bpy.ops.wm.open_mainfile(filepath='out/full.blend'); sc=bpy.context.scene; ob=list(bpy.data.objects); act(ob[0]); [o.select_set(True) for o in ob]; bpy.ops.object.join(); a=bpy.context.object
h=np.load('out/height.npy').astype(np.float32); H=bpy.data.images.new('H',N,N,alpha=False,float_buffer=True); H.colorspace_settings.name='Non-Color'; q=np.ones((N,N,4),np.float32); q[...,:3]=(h[...,None]+1)*.5; H.pixels.foreach_set(q.ravel()); H.update()
img=bpy.data.images.new('T_N',1024,1024,alpha=False); img.colorspace_settings.name='Non-Color'
for m in {s.material for s in a.material_slots if s.material}:
    t=m.node_tree; nd,lk=t.nodes,t.links; nd.clear(); im=nd.new('ShaderNodeTexImage'); im.image=img; ti=nd.new('ShaderNodeTexImage'); ti.image=H; ti.interpolation='Cubic'; nd.active=im
    b=nd.new('ShaderNodeBump'); b.inputs['Strength'].default_value=1; b.inputs['Distance'].default_value=2.0; lk.new(ti.outputs[0],b.inputs['Height']); d=nd.new('ShaderNodeBsdfDiffuse'); o=nd.new('ShaderNodeOutputMaterial'); lk.new(d.outputs[0],o.inputs[0]); lk.new(b.outputs[0],d.inputs['Normal'])
    if m.name.split('.')[0] not in('Blade','Edge'): v=nd.new('ShaderNodeBevel'); v.samples=6; v.inputs['Radius'].default_value=.45; lk.new(v.outputs[0],b.inputs['Normal'])
sc.render.engine='CYCLES'; sc.cycles.samples=10; sc.cycles.use_denoising=False; sc.render.threads_mode='FIXED'; sc.render.threads=3; sc.render.bake.margin=10; act(a); bpy.ops.object.bake(type='NORMAL',use_clear=True)
img.filepath_raw='/tmp/claude-0/s/616169558719/scratchpad/knife/out/Knife_N.png'; img.file_format='PNG'; img.save(); print('normal ok')
