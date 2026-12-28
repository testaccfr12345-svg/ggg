-- the screens of the other jobs, as far as MissionClient and Props call them: they take the time they would take and say what they were told (tests/world.py)
local function put(name, m) module(name, RSs, function() return m end) end
local function bell() return Instance.new("BindableEvent") end
local shown = {}
local function note(...) log("SCREEN", ...) end
local hud = { Skipped = bell() }
for _, n in { "use", "objective", "recall", "text", "caption", "toast", "mark", "hint", "timer", "count", "boss", "wave", "fade", "lids", "bars", "quiet", "down", "keys", "skip" } do hud[n] = function(...) shown[n] = (...) note(n, ...) end end
function hud.clear() note("clear") end
function hud.say(_, who, words) note("say", who, words) end
function hud.choice(list) note("choice", #list) task.wait(1.5) return _G.CHOICE or 1 end
put("HudText", hud) _G.hud = shown
local up = false
local held = { Away = bell(), Answer = bell() }
function held.phone(list) up = "phone" note("phone up", #list) end function held.add(who, words) note("phone", who, words) task.delay(3, function() if up == "phone" then up = false held.Away:Fire("phone") end end) end
function held.paper(id) up = "paper" note("paper", id) task.delay(_G.READ or 2, function() if up == "paper" then up = false held.Away:Fire(id) end end) end function held.photo(id) held.paper(id) end
function held.close() if up then up = false held.Away:Fire("closed") end end function held.up() return up end
put("Held", held)
local open = false
_G.menu = function(on) open = on end
put("Menus", { open = function() return open end, pause = function(on) open = on end, main = function() note("main menu") end, finish = function(info) note("finish", info.title) end, card = function(id) note("card", id) task.wait(1) end, select = function() end })
put("Loader", { run = function(o) note("loading", o.title, o.line) task.wait(o.short and 0.4 or 1.5) end, away = function() end })
put("Voice", { play = function(id, where) local l = require(RSs.Lines).get(id) note("voice", id, typeof(where) == "Instance" and where.Name or where, l and l.name or "-", l and l.text or "?") return l and l.stay or 1 end, stop = function() end, bark = function() end, speaking = function() end, loud = function() return 0 end })
put("Stage", { play = function(id) note("scene", id) task.wait(_G.SCENE or 2) return "end" end, stop = function() end, warm = function() end })
put("Film", { play = function(id) note("film", id) task.wait(_G.SCENE or 2) return "end" end, stop = function() end, warm = function() end })
local function game_(n) return function(id) note(n, id) task.wait(2) return true end end
put("Puzzle", { hack = game_("hack"), pick = game_("pick"), dial = game_("dial") })
put("Scope", { on = function(k) note("scope", k) end, off = function() end, active = function() end, sway = function() end, Spotted = bell() })
put("Aware", { enable = function() end }) put("Wheel", { enable = function() end })
local prompts = {} _G.prompts = prompts
put("Use", { add = function(id, o) prompts[id] = o return { remove = function() if prompts[id] == o then prompts[id] = nil end end } end, hook = function() end, shown = function() end, reset = function() end })
-- presses a prompt as he would: only when its word is on the screen
_G.press = function(id) local o = prompts[id] if not o or o.test and not o.test() then return false end if o.begin then o.begin() task.wait(o.hold or 0) end if o.press then o.press() end return true end
_G.offered = function(id) local o = prompts[id] return o ~= nil and (not o.test or o.test()) end
local Control = { pace = nil, shake = 1, slow = 1, lookSpeed = 1 } local tokens = {}
function Control.take(who, things, o) local t = { who = who, alive = true, cam = o and o.cam } function t:free() t.alive = false tokens[t] = nil end function t:has() return t.alive end tokens[t] = true if t.cam then task.spawn(function() while t.alive do local _ = t.cam(1 / 30) task.wait(1 / 30) end end) end return t end
function Control.free(thing) for t in tokens do if thing == "camera" and t.cam then return false end end return true end function Control.owner() return "play" end function Control.reset() table.clear(tokens) end function Control.lean() end function Control.turn() end function Control.face(d) camera._p.props.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + d) end function Control.still() return false end function Control.eye(l) return CFrame.lookAt(v3(0, 4.5, 0), v3(0, 4.5, 0) + l) end
put("Control", Control)
put("GunFx", { clear = function() end }) put("Mix", { at = function() end, music = function(n) shown.music = n end, state = function() end }) put("City", { rainTo = function() end, thunder = function() end }) put("Graphics", { rain = function() end, flash = function() end, guest = function() end, broke = function() end })
