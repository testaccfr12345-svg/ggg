"""wallcheck.py : how deep does gun or arm go into the wall (studs), walking up to it, standing at it, shooting at it, looking past it; is the way smooth; is it back exactly at the hold"""
import numpy as np,suite,kickcmp as K,view as V
from concurrent.futures import ThreadPoolExecutor
def M(c): m=np.eye(4); m[:3,3]=c[:3]; m[:3,:3]=np.array(c[3:]).reshape(3,3); return m
def job(g):
    T=suite.GUNS[g]['tool']; ev=[[0.1,'equip',T],[2.6,'wall',2.9,.01],[2.7,'wall',.6,.5],[4.2,'fire_down'],[4.25,'fire_up'],[6.0,'wall',9,.05]]; d=K.run(g,suite.REPO+'/guns',ev,8.0,'wc',False); S=d['statics']; o=[]
    for f in d['frames']:
        if f['t']<2.5: continue
        ga=[];z=-f['wall'] if f.get('wall') else -99
        for i,c in f['parts']:
            s=S[i-1]
            if s.get('group')=='AKM_Fists' or s['name'] in('Casing','Hole'): continue
            v=V.geom(s)[0].reshape(-1,3); m=M(c); w=v@m[:3,:3].T+m[:3,3]
            if np.abs(w).max()>8: continue
            ga.append((s['name'],w))
        gun=np.concatenate([w for n,w in ga if 'Arm' not in n]); o.append((f['t'],z-gun[:,2].min(),gun[:,1].max(),gun[:,2].min(),gun.mean(0)))
    t=np.array([x[0] for x in o]); dep=np.array([x[1] for x in o]); mid=np.array([x[4] for x in o]); walk=(t>2.7)&(t<3.3); st=(t>3.6)&(t<4.15); sh=(t>4.2)&(t<4.7); v=np.linalg.norm(np.diff(mid,axis=0),axis=1); back=np.linalg.norm(mid[(t>7.7)][-1]-mid[t<2.6][0])
    e=[l[2][:120] for l in d['logs'] if l[1]=='error'][:1]; return '%-6s into the wall: walking up fast %.2f, standing %.2f, shooting %.2f | biggest step per frame %.3f studs | %.2f s until it is back, rest %.4f from the hold | %s'%(g,max(0,dep[walk].max()),max(0,dep[st].max()),max(0,dep[sh].max()),v[t[1:]<7].max(),next((tt for tt,m in zip(t,mid) if tt>6 and np.linalg.norm(m-mid[t<2.6][0])<.02),99)-6,back,e or 'no errors')
with ThreadPoolExecutor(4) as ex: print('\n'.join(ex.map(job,('AKM','USP','USPSD','DEAGLE','R870','UZI'))))
