# frames + the game background -> mp4: normal speed, then slow motion
import sys,subprocess,glob
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFont,ImageFilter
S=sys.argv[1]+'/';W=S+'map/';fs=sorted(glob.glob(W+'fr/*.png'));w,h=Image.open(fs[0]).size
SC=Image.open(S+'scene.png').convert('RGB');SC.paste(SC.crop((840,398,870,430)),(881,398));BG=SC.crop((420,125,1100,439)).filter(ImageFilter.GaussianBlur(1.6)).resize((w,h),Image.BICUBIC).filter(ImageFilter.GaussianBlur(3)).convert('RGBA');F=ImageFont.truetype(S+'PatrickHand-Regular.ttf',34)
def one(a):
    f,lab=a;b=BG.copy();b.alpha_composite(Image.open(f).convert('RGBA'))
    if lab:
        d=ImageDraw.Draw(b);d.text((25,h-50),lab,font=F,fill=(0,0,0,150));d.text((24,h-52),lab,font=F,fill=(240,235,222,255))
    return b.convert('RGB').tobytes()
def run(out,seq):
    p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(w,h),'-r','60','-i','-','-c:v','libx264','-preset','fast','-crf','18','-pix_fmt','yuv420p','-movflags','+faststart',out],stdin=subprocess.PIPE)
    with ThreadPoolExecutor(4) as ex:
        for k in range(0,len(seq),32):
            for a in ex.map(one,seq[k:k+32]):p.stdin.write(a)
    p.stdin.close();p.wait()
n=len(fs);idx=list(range(n));slow=[i for i in range(28,140) for _ in range(3)]+[i for i in range(246,345) for _ in range(3)];run(W+'map_open_close.mp4',[(fs[i],None) for i in idx]+[(fs[i],'Slow') for i in slow])
