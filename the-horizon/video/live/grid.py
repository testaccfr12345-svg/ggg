import sys
from PIL import Image,ImageDraw
out=sys.argv[1];h=int(sys.argv[2]);L=sys.argv[3:]
T=[]
for f in L:
    a=Image.open(f).convert('RGB');a=a.resize((int(a.width*h/a.height),h),Image.LANCZOS);ImageDraw.Draw(a).text((8,8),f.replace('/rec/','/')[2:-4],fill=(255,255,0));T.append(a)
S=Image.new('RGB',(sum(i.width for i in T),h));x=0
for i in T:S.paste(i,(x,0));x+=i.width
S.save(out,quality=88);print(S.size)
