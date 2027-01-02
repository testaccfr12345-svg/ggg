# offline click test + layout dump for render.js. usage: python3 test.py <work dir>
import subprocess,sys,json
from PIL import ImageFont
R='/home/user/ggg/the-horizon/';S='/tmp/claude-0/s/616169558719/scratchpad/';W=sys.argv[1]
t=open(R+'troll/test.py').read();t=t[:t.index("src=open(S+'cre/tt.lua')")];t='\n'.join(l for l in t.split('\n') if 'build.py' not in l)
g={};exec(t,g);m,ext=g['m'],g['ext'].replace('CREATIVE)','nil)').replace("player_:SetAttribute(\"Troll\",nil)",'')
m=m.replace("local clock = 0","local function sh(t) return setmetatable({}, {__index=t}) end local math,table,string,utf8,bit32=sh(math),sh(table),sh(string),sh(utf8),sh(bit32) local clock = 0",1)
f=ImageFont.truetype(R+'design/objectives/PatrickHand-Regular.ttf',1000)
tab='{'+','.join('[%d]=%.4f'%(c,f.getlength(chr(c))/1354) for c in range(32,127))+'}'
r=open(R+'troll/render.py').read();a=r.index('local function q(s)');b=r.index("RUN(1) K.show(true)");dump=eval("'''"+r[a:b]+"'''").replace('%%','%').replace('"k":[%s]}','"rot":%g,"rs":[%g,%g],"k":[%s]}').replace('q(o.PlaceholderText or ""),','q(o.PlaceholderText or ""),o.Rotation or 0,o.ImageRectSize and o.ImageRectSize.X or 0,o.ImageRectSize and o.ImageRectSize.Y or 0,')
pre='''
local gx=instMT.__index instMT.__index=function(self,k) if k=="Play" and self.ClassName=="Sound" then return function() end end if self.Name=="Wheel" then if k=="AbsolutePosition" then return Vector2.new(307,54) elseif k=="AbsoluteSize" then return Vector2.new(282,282) end end return gx(self,k) end
local CW=%s
game:GetService("TextService").GetTextSize=nil rawset(game:GetService("TextService"),"GetTextSize",function(_,t,size) local w=0 for i=1,#t do w+=(CW[string.byte(t,i)] or .4)*size end return Vector2.new(w,size) end)
game:GetService("UserInputService").TouchEnabled=true game:GetService("UserInputService").KeyboardEnabled=false
rawset(game:GetService("UserInputService"),"GetFocusedTextBox",function() return nil end)
game:GetService("UserInputService").TouchTap=Signal("TouchTap")
player_.Character=Instance.new("Model") TOOL=Instance.new("Tool") TOOL.Name="Whistle"
'''%tab
body='''
local G,B=PGUI():FindFirstChild("HorizonGuards"),PGUI():FindFirstChild("HorizonGuardsButton")
local W=G:FindFirstChild("Wheel") local H,LI=W:FindFirstChild("Touch"),W:FindFirstChild("List")
local U=game:GetService("UserInputService") local BT=B:FindFirstChild("Whistle")
local bad=0 local function ok(n,v) if not v then bad+=1 print("FAIL "..n) end end
local function tap(x,y) local i={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(x,y)} H.InputBegan:Fire(i) RUN(.05) U.InputEnded:Fire(i) RUN(.4) end
local function P(k,r) local a=math.rad((k-1)*45) return 448+r*math.sin(a),195-r*math.cos(a) end
local function last() return LOG[#LOG] or {} end
local function T(n) return W:FindFirstChild(n,true).Text end
RUN(.3) ok("no whistle, no button",not BT.Visible)
TOOL.Parent=player_.Character RUN(.3) ok("button shows",BT.Visible)
BT.Activated:Fire() RUN(.5) ok("opens",G.Enabled) ok("everyone",T("WhoName")=="Everyone" and T("WhoDoing")=="3 guards") snap("1",G) snap("b",B)
local names={"Follow","GoThere","Attack","Patrol","GuardHere","Stay"}
for k,n in ipairs(names) do tap(P(k,100)) ok("order "..n,last()[1]==n and last()[2]=="all") ok("closes "..n,not G.Enabled) BT.Activated:Fire() RUN(.4) end
local c=#LOG tap(P(7,100)) ok("aggressive",last()[1]=="Aggressive" and T("Order7")=="Aggressive") ok("stays open",G.Enabled)
tap(P(7,100)) ok("passive",last()[1]=="Passive" and T("Order7")=="Passive" and #LOG==c+2)
tap(448,195) ok("list opens",LI.Visible) snap("2",G)
local rows=LI:FindFirstChild("Rows") rows:FindFirstChild("Row3").Activated:Fire() RUN(.4) ok("list closes",not LI.Visible) ok("moss",T("WhoName")=="Moss")
tap(P(7,100)) ok("only moss",last()[1]=="Aggressive" and last()[2]==2)
local i={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(P(3,100))} H.InputBegan:Fire(i) RUN(.3) snap("3",G) i.Position=Vector2.new(P(1,100)) U.InputChanged:Fire(i) RUN(.1) U.InputEnded:Fire(i) RUN(.4) ok("slide to follow",last()[1]=="Follow" and last()[2]==2)
BT.Activated:Fire() RUN(.4) tap(448,195) rows:FindFirstChild("Row1").Activated:Fire() RUN(.4) ok("mixed shows aggressive",T("Order7")=="Aggressive") tap(P(7,100)) ok("all passive",last()[1]=="Passive" and last()[2]=="all")
tap(P(8,100)) ok("raft on",last()[1]=="GetOnRaft") BT.Activated:Fire() RUN(.4) ok("raft text",T("Order8")=="Get off raft") tap(P(8,100)) ok("raft off",last()[1]=="GetOffRaft")
BT.Activated:Fire() RUN(.4) c=#LOG tap(600,195) ok("outside does nothing",#LOG==c and G.Enabled) U.TouchTap:Fire({},false) RUN(.4) ok("tap outside closes",not G.Enabled)
BT.Activated:Fire() RUN(.4) tap(448,195) rows:FindFirstChild("Row3").Activated:Fire() RUN(.3) G:FindFirstChild("SetGuards"):Fire({{Id=1,Name="Rusk"}}) RUN(.3) ok("dead guard -> everyone",T("WhoName")=="Everyone" and T("WhoDoing")=="1 guard")
G:FindFirstChild("SetGuards"):Fire({}) RUN(.4) ok("none",T("WhoName")=="No guards") c=#LOG tap(P(1,100)) tap(448,195) ok("none does nothing",#LOG==c and not LI.Visible) snap("4",G)
local many={} for k=1,12 do many[k]={Id=k,Name="Guard number "..k,Health=k/12} end G:FindFirstChild("SetGuards"):Fire(many) RUN(.3) tap(448,195) ok("12 guards",rows:FindFirstChild("Row13").Visible and LI.Size.Y.Offset<=282) snap("5",G)
TOOL.Parent=nil RUN(.6) ok("whistle away closes",not G.Enabled and not BT.Visible)
BT.Activated:Fire() print(bad==0 and "ALL OK" or bad.." failed",#LOG.." orders")
'''
src=open(R+'guards/main.lua').read().replace('Test = false','Test = true')
i=src.rindex('while true do');src=src[:i]+'task.spawn(function()\n'+src[i:].replace('task.wait(0.1)','task.wait(0.1)')+'end)\n'
open(W+'/g.lua','w').write(m+ext+pre+dump+'\ndo\n'+src+'\nend\n'+body)
p=subprocess.run([S+'luau/luau',W+'/g.lua'],capture_output=True,text=True,timeout=50)
out=[l for l in p.stdout.splitlines() if not l.startswith('@@')];print('\n'.join(out)[-1500:],p.stderr[-900:])
json.dump({l[2:].split('@@',1)[0]:json.loads(l[2:].split('@@',1)[1]) for l in p.stdout.splitlines() if l.startswith('@@')},open(W+'/g.json','w'))
