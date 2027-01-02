"""strip.py OUT W COLS DIR|repo EMPTY t1 t2 ... : the AK reload at these moments (seconds after the reload press)"""
import sys,os,json,suite,kickcmp as K,view as V
from PIL import Image,ImageDraw
def run(d,empty,dur,fx=False,tag='st'):
    ev=[[0.1,'equip','AKM']]+([[1.2,'ammo',1]] if empty else [])+[[1.3,'fire_down'],[1.33,'fire_up'],[2.5,'reload']]; return K.run('AKM',d,ev,2.5+dur,tag,fx)
if __name__=='__main__':
    OUT,W,C=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); d=suite.REPO+'/guns' if sys.argv[4]=='repo' else sys.argv[4]; E=sys.argv[5]=='1'; T=[float(x) for x in sys.argv[6:]]
    r=run(d,E,max(T)+.15); H=int(W*414/896); R=(len(T)+C-1)//C; o=Image.new('RGB',((W+3)*C,(H+3)*R))
    for i,t in enumerate(T):
        f=min(r['frames'],key=lambda f:abs(f['t']-2.5-t)); im=V.render(r,f,W,H).convert('RGB'); ImageDraw.Draw(im).text((5,3),'%.2f'%t,fill=(255,235,90),font=V.font(16)); o.paste(im,((i%C)*(W+3),(i//C)*(H+3)))
    o.save(OUT,quality=88); print(OUT,o.size,r.get('errors') or 'no errors',[ (round(l[0]-2.5,2),l[2]) for l in r['logs'] if l[1] in('sound','play')][:12])
