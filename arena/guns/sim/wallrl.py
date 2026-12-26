import sys,suite,kickcmp as K,view as V
from PIL import Image,ImageDraw
W=330;H=int(W*414/896); rows=[]
for g,D,ts in(('AKM',1.0,(.1,.45,.6,.74,.85,1.0,1.4,1.68,2.1)),('AKM',.65,(.1,.45,.6,.74,.85,1.0,1.4,1.68,2.1)),('USP',.9,(.1,.2,.35,.5,.65,.8,.95,1.1,1.4)),('R870',.9,(.2,.5,.8,1.1,1.4,1.7,2.0,2.3,2.6)),('UZI',.9,(.2,.5,.8,1.1,1.4,1.7,2.0,2.3,2.6))):
    T=suite.GUNS[g]['tool']; d=K.run(g,suite.REPO+'/guns',[[0.1,'equip',T],[1.8,'fire_down'],[1.83,'fire_up'],[2.4,'wall',D,.2],[3.6,'reload']],3.6+max(ts)+.1,'wr'+g+str(int(D*100)),False); rows.append((g,D,[V.render(d,V.at(d,3.6+t),W,H).convert('RGB') for t in ts],ts))
o=Image.new('RGB',((W+3)*9,(H+3)*len(rows)))
for j,(g,D,I,ts) in enumerate(rows):
    for i,im in enumerate(I): ImageDraw.Draw(im).text((5,3),'%s wall %.2f  %.2f s'%(g,D,ts[i]),fill=(255,240,90),font=V.font(13),stroke_width=2,stroke_fill=(0,0,0)); o.paste(im,(i*(W+3),j*(H+3)))
o=o.resize((o.width*2//3,o.height*2//3),Image.LANCZOS); o.save('img/wrl.png'); print(o.size)
