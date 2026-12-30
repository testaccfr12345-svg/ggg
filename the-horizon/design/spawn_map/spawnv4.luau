local Players = game:GetService("Players")
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
for _, g in ipairs(pg:GetChildren()) do if g:IsA("ScreenGui") then g.Enabled = false end end
local PICK = 1
local TEXT, DARK, ACCENT, PANEL = Color3.fromRGB(237,232,220), Color3.fromRGB(27,26,20), Color3.fromRGB(233,185,73), Color3.fromRGB(16,21,19)
local INK = Color3.fromRGB(48,29,14)
local FONT = Enum.Font.PatrickHand
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local function new(c,p,par) local i=Instance.new(c) for k,v in pairs(p) do i[k]=v end i.Parent=par return i end
local function text(par,t,size,x,y,w,h,extra)
	local p={BackgroundTransparency=1,Font=FONT,Text=t,TextSize=size,TextColor3=TEXT,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),TextXAlignment=LEFT}
	for k,v in pairs(extra or {}) do p[k]=v end
	return new("TextLabel",p,par)
end
local vp=workspace.CurrentCamera.ViewportSize
local S=vp.Y/1080 local VW=vp.X/S
local gui=new("ScreenGui",{Name="HorizonSpawnMap",IgnoreGuiInset=true,DisplayOrder=500},pg)
local root=new("Frame",{BackgroundColor3=Color3.fromRGB(120,92,58),BorderSizePixel=0,Size=UDim2.fromOffset(VW,1080)},gui)
new("UIScale",{Scale=S},root)
local PLACES={
	{name="Grass island",level="Easy",x=983,y=1168,r=48,img=5,rows={{"Weather","22° day, 12° night"},{"Animals","Deer, rabbits, cows, goats"},{"Danger","Wolves and bears"}}},
	{name="Jungle",level="Medium",x=1217,y=1380,r=74,img=6,rows={{"Weather","29° day, 22° night"},{"Animals","Chimps, pandas, capybaras"},{"Danger","Tigers and crocodiles"}}},
	{name="Savannah",level="Hard",x=918,y=1475,r=80,img=7,side=true,rows={{"Weather","31° day, 17° night"},{"Animals","Elephants, giraffes, buffalo"},{"Danger","Lions and hippos"}}},
	{name="Swamp",level="Hard",x=1380,y=963,r=72,img=8,rows={{"Weather","25° day, 15° night"},{"Animals","Capybaras and beavers"},{"Danger","Crocodiles and hippos"}}},
}
local X,W=84,640
local sel=PLACES[PICK]
local K=1080/1640
local X0,Y0,IW,IH=52,62,1538,1702
local mx=(X+W+VW)/2-818*K
local my=540-908*K
local map=new("Frame",{BackgroundTransparency=1,Position=UDim2.fromOffset(mx,my),Size=UDim2.fromOffset(1640*K,1826*K)},root)
new("ImageLabel",{BackgroundTransparency=1,Image="rbxassetid://990000002",Position=UDim2.fromOffset((X0-IW-260)*K,Y0*K),Size=UDim2.fromOffset((IW*3+260)*K,IH*K)},map)
for _,f in ipairs({{"Desert",380,1480},{"Arctic",820,330}}) do
	text(map,f[1],30,f[2]*K-150,f[3]*K,300,34,{TextXAlignment=CENTER,TextColor3=INK,TextTransparency=.3})
end
for i,p in ipairs(PLACES) do
	local on=i==PICK
	local up=p.side
	text(map,p.name,on and 40 or 34,up and (p.x-p.r)*K-396 or p.x*K-200,up and 1418*K-22 or (p.y+p.r)*K,400,44,{TextXAlignment=up and RIGHT or CENTER,TextColor3=INK})
	if on then
		new("ImageLabel",{BackgroundTransparency=1,Image="rbxassetid://990000004",AnchorPoint=Vector2.new(.5,1),Rotation=180,Position=UDim2.fromOffset(p.x*K,(p.y-p.r)*K+6),Size=UDim2.fromOffset(68,68),ImageRectOffset=Vector2.new(256,0),ImageRectSize=Vector2.new(256,256),ImageColor3=Color3.fromRGB(176,40,28)},map)
	end
end
local H=104
local CH=92+4*H+202
local soft=new("ImageLabel",{BackgroundTransparency=1,Image="rbxassetid://990000003",ImageColor3=Color3.fromRGB(255,255,255),Position=UDim2.fromOffset(X,104),Size=UDim2.fromOffset(W,CH),ImageRectOffset=Vector2.new((X-mx)/K-X0+IW+260,(104-my)/K-Y0),ImageRectSize=Vector2.new(W/K,CH/K)},root)
new("UICorner",{CornerRadius=UDim.new(0,14)},soft)
local card=new("Frame",{BackgroundColor3=PANEL,BackgroundTransparency=.32,BorderSizePixel=0,Position=UDim2.fromOffset(X,104),Size=UDim2.fromOffset(W,92+4*H+202)},root)
new("UICorner",{CornerRadius=UDim.new(0,14)},card)
text(card,"Where do you wake up?",50,30,8,W-60,80)
local function line(y) new("Frame",{BackgroundColor3=TEXT,BackgroundTransparency=.88,BorderSizePixel=0,Position=UDim2.fromOffset(28,y),Size=UDim2.fromOffset(W-56,1)},card) end
for i,p in ipairs(PLACES) do
	local on,y=i==PICK,92+(i-1)*H
	if on then
		local s=new("Frame",{BackgroundColor3=TEXT,BorderSizePixel=0,Position=UDim2.fromOffset(0,y),Size=UDim2.fromOffset(W,H)},card)
		new("UIGradient",{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,.97),NumberSequenceKeypoint.new(1,.7)})},s)
	end
	line(y)
	new("ImageLabel",{BackgroundTransparency=1,Image="rbxassetid://99000000"..p.img,Position=UDim2.fromOffset(28,y+12),Size=UDim2.fromOffset(80,80),ImageTransparency=on and 0 or .1},card)
	text(card,p.name,42,132,y,320,H,{TextTransparency=on and 0 or .08})
	text(card,p.level,34,W-230,y,200,H,{TextXAlignment=RIGHT,TextTransparency=on and 0 or .22})
end
local y=92+4*H line(y)
for i,r in ipairs(sel.rows) do
	local bad=r[1]=="Danger"
	text(card,r[1],33,30,y+14+(i-1)*58,140,58,{TextTransparency=.25})
	text(card,r[2],33,170,y+14+(i-1)*58,W-200,58,{TextColor3=bad and ACCENT or TEXT})
end
local b=new("TextButton",{BackgroundColor3=ACCENT,BorderSizePixel=0,AutoButtonColor=false,Font=FONT,Text="Wake up here",TextSize=64,TextColor3=DARK,Position=UDim2.fromOffset(X,104+92+4*H+202+18),Size=UDim2.fromOffset(W,108)},root)
new("UICorner",{CornerRadius=UDim.new(0,12)},b)
