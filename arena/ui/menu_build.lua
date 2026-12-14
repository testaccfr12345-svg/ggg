local SG=game:GetService("StarterGui")
local old=SG:FindFirstChild("MainMenu") if old then old:Destroy() end
local function osw(w) return Font.new("rbxasset://fonts/families/Oswald.json",w) end
local function new(c,p,props) local o=Instance.new(c) for k,v in props do o[k]=v end o.Parent=p return o end
local function word(p,name,text,size,weight,color,gap,pos)
	local f=new("Frame",p,{Name=name,BackgroundTransparency=1,AutomaticSize=Enum.AutomaticSize.XY,Size=UDim2.new(),Position=pos})
	new("UIListLayout",f,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,gap),SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Center})
	for i=1,#text do
		local ch=text:sub(i,i)
		new("TextLabel",f,{Name="L"..i,LayoutOrder=i,BackgroundTransparency=1,AutomaticSize=Enum.AutomaticSize.XY,Size=UDim2.new(),Text=ch==" " and "\u{00A0}" or ch,FontFace=osw(weight),TextSize=size,TextColor3=color})
	end
	return f
end
local gui=new("ScreenGui",SG,{Name="MainMenu",IgnoreGuiInset=true,ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=10})
new("Frame",gui,{Name="Bg",BackgroundColor3=Color3.fromRGB(14,14,15),BorderSizePixel=0,Size=UDim2.fromScale(1,1)})
local cv=new("Frame",gui,{Name="Canvas",BackgroundTransparency=1,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(1280,720)})
new("UIScale",cv,{Name="Fit"})
local W=Color3.fromRGB(233,230,225)
word(cv,"Title","THE HIT",112,Enum.FontWeight.Bold,W,2,UDim2.fromOffset(96,140))
local glow=new("Frame",cv,{Name="Glow",BackgroundTransparency=1,Position=UDim2.fromOffset(96,298),Size=UDim2.fromOffset(380,92)})
for i=1,8 do
	local e=i*4
	local g=new("Frame",glow,{Name="G"..i,BackgroundColor3=Color3.fromRGB(216,69,42),BackgroundTransparency=1-0.035,BorderSizePixel=0,Position=UDim2.fromOffset(-e,-e+10),Size=UDim2.new(1,e*2,1,e*2)})
	new("UICorner",g,{CornerRadius=UDim.new(0,4+e)})
end
local play=new("TextButton",cv,{Name="Play",Text="",AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(216,69,42),BorderSizePixel=0,Position=UDim2.fromOffset(96,298),Size=UDim2.fromOffset(380,92)})
new("UICorner",play,{CornerRadius=UDim.new(0,4)})
word(play,"Label","PLAY",44,Enum.FontWeight.Bold,Color3.new(1,1,1),4,UDim2.fromOffset(26,17))
local tri=new("CanvasGroup",play,{Name="Arrow",BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Position=UDim2.fromOffset(329,32),Size=UDim2.fromOffset(20,28)})
local ang=math.deg(math.atan2(14,20))
for _,s in {1,-1} do
	new("Frame",tri,{BackgroundColor3=Color3.fromRGB(216,69,42),BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,s==1 and 1 or 0),Position=UDim2.fromOffset(0,14),Size=UDim2.fromOffset(80,40),Rotation=s*ang})
end
return "ok"
