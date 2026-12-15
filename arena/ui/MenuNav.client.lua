local TweenService=game:GetService("TweenService")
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
