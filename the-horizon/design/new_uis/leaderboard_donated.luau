local Pl=game:GetService("Players").LocalPlayer local g=Pl.PlayerGui:WaitForChild("HorizonLobby") local L=g.Lobby
local Look=require(game.ReplicatedStorage.AvatarLook)
local A,T,D,P=Color3.fromRGB(233,185,73),Color3.fromRGB(237,232,220),Color3.fromRGB(27,26,20),Color3.fromRGB(16,21,19) local W=Color3.new(1,1,1)
local RED=Color3.fromRGB(196,85,63) local I=function(n) return "rbxassetid://99900000000"..n end local HEART="rbxassetid://140276282310400"
local function mk(c,p,par) local o=Instance.new(c) for k,v in pairs(p) do o[k]=v end if o:IsA("GuiObject") then o.BorderSizePixel=0 if p.BackgroundTransparency==nil then o.BackgroundTransparency=1 end end o.Parent=par return o end
local U,F=UDim2.new,UDim2.fromOffset
local function rnd(o,r) mk("UICorner",{CornerRadius=UDim.new(0,r)},o) return o end
local function stroke(o,c,t) mk("UIStroke",{Color=c,Transparency=t,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},o) end
local function tx(par,s,size,pos,sz,p) local o=mk("TextLabel",{Font=Enum.Font.PatrickHand,Text=s,TextSize=size,TextColor3=T,Position=pos,Size=sz,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center},par) for k,v in pairs(p or {}) do o[k]=v end return o end
local R,M=Enum.TextXAlignment.Right,Enum.TextXAlignment.Center
local function ic(par,img,s,x,y,col,p) local o=mk("ImageLabel",{Image=img,Size=F(s,s),AnchorPoint=Vector2.new(.5,.5),Position=F(x,y),ImageColor3=col or T,ScaleType=Enum.ScaleType.Fit},par) for k,v in pairs(p or {}) do o[k]=v end return o end
local function fadeUp(o,c,a,r) local f=rnd(mk("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=c,BackgroundTransparency=0,ZIndex=0},o),r) mk("UIGradient",{Rotation=-90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,a),NumberSequenceKeypoint.new(.75,1),NumberSequenceKeypoint.new(1,1)})},f) end
local function bust(par,size,pos,man,seed)
 local r=Random.new(seed) local body=man and "Man" or "Woman" local l={Body=body} for k,n in pairs(Look.Options[body]) do l[k]=r:NextInteger(1,#n) end if man and l.Beard==1 then l.Beard=7 end
 local v=rnd(mk("ViewportFrame",{Size=F(size,size),Position=pos,BackgroundColor3=Color3.fromRGB(46,63,58),BackgroundTransparency=0,Ambient=Color3.fromRGB(150,145,138),LightColor=Color3.fromRGB(255,236,205),LightDirection=Vector3.new(-.5,-.6,.9)},par),size)
 local w=mk("WorldModel",{},v) local rig=Look.rig() Look.dress(rig,l) rig.Parent=w local h=rig:FindFirstChild("Head") local cam=mk("Camera",{FieldOfView=34},v) local at=h.Position+Vector3.new(0,.05,0)
 cam.CFrame=CFrame.lookAt(at+(h.CFrame.LookVector*4.4)+h.CFrame.RightVector*.7+Vector3.new(0,.25,0),at) v.CurrentCamera=cam stroke(v,T,.78) end
local function pages() return L.Pages.First.MenuPanel,(L.Pages:FindFirstChild("ContentPanel",true)) end
local function clear(o) for _,c in ipairs(o:GetChildren()) do if c:IsA("GuiObject") and c.Name~="BackButton" then c.Visible=false end end end
local function nav(title,sub,tabs,sel) local n,c=pages() clear(n) clear(c)
 tx(n,title,46,F(20,14),U(1,-40,0,46)) tx(n,sub,23,F(20,58),U(1,-40,0,46),{TextWrapped=true,TextTransparency=.3,TextYAlignment=Enum.TextYAlignment.Top})
 for i,t in ipairs(tabs) do local on=i==sel local b=rnd(mk("Frame",{Position=F(20,118+(i-1)*64),Size=U(1,-40,0,56),BackgroundColor3=on and A or W,BackgroundTransparency=on and 0 or .93},n),12) ic(b,t[1],t[3] or 27,28,28,on and D or T) tx(b,t[2],30,F(51,0),U(1,-60,1,0),{TextColor3=on and D or T}) end
 return mk("Frame",{Position=F(24,20),Size=U(1,-48,0,532)},c) end

local DNA="rbxassetid://73076808998680"
function Home()
 local m=L.Main.Second.MenuButtons local function at(n,x,y) m[n].Position=F(x,y) end
 at("PlayButton",5,-76) at("CustomizeButton",5,-10) m.CustomizeButton.Size=F(166,56) m.CustomizeButton.Icon.Position=F(30,28) m.CustomizeButton.Label.Size=F(107,30)
 at("GeneticsButton",5,56) at("ShopButton",179,56) at("SettingsButton",5,122) at("SupportButton",179,122) at("AchievementsButton",5,188)
 local d=m.ShopButton:Clone() d.Name="Daily" d.Position=F(179,-10) d.Icon.Image=I(112) d.Icon.Size=F(28,28) d.Label.Text="Daily" d.Parent=m
 local b=m.AchievementsButton:Clone() b.Name="LB" b.Position=F(5,254) b.Icon.Image=I(105) b.Icon.Size=F(30,30) b.Label.Text="Leaderboard" b.Parent=m end
function Board()
 local n,c=pages() local pg=c:FindFirstChild("TopSupporters",true) clear(n)
 tx(n,"Leaderboard",46,F(20,14),U(1,-40,0,46)) tx(n,"New winners every month.",23,F(20,58),U(1,-40,0,46),{TextTransparency=.3,TextYAlignment=Enum.TextYAlignment.Top})
 for i,t in ipairs({{I(101),"Most played"},{HEART,"Most donated",36},{I(113),"Most days",29},{I(104),"Zombies killed",29},{I(102),"Fish caught",30}}) do local on=i==2 local b=rnd(mk("Frame",{Position=F(20,118+(i-1)*64),Size=U(1,-40,0,56),BackgroundColor3=on and A or W,BackgroundTransparency=on and 0 or .93},n),12) ic(b,t[1],t[3] or 27,28,28,on and D or T) tx(b,t[2],30,F(51,0),U(1,-60,1,0),{TextColor3=on and D or T}) end
 for _,x in ipairs(pg:GetDescendants()) do
  if x:IsA("TextLabel") then if x.Text=="Leaderboard" then x.Text="Most donated" elseif x.Text=="412" or x.Text=="367" or x.Text=="331" then x.Text=x.Text.." hours" for _,q in ipairs(x.Parent:GetChildren()) do if q:IsA("ImageLabel") then q.Visible=false end end end
  elseif x.Name=="Prize" then x.Visible=false end end
 local y=pg:FindFirstChild("You",true) for _,x in ipairs(y:GetDescendants()) do if x:IsA("TextButton") then x.Visible=false elseif x:IsA("TextLabel") and string.find(x.Text,"board") then x.Text="Keep playing to climb up" elseif x:IsA("TextLabel") and x.Text=="0" then x.Text="38 hours" x.Parent.Position=U(1,-20,.5,0) for _,q in ipairs(x.Parent:GetChildren()) do if q:IsA("ImageLabel") then q.Visible=false end end elseif x.Name=="Rank" then x.Visible=true x.Text="#214" x.Position=F(68+92,19) elseif x:IsA("TextLabel") and x.Position==F(68,4) then x.Text="You" x.Size=F(200,30) end end
 for _,x in ipairs(y:GetDescendants()) do if x.Name=="Rank" then x.Position=F(114,19) end end
end


local MED={A,Color3.fromRGB(201,207,214),Color3.fromRGB(207,136,92)}
local HAVE=2 local PP={{"Rook","1,200",156},{"Senna","350",261}} for k=3,10 do PP[k]={"Nobody yet","",0} end
local function face(par,id,s,x,y,ring) local v=rnd(mk("ImageLabel",{Position=F(x,y),Size=F(s,s),BackgroundColor3=Color3.new(),BackgroundTransparency=.75,Image="rbxthumb://type=AvatarHeadShot&id="..id.."&w=150&h=150"},par),s) if ring then mk("UIStroke",{Color=ring,Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},v) end return v end
local cur
local function page() local _,c=pages() local pg=c:FindFirstChild("TopSupporters",true) if cur then cur:Destroy() end cur=mk("Frame",{Size=UDim2.fromScale(1,1)},pg) return cur,pg end
local function row(p,i,x,y,w,h,s) local e=PP[i] local m=MED[i] local r=rnd(mk("Frame",{Position=F(x,y),Size=F(w,h),BackgroundColor3=W,BackgroundTransparency=.94},p),12)
 tx(r,tostring(i),s+4,F(6,0),F(48,h),{TextXAlignment=M,TextColor3=m or T,TextTransparency=m and 0 or .3}) local a=h-12 face(r,e[3],a,60,6,nil) tx(r,e[1],s,F(60+a+14,0),F(260,h),{TextColor3=T}) tx(r,e[2].." hours",s-2,F(0,0),U(1,-18,1,0),{TextXAlignment=R,TextColor3=A}) end


local DAY={213,188,171,156,149,121,117,98,102,84}
local function cells(r,d,h,y,H,z) tx(r,h,z,F(544,y),F(200,H),{TextXAlignment=R}) end
local function list(p,y) for _,q in ipairs({{"Donated",744}}) do tx(p,q[1],22,F(q[2]-200,y),F(200,24),{TextXAlignment=R,TextTransparency=.45}) end y=y+24 local h=464-y
 local c=mk("CanvasGroup",{Position=F(0,y),Size=F(760,h)},p) mk("UIGradient",{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1-40/h,0),NumberSequenceKeypoint.new(1,1)})},c)
 for k=4,10 do local e=PP[k] local r=mk("Frame",{Position=F(0,(k-4)*50),Size=F(756,50)},c) tx(r,tostring(k),30,F(4,0),F(40,50),{TextXAlignment=M,TextTransparency=.4}) if k<=HAVE then face(r,e[3],38,58,6) cells(r,"","R$ "..e[2],0,50,28) else local v=rnd(mk("Frame",{Position=F(58,6),Size=F(38,38),BackgroundColor3=Color3.new(),BackgroundTransparency=.75},r),38) stroke(v,T,.88) end tx(r,e[1],30,F(112,0),F(320,50),{TextTransparency=k<=HAVE and 0 or .6})
  mk("Frame",{Position=F(0,49),Size=F(756,1),BackgroundColor3=T,BackgroundTransparency=.92},r) end
 rnd(mk("Frame",{Position=U(1,-4,0,y),Size=F(4,h*h/350),BackgroundColor3=T,BackgroundTransparency=.75},p),2) end
