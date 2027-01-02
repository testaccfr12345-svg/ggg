import json, subprocess, sys
from geom import *
from sheet import sheet
g=np.load('vert.npy')
lh=unproject((0.31,0.95),1.0)
fr=build(g,left=lh,lsh=np.array([0.4,-2.0,1.6]),rsh=np.array([1.2,-2.5,0.9]),lpole=np.array([0.45,-2.5,2.5]),rpole=np.array([3,-3,0]))
fr2=build(IDLE,lsh=np.array([0.4,-2.0,1.6]),rsh=np.array([1.2,-2.5,0.9]),lpole=np.array([0.45,-2.5,2.5]),rpole=np.array([3,-3,0]))
json.dump({'frames':[flat(fr,0),flat(fr2,1)],'out':D+'out/vert','res':[480,270],'fov':80,'bolt_size':BOLT_SIZE,'arm_size':ARM_SIZE},open('job_v.json','w'))
subprocess.run(['./venv/bin/python','render.py','job_v.json'],capture_output=True)
V='/tmp/claude-0/s/616169558719/scratchpad/vid3/full/'
sheet([(V+'150.png','REF 150'),(D+'out/vert/o_000.png','ours'),(V+'740.png','REF 740'),(D+'out/vert/o_001.png','ours idle')],D+'out/vert_sheet.png',cols=2)
