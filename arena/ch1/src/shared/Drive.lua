--STUB (owner: job ENGINE). Client. Vehicles on rails: Drive.go(car, path, o) -> stop, Drive.put(car, path), Drive.door(car, "FL", degrees, seconds), Drive.ride(car, seat) = the player's eye rides along
local D = {}
function D.go() return function() end end
function D.put() end
function D.door() end
function D.ride() return function() end end
return D
