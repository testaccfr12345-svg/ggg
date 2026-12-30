RunS:UnbindFromRenderStep("VidHud") D.human=0 D.keys={{0,YAW or 135,3},{99,YAW or 135,3}}
local F=Enum.Font.PatrickHand local CR=Color3.fromRGB(237,232,220)
task.spawn(function()
 task.wait(2)
 local cg=pg:WaitForChild("HorizonClockHUD") cg.Enabled=true local ck=cg:FindFirstChild("Clock",true) local tl,ic=ck:FindFirstChild("Time",true),ck:FindFirstChild("TimeIcon",true)
 local tp for _,x in ipairs(ck:GetChildren()) do if x:IsA("TextLabel") and x~=tl then tp=x end end
 print("CL clock",tl.Text,tostring(tl.Position),tl.TextSize,tp and tp.Name,tp and tostring(tp.Position),tp and tp.TextSize)
 local th=ck:FindFirstChild("TempIcon",true) local G=UDim2.fromOffset(0,28)
 local a=tp:Clone() a.Name="Day" a.Text="Day 13" a.Position=tp.Position+G a.Parent=ck
 local hz=ck:FindFirstChild("TempHaze") if hz then local h2=hz:Clone() h2.Position=hz.Position+G+UDim2.fromOffset(-14,0) h2.Size=hz.Size+UDim2.fromOffset(28,0) h2.Parent=ck end
 local q=ic:Clone() q.Name="DayIcon" q:ClearAllChildren() q.Visible=true q.ImageColor3=Color3.new(1,1,1) q.ImageTransparency=0 q.Size=UDim2.fromOffset(28,28) q.Position=th.Position+G q.Parent=ck
 local function I(n) q.Image="rbxassetid://99900000000"..n end
 for _,n in ipairs({172,173,174,171}) do I(n) task.wait(.3) end
 while D.T()<ST+.7 do task.wait() end I(172)
 while D.T()<ST+1.4 do task.wait() end I(173)
 while D.T()<ST+2.1 do task.wait() end I(174)
end)