local LOOK={{Body="Man",Skin=3,Hair=5,Beard=10,Eyebrows=5,Eyes=5,Mouth=5,Clothes=5},{Body="Man",Skin=2,Hair=2,Beard=7,Eyebrows=2,Eyes=1,Mouth=2,Clothes=2},{Body="Woman",Skin=5,Hair=3,Eyebrows=3,Eyes=2,Mouth=2,Clothes=3}}
local function man(p,i,cx,b,w,h) local v=mk("ViewportFrame",{AnchorPoint=Vector2.new(.5,1),Position=F(cx,b),Size=F(w,h),Ambient=Color3.fromRGB(150,142,132),LightColor=Color3.fromRGB(255,226,188),LightDirection=Vector3.new(-.6,-.7,.7)},p)
 local wm=mk("WorldModel",{},v) local rig=Look.rig() Look.dress(rig,LOOK[i]) rig.Parent=wm local hd=rig.Head local f=hd.CFrame.LookVector local r=hd.CFrame.RightVector local at=hd.Position+Vector3.new(0,-.72,0)
 local s=({.12,.3,-.3})[i] local cam=mk("Camera",{FieldOfView=20},v) cam.CFrame=CFrame.lookAt(at+(f+r*s).Unit*12.2+Vector3.new(0,.5,0),at) v.CurrentCamera=cam if i>HAVE then v.ImageColor3=Color3.new(0,0,0) v.ImageTransparency=.45 end end
