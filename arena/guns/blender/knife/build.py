"""tactical knife after the photo of the US Marine knife. mm, 0 = middle of the handle, -Y tip, +Z spine, X thickness"""
from kit import *
import time; T0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True)
BL=mat('Blade',(.062,.062,.066),.44,.6); ED=mat('Edge',(.50,.50,.51),.24,1); GD=mat('GuardK',(.070,.070,.074),.42,.7); GP=mat('GripK',(.050,.050,.051),.66); CP=mat('Cap',(.036,.036,.038),.50,.3); SR=mat('Screw',(.22,.22,.23),.34,1)
A=lambda px,py:((100+px*1.625-3415.2)*.0837,22.32-py*.136)          # pixels of the blade zoom -> mm
B=lambda px:((px-874)*.1021)                                          # pixels of the handle zoom -> mm
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(min(1,max(0,(x-a)/(b-a))))
# ---- blade outline: spine, clip, tip, belly, serrations, notch, ricasso
top=[(1534,52),(685,52),(520,74),(300,108),(150,132),(35,150)]
bel=[(80,176),(130,201),(190,229),(250,253),(300,270),(345,283),(400,292),(470,296.5),(700,297),(984,295)]
ser=[]
for k,c in enumerate((1010,1100,1190,1283)):
    ser+=[(c-25,295),(c-21,283),(c-13,272),(c-2,266.5),(c+10,270),(c+19,281),(c+24,294)]
    if k<3: ser+=[(c+29,284),(c+34.5,294),(c+40,284),(c+45.5,294),(c+51,285),(c+59,294.5)]
    else: ser+=[(c+29,284),(c+34.5,294),(c+40,284),(c+46,295)]
low=[(1345,298),(1386,298),(1397,284),(1412,278.5),(1534,278.5)]
pts=[A(*p) for p in top+bel+ser+low]; blade=Polygon(pts); edge=LineString([A(*p) for p in [(35,150)]+bel+ser+[(1386,298)]]); clip=LineString([A(*p) for p in top[1:]])
E_=[A(*p) for p in [(35,150)]+bel+[(1386,298)]]; ex=[p[0] for p in E_]; ez=[p[1] for p in E_]
gx=[A(x,0)[0] for x in(35,250,500,1360,1412)]; gz=[A(0,y)[1] for y in(150.5,178,187,186,186)]
sx=[A(x,0)[0] for x in(35,250,1160,1534)]; sz=[A(0,y)[1] for y in(149.5,172,57,52)]
PLUNGE=A(1412,0)[0]
def H(y,z):
    h=2.5; g=np.interp(y,gx,gz); e=np.interp(y,ex,ez)
    if z<g and y<PLUNGE:
        t=(z-e)/max(.3,g-e); h=.42+2.08*min(1,max(0,t)); h=h+(2.5-h)*sm(PLUNGE-4.5,PLUNGE,y)
    s=np.interp(y,sx,sz)
    if z>s and y<A(1160,0)[0]:
        c=np.interp(y,[A(x,0)[0] for x in(35,150,300,520,685,1160)],[A(0,q)[1] for q in(150,132,108,74,52,52)]); h=min(h,.55+1.95*min(1,max(0,(c-z)/max(.3,c-s))))
    if y<A(1386,0)[0]: h=min(h,.02+.66*shapely.distance(shapely.Point(y,z),edge))
    return max(.02,h)
inn=blade.buffer(-1.7)
def inside(l): 
    g=LineString(l).segmentize(3.5).intersection(inn); return [list(q.coords) for q in (g.geoms if hasattr(g,'geoms') else [g]) if q.length>2]
lines=inside([A(130,162),A(250,178),A(500,187),A(1379,186)])+inside([A(1412,60),A(1412,276)])+inside([A(1379,188),A(1379,282)])+inside([A(130,157),A(250,171),A(1160,57)])
bl=slab('BladeB',blade,H,lambda y,z:.015 if z<A(0,150)[1]+.4 and y<A(1390,0)[0] else .25,rings=(.6,1.45),step=1.5,area=60,lines=lines); print('blade raw',tris(bl)); bl.data.materials.append(BL); bl.data.materials.append(ED)
for p in bl.data.polygons:
    c=p.center; d=edge.distance(shapely.Point(c.y,c.z)); p.material_index=0
