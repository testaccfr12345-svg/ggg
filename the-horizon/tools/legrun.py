import re,lupa,sys
def rw(src):
    for op in ['+','-','*','/','%']:
        src=re.sub(r'(\b[\w\.\[\]"]+)\s*'+re.escape(op)+r'=\s*',lambda m:m.group(1)+' = '+m.group(1)+' '+op+' ',src)
    src=re.sub(r'(\b[\w\.\[\]"]+)\s*\.\.=\s*',r'\1 = \1 .. ',src)
    src=re.sub(r'(\bfor\b[^\n]*?\bin\b)\s+(.*?)\s+do\b',lambda m:m.group(1)+' GI('+m.group(2)+') do',src)
    src=re.sub(r'(\w+)\s*:\s*\{\s*number\s*\}', r'\1', src)
    src=re.sub(r'(\w+)\s*:\s*number\b', r'\1', src)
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
require = function(inst) local n = inst.Name if cache[n] then return cache[n] end if n == 'Genetics' then return function() return setmetatable({}, mt) end end local s = _G["SRC_"..n] if not s then return setmetatable({}, mt) end local f, e = load(s, "="..n) if not f then error(e) end local r = f() cache[n] = r return r end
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
RUN(2)
local okK, K = pcall(function() return (require({Name="Lobby2Module"}))({ PanelAlpha = 0.68, Sounds = {}, UseDemoData = true, DefaultMaxWorlds = 3 }, {}, "") end)
if not okK then return "K "..tostring(K) end
local RvMod = require({Name="GeneticsReveal"})
local rc = Instance.new("Frame")
local runs = {}
local E = { rc = rc, run = function(fn) table.insert(runs, fn) end, later = function(t, fn) task.delay(t, fn) end, play = function() end, snd = {}, blackF = Instance.new("Frame"), IMG = setmetatable({}, {__index=function() return "rbxassetid://1" end}), fit = function() return 1642, 759 end, emberIn = function() end }
local ok1, Rv = xpcall(function() return RvMod.reveal(K, E) end, debug.traceback)
if not ok1 then return "REV "..tostring(Rv) end
local ok2, e2 = xpcall(function() return Rv.legendary({ key = "iron_lunge", name = "Iron Lunge", r = 5 }) end, debug.traceback)
if not ok2 then return "LEG "..tostring(e2) end
local t0 = os.clock()
local errs = {}
for step = 0, 60 do
	local now = t0 + step * 0.05
	for _, fn in ipairs(runs) do local ok3, e3 = xpcall(function() return fn(now) end, debug.traceback) if not ok3 then table.insert(errs, e3) break end end
	if #errs > 0 then break end
	RUN(0.05)
end
return #errs > 0 and ("RUNERR "..errs[1]) or ("legendary ran ok, frames 61, runs "..#runs)
'''))
