exec(open('/tmp/claude-0/s/616169558719/scratchpad/thumb/sam/lr.py').read().split("if __name__")[0])
def pin(tw,sc,seat,mt,pose,up,lo,jaw=-66,cl='Run',fr=.3,near='Right Arm',yaw=90,rl=180,face=None,z0=0,clp=None):
    """lion on its back, caveman on its chest; seat (x,y,z) = where he sits"""
    o=beast('lionM',cl,fr,(0,0,z0),yaw,{'Jaw_M':(0,0,jaw),**tw},scale=sc,roll=rl); b=json.loads(o['bones']); W=lambda k:o.matrix_world@Vector(b[k])
    J=skinpts(o,*LN,'Jaw_M',.8); H=skinpts(o,*LN,'Head_M',.8); hd,jw=W('Head_M'),W('Jaw_M'); le=max(J,key=lambda p:(p-jw).length); d=(jw-hd).normalized(); ue=max(H,key=lambda p:(p-hd).dot(d))
    print('chest',[round(v,2) for v in W('Chest_M')],'head',[round(v,2) for v in hd],'jaw',[round(v,2) for v in jw],'nose',[round(v,2) for v in ue],'jaw tip',[round(v,2) for v in le])
    far='Left Arm' if near=='Right Arm' else 'Right Arm'; m=posed((seat[0],seat[1],seat[2]-2),mt,pose,{far:ue+Vector(up),near:le+Vector(lo)},face=face); return o,m,ue,le,hd,jw
def mane_mask(o):
    im=[n.image for n in o.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0]; w,h=im.size; px=np.array(im.pixels[:]).reshape(h,w,4); uv=np.zeros((len(o.data.vertices),2)); 
    for l,u in zip(o.data.loops,o.data.uv_layers[0].data): uv[l.vertex_index]=u.uv
    c=px[(uv[:,1]%1*h).astype(int).clip(0,h-1),(uv[:,0]%1*w).astype(int).clip(0,w-1),:3]; return (c.max(1)<.42)&(c.max(1)>.17)&(c[:,0]-c[:,2]>.03)&(c.max(1)-c.min(1)<.16)
def part_mane(o,segs):
    """the mane is soft: it moves out of the way of the jaw. segs = (a,b,radius)"""
    k=mane_mask(o); M=o.matrix_world; Mi=M.inverted(); n=0
    for v in o.data.vertices:
        if not k[v.index]: continue
        p=M@v.co; q=p.copy()
        for a,b,r in segs:
            t=max(0,min(1,(q-a).dot(b-a)/(b-a).length_squared)); f=a.lerp(b,t); d=q-f
            
            h=math.hypot(d.x,d.y)
            if h<r*1.5 and d.z>-r: q.z=f.z-r*(1-.35*(h/(r*1.5))**2); q.x+=(-.15 if q.x<f.x else .0)
        if (q-p).length>1e-4: v.co=Mi@q; n+=1
    print('mane verts',int(k.sum()),'moved',n); o.data.update()
