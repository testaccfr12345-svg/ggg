-- doctor.lua: play.py runs this on the client at the end of every run: which pictures, meshes, sounds and font weights does the running game name? play.py looks whether we have them
local CONTENT = {
	MeshPart = { "MeshId", "TextureID" }, SpecialMesh = { "MeshId", "TextureId" }, Decal = { "Texture" }, Texture = { "Texture" }, Sound = { "SoundId" }, AudioPlayer = { "Asset" },
	SurfaceAppearance = { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" }, ImageLabel = { "Image" }, ImageButton = { "Image" }, ParticleEmitter = { "Texture" },
	Beam = { "Texture" }, Trail = { "Texture" }, Sky = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }, Animation = { "AnimationId" }, VideoFrame = { "Video" },
}
local ids, fonts = {}, {}
local function look(top)
	for _, o in top:GetDescendants() do
		local list = CONTENT[o.ClassName]
		if list then
			for _, k in list do
				local v = tostring(o[k])
				local id = string.match(v, "^rbxassetid://(%d+)") or string.match(v, "[?&]id=(%d+)")
				if id and not ids[id] then
					ids[id] = o:GetFullName()
				end
			end
		elseif o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
			local f = o.FontFace
			fonts[(string.match(f.Family, "([%w]+)%.json") or f.Family) .. "|" .. f.Weight.Value .. "|" .. (if f.Style == Enum.FontStyle.Italic then "italic" else "normal")] = o:GetFullName()
		end
	end
end
for _, s in { "Workspace", "ReplicatedStorage", "Lighting", "SoundService" } do
	look(game:GetService(s))
end
look(game:GetService("Players").LocalPlayer)
print("DOCTOR " .. game:GetService("HttpService"):JSONEncode({ ids = ids, fonts = fonts }))
