local AL=require(SS.AvatarLook)
local K=Instance.new("Folder") K.Name="VidKit"
local CS=game:GetService("CollectionService")
local function clean(m) local L=m:GetDescendants() L[#L+1]=m for _,d in ipairs(L) do for _,t in ipairs(CS:GetTags(d)) do CS:RemoveTag(d,t) end if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("BillboardGui") then d:Destroy() end end return m end
local function add(m,n) if not m then print("SRV ERR kit",n) return end m=m:Clone() clean(m) m.Name=n for _,d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Anchored=true end end m.Parent=K return m end
for n,b in pairs({You="Man",Friend="Woman"}) do P.Character.Archivable=true local r=P.Character:Clone() for _,q in ipairs(r:GetDescendants()) do if q:IsA("BaseScript") or q:IsA("ForceField") or q:IsA("Tool") then q:Destroy() end end local d=AL.Defaults[b] local l={Body=b} for k,v in pairs(d) do l[k]=v end if n=="Friend" then l.Hair=5 l.Clothes=5 end local keep={HumanoidRootPart=1,Head=1,Torso=1,["Right Arm"]=1,["Left Arm"]=1,["Right Leg"]=1,["Left Leg"]=1} for _,q in ipairs(r:GetChildren()) do if (q:IsA("BasePart") and not keep[q.Name]) or q:IsA("CharacterMesh") or ((q:IsA("Model") or q:IsA("Folder"))) then q:Destroy() end end for _,q in ipairs(r["Right Arm"]:GetDescendants()) do if q:IsA("BasePart") then q:Destroy() end end AL.dress(r,l) add(r,n) end
for _,n in ipairs({"Captain","Swordsman","Marksman"}) do add(SS.PirateCrew[n],n) end
local function find(name,cls) for _,c in ipairs({SS,RS,WS,game.StarterPack}) do for _,d in ipairs(c:GetDescendants()) do if d.Name==name and (not cls or d:IsA(cls)) and d:FindFirstChildWhichIsA("BasePart",true) then return d end end end end
add(find("SKM_Bear_Animations"),"Bear")
for _,n in ipairs({"Stone Spear","Building Hammer","Cutlass","Captain Cutlass"}) do local t=find(n) print("SRV tool",n,t and t:GetFullName(),t and t.ClassName) if t then add(t,n) end end
add(find("SailRaft","Model"),"Raft")
K.Parent=RS
for _,m in ipairs(K:GetChildren()) do local c={} for _,d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then c[#c+1]=d.Name end end print("SRV kit",m.Name,m.ClassName,#c,table.concat(c,","):sub(1,150)) end
