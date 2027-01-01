exec(open('/tmp/claude-0/s/349205597810/scratchpad/tn/base.py').read());exec(open(D+'rbx.py').read());exec(open(D+'people.py').read())
v=json.loads(sys.argv[1]);Zs=CH[find('ServerStorage/ZombieSpawn/Zombies')];print('ZOMBIES',[(nm(z),[nm(c) for c in CH[z] if K[c]=='MeshPart']) for z in Zs])
def fid(r):h=[c for c in CH[r] if nm(c)=='Head'][0];return idn(P_[[c for c in CH[h] if K[c]=='Decal'][0]].get('TextureContent'))
PO=[{'Right Arm':(78,0,6),'Left Arm':(62,0,-8),'Head':(6,4,7),'Left Leg':(14,0,0),'Right Leg':(-12,0,0)},{'Right Arm':(96,0,10),'Left Arm':(86,0,-12),'Head':(4,0,-6),'Left Leg':(-12,0,0),'Right Leg':(14,0,0)},{'Right Arm':(58,0,8),'Left Arm':(82,0,-6),'Head':(8,-6,9),'Left Leg':(16,0,0),'Right Leg':(-14,0,0)}]
n=len(Zs);sp=4.9
for k,z in enumerate(sorted(Zs,key=nm)):
    x=(k-(n-1)/2)*sp;_f=find;globals()['find']=lambda p,r=z:r if p=='X' else _f(p);person('X',TR((x,3,0))@fwd(v.get('turn',0)-16+32*(k/(n-1) if n>1 else .5))@RX(-5),PO[k%3],fid(z),bev=.12);globals()['find']=_f
for o in bpy.data.objects:
    if o.type=='MESH' and o.name.startswith('Head'):
        for q in o.data.materials[0].node_tree.nodes:
            if q.type=='TEX_IMAGE' and q.image and '106295242503996' in q.image.filepath:q.image=bpy.data.images.load(D+'../fin/face_final.png')
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.20,.23,.27,1)
light('AREA',(-7,-13,10),(0,0,3),2700,(1,.94,.86),3);light('AREA',(10,-9,4),(0,0,3),650,(.65,.80,1),6);light('AREA',(-5,8,9),(0,0,4),2100,(.75,.88,1),4);light('AREA',(7,8,8),(0,0,4),1300,(1,.80,.60),4)
S.render.film_transparent=True;S.render.image_settings.file_format='PNG';S.render.image_settings.color_mode='RGBA'
S.render.use_border=S.render.use_crop_to_border=True;S.render.border_min_x,S.render.border_max_x,S.render.border_min_y,S.render.border_max_y=.10,.90,.21,.74
camera((0,-34,3.9),(0,0,2.95),62);render(D+v['out'],v['w'],v['h'],v['spp'],.35)
