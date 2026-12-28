--STUB (owner: job STAGE). Client. Plays a scene written as a list: actors (copies of RS.People), camera, lines, acts, light, sound. Times come from the voices
local S = {}
function S.play(id) return "end" end -- yields. "end" | "skip" | "error"
function S.stop() end
function S.warm(id) end -- loads what the scene needs
return S
