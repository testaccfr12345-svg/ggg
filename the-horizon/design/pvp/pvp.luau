local p=Instance.new("Part") p.Anchored=true p.CanCollide=false p.Transparency=1 p.Parent=workspace
local g=Instance.new("SurfaceGui") g.Face=Enum.NormalId.Back g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize g.CanvasSize=Vector2.new(1920,1080) g.LightInfluence=0 g.Parent=p
local i=Instance.new("ImageLabel") i.BorderSizePixel=0 i.Size=UDim2.fromScale(1,1) i.Image="rbxassetid://990000001" i.Parent=g
game:GetService("RunService").RenderStepped:Connect(function() local c=workspace.CurrentCamera local h=2*30*math.tan(math.rad(c.FieldOfView)/2) p.Size=Vector3.new(h*16/9,h,.05) p.CFrame=c.CFrame*CFrame.new(0,0,-30) end)

local lp=game.Players.LocalPlayer
local g=lp.PlayerGui:WaitForChild("HorizonLobby")
local TEXT,DARK,ACCENT,WHITE,BLACK=Color3.fromRGB(237,232,220),Color3.fromRGB(27,26,20),Color3.fromRGB(233,185,73),Color3.new(1,1,1),Color3.new()
local tabs=g.Lobby:FindFirstChild("PlayTabs",true)
local new=g.Lobby:FindFirstChild("NewWorld",true)
local content=new.Parent
local at=UDim2.fromOffset
local function mk(c,p,par) local i=Instance.new(c) if i:IsA("GuiObject") then i.BorderSizePixel=0 i.BackgroundTransparency=1 end for k,v in pairs(p) do i[k]=v end i.Parent=par return i end
local function rnd(i,r) mk("UICorner",{CornerRadius=UDim.new(0,r)},i) return i end
local function txt(par,t,s,pos,area,more) local p={Font=Enum.Font.PatrickHand,Text=t,TextSize=s,TextColor3=TEXT,Position=pos,Size=area,TextXAlignment=Enum.TextXAlignment.Left} for k,v in pairs(more or {}) do p[k]=v end return mk("TextLabel",p,par) end
local C,R=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function cream(par,r,top) local s=rnd(mk("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=TEXT,BackgroundTransparency=0,ZIndex=0},par),r) mk("UIGradient",{Rotation=-90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,top or .65),NumberSequenceKeypoint.new(.75,1),NumberSequenceKeypoint.new(1,1)})},s) end
new.Visible=false
local nav=tabs.Parent
for _,c in ipairs(nav:GetChildren()) do if c:IsA("TextLabel") and c.TextSize<30 then c.Text="Survive alone, with friends, or fight players." end end
local nt=tabs.NewworldTab
nt.BackgroundColor3=WHITE nt.BackgroundTransparency=.93
for _,d in ipairs(nt:GetDescendants()) do if d:IsA("TextLabel") then d.TextColor3=TEXT elseif d:IsA("ImageLabel") then d.ImageColor3=TEXT end end
for _,d in ipairs(nt:GetDescendants()) do if d:IsA("UIStroke") then d:Destroy() elseif d:IsA("ImageLabel") then d.Image="rbxassetid://990000003" d.Size=at(26,26) end end
tabs.Size=UDim2.new(1,-40,0,248)
local b=rnd(mk("TextButton",{Name="PvpTab",LayoutOrder=99,Position=at(0,192),Size=UDim2.new(1,0,0,56),BackgroundColor3=ACCENT,BackgroundTransparency=0,AutoButtonColor=false,Text=""},tabs),12)
mk("ImageLabel",{Image="rbxassetid://990000002",AnchorPoint=Vector2.new(.5,.5),Position=at(28,28),Size=at(28,28),ImageColor3=DARK},b)
txt(b,"PvP",30,at(51,0),UDim2.new(1,-56,1,0),{TextColor3=DARK})
local page=mk("Frame",{Name="Pvp",Position=at(24,20),Size=UDim2.new(1,-48,0,532)},content)
txt(page,"PvP",41,at(0,0),UDim2.new(1,0,0,40))
txt(page,"Fight other players. Last one standing wins.",24,at(0,42),UDim2.new(1,0,0,25))
local men=game.ReplicatedStorage:WaitForChild("Cavemen")
local BASE=318
local function side(x,who,name,line,dark,turn)
	local w,h=361,74
	local vh=170
	local v=mk("ViewportFrame",{AnchorPoint=Vector2.new(.5,1),Position=at(x+w/2,BASE-h+6),Size=at(vh*1.7,vh),Ambient=Color3.fromRGB(150,142,132),LightColor=Color3.fromRGB(255,226,188),LightDirection=Vector3.new(-.6,-.7,.7),ImageColor3=dark and BLACK or WHITE,ImageTransparency=dark and .45 or 0},page)
	local rig=men:WaitForChild(who):Clone() rig.Parent=mk("WorldModel",{},v)
	local head=rig:WaitForChild("Head").CFrame local aim=head.Position+Vector3.new(0,-.72,0)
	local cam=mk("Camera",{FieldOfView=20},v) cam.CFrame=CFrame.lookAt(aim+(head.LookVector+head.RightVector*turn).Unit*12.2+Vector3.new(0,.5,0),aim) v.CurrentCamera=cam
	local c=rnd(mk("Frame",{Position=at(x,BASE-h),Size=at(w,h),BackgroundColor3=Color3.fromRGB(44,54,48),BackgroundTransparency=0},page),12)
	mk("UIStroke",{Color=TEXT,Transparency=.86,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},c)
	if not dark then cream(c,12,.5) end
	txt(c,name,33,at(18,7),at(w-36,33),{TextTransparency=dark and .35 or 0})
	txt(c,line,24,at(18,40),at(w-36,24),{TextTransparency=dark and .5 or .15})
end
side(0,"Player1","You","12 wins, 5 losses",false,.45)
side(411,"Player2","Nobody yet","Tap Find match",true,-.45)
txt(page,"vs",34,at(361,BASE-74),at(50,72),{TextXAlignment=C,TextTransparency=.35})
txt(page,"Mode",26,at(0,333),UDim2.new(1,0,0,26))
local row=mk("Frame",{Position=at(0,365),Size=UDim2.new(1,0,0,80)},page)
for i,m in ipairs({{"1v1","One against one"},{"2v2","Bring a friend"},{"Everyone","8 players, no teams"}}) do
	local k=rnd(mk("Frame",{Size=UDim2.new(1/3,-20/3,1,0),Position=UDim2.new((i-1)/3,(i-1)*10/3,0,0),BackgroundColor3=WHITE,BackgroundTransparency=.95},row),12)
	if i==1 then cream(k,12) end
	txt(k,m[1],35,at(18,6),UDim2.new(1,-26,0,35)) txt(k,m[2],23,at(18,42),UDim2.new(1,-26,0,23),{TextTransparency=.28})
end
txt(page,"Same weapons for everyone. Your worlds stay safe.",24,at(0,472),UDim2.new(1,-276,0,60),{TextTransparency=.28,TextWrapped=true})
local f=rnd(mk("Frame",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,472),Size=at(260,60),BackgroundColor3=ACCENT,BackgroundTransparency=0},page),12)
txt(f,"Find match",36,at(0,-1),UDim2.fromScale(1,1),{TextXAlignment=C,TextColor3=DARK})
print("PVPOK")
