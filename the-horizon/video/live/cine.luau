D.off=true D.nohud=true E.start=6
local you,fr=E.actor("You"),E.actor("Friend")
local SC={}
local top=RaycastParams.new() top.FilterType=Enum.RaycastFilterType.Include
function E.roof(x,z) top.FilterDescendantsInstances={workspace.Buildings} local q=W*V(x,0,z) local h=workspace:Raycast(V(q.X,80,q.Z),V(0,-90,0),top) return h and h.Position.Y or 20 end
local function on(cf,t,rate) return math.floor(t*rate)~=math.floor((t-1/30)*rate) end
local function pulse(t,a,b,c,d) return smooth((t-a)/(b-a))-smooth((t-c)/(d-c)) end
local function arms(r,l) return A(0,0,R(r)),A(0,0,R(-l)) end

SC[2]=function(t) -- you alone, friend gone past camera, bear behind
 local x,z=1,-42
 local h=-62*pulse(t,0.02,0.22,0.62,0.86)
 you.pose(stand(x,z,0),{{"Stand",t,0.6}},{Torso=A(0,0,R(h*0.12)),Head=A(0,0,R(h))*A(R(4),0,0),["Right Arm"]=A(R(-6),0,R(10)),["Left Arm"]=A(R(-6),0,R(-10))})
 local bz=mix(-17,-29,t/1.0) E.bear(stand(x-5.2,bz,8)*C(0,-3,0),"Run",t*1.1+0.2)
 look(V(x+0.4,g(x,z)+3.6,z-7.6+0.25*t),V(x-0.55,g(x,z)+4.05,z),50)
 E.shake(0.6)
end
SC[3]=function(t) -- lying on the wet sand, from above
 local mz=6 local y=g(0,mz) local up1,up2=smooth((t-0.55)/0.3),smooth((t-0.85)/0.3)
 local a={["Right Arm"]=A(R(-58),0,0),["Left Arm"]=A(R(-50),0,0),["Right Leg"]=A(R(-9),0,0),["Left Leg"]=A(R(-12),0,0)}
 local h1,h2={},{} for k,v in pairs(a) do h1[k]=v h2[k]=v end
 h1.Head=A(R(-26*up1),0,R(-34*smooth((t-0.8)/0.25))) h2.Head=A(R(-26*up2),0,R(34*smooth((t-1.05)/0.2)))
 local tilt=math.deg(math.atan2(g(0,mz-3)-g(0,mz+3),6))
 you.pose(C(1.9,y+0.55,mz)*A(R(tilt),0,0)*A(R(90),0,0)*A(0,0,R(8)),{},h1) fr.pose(C(-1.9,y+0.55,mz+0.4)*A(R(tilt),0,0)*A(R(90),0,0)*A(0,0,R(-10)),{},h2)
 E.cf=C(0,y+15.5-t*1.1,mz+0.3)*A(R(-90),0,0)*A(0,0,R(180-3+t*4)) E.fov=54
end
SC[5]=function(t) -- bare feet
 local z=-4 local up=out((t-0.12)/0.18) local wig=12*math.sin(t*19)*up local cut=t>0.5
 you.pose(stand(1.75,z,180),{},{["Right Leg"]=A(R(-4*up),0,R(34*up+wig*0.6)),Torso=A(R(5*up),0,R(-3*up)),Head=A(R(26),0,R(cut and 0 or 0)),["Right Arm"]=A(R(-14),0,R(-10*up)),["Left Arm"]=A(R(-24*up),0,R(-14*up))})
 local n=smooth((t-0.62)/0.14) fr.pose(stand(-1.75,z-0.2,180),{{"Stand",t,0.5}},{Head=A(0,0,R(-24*(1-n)))*A(R(24*(1-n)),0,0)*A(0,0,R(-34*n)),["Left Arm"]=A(R(-8),0,R(12))})
 if cut then look(V(1.1,g(0,z)+1.7,z+9.6-0.5*t),V(1.25,g(0,z)+2.5,z),38,-2) else look(V(0.6,g(0,z)+2.6,z+12.6-0.6*t),V(0,g(0,z)+3.0,z),46,0) end
