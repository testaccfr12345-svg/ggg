--STUB (owner: job UI-SPECIAL). Client. Sight of the AWM and the binoculars: picture, sway, breath, zoom. The gun script asks Scope for the direction
local S = {}
function S.on(kind, o) end -- "awm" | "glass". o = { zoom = { 4, 8 } }
function S.off() end
function S.active() return nil end
function S.sway() return CFrame.identity end
S.Spotted = Instance.new("BindableEvent") -- glass: fires with the Who of a person he keeps in the middle for 1.2 s
return S
