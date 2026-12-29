-- a store that is slow, sometimes down, and as strict as the real one
local function deep(v) if realtype(v) ~= "table" or getmetatable(v) then return v end local o = {} for k, x in v do o[k] = deep(x) end return o end
local function strict(v, path) local t = realtype(v) if t == "table" and not getmetatable(v) then local num, word = false, false for k, x in v do if realtype(k) == "number" then num = true else word = true end strict(x, path .. "." .. tostring(k)) end if num and word then error("104: Cannot store a mixed table in DataStore, " .. path) end elseif t ~= "string" and t ~= "number" and t ~= "boolean" or v ~= v then error("104: Cannot store " .. typeof(v) .. " in DataStore, " .. path) end end
local function literal(v) if realtype(v) ~= "table" then return realtype(v) == "string" and string.format("%q", v) or tostring(v) end local o = {} for k, x in v do table.insert(o, "[" .. literal(k) .. "]=" .. literal(x)) end return "{" .. table.concat(o, ",") .. "}" end
local store = { slow = 0.2, down = 0, data = {}, writes = 0, reads = 0 } _G.store = store
_G.storeText = function() return literal(store.data) end
local function call() task.wait(store.slow) if store.down > 0 then store.down -= 1 error("502: API Services rejected request") end end
function Inst:GetDataStore() return { GetAsync = function(_, key) call() store.reads += 1 return deep(store.data[key]) end,
	UpdateAsync = function(_, key, fn) call() local new = fn(deep(store.data[key])) strict(new, "book") store.data[key] = deep(new) store.writes += 1 return new end } end

-- the screens of the other jobs, as far as MissionClient and Props call them: they take the time they would take and say what they were told (tests/world.py)
local function put(name, m) module(name, RSs, function() return m end) end
local function bell() return Instance.new("BindableEvent") end
local shown = {}
local function note(...) log("SCREEN", ...) end
local hud = { Skipped = bell() }
for _, n in { "use", "objective", "recall", "text", "caption", "toast", "mark", "hint", "timer", "count", "boss", "wave", "fade", "lids", "bars", "quiet", "down", "keys", "skip" } do hud[n] = function(...) shown[n] = (...) note(n, ...) end end
function hud.clear() note("clear") end
function hud.say(_, who, words) note("say", who, words) end
function hud.choice(list, o) note("choice", #list, o and o.none or "") task.wait(o and o.none or 1.5) return o and o.none and 0 or _G.CHOICE or 1 end
put("HudText", hud) _G.hud = shown
local up = false
local held = { Away = bell(), Answer = bell() }
function held.phone(list, o) up = "phone" note("phone up", #list, o and o.id or "") if o and o.id then task.delay(_G.READ or 4, function() if up == "phone" then up = false held.Away:Fire(o.id) end end) end end function held.add(who, words) note("phone", who, words) task.delay(3, function() if up == "phone" then up = false held.Away:Fire("phone") end end) end
function held.paper(id) up = "paper" note("paper", id) task.delay(_G.READ or 2, function() if up == "paper" then up = false held.Away:Fire(id) end end) end function held.photo(id) held.paper(id) end
function held.close() if up then up = false held.Away:Fire("closed") end end function held.up() return up end
put("Held", held)
local open = false
_G.menu = function(on) open = on end
put("Menus", { open = function() return open end, close = function() open = false end, pause = function(on) open = on end, main = function() note("main menu") end, finish = function(info) note("finish", info.title) end, card = function(id) note("card", id) task.wait(1) end, select = function() end })
local seen = {} put("Settings", { get = function() end, seen = function(id) return seen[id] == true end, see = function(id) seen[id] = true end, changed = function() end, booked = function() end })
put("Loader", { begin = function(o) note("black", o.title) end, up = function() return false end, run = function(o) note("loading", o.title, o.line) task.wait(o.short and 0.4 or 1.5) end, away = function() end })
put("Voice", { play = function(id, where) local l = require(RSs.Lines).get(id) note("voice", id, typeof(where) == "Instance" and where.Name or where, l and l.name or "-", l and l.text or "?") return l and l.stay or 1 end, stop = function() end, bark = function() end, speaking = function() end, loud = function() return 0 end })
put("Stage", { play = function(id) note("scene", id) task.wait(_G.SCENE or 2) return "end" end, stop = function() end, warm = function() end })
put("Film", { play = function(id) note("film", id) task.wait(_G.SCENE or 2) return "end" end, stop = function() end, warm = function() end })
local function game_(n) return function(id) note(n, id) task.wait(2) return true end end
put("Puzzle", { hack = game_("hack"), pick = game_("pick"), dial = game_("dial") })
put("Scope", { on = function(k) note("scope", k) end, off = function() end, active = function() end, sway = function() end, ring = function(s) note("ring", s) end, mark = function(who, on) note("sign", who, on) end, Spotted = bell(), Away = bell() })
put("Aware", { enable = function() end }) put("Wheel", { enable = function() end })
local prompts = {} _G.prompts = prompts
put("Use", { add = function(id, o) prompts[id] = o return { remove = function() if prompts[id] == o then prompts[id] = nil end end } end, hook = function() end, shown = function() end, reset = function() end })
-- presses a prompt as he would: only when its word is on the screen
_G.press = function(id) local o = prompts[id] if not o or o.test and not o.test() then return false, o and "not now" or "no such word" end
	if o.part and not o.part:IsDescendantOf(workspace) then return false, "its part is not in the world any more" end
	local at = o.at or o.part and o.part.Position local far = at and (at - player.Character.HumanoidRootPart.Position - v3(0, 1.5, 0)).Magnitude or 99 if far > (o.reach or 6) + 0.5 then return false, string.format("%.1f studs away", far) end if o.begin then o.begin() task.wait(o.hold or 0) end if o.press then o.press() end return true end
_G.grip = function(id, seconds) local o = prompts[id] if not o or o.test and not o.test() then return false end o.begin() task.wait(seconds) o.cancel() return true end -- takes it and lets go
_G.offered = function(id) local o = prompts[id] return o ~= nil and (not o.test or o.test()) end
local Control = { pace = nil, shake = 1, slow = 1, lookSpeed = 1 } local tokens = {}
function Control.take(who, things, o) local t = { who = who, alive = true, cam = o and o.cam } function t:free() t.alive = false tokens[t] = nil end function t:has() return t.alive end tokens[t] = true if t.cam then task.spawn(function() while t.alive do local _ = t.cam(1 / 30) task.wait(1 / 30) end end) end return t end
function Control.free(thing) for t in tokens do if thing == "camera" and t.cam then return false end end return true end function Control.owner() return "play" end function Control.reset() table.clear(tokens) end function Control.lean() end function Control.turn() end function Control.face(d) camera._p.props.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + d) end function Control.still() return false end function Control.eye(l) return CFrame.lookAt(v3(0, 4.5, 0), v3(0, 4.5, 0) + l) end
_G.token = function(who) for t in tokens do if t.who == who then return true end end return false end -- does anybody hold something for this reason
put("Control", Control)
put("GunFx", { clear = function() end }) put("Mix", { at = function(_, name, o) note("mix", name, o and o.hits and string.format("hits %.2f", o.hits) or "", o and o.take or "") end, lead = function(n) return ({ car_arrive = 7.6, car_pass = 2.6 })[n] or 0 end,
	loop = function(_, n) note("loop", n) return { stop = function() note("loop ends", n) end } end, music = function(n) shown.music = n end, state = function() end }) put("City", { rainTo = function() end, thunder = function() end }) put("Graphics", { rain = function() end, flash = function() end, guest = function() end, broke = function() end })
