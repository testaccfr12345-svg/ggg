local IS=game:GetService("InsertService")
local vm=game.ReplicatedStorage.Uzi_Viewmodel local old=vm.UP6 local g=vm.Gun
local m=IS:LoadAsset(78877974408687)
local mp=m:FindFirstChildWhichIsA("MeshPart",true)
if not mp then return "no meshpart: "..m:GetFullName() end
local K=0.021
local nb=Vector3.new(4.93,26.104,47.706)
local raw=mp.Size
mp.Parent=nil m:Destroy()
mp.Name="UP6" mp.Size=nb*K
mp.Color=old.Color mp.Material=old.Material mp.CanCollide=false mp.CanTouch=false mp.CanQuery=false mp.CastShadow=false mp.Massless=true mp.Anchored=false
mp.CFrame=old.CFrame*CFrame.new(-0.12*K,0,-1.167*K)
local w=Instance.new("Weld") w.Part0=g w.Part1=mp w.C0=g.CFrame:ToObjectSpace(mp.CFrame) w.Parent=mp
local bk=game.ServerStorage:FindFirstChild("UziBackup") or Instance.new("Folder",game.ServerStorage) bk.Name="UziBackup"
old.Parent=bk old.Name="UP6_original"
mp.Parent=vm
return "raw size "..tostring(raw).." new "..tostring(mp.Size).." mesh "..mp.MeshId