end
local function duo(t,y0,bx,bz,isroof) -- the locked joke framing
 local function at(x,z,yaw) return C(bx+x,y0+3,bz+z)*A(0,R(yaw),0) end return at end
SC[9]=function(t)
 local bx,bz=0,BZ or 0 local y=g(bx,bz)
 local look1=pulse(t,-0.2,0,0.24,0.4)
 local go=t-0.72 local turn=smooth(go/0.16) local fx=go>0.1 and math.min(60,5*(go-0.1)+15*(go-0.1)^1.6) or 0 local run=cl((go-0.04)/0.14)
 local meet=pulse(t,0.3,0.44,0.66,0.78)
 fr.pose(stand(bx-2.05-fx,bz,90*turn),{{"Stand",t,1-run},{"Run",math.max(0,go)*1.4,run}},run<1 and {Head=A(0,0,R(112*look1*0.7-50*meet)),["Right Arm"]=A(0,0,R(55*(1-run)*smooth((t-0.4)/0.15))),["Left Arm"]=A(0,0,R(-55*(1-run)*smooth((t-0.4)/0.15)))} or {})
 if go>0.1 and t<1.6 and on(nil,t,15) then E.dust(bx-1.9-fx+0.8,bz,5) end
 local see=pulse(t,0.86,1.08,1.62,1.78) local sad=smooth((t-1.45)/0.25)
 you.pose(stand(bx+2.05,bz,0),{{"Stand",t,0.7}},{Torso=A(0,0,R(14*see)),Head=A(0,0,R(-78*look1+50*meet+ 58*see))*A(R(9*sad),0,0),["Right Arm"]=A(0,0,R(46*(smooth((t-0.4)/0.15)-sad))),["Left Arm"]=A(0,0,R(-46*(smooth((t-0.4)/0.15)-sad)))})
 E.bear(stand(bx-0.1,bz+10.5,2)*C(0,-3,0),"Rear",math.min(0.62+t*0.5,1.5))
 look(V(bx,y+4.1,bz-14.6),V(bx,y+3.9,bz),52)
end
SC[12]=function(t) -- king of the roof, the pirate ship right behind
 local kx,kz=0.6,-0.4 local y=E.roof(kx,kz)
 local up=out((t-0.35)/0.2) local slide=smooth((t-1.15)/0.7)
 you.pose(C(kx,y+3,kz)*A(0,R(-4),0),{},{Torso=A(R(-7),0,0)*A(R(1.5*math.sin(t*2.4)),0,0),Head=A(R(-9-5*up),0,0),["Right Leg"]=A(R(-11),0,0),["Left Leg"]=A(R(-11),0,0),["Left Arm"]=A(R(-38),0,R(12)),["Right Arm"]=A(R(-mix(20,158,up)+5*math.sin(t*9)*up),0,R(8))},"spear")
 local s=smooth((t-0.1)/0.6) local turn=smooth((t-1.85)/0.3) local fx=mix(-7.5,-3.3,s)
 fr.pose(C(fx,E.roof(fx,kz)+3,kz)*A(0,R(mix(-80,8,smooth((t-0.62)/0.2))+165*turn),0),{{"Walk",t*1.3,1-s},{"Stand",t,s}},s>0.9 and {["Left Arm"]=A(R(-38*(1-turn)),0,R(10)),["Right Arm"]=A(R(-38*(1-turn)),0,R(10)),Head=A(R(-10*(1-turn)),0,0)} or {})
 local o=C(-1.0,y,kz)*A(0,R(mix(38,0,slide)),0)
 local a,b=o*V(mix(0.4,0.2,slide),mix(1.8,4.4,slide),-13.6),o*V(mix(0,-0.6,slide),mix(3.5,4.0,slide),0)
 look(a,b,56,0)
