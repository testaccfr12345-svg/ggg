def bearteeth(o,s,k=1.):
    """ivory teeth set in the gum line of the game's bear: 4 fangs, small front teeth, side teeth"""
    I=json.load(open(T+'bear/lip.json')); V=lambda i:o.matrix_world@o.data.vertices[i].co; U=[V(i) for i in I['U']]; D=[V(i) for i in I['D']]
    m=bpy.data.materials.new('ivory'); m.use_nodes=True; t=m.node_tree; p=t.nodes['Principled BSDF']; p.inputs['Roughness'].default_value=.32; p.inputs['Subsurface Weight'].default_value=.12; p.inputs['Subsurface Radius'].default_value=(.1,.07,.04)
    at=t.nodes.new('ShaderNodeVertexColor'); at.layer_name='c'; t.links.new(at.outputs[0],p.inputs['Base Color'])
    mu,ml=sum(U,Vector())/len(U),sum(D,Vector())/len(D)
    def nrm(L,to):
        a=(L[-1]-L[0]).normalized(); f=(L[len(L)//2]-(L[0]+L[-1])/2).normalized(); n=a.cross(f).normalized(); return (n if n.dot(to)>0 else -n),f
    nu,fu=nrm(U,ml-mu); nd,fd=nrm(D,mu-ml)
    def on(L,x):
        S=[(L[i+1]-L[i]).length for i in range(len(L)-1)]; r=x*sum(S)
        for i,l in enumerate(S):
            if r<=l or i==len(S)-1: return L[i].lerp(L[i+1],min(1,r/l))
            r-=l
    def tooth(b,d,ln,r,bend,cen,flat=.8):
        inw=(cen-b); inw-=d*inw.dot(d); inw.normalize(); b=b+inw*r*.75-d*.05*s; side=d.cross(inw).normalized(); vs,fs,cl=[],[],[]; R=5
        for j in range(R):
            q=j/(R-1); c=b+d*ln*q+bend*(q*q*ln*.38); w=r*(1-q**1.7)*(.96)+r*.03
            for a in range(8): an=a*math.pi/4; vs.append(c+side*math.cos(an)*w*flat+inw*math.sin(an)*w); cl.append(q)
        for j in range(R-1):
            for a in range(8): fs.append((j*8+a,j*8+(a+1)%8,(j+1)*8+(a+1)%8,(j+1)*8+a))
        fs.append(tuple((R-1)*8+a for a in range(8))); me=bpy.data.meshes.new('tooth'); me.from_pydata([tuple(x) for x in vs],[],fs); me.materials.append(m); ca=me.color_attributes.new('c','FLOAT_COLOR','POINT')
        for i,q in enumerate(cl): ca.data[i].color=(*lin([.70+.24*min(1,q*2.2),.55+.34*min(1,q*2.2),.36+.38*min(1,q*2.2)]),1)
        for f_ in me.polygons: f_.use_smooth=True
        ob=bpy.data.objects.new('tooth',me); bpy.context.collection.objects.link(ob); return ob
    cu,cd_=(U[0]+U[-1])/2.,(D[0]+D[-1])/2.
    for x in(.37,.63): tooth(on(U,x)-fu*.05*s-nu*.03*s,nu,.31*s*k,.066*s*k,-fu,mu)
    for x in(.43,.475,.525,.57): tooth(on(U,x),nu,.12*s*k,.036*s*k,-fu*.3,mu)
    for x,l in((.27,.13),(.19,.15),(.11,.13)):
        for y in(x,1-x): tooth(on(U,y),nu,l*s*k,.052*s*k,-fu*.2,mu)
    for x in(.385,.615): tooth(on(D,x)-fd*.03*s,nd,.27*s*k,.060*s*k,-fd,ml)
    for x in(.44,.48,.52,.56): tooth(on(D,x),nd,.10*s*k,.033*s*k,-fd*.3,ml)
    for x,l in((.30,.12),(.21,.14),(.12,.12)):
        for y in(x,1-x): tooth(on(D,y),nd,l*s*k,.048*s*k,-fd*.2,ml)
