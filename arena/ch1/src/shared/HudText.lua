--STUB (owner: job UI-TEXT). Client. Every word on the screen during the game. One thing to read at a time: speech to you > story talk > phone > caption > mumbling
local T = {}
function T.use(data) end -- the words of the mission that runs: objectives, phone, lines, captions, hints, papers
function T.objective(n, done) end -- number in data.objectives, or false = away. done = true: the old one is ticked off first
function T.recall() end -- shows the running objective again
function T.text(id) end -- a message on his phone (data.phone[id]), one buzz per burst
function T.line(id, mark) end -- a voice from a place, not from a man
function T.say(model, who, words, stay, o) end -- subtitle. who = name shown or nil. o = { shout, radio, phone, ghost, alone, side = Vector3 }. Called by Voice only
function T.quiet(who) end -- his line was cut off: the words go too
function T.caption(id) end
function T.toast(words) end
function T.mark(name, seconds) end -- red mark on a man (Who) or a mark of the map
function T.keys(list) end -- help line { { "E", "OPEN" }, ... }
function T.hint(id) end -- one line of data.hints
function T.choice(list) return 1 end -- yields: two or three short answers, gives the number. No answer for 12 s = 1
function T.timer(seconds, label) end -- false = away. Counts down by Clock.now()
function T.count(key, n, of, label) end -- BAGS 1 / 3
function T.boss(name, model) end -- thin line with the life of a man, false = away
function T.wave(n, of) end
function T.fade(to, seconds) end -- black picture 0 .. 1
function T.lids(to, seconds) end -- eyelids
function T.bars(on, seconds) end -- film bars
function T.skip(on) end -- SKIP in a film; T.Skipped fires
T.Skipped = Instance.new("BindableEvent")
function T.clear() end
return T
