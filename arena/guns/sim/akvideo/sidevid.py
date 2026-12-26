"""sidevid.py OUT DIR W COLS tau... : his video (left) next to my reload (right) at the same real second after the start"""
import sys,strip as T,suite,view as V,glob
from PIL import Image,ImageDraw
VF=sorted(glob.glob('/tmp/claude-0/s/616169558719/scratchpad/vid1222/f_*.jpg'))
def make(out,d,W,C,taus,r=None,empty=False):
    r=r or T.run(d,empty,2.6,tag='sv'+out.replace('/','_')); H=int(W*414/896); R=(len(taus)+C-1)//C; o=Image.new('RGB',((2*W+10)*C,(H+4)*R),(255,200,0))
    for i,t in enumerate(taus):
        a=Image.open(VF[round(30+t*60)]).resize((W,H),Image.LANCZOS); f=min(r['frames'],key=lambda f:abs(f['t']-2.5-t)); b=V.render(r,f,W,H).convert('RGB'); 
        for im,n in ((a,'his'),(b,'mine')): ImageDraw.Draw(im).text((5,H-20),'%s %.3f'%(n,t),fill=(255,235,90),font=V.font(15))
        x,y=(i%C)*(2*W+10),(i//C)*(H+4); o.paste(a,(x,y)); o.paste(b,(x+W+2,y))
    o.save(out,quality=88); return o.size,r.get('errors') or 'no errors',r
if __name__=='__main__':
    s,e,_=make(sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),[float(x) for x in sys.argv[5:]]); print(s,e)
