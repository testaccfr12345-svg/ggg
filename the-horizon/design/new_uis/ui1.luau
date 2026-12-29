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
local mine={}
local function clear(o) for _,c in ipairs(o:GetChildren()) do if c:IsA("GuiObject") and c.Name~="BackButton" then c.Visible=false end end end
local function nav(title,sub,tabs,sel) local n,c=pages() clear(n) clear(c)
 tx(n,title,46,F(20,14),U(1,-40,0,46)) tx(n,sub,23,F(20,58),U(1,-40,0,46),{TextWrapped=true,TextTransparency=.3,TextYAlignment=Enum.TextYAlignment.Top})
 for i,t in ipairs(tabs) do local on=i==sel local b=rnd(mk("Frame",{Position=F(20,118+(i-1)*64),Size=U(1,-40,0,56),BackgroundColor3=on and A or W,BackgroundTransparency=on and 0 or .93},n),12) ic(b,t[1],t[3] or 27,28,28,on and D or T) tx(b,t[2],30,F(51,0),U(1,-60,1,0),{TextColor3=on and D or T}) end
 return mk("Frame",{Position=F(24,20),Size=U(1,-48,0,532)},c) end
function Home()
 local m=L.Main.Second.MenuButtons local function at(n,x,y) m[n].Position=F(x,y) end
 at("PlayButton",5,-76) at("CustomizeButton",5,-10) m.CustomizeButton.Size=F(166,56) m.CustomizeButton.Icon.Position=F(30,28) m.CustomizeButton.Label.Size=F(107,30)
 at("GeneticsButton",5,56) at("ShopButton",179,56) at("SettingsButton",5,122) at("SupportButton",179,122) at("AchievementsButton",5,188) m.AchievementsButton.Icon.Image=I(110)
 local function half(x,y,w,img,s,label) local b=rnd(mk("Frame",{Position=F(x,y),Size=F(w,56),BackgroundColor3=P,BackgroundTransparency=.32},m),12) stroke(b,T,.86) ic(b,img,s,w>200 and 34 or 30,28) tx(b,label,32,F(59,0),U(1,-60,1,0)) return b end
 local d=half(179,-10,166,I(107),30,"Daily") local n=rnd(mk("Frame",{AnchorPoint=Vector2.new(1,.5),Position=U(1,-12,.5,0),Size=F(38,26),BackgroundColor3=A,BackgroundTransparency=0},d),13) tx(n,"1/3",22,F(0,0),UDim2.fromScale(1,1),{TextColor3=D,TextXAlignment=M})
 half(5,254,340,I(105),30,"Leaderboard") end
function Board()
 local f=nav("Leaderboard","The best survivors in The Horizon.",{{I(101),"Most played"},{HEART,"Most donated",36},{I(103),"Longest alive",30},{I(111),"Zombies killed",28},{I(102),"Fish caught",30}},1)
 tx(f,"Most played",41,F(0,0),U(1,0,0,40)) tx(f,"All time",24,F(0,4),U(1,0,0,36),{TextXAlignment=R,TextTransparency=.3})
 local N={{"Kova",412,true,4},{"Brambleroot",367,false,8},{"mudfoot",331,true,12},{"Nilo",268,true,23},{"saltyraft",240,false,31},{"Junia",197,false,5},{"oldspear",181,true,44}}
 local y=54 for i,e in ipairs(N) do local h=i==1 and 84 or 50 local r=rnd(mk("Frame",{Position=F(0,y),Size=U(1,0,0,h),BackgroundColor3=W,BackgroundTransparency=.965},f),12)
  local b=rnd(mk("Frame",{Size=U(e[2]/412,0,1,0),BackgroundColor3=i==1 and A or T,BackgroundTransparency=i==1 and .8 or .91},r),12)
  tx(r,tostring(i),i==1 and 46 or 30,F(0,0),F(56,h),{TextXAlignment=M,TextColor3=i==1 and A or T,TextTransparency=i==1 and 0 or .25})
  local s=i==1 and 64 or 40 bust(r,s,F(58,(h-s)/2),e[3],e[4]) tx(r,e[1],i==1 and 40 or 30,F(58+s+16,0),F(400,h)) tx(r,e[2].." hours",i==1 and 40 or 30,F(0,0),U(1,-20,1,0),{TextXAlignment=R,TextColor3=i==1 and A or T}) y+=h+6 end
 local r=rnd(mk("Frame",{Position=F(0,482),Size=U(1,0,0,50),BackgroundColor3=P,BackgroundTransparency=0},f),12) stroke(r,T,.8) tx(r,"214",30,F(0,0),F(56,50),{TextXAlignment=M,TextTransparency=.25}) bust(r,40,F(58,5),true,71) tx(r,"You",30,F(114,0),F(200,50)) tx(r,"38 hours",30,F(0,0),U(1,-20,1,0),{TextXAlignment=R}) end
