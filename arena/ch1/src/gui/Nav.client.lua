local TweenService=game:GetService("TweenService")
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
	game:GetService("ReplicatedStorage"):WaitForChild("Mission"):FireServer("play",nil,true)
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
