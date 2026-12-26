import json,subprocess,numpy as np,sys
S='/tmp/claude-0/s/616169558719/scratchpad/';W=S+'map/v2w/';R=json.load(open(W+'rig.json'));d=np.load(W+'ref.npz',allow_pickle=True)
UNIT=100.;lo,hi=np.array(R['min']),np.array(R['max']);mid=(lo+hi)/2;loc=lambda p:np.array([-p[0],p[2],p[1]])
c=loc(mid);sz=hi-lo;L=[f"local mesh=MAKE('MeshPart',{{Name='Handle',Size=Vector3.new({sz[0]*UNIT},{sz[2]*UNIT},{sz[1]*UNIT})}},rig)",f"local root=MAKE('Bone',{{Name='Root',CFrame=CFrame.new({-c[0]*UNIT},{-c[1]*UNIT},{-c[2]*UNIT})*CFrame.Angles(.3,.2,-.5)}},mesh)"]
for k,p in R['bones'].items():
    q=loc(p)*UNIT;L.append(f"MAKE('Bone',{{Name='{k}',CFrame=CFrame.Angles(.3,.2,-.5):Inverse()*CFrame.new({q[0]},{q[1]},{q[2]})*CFrame.Angles(-1.2,.4,.7)}},root)")
LOOK=len(sys.argv)>1 and sys.argv[1]=='look';FPS=60
drv='''
local RS=game:GetService('ReplicatedStorage');script=MAKE('LocalScript',{Name='HorizonMap'},nil);local rig=MAKE('Model',{Name='MapRig'},script)
'''+'\n'.join(L)+'''
local P=game:GetService('Players');local me=MAKE('Player',{Name='Me',UserId=1,DisplayName='Me'},P);P.LocalPlayer=me
local pg=MAKE('PlayerGui',{Name='PlayerGui'},me);local function person(pl,x,z) local ch=MAKE('Model',{Name=pl.Name},workspace);local hu=MAKE('Humanoid',{Health=100,State=1},ch);MAKE('Part',{Name='Head',CFrame=CFrame.new(x,5,z)},ch).Position=Vector3.new(x,5,z);local r=MAKE('Part',{Name='HumanoidRootPart',CFrame=CFrame.new(x,3,z),Position=Vector3.new(x,3,z),AssemblyLinearVelocity=Vector3.new(0,0,0)},ch);MAKE('BodyColors',{LeftArmColor3={1,.8,.6},RightArmColor3={1,.8,.6}},ch);pl.Character=ch;return ch,hu end
local ch,hu=person(me,10,20);local cam=MAKE('Camera',{Name='Camera',FieldOfView=70,CameraSubject=hu,CFrame=CFrame.new(10,5,20)*CFrame.Angles(0,.8,0)*CFrame.Angles(-.2,0,0)},workspace);cam.Focus=cam.CFrame;workspace.CurrentCamera=cam
local pal=MAKE('Player',{Name='Pal',UserId=2,DisplayName='Milo'},P);person(pal,300,-200)
local foe=MAKE('Player',{Name='Foe',UserId=99,DisplayName='Stranger'},P);person(foe,0,0)
local kits=MAKE('Folder',{Name='ToolViewModels'},RS);local kit=MAKE('Model',{Name='TorchHoldAnim1'},kits)
for _,n in ipairs({'Left Arm','Right Arm'}) do local a=MAKE('Part',{Name=n,Size=Vector3.new(.55,4.4,.55)},kit);MAKE('SpecialMesh',{Scale=Vector3.new(1,1,1),Offset=Vector3.new(0,0,0)},a) end
workspace.BulkMoveTo=function(_,ps,cs) for i,q in ipairs(ps) do q.CFrame=cs[i] end end
local u=game:GetService('UserInputService');u.TouchEnabled=true;u.KeyboardEnabled=false
'''+('''
local lm=MAKE('ModuleScript',{Name='ViewModelLook'},RS);require=function() return LOOKMOD end
local armor=MAKE('Folder',{Name='Armor'},ch);local ap=MAKE('Part',{Name='Sleeve',Size=Vector3.new(1.1,.9,1.1)},armor);ap:SetAttribute('Limb','Right Arm');ap:SetAttribute('Offset',CFrame.new(0,-.5,0))
''' if LOOK else '')+'''
MAIN()
local cfg;local function out(tag,cf) local p=cf.p;io_line(tag..' '..p.X..' '..p.Y..' '..p.Z..' '..table.concat(cf.r,' ')) end
io_line=print
local tool=MAKE('Tool',{Name='Map'},nil);MAKE('Part',{Name='Handle'},tool)
local btn=pg:FindFirstChild('HorizonMapButton'):FindFirstChild('Map');local dt=1/FPSV
STEP(dt);assert(not btn.Visible,'hidden without map')
tool.Parent=ch
local vis
for f=1,math.floor(5.6*FPSV+.5) do
  CLOCK+=dt;STEP(dt)
  local t=f*dt
  if f==1 then assert(btn.Visible,'button shows');assert(btn:FindFirstChild('Label').Text=='Open') assert(tool:FindFirstChild('Handle').LocalTransparencyModifier==1) end
  if math.abs(t-.55)<dt/2-1e-9 then btn.Activated:Fire() end
  if math.abs(t-3.85)<dt/2-1e-9 then assert(btn:FindFirstChild('Label').Text=='Close');btn.Activated:Fire() end
  local v=cam:FindFirstChild('HorizonMapView');local m=v:FindFirstChild('Handle')
  if f==1 then for _,b in ipairs(m:GetDescendants()) do if b.ClassName=='Bone' then out('rest:'..b.Name,b.CFrame) end end out('cam',cam.CFrame) print('size '..m.Size.X..' '..m.Size.Y..' '..m.Size.Z..' '..tostring(m.TextureID)) end
  print('f '..t);out('part',m.CFrame);out('R',v:FindFirstChild('Right Arm').CFrame);out('L',v:FindFirstChild('Left Arm').CFrame)
  local sl=v:FindFirstChild('Sleeve');if sl then out('sleeve',sl.CFrame) end
  for _,b in ipairs(m:GetDescendants()) do if b.ClassName=='Bone' and b.Name~='Root' then out('b:'..b.Name,b.Transform) end end
  for _,x in ipairs(v:GetChildren()) do if x.Name=='Mark' then local g=x:GetChildren()[1];local l=g:FindFirstChildOfClass('TextLabel');out('mark:'..l.Text,x.CFrame);print('ang '..l.Text..' '..g:FindFirstChildOfClass('ImageLabel').Rotation..' '..l.TextTransparency) end end
end

local function gone() return cam:FindFirstChild('HorizonMapView')==nil end
local function gap() local v=cam:FindFirstChild('HorizonMapView');if not v then return -1 end local h=v:FindFirstChild('Handle');local a,b=h:FindFirstChild('RS',true),h:FindFirstChild('LS',true) return (a.Transform.p-b.Transform.p).Magnitude end
local function away(tag) local n=0;tool.Parent=nil;while not gone() and n<400 do STEP(dt);n+=1;assert(not btn.Visible,'button hidden while leaving') end;print('LOGIC put away '..tag..' takes '..n/FPSV..' s') return n end
local fist=MAKE('Model',{Name='Fists'},cam);local fa=MAKE('Part',{Name='Right Arm',CFrame=cam.CFrame*CFrame.new(0,-.3,-.6)},fist);local home=fa.CFrame
local function fists() local r=cam.CFrame:Inverse()*fa.CFrame;fa.CFrame=home return r.p end
local n=away('closed');assert(n<=20)
local q=fists();print('LOGIC hands start at '..q.X..' '..q.Y..' '..q.Z);for i=1,60 do STEP(dt);if i==10 or i==60 then q=fists();print('LOGIC hands after '..i..' '..q.X..' '..q.Y..' '..q.Z) else fists() end end
tool.Parent=ch;for i=1,60 do STEP(dt);fists() end;btn.Activated:Fire();for i=1,120 do STEP(dt);fists() end;assert(btn:FindFirstChild('Label').Text=='Close');n=away('open');assert(n>40 and n<75)
for _,k in ipairs({6,14,24,40,60}) do tool.Parent=ch;for i=1,60 do STEP(dt);fists() end;btn.Activated:Fire();for i=1,k do STEP(dt);fists() end;away('while opening '..k) end
tool.Parent=ch;for i=1,60 do STEP(dt);fists() end;btn.Activated:Fire();for i=1,20 do STEP(dt);fists() end;tool.Parent=nil;for i=1,5 do STEP(dt);fists() end;tool.Parent=ch;for i=1,120 do STEP(dt);fists() end;assert(btn.Visible and btn:FindFirstChild('Label').Text=='Open','back in hand closed')
fist:Destroy()
local function tip() local h=cam:FindFirstChild('HorizonMapView'):FindFirstChild('Handle');return (cam.CFrame:Inverse()*(h.CFrame*h:FindFirstChild('Root').CFrame*h:FindFirstChild('T14',true).CFrame*h:FindFirstChild('T14',true).Transform)).p end
local function shake(tag) for i=1,300 do STEP(dt) end local p,w,jit,big=tip(),nil,0,0;for i=1,300 do local e=1/60*(.55+.9*math.random());STEP(e);local z=tip();local v=z-p;if w then jit=math.max(jit,(v-w).Magnitude) end;big=math.max(big,v.Magnitude);w=v;p=z end;print('LOGIC tooth '..tag..' standing still: biggest step '..big*4 ..' biggest shake '..jit*4)
 local keep=cam.CFrame;local a=tip();local m=0;for i=1,20 do cam.CFrame=cam.CFrame*CFrame.Angles(0,-3*dt,0);cam.Focus=cam.CFrame;STEP(dt);m=math.max(m,(tip()-a).Magnitude) end;local w2,p2,j2=nil,tip(),0;for i=1,120 do STEP(dt);local z=tip();local v=z-p2;m=math.max(m,(z-a).Magnitude);if w2 then j2=math.max(j2,(v-w2).Magnitude) end;w2=v;p2=z end;print('LOGIC tooth '..tag..' after a turn: swings '..m*4 ..' studs, roughest step change '..j2*4);cam.CFrame=keep;cam.Focus=keep end
if SHAKE then shake('closed');btn.Activated:Fire();shake('open');btn.Activated:Fire();for i=1,120 do STEP(dt) end end
tool.Parent=nil;for i=1,60 do STEP(dt) end;assert(not btn.Visible);assert(cam:FindFirstChild('HorizonMapView')==nil)
tool.Parent=ch;STEP(dt);STEP(dt);assert(btn:FindFirstChild('Label').Text=='Open')
btn.Activated:Fire();btn.Activated:Fire();btn.Activated:Fire();for i=1,30 do STEP(dt) end;btn.Activated:Fire();for i=1,300 do STEP(dt) end;assert(btn:FindFirstChild('Label').Text=='Open')
hu.State=Enum.HumanoidStateType.Swimming;STEP(dt);assert(not btn.Visible);hu.State=1;CLOCK+=1;STEP(dt);assert(btn.Visible)
hu.Health=0;STEP(dt);assert(not btn.Visible);local ch2,hu2=person(me,50,60);cam.CameraSubject=hu2;tool.Parent=ch2;ch:Destroy();STEP(dt);assert(btn.Visible)
local function snap() local r={} for _,b in ipairs(cam:FindFirstChild('HorizonMapView'):FindFirstChild('Handle'):GetDescendants()) do if b.ClassName=='Bone' and b.Name:sub(1,1)=='S' then local t=b.Transform r[b.Name]={t.p.X,t.p.Y,t.p.Z,table.unpack(t.r)} end end return r end
local function far(a,b) local m=0 for k,v in pairs(a) do for i,x in ipairs(v) do m=math.max(m,math.abs(x-b[k][i])) end end return m end
for i=1,60 do STEP(dt) end;local shut=snap();btn.Activated:Fire();for i=1,200 do STEP(dt) end;local open=snap();tool.Parent=nil;for i=1,90 do STEP(dt) end;tool.Parent=ch2;STEP(dt);local again=snap()
print('LOGIC open vs closed '..far(shut,open)..' | put away open, take out again vs closed '..far(shut,again))
btn.Activated:Fire();for i=1,200 do STEP(dt) end;btn.Activated:Fire();for i=1,400 do STEP(dt) end;print('LOGIC opened and closed again vs closed '..far(shut,snap()))
local worst=0;for i,fps in ipairs({15,24,120,240}) do for j=1,60 do STEP(1/fps) end btn.Activated:Fire() for j=1,fps*2 do STEP(1/fps) local q=cam:FindFirstChild('HorizonMapView'):FindFirstChild('Handle');local h=q:FindFirstChild('T0',true);local a,b=h.Transform.p,q:FindFirstChild('T14',true).Transform.p;worst=math.max(worst,a.Magnitude,b.Magnitude) end end
print('LOGIC cord biggest move at 15-240 fps '..worst)
for j=1,300 do STEP(dt) end
print('LOGIC OK')
local t0=realclock();for i=1,600 do STEP(1/60) end;local a=realclock()-t0;btn.Activated:Fire();t0=realclock();for i=1,84 do STEP(1/60) end;print('ms/frame hold '..a/600*1000 ..' opening '..(realclock()-t0)/84*1000)
'''
src=open('/home/user/ggg/the-horizon/roblox/HorizonMap.client.lua').read()
if '--spots' in sys.argv:src=src.replace('Spots = {}','Spots = { { World = Vector2.new(-500, -500), Map = Vector2.new(0.2, 0.2) }, { World = Vector2.new(500, 500), Map = Vector2.new(0.8, 0.739) } }')
look=open(S+'vm/ViewModelLook.lua').read()
J=[x[2:] for x in sys.argv if x.startswith('j=')]
if J:
    q='anim.j = anim.j < 0.3 and math.random() < 0.5 and 0.34 or 0.14 + 0.09 * math.random()';assert src.count(q)==1;src=src.replace(q,'anim.j = '+J[0])

