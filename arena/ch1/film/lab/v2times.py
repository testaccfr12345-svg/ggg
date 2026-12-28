# old film second -> new film second (cutscene.md chapter 0). None = this moment is cut out
import re
NEW=[('S01',2.0),('S02',7.0),('S03',4.4),('S04',3.2),('S05',3.6),('S06',3.5),('S07',4.6),('S08',3.5),('S09',4.0),('S10',4.0),('S11',6.0),('S12',3.55),('S13',2.6),('S14',5.5),('S15',4.4),('S16',7.0),('S17',4.6),('S18',3.0),('S19',3.0),('S20',3.8),('S21',4.6),('S22',4.2),('S23',3.0),('S24',5.8),('S25',4.0),('S26',4.5),('S28',6.8),('S29',3.2),('S30',4.8)]
GAP={'S23':.7,'S26':.5}; A={}; t=0
for n,l in NEW: t+=GAP.get(n,0); A[n]=round(t,3); t+=l
TOTAL=round(t,3); LEN=dict(NEW)
def knots(*k): # piecewise straight from old second to new second inside a shot
    def f(x):
        for (a,b),(c,d) in zip(k,k[1:]):
            if a<=x<=c: return b+(x-a)*(d-b)/(c-a)
        return None
    return f
M={n:(lambda x:x) for n,_ in NEW}
M['S02']=lambda x: x if x<1.38 else (x-1.5 if x>=2.88 else None) # cut where both pictures differ least (0.09 studs, at 0.9 it was 0.51)
M['S04']=lambda x: x-.4 if x>=.4 else None
M['S13']=lambda x: x-.8 if .8<=x<=3.4 else None
M['S16']=lambda x: x if x<2.5 else (x-.5 if x>=3.0 else 2.5)
M['S24']=lambda x: x if x<2.2 else (x-.4 if x>=2.6 else 2.2)
M['S26']=knots((0,0),(1.6,1.4),(3.0,2.5),(5.5,4.5))
M['S28']=knots((0,0),(.6,.5),(2.9,2.5),(4.4,3.9),(6.2,5.6),(7.5,6.8))
M['S29']=knots((0,0),(.5,.2),(1.3,.9),(2.3,1.6),(3.1,1.7),(3.7,2.1),(4.3,2.7),(5.0,3.2))
M['S30']=knots((0,0),(1.6,.9),(4.94,4.24),(5.02,4.32),(5.2,4.5),(5.5,4.8))
def new(T,OLD): # OLD = list (name,start,len)
    for n,s,l in reversed(OLD):
        if T>=s-1e-6:
            if n=='S27': return ('S26',round(A['S26']+3.9+(T-s-.7),3)) if T-s>=.7 else (n,None) # its buzz lies in S26 now
            x=M[n](min(T-s,l)); return n,(None if x is None or x>LEN[n]+1e-6 else round(A[n]+x,3))
if __name__=='__main__':
    import film2 as F; OLD=[(n,F.START[n],F.CAM[n][0]) for n in F.ORDER]; print('total',TOTAL,A)
    print('SUBTITLES'); 
    for q in F.SUB:
        a,b,w,x=(q if not isinstance(q[0],str) else (F.START[q[0]]+q[1],F.START[q[0]]+q[2],q[3],q[4])); n,y=new(a,OLD); d=b-a; e=min(y+d,A[n]+LEN[n]); print('  %-4s %7.2f to %7.2f (%.1f s) %-6s %s'%(n,y,e,e-y,w,x))
    s=open('../player/Cues.lua').read(); H=re.findall(r'\{ ([\d.]+), "(\w+)", ([\d.]+)',s[s.index('hits = {'):]); G={}; gone=[]
    for T,n,l in H:
        k,y=new(float(T),OLD); (G.setdefault(n,[]).append(y) if y is not None else gone.append((T,n,k)))
    print('HITS'); [print('  %-14s %s'%(n,' '.join('%g'%v for v in q))) for n,q in G.items()]
    print('CUT OUT',gone); print('LONG'); 
    for n,a,b in re.findall(r'name = "(\w+)", from = ([\d.]+), to = ([\d.]+)',s): print('  %-9s %s > %s'%(n,(a,b),(new(float(a),OLD),new(float(b),OLD))))
