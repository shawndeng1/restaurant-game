--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Catalog = require(ReplicatedStorage.Shared.Config.FurnitureCatalog)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Signal = require(ReplicatedStorage.Shared.Util.Signal)

local BuildController = {
	Active = false,
	ItemId = nil,
	Rotation = 0,
	Selected = {},
	Message = Signal.new(),
	Changed = Signal.new(),
}

function BuildController:Init(controllers)
	self.DataController = controllers.DataController
	self.Player = Players.LocalPlayer
end

function BuildController:_plot()
	local world = workspace:FindFirstChild("RestaurantWorld")
	if not world then
		return nil
	end
	for _, plot in world:GetChildren() do
		if plot:GetAttribute("OwnerUserId") == self.Player.UserId then
			return plot
		end
	end
	return nil
end

function BuildController:SetActive(active: boolean)
	self.Active = active
	if not active then
		self.ItemId = nil
		self.MovingModel = nil
		self:_destroyPreview()
		self:_clearSelection()
	end
	self.Changed:Fire()
end

function BuildController:SelectItem(itemId: string)
	if not Catalog[itemId] then
		return
	end
	self.Active = true
	self.ItemId = itemId
	self.Rotation = 0
	self:_clearSelection()
	self:_createPreview()
	self.Changed:Fire()
end

function BuildController:_createPreview()
	self:_destroyPreview()
	local definition = Catalog[self.ItemId]
	if not definition then
		return
	end
	local preview = Instance.new("Part")
	preview.Name = "PlacementPreview"
	preview.Size = definition.Size
	preview.Color = Color3.fromRGB(88, 224, 148)
	preview.Material = Enum.Material.ForceField
	preview.Transparency = 0.45
	preview.Anchored = true
	preview.CanCollide = false
	preview.CanQuery = false
	preview.Parent = workspace
	self.Preview = preview
end

function BuildController:_destroyPreview()
	if self.Preview then
		self.Preview:Destroy()
		self.Preview = nil
	end
end

function BuildController:_beginMove(model: Model)
	self.ItemId = nil
	self.MovingModel = model
	local y = model:GetPivot():ToEulerAnglesYXZ()
	self.Rotation = math.round(math.deg(y) / 90) * 90
	self:_destroyPreview()
	local root = model.PrimaryPart
	if root then
		local preview = Instance.new("Part")
		preview.Name = "MovePreview"
		preview.Size = model:GetExtentsSize()
		preview.Color = Color3.fromRGB(88, 224, 148)
		preview.Material = Enum.Material.ForceField
		preview.Transparency = 0.55
		preview.Anchored = true
		preview.CanCollide = false
		preview.CanQuery = false
		preview.Parent = workspace
		self.Preview = preview
	end
end

function BuildController:_cursorPosition(): Vector3?
	local plot = self:_plot()
	if not plot then
		return nil
	end
	local mouse = UserInputService:GetMouseLocation()
	local ray = workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
	local planeY = plot.PrimaryPart.Position.Y + plot.PrimaryPart.Size.Y / 2
	if math.abs(ray.Direction.Y) < 0.001 then
		return nil
	end
	local distance = (planeY - ray.Origin.Y) / ray.Direction.Y
	local worldPosition = ray.Origin + ray.Direction * distance
	local localPosition = plot.PrimaryPart.CFrame:PointToObjectSpace(worldPosition)
	return Vector3.new(
		math.round(localPosition.X / GameConfig.GridSize) * GameConfig.GridSize,
		0,
		math.round(localPosition.Z / GameConfig.GridSize) * GameConfig.GridSize
	)
end

function BuildController:_modelFromTarget(target: Instance?): Model?
	local plot = self:_plot()
	if not target or not plot then
		return nil
	end
	local model = target:FindFirstAncestorOfClass("Model")
	if model and model.Parent == plot.Furniture and model:GetAttribute("FurnitureUid") then
		return model
	end
	return nil
end

function BuildController:_clearSelection()
	for model, highlight in self.Selected do
		highlight:Destroy()
	end
	table.clear(self.Selected)
end

function BuildController:_toggleSelection(model: Model, additive: boolean)
	if not additive then
		self:_clearSelection()
	end
	if self.Selected[model] then
		self.Selected[model]:Destroy()
		self.Selected[model] = nil
	else
		local highlight = Instance.new("Highlight")
		highlight.FillColor = Color3.fromRGB(255, 190, 80)
		highlight.OutlineColor = Color3.new(1, 1, 1)
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Parent = model
		self.Selected[model] = highlight
	end
	self.Changed:Fire()
end

function BuildController:_perform(action: string, payload)
	task.spawn(function()
		local result = self.DataController:BuildAction(action, payload)
		self.Message:Fire(result.Message or (if result.Success then "Saved" else "Action failed"), result.Success)
	end)
end

function BuildController:DeleteSelected()
	for model in self.Selected do
		self:_perform("Sell", { Uid = model:GetAttribute("FurnitureUid") })
	end
	self:_clearSelection()
end

function BuildController:Start()
	local mouse = self.Player:GetMouse()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not self.Active then
			return
		end
		if input.KeyCode == Enum.KeyCode.R then
			self.Rotation = (self.Rotation + 90) % 360
		elseif input.KeyCode == Enum.KeyCode.Delete or input.KeyCode == Enum.KeyCode.Backspace then
			self:DeleteSelected()
		elseif input.KeyCode == Enum.KeyCode.M then
			for model in self.Selected do
				self:_beginMove(model)
				break
			end
		elseif input.KeyCode == Enum.KeyCode.Z and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			self:_perform("Undo", {})
		elseif input.KeyCode == Enum.KeyCode.Y and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			self:_perform("Redo", {})
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			if self.ItemId then
				local position = self:_cursorPosition()
				if position then
					self:_perform("Place", {
						ItemId = self.ItemId,
						X = position.X,
						Z = position.Z,
						Rotation = self.Rotation,
					})
				end
			elseif self.MovingModel then
				local position = self:_cursorPosition()
				if position then
					self:_perform("Move", {
						Uid = self.MovingModel:GetAttribute("FurnitureUid"),
						X = position.X,
						Z = position.Z,
						Rotation = self.Rotation,
					})
					self.MovingModel = nil
					self:_destroyPreview()
					self:_clearSelection()
				end
			else
				local model = self:_modelFromTarget(mouse.Target)
				if model then
					self:_toggleSelection(model, UserInputService:IsKeyDown(Enum.KeyCode.LeftControl))
				else
					self:_clearSelection()
				end
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		if self.Preview and (self.ItemId or self.MovingModel) then
			local position = self:_cursorPosition()
			local plot = self:_plot()
			if position and plot then
				local definition = if self.ItemId then Catalog[self.ItemId] else {
					Size = self.Preview.Size,
				}
				self.Preview.CFrame = plot.PrimaryPart.CFrame
					* CFrame.new(position.X, definition.Size.Y / 2 + plot.PrimaryPart.Size.Y / 2, position.Z)
					* CFrame.Angles(0, math.rad(self.Rotation), 0)
			end
		end
	end)
end

return BuildController
