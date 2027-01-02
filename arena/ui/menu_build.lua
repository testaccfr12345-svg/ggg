local SG=game:GetService("StarterGui")
local old=SG:FindFirstChild("MainMenu") if old then old:Destroy() end
local K=1.47
local function osw(w) return Font.new("rbxasset://fonts/families/Oswald.json",w) end
local function new(c,p,props) local o=Instance.new(c) for k,v in props do o[k]=v end o.Parent=p return o end
local WIDTHS={["THE HIT"]={30,42,30,17,42,21,30},PLAY={25,20,25,22},CREDITS={17,18,14,18,9,14,16},CHAPTERS={17,19,17,17,14,14,18,16},PAYBACK={29,28,25,30,28,28,29},["???"]={25,25,25},["MADE BY"]={13,10,10,8,5,10,9},GROVELGRAVES={31,32,32,29,24,24,31,32,30,29,24,29},["THANKS FOR PLAYING"]={8,11,10,11,10,10,5,8,11,11,5,10,8,10,10,5,11,11},SUPPORT={16,18,17,17,18,18,15},SUPPORT40={21,24,23,23,24,24,18},["R$ 25"]={18,15,8,15,15},["R$ 100"]={18,15,8,12,16,16},["R$ 500"]={18,15,8,15,16,16},CLOSE={17,13,18,16,15}}
local function word(p,name,text,css,weight,color,gap,pos,key)
	local s=css*K>100 and 1.65 or 1
	local size=math.floor(css*K/s+0.5)
	local f=new("Frame",p,{Name=name,BackgroundTransparency=1,Position=pos})
	new("UIScale",f,{Scale=s})
	local x=0
	for i=1,#text do
		local ch=text:sub(i,i)
		local t=ch==" " and "\u{00A0}" or ch
		local wd=WIDTHS[key or text][i]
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
local cv=new("CanvasGroup",gui,{Name="Canvas",BackgroundTransparency=1,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(1280,720)})
new("UIScale",cv,{Name="Fit"})
local W=Color3.fromRGB(233,230,225)
local RED=Color3.fromRGB(216,69,42)
word(cv,"Title","THE HIT",112,Enum.FontWeight.Bold,W,2,UDim2.fromOffset(96,113))
local glow=new("Frame",cv,{Name="Glow",BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(286,344),Size=UDim2.fromOffset(380,92)})
new("UIScale",glow,{Name="Pop"})
for i=1,8 do
	local e=i*1.25
	local g=new("Frame",glow,{Name="G"..i,BackgroundColor3=RED,BackgroundTransparency=0.985,BorderSizePixel=0,Position=UDim2.fromOffset(-e,-e),Size=UDim2.new(1,e*2,1,e*2)})
	new("UICorner",g,{CornerRadius=UDim.new(0,4+e)})
