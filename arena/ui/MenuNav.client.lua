local gui=script.Parent
local menu=gui:WaitForChild("Canvas")
local chapters=gui:WaitForChild("Chapters")
menu:WaitForChild("Play").Activated:Connect(function()
	menu.Visible=false
	chapters.Visible=true
end)
chapters:WaitForChild("Back").Activated:Connect(function()
	chapters.Visible=false
	menu.Visible=true
end)
