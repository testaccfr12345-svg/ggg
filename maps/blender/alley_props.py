import sys, math, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props import *
OUT = sys.argv[-1]; os.makedirs(OUT, exist_ok=True)
R = math.radians
DARK=(0.06,0.06,0.065); METAL=(0.18,0.18,0.19); WOOD=(0.45,0.32,0.2); GREEN=(0.13,0.26,0.17)
def finish(name, colors, cam, tgt, T=4.0):
    for o in bpy.data.objects:
        if o.type=="MESH": boxuv(o, T)
    print(name, "TRIS", tris())
    import json
    mn=[1e9]*3; mx=[-1e9]*3
    for o in bpy.data.objects:
        if o.type=="MESH":
            for v in o.data.vertices:
                w=o.matrix_world@v.co
                for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
    bb=json.load(open(os.path.join(OUT,"bbox.json"))) if os.path.exists(os.path.join(OUT,"bbox.json")) else {}
    bb[name]={"min":mn,"max":mx}; json.dump(bb,open(os.path.join(OUT,"bbox.json"),"w"),indent=0)
    render(os.path.join(OUT, name+".png"), colors, cam, tgt, size=(420,320), samples=12)
    export(os.path.join(OUT, name+".fbx"))
    clear_all()

def dumpster():
    W,D,H=6,3.4,3.6
    p=[box("Body",(W,D,H),(0,0,H/2+0.5),0.06)]
    for x in (-W/2+0.4, W/2-0.4): p.append(box("Body",(0.25,D+0.25,H-0.4),(x,0,H/2+0.6)))
    p.append(box("Body",(W+0.2,D+0.2,0.25),(0,0,H+0.45)))
    for x in (-W/2+0.6,W/2-0.6): p.append(box("Body",(0.3,0.2,0.3),(x,D/2+0.2,H*0.55)))
    join("Body",p)
    join("Lid",[box("Lid",(W/2-0.05,D+0.3,0.15),(-W/4,0.05,H+0.62),0.03,(R(-6),0,0)),box("Lid",(W/2-0.05,D+0.3,0.15),(W/4,0.05,H+0.62),0.03,(R(-6),0,0))])
    join("Wheel",[cyl("Wheel",0.25,0.18,(x,y,0.25),(0,R(90),0),8) for x in (-W/2+0.5,W/2-0.5) for y in (-D/2+0.4,D/2-0.4)])
    finish("Dumpster",{"Body":GREEN,"Lid":DARK,"Wheel":DARK},(9,-9,7),(0,0,2))

def fire_escape():
    L,Dp=16,4
    p=[box("Grate",(L,Dp,0.22),(0,Dp/2+0.3,0))]
    rail=[]
    for z in (1.8,3.5):
        rail.append(box("Rail",(L,0.18,0.18),(0,Dp+0.3,z)))
        for x in (-L/2,L/2): rail.append(box("Rail",(0.18,Dp,0.18),(x,Dp/2+0.3,z)))
    for i in range(9):
        x=-L/2+i*L/8; rail.append(box("Rail",(0.14,0.14,3.5),(x,Dp+0.3,1.75)))
    for x in (-L/2,L/2): rail.append(box("Rail",(0.14,0.14,3.5),(x,0.4,1.75)))
    st=[]; sg=[]; run=10; x0=-3
    ang=math.atan2(10,run); ln=math.hypot(10,run)
    for y in (0.7,2.7): st.append(box("Rail",(ln,0.18,0.45),(x0+run/2,y,-5),0,(0,ang,0)))
    for i in range(1,11):
        t=i/11; sg.append(box("Grate",(0.9,2.0,0.12),(x0+run*t,1.7,-10*t)))
    br=[]
    for x in (-L/2+1.5,0,L/2-1.5):
        br.append(box("Rail",(0.18,0.18,math.hypot(Dp,2.6)),(x,Dp/2+0.3,-1.3),0,(R(57),0,0)))
        br.append(box("Rail",(0.2,Dp,0.3),(x,Dp/2+0.3,-0.25)))
    join("Rail",rail+st+br)
    join("Grate",p+sg)
    finish("FireEscape",{"Rail":METAL,"Grate":(0.12,0.12,0.13)},(12,16,6),(0,2,-2))