end
local play=new("TextButton",cv,{Name="Play",Text="",AutoButtonColor=false,BackgroundColor3=RED,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(286,344),Size=UDim2.fromOffset(380,92)})
new("UIScale",play,{Name="Pop"})
new("UICorner",play,{CornerRadius=UDim.new(0,4)})
word(play,"Label","PLAY",44,Enum.FontWeight.Bold,Color3.new(1,1,1),4,UDim2.fromOffset(26,12))
local AW,AH=21,30
local tri=new("Frame",play,{Name="Arrow",BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ClipsDescendants=true,Position=UDim2.fromOffset(329,31),Size=UDim2.fromOffset(AW,AH)})
local th=math.atan2(AH/2,AW)
local h=30
new("Frame",tri,{Name="M1",BackgroundColor3=RED,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(80,h*2),Rotation=math.deg(th),Position=UDim2.fromOffset(AW/2+h*math.sin(th),AH/4-h*math.cos(th))})
new("Frame",tri,{Name="M2",BackgroundColor3=RED,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(80,h*2),Rotation=-math.deg(th),Position=UDim2.fromOffset(AW/2+h*math.sin(th),AH*3/4+h*math.cos(th))})
flash(play,3)
local cred=new("TextButton",cv,{Name="Credits",Text="",AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.95,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(286,434),Size=UDim2.fromOffset(380,64)})
new("UIScale",cred,{Name="Pop"})
new("UICorner",cred,{CornerRadius=UDim.new(0,4)})
new("UIStroke",cred,{Color=Color3.new(1,1,1),Transparency=0.88,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}):SetAttribute("Px",1)
word(cred,"Label","CREDITS",30,Enum.FontWeight.SemiBold,W,4,UDim2.fromOffset(26,8.5))
flash(cred,3)
local DARK=Color3.fromRGB(22,22,23)
local GREY=Color3.fromRGB(74,72,70)
local ch=new("Frame",gui,{Name="Chapters",Visible=false,BackgroundTransparency=1,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(1280,720)})
new("UIScale",ch,{Name="Fit"})
local back=new("TextButton",ch,{Name="Back",Text="",AutoButtonColor=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.95,BorderSizePixel=0,Position=UDim2.fromOffset(96,80),Size=UDim2.fromOffset(233,64)})
new("UIScale",back,{Scale=1.15})
new("UICorner",back,{CornerRadius=UDim.new(0,4)})
new("UIStroke",back,{Color=Color3.new(1,1,1),Transparency=0.88,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}):SetAttribute("Px",1)
local chev=new("Frame",back,{Name="Chevron",BackgroundTransparency=1,Position=UDim2.fromOffset(22,18),Size=UDim2.fromOffset(18,28)})
for _,s in {1,-1} do
	new("Frame",chev,{BackgroundColor3=W,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(9,14-s*5.6),Size=UDim2.fromOffset(18,4),Rotation=-s*45})
end
word(back,"Label","CHAPTERS",30,Enum.FontWeight.SemiBold,W,3,UDim2.fromOffset(54,7.8))
flash(back,3)
local function card(name,x,w,fade,img)
	local c=new("CanvasGroup",ch,{Name=name,BackgroundColor3=DARK,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(x+w/2,410),Size=UDim2.fromOffset(w,420)})
	new("UIScale",c,{Name="Pop"})
	new("UICorner",c,{CornerRadius=UDim.new(0,4)})
	new("ImageLabel",c,{Name="Pic",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Image=img,ImageRectOffset=Vector2.zero,ImageRectSize=Vector2.new(716,544),ScaleType=Enum.ScaleType.Crop})
	local g=new("Frame",c,{Name="Fade",BackgroundColor3=DARK,BorderSizePixel=0,Size=UDim2.fromScale(1,1)})
	new("UIGradient",g,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1-fade,1),NumberSequenceKeypoint.new(0.82,0),NumberSequenceKeypoint.new(1,0)})})
	local b=new("TextButton",c,{Name="Hit",Text="",AutoButtonColor=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=5})
	return c,b
