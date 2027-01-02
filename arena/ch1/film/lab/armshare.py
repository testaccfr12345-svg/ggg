# how much of the picture do arm blocks fill, and how much of a face do they hide? rule: one arm at most 15 %, no arm over a face. python3 armshare.py S03 S12 ...
import sys,numpy as np; import film2 as F,cast,geo,heads
heads.RES[0]=.2; ARM=[];HEAD=[]
_box=geo.Geo.box; base=cast._draw
def draw(g,r,who,*a,**k):
    def box(s,c,sz,col,**kw):
        i=len(s.t); o=_box(s,c,sz,col,**kw)
        for n in('ra','la'):
            if kw.get('M') is r[n]: ARM.append((len(ARM)>=0 and who+' '+n,i))
        return o
    geo.Geo.box=box; i=len(g.t)
    try: base(g,r,who,*a,**k)
    finally: geo.Geo.box=_box
_put=heads.put
def put(g,who,H,k,st,sk,hood): i=len(g.t); _put(g,who,H,k,st,sk,hood); HEAD.append((who,i))
heads.put=put; F.draw=draw; cast.draw=draw
W,H=330,150
def pic(g,cam,white,drop=()):
    c,e=[x.copy() for x in g.c],[x.copy() for x in g.e]; t=list(g.t)
    for i in range(len(g.t)): g.c[i][:]=0; g.e[i][:]=0
    for i in white: g.c[i][:]=255; g.e[i][:]=9
    keep=[i for i in range(len(g.t)) if i not in drop]; G=geo.Geo(); G.t=[g.t[i] for i in keep]; G.c=[g.c[i] for i in keep]; G.e=[g.e[i] for i in keep]; G.sp=[g.sp[i]*0 for i in keep]
    im=np.asarray(geo.shot(G,[],cam,W=W,H=H,amb=(0,0,0),sky=(0,0,0),ss=1))[...,0]>128
    g.c,g.e=c,e; return im
for q_ in sys.argv[1:]: # S12, or S12:2.5:3.5:0.1 = from, to, step and every moment printed
    n,*p_=q_.split(':'); worst={};hid={}; d=F.CAM[n][0]; a0,a1,st_=[float(x) for x in p_] if p_ else (0,d-.01,.25)
    for t in np.arange(a0,a1,st_):
        ARM.clear();HEAD.clear(); g,k,cam=F.SH[n](float(t)); arms={}
        for w,i in ARM: arms.setdefault(w,[]).append(i)
        for w,I in arms.items():
            s=100*pic(g,cam,I).mean()
            if s>worst.get(w,(0,0))[0]: worst[w]=(s,t)
        al=[i for I in arms.values() for i in I]
        for w,i in HEAD:
            a=pic(g,cam,[i]).sum(); b=pic(g,cam,[i],al).sum()
            if p_ and b>60: print('  %s %.2f %s head hidden %.0f %%'%(n,t,w,100*(1-a/b)))
            if b>60 and 1-a/b>hid.get(w,(0,0))[0]: hid[w]=(1-a/b,t)
    print(n,'arms over 8 %:',', '.join('%s %.0f %% at %.2f'%(w,*v) for w,v in sorted(worst.items(),key=lambda q:-q[1][0]) if v[0]>8) or '-','| head hidden by arms:',', '.join('%s %.0f %% at %.2f'%(w,100*v[0],v[1]) for w,v in hid.items() if v[0]>.08) or '-',flush=True)
