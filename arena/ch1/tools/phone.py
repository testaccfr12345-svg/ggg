"""phone.py: puts all our meshes and pictures INTO the place (build.py --phone), so that Rustudio on the iPhone shows everything without an upload.

How: Rustudio's own import (MCP import_asset) gives every file an address made of its content, rbxtemp://rustudio/import/<hash>/<slot>, and saves the bytes in
the .rbxl. We import a light copy of every file the place uses and write the new address over the old number, in instances and in scripts.
Only Rustudio knows these addresses: real Roblox shows nothing for them. Never upload a --phone file.
Sounds can not go in: Rustudio 0.11.4 plays only sounds with a real number (measured; its Play mode never looks at the bytes in the file,
rustudio-engine/src/domains/media.rs start_load). The uploaded ones come from Roblox as always, a new one stays silent with one warning, no error.
Light copies: colour 512, normal/roughness/metal 256 (the app shows 512 at most on a phone and has 160 MB for all of them), screen pictures up to 1024."""
import json, re, time
from pathlib import Path

import core
from core import SCRATCH, STORE

LIGHT = SCRATCH / "cache/light"
RULE = "2"  # change it when light() makes other files

SCAN = """
local uses = {}
local PROPS = {
	MeshPart = { "MeshId", "TextureID" }, SpecialMesh = { "MeshId", "TextureId" }, Decal = { "Texture" }, Texture = { "Texture" }, Sound = { "SoundId" },
	SurfaceAppearance = { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" }, MaterialVariant = { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" },
	ImageLabel = { "Image" }, ImageButton = { "Image", "PressedImage", "HoverImage" }, ParticleEmitter = { "Texture" }, Beam = { "Texture" }, Trail = { "Texture" },
	Shirt = { "ShirtTemplate" }, Pants = { "PantsTemplate" }, ShirtGraphic = { "Graphic" }, Sky = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" },
}
_G.PHONE_PROPS = PROPS
local list = {} -- { instance, property, id }
for _, o in game:GetDescendants() do
	local ok, props = pcall(function() return PROPS[o.ClassName] end)
	if ok and props then
		for _, k in props do
			local id = string.match(tostring(o[k]), "^rbxassetid://(%d+)$") or string.match(tostring(o[k]), "^https?://www%.roblox%.com/asset/%?id=(%d+)$")
			if id then
				table.insert(list, { o, k, id })
				uses[id] = uses[id] or {}
				uses[id][o.ClassName .. "." .. k] = true
			end
		end
	end
	if ok and o:IsA("LuaSourceContainer") and not o:IsDescendantOf(game:GetService("CoreGui")) then
		for id in string.gmatch(o.Source, "%f[%d]%d%d%d%d%d%d%d%d+%f[%D]") do
			uses[id] = uses[id] or {}
			uses[id].script = true
		end
	end
end
_G.PHONE_LIST = list
local out = {}
for id, u in uses do
	out[id] = {}
	for k in u do table.insert(out[id], k) end
	table.sort(out[id])
end
return game:GetService("HttpService"):JSONEncode(out)
"""

SWAP = """
local map = game:GetService("HttpService"):JSONDecode(%s)
local hold = game:GetService("ReplicatedStorage"):FindFirstChild("PhoneAssets")
local meshes, n, parts, scripts, bad = {}, 0, 0, 0, {}
for _, o in hold:GetChildren() do
	if o:IsA("MeshPart") then meshes[o.MeshId] = o end
end
for _, x in _G.PHONE_LIST do
	local o, k, uri = x[1], x[2], map[x[3]]
	if uri then
		if o:IsA("MeshPart") and k == "MeshId" then
			local from = meshes[uri]
			if from then
				local size, cf = o.Size, o.CFrame
				from.CollisionFidelity, from.RenderFidelity = o.CollisionFidelity, o.RenderFidelity
				o:ApplyMesh(from)
				o.Size, o.CFrame = size, cf
				if o.MeshId ~= uri then table.insert(bad, o:GetFullName() .. " kept its mesh") end
				parts += 1
			else
				table.insert(bad, o:GetFullName() .. ": no mesh in the file")
			end
		else
			o[k] = uri
			n += 1
		end
	end
end
_G.PHONE_LIST = nil
local wanted = {} -- what only scripts name needs somebody who holds it
for _, o in game:GetDescendants() do
	local ok, is = pcall(function() return o:IsA("LuaSourceContainer") end)
	if ok and is and not o:IsDescendantOf(game:GetService("CoreGui")) then
		local s = o.Source
		local function take(id) if map[id] then wanted[map[id] ] = true end return map[id] end
		local new = string.gsub(s, "rbxassetid://(%%d+)", take)
		new = string.gsub(new, "([\\"']?)%%f[%%w](%%d%%d%%d%%d%%d%%d%%d%%d+)%%f[%%W]([\\"']?)", function(a, id, b)
			if not map[id] then return nil end
			if a ~= "" and a == b then return a .. take(id) .. b end
			if a == "" and b == "" then return '"' .. take(id) .. '"' end
			return nil
		end)
		if new ~= s then
			o.Source = new
			scripts += 1
		end
	end
end
for _, o in hold:GetChildren() do
	local uri = if o:IsA("MeshPart") then o.MeshId elseif o:IsA("Decal") then o.Texture elseif o:IsA("ImageLabel") then o.Image else nil
	if not (uri and wanted[uri]) then o:Destroy() end
end
return game:GetService("HttpService"):JSONEncode({ n = n, parts = parts, scripts = scripts, bad = bad, held = #hold:GetChildren() })
"""


