-- THE HIT: only in files for tests (build.py --tools): what went wrong on the server, for the REPORT button of his phone (TestReport.client)
if not workspace:GetAttribute("TestTools") then
	return
end
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local RS = game:GetService("ReplicatedStorage")
local seen, list = {}, {}
LogService.MessageOut:Connect(function(text, kind)
	if kind ~= Enum.MessageType.MessageError and kind ~= Enum.MessageType.MessageWarning then
		return
	end
	text = string.sub(text, 1, 260)
	local e = seen[text]
	if e then
		e.n += 1
	elseif #list < 60 then
		e = { text = text, n = 1, bad = kind == Enum.MessageType.MessageError, at = tostring(workspace:GetAttribute("Mission")) .. "/" .. tostring(workspace:GetAttribute("Beat")) }
		seen[text] = e
		table.insert(list, e)
	end
end)
local ask = Instance.new("RemoteFunction")
ask.Name = "TestLog"
ask.OnServerInvoke = function()
	return list
end
ask.Parent = RS
-- BUG in Rustudio: Claude reads the output there. BUGSHOT = he has just tapped it and the game stands still: now the picture is taken · BUGREPORT = his words
local bug = Instance.new("RemoteEvent")
bug.Name = "BugReport"
bug.OnServerEvent:Connect(function(_, what, id, words, spot)
	id = string.sub(tostring(id), 1, 16)
	if what == "shot" then
		print("BUGSHOT " .. id)
	elseif what == "text" then
		print("BUGREPORT " .. HttpService:JSONEncode({ id = id, text = string.sub(tostring(words), 1, 900), spot = string.sub(tostring(spot), 1, 400) }))
	elseif what == "drop" then
		print("BUGDROP " .. id)
	end
end)
bug.Parent = RS
