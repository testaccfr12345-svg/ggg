-- only the test build: GunTuner finds the numbers of the guns in _G. In the game itself nothing of a gun can be reached from outside
local SP = game:GetService("StarterPlayer").StarterPlayerScripts
for _, s in SP:GetChildren() do
	if s:IsA("LocalScript") then
		s.Source = string.gsub(s.Source, "\n%-%-@tune (%w+)", "\n_G.%1 = TUNE")
	end
end
