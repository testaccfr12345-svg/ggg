local Players = game:GetService("Players")
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
for _, g in ipairs(pg:GetChildren()) do if g:IsA("ScreenGui") then g.Enabled = false end end
local PICK = workspace:GetAttribute("Pick") or 1
local TEXT, DARK, ACCENT, PANEL = Color3.fromRGB(237,232,220), Color3.fromRGB(27,26,20), Color3.fromRGB(233,185,73), Color3.fromRGB(16,21,19)
local INK = Color3.fromRGB(58,36,18)
local FONT = Enum.Font.PatrickHand
local gui = Instance.new("ScreenGui") gui.Name="HorizonSpawnMap" gui.IgnoreGuiInset=true gui.DisplayOrder=500 gui.Parent=pg
local function new(c,p,par) local i=Instance.new(c) for k,v in pairs(p) do i[k]=v end i.Parent=par return i end
local function text(par,t,size,x,y,w,h,extra)
	local p={BackgroundTransparency=1,Font=FONT,Text=t,TextSize=size,TextColor3=TEXT,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),TextXAlignment=Enum.TextXAlignment.Left}
	for k,v in pairs(extra or {}) do p[k]=v end
	return new("TextLabel",p,par)
end
local bg=new("ImageLabel",{BackgroundColor3=Color3.new(),BorderSizePixel=0,Image="rbxassetid://990000003",ImageColor3=Color3.fromRGB(74,66,56),Size=UDim2.fromScale(1,1),ScaleType=Enum.ScaleType.Crop},gui)
local root=new("Frame",{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(1920,1080)},gui)
new("UIScale",{Scale=math.min(workspace.CurrentCamera.ViewportSize.Y/1080,workspace.CurrentCamera.ViewportSize.X/1920)},root)
local MH=1030 local K=MH/1826 local MW=1640*K
local map=new("ImageLabel",{BackgroundTransparency=1,Image="rbxassetid://990000002",Position=UDim2.fromOffset(1920-MW-84,25),Size=UDim2.fromOffset(MW,MH)},root)
local PLACES={
	{name="Grass island",level="Easy",x=981,y=1167,r=46,temp="22° in the day, 12° at night",live="Deer, rabbits, cows and goats",risk="Watch out for wolves and bears"},
	{name="Jungle",level="Medium",x=1213,y=1382,r=74,temp="29° in the day, 22° at night",live="Chimps, pandas and capybaras",risk="Watch out for tigers and crocodiles"},
	{name="Savannah",level="Hard",x=920,y=1475,r=80,side=true,temp="31° in the day, 17° at night",live="Elephants, giraffes and buffalo",risk="Watch out for lions and hippos"},
	{name="Swamp",level="Hard",x=1378,y=964,r=74,temp="25° in the day, 15° at night",live="Capybaras and beavers",risk="Watch out for crocodiles and hippos"},
}
local X,W=104,720
text(root,"Where do you wake up?",62,X+4,112,W,70)
local list=new("Frame",{BackgroundColor3=PANEL,BackgroundTransparency=.32,BorderSizePixel=0,Position=UDim2.fromOffset(X,204),Size=UDim2.fromOffset(W,4*98)},root)
new("UICorner",{CornerRadius=UDim.new(0,14)},list)
for i,p in ipairs(PLACES) do
	local on=i==PICK
	if on then
		local s=new("Frame",{BackgroundColor3=TEXT,BorderSizePixel=0,Position=UDim2.fromOffset(0,(i-1)*98),Size=UDim2.fromOffset(W,98)},list)
		new("UICorner",{CornerRadius=UDim.new(0,14)},s)
		new("UIGradient",{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,.97),NumberSequenceKeypoint.new(1,.7)})},s)
	end
	if i>1 then new("Frame",{BackgroundColor3=TEXT,BackgroundTransparency=.88,BorderSizePixel=0,Position=UDim2.fromOffset(28,(i-1)*98),Size=UDim2.fromOffset(W-56,1)},list) end
	text(list,p.name,42,30,(i-1)*98,420,98,{TextTransparency=on and 0 or .22})
	text(list,p.level,34,W-230,(i-1)*98,200,98,{TextXAlignment=Enum.TextXAlignment.Right,TextTransparency=on and .1 or .42})
	local lab=text(map,p.name,on and 34 or 29,p.side and (p.x+p.r)*K+2 or p.x*K-150,p.side and p.y*K-18 or (p.y+p.r)*K-2,300,36,{TextXAlignment=p.side and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,TextColor3=INK,TextTransparency=on and 0 or .12})
	if on then
		new("ImageLabel",{BackgroundTransparency=1,Image="rbxassetid://990000004",AnchorPoint=Vector2.new(.5,1),Rotation=180,Position=UDim2.fromOffset(p.x*K,(p.y-p.r)*K+4),Size=UDim2.fromOffset(52,52),ImageRectOffset=Vector2.new(256,0),ImageRectSize=Vector2.new(256,256),ImageColor3=Color3.fromRGB(176,40,28)},map)
	end
end
for _,f in ipairs({{"Desert",380,1475},{"Arctic",820,345}}) do
	text(map,f[1],25,f[2]*K-150,f[3]*K,300,30,{TextXAlignment=Enum.TextXAlignment.Center,TextColor3=INK,TextTransparency=.45})
end
local p=PLACES[PICK]
local info=new("Frame",{BackgroundColor3=PANEL,BackgroundTransparency=.32,BorderSizePixel=0,Position=UDim2.fromOffset(X,614),Size=UDim2.fromOffset(W,212)},root)
new("UICorner",{CornerRadius=UDim.new(0,14)},info)
text(info,p.temp,34,30,16,W-60,60)
text(info,p.live,34,30,76,W-60,60)
text(info,p.risk,34,30,136,W-60,60,{TextColor3=ACCENT})
local b=new("TextButton",{BackgroundColor3=ACCENT,BorderSizePixel=0,AutoButtonColor=false,Font=FONT,Text="Wake up here",TextSize=44,TextColor3=DARK,Position=UDim2.fromOffset(X,844),Size=UDim2.fromOffset(W,100)},root)
new("UICorner",{CornerRadius=UDim.new(0,12)},b)
text(root,"You can reach the other islands by raft",28,X,958,W,40,{TextXAlignment=Enum.TextXAlignment.Center,TextTransparency=.35})