end
local c1=card("Payback",96,680,0.7,"rbxassetid://81409246213943")
word(c1,"Label","PAYBACK",50,Enum.FontWeight.Bold,W,1.5,UDim2.fromOffset(29,309)).UIScale.Scale=1.28
local ring=new("Frame",c1,{Name="Border",BackgroundTransparency=1,Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6)})
new("UIStroke",ring,{Color=RED,Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
new("UICorner",ring,{CornerRadius=UDim.new(0,1)})
local PW,PH=25,36
local pth=math.atan2(PH/2,PW)
local t2=new("Frame",c1,{Name="Arrow",BackgroundColor3=RED,BorderSizePixel=0,ClipsDescendants=true,Position=UDim2.fromOffset(625,351.5),Size=UDim2.fromOffset(PW,PH)})
for _,m in {{1,PH/4,-1},{-1,PH*3/4,1}} do
	new("Frame",t2,{BackgroundColor3=DARK,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(90,60),Rotation=m[1]*math.deg(pth),Position=UDim2.fromOffset(PW/2+30*math.sin(pth),m[2]+m[3]*30*math.cos(pth))})
end
flash(c1,4)
local c2=card("Locked",796,388,0.6,"rbxassetid://134288653178502")
word(c2,"Label","???",50,Enum.FontWeight.Bold,GREY,2,UDim2.fromOffset(29,321.6)).UIScale.Scale=1.08
flash(c2,4)
local lock=new("Frame",c2,{Name="Lock",BackgroundTransparency=1,Position=UDim2.fromOffset(330.5,348.5),Size=UDim2.fromOffset(26,32)})
local lb=new("Frame",lock,{Name="Body",BackgroundColor3=GREY,BorderSizePixel=0,Position=UDim2.fromOffset(2,13),Size=UDim2.fromOffset(22,17),ZIndex=2})
new("UICorner",lb,{CornerRadius=UDim.new(0,2)})
local sh=new("Frame",lock,{Name="Shackle",BackgroundTransparency=1,Position=UDim2.fromOffset(8.5,4.5),Size=UDim2.fromOffset(9,14)})
new("UICorner",sh,{CornerRadius=UDim.new(0.5,0)})
new("UIStroke",sh,{Color=GREY,Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
local function cword(p,name,text,css,weight,color,gap,cx,cy,key)
	local f=word(p,name,text,css,weight,color,gap,UDim2.new(),key)
	local size=math.floor(css*K+0.5)
	f.AnchorPoint=Vector2.new(0.5,0.5)
	f.Position=UDim2.fromOffset(cx,cy-size*0.015)
	return f
end
local function box(p,name,pos,size,red)
	local b=new("TextButton",p,{Name=name,Text="",AutoButtonColor=false,BackgroundColor3=red and RED or Color3.new(1,1,1),BackgroundTransparency=red and 0 or 0.95,BorderSizePixel=0,Position=pos,Size=size})
	new("UICorner",b,{CornerRadius=UDim.new(0,4)})
	if not red then new("UIStroke",b,{Color=Color3.new(1,1,1),Transparency=0.88,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}):SetAttribute("Px",1) end
	return b
end
local BG=Color3.fromRGB(14,14,15)
local cr=new("Frame",gui,{Name="CreditsScreen",Visible=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})
new("ImageLabel",cr,{Name="Pic",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Image="rbxassetid://81409246213943",ImageRectSize=Vector2.new(716,544),ScaleType=Enum.ScaleType.Crop,ImageColor3=Color3.fromRGB(82,82,82)})
local shade=new("Frame",cr,{Name="Shade",BackgroundColor3=BG,BorderSizePixel=0,Size=UDim2.fromScale(1,1)})
new("UIGradient",shade,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(0.35,1),NumberSequenceKeypoint.new(0.65,1),NumberSequenceKeypoint.new(1,0)})})
local left=new("Frame",cr,{Name="Left",BackgroundTransparency=1,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(1280,720)})
new("UIScale",left,{Name="Fit"})
local cb=box(left,"Back",UDim2.fromOffset(96,80),UDim2.fromOffset(205,64))
new("UIScale",cb,{Scale=1.15})
local chev2=chev:Clone() chev2.Parent=cb
word(cb,"Label","CREDITS",30,Enum.FontWeight.SemiBold,W,3,UDim2.fromOffset(54,7.8))
flash(cb,3)
local mid=new("Frame",cr,{Name="Mid",BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(1280,720)})
new("UIScale",mid,{Name="Fit"})
cword(mid,"MadeBy","MADE BY",18,Enum.FontWeight.SemiBold,RED,6,640,252.2)
cword(mid,"Name","GROVELGRAVES",54,Enum.FontWeight.Bold,W,3,640,300.2)
cword(mid,"Thanks","THANKS FOR PLAYING",20,Enum.FontWeight.Medium,Color3.fromRGB(143,138,131),6,640,393.2)
local sup=box(mid,"Support",UDim2.fromOffset(510,433.2),UDim2.fromOffset(260,64),true)
cword(sup,"Label","SUPPORT",30,Enum.FontWeight.Bold,Color3.new(1,1,1),4,130,32)
flash(sup,3)
local pop=new("Frame",cr,{Name="Popup",Visible=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=10})
new("TextButton",pop,{Name="Dim",Text="",AutoButtonColor=false,BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.35,BorderSizePixel=0,Size=UDim2.fromScale(1,1)})
local pm=new("Frame",pop,{Name="Mid",BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(1280,720),ZIndex=2})
new("UIScale",pm,{Name="Fit"})
local panel=new("Frame",pm,{Name="Panel",BackgroundColor3=Color3.fromRGB(22,22,23),BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(640,360),Size=UDim2.fromOffset(520,276)})
new("UIScale",panel,{Name="Pop"})
new("UICorner",panel,{CornerRadius=UDim.new(0,4)})
new("UIStroke",panel,{Color=Color3.new(1,1,1),Transparency=0.88,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}):SetAttribute("Px",1)
cword(panel,"Title","SUPPORT",40,Enum.FontWeight.Bold,W,3,260,55,"SUPPORT40")
for i,a in {25,100,500} do
	local b=box(panel,"R"..a,UDim2.fromOffset(37+(i-1)*152.65,105),UDim2.fromOffset(140.7,64))
	b:SetAttribute("ProductId",0)
	cword(b,"Label","R$ "..a,30,Enum.FontWeight.SemiBold,W,2,70.35,32)
	flash(b,3)
end
local close=box(panel,"Close",UDim2.fromOffset(37,181),UDim2.fromOffset(446,64),true)
cword(close,"Label","CLOSE",30,Enum.FontWeight.Bold,Color3.new(1,1,1),4,223,32)
flash(close,3)
flash(panel,4)
local ld=new("TextButton",gui,{Name="Loading",Visible=false,Text="",AutoButtonColor=false,BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0,Size=UDim2.fromScale(1,1),ZIndex=20})
local lm=new("Frame",ld,{Name="Mid",BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(1280,720)})
new("UIScale",lm,{Name="Fit"})
local lt=word(lm,"Title","PAYBACK",50,Enum.FontWeight.Bold,W,0.69,UDim2.new())
lt.UIScale.Scale=1.92
lt.AnchorPoint=Vector2.new(0.5,0.5)
lt.Position=UDim2.fromOffset(638,350.5)
local bar=new("Frame",lm,{Name="Bar",Visible=false,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.93,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0),Position=UDim2.fromOffset(640,413),Size=UDim2.fromOffset(300,2)})
local fill=new("Frame",bar,{Name="Fill",BackgroundTransparency=1,Size=UDim2.fromScale(0,1)})
for i,g in {{8,0.94},{4,0.88}} do
	local gl=new("Frame",fill,{Name="Glow"..i,BackgroundColor3=RED,BackgroundTransparency=g[2],BorderSizePixel=0,AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,-g[1]/2,0.5,0),Size=UDim2.new(1,g[1],0,2+g[1])})
	new("UICorner",gl,{CornerRadius=UDim.new(1,0)})
