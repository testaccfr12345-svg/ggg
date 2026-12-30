RunS:UnbindFromRenderStep("VidHud") D.human=0 D.keys={{0,YAW or 135,3},{99,YAW or 135,3}}
local F=Enum.Font.PatrickHand local CR=Color3.fromRGB(237,232,220)
task.spawn(function()
 task.wait(2)
 local cg=pg:WaitForChild("HorizonClockHUD") cg.Enabled=true local ck=cg:FindFirstChild("Clock",true) local tl,ic=ck:FindFirstChild("Time",true),ck:FindFirstChild("TimeIcon",true)
 local tp for _,x in ipairs(ck:GetChildren()) do if x:IsA("TextLabel") and x~=tl then tp=x end end
 print("CL clock",tl.Text,tostring(tl.Position),tl.TextSize,tp and tp.Name,tp and tostring(tp.Position),tp and tp.TextSize)
 local a=tp:Clone() a.Name="Day" a.Text="Day 13" a.Position=tp.Position+UDim2.fromOffset(0,28) a.Parent=ck
 local hz=ck:FindFirstChild("TempHaze") local h2=hz and hz:Clone() if h2 then h2.Position=hz.Position+UDim2.fromOffset(0,28) h2.Parent=ck end
 local th=ck:FindFirstChild("TempIcon",true) local q=ic:Clone() q.Name="DayIcon" q:ClearAllChildren() q.Visible=true q.ImageColor3=Color3.new(1,1,1) q.ImageTransparency=0 q.Size=UDim2.fromOffset(40,40) q.Position=th.Position+UDim2.fromOffset(0,28) q.Parent=ck
 local function I(n,s) q.Image="rbxassetid://99900000000"..n q.Size=UDim2.fromOffset(s,s) end
 local tp0,ap0,hp0,qp0=tl.Position,a.Position,th.Position,q.Position
 I(142,38) task.wait(.4) I(143,37) task.wait(.4) I(141,37) print("CL icons",tostring(ic.Position),tostring(th.Position),tostring(q.Position),ic.Size.X.Offset)
 while D.T()<ST+.7 do task.wait() end I(142,38)
 while D.T()<ST+1.4 do task.wait() end I(143,37)
 while D.T()<ST+2.1 do task.wait() end I(142,41)
 a.TextSize=tl.TextSize a.Size=tl.Size a.Position=tp0 q.Position=ic.Position+UDim2.fromOffset(0,-2)
 local sh=UDim2.fromOffset(0,32) local t2=tp:Clone() t2.Name="T2" t2.Position=tp.Position+UDim2.fromOffset(0,4) t2.Parent=ck local i2=ic:Clone() i2.Name="I2" i2.Position=hp0+UDim2.fromOffset(0,4) i2.Size=UDim2.fromOffset(34,34) i2.Parent=ck
 tl.TextTransparency=1 for _,s in ipairs(tl:GetChildren()) do if s:IsA("UIStroke") then s.Enabled=false end end ic.Visible=false tp.Position=tp.Position+sh th.Position=hp0+sh
 while true do t2.Text=tl.Text tl.TextTransparency=1 task.wait() end
end)
