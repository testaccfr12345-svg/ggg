local SG=game:GetService("StarterGui")
local old=SG:FindFirstChild("MainMenu") if old then old:Destroy() end
local K=1.47
local function osw(w) return Font.new("rbxasset://fonts/families/Oswald.json",w) end
local function new(c,p,props) local o=Instance.new(c) for k,v in props do o[k]=v end o.Parent=p return o end
local WIDTHS={["THE HIT"]={30,42,30,17,42,21,30},PLAY={25,20,25,22},CREDITS={17,18,14,18,9,14,16},CHAPTERS={17,19,17,17,14,14,18,16},PAYBACK={29,28,25,30,28,28,29},["???"]={25,25,25}}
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
local function flash(p,z)
	local f=new("Frame",p,{Name="Flash",BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.fromScale(1,1),ZIndex=z})
	new("UICorner",f,{CornerRadius=UDim.new(0,4)})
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
flash(play,3)
local cred=new("TextButton",cv,{Name="Credits",Text="",AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.95,BorderSizePixel=0,Position=UDim2.fromOffset(96,402),Size=UDim2.fromOffset(380,64)})
new("UICorner",cred,{CornerRadius=UDim.new(0,4)})
new("UIStroke",cred,{Color=Color3.new(1,1,1),Transparency=0.88,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
word(cred,"Label","CREDITS",30,Enum.FontWeight.SemiBold,W,4,UDim2.fromOffset(26,10))
flash(cred,3)
local DARK=Color3.fromRGB(22,22,23)
local GREY=Color3.fromRGB(74,72,70)
local ch=new("Frame",gui,{Name="Chapters",Visible=false,BackgroundTransparency=1,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(1280,720)})
new("UIScale",ch,{Name="Fit"})
local back=new("TextButton",ch,{Name="Back",Text="",AutoButtonColor=false,BackgroundTransparency=1,Position=UDim2.fromOffset(86,48),Size=UDim2.fromOffset(250,64)})
local chev=new("Frame",back,{Name="Chevron",BackgroundTransparency=1,Position=UDim2.fromOffset(11.5,20),Size=UDim2.fromOffset(18,28)})
for _,s in {1,-1} do
	new("Frame",chev,{BackgroundColor3=W,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(9,14-s*5.6),Size=UDim2.fromOffset(18,4),Rotation=-s*45})
end
word(back,"Label","CHAPTERS",30,Enum.FontWeight.SemiBold,W,3,UDim2.fromOffset(44,12))
local function card(name,x,fade)
	local c=new("CanvasGroup",ch,{Name=name,BackgroundColor3=DARK,BorderSizePixel=0,Position=UDim2.fromOffset(x,190),Size=UDim2.fromOffset(500,380)})
	new("UICorner",c,{CornerRadius=UDim.new(0,4)})
	new("ImageLabel",c,{Name="Pic",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Image="",ScaleType=Enum.ScaleType.Crop})
	local g=new("Frame",c,{Name="Fade",BackgroundColor3=DARK,BorderSizePixel=0,Size=UDim2.fromScale(1,1)})
	new("UIGradient",g,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1-fade,1),NumberSequenceKeypoint.new(0.82,0),NumberSequenceKeypoint.new(1,0)})})
	local b=new("TextButton",c,{Name="Hit",Text="",AutoButtonColor=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=5})
	return c,b
