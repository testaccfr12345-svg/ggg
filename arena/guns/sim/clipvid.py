"""clipvid.py GUN out.mp4 : first draw, then the inspect, new hold, real time"""
import sys,subprocess,numpy as np,suite,holdlab as H,view as V
from PIL import Image,ImageDraw
exec(open('h_final.py').read()); k,OUT=sys.argv[1],sys.argv[2]; W=640; HH=int(W*414/896)//2*2; base={'USPSD':'USP'}.get(k,k)
d=H.run(k,'vid',PICK[base]['A'],[[0.1,'equip',suite.GUNS[k]['tool']],[1.75,'inspect']],5.4); NM={'AKM':'AK','USP':'USP','USPSD':'USP SILENCED','DEAGLE':'DEAGLE','R870':'SHOTGUN','UZI':'UZI'}[k]
ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,HH),'-r','60','-i','-','-c:v','libx264','-crf','19','-preset','fast','-pix_fmt','yuv420p',OUT],stdin=subprocess.PIPE)
for i in range(int(5.3*60)):
    t=.05+i/60; f=min(d['frames'],key=lambda q:abs(q['t']-t)); x=V.render(d,f,W,HH).convert('RGB'); q=ImageDraw.Draw(x,'RGBA'); tx='%s: %s'%(NM,'first draw' if t<1.75 else 'inspect'); q.rounded_rectangle([8,8,22+q.textlength(tx,font=V.font(20)),38],6,fill=(18,20,26,215)); q.text((15,11),tx,fill=(255,205,60),font=V.font(20)); ff.stdin.write(x.tobytes())
ff.stdin.close(); ff.wait(); print(k,'ok')
