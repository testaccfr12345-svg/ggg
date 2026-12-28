--STUB (owner: job UI-HUD). Client. graphics auto/1/2/3, look 1..10, sound 0..10, voices 0..10, subs off/small/normal/large, shake 0..10, aim on/off, crouch hold/tap, names on/off
local S = { value = { graphics = "auto", look = 5, sound = 8, voices = 9, subs = "normal", shake = 10, aim = true, crouch = "hold", names = true } }
function S.get(name) return S.value[name] end
function S.set(name, v) S.value[name] = v end
function S.changed(name, fn) end -- fn(value) now and at every change
return S