local function start() local p,pg=page() pg:FindFirstChild("Board",true).Visible=false pg:FindFirstChild("You",true).Visible=false
 for _,x in ipairs(pg:GetDescendants()) do if x:IsA("TextLabel") and string.find(x.Text,"resets") then x.Text="2 days left" end end
 local r=rnd(mk("Frame",{Position=F(0,474),Size=F(772,58),BackgroundColor3=W,BackgroundTransparency=.93},p),12) tx(r,"-",30,F(4,0),F(48,58),{TextXAlignment=M,TextTransparency=.4}) face(r,Pl.UserId>0 and Pl.UserId or 1,40,57,9) tx(r,"You",30,F(112,0),F(300,58)) cells(r,"","R$ 0",0,58,28) return p end
function NB() local p=start() local G=250
 for i,v in pairs({[2]={0,82,118},[1]={261,98,130},[3]={522,68,112}}) do local e=PP[i] local top=G-v[2] man(p,i,v[1]+125,top+6,v[3]*1.7,v[3])
  local c=mk("Frame",{Position=F(v[1],top),Size=F(250,v[2]),ZIndex=3,BackgroundColor3=Color3.fromRGB(44,54,48),BackgroundTransparency=0},p) rnd(c,12) stroke(c,T,.86) if i==1 then fadeUp(c,T,.5,12) end
  local y=(v[2]-56)/2 tx(c,tostring(i),50,F(18,0),F(40,v[2]-2),{TextColor3=i==1 and A or T,TextTransparency=i==1 and 0 or .35,ZIndex=4}) if i>HAVE then tx(c,e[1],28,F(62,0),F(176,v[2]-2),{ZIndex=4,TextTransparency=.5}) continue end tx(c,e[1],31,F(62,y),F(176,30),{ZIndex=4}) tx(c,"R$ "..e[2],26,F(62,y+30),F(176,26),{ZIndex=4,TextTransparency=.1}) end
 list(p,G+8) end
