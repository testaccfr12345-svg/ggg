for _,n in ipairs({"AvatarParts","AvatarLook"}) do local x=SS:FindFirstChild(n) if x then x:Clone().Parent=RS else print("SRV ERR none",n) end end
S.empty() S.give("stone_spear",1) P:SetAttribute("Ghost",true) S.sky(0.6,"Clear") S.sched(0.8,S.calm) S.sched(ST-2,function() S.sky(0.6,"Clear") end)
S.tp(CFrame.lookAt(S.gp(40,60,3),S.gp(0,0,3)))
local ZL={{6.3,2,-.62},{40,2,.3}}
S.sched(3,function() for i,e in ipairs(ZL) do local at=S.gp(e[1],70,3) local z=S.zombie(e[2],at,at+Vector3.new(e[3]*9,0,-9),{}) if z then z:SetAttribute("Vid",i) local h=z:FindFirstChild("HumanoidRootPart") h.Anchored=true h.CFrame=CFrame.lookAt(at,at+Vector3.new(e[3],0,-1)) end end print("SRV zombies") end)
S.sched(5,S.open)
