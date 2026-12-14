local SG=game:GetService("StarterGui")
local old=SG:FindFirstChild("MainMenu") if old then old:Destroy() end
local K=1.47
local function osw(w) return Font.new("rbxasset://fonts/families/Oswald.json",w) end
local function new(c,p,props) local o=Instance.new(c) for k,v in props do o[k]=v end o.Parent=p return o end
local WIDTHS={["THE HIT"]={30,42,30,17,42,21,30},PLAY={25,20,25,22},CREDITS={17,18,14,18,9,14,16}}
local function word(p,name,text,css,weight,color,gap,pos)
	local s=css*K>100 and 1.65 or 1
	local size=math.floor(css*K/s+0.5)
	local f=new("Frame",p,{Name=name,BackgroundTransparency=1,Position=pos})
	new("UIScale",f,{Scale=s})
	local x=0
	for i=1,#text do
		local ch=text:sub(i,i)
		local t=ch==" " and "\u{00A0}" or ch
		local wd=WIDTHS[text][i]
		new("TextLabel",f,{Name="L"..i,BackgroundTransparency=1,Position=UDim2.fromOffset(x,0),Size=UDim2.fromOffset(wd,size),Text=t,FontFace=osw(weight),TextSize=size,TextColor3=color})
		x+=wd+gap/s
	end
	f.Size=UDim2.fromOffset(x-gap/s,size)
	return f
end
local gui=new("ScreenGui",SG,{Name="MainMenu",IgnoreGuiInset=true,ScreenInsets=Enum.ScreenInsets.None,ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=10})
new("Frame",gui,{Name="Bg",BackgroundColor3=Color3.fromRGB(14,14,15),BorderSizePixel=0,Position=UDim2.fromScale(0,0),Size=UDim2.fromScale(1,1),ZIndex=0})
local cv=new("Frame",gui,{Name="Canvas",BackgroundTransparency=1,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(1280,720)})
new("UIScale",cv,{Name="Fit"})
local W=Color3.fromRGB(233,230,225)
local RED=Color3.fromRGB(216,69,42)
word(cv,"Title","THE HIT",112,Enum.FontWeight.Bold,W,2,UDim2.fromOffset(96,113))
local glow=new("Frame",cv,{Name="Glow",BackgroundTransparency=1,Position=UDim2.fromOffset(96,298),Size=UDim2.fromOffset(380,92)})
for i=1,8 do
	local e=i*4
	local g=new("Frame",glow,{Name="G"..i,BackgroundColor3=RED,BackgroundTransparency=0.985,BorderSizePixel=0,Position=UDim2.fromOffset(-e,-e+10),Size=UDim2.new(1,e*2,1,e*2)})
	new("UICorner",g,{CornerRadius=UDim.new(0,4+e)})
end
local play=new("TextButton",cv,{Name="Play",Text="",AutoButtonColor=false,BackgroundColor3=RED,BorderSizePixel=0,Position=UDim2.fromOffset(96,298),Size=UDim2.fromOffset(380,92)})
new("UICorner",play,{CornerRadius=UDim.new(0,4)})
word(play,"Label","PLAY",44,Enum.FontWeight.Bold,Color3.new(1,1,1),4,UDim2.fromOffset(26,9))
local AW,AH=21,30
local tri=new("Frame",play,{Name="Arrow",BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ClipsDescendants=true,Position=UDim2.fromOffset(329,31),Size=UDim2.fromOffset(AW,AH)})
local th=math.atan2(AH/2,AW)
local h=30
new("Frame",tri,{Name="M1",BackgroundColor3=RED,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(80,h*2),Rotation=math.deg(th),Position=UDim2.fromOffset(AW/2+h*math.sin(th),AH/4-h*math.cos(th))})
new("Frame",tri,{Name="M2",BackgroundColor3=RED,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(80,h*2),Rotation=-math.deg(th),Position=UDim2.fromOffset(AW/2+h*math.sin(th),AH*3/4+h*math.cos(th))})
local cred=new("TextButton",cv,{Name="Credits",Text="",AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.95,BorderSizePixel=0,Position=UDim2.fromOffset(96,402),Size=UDim2.fromOffset(380,64)})
new("UICorner",cred,{CornerRadius=UDim.new(0,4)})
new("UIStroke",cred,{Color=Color3.new(1,1,1),Transparency=0.88,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
word(cred,"Label","CREDITS",30,Enum.FontWeight.SemiBold,W,4,UDim2.fromOffset(26,10))
local fit=Instance.new("LocalScript") fit.Name="Fit" fit.Source=[==[local gui=script.Parent
local fit=gui:WaitForChild("Canvas"):WaitForChild("Fit")
local function update()
	local v=gui.AbsoluteSize
	if v.X>0 and v.Y>0 then fit.Scale=math.min(v.X/1280,v.Y/720) end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
update()
]==] fit.Parent=gui
SG.ScreenOrientation=Enum.ScreenOrientation.LandscapeSensor
return "ok"
