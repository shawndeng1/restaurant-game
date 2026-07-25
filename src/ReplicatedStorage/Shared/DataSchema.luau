--!strict

local GameConfig = require(script.Parent.Config.GameConfig)

export type FurnitureRecord = {
	Uid: string,
	ItemId: string,
	X: number,
	Y: number,
	Z: number,
	Rotation: number,
}

export type StaffRecord = {
	Uid: string,
	Role: string,
	Name: string,
	Level: number,
}

export type PlayerData = {
	Version: number,
	Coins: number,
	Gems: number,
	Level: number,
	XP: number,
	ExpansionLevel: number,
	Furniture: { FurnitureRecord },
	Recipes: { [string]: boolean },
	Staff: { StaffRecord },
	Stats: { [string]: number },
	Achievements: { [string]: boolean },
	Likes: number,
	LastDailyClaim: number,
	Settings: { [string]: any },
}

local DataSchema = {}

function DataSchema.Default(): PlayerData
	return {
		Version = GameConfig.DataVersion,
		Coins = GameConfig.StartingCoins,
		Gems = GameConfig.StartingGems,
		Level = 1,
		XP = 0,
		ExpansionLevel = 0,
		Furniture = {
			{ Uid = "starter_table", ItemId = "CozyTable", X = 0, Y = 1.1, Z = 4, Rotation = 0 },
			{ Uid = "starter_chair_a", ItemId = "BistroChair", X = 0, Y = 1.15, Z = 8, Rotation = 180 },
			{ Uid = "starter_chair_b", ItemId = "BistroChair", X = 0, Y = 1.15, Z = 0, Rotation = 0 },
			{ Uid = "starter_stove", ItemId = "BasicStove", X = -14, Y = 1.5, Z = -10, Rotation = 0 },
			{ Uid = "starter_counter", ItemId = "PrepCounter", X = -8, Y = 1.5, Z = -10, Rotation = 0 },
		},
		Recipes = { Burger = true },
		Staff = {
			{ Uid = "starter_chef", Role = "Chef", Name = "Mika", Level = 1 },
			{ Uid = "starter_waiter", Role = "Waiter", Name = "Jun", Level = 1 },
		},
		Stats = {
			CustomersServed = 0,
			Revenue = 0,
			Profit = 0,
			OrdersCompleted = 0,
			TotalSatisfaction = 0,
			AverageSatisfaction = 0,
			BestDay = 0,
			RestaurantRating = 1,
			StaffHired = 2,
		},
		Achievements = {},
		Likes = 0,
		LastDailyClaim = 0,
		Settings = { Music = true, SFX = true, Notifications = true },
	}
end

local function deepClone(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, child in value do
		result[key] = deepClone(child)
	end
	return result
end

local function reconcile(target: any, template: any)
	for key, value in template do
		if target[key] == nil then
			target[key] = deepClone(value)
		elseif type(value) == "table" and type(target[key]) == "table" and #value == 0 then
			reconcile(target[key], value)
		end
	end
end

function DataSchema.Reconcile(data: any): PlayerData
	local result = type(data) == "table" and data or {}
	reconcile(result, DataSchema.Default())
	result.Version = GameConfig.DataVersion
	return result :: PlayerData
end

return DataSchema
