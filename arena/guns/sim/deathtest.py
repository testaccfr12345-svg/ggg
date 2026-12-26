"""deathtest.py : dies in every direction, by headshot, at a wall, in the middle of a reload, while walking; no errors, body on the ground, nothing teleports, does not go through the wall"""
import soldiersim as SS,numpy as np
from concurrent.futures import ThreadPoolExecutor
def M(c): m=np.eye(4); m[:3,3]=c[:3]; m[:3,:3]=np.array(c[3:]).reshape(3,3); return m
def go(a):
    n,frm,head,wall,extra=a; S=SS.S; ev=[[.8,'lua',S+'m:SetAttribute("AimAt", Vector3.new(0, 1.5, 0)) m:SetAttribute("Aim", true)']]+extra+[[2.0,'lua',S+'m:SetAttribute("HitFrom", Vector3.new(%g,0,%g)) m:SetAttribute("HitHead", %s) m:SetAttribute("Dead", true)'%(frm[0],frm[1],'true' if head else 'false')]]
    d=SS.run(ev,5.6,'dt_'+n,wall=wall); F=[f for f in d['frames'] if f['t']>=1.95]; P={k:np.array([M(f['probe'][k])[:3,3] for f in F]) for k in('torso','head','ra','la','rl','ll')}; v=max(np.linalg.norm(np.diff(p,axis=0),axis=1).max()*60 for p in P.values()); end=P['torso'][-1]; e=P['head'][-1]
    low=min(P[k][-1][1] for k in P); far=min(P[k][-1][2] for k in P); T=M(F[-1]['probe']['torso']); up=-T[1,2]; return '%-22s %s | fastest %.0f studs/s | chest %.2f above the ground | lies %s, head %.1f studs from where he stood%s'%(n,d['err'][:1] or 'no errors',v,end[1]+3,'on his back' if up>.7 else 'on his face' if up<-.7 else 'on his side',np.hypot(e[0],e[2]+12),(' | wall at %.1f, furthest part middle at %.1f'%(wall-12,-far-12)) if wall else '')
RL=[[1.2,'lua',SS.S+'m:SetAttribute("ReloadLen", 2.6) m:SetAttribute("ReloadAt", workspace:GetServerTimeNow())']]
J=[('from the front',(0,0),0,None,[]),('from behind',(0,-24),0,None,[]),('from his right',(-12,-12),0,None,[]),('from his left',(12,-12),0,None,[]),('front right',(-9,-3),0,None,[]),('headshot',(0,0),1,None,[]),('headshot behind',(0,-24),1,None,[]),('wall right behind',(0,0),0,13.4,[]),('in the reload',(0,0),0,None,RL),('shooting',(0,0),0,None,[[1.8+.1*i,'enemyshot',0,0,0] for i in range(3)])]
if __name__=='__main__':
    with ThreadPoolExecutor(4) as ex: print('\n'.join(ex.map(go,J)))
