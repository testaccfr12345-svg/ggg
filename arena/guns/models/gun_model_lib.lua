local function buildGunModel(data, cf, parent)
	local m = Instance.new("Model")
	m.Name = data.name
	for _, e in ipairs(data.parts) do
		local p = Instance.new("Part")
		p.Name = e.n
		p.Size = Vector3.new(e.s[1], e.s[2], e.s[3])
		p.Color = Color3.fromHex(e.c)
		p.Material = Enum.Material[e.m]
		p.Transparency = e.t
		p.Reflectance = e.rf
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = cf * CFrame.new(table.unpack(e.cf))
		local mesh = Instance.new("SpecialMesh")
		if e.sm then
			mesh.MeshType = Enum.MeshType[e.sm.type]
			mesh.MeshId = e.sm.id
			mesh.TextureId = e.sm.tex
			mesh.Scale = Vector3.new(e.sm.scale[1], e.sm.scale[2], e.sm.scale[3])
			mesh.Offset = Vector3.new(e.sm.offset[1], e.sm.offset[2], e.sm.offset[3])
			mesh.VertexColor = Vector3.new(e.sm.vc[1], e.sm.vc[2], e.sm.vc[3])
			mesh.Parent = p
		elseif e.meshId then
			mesh.MeshType = Enum.MeshType.FileMesh
			mesh.MeshId = e.meshId
			mesh.TextureId = e.texId
			mesh.Scale = Vector3.new(e.s[1] / e.meshSize[1], e.s[2] / e.meshSize[2], e.s[3] / e.meshSize[3])
			mesh.Parent = p
		end
		p.Parent = m
	end
	m.WorldPivot = cf
	m.Parent = parent
	return m
end
