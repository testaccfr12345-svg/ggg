-- THE HIT: the painted faces (ReplicatedStorage.Face, client). Ten thin plates lie on the head of a person of RS.People, two are seen at a time: Eyes_<eyes> and Mouth_<mouth>.
--   Face.auto(model, on)          on = true: he blinks, his eyes follow Mood and State, his mouth his voice (Voice.loud). false: the face stays as it was set last
--   Face.set(model, eyes, mouth)  eyes open narrow shut worry hard, mouth rest a o e hard. nil = as before. While auto is on it only counts until the next blink or word: say Face.auto(model, false) first
--   Face.blink(model)             he blinks now (PeopleAnim: a quick turn of the head, a bang)
--   Face.gone(model)              forgets him (happens by itself when he is taken away)
-- A person without plates (an old model with a picture as face) stays as he is, no error.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Face = {}
local SHUT = 0.11 -- a blink
local EYES = { open = true, narrow = true, shut = true, worry = true, hard = true }
local MOUTH = { rest = true, a = true, o = true, e = true, hard = true }
-- eyes of a mood, the mouth between two words, seconds between two blinks, how long one takes, how wide he speaks
local MOOD = {
	calm = { "open", "rest", 2.4, 6.2, 1, 1 },
	tired = { "narrow", "rest", 2.0, 4.6, 1.5, 0.85 },
	afraid = { "worry", "rest", 0.9, 3.0, 0.9, 1 },
	angry = { "hard", "hard", 3.5, 7.5, 0.9, 1.15 },
	cold = { "narrow", "rest", 4.5, 9.5, 1, 0.8 },
	sad = { "worry", "rest", 2.2, 5.5, 1.4, 0.8 },
}
local STATE = { combat = "angry", search = "cold", warn = "angry", flee = "afraid", suspicious = "cold", curious = "cold" } -- what a man thinks who has no Mood

local all = {} -- model -> face
local list, listed = {}, true -- the same as a row
local Voice -- comes late: Voice needs half of the game
local function voice()
	if Voice == nil then
		local m = RS:FindFirstChild("Voice")
		local ok, mod = pcall(function()
			return m and require(m)
		end)
		Voice = ok and mod or false
	end
	return Voice
end

local function show(f, group, name)
	local parts = f[group]
	local now = parts.now
	if now == name or not parts[name] then
		return
	end
	parts[name].Transparency = 0
	if now and parts[now] then
		parts[now].Transparency = 1
	end
	parts.now = name
end
local function find(model)
	local f = { m = model, head = model:FindFirstChild("Head"), eyes = {}, mouth = {}, auto = false, next = os.clock() + math.random() * 3, lips = 0, seen = 0, want = "open", rest = "rest" }
	local n = 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			local kind, name = string.match(p.Name, "^(%a+)_(%a+)$")
			local group = kind == "Eyes" and EYES[name] and f.eyes or kind == "Mouth" and MOUTH[name] and f.mouth or nil
			if group then
				group[name] = p
				n += 1
				if p.Transparency < 0.5 then
					if group.now then -- only one of them is seen
						p.Transparency = 1
					else
						group.now = name
					end
				end
			end
		end
	end
	return n > 0 and f or nil
end
local running
local step
local function get(model)
	if typeof(model) ~= "Instance" then
		return nil
	end
	local f = all[model]
	if f == nil then
		f = find(model)
		if not f and not model:FindFirstChild("Head") then
			return nil -- he is still being built
		end
		all[model] = f or false
		if f then
			listed = false
			running = running or RunService.RenderStepped:Connect(step)
		end
	end
	return f or nil
end

function Face.auto(model, on)
	local f = get(model)
	if f then
		f.auto = on ~= false
		f.shut = nil
	end
end
function Face.set(model, eyes, mouth)
	local f = get(model)
	if not f then
		return
	end
	if EYES[eyes] then
		f.shut = nil
		show(f, "eyes", eyes)
	end
	if MOUTH[mouth] then
		show(f, "mouth", mouth)
	end
end
function Face.blink(model)
	local f = all[model]
	if false and f and f.auto and not f.shut then
		f.next = 0
	end
end
function Face.gone(model)
	all[model] = nil
	listed = false
end

-- the mouth: how loud he is says how wide, never a new shape faster than 0.07 s. Between two loud ones a small one, so it looks like syllables
local function speak(f, now, loud, mood)
	if now < f.lips then
		return
	end
	local x = loud * mood[6]
	local was, new = f.mouth.now, nil
	if x < 0.10 then
		new = f.rest
	elseif x < 0.34 then
		new = "e"
	elseif x < 0.62 then
		new = was == "o" and "e" or was == "e" and "o" or f.last == "o" and "a" or "o"
	else
		new = was == "a" and (f.last == "o" and "e" or "o") or "a"
	end
	if new ~= was then
		f.last = was
		show(f, "mouth", new)
		f.lips = now + (new == f.rest and 0.10 or 0.085)
	end
end
local EAR = 95 -- studs: further away nobody sees a mouth, unless he looks through a glass
local frame = 0
function step()
	frame += 1
	if not listed then
		listed = true
		table.clear(list)
		for m, f in pairs(all) do
			if not m:IsDescendantOf(workspace) and not m.Parent then
				all[m] = nil
			elseif f then
				table.insert(list, f)
			end
		end
	end
	local now = os.clock()
	local cam = workspace.CurrentCamera
	local eye, far = cam.CFrame.Position, EAR * 0.7 / math.tan(math.rad(cam.FieldOfView) / 2)
	for i, f in ipairs(list) do
		if f.shut then -- a blink ends in time, also far away
			if now >= f.shut then
				f.shut = nil
				show(f, "eyes", f.want)
			end
		elseif f.auto and (now >= f.next or (frame + i) % 3 == 0) then
			local m = f.m
			if not m.Parent then
				all[m] = nil
				listed = false
				continue
			end
			local d = f.head and (f.head.Position - eye).Magnitude or 0
			if d < far then
				local name = m:GetAttribute("Mood")
				local mood = MOOD[name] or MOOD.calm
				if not MOOD[name] or name == "calm" then
					mood = MOOD[STATE[m:GetAttribute("State")]] or mood
				end
				f.want, f.rest = mood[1], mood[2]
				if now >= f.next then
					f.next = now + mood[3] + (mood[4] - mood[3]) * math.random() ^ 1.4
					if false then -- the owner: nobody blinks, only the mouth moves when he talks
						f.shut = now + SHUT * mood[5]
						show(f, "eyes", "shut")
						if math.random() < 0.12 then -- now and then twice
							f.next = now + 0.32
						end
					end
				else
					show(f, "eyes", f.want)
				end
				local V = voice()
				local id = V and V.speaking and V.speaking(m)
				if id then
					f.talks = true
					speak(f, now, V.loud(m), mood)
				elseif f.talks or f.mouth.now ~= f.rest then
					f.talks = nil
					show(f, "mouth", f.rest)
				end
			elseif now >= f.next then
				f.next = now + 1
			end
		end
	end
	if #list == 0 and running then
		running:Disconnect()
		running = nil
	end
end

return Face
