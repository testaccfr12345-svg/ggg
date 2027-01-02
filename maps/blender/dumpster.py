import sys; sys.path.insert(0, sys.argv[-2])
from props import *
reset()
W,D,H=6,3.4,3.6
parts=[box("Body",(W,D,H),(0,0,H/2+0.5),0.06)]
for x in (-W/2+0.4, W/2-0.4):
    parts.append(box("Body",(0.25,D+0.25,H-0.4),(x,0,H/2+0.6)))
parts.append(box("Body",(W+0.2,D+0.2,0.25),(0,0,H+0.45)))
for x in (-W/2+0.6,W/2-0.6):
    parts.append(box("Body",(0.3,0.2,0.3),(x,D/2+0.2,H*0.55)))
join("Body",parts)
lids=[box("Lid",(W/2-0.05,D+0.3,0.15),(-W/4,0.05,H+0.62),0.03,(math.radians(-6),0,0)),
      box("Lid",(W/2-0.05,D+0.3,0.15),(W/4,0.05,H+0.62),0.03,(math.radians(-6),0,0))]
join("Lid",lids)
wh=[]
for x in (-W/2+0.5,W/2-0.5):
    for y in (-D/2+0.4,D/2-0.4):
        wh.append(cyl("Wheel",0.25,0.18,(x,y,0.25),(0,math.radians(90),0),8))
join("Wheel",wh)
print("TRIS",tris())
out=sys.argv[-1]
render(out+".png",{"Body":(0.16,0.3,0.2),"Lid":(0.05,0.05,0.05),"Wheel":(0.08,0.08,0.08)},(9,-9,7),(0,0,2))
export(out+".fbx")
