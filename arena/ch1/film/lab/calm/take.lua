-- take.lua: every person of the opening film as it was recorded, 60 pictures a second, before anything is pushed apart. calm.py reads it out of the log. tools/play.py PLACE --quick --secs 60 --client film/lab/calm/take.lua@3
local RS=game:GetService("ReplicatedStorage") local here=RS:WaitForChild("Payback").Parent
local Core,Fit,Fix,Cut=require(here.CutCore),require(here.BodyFit),require(here.ShotFix),require(here.Payback)
local Enc=game:GetService("EncodingService") local acting={}
for _,n in {"CutData","CutData2","CutData3"} do local D=require(here[n]) local b=Enc:DecompressBuffer(Enc:Base64Decode(buffer.fromstring(D.data)),Enum.CompressionAlgorithm.Zstd) for id,m in Core.actors(D.tracks,b) do acting[id]=m end end
local Shots=require(here.Shots) local OLD={} for _,s in Shots do if type(s)=="table" and s.id then OLD[s.id]=s if Fix.cams[s.id] then s.keys=Fix.cams[s.id] end end end
local function send(shot,who,kind,rows,w) local b=buffer.create(#rows*4) for i,v in rows do buffer.writef32(b,(i-1)*4,v) end local x=buffer.tostring(Enc:Base64Encode(b)) for i=1,#x,3000 do print("BAKE",shot,who,kind,w,x:sub(i,i+2999),"END") end end
local function six(out,c) local ax,an=c:ToAxisAngle() for _,v in {c.X,c.Y,c.Z,ax.X*an,ax.Y*an,ax.Z*an} do table.insert(out,v) end end
local function dump(shot,index)
	local cam={} for f=0,math.floor(shot.len*60+.5) do local c,l local t0=f/60 if shot.keys then c,l=Core.camera(shot,index,t0) else c,l=Core.camera(OLD[shot.id],index,t0+(shot.from or 0)) end six(cam,c) table.insert(cam,l) end send(shot.id,"cam","cam",cam,7)
	for who in {marco=1,vargo=1,heavy=1,driver=1,you=1} do
		local rows,pose,last,first={}, {}, {}, nil
		for f=-12,math.floor(shot.len*60+.5)+12 do -- a little more at both ends: the smoothing needs neighbours
			local t0=f/60 local from=shot.from or 0 local t=t0+from
			local tracks=acting[shot.id] or {} local other=shot.borrow or {} local track,second=tracks[who],t
			if other[who] then local b=other[who] track,second=acting[b[1]] and acting[b[1]][who],b[2]+t elseif shot.hide and table.find(shot.hide,who) then track=nil end
			local mine=track and Fix.pose[shot.id] and Fix.pose[shot.id][who]
			if track and not mine then second=math.clamp(second,track.first/30,(track.first+#track.frames-1)/30) end
			if mine then Core.pose(track,(track.first+#track.frames-1)/30,last) end
			if mine and mine(second,pose,last,acting) or not mine and track and Core.pose(track,second,pose) then
				local after=Fix.after[shot.id] and Fix.after[shot.id][who] if after then after(t,pose) end
				first=first or f for k=1,6 do six(rows,pose[k]) end
			end
		end
		if first then send(shot.id,who,"pose"..first,rows,36) end
	end
	local hat=Fix.hat[shot.id] if hat and (shot.id=="OUT" or shot.id=="S15") then local rows={} for f=-12,math.floor(shot.len*60+.5)+12 do six(rows,hat((f/60)+(shot.from or 0),{},acting)) end send(shot.id,"hat","hat-12",rows,6) end
end
for i,s in Cut.shots do dump(s,i-1) task.wait() end print("BAKE DONE")
