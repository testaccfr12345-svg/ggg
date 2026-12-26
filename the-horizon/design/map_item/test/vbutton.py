import sys,glob,subprocess,os
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFont,ImageFilter
S='/tmp/claude-0/s/616169558719/scratchpad/';W=S+'map/';ICON=sys.argv[1];fs=sorted(glob.glob(W+'gf/*.png'));w,h=Image.open(fs[0]).size;k=w/896;Q=4
SC=Image.open(S+'scene.png').convert('RGB');SC.paste(SC.crop((840,398,870,430)),(881,398));BG=SC.crop((420,125,1100,439)).filter(ImageFilter.GaussianBlur(1.6)).resize((w,h),Image.BICUBIC).filter(ImageFilter.GaussianBlur(3)).convert('RGBA')
def button(text,down):
    n=int(48*k*Q);im=Image.new('RGBA',(n+8*Q,n+8*Q),(237,232,220,0));d=ImageDraw.Draw(im);o=4*Q;s=k*Q
    base=Image.new('RGBA',im.size,(16,21,19,0));ImageDraw.Draw(base).ellipse((o,o,o+n,o+n),fill=(16,21,19,138 if down else 128));ring=Image.new('RGBA',im.size,(237,232,220,0));ImageDraw.Draw(ring).ellipse((o,o,o+n,o+n),outline=(237,232,220,64),width=int(s));base.alpha_composite(ring)
    ic=Image.open(ICON).convert('RGBA').resize((int(16*s),int(16*s)),Image.LANCZOS);base.alpha_composite(ic,(int(o+n/2-8*s),int(o+10*s)));f=ImageFont.truetype(S+'PatrickHand-Regular.ttf',int(15/1.354*s));ImageDraw.Draw(base).text((o+n/2,o+32.5*s),text,font=f,fill=(237,232,220,255),anchor='mm')
    return base.resize((base.width//Q,base.height//Q),Image.LANCZOS)
B={(t,d):button(t,d) for t in('Open','Close') for d in(0,1)};X,Y=814.5*k,207*k
def one(f):
    i=int(f[-8:-4]);t=(i+1)/60;b=BG.copy();b.alpha_composite(Image.open(f).convert('RGBA'));txt='Close' if .55<=t<3.85 else 'Open';dn=int(-.10<t-.55<.05 or -.10<t-3.85<.05);u=B[(txt,dn)];b.alpha_composite(u,(int(X-u.width/2),int(Y-u.height/2)))
    for c in(.55,3.85):
        a=t-c
        if -.12<a<.22:
            L=Image.new('RGBA',b.size,(255,255,255,0));r=(15+8*max(0,a)/.22)*k;al=int(110*(min(1,(a+.12)/.1) if a<0 else 1-a/.22));ImageDraw.Draw(L).ellipse((X-r,Y-r,X+r,Y+r),fill=(255,255,255,al));b.alpha_composite(L)
    return b.convert('RGB')
if len(sys.argv)>2:
    ims=[one(W+'gf/%04d.png'%int(i)) for i in sys.argv[2].split(',')];g=Image.new('RGB',(w,h*len(ims)+6*(len(ims)-1)),(0,0,0))
    for j,m in enumerate(ims):g.paste(m,(0,j*(h+6)))
    g.save(W+'gsheet.jpg',quality=90);sys.exit()
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(w,h),'-r','30','-i','-','-c:v','libx264','-preset','fast','-crf','18','-pix_fmt','yuv420p','-movflags','+faststart',W+'map_button.mp4'],stdin=subprocess.PIPE)
with ThreadPoolExecutor(4) as ex:
    F=[m.tobytes() for m in ex.map(one,fs)]
for _ in(0,1):
    for m in F:p.stdin.write(m)
p.stdin.close();p.wait();print('frames',len(fs))
