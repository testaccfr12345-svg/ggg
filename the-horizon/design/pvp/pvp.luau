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
txt(page,"Pick a server and fight.",24,at(0,42),UDim2.new(1,0,0,25))
local men=game.ReplicatedStorage:WaitForChild("Cavemen")
local LIST={{7,"Kova","14 kills",.12},{10,"mudfoot","9 kills",.3},{3,"Nilo","4 kills",-.3}}
local TOP,H=262,186
for i,m in ipairs(LIST) do
	local x=(i-1)*261 local full=m[1]>=10 local on=i==1
	local vh=172
	local v=mk("ViewportFrame",{AnchorPoint=Vector2.new(.5,1),Position=at(x+125,TOP+6),Size=at(vh*1.7,vh),Ambient=Color3.fromRGB(150,142,132),LightColor=Color3.fromRGB(255,226,188),LightDirection=Vector3.new(-.6,-.7,.7),ImageTransparency=full and .55 or 0},page)
	local rig=men:WaitForChild("Player"..i):Clone() rig.Parent=mk("WorldModel",{},v)
	local head=rig:WaitForChild("Head").CFrame local aim=head.Position+Vector3.new(0,-.72,0)
	local cam=mk("Camera",{FieldOfView=20},v) cam.CFrame=CFrame.lookAt(aim+(head.LookVector+head.RightVector*m[4]).Unit*12.2+Vector3.new(0,.5,0),aim) v.CurrentCamera=cam
	local c=rnd(mk("Frame",{Position=at(x,TOP),Size=at(250,H),BackgroundColor3=Color3.fromRGB(44,54,48),BackgroundTransparency=0},page),12)
	mk("UIStroke",{Color=TEXT,Transparency=.86,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},c)
	if on then cream(c,12,.5) end
	local dim=full and .55 or 0
	txt(c,"Server "..i,36,at(18,10),at(214,38),{TextTransparency=dim})
	txt(c,full and "Full" or m[1].." / 10 players",28,at(18,48),at(214,30),{TextTransparency=full and .4 or .1})
	mk("Frame",{Position=at(18,94),Size=at(214,1),BackgroundColor3=TEXT,BackgroundTransparency=.85},c)
	txt(c,"Best fighter",22,at(18,103),at(214,24),{TextTransparency=full and .6 or .35})
	txt(c,m[2],30,at(18,129),at(130,40),{TextTransparency=dim})
	txt(c,m[3],26,at(18,129),at(214,40),{TextXAlignment=R,TextTransparency=dim})
end
txt(page,"10 players max in each server.",24,at(0,472),UDim2.new(1,-276,0,60),{TextTransparency=.28})
local f=rnd(mk("Frame",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,472),Size=at(260,60),BackgroundColor3=ACCENT,BackgroundTransparency=0},page),12)
txt(f,"Join server 1",36,at(0,-1),UDim2.fromScale(1,1),{TextXAlignment=C,TextColor3=DARK})
print("PVPOK")
