import subprocess,re
S='/tmp/claude-0/s/616169558719/scratchpad/'
subprocess.run(['python3','build.py',S+'cre/tt.lua'],check=True,cwd='/home/user/ggg/the-horizon/troll')
m=open('/home/user/ggg/the-horizon/tools/mock_lobby.lua').read()
m=m.replace('math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end\n','').replace('os.clock = function','os = {clock = nil} os.clock = function').replace('table.clear = function(t) for k in pairs(t) do t[k] = nil end end\n','').replace('math.clamp = function(x, a, b) if x < a then return a elseif x > b then return b end return x end\n','').replace('utf8 = utf8\n','')
m=m.replace('AbsoluteSize" then return vec(852, 393)','AbsoluteSize" then return vec(896, 414)')
ext='''
function methods:GetDescendants() local o={} local function go(x) for _,c in ipairs(rawget(x,"_children")) do table.insert(o,c) go(c) end end go(self) return o end
function methods:IsDescendantOf(p) local x=rawget(self,"_props").Parent while x do if x==p then return true end x=rawget(x,"_props").Parent end return false end
function methods:FindFirstChildOfClass(n) for _,c in ipairs(rawget(self,"_children")) do if c.ClassName==n then return c end end end
function methods:GetAttribute(n) return (rawget(self,"_attr") or {})[n] end
function methods:SetAttribute(n,v) local a=rawget(self,"_attr") or {} rawset(self,"_attr",a) a[n]=v local s=rawget(self,"_sig")["at_"..n] if s then s:Fire() end end
function methods:GetAttributeChangedSignal(n) local s=rawget(self,"_sig") s["at_"..n]=s["at_"..n] or Signal(n) return s["at_"..n] end
local oldff=methods.FindFirstChild
function methods:FindFirstChild(n,r) local c=oldff(self,n) if c or not r then return c end for _,d in ipairs(self:GetDescendants()) do if d.Name==n then return d end end end
LOG={}
local oldnew=Instance.new
Instance={new=function(c,p) local i=oldnew(c,p) if c=="BindableEvent" then rawset(i,"_ev",Signal("e")) rawget(i,"_props").Event=rawget(i,"_ev") rawset(i,"Fire",function(_,...) if i.Name~="Announce" then table.insert(LOG,{...}) end rawget(i,"_ev"):Fire(...) end) end return i end}
local isa=methods.IsA
local nong={UICorner=1,UIStroke=1,UIGradient=1,UIScale=1,BindableEvent=1,ScreenGui=1,BlurEffect=1,Camera=1}
function methods:IsA(c) if c=="GuiObject" then return not nong[self.ClassName] end return self.ClassName==c end
local gd=instMT.__index
local defaults={BackgroundTransparency=0,TextTransparency=0,ImageTransparency=0,Transparency=0,Visible=true,CanvasPosition=vec(0,0),Text=""}
instMT.__index=function(self,k) local v=gd(self,k) if v==nil and defaults[k]~=nil then return defaults[k] end return v end
for _,k in ipairs({'x'}) do end
RaycastParams={new=function() return {} end}
NumberSequence={new=function(a) return a end} NumberSequenceKeypoint={new=function(a,b) assert(b>=-1e-6 and b<=1.000001,"key "..tostring(b)) return {a,b} end}
ColorSequence={new=function(a) return a end} ColorSequenceKeypoint={new=function(a,b) return {a,b} end}
Vector3={new=function() return {} end}
local v3m={} v3m.__mul=function(a) return a end v3m.__add=function(a) return a end
workspace.CurrentCamera.CFrame={Position=setmetatable({},v3m),LookVector=setmetatable({},v3m)}
function workspace:Raycast() return nil end
game:GetService("GuiService").TopbarInset={Min=vec(172,0),Max=vec(890,58)}
game:GetService("GuiService").TouchControlsEnabled=true
local oldwait=task.wait
task={delay=task.delay,spawn=function(f,...) local co=coroutine.create(f) local ok,e=coroutine.resume(co,...) if not ok then error(e) end end,defer=task.defer,wait=function(t) local co=coroutine.running() if t and t~=1 then task.delay(t,function() local ok,e=coroutine.resume(co) if not ok then error(e) end end) end coroutine.yield() end}
local V2=Vector2 Vector2={new=V2.new,zero=V2.zero}
'''
import re
m=re.sub(r'\t\tGetAttribute = function\(self, k\).*\n\t\tSetAttribute = .*\n','',m);assert 'attr_' not in m
ext+='''
local PS=game:GetService("Players") PEOPLE={} for i,n in pairs({[2]="Nova",[261]="Shedletsky",[3]="Jane Doe",[1]="Sam",[156]="Milo"}) do table.insert(PEOPLE,{UserId=i,DisplayName=n,Name=n}) end
rawget(PS,"_props").GetPlayers=nil rawset(PS,"GetPlayers",function() local o={PS.LocalPlayer} for _,p in ipairs(PEOPLE) do table.insert(o,p) end return o end)
rawset(PS,"GetPlayerByUserId",function(_,id) for _,p in ipairs(PEOPLE) do if p.UserId==id then return p end end end)
'''
ext+='player_=game:GetService("Players").LocalPlayer player_:SetAttribute("Troll",CREATIVE)\n'
src=open(S+'cre/tt.lua').read();assert 'V.build()\nK.refresh()' in src
src=src.replace('V.build()\nK.refresh()','_G_K,_G_S,_G_UI,_G_Q=K,S,UI,V V.build() K.refresh()')
t=open('/home/user/ggg/the-horizon/troll/test_body.lua').read()
m=m.replace("local clock = 0","local function sh(t) return setmetatable({}, {__index=t}) end local math,table,string,utf8,bit32=sh(math),sh(table),sh(string),sh(utf8),sh(bit32) local clock = 0",1)
for name,flag,body in(('on','true',t),('off','nil','RUN(1) print("normal player: button", PGUI():FindFirstChild("HorizonTrollButton"), "menu", PGUI():FindFirstChild("HorizonTroll"), "screens", PGUI():FindFirstChild("HorizonTrollScreens")~=nil)')):
    open(S+'cre/trun_%s.lua'%name,'w').write(m+ext.replace('CREATIVE)',flag+')')+'\ndo\n'+src+'\nend\n'+body)
    r=subprocess.run([S+'luau/luau',S+'cre/trun_%s.lua'%name],capture_output=True,text=True,timeout=55);print((r.stdout+r.stderr)[-2500:])
