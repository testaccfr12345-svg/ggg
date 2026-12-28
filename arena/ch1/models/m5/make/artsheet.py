# all drawings of this set on one page, to look at them: python3 artsheet.py OUT.jpg
import sys, glob, kit_paths
from PIL import Image
O=Image.new('RGB',(1500,1250),(60,60,60)); x=y=0;m=0
for n in sorted(glob.glob(kit_paths.WORK+'/art/*.png')):
    i=Image.open(n).convert('RGBA'); i.thumbnail((370,240))
    if x+i.width>1500: x=0;y+=m+5;m=0
    O.paste(i,(x,y),i); x+=i.width+5; m=max(m,i.height)
O.save(sys.argv[1])
