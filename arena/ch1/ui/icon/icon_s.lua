task.wait(0.5) local RS=game:GetService("ReplicatedStorage") local Tags=game:GetService("CollectionService")
T.put(Vector3.new(0,0,80),Vector3.new(0,0,0))
local m=RS.People.VARGO:Clone() m.Name="VARGO" local h=m:FindFirstChildOfClass("Humanoid") h.RequiresNeck=false h.BreakJointsOnDeath=false
local r=m.HumanoidRootPart r.Anchored=true m.PrimaryPart=r r.CFrame=CFrame.new(0,3,0) m:SetAttribute("Pose","pistol_aim") m:SetAttribute("Hold","pistol") m.Parent=workspace Tags:AddTag(m,"Person")
