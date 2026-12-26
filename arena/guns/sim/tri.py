"""tri.py GUN SCENE T0 T1 N out : old (top), before fix (middle), now (bottom) at the same moments"""
import sys,json,numpy as np
from PIL import Image,ImageDraw
import subprocess,os
g,sc,a,b,n,out=sys.argv[1],sys.argv[2],sys.argv[3],sys.argv[4],int(sys.argv[5]),sys.argv[6]; rows=[]
ps=[subprocess.Popen(['python3','view.py','range','runs/%s/%s_%s.json'%(t,g,sc),'img/_tri_%s_%s.png'%(g,t),a,b,str(n),str(n)]) for t in('base','pre','new')]
[p.wait() for p in ps]
im=[Image.open('img/_tri_%s_%s.png'%(g,t)) for t in('base','pre','new')]; W=max(i.width for i in im); H=sum(i.height for i in im); o=Image.new('RGB',(W,H)); y=0
for t,i in zip(('OLD','BEFORE FIX','NOW'),im): ImageDraw.Draw(i).text((60,4),t,fill=(255,120,120)); o.paste(i,(0,y)); y+=i.height
o.save(out); print(o.size)
