# plays the whole tutorial in a fake game: python3 test.py
import subprocess
S='/tmp/claude-0/s/616169558719/scratchpad/'
mock=r'''
local clock,Q=0,{} local function later(t,f) table.insert(Q,{t=clock+(t or 0),f=f,n=#Q}) end
local function run(co,...) local ok,e=coroutine.resume(co,...) if not ok then error("ERR "..tostring(e)) end end
local function RUN(sec) local stop=clock+sec while true do local bi for i,q in ipairs(Q) do if q.t<=stop+1e-9 and (not bi or q.t<Q[bi].t) then bi=i end end if not bi then break end local q=table.remove(Q,bi) clock=math.max(clock,q.t) q.f() end clock=stop end
local task={wait=function(t) local co=coroutine.running() later(math.max(t or 0,.016),function() run(co) end) coroutine.yield() end,delay=function(t,f) later(t,function() run(coroutine.create(f)) end) end,spawn=function(f,...) run(coroutine.create(f),...) end}
local os={clock=function() return clock end}
local function Sig() local s={c={}} function s:Connect(f) local c={f=f,on=true} table.insert(self.c,c) function c:Disconnect() c.on=false end return c end function s:Fire(...) for _,c in ipairs(table.clone(self.c)) do if c.on then run(coroutine.create(c.f),...) end end end return s end
local V={} V.__index=function(a,k) if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) elseif k=="Unit" then local m=a.Magnitude assert(m>1e-9,"zero unit") return a*(1/m) elseif k=="Dot" then return function(p,q) return p.X*q.X+p.Y*q.Y+p.Z*q.Z end elseif k=="Cross" then return function(p,q) return Vector3.new(p.Y*q.Z-p.Z*q.Y,p.Z*q.X-p.X*q.Z,p.X*q.Y-p.Y*q.X) end end end
Vector3={new=function(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,T="Vector3"},V) end}
V.__add=function(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end V.__sub=function(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end V.__mul=function(a,k) if type(a)=="number" then a,k=k,a end return Vector3.new(a.X*k,a.Y*k,a.Z*k) end V.__unm=function(a) return a*-1 end
local V2={} Vector2={new=function(x,y) return setmetatable({X=x or 0,Y=y or 0,T="Vector2"},V2) end} V2.__sub=function(a,b) return Vector2.new(a.X-b.X,a.Y-b.Y) end
UDim2={new=function(a,b,c,d) return {xs=a,xo=b,ys=c,yo=d,T="UDim2"} end,fromOffset=function(a,b) return {xs=0,xo=a,ys=0,yo=b,T="UDim2"} end,fromScale=function(a,b) return {xs=a,xo=0,ys=b,yo=0,T="UDim2"} end} UDim={new=function() return {} end}
Color3={new=function() return {} end,fromRGB=function() return {} end} TweenInfo={new=function(t) return {t=t} end} RaycastParams={new=function() return {} end}
CFrame={new=function(p) return {Position=p,T="CFrame"} end,fromMatrix=function(p,x,y,z) for _,q in ipairs({p,x,y,z}) do assert(q.T=="Vector3" and q.X==q.X,"bad cframe") end assert(math.abs(x.Magnitude-1)<.01 and math.abs(z.Magnitude-1)<.01,"axis "..x.Magnitude) return {Position=p,Z=z,T="CFrame"} end}
Enum=setmetatable({},{__index=function(t,k) local e=setmetatable({},{__index=function(_,j) return k.."."..j end}) rawset(t,k,e) return e end})
local I={} local GUIO={Frame=1,TextLabel=1,TextButton=1,ImageLabel=1} local ALL={}
local DEF={Visible=true,Enabled=true,Text="",Transparency=0,ImageTransparency=0,TextTransparency=0,BackgroundTransparency=0}
local M={} function M:GetChildren() return table.clone(self._c) end function M:GetDescendants() local o={} local function go(x) for _,c in ipairs(x._c) do table.insert(o,c) go(c) end end go(self) return o end
function M:FindFirstChild(n,r) for _,c in ipairs(r and self:GetDescendants() or self._c) do if c.Name==n then return c end end end function M:FindFirstChildOfClass(n) for _,c in ipairs(self._c) do if c.ClassName==n then return c end end end
function M:WaitForChild(n,t) local e=clock+(t or 99) while true do local c=self:FindFirstChild(n) if c or clock>=e then return c end task.wait(.1) end end
function M:Destroy() self.Parent=nil end function M:IsDescendantOf(p) local x=self.Parent while x do if x==p then return true end x=x.Parent end return false end
function M:IsA(c) if c==self.ClassName then return true end if c=="GuiObject" then return GUIO[self.ClassName]~=nil end if c=="GuiButton" then return self.ClassName=="TextButton" end if c=="BasePart" then return self.ClassName=="Part" or self.ClassName=="MeshPart" end return false end
function M:GetPropertyChangedSignal(k) self._s[k]=self._s[k] or Sig() return self._s[k] end function M:GetAttribute(k) return self._a[k] end function M:SetAttribute(k,v) self._a[k]=v end
function M:GetBoundingBox() local p=self._c[1] return {Position=p.Position},p.Size end function M:GetPivot() if self.ClassName~="Model" then return {Position=self.Position} end return {Position=self._c[1].Position} end function M:Fire(...) if self.Event then self.Event:Fire(...) end end
I.__index=function(s,k) local v=s._p[k] if v~=nil then return v end if M[k] then return M[k] end if DEF[k]~=nil then return DEF[k] end if k=="AbsoluteSize" then return s.ClassName=="ScreenGui" and Vector2.new(896,414) or Vector2.new(0,0) elseif k=="AbsolutePosition" then return Vector2.new(0,0) end return nil end
I.__newindex=function(s,k,v) if k=="Parent" then local o=s._p.Parent if o then table.remove(o._c,table.find(o._c,s)) end if v then table.insert(v._c,s) end end if type(v)=="number" and v~=v then error("nan "..k) end s._p[k]=v if s._s[k] then s._s[k]:Fire() end end
Instance={new=function(c) local o=setmetatable({_p={},_c={},_s={},_a={},ClassName=c},I) o.Name=c if c=="BindableEvent" or c=="RemoteEvent" then o._p.Event=Sig() o._p.OnClientEvent=o._p.Event end if c=="TextButton" then o._p.Activated=Sig() end if c=="UIShadow" then end return o end}
local function N(c,p,par) local o=Instance.new(c) for k,v in pairs(p) do o[k]=v end o.Parent=par return o end
typeof=function(x) if type(x)=="table" then if x._c then return "Instance" end return x.T or "table" end return type(x) end
workspace=N("Workspace",{},nil) N("Camera",{},workspace) workspace._p.CurrentCamera=workspace._c[1]
local rays=0 function M:Raycast(o,d) rays+=1 local y=math.sin(o.X*.1)*2 return {Position=Vector3.new(o.X,y,o.Z),Normal=Vector3.new(-.2*math.cos(o.X*.1),1,0).Unit} end
local plr=N("Player",{Name="p"},nil) local pg=N("PlayerGui",{Name="PlayerGui"},plr) local ch=N("Model",{Name="p"},workspace) local hrp=N("Part",{Name="HumanoidRootPart",Position=Vector3.new(0,3,0),Size=Vector3.new(2,2,1)},ch) N("Humanoid",{Health=100},ch) plr._p.Character=ch
local RS=N("RS",{},nil) local inv=N("Folder",{Name="Inventory"},RS) local remote=N("RemoteEvent",{Name="Remote"},inv)
local US,GS={TouchEnabled=true},{TouchControlsEnabled=true}
local TS={Create=function(_,o,i,g) for k in pairs(g) do assert(DEF[k]~=nil or o._p[k]~=nil,"tween "..k) end return {Play=function() for k,v in pairs(g) do o[k]=v end end} end}
game={GetService=function(_,n) return ({Players={LocalPlayer=plr,GetPlayerFromCharacter=function(_,m) return m==ch and plr or nil end},TweenService=TS,TextService={GetTextSize=function(_,t,s) return Vector2.new(#t*s*.4,s) end},ReplicatedStorage=RS,GuiService=GS,UserInputService=US})[n] end}
-- his backpack
local ui=N("ScreenGui",{Name="HorizonInventoryUI"},pg) local mu=N("TextButton",{Name="MouseUnlock",Visible=false},ui) local hb=N("Frame",{Name="HotbarGroup",AbsolutePosition=Vector2.new(307,356),AbsoluteSize=Vector2.new(277,43)},ui) local bag=N("TextButton",{Name="OpenInventory",AbsolutePosition=Vector2.new(592,361),AbsoluteSize=Vector2.new(35,35)},hb)
local panels=N("Frame",{Name="Panels",Visible=false,AbsoluteSize=Vector2.new(896,414)},ui) local tile=N("TextButton",{Name="stone_axe",AbsolutePosition=Vector2.new(520,110),AbsoluteSize=Vector2.new(60,66)},panels) local craft=N("TextButton",{Name="TextButton",Text="Craft",AbsolutePosition=Vector2.new(640,300),AbsoluteSize=Vector2.new(190,34)},panels) local close=N("TextButton",{Name="Close",AbsolutePosition=Vector2.new(820,60),AbsoluteSize=Vector2.new(28,28)},panels)
local function menu(on) panels.Visible=on mu.Visible=on GS.TouchControlsEnabled=not on end
local function thing(n,x,z,h) local m=N("Model",{Name=n},workspace) N("MeshPart",{Name=n,Position=Vector3.new(x,h/2,z),Size=Vector3.new(3,h,3)},m) return m end
local b1,b2,b3=thing("bush a",20,30,2),thing("bush b",26,40,2),thing("bush c",40,44,2) thing("berry bush a",60,10,3) thing("JungleTree2",-50,40,40) thing("carrot plant leaves",3,3,1)
'''
body=r'''
local g=function() return pg:FindFirstChild("HorizonTutorial") end
local function show(t) local G=g() local n=0 for _,p in ipairs(workspace:FindFirstChild("HorizonTutorialLine"):GetChildren()) do if p.Name=="Paint" and p._c[1].Transparency<.5 then n+=1 end end local P=G:FindFirstChild("Pointer") local L=G:FindFirstChild("Line",true)
 local tp=P:FindFirstChild("PointText") local bd=pg:FindFirstChild("Marker")
 print(("%5.1fs %-22s uncle=%s  marker=%s  paint=%d  point=%s"):format(clock,t,L.TextTransparency<.5 and L.Text or "-",(bd.Enabled and bd:FindFirstChild("MarkText",true).TextTransparency<.5) and bd:FindFirstChild("MarkText",true).Text or "-",n,(P.Visible and tp.TextTransparency<.5) and (tp.Text.." @"..math.floor(tp.Position.xo)..","..math.floor(tp.Position.yo)) or "-")) end
local function lay(t) local P=g():FindFirstChild("Pointer") local o={} for _,n in ipairs({"Ring","Arrow","PointText"}) do local i=P:FindFirstChild(n) table.insert(o,('"%s":[%.1f,%.1f,%.1f,%.1f,%d]'):format(n,i.Position.xo,i.Position.yo,i.Size.xo,i.Size.yo,i.Rotation or 0)) end for i=1,4 do local d=P:FindFirstChild("Dim"..i) table.insert(o,('"d%d":[%d,%d,%d,%d]'):format(i,d.Position.xo,d.Position.yo,d.Size.xo,d.Size.yo)) end local u=g():FindFirstChild("UncleStone") print('LAY {"t":"'..t..'","text":"'..P:FindFirstChild("PointText").Text..'","ts":'..P:FindFirstChild("PointText").TextSize..',"uncle":['..(u.Position.xs*896+u.Position.xo)..','..u.Position.yo..','..u._c[1].Scale..'],'..table.concat(o,",").."}") end
local function state(t) local bp={} for id,n in pairs(t) do table.insert(bp,{id=id,n=n}) end remote.OnClientEvent:Fire("state",{bp=bp}) end
state({planks=12,stone=9,rope=3,fiber=6}) RUN(3.5) show("joined") RUN(3) show("first step") hrp.Position=Vector3.new(8,3,14) RUN(1) show("walked to it") hrp.Position=Vector3.new(-30,3,10) RUN(2.5) show("ran the wrong way") RUN(7) show("text gone after 8s") RUN(12) show("reminder")
b1:Destroy() remote.OnClientEvent:Fire("ack",{feed={fiber=1}}) RUN(1.5) show("1 of 3") menu(true) RUN(1) show("opened backpack") menu(false) RUN(1.5) show("closed it") state({planks=12,stone=9,rope=3,fiber=9}) RUN(1) show("all plants")
RUN(4) show("point at bag") lay("bag") menu(true) RUN(1) show("menu open") lay("tile") tile.Activated:Fire() RUN(.5) show("picked axe") lay("craft") menu(false) RUN(.5) show("closed too early") menu(true) RUN(.5) tile.Activated:Fire() RUN(.5) remote.OnClientEvent:Fire("ack",{feed={stone_axe=1,planks=-3}}) RUN(1) show("axe made") lay("close") menu(false) RUN(2) show("tree") ch._c[2].Health=0 RUN(1) show("dead") ch._c[2].Health=100 RUN(2) show("back")
remote.OnClientEvent:Fire("ack",{feed={planks=4}}) RUN(1) remote.OnClientEvent:Fire("ack",{feed={planks=4}}) RUN(2) show("berries") remote.OnClientEvent:Fire("ack",{feed={berries=1}}) RUN(2) show("last words") RUN(6) show("finished") print("done flag",plr:GetAttribute("TutorialDone"),"rays",rays)
g():FindFirstChild("StartTutorial"):Fire() RUN(2) show("again") g():FindFirstChild("SetTarget"):Fire(Vector3.new(5,0,80)) RUN(2) show("own target") g():FindFirstChild("StopTutorial"):Fire() RUN(1) show("stopped") g():FindFirstChild("StartTutorial"):Fire() remote.OnClientEvent:Fire("state",{bp={}}) g():FindFirstChild("NextStep"):Fire() RUN(5) menu(true) RUN(1) show("no wood for axe") RUN(90) show("gave up on axe") menu(false) RUN(2) show("goes on")
'''
src=open('/home/user/ggg/the-horizon/tutorial/HorizonTutorial.txt').read()
open(S+'tut/run.luau','w').write(mock+'\ndo\n'+src+'\nend\n'+body); r=subprocess.run([S+'luau/luau',S+'tut/run.luau'],capture_output=True,text=True,timeout=40); print((r.stdout+r.stderr)[-7000:])
