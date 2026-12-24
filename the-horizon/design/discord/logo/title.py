# puts THE HORIZON (the exact letters of the current logo) on a render: title.py raw out <width> <top>
import sys
from PIL import Image,ImageEnhance,ImageFilter,ImageChops
raw,out,w,top=sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]); D='/home/user/ggg/the-horizon/design/discord/logo/'
a=Image.open(raw).convert('RGB'); n=a.size[0]; a=ImageEnhance.Contrast(ImageEnhance.Color(a).enhance(1.10)).enhance(1.07)
t=Image.open(D+'current.png').convert('L').crop((120,476,905,636)); t=t.point(lambda v:min(255,max(0,int((v-40)*1.35)))); W=int(n*w); t=t.resize((W,round(W*160/785)),Image.LANCZOS); m=Image.new('L',(n,n),0); m.paste(t,((n-W)//2,int(top*n)))
g=Image.linear_gradient('L').resize((n,int(n*.42))); d=Image.new('L',(n,n),0); d.paste(g.point(lambda v:int(min(1,v/150)*150)),(0,n-int(n*.42))); a=Image.composite(Image.new('RGB',(n,n),(12,9,12)),a,d)
sh=m.filter(ImageFilter.GaussianBlur(n*.008)).point(lambda v:min(255,int(v*.9))); a=Image.composite(Image.new('RGB',(n,n),(8,6,8)),a,sh); a=Image.composite(Image.new('RGB',(n,n),(255,255,255)),a,m); a.save(out)
