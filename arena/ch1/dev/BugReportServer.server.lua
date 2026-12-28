local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

local remote = RS:FindFirstChild("BugReport") or Instance.new("RemoteEvent")
remote.Name = "BugReport"
remote.Parent = RS

local last = {}
local n = 0

local function nums(t, k)
	if typeof(t) ~= "table" or #t ~= k then return nil end
	for i = 1, k do
		if typeof(t[i]) ~= "number" or t[i] ~= t[i] then return nil end
	end
	return t
end

local function okId(v)
	return typeof(v) == "string" and #v <= 16 and v:match("^[%w%-]+$") ~= nil
end

remote.OnServerEvent:Connect(function(player, data)
	if typeof(data) ~= "table" then return end
	if okId(data.shot) then
		print("BUGSHOT " .. data.shot)
		return
	end
	if typeof(data.text) ~= "string" then return end
	local now = os.clock()
	if last[player] and now - last[player] < 2 then return end
	last[player] = now
	n += 1
	local report = {
		n = n,
		id = okId(data.id) and data.id or nil,
		time = os.date("%H:%M:%S"),
		text = data.text:sub(1, 900),
		map = typeof(data.map) == "string" and data.map:sub(1, 40) or nil,
		cam = nums(data.cam, 12),
		pos = nums(data.pos, 3),
		fov = typeof(data.fov) == "number" and data.fov or nil,
	}
	print("BUGREPORT " .. HttpService:JSONEncode(report))
end)

game:GetService("Players").PlayerRemoving:Connect(function(p) last[p] = nil end)
