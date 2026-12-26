"""holdlab.py: try new gun holds without touching the real scripts. V = {gun: {name: settings}} -> pictures (idle, 1.6 s after the draw)
settings: d = move (studs, view: right, up, back), r = turn (deg: up, left, roll left) around the grip, el = left elbow (view), lh = left hand shift (gun), fov"""
import re,os,json,subprocess,sys,numpy as np
import view as V, suite
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
G=suite.REPO+'/guns/'
LEN=2.157
def once(s,a,b):
    assert s.count(a)==1,(s.count(a),a[:80]); return s.replace(a,b)
def v3(p): return 'Vector3.new(%s)'%', '.join('%.4f'%x for x in p)
def patch(k,o):
    if not o: return open(G+suite.GUNS[k]['script']).read(),open(G+'GunConfig.lua').read()
    f=suite.GUNS[k]['script']; s=open(G+f).read(); cfg=open(G+'GunConfig.lua').read(); d=o.get('d',(0,0,0)); r=o.get('r',(0,0,0)); el=o.get('el'); lh=o.get('lh',(0,0,0))
    X='CFrame.new(PIVOT) * CFrame.Angles(math.rad(%.3f), math.rad(%.3f), math.rad(%.3f)) * CFrame.new(-PIVOT0)'%tuple(r)
    if k in('AKM','R870'):
        s=once(s,'local PIVOT = V3(0.42, -0.72, -0.5)','local PIVOT0 = V3(0.42, -0.72, -0.5)\nlocal PIVOT = PIVOT0 + %s'%v3(d))
    if k=='AKM':
        s=once(s,'local TILT = CFrame.new(ROLLP)','local TILT = %s * CFrame.new(ROLLP)'%X)
        m=re.search(r'local L_ARM = (CFrame\.new\([^)]*\))[^\n]*\n',s)
        s=s[:m.start()]+'local L_ARM = %s\n'%m.group(1)+('''do
	local G = TILT * HOLD * GC0
	local h = G * (L_ARM * V3(0, L_HALF, 0) + %s)
	local dir = (h - %s).Unit
	local x = G:VectorToWorldSpace(L_ARM.RightVector)
	x = (x - dir * x:Dot(dir)).Unit
	L_ARM = G:Inverse() * (CFrame.fromMatrix(h - dir * L_HALF, x, dir) * CFrame.Angles(0, math.rad(%.2f), 0))
end
'''%(v3(lh),v3(el),o.get('tw',0)) if el else '')+s[m.end():]
        if el: s=once(s,'L_SHOULDER, R_SHOULDER = V3(-0.219, -1.403, -0.272)','L_SHOULDER, R_SHOULDER = %s'%v3(el))
    if k=='R870':
        s=once(s,'local GUN_REST = CFrame.new(0.29, -0.5401, -0.36, -0.00455, 0.00833, -0.04351, 0.99901)','local GUN_REST = %s * CFrame.new(0.29, -0.5401, -0.36, -0.00455, 0.00833, -0.04351, 0.99901)'%X)
        if el: s=once(s,'	SH_HI = TILT * HOLD * GUN_C0 * (restArm.Position - restArm.UpVector * L_HALF)\n','	SH_HI = %s\n'%v3(el))
    if k in('USP','USPSD','DEAGLE','GOLD'):
        blk=1 if k in('DEAGLE','GOLD') else 0; m=list(re.finditer(r'HipCF = CFrame\.new\(([^)]*)\)',cfg))[blk]; c=[float(x) for x in m.group(1).split(',')]
        P=np.array(c[:3]); R=np.array(c[3:]).reshape(3,3); a,b,g=np.radians(r); cx,sx,cy,sy,cz,sz=np.cos(a),np.sin(a),np.cos(b),np.sin(b),np.cos(g),np.sin(g)
        Rx=np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]]); Ry=np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]]); Rz=np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]]); R2=Rx@Ry@Rz@R; P2=P+np.array(d)
        cfg=cfg[:m.start()]+'HipCF = CFrame.new(%s)'%', '.join('%.4f'%x for x in list(P2)+list(R2.ravel()))+cfg[m.end():]
        for nm,key,hs in(('RightArmCF','re','rh'),('LeftArmCF','el','lh')):
            if not o.get(key): continue
            m=list(re.finditer(nm+r' = CFrame\.new\(([^)]*)\)',cfg))[blk]; q=[float(x) for x in m.group(1).split(',')]; p0=np.array(q[:3]); r0=np.array(q[3:]).reshape(3,3); H=LEN/2 if np.linalg.norm(p0+r0[:,1]*LEN/2)<np.linalg.norm(p0-r0[:,1]*LEN/2) else -LEN/2
            hand=p0+r0[:,1]*H+np.array(o.get(hs,(0,0,0))); hv=P2+R2@hand; e=np.array(o[key]); dr=hv-e; dr/=np.linalg.norm(dr); y=dr*np.sign(H); x=R2@r0[:,0]; x=x-y*(x@y); x/=np.linalg.norm(x); tw=np.radians(o.get(key+'t',0)); z=np.cross(x,y); x=x*np.cos(tw)+z*np.sin(tw); z=np.cross(x,y); A=np.column_stack([x,y,z]); c=hv-y*H; pg=R2.T@(c-P2); rg=R2.T@A
            o=dict(o); o[nm]=[float(v) for v in list(pg)+list(rg.ravel())]
        for nm in('RightArmCF','LeftArmCF'):
            if o.get(nm):
                m=list(re.finditer(nm+r' = CFrame\.new\(([^)]*)\)',cfg))[blk]; cfg=cfg[:m.start()]+nm+' = CFrame.new(%s)'%', '.join('%.4f'%x for x in o[nm])+cfg[m.end():]
        if o.get('scale'): m=list(re.finditer(r'\n\t\tScale = [\d.]+',cfg))[blk]; cfg=cfg[:m.start()]+'\n\t\tScale = %.3f'%o['scale']+cfg[m.end():]
    if k=='UZI':
        for n,val in o.get('tune',{}).items(): s=re.sub(r'(\n\t%s = )Vector3\.new\([^)]*\)'%n,lambda m:m.group(1)+v3(val),s,1)
    for a,b in o.get('sub',[]): s=once(s,a,b)
    return s,cfg
