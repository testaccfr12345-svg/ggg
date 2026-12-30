local Pl=game:GetService("Players").LocalPlayer local RS=game:GetService("RunService") local PG=Pl.PlayerGui
local DNA=PG:WaitForChild("HorizonLobby").Lobby.Main.Second.MenuButtons.GeneticsButton.Icon.Image
local lc=workspace.LobbyCamera local cf=lc.CFrame
local fl=Vector3.new(cf.LookVector.X,0,cf.LookVector.Z).Unit local base=(cf*CFrame.new(.65,-7.7,-14.4)).Position
local at=CFrame.lookAt(base,base+fl)
local function W(r,f,u) return (at*CFrame.new(r,u or 0,-f)).Position end
for _,s in ipairs(PG:GetChildren()) do if s:IsA("ScreenGui") then s.Enabled=false end end
local cam local function view(r,b,h,d) local eye=W(r,b,h) cam=CFrame.lookAt(eye,eye+fl*10+Vector3.new(0,d,0)) lc.CFrame=cam end
view(-7.4,-15.6,4.3,-.75)
RS:BindToRenderStep("LBcam",Enum.RenderPriority.Last.Value,function() workspace.CurrentCamera.CFrame=cam workspace.CurrentCamera.FieldOfView=48 end)
local A,T=Color3.fromRGB(233,185,73),Color3.fromRGB(237,232,220)
local function mk(c,p,par) local o=Instance.new(c) for k,v in pairs(p) do o[k]=v end o.Parent=par return o end
local R,M,LF=Enum.TextXAlignment.Right,Enum.TextXAlignment.Center,Enum.TextXAlignment.Left
local Q={{75522883477679,"Catch 5 fish","5 / 5",true},{129088461418397,"Collect 40 planks","26 / 40"},{121214031929295,"Cook 3 steaks","0 / 3"}}
local function page() local g=mk("ScreenGui",{IgnoreGuiInset=true,DisplayOrder=50},PG) local bg=mk("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BorderSizePixel=0},g)
 local st=mk("Frame",{Size=UDim2.fromOffset(1280,720),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=1},g)
 local function tx(s,z,x,y,w,al,c,tr) return mk("TextLabel",{Font=Enum.Font.PatrickHand,Text=s,TextSize=z,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,z),BackgroundTransparency=1,TextColor3=c or T,TextTransparency=tr or 0,TextXAlignment=al or LF},st) end
 local function pic(id,s,x,y,c) return mk("ImageLabel",{Image=id,Size=UDim2.fromOffset(s,s),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(x,y),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,ImageColor3=c or Color3.new(1,1,1)},st) end
 local b=mk("Frame",{Position=UDim2.fromOffset(56,618),Size=UDim2.fromOffset(224,52),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.93,BorderSizePixel=0},st) mk("UICorner",{CornerRadius=UDim.new(0,12)},b) mk("UIStroke",{Color=T,Transparency=.86,Thickness=1},b)
 mk("ImageLabel",{Image="rbxassetid://111560708284255",Size=UDim2.fromOffset(24,24),Position=UDim2.fromOffset(16,14),BackgroundTransparency=1,ImageColor3=T},b) mk("TextLabel",{Font=Enum.Font.PatrickHand,Text="Back",TextSize=32,TextColor3=T,Position=UDim2.fromOffset(52,0),Size=UDim2.new(1,-52,1,0),BackgroundTransparency=1,TextXAlignment=LF},b)
 return g,bg,tx,pic,st end
local g1,s1,tx,pic,st=page()
mk("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.16),NumberSequenceKeypoint.new(.32,.24),NumberSequenceKeypoint.new(.46,.5),NumberSequenceKeypoint.new(.62,.75),NumberSequenceKeypoint.new(1,.88)})},s1)
tx("Daily",60,60,60,300)
for i,q in ipairs(Q) do local y=190+(i-1)*88 pic("rbxassetid://"..q[1],64,92,y) tx(q[2],38,146,y-19,300,nil,nil,q[4] and .5 or 0) tx(q[4] and "Done" or q[3],34,380,y-17,140,R,A) end
mk("Frame",{Position=UDim2.fromOffset(60,430),Size=UDim2.fromOffset(460,2),BackgroundColor3=T,BackgroundTransparency=.7,BorderSizePixel=0},st)
pic(DNA,46,92,486,A) tx("1 free spin",38,146,467,260) tx("1 / 3",34,380,469,140,R,A)
print("PR done")