# ---- guard: plain on both sides (the photo has a ring for the rifle on top)
w=11.0; gd=prism('GuardP',fillet([(-w,-29.2,9.5),(w,-29.2,9.5),(w,25.5,9.5),(-w,25.5,9.5)],7).tolist(),-70.4,-64.6); bev(gd,1.1,2,40); paint(gd,GD)
# ---- grip: five ribs, oval
ov=lambda a,t,r_: r_/math.sqrt((math.cos(t)/.80)**2+math.sin(t)**2)
def rib(a,b,r0,r1,e=1.6): return [(B(a),r0-e),(B(a)+.7,r0-e*.35),(B(a)+1.9,r0),(B(b)-1.9,r1),(B(b)-.7,r1-e*.35),(B(b),r1-e)]
g=12.0; pr=[(-65.0,12.9),(-63.6,13.4),(-62.8,13.4),(-62.4,12.9)]
for a,b,r0,r1 in((262,432,13.4,13.9),(476,612,14.4,14.8),(660,800,15.2,15.5),(840,980,15.5,15.3),(1020,1166,14.9,14.4)): pr+=rib(a,b,r0,r1)+[(B(b)+1.3,g),(B(b)+2.9,g)]
pr+=[(B(1214),12.8),(B(1214)+1.2,14.2),(B(1300),14.7),(B(1385),15.4),(B(1392),15.3)]
gr=lathe('GripH',pr,seg=28,rad=ov); paint(gr,GP)
cp=lathe('CapH',[(B(1391),14.6),(B(1394),15.0),(B(1434),15.0),(B(1438),14.3),(B(1446),14.3),(B(1450),15.0),(B(1488),14.7),(B(1500),13.2),(B(1504),10.5)],seg=28,rad=ov); paint(cp,CP)
la=prism('Latch',fillet([(B(1366),14.2,.6),(B(1366),16.3,1),(B(1470),16.3,1),(B(1470),14.2,.6)],3).tolist(),-5,5,'X'); bev(la,.5,1,50); paint(la,CP); lb=prism('Latch2',fillet([(B(1428),-14,.5),(B(1428),-17.2,1),(B(1457),-17.2,1),(B(1457),-14,.5)],3).tolist(),-4.2,4.2,'X'); bev(lb,.5,1,50); paint(lb,CP)
sc=lathe('EndScrew',[(B(1502),5.4),(B(1509),5.4),(B(1512),4.6),(B(1512),2.2),(B(1506),2.0)],seg=16); paint(sc,SR)
def half(o):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],dist=.004,plane_co=(0,0,0),plane_no=(1,0,0),clear_inner=True); b.to_mesh(o.data); b.free()
for o in list(bpy.data.objects): half(o)
P=[o for o in bpy.data.objects]
act(P[0]); [o.select_set(True) for o in P]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.004,area_weight=0,correct_aspect=True,scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
# the blade gets more pixels
for o in P:
    if o.name=='BladeB': a=np.empty(len(o.data.uv_layers[0].data)*2,np.float32); o.data.uv_layers[0].data.foreach_get('uv',a); o.data.uv_layers[0].data.foreach_set('uv',a*1.35)
act(P[0]); [o.select_set(True) for o in P]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=.004,rotate=True,scale=True,shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
tot=0
CR=[LineString([A(*p) for p in q]) for q in([(35,150),(130,162),(250,178),(500,187),(1379,186)],[(1412,52),(1412,280)],[(35,150),(130,157),(250,171),(1160,57)],[(1379,186),(1379,298)])]
def crease(o):
    me=o.data; bm=bmesh.new(); bm.from_mesh(me)
    for f in bm.faces: f.smooth=True
    for e in bm.edges:
        a,b=[v.co for v in e.verts]; m=(a+b)/2; near=any(all(l.distance(shapely.Point(q.y,q.z))<.12 for q in(a,b,m)) for l in CR[:3]) and abs(m.x)>.2
        ang=e.calc_face_angle(0) if len(e.link_faces)==2 else 0; e.smooth=not(near or ang>math.radians(24))
    bm.to_mesh(me); bm.free()
for o in P:
    mod(o,'MIRROR',use_axis=(True,False,False),use_clip=True,merge_threshold=.01,offset_u=1.0); mod(o,'TRIANGULATE',quad_method='BEAUTY',ngon_method='BEAUTY'); act(o)
    if o.name=='BladeB': crease(o)
    else: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(36))
    if 1: mod(o,'WEIGHTED_NORMAL',keep_sharp=True,weight=60,mode='FACE_AREA_WITH_ANGLE')
    tot+=tris(o); print(o.name,tris(o),end=' | ')
print('\nTOTAL',tot,round(time.time()-T0,1)); bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/616169558719/scratchpad/knife/out/full.blend')
