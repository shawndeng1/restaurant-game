--!strict

local Catalog = require(script.Parent.Config.FurnitureCatalog)

local Furniture = {}

local function addPart(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

function Furniture.Create(itemId: string, uid: string): Model?
	local definition = Catalog[itemId]
	if not definition then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = itemId .. "_" .. uid
	model:SetAttribute("FurnitureUid", uid)
	model:SetAttribute("ItemId", itemId)
	model:SetAttribute("Functional", definition.Functional or "")
	local root = addPart(model, "Root", definition.Size, CFrame.new(), definition.Color, definition.Material)
	root.Transparency = if definition.Functional == "Seat" then 1 else 0
	model.PrimaryPart = root

	if definition.Functional == "Table" then
		root.Size = Vector3.new(definition.Size.X, 0.35, definition.Size.Z)
		root.CFrame = CFrame.new(0, definition.Size.Y / 2 - 0.175, 0)
		for _, offset in { Vector3.new(1.4, -0.8, 1.4), Vector3.new(-1.4, -0.8, 1.4), Vector3.new(1.4, -0.8, -1.4), Vector3.new(-1.4, -0.8, -1.4) } do
			addPart(model, "Leg", Vector3.new(0.3, 1.7, 0.3), CFrame.new(offset), definition.Color, definition.Material)
		end
	elseif definition.Functional == "Seat" then
		addPart(model, "SeatBase", Vector3.new(2, 0.35, 2), CFrame.new(0, 0.4, 0), definition.Color, definition.Material)
		addPart(model, "Back", Vector3.new(2, 2, 0.3), CFrame.new(0, 1.25, 0.85), definition.Color, definition.Material)
	elseif itemId == "LeafyPlant" then
		root.Size = Vector3.new(1.5, 1.2, 1.5)
		root.CFrame = CFrame.new(0, -1.4, 0)
		root.Color = Color3.fromRGB(187, 108, 72)
		addPart(model, "Leaves", Vector3.new(2.5, 2.5, 2.5), CFrame.new(0, 0.5, 0), definition.Color, Enum.Material.Grass).Shape = Enum.PartType.Ball
	elseif definition.Functional == "Cooker" then
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				local burner = addPart(model, "Burner", Vector3.new(0.8, 0.12, 0.8), CFrame.new(x, definition.Size.Y / 2 + 0.07, z), Color3.fromRGB(30, 34, 38), Enum.Material.Metal)
				burner.Shape = Enum.PartType.Cylinder
			end
		end
	end

	return model
end

return Furniture