def fe_ladder():
    p=[box("Rail",(0.15,0.15,9),(x,0,4.5)) for x in (-0.9,0.9)]
    p+=[box("Rail",(1.8,0.1,0.1),(0,0,0.6+i*0.8)) for i in range(11)]
    join("Rail",p)
    finish("FELadder",{"Rail":METAL},(5,6,5),(0,0,4))

def ac_unit():
    join("Body",[box("Body",(3.2,2.4,2.2),(0,1.2,0),0.08),box("Body",(0.2,2.2,0.2),(-1.3,1.1,-1.6),0,(R(40),0,0)),box("Body",(0.2,2.2,0.2),(1.3,1.1,-1.6),0,(R(40),0,0))])
    join("Grille",[box("Grille",(2.8,0.08,0.09),(0,2.42,-0.85+i*0.19)) for i in range(10)])
    finish("ACUnit",{"Body":(0.55,0.55,0.52),"Grille":(0.15,0.15,0.15)},(5,6,3),(0,1,0))

def trashbags():
    join("Bag",[lump("Bag",1.3,(0,0,0.9),1),lump("Bag",0.25,(0.1,0,1.85),2,1,1.4)])
    finish("TrashBag",{"Bag":(0.03,0.03,0.035)},(4,-4,3),(0,0,1))
    join("Bag",[lump("Bag",1.1,(0,0,0.75),5,2,0.65),lump("Bag",1.0,(1.5,0.4,0.65),9,2,0.6),lump("Bag",0.9,(0.6,1.3,0.6),13,2,0.6)])
    finish("TrashPile",{"Bag":(0.03,0.03,0.035)},(5,-5,4),(0.6,0.5,0.6))

def pallet():
    p=[box("Wood",(4,0.75,0.15),(0,-1.6+i*0.8,0.62)) for i in range(5)]
    p+=[box("Wood",(4,0.35,0.42),(0,y,0.33)) for y in (-1.8,0,1.8)]
    p+=[box("Wood",(0.6,4,0.12),(x,0,0.06)) for x in (-1.6,0,1.6)]
    join("Wood",p)
    finish("Pallet",{"Wood":WOOD},(5,-5,4),(0,0,0.3))

def barrel():
    b=[cyl("Body",1.15,3.44,(0,0,1.8),verts=24)]
    b+=[cyl("Body",1.21,0.16,(0,0,z),verts=24) for z in (1.2,2.4)]
    b+=[cyl("Body",1.19,0.14,(0,0,z),verts=24) for z in (0.07,3.53)]
    join("Body",b)
    join("Rim",[cyl("Rim",1.08,0.04,(0,0,3.58),verts=24)]+[box("Rim",(0.5,0.3,0.06),(0,0,0.5),0,(0,0,R(a))) for a in ()])
    finish("Barrel",{"Body":(0.32,0.12,0.08),"Rim":DARK},(4,-4,4),(0,0,1.8))

def street_lamp():
    join("Pole",[cyl("Pole",0.28,18,(0,0,9),verts=8),cyl("Pole",0.55,1.2,(0,0,0.6),verts=8),box("Pole",(5.5,0.3,0.3),(2.6,0,17.6)),box("Pole",(0.2,0.2,2.2),(1.0,0,16.8),0,(0,R(-50),0))])
    h=tapered("Head",2.6,1.3,1.6,0.8,0.55,(5.4,0,17.15)); join("Head",[h])
    join("Bulb",[box("Bulb",(2.2,1.0,0.08),(5.4,0,17.12))])
    finish("StreetLamp",{"Pole":DARK,"Head":(0.1,0.1,0.1),"Bulb":(1,0.7,0.35)},(22,-22,14),(2,0,9))

