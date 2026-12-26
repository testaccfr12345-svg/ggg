local AS=game:GetService("AssetService") _G.EM=_G.EM or {}
local out={} local floor=math.floor
for _,id in ipairs({IDS}) do
 local ok,em=pcall(function() return _G.EM[id] or AS:CreateEditableMeshAsync(Content.fromUri(id)) end)
 if ok and em then _G.EM[id]=em
  local vs=em:GetVertices() local map={} local a={} local mx=0
  for i=1,#vs do local p=em:GetPosition(vs[i]) mx=math.max(mx,math.abs(p.X),math.abs(p.Y),math.abs(p.Z)) end
  local k=30000/mx
  for i=1,#vs do map[vs[i]]=i-1 local p=em:GetPosition(vs[i]) a[i]=floor(p.X*k+0.5)..","..floor(p.Y*k+0.5)..","..floor(p.Z*k+0.5) end
  local fs=em:GetFaces() local b={}
  for i=1,#fs do local t=em:GetFaceVertices(fs[i]) b[i]=map[t[1]]..","..map[t[2]]..","..map[t[3]] end
  out[id]={k=k,v=table.concat(a,";"),f=table.concat(b,";")}
 else out[id]={err=tostring(em)} end
end
return game:GetService("HttpService"):JSONEncode(out)
