--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Shared.Util.Signal)

local DataController = {
	Snapshot = nil,
	Changed = Signal.new(),
}

function DataController:Init()
	self.Remotes = ReplicatedStorage:WaitForChild("Remotes")
	self.Remotes.DataChanged.OnClientEvent:Connect(function(snapshot)
		self.Snapshot = snapshot
		self.Changed:Fire(snapshot)
	end)
end

function DataController:Start()
	local ok, snapshot = pcall(function()
		return self.Remotes.GetSnapshot:InvokeServer()
	end)
	if ok and snapshot then
		self.Snapshot = snapshot
		self.Changed:Fire(snapshot)
	end
end

function DataController:BuildAction(action: string, payload)
	local ok, result = pcall(function()
		return self.Remotes.BuildAction:InvokeServer(action, payload or {})
	end)
	return if ok then result else { Success = false, Message = "Connection error" }
end

function DataController:ManagementAction(action: string, payload)
	local ok, result = pcall(function()
		return self.Remotes.ManagementAction:InvokeServer(action, payload or {})
	end)
	return if ok then result else { Success = false, Message = "Connection error" }
end

function DataController:GetRankings()
	local ok, result = pcall(function()
		return self.Remotes.GetRankings:InvokeServer()
	end)
	return if ok then result else {}
end

function DataController:Visit(userId: number)
	local ok, result = pcall(function()
		return self.Remotes.VisitRestaurant:InvokeServer(userId)
	end)
	return if ok then result else { Success = false, Message = "Connection error" }
end

return DataController
