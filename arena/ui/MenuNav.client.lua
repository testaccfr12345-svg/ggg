local TweenService=game:GetService("TweenService")
local MarketplaceService=game:GetService("MarketplaceService")
local player=game:GetService("Players").LocalPlayer
local gui=script.Parent
local menu=gui:WaitForChild("Canvas")
local chapters=gui:WaitForChild("Chapters")
local creditsScreen=gui:WaitForChild("CreditsScreen")
local play=menu:WaitForChild("Play")
local credits=menu:WaitForChild("Credits")
local back=chapters:WaitForChild("Back")
local cback=creditsScreen:WaitForChild("Left"):WaitForChild("Back")
local support=creditsScreen:WaitForChild("Mid"):WaitForChild("Support")
local popup=creditsScreen:WaitForChild("Popup")
local dim=popup:WaitForChild("Dim")
local panel=popup:WaitForChild("Mid"):WaitForChild("Panel")
local close=panel:WaitForChild("Close")
local cards={chapters:WaitForChild("Payback"),chapters:WaitForChild("Locked")}
local FLASH=TweenInfo.new(0.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local CARD_FLASH=TweenInfo.new(0.4,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local POP=TweenInfo.new(0.3,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
local FADE_OUT=TweenInfo.new(0.15,Enum.EasingStyle.Linear)
local FADE_IN=TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
local DIM=0.35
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
local backParts={}
local function addPart(o,prop)
	table.insert(backParts,{o,prop,o[prop]})
end
addPart(back,"BackgroundTransparency")
for _,o in back:GetDescendants() do
	if o:IsA("TextLabel") then
		addPart(o,"TextTransparency")
	elseif o:IsA("UIStroke") then
		addPart(o,"Transparency")
	elseif o:IsA("Frame") and o.Name~="Flash" and o.BackgroundTransparency<1 then
		addPart(o,"BackgroundTransparency")
	end
end
local function hideMenu()
	tween(menu,FADE_OUT,{GroupTransparency=1}).Completed:Wait()
	menu.Visible=false
	menu.GroupTransparency=0
end
local function openChapters()
	hideMenu()
	for _,p in backParts do p[1][p[2]]=1 end
	for _,c in cards do
		c.GroupTransparency=1
		c.Pop.Scale=0.96
	end
	chapters.Visible=true
	for _,p in backParts do tween(p[1],FADE_IN,{[p[2]]=p[3]}) end
	for i,c in cards do
		task.delay((i-1)*0.12,function()
			tween(c,POP,{GroupTransparency=0})
			tween(c.Pop,POP,{Scale=1})
			flash(c.Flash,CARD_FLASH)
		end)
	end
end
local function openCredits()
	hideMenu()
	popup.Visible=false
	creditsScreen.GroupTransparency=1
	creditsScreen.Visible=true
	tween(creditsScreen,FADE_IN,{GroupTransparency=0})
end
local function openMenu()
	chapters.Visible=false
	creditsScreen.Visible=false
	menu.GroupTransparency=1
	menu.Visible=true
	tween(menu,FADE_IN,{GroupTransparency=0})
end
local function openPopup()
	dim.BackgroundTransparency=1
	panel.GroupTransparency=1
	panel.Pop.Scale=0.96
	popup.Visible=true
	tween(dim,FADE_IN,{BackgroundTransparency=DIM})
	tween(panel,POP,{GroupTransparency=0})
	tween(panel.Pop,POP,{Scale=1})
	flash(panel.Flash,CARD_FLASH)
end
local function closePopup()
	tween(dim,FADE_OUT,{BackgroundTransparency=1})
	tween(panel,FADE_OUT,{GroupTransparency=1}).Completed:Wait()
	popup.Visible=false
end
local function press(button,action)
	button.Activated:Connect(function()
		if busy then return end
		busy=true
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
	closePopup()
	busy=false
end)
for _,b in panel:GetChildren() do
	if b:IsA("TextButton") and b:GetAttribute("ProductId") then
		b.Activated:Connect(function()
			flash(b.Flash,FLASH)
			local id=b:GetAttribute("ProductId")
			if id and id>0 then
				MarketplaceService:PromptProductPurchase(player,id)
			end
		end)
	end
end
cards[1]:WaitForChild("Hit").Activated:Connect(function()
	flash(cards[1].Flash,FLASH)
end)
