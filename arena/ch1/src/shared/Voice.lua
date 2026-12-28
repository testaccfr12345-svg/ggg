--STUB (owner: job SOUND). Client. The only one who lets people speak: sound and words together
local V = {}
function V.play(id, where, o) return 1 end -- where = model | Attachment | BasePart | "radio" | "phone" | "head". o = { alone, shout, quiet }. Gives the length in seconds. Calls HudText.say
function V.stop(who) end -- model or name
function V.bark(model, group) end -- one of his own shouts (attribute Voice), never the same twice
function V.speaking(model) return nil end -- id and seconds since the start, for mouth and gestures
function V.loud(model) return 0 end -- 0..1 from the loudness table of the line
return V
