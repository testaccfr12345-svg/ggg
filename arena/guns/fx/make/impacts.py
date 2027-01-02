"""bullet impact pictures: chips (2x2, random frame) and holes for metal, wood, glass. Shaded from a height field, light from top left"""
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import gaussian_filter as gf, map_coordinates
R=np.random.default_rng(7)
def noise(n,s,seed): r=np.random.default_rng(seed); a=gf(r.standard_normal((n,n)),s,mode='wrap'); return (a-a.mean())/a.std()
def fbm(n,s,seed,o=4): return sum(noise(n,max(.6,s/2**i),seed+i)/2**(i*.8) for i in range(o))/1.9
def ang(th,seed,k=(3,5,8,13,21),amp=1.0):
    r=np.random.default_rng(seed); v=0
    for f in k: v=v+np.sin(f*th+r.uniform(0,6.28))*r.uniform(.4,1)/f**.7
    return v*amp
def shade(h,k=6.0,L=(-.5,-.62,.6)):
    gy,gx=np.gradient(h); n=np.dstack([-gx*k,-gy*k,np.ones_like(h)]); n/=np.linalg.norm(n,axis=2,keepdims=True); l=np.array(L)/np.linalg.norm(L); return np.clip(n@l,0,1)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def out(rgb,a,name,size):
    a=np.clip(a,0,1); im=np.dstack([np.clip(rgb,0,1),a]); im=Image.fromarray((im*255).astype(np.uint8),'RGBA'); p=np.array(im.resize((size,size),Image.LANCZOS)); 
    m=p[...,3]<3; c=p[...,:3].astype(float); w=gf((~m).astype(float),6)+1e-4; fill=np.dstack([gf(c[...,i]*(~m),6)/w for i in range(3)]); p[...,:3]=np.where(m[...,None],np.clip(fill,0,255),p[...,:3]).astype(np.uint8); Image.fromarray(p).save(name)
N=768; Y,X=np.mgrid[0:N,0:N]; x,y=(X-N/2)/(N/2),(Y-N/2)/(N/2); r,th=np.hypot(x,y),np.arctan2(y,x)
# ---- metal: punched in, bent rim, paint blown off around it
rr=r*(1+.05*ang(th,1)); paint=r*(1+.16*ang(th,2)+.05*fbm(N,14,3)); h=np.where(rr<.17,-1.0,0)*0-np.exp(-(rr/.30)**2)*.9+np.exp(-((rr-.235)/.045)**2)*.28+.012*fbm(N,3,5); s=shade(gf(h,2)*N*.16,1.0)
bare=1-sm(.44,.50,paint); hole=1-sm(.150,.185,rr); scr=.5+.5*np.sin(th*46+3*noise(N,10,8)); g=.30+.78*s+.07*scr*bare+.03*noise(N,1.2,9); edge=np.exp(-((paint-.47)/.022)**2)
c=np.dstack([g*.94,g*.96,g]); c=c*(1-.45*edge[...,None]); c=c*(1-hole[...,None])+np.array([.015,.015,.018])*hole[...,None]; a=np.maximum(bare,0)*1.0; a=np.maximum(a,.42*np.exp(-(r/.62)**4)*(1-bare)); out(np.where((bare<.5)[...,None],.06,1)*c,a*(1-sm(.80,.98,r)),'HoleMetal.png',256)
# ---- wood: torn along the grain, raw light wood, long splinters
gx=x*1.55; q=np.hypot(gx,y*.72); t2=np.arctan2(y,gx); grain=map_coordinates(noise(N,1.6,20),[Y*.05%N,X%N],order=1,mode='wrap'); grain2=map_coordinates(noise(N,5,21),[Y*.04%N,X%N],order=1,mode='wrap')
tear=q*(1+.10*ang(t2,22))+.10*grain2*np.abs(y)**.7+.05*grain*np.abs(y); raw=1-sm(.44,.52,tear); hole=1-sm(.165,.215,q*(1+.10*ang(t2,23))+.035*grain*np.abs(y+.02)); h=-np.exp(-(q/.27)**2)*1.0+.05*grain*raw+.05*grain2*raw+.16*np.exp(-((tear-.40)/.05)**2); s=shade(gf(h,1.4)*N*.12,1.0); g=.36+.80*s+.10*grain*raw
c=np.dstack([g*1.0,g*.84,g*.62]); c=c*(1-hole[...,None]*.96); burn=np.exp(-((q-.22)/.07)**2)*.45; c*=1-burn[...,None]; edge=np.exp(-((tear-.49)/.02)**2); c*=1-.35*edge[...,None]; a=np.maximum(raw,.25*np.exp(-(q/.60)**4)); out(np.where((raw<.4)[...,None],.10,1)*c,a*(1-sm(.82,.99,r)),'HoleWood.png',256)
# ---- glass: hole, crushed white ring, cracks that run out and are joined by arcs
M=1536; im=Image.new('L',(M,M),0); D=ImageDraw.Draw(im); C=M/2; rays=[]; n=17
for i in range(n):
    a=i/n*6.283+R.uniform(-.13,.13); L=R.choice([.42,.60,.78,.95],p=[.2,.3,.3,.2])*R.uniform(.85,1.03); p=[(C+np.cos(a)*M*.035,C+np.sin(a)*M*.035)]; d=0; pts=[]
    for k in range(1,15): d+=R.uniform(-.018,.018); rad=.035+L*.47*k/14; pts.append((a+d,rad)); p.append((C+np.cos(a+d)*rad*M,C+np.sin(a+d)*rad*M))
    rays.append(pts)
    for k in range(len(p)-1): D.line([p[k],p[k+1]],fill=int(255*(1-.62*k/14)),width=max(2,int(8*(1-k/15))))
    if R.random()<.5:
        k=R.integers(5,10); b=a+R.choice([-1,1])*R.uniform(.25,.5); q0=p[k]; D.line([q0,(q0[0]+np.cos(b)*M*.09,q0[1]+np.sin(b)*M*.09)],fill=120,width=3)
