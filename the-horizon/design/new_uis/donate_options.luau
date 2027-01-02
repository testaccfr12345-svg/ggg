local bgui=Instance.new("ScreenGui") bgui.IgnoreGuiInset=true bgui.DisplayOrder=-50 bgui.Parent=game.Players.LocalPlayer.PlayerGui
local bi=Instance.new("ImageLabel") bi.BorderSizePixel=0 bi.Size=UDim2.fromScale(1,1) bi.Image="rbxassetid://990000001" bi.Parent=bgui
local gui=game.Players.LocalPlayer.PlayerGui:WaitForChild("HorizonLobby")
local P=gui.Lobby.Pages local C=P.Second.ContentPanel local page=C:WaitForChild("Leaderboard")
local ACC,TEXT,DARK,PANEL=Color3.fromRGB(233,185,73),Color3.fromRGB(237,232,220),Color3.fromRGB(27,26,20),Color3.fromRGB(16,21,19)
local W=Color3.new(1,1,1) local at,dim2=UDim2.fromOffset,UDim2.new local CE,RI=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function mk(c,p,par) local i=Instance.new(c) if i:IsA("GuiObject") then i.BorderSizePixel=0 i.BackgroundTransparency=1 end for k,v in pairs(p) do i[k]=v end i.Parent=par return i end
local function rd(i,r) mk("UICorner",{CornerRadius=UDim.new(0,r)},i) return i end
local function st(i,t) mk("UIStroke",{Color=TEXT,Transparency=t,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},i) return i end
local function tx(par,s,z,pos,size,more) local p={Font=Enum.Font.PatrickHand,Text=s,TextSize=z,TextColor3=TEXT,Position=pos,Size=size,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=22} for k,v in pairs(more or {}) do p[k]=v end return mk("TextLabel",p,par) end
local function rb(par,z,x,y,c) return mk("ImageLabel",{Image="rbxassetid://990000002",Size=at(z,z),AnchorPoint=Vector2.new(.5,.5),Position=at(x,y),ImageColor3=c or ACC,ZIndex=22},par) end
local function yb(par,s,z,pos,size) local b=rd(mk("Frame",{BackgroundColor3=ACC,BackgroundTransparency=0,Position=pos,Size=size,ZIndex=21},par),12) tx(b,s,z,at(0,-1),UDim2.fromScale(1,1),{TextXAlignment=CE,TextColor3=DARK}) return b end
local function back(par,pos) local b=st(rd(mk("Frame",{BackgroundColor3=W,BackgroundTransparency=.93,Position=pos,Size=at(140,56),ZIndex=21},par),12),.86) mk("ImageLabel",{Image="rbxassetid://111560708284255",Size=at(26,26),AnchorPoint=Vector2.new(.5,.5),Position=at(29,28),ImageColor3=TEXT,ZIndex=22},b) tx(b,"Back",32,at(50,0),dim2(1,-54,1,0)) return b end
local function cream(par,r) local s=rd(mk("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=TEXT,BackgroundTransparency=0,ZIndex=21},par),r) mk("UIGradient",{Rotation=-90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.65),NumberSequenceKeypoint.new(.75,1),NumberSequenceKeypoint.new(1,1)})},s) end
local AM={"100","1,000","10,000","100,000"} local PL={"3rd place","2nd place","1st place","1st place"}
local function win(w,h,t) return rd(mk("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=dim2(.5,0,0,372),Size=at(w,h),BackgroundColor3=PANEL,BackgroundTransparency=t or .32,ZIndex=20,Visible=false},gui.Top),14) end
local a=win(760,412)
tx(a,"Donate",45,at(24,17),at(500,44)) tx(a,"Your support helps The Horizon grow.",27,at(24,58),at(600,28),{TextTransparency=.4})
for i=1,4 do local c=rd(mk("Frame",{BackgroundColor3=W,BackgroundTransparency=.94,Position=at(24+((i-1)%2)*361,104+math.floor((i-1)/2)*96),Size=at(351,86),ZIndex=21},a),12) if i==2 then cream(c,12) end rb(c,38,44,43) tx(c,AM[i],42,at(78,0),dim2(1,-90,1,-2)) end
mk("Frame",{Position=at(24,314),Size=at(712,2),BackgroundColor3=TEXT,BackgroundTransparency=.88,ZIndex=21},a)
back(a,at(24,336)) tx(a,"You will be",25,at(188,335),at(200,25),{TextTransparency=.4}) tx(a,"2nd place",40,at(188,356),at(240,38)) yb(a,"Donate R$ 1,000",36,at(476,336),at(260,56))
local b=win(520,470)
tx(b,"Donate",45,at(24,17),at(400,44))
for i=1,4 do local y=74+(i-1)*76 if i>1 then mk("Frame",{Position=at(24,y),Size=at(472,1),BackgroundColor3=TEXT,BackgroundTransparency=.88,ZIndex=21},b) end rb(b,34,46,y+38) tx(b,AM[i],38,at(80,y+7),at(220,38)) tx(b,PL[i],24,at(80,y+41),at(220,26),{TextTransparency=.4}) yb(b,"Donate",32,at(356,y+13),at(140,50)) end
back(b,at(24,394))
local c=rd(mk("Frame",{AnchorPoint=Vector2.new(1,0),Position=dim2(1,0,0,60),Size=at(300,284),BackgroundColor3=PANEL,BackgroundTransparency=.03,ZIndex=20,Visible=false},page),14) st(c,.86)
for i=1,4 do local y=10+(i-1)*66 if i>1 then mk("Frame",{Position=at(16,y),Size=at(268,1),BackgroundColor3=TEXT,BackgroundTransparency=.88,ZIndex=21},c) end rb(c,30,38,y+33) tx(c,AM[i],34,at(64,y),at(130,64)) yb(c,"Donate",27,at(174,y+11),at(110,44)) end
local d=mk("Frame",{Position=at(0,276),Size=dim2(1,0,0,256),ZIndex=20,Visible=false},page)
for i=1,4 do local k=rd(mk("Frame",{BackgroundColor3=W,BackgroundTransparency=.94,Position=at((i-1)*195.5,0),Size=at(185.5,256),ZIndex=21},d),12) rb(k,54,92,56) tx(k,AM[i],42,at(0,92),dim2(1,0,0,44),{TextXAlignment=CE}) tx(k,PL[i],24,at(0,136),dim2(1,0,0,26),{TextXAlignment=CE,TextTransparency=.4}) yb(k,"Donate",32,at(14,190),at(157.5,52)) end
local function till(t) while workspace.DistributedGameTime<t do task.wait() end end
till(9) P.Visible=false a.Visible=true till(11) a.Visible=false b.Visible=true till(13) b.Visible=false P.Visible=true c.Visible=true till(15) c.Visible=false
for _,x in pairs(page:GetChildren()) do if x:IsA("GuiObject") and x~=d and x.AbsolutePosition.Y>=page.AbsolutePosition.Y+252*(gui.AbsoluteSize.Y/720) then x.Visible=false end print("CH",x.Name,x.ClassName) end
page.Donate.Visible=false d.Visible=true local bk=back(page,dim2(1,-140,0,-4))