def wall_lamp():
    join("Pole",[box("Pole",(0.4,1.6,0.25),(0,0.8,0)),box("Pole",(0.6,0.15,0.6),(0,0.07,0))])
    h=tapered("Head",1.2,1.2,0.4,0.4,0.6,(0,1.6,-0.55)); join("Head",[h])
    join("Bulb",[cyl("Bulb",0.3,0.06,(0,1.6,-0.57),verts=8)])
    finish("WallLamp",{"Pole":DARK,"Head":(0.1,0.1,0.1),"Bulb":(1,0.75,0.4)},(3,4,1),(0,1,-0.3))

def pipe():
    p=[cyl("Pipe",0.32,30,(0,0.5,15),verts=8)]
    p+=[box("Pipe",(0.9,0.6,0.18),(0,0.3,z)) for z in (4,10,16,22,28)]
    p.append(cyl("Pipe",0.32,1.2,(0,1.0,0.35),(R(90),0,0),8))
    join("Pipe",p)
    finish("Pipe",{"Pipe":(0.25,0.27,0.27)},(16,22,16),(0,0,14))

def door():
    join("Frame",[box("Frame",(0.4,0.5,8.2),(x,0.2,4.1)) for x in (-2.2,2.2)]+[box("Frame",(4.8,0.5,0.4),(0,0.2,8.2))])
    join("Door",[box("Door",(4.02,0.25,8.02),(0,0.1,4.0))])
    join("Handle",[box("Handle",(0.6,0.25,0.15),(1.4,0.35,3.8))])
    finish("Door",{"Frame":(0.12,0.12,0.12),"Door":(0.2,0.24,0.26),"Handle":(0.6,0.6,0.6)},(5,8,5),(0,0,4))

def window():
    join("Frame",[box("Frame",(0.3,0.5,6),(x,0,3)) for x in (-1.85,1.85)]+[box("Frame",(4,0.5,0.3),(0,0,z)) for z in (0.15,5.85)]+[box("Frame",(3.4,0.25,0.15),(0,0,3))]+[box("Frame",(4.6,0.9,0.3),(0,0.3,-0.1)),box("Frame",(4.4,0.6,0.5),(0,0.15,6.25))])
    join("Glass",[box("Glass",(3.4,0.1,5.4),(0,-0.12,3))])
    finish("Window",{"Frame":(0.35,0.33,0.3),"Glass":(0.05,0.07,0.09)},(6,12,5),(0,0,3))

def car():
    b=box("Body",(15,6.4,2.2),(0,0,1.7),0.35)
    g=tapered("Glass",8.0,5.9,5.2,5.1,1.75,(-0.6,0,2.8))
    roof=box("Body",(5.4,5.3,0.18),(-0.6,0,4.62))
    join("Body",[b,roof])
    join("Glass",[g])
    join("Wheel",[cyl("Wheel",1.25,0.9,(x,y,1.25),(R(90),0,0),12) for x in (-4.8,4.8) for y in (-2.9,2.9)])
    join("Light",[box("Light",(0.1,1.2,0.5),(7.5,y,2.0)) for y in (-2.2,2.2)])
    join("Tail",[box("Tail",(0.1,1.4,0.45),(-7.5,y,2.1)) for y in (-2.2,2.2)])
    join("Chrome",[box("Chrome",(0.4,6.6,0.5),(x,0,0.85)) for x in (-7.6,7.6)])
    finish("Car",{"Body":(0.12,0.14,0.18),"Glass":(0.03,0.04,0.05),"Wheel":(0.04,0.04,0.04),"Light":(1,1,0.9),"Tail":(0.7,0.05,0.05),"Chrome":(0.5,0.5,0.5)},(16,-16,9),(0,0,2))

