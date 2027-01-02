# frames + game background + test sound: python video.py <work dir> <game background> <out.mp4>
import os,subprocess,sys;from PIL import Image,ImageFilter
import motion as MO
W=sys.argv[1]+'/';A=W+'an/';w,h=1280,592;n=int(MO.T_END*MO.FPS)+1
g=Image.open(sys.argv[2]).convert('RGB').crop((60,112,860,482)).resize((w,h),Image.LANCZOS).filter(ImageFilter.GaussianBlur(2.5)).convert('RGBA');subprocess.run([sys.executable,'-B',os.path.dirname(os.path.abspath(__file__))+'/sound.py',W+'w.wav'],check=True)
F=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(w,h),'-r',str(MO.FPS),'-i','-','-stream_loop','1','-i',W+'w.wav','-c:v','libx264','-crf','17','-preset','fast','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-shortest','-movflags','+faststart',sys.argv[3]],stdin=subprocess.PIPE);R=[]
for i in range(n):b=g.copy();b.alpha_composite(Image.open(A+'%04d.png'%i).convert('RGBA').resize((w,h),Image.LANCZOS));R.append(b.convert('RGB').tobytes())
for r in R+R:F.stdin.write(r)
F.stdin.close();F.wait()
