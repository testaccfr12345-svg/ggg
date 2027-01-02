"""fxview.py : draws a recorded run with its particles, flash light and forward flame the way Roblox does (night or day)
python3 fxview.py GUN out.png night|day t1,t2,.. [W]     times count from the first shot"""
import json,os,sys,math,subprocess,random,numpy as np
from PIL import Image,ImageDraw
import view as V, suite
MK='/tmp/claude-0/s/616169558719/scratchpad/fx/make/'; AS='/home/user/ggg/arena/assets/'
TEXF={'flash':MK+'GunFlash.png','puff':MK+'GunPuff.png','wisp':MK+'GunWisp.png','78615440676567':AS+'mf_glow.png','115254309039535':AS+'mf_spark.png','105351628561684':AS+'mf_side1.png','73008001060642':AS+'mf_side2.png','71064639702569':AS+'mf_side3.png','131209131786921':AS+'mf_side4.png','chipstone':MK+'ChipStone.png','chipwood':MK+'ChipWood.png','chipglass':MK+'ChipGlass.png','115713613702198':AS+'smoke.png','129601674159879':AS+'mf_front1.png','100601335369827':AS+'mf_front2.png','78303964923788':AS+'mf_front3.png','106897958959119':AS+'mf_front4.png','121086473214481':AS+'mf_front5.png','holemetal':MK+'HoleMetal.png','holewood':MK+'HoleWood.png','holeglass':MK+'HoleGlass.png'}
TC={}
def tex(k):
    k=k.replace('rbxassetid://','').replace('local://','')
    if k in TC: return TC[k]
    f=TEXF.get(k); 
    if f in('glow','spark') or f is None or not os.path.exists(f):
        n=128; Y,X=np.mgrid[0:n,0:n]; r=np.hypot(X-63.5,Y-63.5)/63.5; a=np.clip(1-r,0,1)**(2.2 if f=='glow' else 1.4); c=np.array([1,.72,.40] if f=='glow' else [1,1,1]); t=np.dstack([np.ones((n,n))*c[0],np.ones((n,n))*c[1],np.ones((n,n))*c[2],a]).astype(np.float32)
    else: t=np.array(Image.open(f).convert('RGBA')).astype(np.float32)/255
    TC[k]=t; return t
def lerp(q,t,i=1):
    for a,b in zip(q,q[1:]):
        if t<=b[0]: return a[i]+(b[i]-a[i])*((t-a[0])/max(1e-6,b[0]-a[0]))
    return q[-1][i]
def cf(c): return np.array(c[:3]),np.array(c[3:12]).reshape(3,3)
GR={'Grid2x2':2,'Grid4x4':4,'Grid8x8':8}
def spawn(d,seed=1):
    R=random.Random(seed); P=[]
    for e in d['fx']:
        if e.get('clear'):
            for p in P:
                if p['id']==e['id'] and p['end']>e['t']: p['end']=e['t']
            continue
        c0,r0=cf(e['cf']); D={'Front':(0,0,-1),'Top':(0,1,0),'Back':(0,0,1),'Bottom':(0,-1,0),'Right':(1,0,0),'Left':(-1,0,0)}[e['dir']]
        for _ in range(int(e['n'])):
            life=R.uniform(*e['life']); sp=R.uniform(*e['speed']); a,b=math.radians(R.uniform(-e['spread'],e['spread'])),math.radians(R.uniform(-e['spread'],e['spread'])); v=np.array(D,float); u=np.array([1,0,0]) if abs(D[0])<.5 else np.array([0,1,0]); w=np.cross(v,u); v=v*math.cos(a)*math.cos(b)+u*math.sin(a)+w*math.sin(b)*math.cos(a); v=v/np.linalg.norm(v)*sp
            P.append(dict(id=e['id'],e=e,t=e['t'],end=e['t']+life,life=life,v=v if e['lock'] else r0@v,c=c0,rot=R.uniform(*e['rot']),rs=R.uniform(*e['rs']),cell=R.randrange(GR.get(e['grid'],1)**2)))
    return P
