local RS=game.ReplicatedStorage
local m=workspace.SoldierPreview
local ra,la=m["Right Arm"],m["Left Arm"]
local t=m.Torso
local ak=RS.Guns.AKM:Clone()
ak:ScaleTo(1.15)
local h=ak.PrimaryPart
local pts={}
for _,p in ipairs(ak:GetDescendants()) do if p:IsA("BasePart") then
	local s=p.Size/2
	for _,o in ipairs({Vector3.zero,Vector3.new(s.X,s.Y,s.Z),Vector3.new(-s.X,s.Y,s.Z),Vector3.new(s.X,-s.Y,s.Z),Vector3.new(-s.X,-s.Y,s.Z),Vector3.new(s.X,s.Y,-s.Z),Vector3.new(-s.X,s.Y,-s.Z),Vector3.new(s.X,-s.Y,-s.Z),Vector3.new(-s.X,-s.Y,-s.Z),Vector3.new(0,0,s.Z),Vector3.new(0,0,-s.Z)}) do
		table.insert(pts,h.CFrame:PointToObjectSpace(p.CFrame*o))
	end
end end
ak:Destroy()
local function inside(arm,wp) local l=arm.CFrame:PointToObjectSpace(wp) return math.abs(l.X)<0.5 and math.abs(l.Y)<1 and math.abs(l.Z)<0.5 end
local best,bp=1e9,nil
local up0=t.CFrame.UpVector
for er=0.95,1.45,0.05 do for el=0.9,1.6,0.05 do for roll=-40,40,10 do for dz=-0.2,0.2,0.1 do
	local rH=ra.CFrame*Vector3.new(0,-er,dz)
	local lH=la.CFrame*Vector3.new(0,-el,0)
	local f=(lH-rH).Unit
	local up=(up0-f*up0:Dot(f)).Unit
	local cf=CFrame.lookAt(rH,rH+f,up)*CFrame.Angles(0,0,math.rad(roll))
	local n=0
	for _,p in ipairs(pts) do local w=cf*p if inside(ra,w) or inside(la,w) then n+=1 end end
	-- left hand must touch the gun: closest gun point to left hand end within 0.25
	local lmin=1e9 local lend=la.CFrame*Vector3.new(0,-1,0)
	for _,p in ipairs(pts) do local d=(cf*p-lend).Magnitude if d<lmin then lmin=d end end
	local rmin=1e9 local rend=ra.CFrame*Vector3.new(0,-1,0)
	for _,p in ipairs(pts) do local d=(cf*p-rend).Magnitude if d<rmin then rmin=d end end
	local score=n+ (lmin>0.22 and 50 or 0) + (rmin>0.22 and 50 or 0) + math.abs(roll)*0.02
	if score<best then best=score bp={er,el,roll,dz,n,lmin,rmin} end
end end end end
return string.format("best %.2f er %.2f el %.2f roll %d dz %.1f inside %d lmin %.2f rmin %.2f of %d pts",best,bp[1],bp[2],bp[3],bp[4],bp[5],bp[6],bp[7],#pts)
