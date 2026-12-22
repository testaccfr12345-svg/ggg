"""puts the baked pictures on the parts (as in the game) -> out/game.blend"""
from kit import *
bpy.ops.wm.open_mainfile(filepath='out/full.blend')
FRONT={'Handguard','Barrel','Muzzle','Foregrip','RedDot','Glass','Dot'}
def mk(S_):
    m=bpy.data.materials.new('M4'+S_); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']
    def im(k,cs): n=t.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load('/tmp/claude-0/s/616169558719/scratchpad/m4/out/M4%s_%s.png'%(S_,k)); n.image.colorspace_settings.name=cs; return n.outputs[0]
    t.links.new(im('C','sRGB'),b.inputs['Base Color']); t.links.new(im('R','Non-Color'),b.inputs['Roughness']); t.links.new(im('M','Non-Color'),b.inputs['Metallic']); nm=t.nodes.new('ShaderNodeNormalMap'); t.links.new(im('N','Non-Color'),nm.inputs['Color']); t.links.new(nm.outputs[0],b.inputs['Normal']); return m
MS={'A':mk('A'),'B':mk('B')}
gm=bpy.data.materials.new('GlassClear'); gm.use_nodes=True; q=gm.node_tree.nodes['Principled BSDF']; q.inputs['Base Color'].default_value=(.35,.22,.12,1); q.inputs['Alpha'].default_value=.22; q.inputs['Roughness'].default_value=.04
rm=bpy.data.materials.new('RedDotGlow'); rm.use_nodes=True; q=rm.node_tree.nodes['Principled BSDF']; q.inputs['Emission Color'].default_value=(1,.03,.02,1); q.inputs['Emission Strength'].default_value=30
for o in bpy.data.objects:
    uv=o.data.uv_layers[0]; a=np.empty(len(uv.data)*2,np.float32); uv.data.foreach_get('uv',a); a=a.reshape(-1,2)
    for p in o.data.polygons:
        l=list(p.loop_indices)
        if a[l,0].mean()>1: a[l,0]-=1
    uv.data.foreach_set('uv',a.ravel()); o.data.materials.clear(); o.data.materials.append(gm if o.name=='Glass' else rm if o.name=='Dot' else MS['B' if o.name in FRONT else 'A'])
bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/616169558719/scratchpad/m4/out/game.blend')
