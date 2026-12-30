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
 a.Position=tp.Position+UDim2.fromOffset(0,30) q.Position=th.Position+UDim2.fromOffset(0,29) if h2 then h2.Position=hz.Position+UDim2.fromOffset(0,30) end
 I(142,38) task.wait(.5)
 while D.T()<ST+.7 do task.wait() end
 local p=Instance.new("Frame") p.AnchorPoint=Vector2.new(1,0) p.Position=UDim2.new(1,-5,0,72) p.Size=UDim2.fromOffset(94,34) p.BackgroundColor3=Color3.fromRGB(16,21,19) p.BackgroundTransparency=.2 p.BorderSizePixel=0 p.Parent=ck local cr=Instance.new("UICorner") cr.CornerRadius=UDim.new(1,0) cr.Parent=p
 if h2 then h2.Visible=false end a.Visible=false q.Parent=p q.AnchorPoint=Vector2.new(.5,.5) q.Position=UDim2.new(0,20,.5,-1) q.Size=UDim2.fromOffset(30,30) q.ZIndex=5
 local a2=a:Clone() a2.Visible=true a2.AnchorPoint=Vector2.new(0,.5) a2.Position=UDim2.new(0,37,.5,0) a2.Size=UDim2.new(1,-38,1,0) a2.TextXAlignment=Enum.TextXAlignment.Left a2.TextSize=25 a2.ZIndex=5 a2.Parent=p
 while D.T()<ST+1.4 do task.wait() end p:Destroy()
 local l=a:Clone() l.Visible=true l.Text="DAY" l.TextSize=17 l.TextTransparency=.15 l.Position=UDim2.new(1,-9,0,68) l.Size=UDim2.fromOffset(100,18) l.Parent=ck
 local n=a:Clone() n.Visible=true n.Text="13" n.TextSize=42 n.Position=UDim2.new(1,-8,0,81) n.Size=UDim2.fromOffset(100,40) n.Parent=ck if h2 then h2.Visible=true h2.Position=UDim2.new(1,-24,0,94) h2.Size=UDim2.fromOffset(80,74) end
end)
