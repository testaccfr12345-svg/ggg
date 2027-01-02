import json, numpy as np
exec(open('reload5.py').read().split("def keyh")[0])
V=[('1 Low ready',[-14,8,-6,-0.02,-0.035,0.03]),('2 Tactical sprint',[30,30,45,-0.1,0.05,0.1]),('3 Port arms',[18,45,60,-0.22,0.0,0.12]),('4 Relaxed',[-10,12,-4,-0.03,-0.04,0.03]),('5 Side carry',[-16,-8,-14,0.02,-0.04,0.03]),('6 Compact tuck',[-6,6,-8,-0.04,-0.02,0.08])]
LA=cfm([-0.1916,-0.4165,-0.6440,0.9288,0.2885,0.2324,-0.3586,0.5424,0.7598,0.0931,-0.7890,0.6072])
def cfs(M): return [*M[:3,3],*M[:3,:3].ravel()]
json.dump([[n,cfs(TILT@piv(*g)@HOLD),cfs(LA)] for n,g in V],open('runstyles.json','w'))
