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
 for i,t in ipairs({{I(101),"Most played"},{HEART,"Most donated",36},{I(113),"Most days",29},{I(104),"Zombies killed",29},{I(102),"Fish caught",30}}) do local on=i==1 local b=rnd(mk("Frame",{Position=F(20,118+(i-1)*64),Size=U(1,-40,0,56),BackgroundColor3=on and A or W,BackgroundTransparency=on and 0 or .93},n),12) ic(b,t[1],t[3] or 27,28,28,on and D or T) tx(b,t[2],30,F(51,0),U(1,-60,1,0),{TextColor3=on and D or T}) end
 for _,x in ipairs(pg:GetDescendants()) do
  if x:IsA("TextLabel") then if x.Text=="Leaderboard" then x.Text="Most played" elseif x.Text=="412" or x.Text=="367" or x.Text=="331" then x.Text=x.Text.." hours" for _,q in ipairs(x.Parent:GetChildren()) do if q:IsA("ImageLabel") then q.Visible=false end end end
  elseif x.Name=="Prize" then x.Visible=false end end
 local y=pg:FindFirstChild("You",true) for _,x in ipairs(y:GetDescendants()) do if x:IsA("TextButton") then x.Visible=false elseif x:IsA("TextLabel") and string.find(x.Text,"board") then x.Text="Keep playing to climb up" elseif x:IsA("TextLabel") and x.Text=="0" then x.Text="38 hours" x.Parent.Position=U(1,-20,.5,0) for _,q in ipairs(x.Parent:GetChildren()) do if q:IsA("ImageLabel") then q.Visible=false end end elseif x.Name=="Rank" then x.Visible=true x.Text="#214" x.Position=F(68+92,19) elseif x:IsA("TextLabel") and x.Position==F(68,4) then x.Text="You" x.Size=F(200,30) end end
 for _,x in ipairs(y:GetDescendants()) do if x.Name=="Rank" then x.Position=F(114,19) end end
end

function Ten()
 local n,c=pages() local pg=c:FindFirstChild("TopSupporters",true) local bd=pg:FindFirstChild("Board",true) local pod=bd:FindFirstChild("Podium",true) local gr=bd:FindFirstChild("Ground",true)
 pod.Size=F(400,348) pod.Position=U(0,200,1,-3) gr.Size=F(400,3)
 for k,x in pairs({Second=0,First=136,Third=272}) do local col=pod:FindFirstChild(k) col.Position=F(x,0) col.Size=F(128,348) local p=col:FindFirstChild("Pedestal") p.Size=F(128,p.Size.Y.Offset) local pl=col:FindFirstChild("Player") pl.Position=F(-36,pl.Position.Y.Offset) local nm=pl:FindFirstChild("Name") if nm then nm.Size=F(126,30) end end
 local PS=game:GetService("Players")
 local E={{"Brambleroot",268,1000001},{"saltyraft",240,1000002},{"Junia",197,1000010},{"oldspear",181,1000020},{"Tavi",164,1000030},{"driftwood",152,1000040},{"Marlo",139,1000003}}
 local bx=mk("Frame",{Name="Rest",Position=F(420,52),Size=F(352,404)},pg)
 for i,e in ipairs(E) do local r=rnd(mk("Frame",{Position=F(0,(i-1)*58.6),Size=F(352,52),BackgroundColor3=W,BackgroundTransparency=.94},bx),12)
  tx(r,tostring(i+3),30,F(4,0),F(44,52),{TextXAlignment=M,TextTransparency=.3})
  local av=rnd(mk("ImageLabel",{Position=F(52,7),Size=F(38,38),BackgroundColor3=Color3.new(),BackgroundTransparency=.75},r),19) local ok,img=pcall(PS.GetUserThumbnailAsync,PS,e[3],Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150) if ok then av.Image=img end print("TH",i,ok,img)
  tx(r,e[1],30,F(102,0),F(150,52)) tx(r,e[2].." hours",26,F(0,0),U(1,-14,1,0),{TextXAlignment=R,TextColor3=A}) end end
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
local function at(t,f) task.delay(t,function() local ok,e=pcall(f) print("UI",t,ok,e) end) end
local hold=mk("Frame",{Size=F(2,2),ClipsDescendants=true},g) for _,n in ipairs({101,102,104,105,112,113}) do mk("ImageLabel",{Image=I(n),Size=F(2,2),ImageTransparency=.98},hold) end for _,n in ipairs({75522883477679,129088461418397,121214031929295}) do mk("ImageLabel",{Image="rbxassetid://"..n,Size=F(2,2),ImageTransparency=.98},hold) end
local function pl() for _,x in ipairs(g:GetDescendants()) do if x:IsA("ImageLabel") then if x.Image=="rbxassetid://78321346624602" then x.Image=I(109) elseif x.Image=="rbxassetid://140045288233909" then x.Image=I(106) end end end end pl()
at(13,Board) at(13.3,Ten)
