--!strict

export type FurnitureDefinition = {
	Id: string,
	Name: string,
	Category: string,
	Price: number,
	SellPrice: number,
	Size: Vector3,
	Color: Color3,
	Material: Enum.Material,
	Comfort: number,
	Beauty: number,
	Luxury: number,
	Level: number,
	Functional: string?,
}

local function item(
	id: string,
	name: string,
	category: string,
	price: number,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	stats: { number },
	level: number,
	functional: string?
): FurnitureDefinition
	return table.freeze({
		Id = id,
		Name = name,
		Category = category,
		Price = price,
		SellPrice = math.floor(price * 0.6),
		Size = size,
		Color = color,
		Material = material,
		Comfort = stats[1],
		Beauty = stats[2],
		Luxury = stats[3],
		Level = level,
		Functional = functional,
	})
end

local catalog: { [string]: FurnitureDefinition } = {
	CozyTable = item("CozyTable", "Cozy Table", "Tables", 180, Vector3.new(4, 2.2, 4), Color3.fromRGB(135, 88, 57), Enum.Material.Wood, { 2, 2, 0 }, 1, "Table"),
	BistroChair = item("BistroChair", "Bistro Chair", "Chairs", 80, Vector3.new(2, 2.3, 2), Color3.fromRGB(240, 183, 92), Enum.Material.Wood, { 4, 1, 0 }, 1, "Seat"),
	PrepCounter = item("PrepCounter", "Prep Counter", "Counters", 260, Vector3.new(4, 3, 2), Color3.fromRGB(231, 225, 207), Enum.Material.Marble, { 0, 2, 0 }, 1, "Counter"),
	BasicStove = item("BasicStove", "Sunny Stove", "Stoves", 500, Vector3.new(4, 3, 4), Color3.fromRGB(76, 92, 104), Enum.Material.Metal, { 0, 1, 1 }, 1, "Cooker"),
	BrickOven = item("BrickOven", "Brick Oven", "Ovens", 900, Vector3.new(6, 5, 4), Color3.fromRGB(178, 91, 70), Enum.Material.Brick, { 0, 5, 3 }, 4, "Cooker"),
	LeafyPlant = item("LeafyPlant", "Leafy Friend", "Decor", 120, Vector3.new(2, 4, 2), Color3.fromRGB(76, 156, 92), Enum.Material.Grass, { 0, 8, 0 }, 1, nil),
	ModernStatue = item("ModernStatue", "Modern Statue", "Decor", 650, Vector3.new(3, 5, 3), Color3.fromRGB(162, 176, 184), Enum.Material.Slate, { 0, 14, 8 }, 6, nil),
	PictureWindow = item("PictureWindow", "Picture Window", "Windows", 350, Vector3.new(6, 5, 1), Color3.fromRGB(160, 220, 236), Enum.Material.Glass, { 0, 6, 2 }, 3, nil),
	PendantLight = item("PendantLight", "Pendant Light", "Lights", 240, Vector3.new(2, 4, 2), Color3.fromRGB(255, 218, 122), Enum.Material.Neon, { 0, 7, 1 }, 2, nil),
	CheckerFloor = item("CheckerFloor", "Checker Floor", "Flooring", 60, Vector3.new(4, 0.2, 4), Color3.fromRGB(223, 219, 204), Enum.Material.Tile, { 0, 2, 0 }, 1, "Floor"),
	SageWallpaper = item("SageWallpaper", "Sage Wallpaper", "Wallpaper", 75, Vector3.new(4, 4, 0.2), Color3.fromRGB(163, 190, 159), Enum.Material.SmoothPlastic, { 0, 3, 0 }, 1, "Wall"),
}

return table.freeze(catalog)
