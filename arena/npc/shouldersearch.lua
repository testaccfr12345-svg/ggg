local RS=game.ReplicatedStorage
local m=workspace.SoldierPreview
local t=m.Torso
local tcf=t.CFrame
local head=m.Head
local ak=RS.Guns.AKM:Clone() ak:ScaleTo(1.15)
local h=ak.PrimaryPart
local pts={}
for _,p in ipairs(ak:GetDescendants()) do if p:IsA("BasePart") then
	local s=p.Size/2
	for _,o in ipairs({Vector3.zero,Vector3.new(s.X,s.Y,s.Z),Vector3.new(-s.X,s.Y,s.Z),Vector3.new(s.X,-s.Y,s.Z),Vector3.new(-s.X,-s.Y,s.Z),Vector3.new(s.X,s.Y,-s.Z),Vector3.new(-s.X,s.Y,-s.Z),Vector3.new(s.X,-s.Y,-s.Z),Vector3.new(-s.X,-s.Y,-s.Z),Vector3.new(0,0,s.Z),Vector3.new(0,0,-s.Z)}) do
		table.insert(pts,h.CFrame:PointToObjectSpace(p.CFrame*o)) end end end
ak:Destroy()
local function inBox(cf,half,wp) local l=cf:PointToObjectSpace(wp) return math.abs(l.X)<half.X and math.abs(l.Y)<half.Y and math.abs(l.Z)<half.Z end
local pivot=tcf*Vector3.new(1.5,0.5,0)
local shoulderTop=tcf*Vector3.new(1.0,1.0,0)
local best,bp=1e9,nil
for pitch=15,55,5 do for yaw=0,45,5 do for rx=0.85,1.25,0.1 do for ry=1.05,1.3,0.05 do for rz=-0.1,0.5,0.1 do for roll=-30,30,15 do
	local dl=Vector3.new(-math.sin(math.rad(yaw))*math.cos(math.rad(pitch)), -math.sin(math.rad(pitch)), -math.cos(math.rad(yaw))*math.cos(math.rad(pitch)))
	local d=tcf:VectorToWorldSpace(dl)
	local Y=-d local X=Y:Cross(tcf.LookVector) if X.Magnitude<0.1 then X=tcf.RightVector end X=X.Unit if X:Dot(tcf.RightVector)<0 then X=-X end
	local armCF=CFrame.fromMatrix(pivot+d*1,X,Y,X:Cross(Y).Unit)
	local grip=armCF*Vector3.new(0,-1.12,0)
	local rest=tcf*Vector3.new(rx,ry,rz)
	local f=(rest-grip).Unit
	local up=(tcf.UpVector-f*tcf.UpVector:Dot(f))
	if up.Magnitude<0.05 then continue end
	-- muzzle must go up/back over the shoulder: gun -Z (muzzle) points along f
	local cf=CFrame.lookAt(grip,grip+f,up.Unit)*CFrame.Angles(0,0,math.rad(roll))
	local n=0 local restMin=1e9 local handMin=1e9
	local hend=armCF*Vector3.new(0,-1,0)
	for _,p in ipairs(pts) do local w=cf*p
		if inBox(armCF,Vector3.new(0.5,1,0.5),w) or inBox(tcf,Vector3.new(1,1,0.5),w) or inBox(head.CFrame,Vector3.new(0.6,0.6,0.6),w) or inBox(m["Left Arm"].CFrame,Vector3.new(0.5,1,0.5),w) then n+=1 end
		local dr=(w-shoulderTop).Magnitude if dr<restMin then restMin=dr end
		local dh=(w-hend).Magnitude if dh<handMin then handMin=dh end
	end
	local score=n*2+(restMin>0.35 and 40 or restMin*5)+(handMin>0.22 and 40 or 0)
	if score<best then best=score bp={pitch,yaw,rx,ry,rz,roll,n,restMin,handMin} end
end end end end end end
return string.format("best %.2f pitch %d yaw %d rest (%.2f,%.2f,%.2f) roll %d inside %d restMin %.2f handMin %.2f",best,bp[1],bp[2],bp[3],bp[4],bp[5],bp[6],bp[7],bp[8],bp[9])
