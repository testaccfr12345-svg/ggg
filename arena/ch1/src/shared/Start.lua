-- THE HIT: the one way a sound begins (ReplicatedStorage.Start, client).
-- A phone often says "not loaded" (Sound.IsLoaded) about a sound that was made early, and never changes its mind. Until version 20 such a sound was never played: no talking, no steps, nothing (user, 30 Dec 2026).
-- So: Play() always and at once. When the phone gets it ready a moment later, it is set to its right place in the file again.
--   Start.play(s, at, long, done)    at = second in the file, long = how long it is. done(late) = it really sounds now, late seconds after it was asked. nil = it never came
--   Start.fresh(s) -> Sound          the same player, new, when the old one is not loaded: new ones work (the shot in the film always did)
--   Start.count                      { asked, late, never } for the check in the error report
-- workspace attribute SoundTest = "never" | "late" (tests only): this machine behaves like such a phone
local RunService = game:GetService("RunService")
local Start = { count = { asked = 0, late = 0, never = 0 } }
local turn = setmetatable({}, { __mode = "k" }) -- sound -> number of its last start
local born = setmetatable({}, { __mode = "k" })

function Start.loaded(s)
	local test = workspace:GetAttribute("SoundTest")
	if test == "never" then
		return false
	elseif test == "late" then
		born[s] = born[s] or os.clock()
		return s.IsLoaded and os.clock() - born[s] > 0.3
	end
	return s.IsLoaded
end
function Start.fresh(s)
	if Start.loaded(s) then
		return s
	end
	local new = s:Clone()
	new.Parent = s.Parent
	s:Destroy()
	return new
end
function Start.stop(s)
	turn[s] = (turn[s] or 0) + 1
	s:Stop()
end
function Start.play(s, at, long, done)
	local me = (turn[s] or 0) + 1
	turn[s] = me
	Start.count.asked += 1
	s.TimePosition = at
	s:Play()
	if Start.loaded(s) then
		if done then
			done(0)
		end
		return
	end
	local asked = os.clock()
	local most = math.clamp((long or 1) * 0.6, 1, 6) -- a hit that comes a second late is still better than none, later it would be wrong
	task.spawn(function()
		while turn[s] == me and s.Parent do
			RunService.Heartbeat:Wait()
			local late = os.clock() - asked
			local on = s.TimePosition - at -- it moves from the right place: it sounds, whatever the phone says
			if s.IsPlaying and on > 0.005 and on < late * s.PlaybackSpeed + 0.3 then
				if late > 0.1 then
					Start.count.late += 1
				end
				if done then
					done(math.max(0, late - on / s.PlaybackSpeed))
				end
				return
			elseif Start.loaded(s) then -- it is ready, but it stands still or began at the wrong place
				Start.count.late += 1
				local into = (long or 0) > 2 and late * s.PlaybackSpeed or 0 -- something long goes on where it would be by now
				s.TimePosition = at + into
				if not s.IsPlaying then
					s:Play()
				end
				if done then
					done(late)
				end
				return
			elseif late > most then
				Start.count.never += 1 -- it says so, but it was started: perhaps it sounds all the same
				if done then
					done(nil)
				end
				return
			end
		end
	end)
end
return Start
