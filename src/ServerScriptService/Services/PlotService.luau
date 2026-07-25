--!strict

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Furniture = require(Shared.Furniture)

local PlotService = {
	Plots = {},
	Assignments = {},
}

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material)
	local value = Instance.new("Part")
	value.Name = name
	value.Size = size
	value.CFrame = cframe
	value.Color = color
	value.Material = material
	value.Anchored = true
	value.TopSurface = Enum.SurfaceType.Smooth
	value.BottomSurface = Enum.SurfaceType.Smooth
	value.Parent = parent
	return value
end

function PlotService:Init(services)
	self.Services = services
	local world = Instance.new("Folder")
	world.Name = "RestaurantWorld"
	world.Parent = workspace
	self.World = world

	part(world, "Ground", Vector3.new(650, 1, 650), CFrame.new(0, -0.5, 0), Color3.fromRGB(106, 174, 104), Enum.Material.Grass)
	part(world, "Boulevard", Vector3.new(650, 0.4, 34), CFrame.new(0, 0.05, -68), Color3.fromRGB(62, 68, 76), Enum.Material.Asphalt)
	for index = 1, math.max(8, Players.MaxPlayers) do
		self.Plots[index] = self:_createPlot(index)
	end
end

function PlotService:_createPlot(index: number): Model
	local row = math.floor((index - 1) / 4)
	local column = (index - 1) % 4
	local x = (column - 1.5) * GameConfig.PlotSpacing
	local z = row * GameConfig.PlotSpacing
	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	model:SetAttribute("OwnerUserId", 0)
	model.Parent = self.World
	local floor = part(model, "Floor", Vector3.new(54, 0.5, 46), CFrame.new(x, 0.25, z), Color3.fromRGB(243, 232, 211), Enum.Material.WoodPlanks)
	model.PrimaryPart = floor
	part(model, "BackWall", Vector3.new(54, 10, 1), CFrame.new(x, 5, z + 23), Color3.fromRGB(255, 248, 232), Enum.Material.Plaster)
	part(model, "LeftWall", Vector3.new(1, 10, 46), CFrame.new(x - 27, 5, z), Color3.fromRGB(255, 248, 232), Enum.Material.Plaster)
	local entrance = part(model, "Entrance", Vector3.new(8, 0.2, 5), CFrame.new(x, 0.15, z - 25), Color3.fromRGB(243, 202, 93), Enum.Material.SmoothPlastic)
	entrance.CanCollide = false
	local spawn = part(model, "CustomerSpawn", Vector3.new(2, 0.2, 2), CFrame.new(x, 0.2, z - 42), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	spawn.Transparency = 1
	spawn.CanCollide = false
	local furnitureFolder = Instance.new("Folder")
	furnitureFolder.Name = "Furniture"
	furnitureFolder.Parent = model
	local actors = Instance.new("Folder")
	actors.Name = "Actors"
	actors.Parent = model
	return model
end

function PlotService:Assign(player: Player, data)
	for _, plot in self.Plots do
		if plot:GetAttribute("OwnerUserId") == 0 then
			plot:SetAttribute("OwnerUserId", player.UserId)
			plot:SetAttribute("OwnerName", player.DisplayName)
			self.Assignments[player] = plot
			for _, record in data.Furniture do
				self:SpawnFurniture(plot, record)
			end
			return plot
		end
	end
	error("No free restaurant plots")
end

function PlotService:SpawnFurniture(plot: Model, record)
	local model = Furniture.Create(record.ItemId, record.Uid)
	if not model then
		return nil
	end
	local origin = plot.PrimaryPart.CFrame
	model:PivotTo(origin * CFrame.new(record.X, record.Y, record.Z) * CFrame.Angles(0, math.rad(record.Rotation), 0))
	model.Parent = plot.Furniture
	return model
end

function PlotService:Get(player: Player): Model?
	return self.Assignments[player]
end

function PlotService:Release(player: Player)
	local plot = self.Assignments[player]
	if not plot then
		return
	end
	plot:SetAttribute("OwnerUserId", 0)
	plot:SetAttribute("OwnerName", "")
	plot.Furniture:ClearAllChildren()
	plot.Actors:ClearAllChildren()
	self.Assignments[player] = nil
end

return PlotService
