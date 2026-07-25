--!strict
-- Central tuning values. Keeping balance constants here makes live balancing safe and predictable.
return table.freeze({
	DataStoreName = "BistroBoulevard_v1",
	DataVersion = 1,
	AutosaveSeconds = 60,
	GridSize = 2,
	PlotSpacing = 150,
	BaseRestaurantSize = Vector2.new(48, 40),
	ExpansionPerLevel = Vector2.new(12, 10),
	MaxExpansionLevel = 4,
	StartingCoins = 2500,
	StartingGems = 10,
	BaseCustomerInterval = 9,
	MaxCustomersPerPlot = 50,
	MaxStaffPerPlot = 20,
	MaxFurniturePerPlot = 250,
	CustomerPatience = 75,
	InteractionDistance = 20,
	XPPerOrder = 20,
	BuildHistoryLimit = 30,
	LikeCooldownSeconds = 30,
	RemoteRateLimitPerSecond = 20,
})
