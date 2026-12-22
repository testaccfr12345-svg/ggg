"""crossview.py OUT : every crosshair style at rest and in full auto, drawn from the real frames of the module, on a real photo of the game"""
import json,sys,subprocess,os,numpy as np,suite,view as V
from PIL import Image,ImageDraw,ImageChops
from concurrent.futures import ThreadPoolExecutor
P='''local player = game.Players.LocalPlayer local g = player.PlayerGui:FindFirstChild("Crosshair") local C = require(game:GetService("ReplicatedStorage").Crosshair) local STY = %d local out = {}
local function walk(o, x, y, w, h, clip) for _, c in o:GetChildren() do if c.ClassName == "Frame" and c.Visible ~= false then
 local s, p, a = c.Size or UDim2.new(), c.Position or UDim2.new(), c.AnchorPoint or Vector2.new(0, 0) local cw, ch = s.X.Scale * w + s.X.Offset, s.Y.Scale * h + s.Y.Offset
 local cx, cy = x + p.X.Scale * w + p.X.Offset - a.X * cw, y + p.Y.Scale * h + p.Y.Offset - a.Y * ch
 local round, stroke = 0, nil for _, d in c:GetChildren() do if d.ClassName == "UICorner" then round = 1 elseif d.ClassName == "UIStroke" then stroke = { d.Thickness, d.Transparency, d.Color.R } end end
 out[#out + 1] = { cx, cy, cw, ch, c.Rotation or 0, c.BackgroundColor3 and c.BackgroundColor3.R or 0, c.BackgroundTransparency or 1, round, stroke or false, clip or false }
 walk(c, cx, cy, cw, ch, c.ClipsDescendants and { cx, cy, cw, ch } or clip) end end end
if g and g.Enabled then walk(g, 0, 0, 896, 414) end return out'''
def dump(a):
    k,st=a; g=suite.GUNS[k]; G=suite.REPO+'/guns'; b='runs/cv_%s%d'%(k,st); ev=[[0.1,'equip',g['tool']]]+([[2.0,'fire_down'],[2.7,'fire_up']] if k!='R870' else [[2.6,'fire_down'],[2.65,'fire_up']])
    sc=dict(name='cv',gun=k,fps=60,dur=3.0,probe=P%st,events=ev,scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',G+'/'+g['script']],modules={x:G+'/%s.lua'%x for x in('GunConfig','GunMotion','R870_AnimData','GunFx')}); open(b+'.sc','w').write(json.dumps(sc))
    r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=55); d=json.load(open(b+'.json')); print(r.stdout[:200]) if 'PROBE' in r.stdout else 0; f=lambda t:min(d['frames'],key=lambda q:abs(q['t']-t)); return f(1.95).get('probe'),f(2.68).get('probe'),[l for l in d['logs'] if l[1]=='error'][:1]
def draw(img,fr,S,cx,cy):
    """S = picture pixels per screen pixel; the middle of the screen goes to cx, cy"""
    Q=3; big=img.convert('RGB').resize((img.width*Q,img.height*Q),Image.BICUBIC); s=S*Q; T=lambda x,y:((x-448)*s+cx*Q,(y-207)*s+cy*Q)
    for x,y,w,h,rot,c,tr,rd,st,clip in fr or []:
        m=Image.new('L',big.size,0); D=ImageDraw.Draw(m); col=(int(c*255),)*3
        if tr<.99 and w>0 and h>0:
            a=int(255*(1-tr)); (x0,y0),(x1,y1)=T(x,y),T(x+w,y+h)
            if rot: 
                u=np.radians(rot); mx,my=(x0+x1)/2,(y0+y1)/2; pts=[(mx+dx*np.cos(u)-dy*np.sin(u),my+dx*np.sin(u)+dy*np.cos(u)) for dx,dy in((-w*s/2,-h*s/2),(w*s/2,-h*s/2),(w*s/2,h*s/2),(-w*s/2,h*s/2))]; D.polygon(pts,fill=a)
            elif rd: D.ellipse([x0,y0,x1,y1],fill=a)
            else: D.rectangle([x0,y0,x1-1,y1-1],fill=a)
        if st:
            a=int(255*(1-st[1])); (x0,y0),(x1,y1)=T(x-st[0],y-st[0]),T(x+w+st[0],y+h+st[0]); D.ellipse([x0,y0,x1,y1],fill=a); (x0,y0),(x1,y1)=T(x,y),T(x+w,y+h); D.ellipse([x0,y0,x1,y1],fill=0); col=(int(st[2]*255),)*3
        if clip: k=Image.new('L',big.size,0); ImageDraw.Draw(k).rectangle([*T(clip[0],clip[1]),*T(clip[0]+clip[2],clip[1]+clip[3])],fill=255); m=ImageChops.multiply(m,k)
        big.paste(Image.new('RGB',big.size,col),(0,0),m)
    return big.resize(img.size,Image.LANCZOS)
if __name__=='__main__':
    with ThreadPoolExecutor(2) as ex: R=list(ex.map(dump,[('AKM',1),('R870',1)]))
    print([r[2] for r in R if r[2]] or 'no errors',[len(r[0] or []) for r in R]); bg=Image.open('/tmp/claude-0/s/616169558719/scratchpad/mcp/npcimg/t1_aim_front.png').convert('RGB'); S=3.0; W,H=400,300
    crop=lambda cx,cy:bg.crop((int(cx-W/2/1.25),int(cy-H/2/1.25),int(cx+W/2/1.25),int(cy+H/2/1.25))).resize((W,H),Image.LANCZOS)
    o=Image.new('RGB',((W+6)*3,H)); o.paste(draw(crop(486,150),R[0][0],S,W/2,H/2),(0,0)); o.paste(draw(crop(600,250),R[0][0],S,W/2,H/2),(W+6,0)); o.paste(draw(crop(486,150),R[1][0],S,W/2,H/2),(2*(W+6),0)); o.save(sys.argv[1]); print(o.size)
