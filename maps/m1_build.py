"""m1_build.py OUT.lua IDS.json : writes the Luau that builds Map_M1 (mission 1, the alley in the rain) out of maps/m1/layout.json. First version: flat walls with the old kit's windows, doors and props; the detailed house fronts replace them later"""
import json,sys,os
H=os.path.dirname(os.path.abspath(__file__))
L=json.load(open(H+'/m1/layout.json')); IDS=json.load(open(sys.argv[2]))
o=[]; w=o.append
TH=os.path.exists(H+'/m1/thing_ids.json') and 'nothings' not in sys.argv # finished street models: no stand-ins
KEEP=('concrete_road_barrier_02','Barrel_02','barrel_stove','plastic_crate_02','utility_box_02','metal_tool_chest')
D={'-Z':(0,0,-1),'+Z':(0,0,1),'-X':(-1,0,0),'+X':(1,0,0)}
DIM=float(os.environ.get('DIM','0.1')) # the plan's lamp numbers are for another engine
def n(v): return ('%.3f'%v).rstrip('0').rstrip('.') if isinstance(v,float) else str(v)
def V(*a): return 'V(%s)'%','.join(n(float(x)) for x in a)
def RGB(c): return 'C(%s)'%','.join(str(int(x)) for x in c)
LOOK={'AsphaltWet':('M.Asphalt','M1_AsphaltWet',(255,255,255)),'SlabWet':('M.Concrete','M1_SlabWet',(255,255,255)),'ConcreteWet':('M.Concrete','M1_ConcreteWet',(255,255,255)),'ConcreteDry':('M.Concrete','M1_ConcreteDry',(255,255,255)),'BrickSoot':('M.Brick','M1_BrickSoot',(255,255,255)),'BrickGrey':('M.Brick','M1_BrickGrey',(255,255,255)),'Plaster':('M.Concrete','M1_Plaster',(255,255,255)),'Trim':('M.Concrete','M1_ConcreteWet',(200,204,208))}
def box(x0,x1,y0,y1,z0,z1,look,folder,name,opts=''):
    m,v,c=LOOK[look]
    w('B(%s,%s,%s,%s,"%s",%s,"%s"%s)'%(V(x1-x0,y1-y0,z1-z0),V((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),RGB(c),m,v,folder,name,','+opts if opts else ''))
# ground, stairs, platforms
for b in L['blocks']: box(b['x0'],b['x1'],b['y0'],b['y1'],b['z0'],b['z1'],b['look'],'F.Ground',b['name'])
for s in L['stairs']:
    d=(s['zHigh']-s['zLow'])/s['steps']; h=(s['y1']-s['y0'])/s['steps']
    for i in range(s['steps']):
        a=s['zLow']+d*i; b=s['zHigh']; box(s['x0'],s['x1'],s['y0']+h*i,s['y0']+h*(i+1),min(a,b),max(a,b),'ConcreteWet','F.Ground','Step','{CanCollide=false,CanQuery=false}')
    zc=(s['zLow']+s['zHigh'])/2; ln=abs(s['zHigh']-s['zLow'])
    w('wedge(%s,CF(%s)%s)'%(V(s['x1']-s['x0'],s['y1']-s['y0'],ln),','.join(map(n,[(s['x0']+s['x1'])/2,(s['y0']+s['y1'])/2,zc])),'' if s['zHigh']>s['zLow'] else '*CFrame.Angles(0,math.pi,0)'))
# houses: the walls carry bullets, eyes and feet
BR={'R1':'Plaster','FarA':'Plaster','FarC':'Plaster','R2':'BrickGrey','L2':'BrickGrey','L2s':'BrickGrey','L2n':'BrickGrey','W':'BrickGrey','East':'BrickGrey'}
TOPS={}
for c in L['colliders']:
    k,x0,x1,y0,y1,z0,z1,m=c[:8]
    if k in('Platform','Balcony','Parapet','Bridge'): continue
    look='ConcreteDry' if m=='Concrete' else BR.get(k,'BrickGrey' if k.startswith('Lock') else 'BrickSoot')
    shop=k.startswith('Shop') or k in('LockSideR','LockSideL','LockTop')
    if shop: box(x0,x1,y0,y1,z0,z1,look,'F.Buildings',k); continue
    w('house(%s,%s,%s,"%s")'%(V(x1-x0,y1-y0,z1-z0),V((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),LOOK[look][0],k))
    if k in('LockFrontR','LockFrontL','LockOver'): box(x0,x1,y0,min(y1,12),z0+.45,z1,look,'F.Buildings','In'+k,'{CanCollide=false,CanQuery=false}')
    if k in('MarcoWallR','MarcoWallM','MarcoOver'): box(x0,x1,y0,min(y1,12),z0,z1-.9,look,'F.Buildings','In'+k,'{CanCollide=false,CanQuery=false}')
for x0,x1,y0,y1,z0,z1,look,k in[(-84,-67,0,19.5,0,40,'BrickGrey','EmbankNear'),(-84,-67,0,19.5,-100,-60,'BrickGrey','EmbankFar'),(63,130,0,12,175,177,'BrickGrey','LotWall'),(130,131,0,12,95,177,'BrickGrey','LotWallE'),(68,130,0,12,94,95,'BrickGrey','LotWallS')]: box(x0,x1,y0,y1,z0,z1,look,'F.Buildings',k)
for a in (() if TH else L['ac']): w('put("ACUnit",onWall(%s,%s),F.Props)'%(V(a['x']+a['nx']*1.1,a['y'],a['z']+a['nz']*1.1),V(a['nx'],0,a['nz'])))
for d in (() if TH else L['dumpsters']): w('put("Dumpster",CF(%s,0,%s)*CFrame.Angles(0,math.rad(%s),0),F.Props)'%(n(d['x']),n(d['z']),d['yaw']))
for e in (() if TH else L['fireEscapes']):
    for h in e['heights']: w('put("FireEscape",onWall(%s,%s),F.Props)'%(V(e['x'],h,e['z']),V(e['nx'],0,e['nz'])))
for x,z,y,t in (() if TH else L['pipes']): w('cyl(%s,%s,0.5,C(58,62,64),M.Metal)'%(V(x,y,z),V(x,t,z)))
for a,b in (() if TH else L['pipesAlong']): w('cyl(%s,%s,0.35,C(58,62,64),M.Metal)'%(V(*a),V(*b)))
for a,b,s in (() if TH else L['cables']): w('cable(%s,%s,%s)'%(V(*a),V(*b),n(float(s))))
for a,b,s in L['laundry']: w('cloths(%s,%s)'%(V(*a),V(*b)) if TH else 'cable(%s,%s,%s) cloths(%s,%s)'%(V(*a),V(*b),n(float(s)),V(*a),V(*b)))
for k,x,z,hx,hz,y,t in L['puddles']: w('puddle(%s,%s,%s)'%(V(x,y+0.02,z),n(float(hx)),n(float(hz))))
for p in L['props']:
  if not TH or p['asset'] in KEEP: w('prop("%s",%s,%s,%s)'%(p['asset'],V(p['x'],p['y'],p['z']),n(float(p['yaw'])),n(float(p['scale']))))
for d in (() if TH else L['details']):
    if isinstance(d[4],str): w('wallthing("%s",%s,%s)'%(d[0],V(*d[1:4]),('nil,"%s"'%d[4][-2:]) if 'lean' in d[4] else V(*D[d[4]])))
    else: w('prop("%s",%s,%s,1)'%(d[0],V(*d[1:4]),n(float(d[4]))))
for t in (() if TH else L['posters']): w('poster([[%s]],%s,%s,%s,%s,%s,%s)'%(t[0].replace(' / ','\n'),V(*t[1:4]),V(*D[t[4]]),n(t[5]),n(t[6]),n(float(t[7])),RGB(t[8])))
for l in L['lamps']:
    if l['id'] in('HL','HR'): continue # Tito's car comes with the mission
    w('lamp("%s","%s",%s,%s,%s,%s,%s,%s,"%s","%s",%d)'%(l['id'],l['kind'],V(*l['pos']),RGB(l['color']),n(float(l['brightness'])*DIM*{'N1':.3,'F1':1,'Y2':.5,'A1':.8}.get(l['id'],1)),n(float(l['range'])),n(float(l['angle'])),V(*l['aim']) if l.get('aim') else 'nil',l['zone'],l['flicker'],l['shadow']))
for q in L['playerwalls']: w('wall(%s)'%','.join(n(float(x)) for x in q[1:7]))
S=open(H+'/lib.lua').read(); P=open(H+'/m1/parts.lua').read()
open(sys.argv[1],'w').write(S+'\nlocal THINGS=%s'%('true' if TH else 'false')+'\nlocal PIC='+'{'+','.join('%s="rbxassetid://%s"'%(k,v) for k,v in IDS.items())+'}\n'+P.replace('--@BUILD@','\n'.join('do %s end'%x if False else x for x in o)))
print(len(o),'calls')
