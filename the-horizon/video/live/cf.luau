local you,fr=E.actor("You"),E.actor("Friend")
local SC={}
local top=RaycastParams.new() top.FilterType=Enum.RaycastFilterType.Include
function E.roof(x,z) top.FilterDescendantsInstances={workspace.Buildings} local q=W*V(x,0,z) local h=workspace:Raycast(V(q.X,80,q.Z),V(0,-90,0),top) return h and h.Position.Y or 20 end
local function on(t,rate) return math.floor(t*rate)~=math.floor((t-1/30)*rate) end
local function pulse(t,a,b,c,d) return smooth((t-a)/(b-a))-smooth((t-c)/(d-c)) end
E.start=ST or 6
local T0=E.start
if SHOT==1 then
 D.human=1.3 D.keys={{0,125,-1},{T0,125,-1},{T0+0.9,125,1},{30,125,2}}
 local b D.lookAt=function(t) if not b then for _,m in ipairs(game:GetService("CollectionService"):GetTagged("Bear")) do if m:IsDescendantOf(workspace) then b=m end end return end local bn=b:FindFirstChildWhichIsA("Bone",true) return bn and bn.TransformedWorldCFrame.Position+V(0,0.6,0) end D.smooth=4
 if TRACE then task.spawn(function() while true do task.wait(0.15) if b then local bn=b:FindFirstChildWhichIsA("Bone",true) local r=D.root() if bn and r then local q=bn.TransformedWorldCFrame.Position print(string.format("CL %.2f d=%.1f (%.0f,%.0f) %s hp%d",D.T(),(q-r.Position).Magnitude,q.X-O.X,q.Z-O.Z,tostring(b:GetAttribute("Doing")),p.Character.Humanoid.Health)) end end end end) end
 SC[1]=function(t) if t<-0.3 then return end local s=t+0.25 local z=mix(-15,6,s/1.05) if z<5 then fr.pose(stand(-2.0-0.7*smooth((z+8)/8),z,180),{{"Run",s*1.45}},{Head=A(0,0,R(-18))}) if on(t,14) then E.dust(-2.2,z-1,4) end end end
end
if SHOT==4 then
 D.off=true D.only.HorizonCrosshair=nil
 SC[4]=function(t) local y=g(0,2)
  local k=smooth((t-0.25)/0.45) local yaw=mix(180-6,180+76,k)
  E.cf=C(0,y+3.0+0.25*smooth(t/0.5),2)*A(0,R(yaw+1.2*math.sin(t*2.1)),0)*A(R(mix(3,-6,k)+0.8*math.sin(t*1.7)),0,0) E.fov=62
  local h=smooth((t-0.62)/0.22)
  fr.pose(C(7.4,g(7.4,3.2)+1.35,3.2)*A(0,R(165),0),{},{["Right Leg"]=A(0,0,R(86)),["Left Leg"]=A(0,0,R(-86)),Torso=A(R(-8),0,0),["Right Arm"]=A(R(8),0,R(-22)),["Left Arm"]=A(R(8),0,R(22)),Head=A(0,0,R(-72*h))*A(R(6*math.sin(t*3)*0.4),0,0)})
 end
end
if SHOT==6 or SHOT==7 then
 if SHOT==6 then D.only.HorizonItemFeed=1 end D.keys=SHOT==6 and {{0,2,2},{30,3,3}} or {{0,180,3},{T0,180,3},{T0+0.2,104,-2},{30,104,-2}}
 SC[SHOT]=function(t) if SHOT==6 then return end local s=smooth((t-0.48)/0.24)
  fr.pose(C(-6.1,0,-37.6)*A(0,R(104),0)*C(-0.2,0,-5.2-1.5*s)*C(0,g(-11,-38.5)+3,0)*A(0,PI,0),{{"Walk",t*1.1,(s>0 and s<1) and 0.6 or 0},{"Stand",t,(s>0 and s<1) and 0.3 or 1}},{Head=A(R(-4),0,R(9*smooth((t-0.3)/0.1)))}) end
