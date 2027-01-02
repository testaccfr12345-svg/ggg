import glob,sys
from PIL import Image,ImageDraw
out=sys.argv[1];per=int(sys.argv[2]);F=[]
for n in sys.argv[3:]: F+=sorted(glob.glob(f'o_{n}/rec/*.png'))[:per]
T=[]
for f in F:
    a=Image.open(f).convert('RGB').resize((270,480),Image.LANCZOS);ImageDraw.Draw(a).text((6,6),f[2:-4].replace('/rec',''),fill=(255,255,0));T.append(a)
S=Image.new('RGB',(270*min(8,len(T)),480*((len(T)+7)//8)))
for i,a in enumerate(T):S.paste(a,(i%8*270,i//8*480))
S.save(out,quality=88);print(S.size)
