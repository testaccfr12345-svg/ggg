local RS,RunS=game:GetService("ReplicatedStorage"),game:GetService("RunService")
local p=game.Players.LocalPlayer
local pg=p:WaitForChild("PlayerGui")
local cam=workspace.CurrentCamera
local D={t0=os.clock(),keys={},human=1}
local O=Vector3.new(7990,0,3934)
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={workspace.Terrain} rp.IgnoreWater=true
function D.ground(x,z) local h=workspace:Raycast(Vector3.new(x,120,z),Vector3.new(0,-300,0),rp) return h and h.Position.Y or 0 end
function D.w(x,y,z) return Vector3.new(O.X+x,(y or 0)+D.ground(O.X+x,O.Z+z),O.Z+z) end
function D.T() return os.clock()-D.t0 end
function D.root() return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function ease(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
D.ease=ease
-- keys: {t, yawDeg, pitchDeg, fwd, side}
function D.at(t)
 local K=D.keys local n=#K if n==0 then return nil end
 if t<=K[1][1] then return K[1] end
 for i=2,n do if t<K[i][1] then local a,b=K[i-1],K[i] local s=ease((t-a[1])/(b[1]-a[1]))
  local dy=(b[2]-a[2]+180)%360-180
  return {t,a[2]+dy*s,a[3]+(b[3]-a[3])*s,a[4] or 0,a[5] or 0} end end
 return K[n]
end
function D.yawTo(v) local e=cam.CFrame.Position local d=v-e return math.deg(math.atan2(-d.X,-d.Z)),math.deg(math.atan2(d.Y,math.sqrt(d.X*d.X+d.Z*d.Z))) end
RunS:BindToRenderStep("VidLook",Enum.RenderPriority.Camera.Value-1,function()
 if D.off then return end
 local t=D.T() local yaw,pitch,f,s
 if D.lookAt then local v=D.lookAt(t) if v then yaw,pitch=D.yawTo(v) end end
 local k=D.at(t)
 if k then yaw=yaw or k[2] pitch=pitch or k[3] f,s=k[4],k[5] end
 if D.move then f,s=D.move(t) end
 if yaw then
  local h=D.human
  yaw+=h*(math.noise(t*0.9,1.3)*1.6+math.noise(t*2.7,5.1)*0.35) pitch+=h*(math.noise(t*0.8,8.7)*1.1+math.noise(t*2.4,3.3)*0.3)
  if D.smooth and D.py then local q=1-math.exp(-D.smooth/30) local dy=(yaw-D.py+180)%360-180 yaw=D.py+dy*q pitch=D.pp+(pitch-D.pp)*q end
  D.py,D.pp=yaw,pitch
  cam.CFrame=CFrame.new(cam.CFrame.Position)*CFrame.Angles(0,math.rad(yaw),0)*CFrame.Angles(math.rad(pitch),0,0)
 end
end)
RunS:BindToRenderStep("VidMove",Enum.RenderPriority.Input.Value+3,function()
 if D.off then return end
 local t=D.T() local k=D.at(t) local f,s=0,0
 if D.move then f,s=D.move(t) elseif k then f,s=k[4] or 0,k[5] or 0 end
 p:Move(Vector3.new(s or 0,0,-(f or 0)),true)
end)
function D.sched(t,fn) task.delay(math.max(0,t-D.T()),function() local ok,e=pcall(fn) if not ok then print("CL ERR",e) end end) end

local HIDE={HorizonPCKeyHints=1,HorizonKeyHints=1,HorizonLoadingCorners=1,SpawnSceneSkip=1,HorizonTutorial=1,HorizonAchievement=1,HorizonAchievements=1,HorizonAchievementPopup=1,HorizonTestMenu=1}
D.hide=HIDE
RunS:BindToRenderStep("VidHide",Enum.RenderPriority.Last.Value,function()
 for _,g in ipairs(pg:GetChildren()) do if g:IsA("ScreenGui") and (HIDE[g.Name] or (D.nohud and not (D.keep and D.keep[g.Name]))) and g.Enabled then g.Enabled=false end end
end)

D.tag=function(name,label) task.spawn(function() local m=workspace:WaitForChild(name,20) local head=m:WaitForChild("Head")
 local TAG_H,TAG_TEXT,TAG_PAD=1,0.74,0.22
 local w=game:GetService("TextService"):GetTextSize(label,100,Enum.Font.PatrickHand,Vector2.new(10000,1000)).X/100
 local bb=Instance.new("BillboardGui") bb.Name="HorizonNameTag" bb.Adornee=head local k=w*TAG_H*TAG_TEXT*1.05+TAG_PAD*2
 bb.Size=UDim2.new(k*0.6,math.round(k*14),TAG_H*0.6,14) bb.StudsOffsetWorldSpace=Vector3.new(0,1.55,0) bb.MaxDistance=300 bb.AlwaysOnTop=true bb.LightInfluence=0 bb.ResetOnSpawn=false
 local box=Instance.new("Frame") box.Size=UDim2.fromScale(1,1) box.BackgroundColor3=Color3.fromRGB(16,21,19) box.BackgroundTransparency=0.45 box.BorderSizePixel=0 box.Parent=bb
 local co=Instance.new("UICorner") co.CornerRadius=UDim.new(0.06,0) co.Parent=box
 local l=Instance.new("TextLabel") l.AnchorPoint=Vector2.new(0.5,0.5) l.Position=UDim2.fromScale(0.5,0.5) l.Size=UDim2.fromScale(1,TAG_TEXT) l.BackgroundTransparency=1 l.Font=Enum.Font.PatrickHand l.TextScaled=true l.TextColor3=Color3.fromRGB(237,232,220) l.Text=label l.Parent=box
 local st=Instance.new("UIStroke") st.Color=Color3.fromRGB(16,21,19) st.Transparency=0.6 st.Parent=l bb.Parent=pg end) end

D.box={60,390,560} D.sk=0.64
D.only={HorizonSurvivalHUD=1,HorizonInventoryUI=1,HorizonInventoryMotion=1,HorizonCrosshair=1,HitFx=1,HorizonNameTag=1}
RunS:BindToRenderStep("VidHud",Enum.RenderPriority.Last.Value-1,function()
 if D.nohud then return end
 for _,g in ipairs(pg:GetChildren()) do if g:IsA("ScreenGui") and not D.only[g.Name] and g.Enabled then g.Enabled=false end end
 local y=D.box[3]
 local s=pg:FindFirstChild("HorizonSurvivalHUD") s=s and s:FindFirstChild("SurvivalStats",true)
 if s then local pz=s.Parent.AbsolutePosition s.AnchorPoint=Vector2.new(0,1) s.Position=UDim2.fromOffset(D.box[1]-pz.X,y-pz.Y) local k=s:FindFirstChildOfClass("UIScale") if not D.k0 then D.k0=k and k.Scale or 1 if not k then k=Instance.new("UIScale",s) end end k.Scale=D.k0*D.sk end
 local h=pg:FindFirstChild("HorizonInventoryUI") h=h and h:FindFirstChild("HotbarGroup",true)
 if h then D.hot=h local pz=h.Parent.AbsolutePosition h.AnchorPoint=Vector2.new(1,1) h.Position=UDim2.fromOffset(D.box[2]-pz.X-22,y-pz.Y+(D.hoty or 0)) end
end)
