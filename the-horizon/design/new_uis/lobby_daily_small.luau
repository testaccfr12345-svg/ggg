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
 at("CustomizeButton",5,56) m.CustomizeButton.Size=m.AchievementsButton.Size m.CustomizeButton.Icon.Position=m.AchievementsButton.Icon.Position m.CustomizeButton.Label.Position=m.AchievementsButton.Label.Position m.CustomizeButton.Label.Size=m.AchievementsButton.Label.Size
 m.SupportButton.Visible=false at("GeneticsButton",5,122) at("ShopButton",179,122) at("AchievementsButton",5,188) at("PlayButton",5,-10) m.SettingsButton.Visible=false
 local ft=L.Main.Second.UpdatePanel.Footer local s=rnd(mk("Frame",{Name="Settings",Position=F(0,0),Size=F(48,48),BackgroundColor3=W,BackgroundTransparency=.93},ft),10) for n,y in pairs({Version=1.8,VersionNote=22.6}) do ft[n].Position=F(62,y) end stroke(s,T,.86) ic(s,m.SettingsButton.Icon.Image,29,24,24,T)
 local b=m.AchievementsButton:Clone() b.Name="LB" b.Position=F(5,254) b.Icon.Image=I(105) b.Icon.Size=F(30,30) b.Label.Text="Leaderboard" b.Parent=m
 print("UIW",m.CustomizeButton.Size,m.PlayButton.Size,m.AbsolutePosition,m.AbsoluteSize,m.ClipsDescendants)
 end
local Q={{75522883477679,"Catch fish","5 / 5",true},{129088461418397,"Collect planks","26 / 40"},{121214031929295,"Cook steaks","0 / 3"}}
local S=L.Main.Second local up=S.UpdatePanel local cur
local function card(p,x,y,w,h) local c=mk("Frame",{Name="Daily",Position=F(x,y),Size=F(w,h),BackgroundColor3=up.BackgroundColor3,BackgroundTransparency=up.BackgroundTransparency},p) rnd(c,14) cur=c return c end
local function dot(c,x,y) rnd(mk("Frame",{Position=F(x,y),Size=F(8,8),BackgroundColor3=A,BackgroundTransparency=0},c),2) end
local function skip(c,pos,w,h,z) local b=rnd(mk("Frame",{AnchorPoint=Vector2.new(1,.5),Position=pos,Size=F(w,h),BackgroundColor3=A,BackgroundTransparency=0},c),10) tx(b,"Skip R$ 15",z,F(0,0),UDim2.fromScale(1,1),{TextXAlignment=M,TextColor3=D}) end
local function spin(c,x,y,s,z) ic(c,S.MenuButtons.GeneticsButton.Icon.Image,s,x+s/2,y,A) tx(c,"1 free spin",z,F(x+s+10,y-20),F(160,40)) end
local function rows(c,x,y,w,h,s,z) for i,q in ipairs(Q) do local r=mk("Frame",{Position=F(x,y+(i-1)*h),Size=F(w,h)},c)
 mk("ImageLabel",{Image="rbxassetid://"..q[1],AnchorPoint=Vector2.new(.5,.5),Position=F(s/2,h/2),Size=F(s,s),ScaleType=Enum.ScaleType.Fit},r)
 tx(r,q[2],z,F(s+12,0),F(200,h),{TextTransparency=q[4] and .45 or 0}) tx(r,q[4] and "Done" or q[3],z,F(0,0),UDim2.fromScale(1,1),{TextXAlignment=R,TextColor3=q[4] and A or T,TextTransparency=q[4] and 0 or .2}) end end
function One() up.Visible=false local c=card(S,up.Position.X.Offset,664-up.Size.Y.Offset,420,up.Size.Y.Offset)
 dot(c,20,27.5) tx(c,"Daily",25,F(36,19),F(80,23),{TextColor3=A}) tx(c,"Latest update",25,F(104,19),F(160,23),{TextTransparency=.45}) tx(c,"7 hours left",23,F(20,20),F(380,23),{TextXAlignment=R,TextTransparency=.3})
 rows(c,20,60,380,54,44,31) mk("Frame",{Position=F(20,238),Size=F(380,1),BackgroundColor3=T,BackgroundTransparency=.9},c) spin(c,22,281,40,33) skip(c,F(400,281),116,46,30) end
function Two() local c=card(S.MenuButtons,5,-230,340,208)
 dot(c,18,23.5) tx(c,"Daily",25,F(34,15),F(80,23),{TextColor3=A}) tx(c,"7 hours left",22,F(18,16),F(304,23),{TextXAlignment=R,TextTransparency=.3})
 rows(c,18,44,304,35,32,27) mk("Frame",{Position=F(18,154),Size=F(304,1),BackgroundColor3=T,BackgroundTransparency=.9},c) spin(c,18,181,31,28) skip(c,F(322,181),96,37,26) end
function Three() local c=card(S,up.Position.X.Offset,226,420,100) c.BackgroundTransparency=1
 dot(c,20,20.5) tx(c,"Daily",25,F(36,12),F(80,23),{TextColor3=A}) ic(c,S.MenuButtons.GeneticsButton.Icon.Image,28,306,24,A) tx(c,"1 free spin",24,F(20,12),F(380,24),{TextXAlignment=R})
 local x=20 for i,q in ipairs(Q) do mk("ImageLabel",{Image="rbxassetid://"..q[1],AnchorPoint=Vector2.new(0,.5),Position=F(x,67),Size=F(32,32),ScaleType=Enum.ScaleType.Fit},c) tx(c,q[4] and "Done" or q[3],25,F(x+38,47),F(70,40),{TextColor3=q[4] and A or T}) x=x+({92,104,0})[i] end
 skip(c,F(400,67),96,38,26) end
local function at(t,f) task.delay(t,function() local ok,e=pcall(f) print("UI",t,ok,e) end) end
local hold=mk("Frame",{Size=F(2,2),ClipsDescendants=true},g) for _,n in ipairs({101,102,104,105,112,113,120}) do mk("ImageLabel",{Image=I(n),Size=F(2,2),ImageTransparency=.98},hold) end for _,n in ipairs({75522883477679,129088461418397,121214031929295,98526440420710}) do mk("ImageLabel",{Image="rbxassetid://"..n,Size=F(2,2),ImageTransparency=.98},hold) end
local function pl() for _,x in ipairs(g:GetDescendants()) do if x:IsA("ImageLabel") then if x.Image=="rbxassetid://78321346624602" then x.Image=I(109) elseif x.Image=="rbxassetid://140045288233909" then x.Image=I(106) end end end end pl()
at(.3,Home) at(1,Three)
