--!strict

local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.Config.FurnitureCatalog)
local GameConfig = require(Shared.Config.GameConfig)
local Economy = require(Shared.Economy)

local BuildService = {
	History = {},
}

function BuildService:Init(services)
	self.Services = services
end

local function snap(value: number): number
	return math.round(value / GameConfig.GridSize) * GameConfig.GridSize
end

function BuildService:_validatePosition(player: Player, itemId: string, x: number, z: number, rotation: number, ignoreUid: string?): (boolean, string, any)
	local plot = self.Services.PlotService:Get(player)
	local data = self.Services.DataService:Get(player)
	local definition = Catalog[itemId]
	if not plot or not data or not definition then
		return false, "Invalid furniture item", nil
	end
	if data.Level < definition.Level then
		return false, "Reach level " .. definition.Level .. " first", nil
	end
	x, z = snap(x), snap(z)
	rotation = math.round(rotation / 90) * 90 % 360
	local maxX = GameConfig.BaseRestaurantSize.X / 2 + data.ExpansionLevel * GameConfig.ExpansionPerLevel.X / 2
	local maxZ = GameConfig.BaseRestaurantSize.Y / 2 + data.ExpansionLevel * GameConfig.ExpansionPerLevel.Y / 2
	local size = definition.Size
	if rotation % 180 ~= 0 then
		size = Vector3.new(size.Z, size.Y, size.X)
	end
	if math.abs(x) + size.X / 2 > maxX or math.abs(z) + size.Z / 2 > maxZ then
		return false, "Furniture must stay inside your restaurant", nil
	end
	local candidate = CFrame.new(x, definition.Size.Y / 2, z)
	for _, record in data.Furniture do
		if record.Uid ~= ignoreUid then
			local other = Catalog[record.ItemId]
			if other and other.Functional ~= "Floor" and definition.Functional ~= "Floor" then
				local otherSize = other.Size
				if record.Rotation % 180 ~= 0 then
					otherSize = Vector3.new(otherSize.Z, otherSize.Y, otherSize.X)
				end
				if math.abs(x - record.X) < (size.X + otherSize.X) / 2 - 0.1
					and math.abs(z - record.Z) < (size.Z + otherSize.Z) / 2 - 0.1
				then
					return false, "That space is occupied", nil
				end
			end
		end
	end
	return true, "", { X = x, Y = definition.Size.Y / 2, Z = z, Rotation = rotation, CFrame = candidate }
end

function BuildService:_snapshot(player: Player)
	local data = self.Services.DataService:Get(player)
	local furniture = {}
	for _, record in data.Furniture do
		table.insert(furniture, table.clone(record))
	end
	return { Coins = data.Coins, Furniture = furniture }
end

function BuildService:_remember(player: Player)
	local history = self.History[player] or { Undo = {}, Redo = {} }
	table.insert(history.Undo, self:_snapshot(player))
	while #history.Undo > GameConfig.BuildHistoryLimit do
		table.remove(history.Undo, 1)
	end
	table.clear(history.Redo)
	self.History[player] = history
end

function BuildService:_restore(player: Player, snapshot)
	local data = self.Services.DataService:Get(player)
	local plot = self.Services.PlotService:Get(player)
	data.Coins = snapshot.Coins
	data.Furniture = snapshot.Furniture
	plot.Furniture:ClearAllChildren()
	for _, record in data.Furniture do
		self.Services.PlotService:SpawnFurniture(plot, record)
	end
end

function BuildService:Handle(player: Player, action: string, payload)
	local data = self.Services.DataService:Get(player)
	local plot = self.Services.PlotService:Get(player)
	if not data or not plot or type(payload) ~= "table" then
		return { Success = false, Message = "Restaurant is not ready" }
	end

	if action == "Undo" or action == "Redo" then
		local history = self.History[player]
		local source = history and (if action == "Undo" then history.Undo else history.Redo)
		local destination = history and (if action == "Undo" then history.Redo else history.Undo)
		local snapshot = source and table.remove(source)
		if not snapshot then
			return { Success = false, Message = "Nothing to " .. string.lower(action) }
		end
		table.insert(destination, self:_snapshot(player))
		self:_restore(player, snapshot)
	elseif action == "Place" then
		if #data.Furniture >= GameConfig.MaxFurniturePerPlot then
			return { Success = false, Message = "Furniture limit reached" }
		end
		local definition = Catalog[payload.ItemId]
		if not definition or data.Coins < definition.Price then
			return { Success = false, Message = "Not enough coins" }
		end
		local valid, message, transform = self:_validatePosition(player, payload.ItemId, payload.X, payload.Z, payload.Rotation or 0)
		if not valid then
			return { Success = false, Message = message }
		end
		self:_remember(player)
		local record = {
			Uid = HttpService:GenerateGUID(false),
			ItemId = payload.ItemId,
			X = transform.X,
			Y = transform.Y,
			Z = transform.Z,
			Rotation = transform.Rotation,
		}
		data.Coins -= definition.Price
		table.insert(data.Furniture, record)
		self.Services.PlotService:SpawnFurniture(plot, record)
	elseif action == "Move" then
		local record
		for _, candidate in data.Furniture do
			if candidate.Uid == payload.Uid then
				record = candidate
				break
			end
		end
		if not record then
			return { Success = false, Message = "Furniture not found" }
		end
		local valid, message, transform = self:_validatePosition(player, record.ItemId, payload.X, payload.Z, payload.Rotation or record.Rotation, record.Uid)
		if not valid then
			return { Success = false, Message = message }
		end
		self:_remember(player)
		record.X, record.Y, record.Z, record.Rotation = transform.X, transform.Y, transform.Z, transform.Rotation
		local model = plot.Furniture:FindFirstChild(record.ItemId .. "_" .. record.Uid) :: Model?
		if model then
			model:PivotTo(plot.PrimaryPart.CFrame * CFrame.new(record.X, record.Y, record.Z) * CFrame.Angles(0, math.rad(record.Rotation), 0))
		end
	elseif action == "Sell" then
		local index
		local record
		for i, candidate in data.Furniture do
			if candidate.Uid == payload.Uid then
				index, record = i, candidate
				break
			end
		end
		if not index or not record then
			return { Success = false, Message = "Furniture not found" }
		end
		self:_remember(player)
		local definition = Catalog[record.ItemId]
		data.Coins += definition.SellPrice
		table.remove(data.Furniture, index)
		local model = plot.Furniture:FindFirstChild(record.ItemId .. "_" .. record.Uid)
		if model then
			model:Destroy()
		end
	else
		return { Success = false, Message = "Unknown build action" }
	end

	data.Stats.RestaurantRating = math.clamp(1 + Economy.CalculateDecoration(data.Furniture, Catalog) / 100, 1, 5)
	self.Services.DataService:MarkDirty(player)
	self.Services.DataService:Push(player)
	return { Success = true }
end

function BuildService:Release(player: Player)
	self.History[player] = nil
end

return BuildService
