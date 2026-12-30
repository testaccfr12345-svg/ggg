RunS:UnbindFromRenderStep("VidHud") D.human=0 D.keys={{0,YAW or 135,3},{99,YAW or 135,3}}
local F=Enum.Font.PatrickHand local CR=Color3.fromRGB(237,232,220)
task.spawn(function()
 task.wait(2)
 local cg=pg:WaitForChild("HorizonClockHUD") cg.Enabled=true local ck=cg:FindFirstChild("Clock",true) local tl,ic=ck:FindFirstChild("Time",true),ck:FindFirstChild("TimeIcon",true)
 local tp for _,x in ipairs(ck:GetChildren()) do if x:IsA("TextLabel") and x~=tl then tp=x end end
 print("CL clock",tl.Text,tostring(tl.Position),tl.TextSize,tp and tp.Name,tp and tostring(tp.Position),tp and tp.TextSize)
 local lv,nm for _,x in ipairs(pg:GetDescendants()) do if x:IsA("TextLabel") and string.upper(x.Text)=="LEVEL" and x.AbsolutePosition.Y>400 then lv=x end end
 for _,x in ipairs(lv.Parent:GetChildren()) do if x:IsA("TextLabel") and x~=lv and tonumber(x.Text) then nm=x end end
 print("CL lv",lv:GetFullName(),lv.AbsolutePosition,lv.AbsoluteSize,lv.TextSize,lv.TextXAlignment,nm and nm.AbsolutePosition,nm and nm.AbsoluteSize,nm and nm.TextSize)
 local bg for _,x in ipairs(pg:GetDescendants()) do if x:IsA("TextLabel") and x.Text=="TAB" and x.AbsolutePosition.Y>400 then bg=x end end print("CL tab",bg and bg.AbsolutePosition,bg and bg.AbsoluteSize)
 local gui=Instance.new("ScreenGui") gui.Name="DayUI" gui.IgnoreGuiInset=true gui.DisplayOrder=60 gui.Parent=pg
 local sc=lv.AbsoluteSize.Y/math.max(1,lv.Size.Y.Offset) if lv.Size.Y.Offset==0 then sc=1 end print("CL sc",sc)
 local function put(s,x,y,big,right,k) local o=(big and (nm or lv) or lv):Clone() o.Text=s o.Visible=true o.TextSize=(big and (nm or lv).TextSize or lv.TextSize)*sc*k o.AnchorPoint=Vector2.new(right and 1 or 0,.5) o.Position=UDim2.fromOffset(x,y) o.Size=UDim2.fromOffset(120,40) o.TextXAlignment=right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left o.TextYAlignment=Enum.TextYAlignment.Center o.Parent=gui return o end
 local ins=game:GetService("GuiService"):GetGuiInset().Y local off=cg.IgnoreGuiInset and 0 or 0
 local g2=lv:FindFirstAncestorOfClass("ScreenGui") local add=ins local ly=lv.AbsolutePosition.Y+lv.AbsoluteSize.Y/2+add local ny=nm.AbsolutePosition.Y+nm.AbsoluteSize.Y/2+add
 for _,x in ipairs(pg:GetDescendants()) do if x:IsA("GuiObject") and x.Visible and math.abs(x.AbsolutePosition.X-224)<6 and x.AbsoluteSize.X>50 and x.AbsoluteSize.X<90 then print("CL pill",x:GetFullName(),x.ClassName,x.AbsolutePosition,x.AbsoluteSize,x.BackgroundColor3,x.BackgroundTransparency) for _,c in ipairs(x:GetDescendants()) do if c:IsA("GuiObject") then print("CL in",c.Name,c.ClassName,c.AbsolutePosition,c.AbsoluteSize,c:IsA("TextLabel") and c.TextSize) end end PILL=x end end
 local function mid(s,y,z,t) local o=(lv):Clone() o.Text=s o.TextSize=z o.AnchorPoint=Vector2.new(.5,.5) o.Position=UDim2.new(.5,0,0,y) o.Size=UDim2.fromOffset(500,z+10) o.TextXAlignment=Enum.TextXAlignment.Center o.TextYAlignment=Enum.TextYAlignment.Center o.TextTransparency=t or 0 o.Parent=gui return o end
 mid("DAY",18,19) mid("13",44,46)
 while D.T()<ST+.7 do task.wait() end gui:ClearAllChildren()
 local b=Instance.new("Frame") b.BorderSizePixel=0 b.BackgroundColor3=PILL and PILL.BackgroundTransparency<1 and PILL.BackgroundColor3 or Color3.fromRGB(18,18,21) b.BackgroundTransparency=PILL and PILL.BackgroundTransparency<1 and PILL.BackgroundTransparency or .08 b.Size=UDim2.fromOffset(96,44) b.Position=UDim2.fromOffset(301,12) b.Parent=gui local uc=Instance.new("UICorner") uc.CornerRadius=UDim.new(1,0) uc.Parent=b
 local o=lv:Clone() o.Text="Day 13" o.TextSize=27 o.TextTransparency=0 o.AnchorPoint=Vector2.new(0,0) o.Position=UDim2.new() o.Size=UDim2.fromScale(1,1) o.TextXAlignment=Enum.TextXAlignment.Center o.TextYAlignment=Enum.TextYAlignment.Center o.Parent=b
 while D.T()<ST+1.4 do task.wait() end gui:ClearAllChildren()
 mid("DAY",186,34) mid("13",246,120)
end)
