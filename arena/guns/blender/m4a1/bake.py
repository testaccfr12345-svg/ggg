"""bake.py SIZE SAMPLES: colour, roughness, metalness, normal for the whole gun"""
from kit import *
import sys,time; T0=time.time(); N,SP=int(sys.argv[1]),int(sys.argv[2]); which=sys.argv[3].split(',')
bpy.ops.wm.open_mainfile(filepath='out/full.blend'); sc=bpy.context.scene; ob=list(bpy.data.objects)
BK=[o for o in ob if (o.name in {'Handguard','Barrel','Muzzle','Foregrip','RedDot','Glass','Dot'})==(sys.argv[4]=='B')]
act(BK[0]); [o.select_set(True) for o in BK]; bpy.ops.object.join(); a=bpy.context.object
# name: grain size (1/mm), grain height, colour change, edge light, edge width, rough change
PR=dict(Alu=(2.4,.05,.10,.9,.5,.05),Guard=(2.4,.05,.10,.9,.5,.05),Steel=(2.0,.03,.10,.8,.5,.06),Carrier=(1.2,.02,.12,.3,.5,.08),Poly=(1.6,.10,.09,.6,.6,.05),Rubber=(1.2,.14,.10,.4,.8,.05),Brass=(1,.01,.06,.1,.4,.05),Copper=(1,.01,.06,.1,.4,.05),Glass=(1,0,0,0,.4,0),Red=(1,0,0,0,.4,0),Hole=(1,0,0,0,.4,0),Screw=(2,.02,.1,.8,.4,.06),Grip=(1.4,.10,.08,.6,.6,.05),MagAlu=(2,.03,.12,.7,.6,.06),Sight=(2.4,.05,.08,.8,.5,.05))
FRONT={'Handguard','Barrel','Muzzle','Foregrip','RedDot','Glass','Dot'}; SET=sys.argv[4]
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
    def checker(): # the checkered field on both sides of the pistol grip
        y,z=sep.outputs[1],sep.outputs[2]; a=ma('SUBTRACT',ma('MULTIPLY',ma('SUBTRACT',y,158),.474),ma('MULTIPLY',ma('ADD',z,76),.88)); w=ma('ADD',ma('MULTIPLY',ma('SUBTRACT',y,158),.88),ma('MULTIPLY',ma('ADD',z,76),.474))
        inside=ma('MULTIPLY',ma('MULTIPLY',ma('GREATER_THAN',a,5),ma('LESS_THAN',a,56)),ma('MULTIPLY',ma('LESS_THAN',ma('ABSOLUTE',ma('ADD',w,1),0),10.8),ma('GREATER_THAN',ab.outputs[0],7.5)))
        return ma('MULTIPLY',inside,ma('MULTIPLY',ma('SINE',ma('MULTIPLY',a,2.3),0),ma('SINE',ma('MULTIPLY',w,2.3),0)))
    bv=new('ShaderNodeBevel',samples=6); bv.inputs['Radius'].default_value=ew
    if kind=='N':
        b=new('ShaderNodeBsdfDiffuse'); nrm=bv.outputs[0]
        if gh>0:
            bp=new('ShaderNodeBump'); bp.inputs['Strength'].default_value=1; bp.inputs['Distance'].default_value=gh; lk.new(noise(gs,1.5) if base!='Grip' else ma('ADD',noise(gs,1.5),ma('MULTIPLY',checker(),5.0)),bp.inputs['Height']); lk.new(nrm,bp.inputs['Normal']); nrm=bp.outputs[0]
        lk.new(nrm,b.inputs['Normal']); lk.new(b.outputs[0],out.inputs[0]); return
    em=new('ShaderNodeEmission'); lk.new(em.outputs[0],out.inputs[0])
    if kind=='M': em.inputs[0].default_value=(me,me,me,1); return
    wide=noise(.035,3); fine=noise(gs*.7,2); streak=noise(.5,2,(1,.05,1)) if base in('Steel','Metal','Mag') else fine
    vd=new('ShaderNodeVectorMath',operation='DOT_PRODUCT'); lk.new(bv.outputs[0],vd.inputs[0]); lk.new(co.outputs['Normal'],vd.inputs[1]); edge=ma('MINIMUM',ma('MULTIPLY',ma('MAXIMUM',ma('SUBTRACT',.995,vd.outputs['Value']),0),7),1)
    if kind=='R':
        v=ma('ADD',ro,ma('MULTIPLY',ma('SUBTRACT',wide,.5),rv*2.2)); v=ma('ADD',v,ma('MULTIPLY',ma('SUBTRACT',streak,.5),rv*2)); v=ma('SUBTRACT',v,ma('MULTIPLY',edge,.08 if el else 0)); lk.new(v,em.inputs[0]); return
    ao=new('ShaderNodeAmbientOcclusion',samples=12); ao.inputs['Distance'].default_value=14; occ=ma('ADD',.42,ma('MULTIPLY',ao.outputs['AO'],.58))
    k=ma('ADD',1,ma('ADD',ma('MULTIPLY',ma('SUBTRACT',wide,.5),cv*2.4),ma('MULTIPLY',ma('SUBTRACT',streak,.5),cv*1.6))); k=ma('MULTIPLY',k,occ); k=ma('MULTIPLY',k,ma('ADD',1,ma('MULTIPLY',edge,el)))
    mx=new('ShaderNodeVectorMath',operation='SCALE'); mx.inputs[0].default_value=c; lk.new(k if base!='Grip' else ma('MULTIPLY',k,ma('ADD',1,ma('MULTIPLY',checker(),.45))),mx.inputs['Scale']); lk.new(mx.outputs[0],em.inputs[0])
sc.render.engine='CYCLES'; sc.cycles.use_denoising=False; sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.render.bake.margin=8; sc.render.bake.margin_type='EXTEND'
W=bpy.data.worlds.new('w'); sc.world=W
fb=[s.material for s in a.material_slots if s.material][0]
for s in a.material_slots:
    if not s.material: s.material=bpy.data.materials["Alu"]
for kind in which:
    img=bpy.data.images.new('T_'+kind,N,N,alpha=False,float_buffer=False); img.colorspace_settings.name='sRGB' if kind=='C' else 'Non-Color'
    for m in {s.material for s in a.material_slots}: build(m,kind,img)
    sc.cycles.samples=SP if kind=='C' else max(6,SP//3); act(a)
    bpy.ops.object.bake(type='NORMAL' if kind=='N' else 'EMIT',use_clear=True)
    img.filepath_raw='/tmp/claude-0/s/616169558719/scratchpad/m4/out/M4%s_%s.png'%(SET,kind); img.file_format='PNG'; img.save(); print(kind,round(time.time()-T0,1),flush=True)
