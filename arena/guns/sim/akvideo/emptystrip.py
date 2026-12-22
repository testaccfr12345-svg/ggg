"""emptystrip.py DIR OUT : the empty reload (magazine shot empty first), 20 pictures; prints errors and the moments of the sounds"""
import sys; D,OUT=sys.argv[1],sys.argv[2]
import suite,view as V,json,subprocess,os,numpy as np
from PIL import Image,ImageDraw
A=suite.REPO; b='runs/emn'; ev=[[.1,'equip','AKM'],[1.3,'fire_down'],[5.2,'fire_up']]
sc=dict(name='emn',gun='AKM',fps=60,dur=9.5,ground=True,floorY=-3,events=ev,scripts=[A+'/player/PlayerController.client.lua',A+'/player/AKM_Fists.client.lua',D+'/AKClient.client.lua'],modules={x:A+'/guns/%s.lua'%x for x in('GunConfig','GunMotion','R870_AnimData','GunFx')})
json.dump(sc,open(b+'.sc','w')); subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=50); a=json.load(open(b+'.json'))
print('errors',[l[2][:200] for l in a['logs'] if l[1]=='error']); o1=next(l[0] for l in a['logs'] if l[1]=='sound' and '79353004725229' in l[2]); t0=o1-.59/1.15; print('sounds after the start:',[(round(l[0]-t0,2),l[2][-6:]) for l in a['logs'] if l[1]=='sound' and l[0]>t0-.05])
TA=[.9,1.2,1.35,1.4,1.5,1.56,1.6,1.64,1.68,1.74,1.8,1.88,1.96,2.02,2.08,2.16,2.24,2.32,2.42,2.6]; W=390;H=180; o=Image.new('RGB',((W+3)*5,(H+3)*4))
for i,t in enumerate(TA): im=V.render(a,min(a['frames'],key=lambda f:abs(f['t']-t0-t)),W,H).convert('RGB'); ImageDraw.Draw(im).text((5,H-20),'empty %.2f'%t,fill=(255,235,90),font=V.font(15)); o.paste(im,((i%5)*(W+3),(i//5)*(H+3)))
o.save(OUT,quality=88); print(o.size)