end
if SHOT==8 then
 D.off=true local b
 task.spawn(function() while true do task.wait(0.1) if not b then for _,m in ipairs(game:GetService("CollectionService"):GetTagged("Bear")) do if m:IsDescendantOf(workspace) then b=m end end elseif TRACE then print(string.format("CL %.2f %s",D.T(),tostring(b:GetAttribute("Doing")))) end end end)
 local r0=0
 SC[8]=function(t) if not b then return end local bn=b:FindFirstChildWhichIsA("Bone",true) if not bn then return end if not D.bp or t<0 then D.bp=bn.TransformedWorldCFrame.Position end local q=D.bp local r=D.root().Position
  local d=V(r.X-q.X,0,r.Z-q.Z).Unit local k=smooth((t-0.35)/0.6) local dist=(CD or 12.5)+0.8*smooth(t/0.5) local gy=g(q.X-O.X,q.Z-O.Z)
  local e=V(q.X,0,q.Z)+d*dist e=V(e.X-O.X,g(e.X-O.X,e.Z-O.Z)+4.6+0.08*math.sin(t*7),e.Z-O.Z) local to=V(q.X-O.X,gy+mix(3.4,5.9,k),q.Z-O.Z)
  look(e+V(0.12*math.sin(t*5),0,0),to,62,0.8*math.sin(t*4)) E.shake(0.8) end
end
if SHOT==10 then
 D.keys={{0,10,2},{30,10,2}}
 RunS:BindToRenderStep("VidCraft",Enum.RenderPriority.Last.Value,function() local inv=pg:FindFirstChild("HorizonInventoryUI") local m=inv and inv:FindFirstChild("Menu") if not m or not m.Visible then return end
  local k=m:FindFirstChildOfClass("UIScale") local a,b=m.Panels.InventoryPanel,m.Panels.CraftingPanel for _,d in ipairs(a:GetDescendants()) do if d:IsA("GuiObject") then d.Visible=false end end a.Visible=false
  if D.T()>T0-1.5 then local z=0.5156*(1+0.04*smooth((D.T()-T0)/0.7)) k.Scale=z local w=b.AbsoluteSize.X local dx,dy=225-w/2-b.AbsolutePosition.X,172-58-b.AbsolutePosition.Y if math.abs(dx)>0.3 or math.abs(dy)>0.3 then m.Position=m.Position+UDim2.fromOffset(math.floor(dx+0.5),math.floor(dy+0.5)) end end
   end)
