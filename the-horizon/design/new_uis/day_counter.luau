RunS:UnbindFromRenderStep("VidHud") D.human=0 D.keys={{0,YAW or 135,3},{99,YAW or 135,3}}
local F=Enum.Font.PatrickHand local CR=Color3.fromRGB(237,232,220)
task.spawn(function()
 task.wait(2)
 local cg=pg:WaitForChild("HorizonClockHUD") cg.Enabled=true local ck=cg:FindFirstChild("Clock",true) local tl,ic=ck:FindFirstChild("Time",true),ck:FindFirstChild("TimeIcon",true)
 local tp for _,x in ipairs(ck:GetChildren()) do if x:IsA("TextLabel") and x~=tl then tp=x end end
 print("CL clock",tl.Text,tostring(tl.Position),tl.TextSize,tp and tp.Name,tp and tostring(tp.Position),tp and tp.TextSize)
 local G=UDim2.fromOffset(0,29)
 local a=tp:Clone() a.Name="Day" a.Text="Day" a.Position=tp.Position+G a.Parent=ck
 local hz=ck:FindFirstChild("TempHaze") if hz then local h2=hz:Clone() h2.Position=hz.Position+G h2.Parent=ck end
 local n=tl:Clone() n.Name="DayNumber" n.AnchorPoint=Vector2.new(.5,.5) n.TextColor3=Color3.fromRGB(233,185,73) n.TextXAlignment=Enum.TextXAlignment.Center n.TextYAlignment=Enum.TextYAlignment.Center n.Size=UDim2.fromOffset(60,40) n.Position=UDim2.new(1,-21,0,37+29+13-1) n.Parent=ck
 local function N(s) n.Text=s n.TextSize=#s>2 and 25 or 32 end
 N("13") while D.T()<ST+.7 do task.wait() end N("5") while D.T()<ST+1.4 do task.wait() end N("128")
end)