end
new("Frame",fill,{Name="Line",BackgroundColor3=RED,BorderSizePixel=0,Size=UDim2.fromScale(1,1)})
new("UICorner",new("Frame",fill,{Name="TipGlow",BackgroundColor3=Color3.fromRGB(255,110,70),BackgroundTransparency=0.85,BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(1,0.5),Size=UDim2.fromOffset(10,10)}),{CornerRadius=UDim.new(1,0)})
new("Frame",fill,{Name="Tip",BackgroundColor3=Color3.fromRGB(255,138,106),BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(1,0.5),Size=UDim2.fromOffset(3,6)})
local snd=new("Sound",gui,{Name="Click",SoundId="rbxassetid://75625082576648",Volume=0.13})
local fit=Instance.new("LocalScript") fit.Name="Fit" fit.Source=[==[local GS=game:GetService("GuiService")
local gui=script.Parent
local menu=gui:WaitForChild("Canvas")
local ch=gui:WaitForChild("Chapters")
local cr=gui:WaitForChild("CreditsScreen")
local back=ch:WaitForChild("Back")
local cback=cr:WaitForChild("Left"):WaitForChild("Back")
local c1=ch:WaitForChild("Payback")
local c2=ch:WaitForChild("Locked")
local fits={menu.Fit,ch.Fit,cr.Left.Fit,cr:WaitForChild("Mid").Fit,cr:WaitForChild("Popup"):WaitForChild("Mid").Fit,gui:WaitForChild("Loading"):WaitForChild("Mid").Fit}
local strokes={}
for _,o in gui:GetDescendants() do
	if o:IsA("UIStroke") and o:GetAttribute("Px") then
		local k={}
		local p=o.Parent
		while p and p~=gui do
			for _,u in p:GetChildren() do
				if u:IsA("UIScale") and u.Name~="Pop" then table.insert(k,u) end
			end
			p=p.Parent
		end
		table.insert(strokes,{o,k})
	end
end
local function update()
	local v=gui.AbsoluteSize
	if v.X<=0 or v.Y<=0 then return end
	local s=math.min(v.X/1280,v.Y/720)
	for _,f in fits do f.Scale=s end
	for _,st in strokes do
		local m=1
		for _,u in st[2] do m*=u.Scale end
		st[1].Thickness=st[1]:GetAttribute("Px")/m
	end
	local top=(v.Y-720*s)/2
	local by=math.max(48,(GS.TopbarInset.Height+8-top)/s)+6
	back.Position=UDim2.fromOffset(96,by)
	cback.Position=UDim2.fromOffset(96,by)
	local cy=math.max(190,by+124)
	c1.Position=UDim2.fromOffset(436,cy+210)
	c2.Position=UDim2.fromOffset(990,cy+210)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
GS:GetPropertyChangedSignal("TopbarInset"):Connect(update)
update()
]==] fit.Parent=gui
local nav=Instance.new("LocalScript") nav.Name="Nav" nav.Source=[==[local TweenService=game:GetService("TweenService")
local MarketplaceService=game:GetService("MarketplaceService")
local ContentProvider=game:GetService("ContentProvider")
local SoundService=game:GetService("SoundService")
local RunService=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local gui=script.Parent
local menu=gui:WaitForChild("Canvas")
local chapters=gui:WaitForChild("Chapters")
local creditsScreen=gui:WaitForChild("CreditsScreen")
local play=menu:WaitForChild("Play")
local credits=menu:WaitForChild("Credits")
local glow=menu:WaitForChild("Glow")
local back=chapters:WaitForChild("Back")
local cback=creditsScreen:WaitForChild("Left"):WaitForChild("Back")
local support=creditsScreen:WaitForChild("Mid"):WaitForChild("Support")
local popup=creditsScreen:WaitForChild("Popup")
local dim=popup:WaitForChild("Dim")
local panel=popup:WaitForChild("Mid"):WaitForChild("Panel")
local close=panel:WaitForChild("Close")
local cards={chapters:WaitForChild("Payback"),chapters:WaitForChild("Locked")}
local loading=gui:WaitForChild("Loading")
local bar=loading:WaitForChild("Mid"):WaitForChild("Bar")
local fill=bar:WaitForChild("Fill")
local title=loading.Mid:WaitForChild("Title")
local TITLE_SCALE=title.UIScale.Scale
local BAR_W=bar.Size.X.Offset
local FLASH=TweenInfo.new(0.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local CARD_FLASH=TweenInfo.new(0.4,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local POP=TweenInfo.new(0.3,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
local FADE_OUT=TweenInfo.new(0.15,Enum.EasingStyle.Linear)
local FADE_IN=TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
local DIM=0.35
local clickSound=gui:WaitForChild("Click")
local function click()
	SoundService:PlayLocalSound(clickSound)
end
local busy=false
local function tween(o,info,props)
	local t=TweenService:Create(o,info,props)
	t:Play()
	return t
end
local function flash(fl,info)
	fl.BackgroundTransparency=0.65
	tween(fl,info,{BackgroundTransparency=1})
end
local function makeFade(roots)
	local parts={}
	local function add(o,prop)
		if o[prop]<1 then table.insert(parts,{o,prop,o[prop]}) end
	end
	local function scan(o)
		if o.Name=="Flash" then return end
		if o:IsA("TextLabel") then
			add(o,"TextTransparency")
			add(o,"BackgroundTransparency")
		elseif o:IsA("ImageLabel") then
			add(o,"ImageTransparency")
			add(o,"BackgroundTransparency")
		elseif o:IsA("GuiObject") then
			add(o,"BackgroundTransparency")
		elseif o:IsA("UIStroke") then
			add(o,"Transparency")
		end
		for _,c in o:GetChildren() do scan(c) end
	end
	for _,r in roots do scan(r) end
	local value=Instance.new("NumberValue")
	value.Changed:Connect(function(a)
		for _,p in parts do p[1][p[2]]=p[3]+(1-p[3])*a end
	end)
	return function(from,to,info)
		value.Value=from
		for _,p in parts do p[1][p[2]]=p[3]+(1-p[3])*from end
		return tween(value,info,{Value=to})
	end
end
local backFade=makeFade({back})
local creditsFade=makeFade({creditsScreen.Pic,creditsScreen.Shade,creditsScreen.Left,creditsScreen.Mid})
local panelFade=makeFade({panel})
local loadFade=makeFade({loading})
local barFade=makeFade({bar})
local titleFade=makeFade({title})
local function hideMenu()
	tween(menu,FADE_OUT,{GroupTransparency=1}).Completed:Wait()
	menu.Visible=false
	menu.GroupTransparency=0
end
local function popIn(list)
	for i,c in list do
		task.delay((i-1)*0.12,function()
			if c[2] then tween(c[2],POP,{GroupTransparency=0}) end
			for _,o in c[1] do tween(o.Pop,POP,{Scale=1}) end
			flash(c[3],CARD_FLASH)
		end)
	end
end
local function openChapters()
	hideMenu()
	for _,c in cards do
		c.GroupTransparency=1
		c.Pop.Scale=0.96
	end
	chapters.Visible=true
	backFade(1,0,FADE_IN)
	popIn({{{cards[1]},cards[1],cards[1].Flash},{{cards[2]},cards[2],cards[2].Flash}})
end
local function openCredits()
	hideMenu()
	popup.Visible=false
	creditsScreen.Visible=true
	creditsFade(1,0,FADE_IN)
end
local function openMenu()
	if chapters.Visible then
		backFade(0,1,FADE_OUT)
		for _,c in cards do
			tween(c,FADE_OUT,{GroupTransparency=1})
			tween(c.Pop,FADE_OUT,{Scale=0.96})
		end
		task.wait(0.15)
	elseif creditsScreen.Visible then
		creditsFade(0,1,FADE_OUT).Completed:Wait()
	end
	chapters.Visible=false
	creditsScreen.Visible=false
	for _,o in {play,glow,credits} do o.Pop.Scale=0.96 end
	menu.GroupTransparency=1
	menu.Visible=true
	tween(menu,FADE_IN,{GroupTransparency=0})
	popIn({{{play,glow},nil,play.Flash},{{credits},nil,credits.Flash}})
end
local function openPopup()
	dim.BackgroundTransparency=1
	panel.Pop.Scale=0.96
	popup.Visible=true
	tween(dim,FADE_IN,{BackgroundTransparency=DIM})
	panelFade(1,0,POP)
	tween(panel.Pop,POP,{Scale=1})
	flash(panel.Flash,CARD_FLASH)
end
local function closePopup()
	tween(dim,FADE_OUT,{BackgroundTransparency=1})
	tween(panel.Pop,FADE_OUT,{Scale=0.96})
	panelFade(0,1,FADE_OUT).Completed:Wait()
	popup.Visible=false
end
local function press(button,action)
	button.Activated:Connect(function()
		if busy then return end
		busy=true
		click()
		flash(button.Flash,FLASH)
		task.wait(0.15)
		action()
		busy=false
	end)
end
press(play,openChapters)
press(credits,openCredits)
press(back,openMenu)
press(cback,openMenu)
press(support,openPopup)
press(close,closePopup)
dim.Activated:Connect(function()
	if busy then return end
	busy=true
	click()
	closePopup()
	busy=false
end)
for _,b in panel:GetChildren() do
	if b:IsA("TextButton") and b:GetAttribute("ProductId") then
		b.Activated:Connect(function()
			click()
			flash(b.Flash,FLASH)
			local id=b:GetAttribute("ProductId")
			if id and id>0 then
				MarketplaceService:PromptProductPurchase(player,id)
			end
		end)
	end
end
local function loadWorld(progress)
	if not game:IsLoaded() then game.Loaded:Wait() end
	game:GetService("ReplicatedStorage"):WaitForChild("StartChapter"):FireServer(1)
	while not workspace:GetAttribute("MapReady") do task.wait(0.1) end
	local map=workspace:WaitForChild(workspace:GetAttribute("MapReady"))
	local list=map:GetDescendants()
	local parts=20
	local size=math.max(1,math.ceil(#list/parts))
	for i=1,parts do
		local chunk=table.move(list,(i-1)*size+1,math.min(i*size,#list),1,{})
		if #chunk>0 then ContentProvider:PreloadAsync(chunk) end
		progress(i/parts)
	end
end
local function startChapter()
	bar.Visible=false
	bar.Size=UDim2.fromOffset(BAR_W,2)
	title.UIScale.Scale=TITLE_SCALE
	loadFade(1,0,TweenInfo.new(0.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out))
	loading.Visible=true
	task.wait(0.35)
	chapters.Visible=false
	task.wait(0.8)
	fill.Size=UDim2.fromScale(0,1)
	bar.Visible=true
	barFade(1,0,FADE_IN)
	local target,shown,done=0,0,false
	task.spawn(function()
		loadWorld(function(p) target=p end)
		done=true
	end)
	while not (done and shown>=1) do
		local dt=RunService.RenderStepped:Wait()
		shown=math.min(target,shown+dt/2.6)
		fill.Size=UDim2.fromScale(shown,1)
	end
	task.wait(0.25)
	for _,o in gui:GetChildren() do
		if o:IsA("GuiObject") and o~=loading then o.Visible=false end
	end
	for _,o in fill:GetChildren() do
		local c=o.BackgroundColor3
		o.BackgroundColor3=Color3.new(1,1,1)
		tween(o,FLASH,{BackgroundColor3=c})
	end
	task.wait(0.12)
	local OUT=TweenInfo.new(0.35,Enum.EasingStyle.Quint,Enum.EasingDirection.In)
	tween(bar,OUT,{Size=UDim2.fromOffset(0,2)})
	barFade(0,1,OUT).Completed:Wait()
	bar.Visible=false
	task.wait(0.5)
	titleFade(0,1,TweenInfo.new(1.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)).Completed:Wait()
	task.wait(1)
	tween(loading,TweenInfo.new(0.45,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{BackgroundTransparency=1}).Completed:Wait()
	gui.Enabled=false
end
cards[1]:WaitForChild("Hit").Activated:Connect(function()
	if busy then return end
	busy=true
	click()
	flash(cards[1].Flash,FLASH)
	task.wait(0.15)
	startChapter()
end)
]==] nav.Parent=gui
local SSS=game:GetService("ServerScriptService")
local os_=SSS:FindFirstChild("Support") if os_ then os_:Destroy() end
local sv=Instance.new("Script") sv.Name="Support" sv.Source=[==[local MarketplaceService=game:GetService("MarketplaceService")
MarketplaceService.ProcessReceipt=function()
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
]==] sv.Parent=SSS
SG.ScreenOrientation=Enum.ScreenOrientation.LandscapeSensor
return "ok"