function Daily()
 local f=nav("Daily","Do all 3 to get a free Genetics spin.",{},0) local n=pages()
 tx(f,"Today",41,F(0,0),U(1,0,0,40)) tx(f,"New ones in 7h 12m",24,F(0,4),U(1,0,0,36),{TextXAlignment=R,TextTransparency=.3})
 local Q={{I(102),"Catch 5 fish",5,5},{I(108),"Chop 40 wood",26,40},{I(111),"Kill 3 zombies",0,3}} local H=128
 for i,q in ipairs(Q) do local done=q[3]>=q[4] local r=rnd(mk("Frame",{Position=F(0,54+(i-1)*(H+10)),Size=U(1,0,0,H),BackgroundColor3=W,BackgroundTransparency=.95},f),12) if done then fadeUp(r,A,.78,12) end
  local c=rnd(mk("Frame",{Position=F(20,28),Size=F(72,72),BackgroundColor3=Color3.new(),BackgroundTransparency=.7},r),36) ic(c,q[1],40,36,36,done and A or T)
  tx(r,q[2],36,F(112,24),F(400,40)) tx(r,done and "Done" or q[3].." / "..q[4],30,F(0,24),U(1,-24,0,40),{TextXAlignment=R,TextColor3=done and A or T,TextTransparency=done and 0 or .2})
  local t=rnd(mk("Frame",{Position=F(112,82),Size=U(1,-136,0,8),BackgroundColor3=Color3.new(),BackgroundTransparency=.45},r),4) if q[3]>0 then rnd(mk("Frame",{Size=UDim2.fromScale(q[3]/q[4],1),BackgroundColor3=done and A or T,BackgroundTransparency=0},t),4) end end
 local hh=360 local dw=hh*220/900 local y=124 mk("ImageLabel",{Image=I(120),AnchorPoint=Vector2.new(.5,0),Position=U(.5,0,0,y),Size=F(dw,hh),ImageColor3=T,ImageTransparency=.8},n)
 local clip=mk("Frame",{AnchorPoint=Vector2.new(.5,0),Position=U(.5,0,0,y),Size=F(dw,hh/3),ClipsDescendants=true},n) mk("ImageLabel",{Image=I(120),Size=F(dw,hh),ImageColor3=A},clip)
 local b=rnd(mk("Frame",{Position=U(1,-260,0,472),Size=F(260,60),BackgroundColor3=W,BackgroundTransparency=.92},f),12) tx(b,"Get free spin",34,F(0,0),UDim2.fromScale(1,1),{TextXAlignment=M,TextTransparency=.5}) tx(f,"1 of 3 done",30,F(0,472),F(400,60),{TextTransparency=.2}) end
function Hard()
 local n=L.Pages:FindFirstChild("NewWorld",true) local s=n:FindFirstChild("SurvivalMode",true) local c=n:FindFirstChild("CreativeMode",true) local par=s.Parent
 for _,b in ipairs(par:GetChildren()) do if b:IsA("GuiObject") then b.Visible=false end end
 local pl=n:FindFirstChildWhichIsA("TextBox",true) if pl then pl.Text="My Island" end
 local E={{"Survival","Gather, craft, survive"},{"Hardcore","You only get one life"},{"Creative","You make the rules"}}
 for i,e in ipairs(E) do local on=i==2 local b=rnd(mk("Frame",{LayoutOrder=i,Size=U(1/3,-20/3,1,0),BackgroundColor3=W,BackgroundTransparency=.95},par),12) if on then fadeUp(b,RED,.25,12) end tx(b,e[1],35,F(18,6),U(1,-30,0,35),{TextTransparency=i==3 and .5 or 0}) tx(b,e[2],23,F(18,42),U(1,-20,0,23),{TextTransparency=i==3 and .6 or .28}) if i>1 then ic(b,I(i==2 and 104 or 106),i==2 and 32 or 28,222,40,on and T or T,{ImageTransparency=i==3 and .5 or 0}) end end
 tx(n,"If you die, this world is gone forever.",26,F(0,472),U(1,-276,0,60),{TextColor3=Color3.fromRGB(244,164,124)}) end
local function at(t,f) task.delay(t,function() local ok,e=pcall(f) print("UI",t,ok,e) end) end
local pre={} for _,n in ipairs({101,102,103,104,105,106,107,108,109,110,111,120}) do pre[#pre+1]=mk("ImageLabel",{Image=I(n),Size=F(2,2),ImageTransparency=.98},g) end
local hold=mk("Frame",{Size=F(2,2),ClipsDescendants=true},g) for i=1,3 do bust(hold,40,F(i,0),i~=2,i) end
at(.3,Home) at(9,Board) at(16,Daily)
for _,x in ipairs(g:GetDescendants()) do if x:IsA("ImageLabel") and x.Image=="rbxassetid://78321346624602" then x.Image=I(109) end end
