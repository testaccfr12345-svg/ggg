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
 at("PlayButton",5,-76) at("CustomizeButton",5,-10) at("GeneticsButton",5,56) at("ShopButton",179,56) at("SettingsButton",5,122) at("SupportButton",179,122) at("AchievementsButton",5,188)
 local b=m.AchievementsButton:Clone() b.Name="LB" b.Position=F(5,254) b.Icon.Image=I(105) b.Icon.Size=F(30,30) b.Label.Text="Leaderboard" b.Parent=m
 print("UIW",m.CustomizeButton.Size,m.PlayButton.Size,m.AbsolutePosition,m.AbsoluteSize,m.ClipsDescendants)
 local d=mk("Frame",{Name="Daily",Position=F(5,-292),Size=F(340,200)},m)
 tx(d,"Daily",38,F(2,0),F(120,40)) tx(d,"1 / 3",28,F(0,2),U(1,-2,0,40),{TextXAlignment=R,TextTransparency=.15})
 for i,q in ipairs({{75522883477679,"Catch fish","5 / 5",true},{129088461418397,"Collect planks","26 / 40"},{121214031929295,"Cook steaks","0 / 3"}}) do
  local r=mk("Frame",{Position=F(0,42+(i-1)*37),Size=F(340,37)},d)
  mk("ImageLabel",{Image="rbxassetid://"..q[1],AnchorPoint=Vector2.new(.5,.5),Position=F(18,18),Size=F(33,33),ScaleType=Enum.ScaleType.Fit},r)
  tx(r,q[2],28,F(46,0),F(170,37),{TextTransparency=q[4] and .4 or 0}) tx(r,q[4] and "Done" or q[3],28,F(0,0),U(1,-2,1,0),{TextXAlignment=R,TextColor3=q[4] and A or T,TextTransparency=q[4] and 0 or .15}) end
 local r=mk("Frame",{Position=F(0,157),Size=F(340,40)},d) ic(r,m.GeneticsButton.Icon.Image,34,18,20,A) tx(r,"1 free spin",28,F(46,0),F(150,40),{TextColor3=A})
 local b=rnd(mk("Frame",{AnchorPoint=Vector2.new(1,.5),Position=U(1,0,.5,0),Size=F(88,36),BackgroundColor3=P,BackgroundTransparency=.3},r),10) stroke(b,T,.84)
 tx(b,"Skip",26,F(12,0),F(44,36)) ic(b,I(120),20,60,18,A) tx(b,"9",26,F(0,0),U(1,-9,1,0),{TextXAlignment=R,TextColor3=A}) end
local function at(t,f) task.delay(t,function() local ok,e=pcall(f) print("UI",t,ok,e) end) end
local hold=mk("Frame",{Size=F(2,2),ClipsDescendants=true},g) for _,n in ipairs({101,102,104,105,112,113,120}) do mk("ImageLabel",{Image=I(n),Size=F(2,2),ImageTransparency=.98},hold) end for _,n in ipairs({75522883477679,129088461418397,121214031929295,98526440420710}) do mk("ImageLabel",{Image="rbxassetid://"..n,Size=F(2,2),ImageTransparency=.98},hold) end
local function pl() for _,x in ipairs(g:GetDescendants()) do if x:IsA("ImageLabel") then if x.Image=="rbxassetid://78321346624602" then x.Image=I(109) elseif x.Image=="rbxassetid://140045288233909" then x.Image=I(106) end end end end pl()
at(.3,Home)
