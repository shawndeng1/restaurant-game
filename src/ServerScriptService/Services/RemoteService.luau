--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteService = {}

local EVENT_NAMES = { "DataChanged", "Notification", "BuildResult", "RestaurantEvent" }
local FUNCTION_NAMES = { "GetSnapshot", "BuildAction", "ManagementAction", "VisitRestaurant", "GetRankings" }

function RemoteService:Init()
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage
	for _, name in EVENT_NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in FUNCTION_NAMES do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
	end
	self.Folder = folder
end

function RemoteService:Get(name: string)
	return self.Folder:WaitForChild(name)
end

return RemoteService
