"""fxpic.py out W mode guns : shot, 0.1 s, 0.35 s, barrel smoke after a few shots"""
import sys,fxview as F,suite,view as V
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
OUT,W,MODE=sys.argv[1],int(sys.argv[2]),sys.argv[3]; GS=sys.argv[4].split(',') if len(sys.argv)>4 else ['AKM','USP','USPSD','DEAGLE','R870','UZI']; COL=[int(c) for c in sys.argv[5].split(',')] if len(sys.argv)>5 else [0,1,2,3]
Z=(0.30,0.16,0.90,0.96); NM={'AKM':'AK','USP':'USP','USPSD':'USP SILENCED','DEAGLE':'DEAGLE','R870':'SHOTGUN','UZI':'UZI'}
def ev(g,burst):
    e=[[0.3,'equip',suite.GUNS[g]['tool']]]
    if not burst: return e+[[1.3,'fire_down'],[1.33,'fire_up']],3.0
    if g in('AKM','UZI'): return e+[[1.3,'fire_down'],[2.2,'fire_up']],4.4
    n=1 if g=='R870' else 5 if g!='DEAGLE' else 4
    for i in range(n): e+=[[1.3+i*.32,'fire_down'],[1.33+i*.32,'fire_up']]
    return e,1.3+n*.32+2.4
def cell(a):
    g,c=a; e,dur=ev(g,c==3); d=F.run(g,e,dur,'p%d'%c); sh=[l[0] for l in d['logs'] if l[1]=='remote' and l[2]=='shot']; P=F.spawn(d,{'AKM':4,'USP':2,'DEAGLE':5,'R870':3,'UZI':6}.get(g,1)); t=sh[-1]+(0,.1,.35,1.15 if g!='R870' else 1.35)[c]; fr=min(d['frames'],key=lambda f:abs(f['t']-t)); im=F.frame(d,P,fr,int(W/(Z[2]-Z[0])),MODE=='night',2,Z); s=max(12,W//19); D=ImageDraw.Draw(im,'RGBA'); t='%s: shot'%NM[g] if c==0 else ('','0.1 s later','0.35 s later','barrel, after shooting')[c]; D.rounded_rectangle([W//60,W//60,W//60*3+D.textlength(t,font=V.font(s)),W//60+int(s*1.45)],6,fill=(18,20,26,215)); D.text((W//30,W//60+s*.12),t,fill=(255,205,60) if c==0 else (225,225,225),font=V.font(s)); return im
with ThreadPoolExecutor(4) as ex: C=list(ex.map(cell,[(g,c) for g in GS for c in COL]))
h=C[0].height; w=C[0].width; n=len(COL); o=Image.new('RGB',((w+5)*n-5,(h+5)*len(GS)-5),(12,13,16))
for i,im in enumerate(C): o.paste(im,((i%n)*(w+5),(i//n)*(h+5)))
o.save(OUT); print(o.size)
