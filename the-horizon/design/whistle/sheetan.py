# contact sheet of the animation frames: python sheetan.py <work dir> <game background> <out.jpg> <columns> <frame ids...>
import sys;from PIL import Image,ImageDraw,ImageFilter
W=sys.argv[1]+'/an/';w,h=448,207;n=int(sys.argv[4]);F=[int(x) for x in sys.argv[5:]];g=Image.open(sys.argv[2]).convert('RGB').crop((60,112,860,482)).resize((w,h),Image.LANCZOS).filter(ImageFilter.GaussianBlur(1)).convert('RGBA');o=Image.new('RGB',(n*(w+4),-(-len(F)//n)*(h+4)))
for i,f in enumerate(F):b=g.copy();b.alpha_composite(Image.open(W+'%04d.png'%f).convert('RGBA').resize((w,h),Image.LANCZOS));ImageDraw.Draw(b).text((6,4),'%d  %.2f s'%(f,f/60),fill=(255,255,255));o.paste(b.convert('RGB'),(i%n*(w+4),i//n*(h+4)))
o.save(sys.argv[3],quality=88)