local hold2=mk("Frame",{Size=F(2,2),ClipsDescendants=true},g) mk("ImageLabel",{Image=CROWN,Size=F(2,2),ImageTransparency=.98},hold2) for _,e in ipairs(PP) do face(hold2,e[3],2,0,0) end
function Daily()
 local f=nav("Daily","3 new tasks every day.",{{I(112),"Today"}},1)
 tx(f,"Today",41,F(0,0),U(1,0,0,40)) tx(f,"New tasks in 7 hours",24,F(0,4),U(1,0,0,36),{TextXAlignment=R,TextTransparency=.3})
 local w=(772-20)/3
 for i,q in ipairs({{75522883477679,"5 / 5","Catch fish",true},{129088461418397,"26 / 40","Collect planks"},{121214031929295,"0 / 3","Cook meat"}}) do
  local r=rnd(mk("Frame",{Position=F((i-1)*(w+10),54),Size=F(w,352),BackgroundColor3=W,BackgroundTransparency=.94},f),12)
  local c=rnd(mk("Frame",{AnchorPoint=Vector2.new(.5,0),Position=U(.5,0,0,26),Size=F(130,130),BackgroundColor3=Color3.new(),BackgroundTransparency=.75},r),65)
  mk("ImageLabel",{Image="rbxassetid://"..q[1],AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=F(100,100),ScaleType=Enum.ScaleType.Fit},c)
  tx(r,q[2],46,F(0,176),U(1,0,0,46),{TextXAlignment=M}) tx(r,q[3],28,F(0,222),U(1,0,0,30),{TextXAlignment=M,TextTransparency=.28})
  local b=rnd(mk("Frame",{Position=F(14,290),Size=U(1,-28,0,48),BackgroundColor3=W,BackgroundTransparency=.93},r),12) tx(b,q[4] and "Done" or "Not done",30,F(0,0),UDim2.fromScale(1,1),{TextXAlignment=M,TextColor3=q[4] and A or T,TextTransparency=q[4] and 0 or .5}) end
 local r=rnd(mk("Frame",{Position=F(0,418),Size=U(1,0,0,114),BackgroundColor3=W,BackgroundTransparency=.94},f),12)
 local bx=rnd(mk("Frame",{Position=F(20,27),Size=F(60,60),BackgroundColor3=Color3.new(),BackgroundTransparency=.75},r),12) local src=L.Main.Second.MenuButtons.GeneticsButton.Icon ic(bx,src.Image,44,30,30,A)
 tx(r,"1 free spin",38,F(98,20),F(400,38)) tx(r,"Finish all 3 tasks to get it.",26,F(98,60),F(420,28),{TextTransparency=.28})
 local b=rnd(mk("Frame",{AnchorPoint=Vector2.new(1,.5),Position=U(1,-20,.5,0),Size=F(180,56),BackgroundColor3=W,BackgroundTransparency=.93},r),12) tx(b,"1 / 3",34,F(0,0),UDim2.fromScale(1,1),{TextXAlignment=M,TextTransparency=.3}) end
