local TweenService=game:GetService("TweenService")
local gui=script.Parent
local menu=gui:WaitForChild("Canvas")
local chapters=gui:WaitForChild("Chapters")
local FADE=TweenInfo.new(0.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local function flash(root)
	local fl=root:FindFirstChild("Flash")
	if not fl then return end
	fl.BackgroundTransparency=0.65
	TweenService:Create(fl,FADE,{BackgroundTransparency=1}):Play()
end
local screen=gui:WaitForChild("ScreenFlash")
local function swap(hide,show)
	hide.Visible=false
	show.Visible=true
	screen.BackgroundTransparency=0.65
	TweenService:Create(screen,FADE,{BackgroundTransparency=1}):Play()
end
local play=menu:WaitForChild("Play")
local credits=menu:WaitForChild("Credits")
local back=chapters:WaitForChild("Back")
local payback=chapters:WaitForChild("Payback")
play.Activated:Connect(function()
	flash(play)
	task.wait(0.15)
	swap(menu,chapters)
end)
credits.Activated:Connect(function()
	flash(credits)
end)
payback:WaitForChild("Hit").Activated:Connect(function()
	flash(payback)
end)
back.Activated:Connect(function()
	swap(chapters,menu)
end)