end
SC[14]=function(t) -- same framing as the friend joke, now on the roof
 local y=E.roof(0,-0.4) local see=pulse(t,0.12,0.4,2,3)
 you.pose(C(2.05,E.roof(2.05,-0.4)+3,-0.4),{{"Stand",t,0.7}},{Torso=A(0,0,R(14*see)),Head=A(0,0,R(56*see))*A(R(4+6*smooth((t-0.8)/0.2)),0,0),["Right Arm"]=A(R(-4),0,R(8)),["Left Arm"]=A(R(-4),0,R(-8))},"spear")
 look(V(0,y+4.1,-14.6),V(0,y+3.9,0),52)
end
if SHOT==16 or SHOT==17 then
 local raft=kit:WaitForChild("Raft"):Clone() freeze(raft) for _,d in ipairs(raft:GetDescendants()) do if d:IsA("BasePart") then d.CanQuery=true end end raft.Parent=stage raft:PivotTo(C(0,500,0))
 local rr=RaycastParams.new() rr.FilterType=Enum.RaycastFilterType.Include rr.FilterDescendantsInstances={raft} E.dk={}
 function E.deck(x,z) local k=x*1000+z local y=E.dk[k] if not y then local q=E.rcf local at=raft:GetPivot() local h=workspace:Raycast((at*C(x,7,z)).Position,V(0,-20,0),rr) y=h and h.Position.Y-at.Y or 1.4 E.dk[k]=y print("CL deck",x,z,y) end return y end
 function E.raft(cf) raft:PivotTo(W*cf) end
end
SC[16]=function(t)
 local rz=20+t*3 local wy=1.1+0.12*math.sin(t*2) local dip=t>0.72 and -0.5*math.exp(-(t-0.72)*5)*math.cos((t-0.72)*9) or 0
 local cf=C(0,wy+dip,rz) E.raft(cf)
 fr.pose(cf*C(-3.2,E.deck(-3.2,2)+3,2)*A(0,R(180),0),{{"Stand",t,0.4}},{["Right Arm"]=A(0,0,R(48)),["Left Arm"]=A(0,0,R(-14))})
 local lz=-8.5 local d=E.deck(3.2,lz)
 local s=t+0.02 local j=cl((s-0.26)/0.48) local z=mix(-3,rz+lz,cl(s/0.74)) local y=mix(-0.6,wy+dip+d,j)+4.6*math.sin(j*PI) if j<=0 then y=math.max(g(3.2,z),-0.6) end
 local air=math.sin(j*PI) local land=t>0.74 and math.exp(-(t-0.74)*6) or 0
 you.pose(C(3.2,y+3-0.5*land,z)*A(R(-8*air),0,0)*A(0,R(180),0),{{"Run",s*1.4,1-0.6*air}},air>0 and {["Right Arm"]=A(0,0,R(80*air)),["Left Arm"]=A(0,0,R(-80*air))} or {Torso=A(R(14*land),0,0)},"spear")
 look(V(-12+t*1.5,8.4,rz+13+t),V(1.6,3.6,rz-7),56,-1.5) E.shake(0.5)
end
SC[17]=function(t)
 local rz=52+t*8 local wy=1.1+0.18*math.sin(t*1.9) local cf=C(0,wy,rz)*A(R(1.3*math.sin(t*1.9+1)),0,R(1.5*math.sin(t*1.4))) E.raft(cf)
 local h=smooth((t-1.5)/0.3)
 you.pose(cf*C(2.4,E.deck(2.4,9)+3,9)*A(0,R(176),0),{{"Stand",t,0.35}},{Head=A(0,0,R(-52*h)),["Left Arm"]=A(R(-6),0,R(-8))},"spear") fr.pose(cf*C(-2.4,E.deck(-2.4,9)+3,9)*A(0,R(184),0),{{"Stand",t+0.5,0.35}},{Head=A(0,0,R(52*h)),["Right Arm"]=A(R(-6),0,R(8))})
 look(V(-9+t*0.5,8.2+t*0.3,rz+33),V(0,11.5,rz),54,0.8*math.sin(t*1.3))
end
if SHOT==2 or SHOT==9 then E.mkbear() end
E.step=SC[SHOT]
