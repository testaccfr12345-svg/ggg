"""armflash.py : does an arm show up in the picture before its gun does (draw from bare hands and after another gun)?"""
import json,numpy as np, suite, switchcheck as SW, sys
A=sys.argv[1:]; sys.argv=['fuzz.py','0','0']
import fuzz
sys.argv=['x']+A
from concurrent.futures import ThreadPoolExecutor
def one(a):
    k,ev,n,fps=a; d=SW.run(k,ev,ev[-1][0]+0.7,'af%s%d'%(n,fps),fps=fps); S=d['statics']; F={'AKM':'Gun','UZI':'Gun','R870':'Gun'}.get(k,'Frame'); grp={'AKM':'ViewModel','UZI':'ViewModel','R870':'ShotgunVM','USP':'PistolView','DEAGLE':'DeagleView'}[k]; out=[]
    for f in d['frames']:
        if f['t']<ev[-1][0]: continue
        g={}; 
        for pid,c in f['parts']:
            st=S[pid-1]
            if st.get('group')==grp:
                n2=st['name'] if st['name'] in('LeftArm','RightArm') else 'gun'
                if n2!='gun' or g.get('gun',0)<0.01: g[n2]=max(g.get(n2,0),fuzz.inside(pid,st,c))
        gun=g.get('gun',0)
        for m in('LeftArm','RightArm'):
            if g.get(m,0)>0.02 and gun<0.01: out.append('%s %.3f %.0f%%'%(m,f['t']-ev[-1][0],100*g[m]))
    return '%-6s %-10s %3d fps %s'%(k,n,fps,out or 'ok')
J=[]
for k in(sys.argv[1:] or ('AKM','USP','DEAGLE','R870','UZI')):
    o='USP' if k!='USP' else 'AKM'
    for fps in(60,30): J+=[(k,[[0.3,'equip',suite.GUNS[k]['tool']]],'bare',fps),(k,[[0.3,'equip',suite.GUNS[o]['tool']],[1.5,'equip',suite.GUNS[k]['tool']]],'switch',fps)]
with ThreadPoolExecutor(5) as ex:
    for l in ex.map(one,J): print(l)
