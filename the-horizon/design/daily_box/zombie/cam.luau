local c = workspace.CurrentCamera
game:GetService("RunService"):BindToRenderStep("zz", 9999, function()
	c.CameraType = Enum.CameraType.Scriptable; c.FieldOfView = 6.2
	c.CFrame = CFrame.lookAt(Vector3.new(0.2, 503, -50), Vector3.new(0.2, 500.55, 0))
end)
