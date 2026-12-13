import re
d = '/tmp/claude-0/s/616169558719/scratchpad/arena/'
b = open(d + 'build.lua').read()
c = open(d + 'GunClient.lua').read()
start = b.index('ls.Source = [==[') + len('ls.Source = [==[')
end = b.index('\n]==]', start)
def server(bb):
    s0 = bb.index('ss.Source = [==[') + len('ss.Source = [==[')
    e0 = bb.index('\n]==]', s0)
    bb = bb[:s0] + open(d + 'GunServer.lua').read().rstrip('\n') + bb[e0:]
    a0 = bb.index('local od = workspace:FindFirstChild("Dummy")')
    a1 = bb.index('local mp = workspace:FindFirstChild("MagProbe")')
    blk = open(d + 'dummy_build.lua').read().replace('__DUMMYSERVER__', open(d + 'DummyServer.lua').read()).replace('__DUMMYCLIENT__', open(d + 'DummyClient.lua').read())
    return bb[:a0] + blk + bb[a1:]
b = server(b)
start = b.index('ls.Source = [==[') + len('ls.Source = [==[')
end = b.index('\n]==]', start)
open(d + 'build.lua', 'w').write(b[:start] + c + b[end:])
hook = '''
player:GetAttributeChangedSignal("GunTest"):Connect(function()
	local v = player:GetAttribute("GunTest")
	if v == "burst" then S.firing = true task.delay(0.4, function() S.firing = false end) elseif v == "reload" then S.ammo = 10 reload() elseif v == "empty" then S.ammo = 0 reload() end
end)'''
t = c.replace('* CFG.Hip *', '* (player:GetAttribute("Hip") or CFG.Hip) *')
t = t.replace('Vector3.new(1.1, -3.0, 0.3)', 'RSH').replace('Vector3.new(0.295, -1.015, -0.55) +', 'LSH +')
t = t.replace('RunService:BindToRenderStep("GunViewModel"', 'RunService:BindToRenderStep("GunViewModel"')
t = re.sub(r'(placeArm\(rArm)', 'local RSH, LSH = player:GetAttribute("RS") or RSH0, player:GetAttribute("LS") or LSH0\n\t\\1', t, count=1)
t = t.replace('local HAND_SIGN', 'local RSH0, LSH0 = Vector3.new(1.1, -3.0, 0.3), Vector3.new(0.295, -1.015, -0.55)\nlocal HAND_SIGN', 1)
t = t.replace('local t = now - S.reloadStart', 'local t = player:GetAttribute("RT") or (now - S.reloadStart)')
t = t.replace('handle.CFrame * leftCF', 'handle.CFrame * (player:GetAttribute("LG") or CFrame.new()) * leftCF')
t += hook
open(d + 'build_test.lua', 'w').write(b[:start] + t + b[end:])
