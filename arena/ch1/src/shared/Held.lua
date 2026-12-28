--STUB (owner: job UI-TEXT). Client. Real things in the left hand with something to read: phone and paper
local Held = {}
function Held.phone(thread, o) end -- thread = list of { from, words, clock }, o = { who = name on top, answer = { a, b }, now = clock }. Yields nothing
function Held.add(from, words) end
function Held.paper(id) end
function Held.photo(id) end
function Held.close(quick) end
function Held.up() return false end
Held.Away = Instance.new("BindableEvent") -- fires with "phone" or the id of the paper
Held.Answer = Instance.new("BindableEvent") -- fires with the number of the answer
return Held