def run(k,name,o,ev=None,dur=1.9,tag='h'):
    D='runs/hold_%s_%s'%(k,re.sub(r'\W','',name)); os.makedirs(D,exist_ok=True); s,cfg=patch(k,o); g=suite.GUNS[k]; open(D+'/'+g['script'],'w').write(s); open(D+'/GunConfig.lua','w').write(cfg)
    sc=dict(name=tag,gun=k,fps=60,dur=dur,events=ev or [[0.1,'equip',g['tool']]],ground=True,scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',os.path.abspath(D+'/'+g['script'])],modules={'GunConfig':os.path.abspath(D+'/GunConfig.lua'),'GunMotion':G+'GunMotion.lua','GunFx':G+'GunFx.lua','R870_AnimData':G+'R870_AnimData.lua'}); b=D+'/'+tag; open(b+'.sc','w').write(json.dumps(sc)); r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=55); d=json.load(open(b+'.json')); os.remove(b+'.json'); E=[l for l in d['logs'] if l[1]=='error']
    if E: print('ERR',k,name,E[0][2][:300])
    return d
def hud(im,name,fire=True):
    im=im.convert('RGB'); D=ImageDraw.Draw(im,'RGBA'); W,H=im.size
    if fire: D.ellipse([W*.69,H*.64,W*.77,H*.64+W*.08],outline=(255,255,255,120),width=2)
    D.text((8,5),name,fill=(255,220,80),font=V.font(max(13,W//32))); return im
def sheet(todo,out,W=560,cols=3,t=1.85,fire=True,crop=None):
    def one(a):
        k,n,o=a; d=run(k,n,o); fr=min(d['frames'],key=lambda f:abs(f['t']-t)); w=int(W/(crop[2]-crop[0])) if crop else W; im=V.render(d,fr,w,int(w*414/896)); im=hud(im,'' if crop else '%s %s'%(k,n),fire)
        if crop: im=im.crop((int(crop[0]*im.width),int(crop[1]*im.height),int(crop[0]*im.width)+W,int(crop[3]*im.height))); ImageDraw.Draw(im).text((8,5),'%s %s'%(k,n),fill=(255,220,80),font=V.font(max(13,W//28)))
        return im
    with ThreadPoolExecutor(4) as ex: I=list(ex.map(one,todo))
    h=I[0].height; o=Image.new('RGB',(W*cols,h*((len(I)+cols-1)//cols)),(20,20,24))
    for i,im in enumerate(I): o.paste(im,((i%cols)*W,(i//cols)*h))
    o.save(out); print(o.size)
if __name__=='__main__':
    exec(open(sys.argv[1]).read())