function Hard()
 local n=L.Pages:FindFirstChild("NewWorld",true) local s=n:FindFirstChild("SurvivalMode",true) local par=s.Parent local cr=n:FindFirstChild("CreativeMode",true)
 local h=s:Clone() h.Name="HardcoreMode" s.LayoutOrder=1 h.LayoutOrder=2 cr.LayoutOrder=3 h.Parent=par
 local E={[s]={"Survival","Gather, craft, survive"},[h]={"Hardcore","One life. No second try"},[cr]={"Creative","You make the rules"}}
 for b,e in pairs(E) do b.Size=U(1/3,-20/3,1,0) local k=0 for _,x in ipairs(b:GetChildren()) do if x:IsA("TextLabel") then if x.TextSize>30 then x.Text=e[1] else x.Text=e[2] x.TextTruncate=Enum.TextTruncate.None end x.Size=U(1,-20,0,x.Size.Y.Offset) end end end
 for _,x in ipairs(s:GetChildren()) do if x:IsA("Frame") then x.Visible=false end end
 for _,x in ipairs(h:GetDescendants()) do print("HC",x.Name,x.ClassName) end end

local SA,SB
local function resets(vis) local _,c=pages() local pg=c:FindFirstChild("TopSupporters",true) for _,x in ipairs(pg:GetDescendants()) do if x:IsA("TextLabel") and x.Text=="2 days left" then x.Visible=vis end end end
local function base() if SA then SA:Destroy() end SA=rnd(mk("Frame",{AnchorPoint=Vector2.new(1,0),Position=U(1,0,0,-3),Size=F(170,54),BackgroundColor3=A,BackgroundTransparency=0,ZIndex=5,ClipsDescendants=false},cur),12) tx(SA,"Donate",36,F(0,-1),UDim2.fromScale(1,1),{TextXAlignment=M,TextColor3=D,ZIndex=8}) return SA end
local function grad(o,a,b) mk("UIGradient",{Rotation=90,Color=ColorSequence.new(a,b)},o) end
function S1() NB() resets(false) tx(cur,"2 days left",23,F(166,6),F(150,34),{TextTransparency=.4,Name="Left2"}) base() end
function S2() local b=base() b.BackgroundColor3=W grad(b,Color3.fromRGB(233,185,73),Color3.fromRGB(250,224,150)) end
function S3() local b=base() b.BackgroundColor3=Color3.fromRGB(168,122,38) b.Size=F(170,57) local t=rnd(mk("Frame",{Size=F(170,53),BackgroundColor3=A,BackgroundTransparency=0,ZIndex=6},b),12) b:FindFirstChildOfClass("TextLabel").Size=F(170,53) end
local function at(t,f) task.delay(t,function() local ok,e=pcall(f) print("UI",t,ok,e) end) end
local hold=mk("Frame",{Size=F(2,2),ClipsDescendants=true},g) for _,n in ipairs({101,102,104,105,112,113}) do mk("ImageLabel",{Image=I(n),Size=F(2,2),ImageTransparency=.98},hold) end for _,n in ipairs({75522883477679,129088461418397,121214031929295}) do mk("ImageLabel",{Image="rbxassetid://"..n,Size=F(2,2),ImageTransparency=.98},hold) end
local function pl() for _,x in ipairs(g:GetDescendants()) do if x:IsA("ImageLabel") then if x.Image=="rbxassetid://78321346624602" then x.Image=I(109) elseif x.Image=="rbxassetid://140045288233909" then x.Image=I(106) end end end end pl()
at(13,Board) at(1,function() for k=1,3 do man(hold2,k,1,2,2,2) end end) at(13.3,S1) at(13.5,S2)