end
if SHOT==105 then D.keys={{0,10,2},{30,10,2}} end
if SHOT==11 then
 D.off=true D.nohud=true
 local P,home={},{} local n0
 for _,m in ipairs(workspace:GetDescendants()) do if m:IsA("Model") and (m.Name:find("UnderPalm") or m.Name:find("JunglePalm")) then local q=W:PointToObjectSpace(m:GetPivot().Position) if q.Z<-13 and q.Z>-60 and math.abs(q.X)<12 then print("CL cleared",m.Name) m:PivotTo(m:GetPivot()+V(0,-200,0)) end end end
 local function grab() if #P>0 then return end for _,m in ipairs(workspace.Buildings:GetDescendants()) do if m:IsA("Model") and m:FindFirstChildWhichIsA("BasePart",true) then local up=m.Parent local ok=true while up and up~=workspace.Buildings do if up:IsA("Model") then ok=false end up=up.Parent end if ok then P[#P+1]=m home[m]=m:GetPivot() end end end
  local function rank(m) local s=m.Name if s:find("Found") or s:find("Floor") then return 0 elseif s:find("Roof") then return 2 else return 1 end end
  for i,m in ipairs(P) do m:SetAttribute("VidN",i) end table.sort(P,function(a,b) local x,y=rank(a),rank(b) if x~=y then return x<y end return a:GetAttribute("VidN")<b:GetAttribute("VidN") end) local s={} for i,m in ipairs(P) do s[i]=m.Name end print("CL pieces",#P,table.concat(s," ")) n0=0 for _,m in ipairs(P) do if rank(m)==0 then n0=n0+1 end end end
 SC[11]=function(t) if t<-2.5 then return end grab() local n=#P-n0
  for i,m in ipairs(P) do local at=i<=n0 and -1 or 0.03+0.68*(i-n0-1)/math.max(1,n-1) local u=(t-at)/0.13 local h=home[m]
   if u<0 then m:PivotTo(h+V(0,-300,0)) else local d=(1-cl(u))^2 m:PivotTo(h+V(0,5.5*d,0)) end end
  local s=t*7.4 local ch=math.sin(s*PI) local hz=-22
  you.pose(stand(-4.6,hz,155),{},{["Right Arm"]=A(0,0,R(95+60*ch)),["Left Arm"]=A(0,0,R(-35-10*ch)),Torso=A(R(-6*ch),0,R(4*ch)),Head=A(R(-12),0,0)})
  local w=math.sin(t*9)
  fr.pose(stand(4.4,hz+0.4,200),{{"Stand",t,0.6}},{["Right Arm"]=A(0,0,R(150+8*w)),["Left Arm"]=A(R(-20),0,R(-18)),Head=A(R(-14),0,R(-14))})
  look(V(mix(-9,-5,smooth(t/0.9)),g(-6,-46)+6,-46+t*2),V(0,9.8,-4),61) end
end
if SHOT==13 then
 local cap,s1,s2=E.actor("Captain"),E.actor("Swordsman"),E.actor("Swordsman","S2") local m1=E.actor("Marksman")
 D.only.HorizonDeath=1 D.human=1.5
 D.keys={{0,180,0},{30,180,0}}
 RunS:BindToRenderStep("VidNote",Enum.RenderPriority.Last.Value+1,function() local h=pg:FindFirstChild("HorizonDeath") local cv=h and h:FindFirstChild("Canvas",true) if not cv then return end local k=cv:FindFirstChildOfClass("UIScale") if k then if not D.nk then D.nk=k.Scale end k.Scale=D.nk*1.75 end
  if D.no then cv.Position=D.no return end if D.T()<T0-0.1 then return end
  for _,d in ipairs(cv:GetDescendants()) do if d:IsA("TextLabel") and d.Text:find("Pirates are") then local y=d.AbsolutePosition.Y+d.AbsoluteSize.Y/2+58 D.no=cv.Position+UDim2.fromOffset(0,math.floor(152-y+0.5)) cv.Position=D.no return end end end)
 D.sched(T0-0.45,function() local h=pg:FindFirstChild("HorizonDeath") local n=h and h:FindFirstChild("Notify") if n then n:Fire("Pirates are landing at your base!") else print("CL ERR no notify") end end)
 local CR={{s1,0.2,0,1.0},{s2,-3.4,3.2,1.05},{cap,3.2,4.4,1.0},{m1,-0.9,8.6,1.05}}
 SC[13]=function(t) if t<-0.4 then return end for i,c in ipairs(CR) do local z=-34+25+c[3]*0.9-13*c[4]*t z=math.max(z,-34+6.2+c[3]*0.6) local ph=t*1.12+i*0.13 local x=c[2]
  c[1].pose(stand(x,z,0),{{"Run",ph},{"SwordIdle",ph,0.55}},{["Right Arm"]=A(0,0,R(72+14*math.sin(ph*11)))},c[1]~=m1 and "sword" or nil) if on(t+i*0.3,9) then E.dust(x,z+1,2) end end end
end
if SHOT==15 then
 D.off=true D.only.HorizonCrosshair=1
 local raft=kit:WaitForChild("Raft"):Clone() freeze(raft) raft.Parent=stage
 SC[15]=function(t) local k=smooth(t/0.2) local y=E.roof(0.6,-0.4)+4.9 local ZZ=-0.4
  local rz=46+t*7 local wy=1.1+0.18*math.sin(t*1.9) local cf=C(0,wy,rz)*A(R(1.2*math.sin(t*1.9+1)),0,R(1.5*math.sin(t*1.4))) raft:PivotTo(W*cf)
  fr.pose(cf*C(0.6,1.4+3,-9.5)*A(0,R(180),0),{{"Stand",t,0.35}},{})
  E.cf=C(0.6,y,ZZ)*A(0,R(mix(180+95,180,k)+0.9*math.sin(t*2)),0)*A(R(mix(-2,-15,k)+0.7*math.sin(t*1.6)),0,0) E.fov=60 end
end
E.step=SC[SHOT]
