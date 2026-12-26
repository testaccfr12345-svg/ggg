# the flat white icon on top, nothing blurred
import sys,json
from PIL import Image,ImageDraw
raw,out=sys.argv[1:3]; a=Image.open(raw).convert('RGB'); n=a.size[0]; MW,MY=float(sys.argv[3]),float(sys.argv[4]); P=json.load(open('/home/user/ggg/the-horizon/design/discord/logo/mountain.json')); k=6
m=Image.new('L',(n*k,n*k),0); ImageDraw.Draw(m).polygon([((.5+(x-.5)*MW)*n*k,(MY+y*MW)*n*k) for x,y in P],fill=255); m=m.resize((n,n),Image.BOX); a.paste((255,255,255),(0,0,n,n),m); a.save(out)
