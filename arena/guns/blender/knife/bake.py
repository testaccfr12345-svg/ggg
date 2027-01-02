"""bake.py SIZE SAMPLES: colour, roughness, metalness, normal for the whole gun"""
from kit import *
import sys,time; T0=time.time(); N,SP=int(sys.argv[1]),int(sys.argv[2]); which=sys.argv[3].split(',')
bpy.ops.wm.open_mainfile(filepath='out/full.blend'); sc=bpy.context.scene; ob=list(bpy.data.objects)
act(ob[0]); [o.select_set(True) for o in ob]; bpy.ops.object.join(); a=bpy.context.object
# name: grain size (1/mm), grain height, colour change, edge light, edge width, rough change
PR=dict(Blade=(1.6,.035,.16,.9,.35,.09),Edge=(1,.01,.1,.1,.3,.05),GuardK=(1.4,.03,.12,1.0,.45,.07),GripK=(1.7,.12,.08,.5,.7,.05),Cap=(1.4,.05,.08,.7,.5,.05),Screw=(1,.02,.1,.5,.4,.05))
if len(sys.argv)>4 and sys.argv[4]=='_brown': bpy.data.materials['GripK'].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.155,.078,.056,1)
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
    def ovalN():
        a=ma('DIVIDE',ma('SUBTRACT',sep.outputs[1],32.8),8.9); c_=ma('DIVIDE',ma('ADD',sep.outputs[2],2.2),6.1); return ma('MULTIPLY',ma('LESS_THAN',ma('ADD',ma('MULTIPLY',a,a),ma('MULTIPLY',c_,c_)),1),ma('GREATER_THAN',ab.outputs[0],5))
    bv=new('ShaderNodeBevel',samples=6); bv.inputs['Radius'].default_value=ew
    if kind=='N':
        b=new('ShaderNodeBsdfDiffuse'); nrm=bv.outputs[0] if base!='Blade' else co.outputs['Normal']
        if gh>0:
            bp=new('ShaderNodeBump'); bp.inputs['Strength'].default_value=1; bp.inputs['Distance'].default_value=gh; lk.new(noise(gs,1.5) if base!='GripK' else noise(gs,1.5),bp.inputs['Height']); lk.new(nrm,bp.inputs['Normal']); nrm=bp.outputs[0]
        lk.new(nrm,b.inputs['Normal']); lk.new(b.outputs[0],out.inputs[0]); return
    def steel(): # the ground edge: where the blade is thinner than 1.4 mm, below the middle, in front of the notch
        t=ma('MINIMUM',ma('MAXIMUM',ma('DIVIDE',ma('SUBTRACT',.86,ab.outputs[0]),.22),0),1); return ma('MULTIPLY',t,ma('MULTIPLY',ma('LESS_THAN',sep.outputs[2],1.2),ma('LESS_THAN',sep.outputs[1],-87.2)))
    def oval(): # the oval field on the grip
        a=ma('DIVIDE',ma('SUBTRACT',sep.outputs[1],32.8),8.9); c_=ma('DIVIDE',ma('ADD',sep.outputs[2],2.2),6.1); return ma('MULTIPLY',ma('LESS_THAN',ma('ADD',ma('MULTIPLY',a,a),ma('MULTIPLY',c_,c_)),1),ma('GREATER_THAN',ab.outputs[0],5))
    em=new('ShaderNodeEmission'); lk.new(em.outputs[0],out.inputs[0])
    if kind=='M':
        em.inputs[0].default_value=(me,me,me,1)
        if base=='Blade': lk.new(ma('ADD',me,ma('MULTIPLY',steel(),1-me)),em.inputs[0])
        return
    wide=noise(.035,3); fine=noise(gs*.7,2); streak=noise(.5,2,(1,.05,1)) if base in('Blade','GuardK') else fine
    vd=new('ShaderNodeVectorMath',operation='DOT_PRODUCT'); lk.new(bv.outputs[0],vd.inputs[0]); lk.new(co.outputs['Normal'],vd.inputs[1]); edge=ma('MINIMUM',ma('MULTIPLY',ma('MAXIMUM',ma('SUBTRACT',.995,vd.outputs['Value']),0),7),1)
    if kind=='R':
        v=ma('ADD',ro,ma('MULTIPLY',ma('SUBTRACT',wide,.5),rv*2.2)); v=ma('ADD',v,ma('MULTIPLY',ma('SUBTRACT',streak,.5),rv*2)); v=ma('SUBTRACT',v,ma('MULTIPLY',edge,.08 if el else 0)); 
        if base=='Blade': v=ma('SUBTRACT',v,ma('MULTIPLY',steel(),.17))
        lk.new(v,em.inputs[0]); return
    ao=new('ShaderNodeAmbientOcclusion',samples=12); ao.inputs['Distance'].default_value=9; occ=ma('ADD',.42,ma('MULTIPLY',ao.outputs['AO'],.58))
    k=ma('ADD',1,ma('ADD',ma('MULTIPLY',ma('SUBTRACT',wide,.5),cv*2.4),ma('MULTIPLY',ma('SUBTRACT',streak,.5),cv*1.6))); k=ma('MULTIPLY',k,occ); k=ma('MULTIPLY',k,ma('ADD',1,ma('MULTIPLY',edge,el)))
    mx=new('ShaderNodeVectorMath',operation='SCALE'); mx.inputs[0].default_value=c; lk.new(k,mx.inputs['Scale']); 
    if base=='Blade':
        q=new('ShaderNodeMix',data_type='RGBA'); lk.new(steel(),q.inputs[0]); lk.new(mx.outputs[0],q.inputs[6]); sb=new('ShaderNodeVectorMath',operation='SCALE'); sb.inputs[0].default_value=(.66,.66,.68); lk.new(ma('ADD',.80,ma('MULTIPLY',streak,.35)),sb.inputs['Scale']); lk.new(sb.outputs[0],q.inputs[7]); lk.new(q.outputs[2],em.inputs[0])
    elif base=='GripK':
        o2=new('ShaderNodeVectorMath',operation='SCALE'); lk.new(mx.outputs[0],o2.inputs[0]); lk.new(ma('SUBTRACT',1,ma('MULTIPLY',oval(),0)),o2.inputs['Scale']); lk.new(o2.outputs[0],em.inputs[0])
    else: lk.new(mx.outputs[0],em.inputs[0])
sc.render.engine='CYCLES'; sc.cycles.use_denoising=False; sc.render.threads_mode='FIXED'; sc.render.threads=3; sc.render.bake.margin=8; sc.render.bake.margin_type='EXTEND'
W=bpy.data.worlds.new('w'); sc.world=W
fb=[s.material for s in a.material_slots if s.material][0]
for s in a.material_slots:
    if not s.material: s.material=bpy.data.materials["GuardK"]
for kind in which:
    img=bpy.data.images.new('T_'+kind,N,N,alpha=False,float_buffer=False); img.colorspace_settings.name='sRGB' if kind=='C' else 'Non-Color'
    for m in {s.material for s in a.material_slots}: build(m,kind,img)
    sc.cycles.samples=SP if kind=='C' else max(6,SP//3); act(a)
    bpy.ops.object.bake(type='NORMAL' if kind=='N' else 'EMIT',use_clear=True)
    img.filepath_raw='/tmp/claude-0/s/616169558719/scratchpad/knife/out/Knife_%s%s.png'%(kind,sys.argv[4] if len(sys.argv)>4 else ''); img.file_format='PNG'; img.save(); print(kind,round(time.time()-T0,1),flush=True)
