import re,lupa,sys
def rw(src):
    for op in ['+','-','*','/','%']:
        src=re.sub(r'(\b[\w\.\[\]"]+)\s*'+re.escape(op)+r'=\s*',lambda m:m.group(1)+' = '+m.group(1)+' '+op+' ',src)
    src=re.sub(r'(\b[\w\.\[\]"]+)\s*\.\.=\s*',r'\1 = \1 .. ',src)
    src=re.sub(r'(\bfor\b[^\n]*?\bin\b)\s+(.*?)\s+do\b',lambda m:m.group(1)+' GI('+m.group(2)+') do',src)
    return src
H='/home/user/ggg/the-horizon/'
L=lupa.LuaRuntime(unpack_returned_tuples=True)
L.execute(open('mock_lobby.lua').read())
g=L.globals()
for n,p in {'Lobby2Module':'handoff/Lobby/','Genetics':'handoff/Lobby/','GeneticsReveal':'handoff/Lobby/','Shop':'handoff/Lobby/','Confirm':'handoff/Lobby/','Achievements':'achievements/'}.items():
    g['SRC_'+n]=rw(open(H+p+n+'.txt').read())
g.MAIN=rw(open(sys.argv[1]).read())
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
do local m = getmetatable(Instance.new("Frame")) local o = m.__newindex m.__newindex = function(s, k, v) if (k == "TextTransparency" or k == "BackgroundTransparency") and rawget(s, "f" .. k) == nil then rawset(s, "f" .. k, v) end return o(s, k, v) end end script = Instance.new("LocalScript") script.Parent = Instance.new("Folder")
local f, e = load(MAIN, "=init") if not f then return "LOAD "..e end
local ok, err = xpcall(f, debug.traceback)
if not ok then return "INIT "..tostring(err) end
RUN(5)
local function names(root, pat, out) out = out or {} for _, c in ipairs(rawget(root, "_children")) do if string.find(c.Name, pat) then table.insert(out, c.Name..":"..c.ClassName) end names(c, pat, out) end return out end
local log = {}
local function click(n) local b = FIND(n) if not b then table.insert(log, "nofind "..n) return end local ok2, e2 = xpcall(function() b.Activated:Fire() RUN(3) end, debug.traceback) table.insert(log, n.." "..tostring(ok2).." "..tostring(e2)) end
table.insert(log, table.concat(names(PGUI(), "Shop"), ","))
local function up(root, txt) for _, c in ipairs(rawget(root, "_children")) do if c.ClassName == "TextLabel" and c.Text == txt then return c.Parent end local f = up(c, txt) if f then return f end end end
local function q(s) return '"' .. string.gsub(tostring(s), '"', "'") .. '"' end
local function u(v) if not v then return "null" end return "[" .. v.X.Scale .. "," .. v.X.Offset .. "," .. v.Y.Scale .. "," .. v.Y.Offset .. "]" end
local function dump(o) local ks = {} for _, c in ipairs(rawget(o, "_children")) do if c.ClassName ~= "UIPadding" and c.ClassName ~= "UIStroke" then table.insert(ks, dump(c)) end end
local a = rawget(o, "_props") local ap = a.AnchorPoint local col = a.TextColor3 or a.ImageColor3 local bg = a.BackgroundColor3
local function c3(c) return c and string.format("[%.0f,%.0f,%.0f]", c.R * 255, c.G * 255, c.B * 255) or "null" end
return "{" .. table.concat({ '"cls":' .. q(o.ClassName), '"name":' .. q(o.Name), '"text":' .. q(a.Text or ""), '"ph":' .. q(a.PlaceholderText or ""), '"img":' .. q(a.Image or ""), '"pos":' .. u(a.Position), '"size":' .. u(a.Size), '"ap":' .. (ap and "[" .. ap.X .. "," .. ap.Y .. "]" or "[0,0]"), '"ts":' .. (a.TextSize or 0), '"tt":' .. (rawget(o, "fTextTransparency") or 0), '"bgt":' .. (rawget(o, "fBackgroundTransparency") or 0), '"col":' .. c3(col), '"bg":' .. c3(bg), '"xa":' .. q(a.TextXAlignment and a.TextXAlignment.Name or ""), '"auto":' .. q(a.AutomaticSize and a.AutomaticSize.Name or ""), '"kids":[' .. table.concat(ks, ",") .. "]" }, ",") .. "}" end
local function open() local b = {} local function s(o) for _, c in ipairs(rawget(o, "_children")) do if c.Name == "MenuPanel" or c.Name == "JoinWithCode" or c.Name == "FriendsPlaying" or c.Name == "JoinFriends" then table.insert(b, c.Name .. "=" .. tostring(c.Visible)) end s(c) end end s(PGUI()) return table.concat(b, ",") end
click("PlayButton") RUN(3) table.insert(log, "OPEN " .. open()) local d1 = dump(up(PGUI(), "No worlds yet").Parent) click("JoinfriendsTab") RUN(3) click("JoinwithcodeTab") RUN(3) table.insert(log, "OPEN " .. open()) DUMP = "[" .. d1 .. "," .. dump(up(PGUI(), "Join a private world").Parent) .. "]" click("FriendsplayingTab") click("BackButton") RUN(3)
return table.concat(log, " || ")
'''))

open(sys.argv[2],'w').write(g.DUMP)
