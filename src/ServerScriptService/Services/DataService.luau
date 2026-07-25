--!strict

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local DataSchema = require(Shared.DataSchema)
local Economy = require(Shared.Economy)

local DataService = {
	Profiles = {},
	Dirty = {},
}

local store = DataStoreService:GetDataStore(GameConfig.DataStoreName)

local function retry(callback, attempts: number)
	local lastError
	for attempt = 1, attempts do
		local ok, result = pcall(callback)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < attempts then
			task.wait(math.min(8, 2 ^ (attempt - 1)))
		end
	end
	return false, lastError
end

function DataService:Init(services)
	self.Services = services
end

function DataService:Load(player: Player)
	local key = "player_" .. player.UserId
	local loaded
	if RunService:IsStudio() and game.GameId == 0 then
		loaded = nil
	else
		local ok, result = retry(function()
			return store:GetAsync(key)
		end, 4)
		if ok then
			loaded = result
		else
			warn("Data load failed for", player.UserId, result)
			if not RunService:IsStudio() then
				return nil
			end
		end
	end
	self.Profiles[player] = DataSchema.Reconcile(loaded)
	self.Dirty[player] = false
	return self.Profiles[player]
end

function DataService:Get(player: Player)
	return self.Profiles[player]
end

function DataService:PublicSnapshot(player: Player)
	local data = self.Profiles[player]
	if not data then
		return nil
	end
	return {
		Coins = data.Coins,
		Gems = data.Gems,
		Level = data.Level,
		XP = data.XP,
		ExpansionLevel = data.ExpansionLevel,
		Furniture = data.Furniture,
		Recipes = data.Recipes,
		Staff = data.Staff,
		Stats = data.Stats,
		Achievements = data.Achievements,
		Likes = data.Likes,
		LastDailyClaim = data.LastDailyClaim,
		Settings = data.Settings,
		DecorationScore = Economy.CalculateDecoration(data.Furniture, require(Shared.Config.FurnitureCatalog)),
	}
end

function DataService:MarkDirty(player: Player)
	self.Dirty[player] = true
end

function DataService:Push(player: Player)
	local snapshot = self:PublicSnapshot(player)
	if snapshot then
		self.Services.RemoteService:Get("DataChanged"):FireClient(player, snapshot)
	end
end

function DataService:Save(player: Player): boolean
	local data = self.Profiles[player]
	if not data or not self.Dirty[player] then
		return true
	end
	if RunService:IsStudio() and game.GameId == 0 then
		self.Dirty[player] = false
		return true
	end
	local key = "player_" .. player.UserId
	local ok, errorMessage = retry(function()
		return store:UpdateAsync(key, function()
			return data
		end)
	end, 4)
	if ok then
		self.Dirty[player] = false
	else
		warn("Data save failed for", player.UserId, errorMessage)
	end
	return ok
end

function DataService:Release(player: Player)
	self:Save(player)
	self.Profiles[player] = nil
	self.Dirty[player] = nil
end

function DataService:Start()
	task.spawn(function()
		while task.wait(GameConfig.AutosaveSeconds) do
			for player in self.Profiles do
				self:Save(player)
			end
		end
	end)
end

return DataService