def fence():
    post=[cyl("Post",0.18,8.4,(x,0,4.2),verts=8) for x in (-5,5)]+[cyl("Post",0.12,10,(0,0,8.2),(0,R(90),0),8),cyl("Post",0.1,10,(0,0,0.3),(0,R(90),0),8)]
    join("Post",post)
    wires=[]
    for d in (1,-1):
        for i in range(-16,17):
            wires.append(box("Wire",(0.05,0.05,16),(i*0.62,0,4.2),0,(0,R(45*d),0)))
    w=join("Wire",wires)
    clip=box("Clip",(10,1,7.8),(0,0,4.2))
    m=w.modifiers.new("bool","BOOLEAN"); m.operation="INTERSECT"; m.object=clip; m.solver="EXACT"
    bpy.context.view_layer.objects.active=w; bpy.ops.object.modifier_apply(modifier="bool")
    bpy.data.objects.remove(clip)
    finish("Fence",{"Post":(0.4,0.4,0.42),"Wire":(0.45,0.45,0.47)},(6,-10,5),(0,0,4))

def crate():
    p=[box("Wood",(3,3,3),(0,0,1.5))]
    for x in (-1.42,1.42):
        for y in (-1.42,1.42): p.append(box("Wood",(0.35,0.35,3.05),(x,y,1.5)))
    for z in (0.15,2.85):
        for y in (-1.45,1.45): p.append(box("Wood",(3.05,0.3,0.32),(0,y,z)))
        for x in (-1.45,1.45): p.append(box("Wood",(0.3,3.05,0.32),(x,0,z)))
    join("Wood",p)
    finish("Crate",{"Wood":(0.5,0.38,0.24)},(5,-5,5),(0,0,1.5))

def cardboard():
    join("Card",[box("Card",(2.4,1.8,1.6),(0,0,0.8),0.03)])
    join("Tape",[box("Tape",(2.44,0.36,0.02),(0,0,1.605))]+[box("Tape",(0.02,0.36,0.5),(x,0,1.37)) for x in (-1.215,1.215)])
    finish("Cardboard",{"Card":(0.55,0.4,0.25),"Tape":(0.7,0.6,0.42)},(3,-4,3),(0,0,0.8))

def chair():
    p=[box("Plastic",(1.9,1.9,0.15),(0,0,1.9),0.05),box("Plastic",(1.9,0.15,1.8),(0,0.95,2.85),0.05,(R(-8),0,0))]
    p+=[box("Plastic",(0.15,0.15,1.9),(x,y,0.95)) for x in (-0.85,0.85) for y in (-0.85,0.85)]
    join("Plastic",p)
    finish("Chair",{"Plastic":(0.85,0.85,0.82)},(4,-4,3),(0,0,1.5))

def shutter():
    p=[box("Shutter",(12,0.15,0.5),(0,0,0.25+i*0.5)) for i in range(20)]
    join("Shutter",p)
    join("Housing",[box("Housing",(12.8,1.2,1.2),(0,0.4,10.6),0.05)]+[box("Housing",(0.4,0.5,10),(x,0.1,5)) for x in (-6.2,6.2)])
    finish("Shutter",{"Shutter":(0.38,0.38,0.4),"Housing":(0.25,0.25,0.26)},(10,-16,8),(0,0,5))

def meter_box():
    join("Box",[box("Box",(2.2,0.8,3),(0,0.4,0),0.05),box("Box",(0.25,0.4,5),(-0.6,0.2,-4)),box("Box",(0.25,0.4,5),(0.6,0.2,-4))])
    finish("MeterBox",{"Box":(0.4,0.42,0.4)},(6,9,2),(0,0,-1.5))

clear_all()
ALL=(dumpster,fire_escape,fe_ladder,ac_unit,trashbags,pallet,barrel,street_lamp,wall_lamp,pipe,door,window,car,fence,crate,cardboard,chair,shutter,meter_box)
ONLY=os.environ.get("ONLY","").split(",") if os.environ.get("ONLY") else None
for f in ALL:
    if ONLY is None or f.__name__ in ONLY:
        f()