NIGHT=np.array([0.27,0.29,0.35])
def frame(d,P,fr,W=640,night=True,ss=2,zoom=None,bg=None):
    H=int(W*414/896); w,h=W*ss,H*ss; f=(h/2)/math.tan(math.radians(35)); img=np.empty((h,w,3),np.uint8); img[:]=(150,160,172); zb=np.zeros((h,w),np.float32); Rc,pc=V.cf(fr['cam']); T,C=V.BG
    q=(T.reshape(-1,3)-np.array([pc[0]%8,pc[1]-1.5,pc[2]%8],np.float32))@Rc; V.L.raster(len(T),np.ascontiguousarray(q.reshape(-1,9),np.float32),np.ascontiguousarray(C),zb,img,w,h,f); zbg=zb.copy(); zb[:]=0
    sun=V.SUN@Rc; TT=[];CC=[]
    for pid,c in (fr['parts'] if bg is None else []):
        st=d['statics'][pid-1]
        if st['name']=='GunFx': continue
        t,n=V.geom(st); R,p=V.cf(c); v=t@R.T+p; nn=n@R.T; mid=v.reshape(-1,3,3).mean(1); vd=-mid/np.maximum(np.linalg.norm(mid,axis=1,keepdims=True),1e-6); s=np.sign((nn*vd).sum(1)); s[s==0]=1; nn=nn*s[:,None]; k=0.42+0.5*np.clip(nn@sun,0,1)+0.22*np.clip((nn*vd).sum(1),0,1); base=np.array(st['col'],np.float32)*255; lift=18 if max(st['col'])<.35 else 0; TT.append(v.reshape(-1,9)); CC.append(np.clip(base[None]*k[:,None]+lift*k[:,None],0,255))
    if TT: V.L.raster(sum(len(x) for x in TT),np.ascontiguousarray(np.concatenate(TT),np.float32),np.ascontiguousarray(np.concatenate(CC),np.float32),zb,img,w,h,f)
    I=img.astype(np.float32)/255
    if bg is not None: I=bg[0].copy(); zb[:]=1/bg[1]
    iz=np.where(zb>0,zb,zbg); Z=np.where(iz>0,1/np.maximum(iz,1e-5),200); Y,X=np.mgrid[0:h,0:w]; L=np.ones((h,w,3),np.float32)*(NIGHT if night else 1.0)
    cp,cr=cf(fr['cam']); inv=lambda q:(np.asarray(q)-cp)@cr; lamp=None
    if fr.get('light'):
        b,rg,x,y,z=fr['light']; lamp=(b,rg,inv([x,y,z])); lp=lamp[2]; px,py=(X-w/2)/f*Z,-(Y-h/2)/f*Z; dd=np.sqrt((px-lp[0])**2+(py-lp[1])**2+(-Z-lp[2])**2); L+=(b*0.62*np.clip(1-dd/rg,0,1)**2/(1+0.35*dd))[...,None]*np.array([1,.74,.46]) if night else (b*0.10*np.clip(1-dd/rg,0,1)**2)[...,None]*np.array([1,.74,.46])
    I=I*L; t=fr['t']; live={x['id']:x for x in fr.get('fx',[])}; draw=[]
    if fr.get('beam'):
        k,w0,w1,ax,ay,az,bx,by,bz=fr['beam']; A,B=inv([ax,ay,az]),inv([bx,by,bz]); draw.append((A[2],'beam',(k,w0,w1,A,B)))
    for p in P:
        if not(p['t']-1e-4<=t<p['end']) or p['id'] not in live: continue
        e=p['e']; a=t-p['t']+1/240; g=e['drag']*math.log(2); mv=p['v']*(((1-math.exp(-g*a))/g) if g>0 else a); c,r=cf(live[p['id']]['cf']); pos=(c+r@mv) if e['lock'] else p['c']+mv+0.5*np.array(e['acc'])*a*a; vel=p['v']*math.exp(-g*a)+np.array(e['acc'])*a; draw.append((inv(pos)[2],'spr',(p,e,a,inv(pos),vel@cr)))
    for z,kind,x in sorted(draw,key=lambda q:q[0]):
        if kind=='beam':
            k,w0,w1,A,B=x; t0=tex(k); 
            if A[2]>-.1 or B[2]>-.1: continue
            a2,b2=[np.array([w/2+f*q[0]/-q[2],h/2-f*q[1]/-q[2]]) for q in(A,B)]; dr=b2-a2; ln=max(1,np.linalg.norm(dr)); wd=max(2,f*(w0+w1)/2/-A[2]); im=Image.fromarray((t0*255).astype(np.uint8),'RGBA').crop((int(t0.shape[1]*.12),int(t0.shape[0]*.30),int(t0.shape[1]*.95),int(t0.shape[0]*.70))).resize((int(ln),int(wd)),Image.BILINEAR).rotate(-math.degrees(math.atan2(dr[1],dr[0])),expand=True,resample=Image.BILINEAR); m=(a2+b2)/2; S=np.array(im).astype(np.float32)/255; blit(I,S,m,1,1,np.ones(3)*.9,None,iz,-(A[2]+B[2])/2+.0); continue
        p,e,a,q,vv=x
        if q[2]>-.12: continue
        T0=tex(e['tex']); n=GR.get(e['grid'],1); u=a/p['life']; cell=p['cell'] if e['rnd'] else min(n*n-1,int(u*n*n)); s=T0.shape[0]//n; S=T0[cell//n*s:cell//n*s+s,cell%n*s:cell%n*s+s]; L0=live[p['id']]; sz=lerp(L0['size'],u); al=1-lerp(L0['tr'],u); pw=f*sz/-q[2]
        if pw<1 or al<=0: continue
        ang=p['rot']+p['rs']*a; ww,hh=pw,pw
        if e['orient']=='VelocityParallel': ang=math.degrees(math.atan2(vv[0],vv[1]+1e-9)); hh=pw*(1+2.5*e['squash']); ww=pw*0.7
        if e['orient']=='FacingCameraWorldUp': ang=0
        im=Image.fromarray((np.clip(S,0,1)*255).astype(np.uint8),'RGBA').resize((max(1,int(ww)),max(1,int(hh))),Image.LANCZOS)
        if ang: im=im.rotate(-ang,expand=True,resample=Image.BICUBIC)
        col=np.array([lerp(e['color'],u,i) for i in(1,2,3)]) if e.get('color') else np.ones(3)
        if e['li']>0:
            lit=(NIGHT if night else np.ones(3)).copy()
            if lamp: dd=np.linalg.norm(q-lamp[2]); lit=lit+lamp[0]*0.5*max(0,1-dd/lamp[1])**2*np.array([1,.74,.46])
            col=col*(1-e['li']+e['li']*lit)
        blit(I,np.array(im).astype(np.float32)/255,(w/2+f*q[0]/-q[2],h/2-f*q[1]/-q[2]),al,e['le'],col*(1+0.45*(e['bright']-1)),None,iz,-q[2]-e['z'])
    I=np.clip(I,0,1); o=Image.fromarray((I*255).astype(np.uint8))
    if zoom: x0,y0,x1,y1=zoom; o=o.crop((int(x0*w),int(y0*h),int(x1*w),int(y1*h)))
    return o.resize((o.width//ss,o.height//ss),Image.BOX) if ss>1 else o
def blit(I,S,c,al,le,col,_,iz,z):
    h,w=I.shape[:2]; sh,sw=S.shape[:2]; x,y=int(round(c[0]-sw/2)),int(round(c[1]-sh/2)); x0,y0,x1,y1=max(0,x),max(0,y),min(w,x+sw),min(h,y+sh)
    if x1<=x0 or y1<=y0: return
    s=S[y0-y:y1-y,x0-x:x1-x]; vis=(iz[y0:y1,x0:x1]<1/max(z,.05)+1e-4)[...,None]; a=s[...,3:4]*al*vis; I[y0:y1,x0:x1]=I[y0:y1,x0:x1]*(1-a*(1-le))+s[...,:3]*col*a
def run(k,ev,dur,tag='fx',mat='Concrete',edit=None,**extra):
    g=suite.GUNS[k]; D='runs/fxsrc'; os.makedirs(D,exist_ok=True); src=open(suite.REPO+'/guns/GunFx.lua').read()
    for a,b in(('Flash','flash'),('Puff','puff'),('Wisp','wisp'),('ChipStone','chipstone'),('ChipWood','chipwood'),('ChipGlass','chipglass'),('HoleMetal','holemetal'),('HoleWood','holewood'),('HoleGlass','holeglass')): src=src.replace('\t%s = NONE'%a,'\t%s = "local://%s"'%(a,b))
    if edit: src=edit(src)
    open(D+'/GunFx.lua','w').write(src); s=dict(name=tag,gun=k,fps=60,dur=dur,events=ev,fx=True,ground=True,material=mat,scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',suite.REPO+'/guns/'+g['script']],modules={'GunConfig':suite.REPO+'/guns/GunConfig.lua','GunMotion':suite.REPO+'/guns/GunMotion.lua','GunFx':os.path.abspath(D+'/GunFx.lua'),'R870_AnimData':suite.REPO+'/guns/R870_AnimData.lua'},**extra); b='runs/fx_%s_%s'%(k,tag); open(b+'.sc','w').write(json.dumps(s)); r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=55); d=json.load(open(b+'.json')); os.remove(b+'.json')
    E=[l for l in d['logs'] if l[1]=='error']; 
    if E or r.stderr.strip(): print('ERR',E[:2],r.stderr[-300:])
    return d
if __name__=='__main__':
    k,out,mode,ts=sys.argv[1:5]; W=int(sys.argv[5]) if len(sys.argv)>5 else 520; ts=[float(x) for x in ts.split(',')]; g=suite.GUNS[k]; d=run(k,[[0.3,'equip',g['tool']],[1.3,'fire_down'],[1.33,'fire_up']],1.4+max(ts)+.1); sh=[l[0] for l in d['logs'] if l[1]=='remote' and l[2]=='shot'][0]; P=spawn(d); ims=[]
    for t in ts:
        fr=min(d['frames'],key=lambda f:abs(f['t']-sh-t)); im=frame(d,P,fr,W,mode=='night'); ImageDraw.Draw(im).text((6,4),'%.3f'%(fr['t']-sh),fill=(255,220,80),font=V.font(15)); ims.append(im)
    n=min(4,len(ims)); o=Image.new('RGB',(ims[0].width*n,ims[0].height*((len(ims)+n-1)//n)))
    for i,im in enumerate(ims): o.paste(im,((i%n)*im.width,(i//n)*im.height))
    o.save(out); print(o.size,len(P),'particles')
