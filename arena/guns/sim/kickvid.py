"""kickvid.py GUN out.mp4 : NOW (old scripts) above, NEW (repo + hold A) below, real time 60 fps"""
import sys,os,json,subprocess,numpy as np,suite,fxview as F,view as V,holdlab as H,kickcmp as K
from PIL import Image,ImageDraw
exec(open('h_final.py').read())
k,OUT=sys.argv[1],sys.argv[2]; W=800; HH=int(W*414/896); F.NIGHT=np.array([.60,.62,.68]); base={'USPSD':'USP'}.get(k,k)
AS=F.AS; F.TEXF.update({'129601674159879':AS+'mf_front1.png','100601335369827':AS+'mf_front2.png','78303964923788':AS+'mf_front3.png','106897958959119':AS+'mf_front4.png','121086473214481':AS+'mf_front5.png','115713613702198':AS+'smoke.png'})
e=[[0.1,'equip',suite.GUNS[k]['tool']]]; t0=1.8
def tap(t,h=.03): return [[t,'fire_down'],[t+h,'fire_up']]
P={'AKM':([0],(1.0,1.95),3.3),'USP':([0,.75,1.0,1.25],None,2.4),'USPSD':([0,.75,1.0,1.25],None,2.4),'DEAGLE':([0,.95],None,2.4),'R870':([0,1.0],None,2.6),'UZI':([0],(.8,1.7),2.9)}[k]
for x in P[0]: e+=tap(t0+x)
if P[1]: e+=[[t0+P[1][0],'fire_down'],[t0+P[1][1],'fire_up']]
dur=t0+P[2]
old=K.run(k,K.OLD,e,dur,'vo',True)
s,cfg=H.patch(k,PICK[base]['A']); D='runs/kv_'+k; os.makedirs(D,exist_ok=True)
for f in os.listdir(K.NEW):
    if f.endswith('.lua'): open(D+'/'+f,'w').write(open(K.NEW+'/'+f).read())
open(D+'/'+suite.GUNS[k]['script'],'w').write(s); open(D+'/GunConfig.lua','w').write(cfg); g=open(D+'/GunFx.lua').read()
for a,b in(('Flash','flash'),('Puff','puff'),('Wisp','wisp')): g=g.replace('\t%s = "rbxassetid://0"'%a,'\t%s = "local://%s"'%(a,b))
open(D+'/GunFx.lua','w').write(g); new=K.run(k,os.path.abspath(D),e,dur,'vn',True)
NM={'AKM':'AK','USP':'USP','USPSD':'USP SILENCED','DEAGLE':'DEAGLE','R870':'SHOTGUN','UZI':'UZI'}[k]
ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,HH//2*4),'-r','60','-i','-','-c:v','libx264','-crf','20','-preset','fast','-pix_fmt','yuv420p',OUT],stdin=subprocess.PIPE)
Po,Pn=F.spawn(old,3),F.spawn(new,4); HH=HH//2*2; n=0
from concurrent.futures import ThreadPoolExecutor
def fr(i):
    t=t0-.35+i/60; im=Image.new('RGB',(W,HH*2))
    for j,(d,Pp,lab,c) in enumerate(((old,Po,'NOW',(225,225,225)),(new,Pn,'NEW',(255,205,60)))):
        f=min(d['frames'],key=lambda q:abs(q['t']-t)); x=F.frame(d,Pp,f,W,True,1.5 if False else 2).resize((W,HH)); q=ImageDraw.Draw(x,'RGBA'); tx='%s  %s'%(NM,lab); q.rounded_rectangle([10,10,26+q.textlength(tx,font=V.font(26)),48],7,fill=(18,20,26,215)); q.text((18,13),tx,fill=c,font=V.font(26)); im.paste(x,(0,j*HH))
    return im.tobytes()
N=int((P[2]+.35)*60)
with ThreadPoolExecutor(2) as ex:
    for b in ex.map(fr,range(N)): ff.stdin.write(b); n+=1
ff.stdin.close(); ff.wait(); print(k,n,'frames')
