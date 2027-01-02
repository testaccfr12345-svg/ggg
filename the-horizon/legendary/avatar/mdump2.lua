local AS=game:GetService("AssetService") _G.EM=_G.EM or {}
local out={} local floor=math.floor
for _,id in ipairs({IDS}) do
 local ok,em=pcall(function() return _G.EM[id] or AS:CreateEditableMeshAsync(Content.fromUri(id)) end)
 if ok and em then _G.EM[id]=em
  local fs=em:GetFaces() local u={} local uid={} local ui={} local n=0
  local ok2,er=pcall(function()
   for i=1,#fs do local t=em:GetFaceUVs(fs[i]) local r={}
    for j=1,3 do local q=t[j] local m=uid[q] if not m then local p=em:GetUV(q) m=n uid[q]=m n+=1 ui[n]=floor(p.X*20000+.5)..","..floor(p.Y*20000+.5) end r[j]=m end
    u[i]=r[1]..","..r[2]..","..r[3] end end)
  out[id]=ok2 and {uv=table.concat(ui,";"),fu=table.concat(u,";")} or {err=tostring(er)}
 else out[id]={err=tostring(em)} end
end
return game:GetService("HttpService"):JSONEncode(out)
