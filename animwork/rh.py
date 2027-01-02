import json, subprocess, sys
from geom import *
from sheet import sheet
g=np.load(sys.argv[1]); ref=sys.argv[2]; lh=None
if len(sys.argv)>3: lh=unproject(json.loads(sys.argv[3]),float(sys.argv[4]))
fr=build(g,left=lh,lsh=np.array([0.4,-2.0,1.6]),rsh=np.array([1.2,-2.5,0.9]),lpole=np.array([0.45,-2.5,2.5]),rpole=np.array([3,-3,0]))
json.dump({'frames':[flat(fr,0)],'out':D+'out/rh','res':[480,270],'fov':80,'bolt_size':BOLT_SIZE,'arm_size':ARM_SIZE},open('job_h.json','w'))
subprocess.run(['./venv/bin/python','render.py','job_h.json'],capture_output=True)
sheet([(ref,'REF'),(D+'out/rh/o_000.png','ours')],D+'out/rh_sheet.png',cols=2)
