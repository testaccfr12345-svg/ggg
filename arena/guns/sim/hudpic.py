"""hudpic.py : inspect button A (new round button) and B (tap the ammo), drawn on the real phone size with the real HUD numbers"""
import holdlab as H,view as V,suite
from PIL import Image,ImageDraw,ImageFont
exec(open('h_final.py').read())
S=3; W,Hh=896,414; UI='/home/user/ggg/arena/ui/'; OUTI='/home/user/ggg/arena/ui/icons/TheHit_IconInspect.png'
# icon: an eye, same white shape style as the others
n=2048; im=Image.new('L',(n,n),0); D=ImageDraw.Draw(im); import math
def almond(w,h):
    R=(w*w/4+h*h/4)/h; pts=[]
    a=math.asin((w/2)/R); 
    for i in range(81): t=-a+2*a*i/80; pts.append((n/2+R*math.sin(t),n/2+(R-h/2)-R*math.cos(t)))
    for i in range(81): t=a-2*a*i/80; pts.append((n/2+R*math.sin(t),n/2-(R-h/2)+R*math.cos(t)))
    return pts
D.polygon(almond(1800,1080),fill=255); D.polygon(almond(1420,770),fill=0); D.ellipse([n/2-265,n/2-265,n/2+265,n/2+265],fill=255); D.ellipse([n/2+30,n/2-190,n/2+190,n/2-30],fill=0)
im=im.resize((512,512),Image.LANCZOS); ic=Image.new('RGBA',(512,512),(255,255,255,0)); ic.putalpha(im); ic.save(OUTI)
LAY={'Jump':(48,46,64,'JUMP',9,.36,(81,92,350,350),'TheHit_IconJump2.png'),'Run':(67,133,56,'RUN',8,.42,(75,38,369,442),'TheHit_IconRun2.png'),'Crouch':(124,35,56,'CROUCH',8,.42,(132,49,252,422),'TheHit_IconCrouch2.png'),'Fire':(196,112,74,'FIRE',10,.42,(173,32,166,444),'TheHit_IconFire.png'),'Reload':(67,214,52,'RELOAD',8,.38,(40,40,432,432),'TheHit_IconReload.png')}
def font(s,w=600):
    f=ImageFont.truetype(UI+'mockups/Oswald.ttf',int(s*S)); 
    try: f.set_variation_by_axes([w])
    except Exception: pass
    return f
def button(im,D,spec,hot=False):
    r,b,d,lab,ts,k,rect,f=spec; cx,cy=(W-r)*S,(Hh-b)*S; R=d*S/2; fire=lab=='FIRE'; D.ellipse([cx-R,cy-R,cx+R,cy+R],fill=(216,69,42,255) if fire else (28,32,28,128),outline=(255,255,255,255 if hot else 190 if fire else 153),width=int((2 if hot else 1)*S))
    i=Image.open(UI+'icons/'+f).convert('RGBA'); i=i.crop((rect[0],rect[1],rect[0]+rect[2],rect[1]+rect[3])); m=int(round(d*k))*S; q=min(m/i.width,m/i.height); i=i.resize((int(i.width*q),int(i.height*q)),Image.LANCZOS); fo=font(ts); th=int(ts*1.25*S); tot=m+3*S+th; y=cy-tot/2; im.paste(i,(int(cx-i.width/2),int(y+(m-i.height)/2)),i); D.text((cx,y+m+3*S+th/2),lab,font=fo,fill=(255,255,255,255),anchor='mm')
def pic(opt):
    d=H.run('AKM','hud'+opt,PICK['AKM']['A']); fr=min(d['frames'],key=lambda f:abs(f['t']-1.85)); im=V.render(d,fr,W*S,Hh*S,1).convert('RGB'); D=ImageDraw.Draw(im,'RGBA')
    for s in LAY.values(): button(im,D,s)
    x=(W-14)*S; g=(190,192,186,255); D.text((x,18*S),'AKM',font=font(9),fill=g,anchor='ra'); D.text((x,74*S),'/ 90',font=font(16),fill=g,anchor='rs'); w=D.textlength('/ 90',font=font(16)); D.text((x-w-6*S,74*S),'30',font=font(40,700),fill=(255,255,255,255),anchor='rs'); D.rectangle([x-110*S,82*S,x,84*S],fill=(216,69,42,255))
    if opt=='A': button(im,D,(67,283,44,'INSPECT',7,.44,(24,96,464,320),'TheHit_IconInspect.png'),True); D.ellipse([(W-67-33)*S,(Hh-283-33)*S,(W-67+33)*S,(Hh-283+33)*S],outline=(255,205,60,255),width=3*S)
    else: D.rounded_rectangle([(W-14-122)*S,12*S,(W-6)*S,92*S],8*S,outline=(255,205,60,255),width=3*S); D.text(((W-14-134)*S,52*S),'tap here',font=font(15),fill=(255,205,60,255),anchor='rm')
    t='A   small round button' if opt=='A' else 'B   no new button: tap the ammo'; D.rounded_rectangle([14*S,14*S,32*S+D.textlength(t,font=font(22)),52*S],8*S,fill=(18,20,26,215)); D.text((23*S,33*S),t,font=font(22),fill=(255,205,60,255),anchor='lm'); return im.convert('RGB').resize((W*2,Hh*2),Image.LANCZOS)
a,b=pic('A'),pic('B'); o=Image.new('RGB',(a.width,a.height*2+10),(12,13,16)); o.paste(a,(0,0)); o.paste(b,(0,a.height+10)); o.save('img/inspect_button.png'); o.resize((896,o.height*896//o.width),Image.LANCZOS).save('img/ib_s.png'); print(o.size)
