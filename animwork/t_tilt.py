import json, subprocess
from geom import *
REF='/tmp/claude-0/s/616169558719/scratchpad/ref/c/'
tgt=(0.546+(0.406-0.532),0.564+(0.278-0.519))
frames=[];k=0
V=[(phi,roll) for phi in (35,50,65) for roll in (-40,0,40)]
for phi,roll in V:
    g=solve(tgt,2.2,44.7,phi,roll)
    fr=build(g,lsh=np.array([0.4,-2.0,1.6]),rsh=np.array([1.2,-2.5,0.9]),lpole=np.array([0.45,-2.5,2.5]),rpole=np.array([3,-3,0]),hide_left=True)
    frames.append(flat(fr,k));k+=1
json.dump({'frames':frames,'out':D+'out/tilt','res':[480,270],'fov':80,'bolt_size':BOLT_SIZE,'arm_size':ARM_SIZE},open('job_t.json','w'))
subprocess.run(['./venv/bin/python','render.py','job_t.json'],capture_output=True)
from sheet import sheet
sheet([(REF+'r_070.png','REF r70')]+[(D+'out/tilt/o_%03d.png'%i,'phi%d roll%d'%v) for i,v in enumerate(V)],D+'out/tilt_sheet.png',cols=5)