def light(i, uses):
    """a small copy of store file i, for what it is used for"""
    f = next((STORE / f"{i}{x}" for x in (".mesh", ".png", ".jpg", ".ogg", ".mp3") if (STORE / f"{i}{x}").exists()), None)
    if f is None:
        return None
    if f.suffix in (".mesh", ".ogg", ".mp3"):
        return f
    LIGHT.mkdir(parents=True, exist_ok=True)
    screen = any(u.startswith("Image") for u in uses)
    flat = [u for u in uses if u.endswith(("NormalMap", "RoughnessMap", "MetalnessMap"))]
    side = 1024 if screen else 256 if flat and len(flat) == len([u for u in uses if u != "script"]) else 512
    normal = any(u.endswith("NormalMap") for u in uses)
    st = f.stat()
    mark = f"{i}_{side}_{int(normal)}_{RULE}_{st.st_size}_{int(st.st_mtime)}"
    for x in (".jpg", ".png"):
        if (LIGHT / (mark + x)).exists():
            return LIGHT / (mark + x)
    from PIL import Image, ImageFile
    ImageFile.MAXBLOCK = 1 << 23  # a noisy picture with optimize=True needs more room than PIL thinks
    im = Image.open(f)
    im = im.convert("RGBA") if im.mode in ("RGBA", "LA", "P", "PA") or "transparency" in im.info else im.convert("RGB")
    if im.mode == "RGBA" and im.getchannel("A").getextrema()[0] >= 250:
        im = im.convert("RGB")
    if max(im.size) > side:
        k = side / max(im.size)
        size = (max(1, round(im.width * k)), max(1, round(im.height * k)))
        if im.mode == "RGBA":  # colour of see-through dots must not bleed into the edges
            import numpy as np
            a = np.asarray(im).astype("float32")
            al = a[..., 3:4] / 255
            m = np.concatenate([a[..., :3] * al, a[..., 3:4]], -1)
            chans = [Image.fromarray(m[..., c]).resize(size, Image.BOX if k <= 0.5 else Image.LANCZOS) for c in range(4)]
            m = np.stack([np.asarray(c) for c in chans], -1)
            al = np.maximum(m[..., 3:4] / 255, 1e-4)
            small = np.asarray(im.convert("RGB").resize(size, Image.BOX)).astype("float32")
            rgb = np.where(m[..., 3:4] > 1, m[..., :3] / al, small)
            im = Image.fromarray(np.clip(np.concatenate([rgb, m[..., 3:4]], -1), 0, 255).round().astype("uint8"), "RGBA")
        else:
            im = im.resize(size, Image.LANCZOS)
    if im.mode == "RGB":
        g = LIGHT / (mark + ".jpg")
        im.save(g, quality=90 if normal or screen else 86, subsampling=0 if normal or screen else 2, optimize=True)
    else:
        g = LIGHT / (mark + ".png")
        im.save(g, optimize=True)
    return g


def embed(w, table):
    """in the open build window: brings everything in. Returns (lines to print, problems)"""
    t0 = time.time()
    _, back = w.lua(SCAN)
    uses = json.loads(back[0])
    names = {str(e["id"]): (n, e) for n, e in table.items()}
    w.lua('local RS = game:GetService("ReplicatedStorage") local o = RS:FindFirstChild("PhoneAssets") if o then o:Destroy() end local f = Instance.new("Folder") f.Name = "PhoneAssets" f.Parent = RS')
    urls, sizes, problems, count, online, silent = {}, {}, [], {}, 0, []
    for i, u in sorted(uses.items()):
        if i not in names:
            continue
        name, e = names[i]
        if e["kind"] == "sound":
            online += not e["fake"]
            silent += [name] if e["fake"] else []
        if e["kind"] not in ("mesh", "image"):
            continue
        f = light(i, u)
        if f is None:
            problems.append(f"{name} ({i}) is not in the store")
            continue
        a = json.loads(w.call("import_asset", {"file": str(f), "parent": "game.ReplicatedStorage.PhoneAssets"}))
        if not a.get("local_assets"):
            problems.append(f"{name} ({i}) was not taken: {json.dumps(a)[:200]}")
            continue
        urls[i] = a["local_assets"][0]["content"]
        kind = {"mesh": "meshes", "image": "pictures"}[e["kind"]]
        sizes[kind], count[kind] = sizes.get(kind, 0) + f.stat().st_size, count.get(kind, 0) + 1
    _, back = w.lua(SWAP % _quote(json.dumps(urls)))
    r = json.loads(back[0])
    problems += r["bad"] or []
    lines = ["phone: " + ", ".join(f"{count[k]} {k} {sizes[k] / 1e6:.1f} MB" for k in sorted(count)) + f" are inside the file ({time.time() - t0:.0f} s)",
             f"phone: {r['parts']} MeshParts, {r['n']} other places and {r['scripts']} scripts changed, {r['held']} things only scripts use lie in ReplicatedStorage.PhoneAssets",
             f"phone: {online} sounds are on Roblox and play, {len(silent)} are not uploaded and stay silent" + (": " + ", ".join(silent[:12]) + (" ..." if len(silent) > 12 else "") if silent else "")]
    return lines, problems


def _quote(text):
    n = 1
    while "]" + "=" * n + "]" in text:
        n += 1
    return f"[{'=' * n}[{text}]{'=' * n}]"