for j,(k,pr) in enumerate(((2,.9),(4,.62),(7,.42),(10,.2))):
    for i in range(n):
        if R.random()<pr:
            a1,r1=rays[i][k]; a2,r2=rays[(i+1)%n][k]; f=R.uniform(.93,1.04); r1*=f; r2*=f; D.line([(C+np.cos(a1)*r1*M,C+np.sin(a1)*r1*M),(C+np.cos(a2)*r2*M,C+np.sin(a2)*r2*M)],fill=int(215*(1-j*.18)),width=5-j)
cr=np.array(im.resize((N,N),Image.LANCZOS)).astype(float)/255; hole=1-sm(.052,.066,r*(1+.14*ang(th,31))); crush=(1-sm(.10,.17,r*(1+.25*ang(th,32))))*(.55+.45*np.clip(noise(N,2.2,33)*.6+.5,0,1)); a=np.clip(cr*.95+crush*.85,0,1); a=a*(1-hole)+hole*.82; g=np.clip(.86+.14*np.roll(cr,2,0),0,1)*(1-hole)+.05*hole; out(np.dstack([g*.96,g*.99,g]),np.maximum(a,.10*(1-sm(.25,.6,r))),'HoleGlass.png',512)
# ---- chips
def cell(kind,seed,n=512):
    r=np.random.default_rng(seed); H=np.zeros((n,n)); A=np.zeros((n,n)); T=np.zeros((n,n)); yy,xx=np.mgrid[0:n,0:n]; k={'stone':r.integers(3,6),'wood':r.integers(3,5),'glass':r.integers(3,6)}[kind]; used=[]
    for i in range(k):
        big=[1,.62,.45,.34,.28,.24][i]; 
        for _ in range(60):
            cx,cy=r.uniform(.2,.8,2)*n if i else r.uniform(.42,.58,2)*n; S=big*n*(.17 if kind!='wood' else .30)
            if all(np.hypot(cx-u[0],cy-u[1])>(S+u[2])*.62 for u in used): break
        used.append((cx,cy,S)); a=r.uniform(0,3.14); u=((xx-cx)*np.cos(a)+(yy-cy)*np.sin(a))/S; v=(-(xx-cx)*np.sin(a)+(yy-cy)*np.cos(a))/S
        if kind=='wood': v=v*r.uniform(5.5,9); lim=np.minimum(1-np.abs(u)**1.4,1); d=lim*.9-np.abs(v+.16*np.sin(u*5+i))+.10*map_coordinates(noise(n,2,seed+i),[(v*30+99)%n,(u*6+99)%n],order=1,mode='wrap')
        else:
            m=r.integers(5,8) if kind=='stone' else 3; an=np.arange(m)*6.283/m+r.uniform(-.32,.32,m) if kind=='stone' else np.array([0,2.1,4.2])+r.uniform(-.5,.5,3); d=np.full((n,n),9.)
            for q in an: d=np.minimum(d,r.uniform(.55,1.0)*(1 if kind=='stone' else .8)-(u*np.cos(q)+v*np.sin(q)*(1 if kind=='stone' else 1.5)))
            if kind=='stone': d=d+.05*fbm(n,9,seed*3+i)
        m=np.clip(d*S*.35,0,1); hh=np.clip(d,0,.38 if kind=='stone' else .12)*S*.8; H=np.where(m>.5,hh,H); A=np.maximum(A,m); T=np.where(m>.5,r.uniform(.78,1.05),T)
    s=shade(gf(H,1.1),1.0)
    if kind=='stone': g=(.30+.85*s)*T+.05*noise(n,1.4,seed+50); c=np.dstack([g,g*.985,g*.95])
    if kind=='wood': g=(.36+.80*s)*T+.05*map_coordinates(noise(n,2,seed+60),[yy%n,xx%n],order=1); c=np.dstack([g,g*.85,g*.62])
    if kind=='glass': e=np.clip(shade(gf(H,.8),1.0)*1.5-.55,0,1); g=.72+.28*e; c=np.dstack([g*.95,g*.99,g]); A=A*(.28+.72*np.clip(np.abs(np.hypot(*np.gradient(gf(H,1.0))))*2.2,0,1))
    return c,A
for kind,nm in(('stone','ChipStone'),('wood','ChipWood'),('glass','ChipGlass')):
    c=np.zeros((1024,1024,3)); a=np.zeros((1024,1024))
    for i in range(4): q,w=cell(kind,100+i*7); c[(i//2)*512:(i//2)*512+512,(i%2)*512:(i%2)*512+512]=q; a[(i//2)*512:(i//2)*512+512,(i%2)*512:(i%2)*512+512]=w
    out(c,a,nm+'.png',256)
S=Image.new('RGB',(1560,540),(120,116,108))
for i,(f,z) in enumerate((('HoleMetal',256),('HoleWood',256),('HoleGlass',256),('ChipStone',256),('ChipWood',256),('ChipGlass',256))): m=Image.open(f+'.png').resize((z,z),Image.LANCZOS); S.paste(m,(2+i*260,6),m); m=Image.open(f+'.png').resize((90,90),Image.LANCZOS); S.paste(m,(80+i*260,330),m)
S.save('imp.png')
