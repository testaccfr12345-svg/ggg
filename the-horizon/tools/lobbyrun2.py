import re,lupa,sys
def rw(src):
    for op in ['+','-','*','/','%']:
        src=re.sub(r'(\b[\w\.\[\]"]+)\s*'+re.escape(op)+r'=\s*',lambda m:m.group(1)+' = '+m.group(1)+' '+op+' ',src)
    src=re.sub(r'(\b[\w\.\[\]"]+)\s*\.\.=\s*',r'\1 = \1 .. ',src)
    src=re.sub(r'(\bfor\b[^\n]*?\bin\b)\s+(.*?)\s+do\b',lambda m:m.group(1)+' GI('+m.group(2)+') do',src)
    return src
D='/home/user/roblox-test/src/client/HorizonLobbyUI/'
L=lupa.LuaRuntime(unpack_returned_tuples=True)
L.execute(open('mock_lobby.lua').read())
g=L.globals()
for n in ['Lobby2Module','Genetics','GeneticsReveal','Shop','Confirm']:
    g['SRC_'+n]=rw(open(D+n+'.lua').read())
g.MAIN=rw(open(D+'init.client.lua').read())
print(L.execute('''
local mt = { __index = function(t, k) return function(...) return ... end end }
local cache = {}
require = function(inst) local n = inst.Name if cache[n] then return cache[n] end if n == 'GeneticsReveal' then return setmetatable({}, {__index=function() return function() return setmetatable({}, mt) end end}) end if n == 'Genetics' then return function() return setmetatable({}, mt) end end local s = _G["SRC_"..n] if not s then return setmetatable({}, mt) end local f, e = load(s, "="..n) if not f then error(e) end local r = f() cache[n] = r return r end
Font = Font or {}; Font.new = Font.new or function() return {} end; Font.fromEnum = Font.fromEnum or function() return {} end
local TS = game:GetService('TextService'); TS.GetTextBoundsAsync = function() return Vector2.new(10, 10) end
GetTextParams = true
Color3.fromHex = Color3.fromHex or function() return Color3.new(1,1,1) end
local MS = game:GetService('MarketplaceService'); local SG = {Connect=function() return {Disconnect=function() end} end}; MS.PromptGamePassPurchaseFinished = SG; MS.PromptProductPurchaseFinished = SG; MS.PromptPurchaseFinished = SG
local SS = game:GetService('SoundService'); SS.PlayLocalSound = function() end
GI = function(a, b, c) if type(a) == 'table' and getmetatable(a) == nil then return next, a end if type(a)=='table' then return next, a end return a, b, c end
script = Instance.new("LocalScript") script.Parent = Instance.new("Folder")
local f, e = load(MAIN, "=init") if not f then return "LOAD "..e end
local ok, err = xpcall(f, debug.traceback)
if not ok then return "INIT "..tostring(err) end
RUN(5)
local function names(root, pat, out) out = out or {} for _, c in ipairs(rawget(root, "_children")) do if string.find(c.Name, pat) then table.insert(out, c.Name..":"..c.ClassName) end names(c, pat, out) end return out end
local log = {}
local function click(n) local b = FIND(n) if not b then table.insert(log, "nofind "..n) return end local ok2, e2 = xpcall(function() b.Activated:Fire() RUN(3) end, debug.traceback) table.insert(log, n.." "..tostring(ok2).." "..tostring(e2)) end
table.insert(log, table.concat(names(PGUI(), "Shop"), ","))
click("ShopButton")
click("GeneticsTab")
click("WorldsTab")
click("Gift")
click("Buy")
click("ItemsTab") click("Close") click("BackButton") click("PlayButton") click("NewworldTab") click("CreativeMode") click("SurvivalMode") click("Switch") click("BackButton") click("PlayButton")
local function findImg(root, img) for _, c in ipairs(rawget(root, "_children")) do if c.ClassName == "ImageLabel" and c.Image == img then return c end local f = findImg(c, img) if f then return f end end end
local tr = findImg(PGUI(), "rbxassetid://128382767879403")
local p = tr and tr.Parent
table.insert(log, "trash "..tostring(p and p.ClassName))
if p then local ok3, e3 = xpcall(function() p.Activated:Fire() RUN(2) end, debug.traceback) table.insert(log, "deleteDialog "..tostring(ok3).." "..tostring(e3)) end
local cf = FIND("Confirm") table.insert(log, "confirm "..tostring(cf and cf.ClassName).." vis "..tostring(cf and cf.Visible))
local lbl = cf and FIND("Label", cf) table.insert(log, "label "..tostring(lbl and lbl.Text))
local tt = cf and FIND("Title", cf) table.insert(log, "title "..tostring(tt and tt.Text))
return table.concat(log, " || ")
'''))
