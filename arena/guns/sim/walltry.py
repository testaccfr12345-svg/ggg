"""walltry.py OUT W GUN FILE 'pos|rot|level' ... : compare poses for the wall"""
import sys,os,shutil,re,suite,kickcmp as K,view as V,wallview as X
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
OUT,W,g,F=sys.argv[1],int(sys.argv[2]),sys.argv[3],sys.argv[4]; DS=[1.7,1.3,1.0,.75,.6]; H=int(W*414/896)
def go(a):
    i,p=a; d='runs/wt%d'%i; shutil.rmtree(d,ignore_errors=True); shutil.copytree(suite.REPO+'/guns',d,ignore=shutil.ignore_patterns('models','sim','fx','data')); f=d+'/'+F; s=open(f).read(); pos,rot,lev=p.split('|')
    s2=re.sub(r'pos = V3\([^)]*\), rot = deg\([^)]*\), level = V3\([^)]*\)','pos = V3(%s), rot = deg(%s), level = V3(%s)'%(pos,rot,lev),s,count=1); assert s2!=s or p in s; open(f,'w').write(s2)
    T=suite.GUNS[g]['tool']; ev=[[0.1,'equip',T]]; t=2.6; at=[]
    for x in DS: ev.append([t,'wall',x,.2]); at.append(t+.75); t+=.8
    ev+=[[t+.3,'fire_down'],[t+.35,'fire_up']]; at.append(t+.42)
    r=K.run(g,os.path.abspath(d),ev,t+.6,'wt%d'%i,False); return [V.render(r,V.at(r,t),W,H).convert('RGB') for t in at],[l[2][:150] for l in r['logs'] if l[1]=='error'][:1]
P=sys.argv[5:]
with ThreadPoolExecutor(4) as ex: R=list(ex.map(go,enumerate(P)))
o=Image.new('RGB',((W+3)*6,(H+3)*len(P)))
for j,(I,e) in enumerate(R):
    if e: print(e)
    for i,im in enumerate(I): ImageDraw.Draw(im).text((6,4),'%d: %s'%(j+1,('%.2f'%DS[i]) if i<5 else 'shot at 0.6'),fill=(255,240,90),font=V.font(15),stroke_width=2,stroke_fill=(0,0,0)); o.paste(im,(i*(W+3),j*(H+3)))
o.save(OUT); print(o.size)
