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
txt(page,"Pick a server and fight. 10 players max.",24,at(0,42),UDim2.new(1,0,0,25))
for i,n in ipairs({7,10,3}) do
	local full=n>=10
	local c=rnd(mk("Frame",{Position=at(0,92+(i-1)*120),Size=UDim2.new(1,0,0,108),BackgroundColor3=WHITE,BackgroundTransparency=full and .975 or .95},page),12)
	if i==1 then cream(c,12) end
	txt(c,"Server "..i,40,at(24,0),at(300,106),{TextTransparency=full and .6 or 0})
	txt(c,full and "Full" or n.." / 10 players",32,at(0,0),UDim2.new(1,-24,0,106),{TextXAlignment=R,TextTransparency=full and .6 or .1})
end
local f=rnd(mk("Frame",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,472),Size=at(260,60),BackgroundColor3=ACCENT,BackgroundTransparency=0},page),12)
txt(f,"Join server 1",36,at(0,-1),UDim2.fromScale(1,1),{TextXAlignment=C,TextColor3=DARK})
print("PVPOK")
