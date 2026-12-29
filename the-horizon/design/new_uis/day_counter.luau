RunS:UnbindFromRenderStep("VidHud") D.human=0 D.keys={{0,YAW or 135,3},{99,YAW or 135,3}}
local F=Enum.Font.PatrickHand local CR=Color3.fromRGB(237,232,220)
task.spawn(function()
 task.wait(2)
 local cg=pg:WaitForChild("HorizonClockHUD") cg.Enabled=true local ck=cg:FindFirstChild("Clock",true) local tl,ic=ck:FindFirstChild("Time",true),ck:FindFirstChild("TimeIcon",true)
 local tp for _,x in ipairs(ck:GetChildren()) do if x:IsA("TextLabel") and x~=tl then tp=x end end
 print("CL clock",tl.Text,tostring(tl.Position),tl.TextSize,tp and tp.Name,tp and tostring(tp.Position),tp and tp.TextSize)
 local a=tp:Clone() a.Name="Day" a.Text="Day 13" a.Position=tp.Position+UDim2.fromOffset(0,28) a.Parent=ck
 local hz=ck:FindFirstChild("TempHaze") local h2=hz and hz:Clone() if h2 then h2.Position=hz.Position+UDim2.fromOffset(0,28) h2.Parent=ck end
 local gui=Instance.new("ScreenGui") gui.Name="DayBig" gui.IgnoreGuiInset=true gui.DisplayOrder=50 gui.Parent=pg
 local b=tl:Clone() b.Name="Day2" b.Text="Day 13" b.TextColor3=Color3.fromRGB(233,185,73) b.Position=tl.Position-UDim2.fromOffset(92,0) b.Visible=false b.Parent=ck
 local clip=Instance.new("Frame") clip.BackgroundTransparency=1 clip.ClipsDescendants=true clip.AnchorPoint=Vector2.new(.5,1) clip.Position=UDim2.new(.5,0,0,250) clip.Size=UDim2.fromOffset(420,130) clip.Visible=false clip.Parent=gui
 local big=Instance.new("TextLabel") big.BackgroundTransparency=1 big.Font=F big.Text="Day 13" big.TextColor3=CR big.TextSize=92 big.Position=UDim2.fromOffset(0,78) big.Size=UDim2.new(1,0,0,120) big.Parent=clip
 local sh=Instance.new("UIShadow") pcall(function() sh.Mode=Enum.ApplyShadowMode.Text sh.Color=Color3.new() sh.Offset=UDim2.fromOffset(0,1) sh.BlurRadius=UDim.new(0,8) sh.Transparency=.5 end) sh.Parent=big
 local wv=Instance.new("ImageLabel") wv.BackgroundTransparency=1 wv.Image="rbxassetid://99900000000130" wv.ImageColor3=Color3.fromRGB(233,185,73) wv.AnchorPoint=Vector2.new(.5,.5) wv.Position=UDim2.new(.5,0,0,252) wv.Size=UDim2.fromOffset(320,20) wv.ImageTransparency=.99 wv.Parent=gui
 while D.T()<ST+1 do task.wait() end a.Visible=false if h2 then h2.Visible=false end b.Visible=true clip.Visible=true wv.ImageTransparency=0
 while D.T()<ST+2 do task.wait() end b.Visible=false a.Visible=true if h2 then h2.Visible=true end big.Position=UDim2.fromOffset(0,8)
end)
