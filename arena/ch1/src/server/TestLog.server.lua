-- THE HIT: only in files for tests (build.py --open): what went wrong on the server, for the REPORT button of his phone (TestReport.client)
if not workspace:GetAttribute("AllOpen") then
	return
end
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