end
local c1=card("Payback",96,0.7)
word(c1,"Label","PAYBACK",50,Enum.FontWeight.Bold,W,1.5,UDim2.fromOffset(30,280))
local ring=new("Frame",c1,{Name="Border",BackgroundTransparency=1,Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6)})
new("UIStroke",ring,{Color=RED,Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
new("UICorner",ring,{CornerRadius=UDim.new(0,1)})
local t2=new("Frame",c1,{Name="Arrow",BackgroundColor3=RED,BorderSizePixel=0,ClipsDescendants=true,Position=UDim2.fromOffset(447.5,310.5),Size=UDim2.fromOffset(AW,AH)})
for _,m in {{1,AH/4,-1},{-1,AH*3/4,1}} do
	new("Frame",t2,{BackgroundColor3=DARK,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(80,60),Rotation=m[1]*math.deg(th),Position=UDim2.fromOffset(AW/2+30*math.sin(th),m[2]+m[3]*30*math.cos(th))})
end
flash(c1,4)
local c2=card("Locked",620,0.6)
word(c2,"Label","???",50,Enum.FontWeight.Bold,GREY,2,UDim2.fromOffset(29,280))
local lock=new("Frame",c2,{Name="Lock",BackgroundTransparency=1,Position=UDim2.fromOffset(442.5,312.5),Size=UDim2.fromOffset(26,32)})
local lb=new("Frame",lock,{Name="Body",BackgroundColor3=GREY,BorderSizePixel=0,Position=UDim2.fromOffset(2,13),Size=UDim2.fromOffset(22,17),ZIndex=2})
new("UICorner",lb,{CornerRadius=UDim.new(0,2)})
local sh=new("Frame",lock,{Name="Shackle",BackgroundTransparency=1,Position=UDim2.fromOffset(8.5,4.5),Size=UDim2.fromOffset(9,14)})
new("UICorner",sh,{CornerRadius=UDim.new(0.5,0)})
new("UIStroke",sh,{Color=GREY,Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
local fit=Instance.new("LocalScript") fit.Name="Fit" fit.Source=[==[local GS=game:GetService("GuiService")
local gui=script.Parent
local menu=gui:WaitForChild("Canvas")
local ch=gui:WaitForChild("Chapters")
local back=ch:WaitForChild("Back")
local c1=ch:WaitForChild("Payback")
local c2=ch:WaitForChild("Locked")
local function update()
	local v=gui.AbsoluteSize
	if v.X<=0 or v.Y<=0 then return end
	local s=math.min(v.X/1280,v.Y/720)
	menu.Fit.Scale=s
	ch.Fit.Scale=s
	local top=(v.Y-720*s)/2
	local by=math.max(48,(GS.TopbarInset.Height+6-top)/s-20)
	back.Position=UDim2.fromOffset(86,by)
	local cy=math.max(190,by+142)
	c1.Position=UDim2.fromOffset(96,cy)
	c2.Position=UDim2.fromOffset(620,cy)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
GS:GetPropertyChangedSignal("TopbarInset"):Connect(update)
update()
]==] fit.Parent=gui
local nav=Instance.new("LocalScript") nav.Name="Nav" nav.Source=[==[local TweenService=game:GetService("TweenService")
local UserInputService=game:GetService("UserInputService")
local gui=script.Parent
local menu=gui:WaitForChild("Canvas")
local chapters=gui:WaitForChild("Chapters")
local SLIDE=TweenInfo.new(0.15,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
local FADE=TweenInfo.new(0.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local held={}
local function press(button,root,dir)
	root=root or button
	local parts={}
	for name,dx in {Label=6,Arrow=10,Chevron=10} do
		local o=root:FindFirstChild(name)
		if o then parts[o]={o.Position,o.Position+UDim2.fromOffset(dx*dir,0)} end
	end
	local fl=root:FindFirstChild("Flash")
	local state={}
	function state.down()
		state.on=true
		for o,p in parts do TweenService:Create(o,SLIDE,{Position=p[2]}):Play() end
	end
	function state.up()
		if not state.on then return end
		state.on=false
		for o,p in parts do TweenService:Create(o,SLIDE,{Position=p[1]}):Play() end
		if fl then
			fl.BackgroundTransparency=0.65
			TweenService:Create(fl,FADE,{BackgroundTransparency=1}):Play()
		end
	end
	button.InputBegan:Connect(function(i)
		if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
			state.down()
			held[state]=true
		end
	end)
	button.InputEnded:Connect(function(i)
		if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
			held[state]=nil
			state.up()
		end
	end)
end
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
		for s in held do s.up() end
		table.clear(held)
	end
end)
local play=menu:WaitForChild("Play")
local back=chapters:WaitForChild("Back")
local payback=chapters:WaitForChild("Payback")
press(play,nil,1)
press(menu:WaitForChild("Credits"),nil,1)
press(back,nil,-1)
press(payback:WaitForChild("Hit"),payback,1)
play.Activated:Connect(function()
	task.wait(0.15)
	menu.Visible=false
	chapters.Visible=true
end)
back.Activated:Connect(function()
	task.wait(0.15)
	chapters.Visible=false
	menu.Visible=true
end)
]==] nav.Parent=gui
SG.ScreenOrientation=Enum.ScreenOrientation.LandscapeSensor
return "ok"