full='realclock=os.clock\n'+open(W+'mock.lua').read()+f'\nFPSV={FPS}\nSHAKE=true\nLOOKMOD=(function()\n{look}\nend)()\nlocal function MAIN()\n{src}\nend\n'+drv
open(W+'run%d.lua'%__import__('os').getpid(),'w').write(full);r=subprocess.run([S+'luau/luau',W+'run%d.lua'%__import__('os').getpid()],capture_output=True,text=True,timeout=55)
if r.returncode or r.stderr:print(r.stderr[:1500],r.stdout[-600:]);sys.exit(1)
fr=[];rest={};cam=None
def M4(v):m=np.eye(4);v=list(map(float,v));m[:3,3]=v[:3];m[:3,:3]=np.array(v[3:]).reshape(3,3);return m
for l in r.stdout.splitlines():
    p=l.split(' ')
    if p[0].startswith('rest:'):rest[p[0][5:]]=M4(p[1:])
    elif p[0]=='cam':cam=M4(p[1:])
    elif p[0]=='f':fr.append({'t':float(p[1])})
    elif p[0] in('part','R','L','sleeve') or p[0][:2]=='b:' :fr[-1][p[0]]=M4(p[1:])
    elif p[0][:5]=='mark:':fr[-1][p[0]]=M4(p[-12:])
    elif p[0] in('size','LOGIC','ms/frame','ang'):
        if p[0]!='ang' or len(fr)in(100,): print(l)
