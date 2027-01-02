"""puts the baked pictures on the parts (as in the game) -> out/game.blend"""
from kit import *
import sys
GR=sys.argv[1] if len(sys.argv)>1 else ''
bpy.ops.wm.open_mainfile(filepath='out/full.blend')
m=bpy.data.materials.new('AWM'); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']
def im(k,cs):
    n=t.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load('/tmp/claude-0/s/616169558719/scratchpad/knife/out/Knife_%s%s.png'%(k,GR if k=='C' else '')); n.image.colorspace_settings.name=cs; return n.outputs[0]
t.links.new(im('C','sRGB'),b.inputs['Base Color']); t.links.new(im('R','Non-Color'),b.inputs['Roughness']); t.links.new(im('M','Non-Color'),b.inputs['Metallic']); nm=t.nodes.new('ShaderNodeNormalMap'); t.links.new(im('N','Non-Color'),nm.inputs['Color']); t.links.new(nm.outputs[0],b.inputs['Normal'])
for o in bpy.data.objects:
    uv=o.data.uv_layers[0]; a=np.empty(len(uv.data)*2,np.float32); uv.data.foreach_get('uv',a); a=a.reshape(-1,2)
    for p in o.data.polygons:
        l=list(p.loop_indices)
        if a[l,0].mean()>1: a[l,0]-=1
    uv.data.foreach_set('uv',a.ravel()); o.data.materials.clear(); o.data.materials.append(m)
bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/616169558719/scratchpad/knife/out/game%s.blend'%GR)
