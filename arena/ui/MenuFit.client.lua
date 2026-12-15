local GS=game:GetService("GuiService")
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
	local by=math.max(48,(GS.TopbarInset.Height+6-top)/s-26)+18
	back.Position=UDim2.fromOffset(81,by)
	local cy=math.max(190,by+156)
	c1.Position=UDim2.fromOffset(346,cy+190)
	c2.Position=UDim2.fromOffset(870,cy+190)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
GS:GetPropertyChangedSignal("TopbarInset"):Connect(update)
update()