print('frames',len(fr));K=.25
for n in rest:
    if n!='Root':rest[n]=rest['Root']@rest[n]
V=d['V'];WT=d['WT'].copy();ix=d['idx'];BN=[str(x) for x in d['names']]
for r_ in range(len(V)):
    k=np.argsort(-WT[r_])[4:];WT[r_,k]=0
WT/=WT.sum(1,keepdims=True)
Vl=np.array([(loc(v)-c)*K for v in V]);G2B=np.array([[1,0,0,0],[0,0,-1,0],[0,1,0,0],[0,0,0,1.]]);ci=np.linalg.inv(cam);B2G=np.linalg.inv(G2B)
cord=np.array([sum(WT[i][26:])>.5 for i in range(len(V))]);res=[]
def skin(f):
    A=np.array([f['part']@rest[b]@f['b:'+b]@np.linalg.inv(rest[b]) for b in BN]);v=np.einsum('vb,bij,vj->vi',WT[ix],A[:,:3,:],np.c_[Vl[ix],np.ones(len(ix))]);v=(ci[:3,:3]@v.T).T+ci[:3,3];return (G2B[:3,:3]@v.T).T/K
def refv(i):return np.einsum('vb,bij,vj->vi',d['WT'][ix],d['bm'][i][:,:3,:],np.c_[V[ix],np.ones(len(ix))])
if not LOOK:
    E=[];Ec=[];Ea=[];Er=[]
    for f in fr:
        i=int(round(f['t']*60))-1
        if f['t']<.46 or i>=len(d['bm']) or abs(i+1-f['t']*60)>.01:continue
        e=np.linalg.norm(skin(f)-refv(i),axis=1);cc=cord[ix];E.append((e[~cc].max(),f['t']));Ec.append((e[cc].max() if cc.any() else 0,f['t']))
        for s,key in(('R','R'),('L','L')):
            a=ci@f[s];a=a.copy();a[:3,3]/=K;b=B2G@d[key][i];h=np.array([0,-2.2,0,1]);Ea.append((np.linalg.norm((a@h-b@h)[:3]),f['t'],s));Er.append((np.degrees(np.arccos(np.clip((np.trace(a[:3,:3].T@b[:3,:3])-1)/2,-1,1))),f['t'],s))
    print('map worst (studs of a 2.9 stud map)',max(E),'mean',np.mean([x[0] for x in E]));print('cord worst',max(Ec));print('hand worst',max(Ea),'arm turn worst deg',max(Er))
import pickle;pickle.dump((fr,rest,cam),open(W+('g_look.pkl' if LOOK else 'g'+(J[0] if J else '')+'.pkl'),'wb'))
if not LOOK:
    print('worst times map',[(round(float(a),3),round(b,2)) for a,b in sorted(E,reverse=True)[:6]],'cord',[(round(float(a),3),round(b,2)) for a,b in sorted(Ec,reverse=True)[:6]],'hand',[(round(float(a),3),round(b,2),c) for a,b,c in sorted(Ea,reverse=True)[:6]])
