local c = workspace.CurrentCamera
game:GetService("RunService"):BindToRenderStep("zz", 9999, function()
	c.CameraType = Enum.CameraType.Scriptable; c.FieldOfView = 5.6
	c.CFrame = CFrame.lookAt(Vector3.new(0, 501.6, -50), Vector3.new(0, 500.45, 0))
end)
