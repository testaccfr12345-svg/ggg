local gui=script.Parent
local fit=gui:WaitForChild("Canvas"):WaitForChild("Fit")
local function update()
	local v=gui.AbsoluteSize
	if v.X>0 and v.Y>0 then fit.Scale=math.min(v.X/1280,v.Y/720)*0.7 end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
update()
