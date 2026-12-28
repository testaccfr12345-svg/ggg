--STUB (owner: job UI-TEXT). Client. Things you can take, open, read, hold
local Use = {}
-- id, { part = BasePart | at = Vector3, verb = "TAKE" or function, label, reach = 4.5, cone = 40, rank = 10, hold = seconds or nil, test = function -> boolean, press, begin, cancel }
function Use.add(id, o) return { remove = function() end } end
function Use.hook(id, o) end -- { begin, cancel, press = function(done) end }: done() in the frame the hand has the thing
function Use.shown() return nil end
function Use.reset() end
return Use
