import json,numpy as np
from PIL import Image,ImageDraw
D='/tmp/claude-0/s/616169558719/scratchpad/promo/sc/';J=json.load(open(D+'sim.json'));W,H=166,360
F=[(0,1,3,2),(4,5,7,6),(0,1,5,4),(2,3,7,6),(0,2,6,4),(1,3,7,5)]
def gy(x,z):
    if z>0:return max(-15,-.35*z)
    u=min(1,-z/40);return 9*u*u*(3-2*u)
def draw(fr):
    im=Image.new('RGB',(W,H),'#e9c79a');d=ImageDraw.Draw(im);c=np.array(fr['cam']);p=c[:3];R=c[3:].reshape(3,3);f=H/2/np.tan(np.radians(fr['fov']/2))
    def pr(q):
        v=(np.asarray(q)-p)@R.T;return v
    def scr(v):return (W/2+f*v[0]/-v[2],H/2-f*v[1]/-v[2])
    polys=[]
    x0,z0=np.round(p[0]/8)*8,np.round(p[2]/8)*8
    for ix in np.arange(-72,73,8):
        for iz in np.arange(-104,105,8):
            x,z=x0+ix,z0+iz;q=[pr((a,gy(a,b) if b<=0 else 0,b)) for a,b in((x,z),(x+8,z),(x+8,z+8),(x,z+8))]
            if all(v[2]<-.5 for v in q):
                col=(70,140,150) if z>=0 else (208,184,134) if z>-26 else (104,130,70);s=1-.08*((int(x/8)+int(z/8))%2);polys.append((max(-v[2] for v in q)+4,[scr(v) for v in q],tuple(int(k*s) for k in col)))
    for tag,cf,s,col in fr['b']:
        cf=np.array(cf);M=cf[3:].reshape(3,3);k=[cf[:3]+(np.array([i&1,(i>>1)&1,(i>>2)&1])-.5)*s@M for i in range(8)];v=[pr(a) for a in k]
        if any(a[2]>-.3 for a in v):continue
        rgb=np.array([int(col[i:i+2],16) for i in(1,3,5)])
        for n,fa in enumerate(F):
            q=[v[i] for i in fa];polys.append((np.mean([-a[2] for a in q]),[scr(a) for a in q],tuple(int(c) for c in rgb*(.78,.95,.62,1.1,.86,.9)[n] if True) ))
    for _,q,col in sorted(polys,key=lambda a:-a[0]):d.polygon(q,fill=tuple(min(255,c) for c in col))
    y=int(H/2+.0625*H*1.0);d.line((0,y,8,y),fill='red');d.rectangle((0,0,W,int(H*.09)),outline='#ff00ff');d.rectangle((0,int(H*.91),W,H),outline='#ff00ff');d.text((4,2),f"{fr['t']:.2f}",fill='black');return im
import sys
sel=[int(a) for a in sys.argv[1].split(',')]
o=Image.new('RGB',(8*(W+3)+60,len(sel)*(H+4)),'white')
for r,i in enumerate(sel):
    ImageDraw.Draw(o).text((2,r*(H+4)+10),f"{i} {J[i-1]['name']}",fill='black')
    for k,fr in enumerate(J[i-1]['f']):o.paste(draw(fr),(60+k*(W+3),r*(H+4)))
o.save(D+f'sim_{sel[0]}.png')
