--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CameraController = {
	Yaw = math.rad(45),
	Distance = 65,
	Focus = Vector3.zero,
	TargetFocus = Vector3.zero,
	Dragging = false,
}

function CameraController:Init()
	self.Camera = workspace.CurrentCamera
	self.Player = Players.LocalPlayer
end

function CameraController:Start()
	self.Camera.CameraType = Enum.CameraType.Scriptable
	task.spawn(function()
		local plot
		repeat
			for _, candidate in workspace:WaitForChild("RestaurantWorld"):GetChildren() do
				if candidate:GetAttribute("OwnerUserId") == self.Player.UserId then
					plot = candidate
					break
				end
			end
			task.wait(0.1)
		until plot
		self.TargetFocus = plot.PrimaryPart.Position
		self.Focus = self.TargetFocus
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			self.Dragging = true
		elseif input.KeyCode == Enum.KeyCode.Q then
			self.Yaw -= math.rad(45)
		elseif input.KeyCode == Enum.KeyCode.E then
			self.Yaw += math.rad(45)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			self.Dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			self.Distance = math.clamp(self.Distance - input.Position.Z * 5, 30, 105)
		elseif input.UserInputType == Enum.UserInputType.MouseMovement and self.Dragging then
			local right = Vector3.new(math.cos(self.Yaw), 0, -math.sin(self.Yaw))
			local forward = Vector3.new(math.sin(self.Yaw), 0, math.cos(self.Yaw))
			self.TargetFocus += (right * -input.Delta.X + forward * -input.Delta.Y) * self.Distance / 900
		end
	end)

	RunService:BindToRenderStep("RestaurantCamera", Enum.RenderPriority.Camera.Value, function(dt)
		self.Focus = self.Focus:Lerp(self.TargetFocus, 1 - math.exp(-dt * 10))
		local height = self.Distance * 0.72
		local horizontal = self.Distance * 0.7
		local offset = Vector3.new(math.sin(self.Yaw) * horizontal, height, math.cos(self.Yaw) * horizontal)
		self.Camera.CFrame = CFrame.lookAt(self.Focus + offset, self.Focus)
	end)
end

function CameraController:FocusOn(position: Vector3)
	self.TargetFocus = position
end

return CameraController
