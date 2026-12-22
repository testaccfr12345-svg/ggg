"""bake.py SIZE SAMPLES: colour, roughness, metalness, normal for the whole gun"""
from kit import *
import sys,time; T0=time.time(); N,SP=int(sys.argv[1]),int(sys.argv[2]); which=sys.argv[3].split(',')
bpy.ops.wm.open_mainfile(filepath='out/full.blend'); sc=bpy.context.scene; ob=list(bpy.data.objects)
act(ob[0]); [o.select_set(True) for o in ob]; bpy.ops.object.join(); a=bpy.context.object
# name: grain size (1/mm), grain height, colour change, edge light, edge width, rough change
PR=dict(Stock=(1.5,.16,.10,.55,.9,.05),Metal=(2.2,.02,.10,1.5,.5,.06),ScopeBlack=(3.0,.05,.07,1.0,.5,.05),Steel=(1.0,.02,.10,.25,.5,.07),Rubber=(1.2,.16,.12,.5,1.0,.05),Glass=(1,.0,.0,0,.4,0),Screw=(2,.02,.1,1.2,.4,.06),Mag=(1.8,.03,.14,1.1,.6,.07),Hole=(1,0,0,0,.4,0),Plastic=(1.6,.08,.08,.9,.6,.05))
import re
def build(m,kind,img):
    base=re.sub(r'\.\d+$','',m.name); gs,gh,cv,el,ew,rv=PR[base]; t=m.node_tree; nd,lk=t.nodes,t.links
    if not m.get('b'): b=nd['Principled BSDF']; m['b']=[*b.inputs['Base Color'].default_value][:3]+[b.inputs['Roughness'].default_value,b.inputs['Metallic'].default_value]
    *c,ro,me=m['b']; nd.clear(); new=lambda t,**k:(lambda n:[setattr(n,x,y) for x,y in k.items()] and n or n)(nd.new(t))
    im=new('ShaderNodeTexImage'); im.image=img; nd.active=im; out=new('ShaderNodeOutputMaterial')
    co=new('ShaderNodeNewGeometry'); sep=new('ShaderNodeSeparateXYZ'); lk.new(co.outputs['Position'],sep.inputs[0]); ab=new('ShaderNodeMath',operation='ABSOLUTE'); lk.new(sep.outputs[0],ab.inputs[0]); cb=new('ShaderNodeCombineXYZ'); lk.new(ab.outputs[0],cb.inputs[0]); lk.new(sep.outputs[1],cb.inputs[1]); lk.new(sep.outputs[2],cb.inputs[2])
    def noise(s,d=2,stretch=None):
        n=new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=s; n.inputs['Detail'].default_value=d; v=cb
        if stretch: mp=new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=stretch; lk.new(cb.outputs[0],mp.inputs[0]); v=mp
        lk.new(v.outputs[0],n.inputs['Vector']); return n.outputs[0]
    def ma(op,x,y): 
        n=new('ShaderNodeMath',operation=op)
        for i,q in enumerate((x,y)):
            if isinstance(q,(int,float)): n.inputs[i].default_value=q
            else: lk.new(q,n.inputs[i])
        return n.outputs[0]
    bv=new('ShaderNodeBevel',samples=6); bv.inputs['Radius'].default_value=ew
    if kind=='N':
        b=new('ShaderNodeBsdfDiffuse'); nrm=bv.outputs[0]
        if gh>0:
            bp=new('ShaderNodeBump'); bp.inputs['Strength'].default_value=1; bp.inputs['Distance'].default_value=gh; lk.new(noise(gs,1.5),bp.inputs['Height']); lk.new(nrm,bp.inputs['Normal']); nrm=bp.outputs[0]
        lk.new(nrm,b.inputs['Normal']); lk.new(b.outputs[0],out.inputs[0]); return
    em=new('ShaderNodeEmission'); lk.new(em.outputs[0],out.inputs[0])
    if kind=='M': em.inputs[0].default_value=(me,me,me,1); return
    wide=noise(.035,3); fine=noise(gs*.7,2); streak=noise(.5,2,(1,.05,1)) if base in('Steel','Metal','Mag') else fine
    vd=new('ShaderNodeVectorMath',operation='DOT_PRODUCT'); lk.new(bv.outputs[0],vd.inputs[0]); lk.new(co.outputs['Normal'],vd.inputs[1]); edge=ma('MINIMUM',ma('MULTIPLY',ma('MAXIMUM',ma('SUBTRACT',.995,vd.outputs['Value']),0),7),1)
    if kind=='R':
        v=ma('ADD',ro,ma('MULTIPLY',ma('SUBTRACT',wide,.5),rv*2.2)); v=ma('ADD',v,ma('MULTIPLY',ma('SUBTRACT',streak,.5),rv*2)); v=ma('SUBTRACT',v,ma('MULTIPLY',edge,.08 if el else 0)); lk.new(v,em.inputs[0]); return
    ao=new('ShaderNodeAmbientOcclusion',samples=12); ao.inputs['Distance'].default_value=14; occ=ma('ADD',.42,ma('MULTIPLY',ao.outputs['AO'],.58))
    k=ma('ADD',1,ma('ADD',ma('MULTIPLY',ma('SUBTRACT',wide,.5),cv*2.4),ma('MULTIPLY',ma('SUBTRACT',streak,.5),cv*1.6))); k=ma('MULTIPLY',k,occ); k=ma('MULTIPLY',k,ma('ADD',1,ma('MULTIPLY',edge,el)))
    mx=new('ShaderNodeVectorMath',operation='SCALE'); mx.inputs[0].default_value=c; lk.new(k,mx.inputs['Scale']); lk.new(mx.outputs[0],em.inputs[0])
sc.render.engine='CYCLES'; sc.cycles.use_denoising=False; sc.render.threads_mode='FIXED'; sc.render.threads=3; sc.render.bake.margin=8; sc.render.bake.margin_type='EXTEND'
W=bpy.data.worlds.new('w'); sc.world=W
fb=[s.material for s in a.material_slots if s.material][0]
for s in a.material_slots:
    if not s.material: s.material=bpy.data.materials["Metal"]
for kind in which:
    img=bpy.data.images.new('T_'+kind,N,N,alpha=False,float_buffer=False); img.colorspace_settings.name='sRGB' if kind=='C' else 'Non-Color'
    for m in {s.material for s in a.material_slots}: build(m,kind,img)
    sc.cycles.samples=SP if kind=='C' else max(6,SP//3); act(a)
    bpy.ops.object.bake(type='NORMAL' if kind=='N' else 'EMIT',use_clear=True)
    img.filepath_raw='/tmp/claude-0/s/616169558719/scratchpad/awm/out/AWM_%s.png'%kind; img.file_format='PNG'; img.save(); print(kind,round(time.time()-T0,1),flush=True)
