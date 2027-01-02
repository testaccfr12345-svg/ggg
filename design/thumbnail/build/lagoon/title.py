exec(open('/tmp/claude-0/s/349205597810/scratchpad/tn/base.py').read())
import json
T='/tmp/claude-0/s/349205597810/scratchpad/ttl/';v=json.loads(sys.argv[1]);RZ=lambda a:MX.Rotation(math.radians(a),4,'Z');TR=MX.Translation
def stone(c1,c2,seed):
    m,t,b=nmat('stone');L=t.links.new;g=nd(t,'TexCoord');mp=nd(t,'Mapping');mp.inputs['Location'].default_value=(seed*3.1,seed*1.7,0);L(g.outputs['Object'],mp.inputs[0]);n=nd(t,'TexNoise',i2=1.6,i3=9.,i4=.62);L(mp.outputs[0],n.inputs[0]);r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=.34;e[0].color=(*c2,1);e[1].position=.62;e[1].color=(*c1,1);L(n.outputs[0],r.inputs[0]);b.inputs['Roughness'].default_value=.72
    vo=nd(t,'TexVoronoi',i2=2.3);vo.feature='DISTANCE_TO_EDGE';L(mp.outputs[0],vo.inputs[0]);cr=nd(t,'MapRange',i1=0.,i2=.035,i3=v.get('crack',.0),i4=1.);L(vo.outputs[0],cr.inputs[0]);ck=nd(t,'MapRange',i1=.0,i2=.045,i3=1.,i4=0.);L(vo.outputs[0],ck.inputs[0]);mk=nd(t,'MixRGB',blend_type='MULTIPLY');kk=nd(t,'Math',operation='MULTIPLY',i1=.80);L(ck.outputs[0],kk.inputs[0]);L(kk.outputs[0],mk.inputs[0]);L(r.outputs[0],mk.inputs[1]);mk.inputs[2].default_value=(.34,.20,.10,1)
    # MOSS
    sy=nd(t,'SeparateXYZ');L(g.outputs['Generated'],sy.inputs[0]);nm_=nd(t,'TexNoise',i2=3.1,i3=8.,i4=.7);L(mp.outputs[0],nm_.inputs[0]);a_=nd(t,'Math',operation='MULTIPLY_ADD',i1=1.1,i2=-.55);L(nm_.outputs[0],a_.inputs[0]);a2_=nd(t,'Math',operation='ADD');L(sy.outputs[1],a2_.inputs[0]);L(a_.outputs[0],a2_.inputs[1]);ms=nd(t,'MapRange',i1=v.get('moss',.16),i2=v.get('moss',.16)-.14,i3=0.,i4=.9);L(a2_.outputs[0],ms.inputs[0]);mg=nd(t,'MixRGB');L(ms.outputs[0],mg.inputs[0]);L(mk.outputs[0],mg.inputs[1]);mg.inputs[2].default_value=(.16,.30,.045,1);L(mg.outputs[0],b.inputs['Base Color'])
    n2=nd(t,'TexNoise',i2=9.,i3=7.,i4=.6);L(mp.outputs[0],n2.inputs[0]);ml=nd(t,'Math',operation='MULTIPLY_ADD',i1=.5);L(n2.outputs[0],ml.inputs[0]);L(cr.outputs[0],ml.inputs[2]);u=nd(t,'Bump',i0=v.get('bump',.5));u.inputs['Distance'].default_value=.06;L(ml.outputs[0],u.inputs['Height']);L(u.outputs[0],b.inputs['Normal']);return m
dk,t,b=nmat('dark');b.inputs['Base Color'].default_value=(*v.get('edge',(.030,.014,.006)),1);b.inputs['Roughness'].default_value=.8
def word(txt,font,y,size,jit,seed,arc=0,track=.0):
    F=bpy.data.fonts.load(T+font+'.ttf');rr=random.Random(seed);x=0;obs=[]
    for k,ch in enumerate(txt):
        W=0
        for lay in(0,1):
            c=bpy.data.curves.new('c','FONT');c.body=ch;c.font=F;c.size=size;c.extrude=size*(.13 if lay==0 else .10);c.bevel_depth=size*(.030 if lay==0 else .01);c.bevel_resolution=3;c.offset=0 if lay==0 else size*v.get('ol',.055);c.resolution_u=10;o=link(bpy.data.objects.new('t',c));c.materials.append(stone(v['c1'],v['c2'],k+seed) if lay==0 else dk);bpy.context.view_layer.update()
            if lay==0:W=o.dimensions.x;mn=min(q[0] for q in o.bound_box)
            obs.append((o,x-mn,lay,k))
        x+=W+size*(.075+track)
    w_=x;rs=[(rr.uniform(-jit,jit),rr.uniform(-.02,.02)*size) for _ in txt]
    for o,ox,lay,k in obs:
        r_,dy=rs[k];bx=[q[0] for q in obs[[i for i,z in enumerate(obs) if z[3]==k][0]][0].bound_box];cx=ox+(min(bx)+max(bx))/2-w_/2;u=cx/(w_/2);yy=y+dy-arc*u*u*size;piv=V(((min(bx)+max(bx))/2,size*.36,0));o.matrix_world=MX.Rotation(math.radians(90),4,'X')@TR((cx,yy+piv.y,(-.10 if lay else 0)*size))@RZ(r_-arc*u*26)@TR(-piv)
    return w_
for q in v['words']:word(*q)
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.42,.60,.85,1);w.node_tree.nodes['Background'].inputs[1].default_value=.75
light('SUN',(-.55*9,-.75*9,.72*9),(0,0,0),3.9,(1,.93,.80),.02)
cd=bpy.data.cameras.new('c');cd.type='PERSP';cd.lens=70;co_=link(bpy.data.objects.new('c',cd));co_.location=(0,-v.get('d',20),v.get('cz',0));co_.rotation_euler=(math.radians(90),0,0);S.camera=co_;S.render.film_transparent=True;S.render.image_settings.color_mode='RGBA'
render(T+v['out'],v['w'],v['h'],v['spp'],v.get('exp',.1))
