--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Services = {}
for _, module in script.Parent.Services:GetChildren() do
	if module:IsA("ModuleScript") then
		Services[module.Name] = require(module)
	end
end

local initOrder = {
	"RemoteService",
	"DataService",
	"PlotService",
	"AchievementService",
	"RestaurantService",
	"BuildService",
	"ManagementService",
}
for _, name in initOrder do
	Services[name]:Init(Services)
end

local limiter = require(ReplicatedStorage.Shared.Util.RateLimiter).new(
	require(ReplicatedStorage.Shared.Config.GameConfig).RemoteRateLimitPerSecond
)

Services.RemoteService:Get("GetSnapshot").OnServerInvoke = function(player)
	return Services.DataService:PublicSnapshot(player)
end
Services.RemoteService:Get("BuildAction").OnServerInvoke = function(player, action, payload)
	if not limiter:Allow(player.UserId) then
		return { Success = false, Message = "Please slow down" }
	end
	return Services.BuildService:Handle(player, action, payload)
end
Services.RemoteService:Get("ManagementAction").OnServerInvoke = function(player, action, payload)
	if not limiter:Allow(player.UserId) then
		return { Success = false, Message = "Please slow down" }
	end
	return Services.ManagementService:Handle(player, action, payload)
end
Services.RemoteService:Get("VisitRestaurant").OnServerInvoke = function(player, targetUserId)
	for target, plot in Services.PlotService.Assignments do
		if target.UserId == targetUserId and plot.PrimaryPart then
			return { Success = true, Position = plot.PrimaryPart.Position, OwnerName = target.DisplayName }
		end
	end
	return { Success = false, Message = "That restaurant is not open right now" }
end
Services.RemoteService:Get("GetRankings").OnServerInvoke = function()
	local rankings = {}
	for target, plot in Services.PlotService.Assignments do
		local data = Services.DataService:Get(target)
		if data and plot.PrimaryPart then
			table.insert(rankings, {
				UserId = target.UserId,
				Name = target.DisplayName,
				Likes = data.Likes,
				Rating = data.Stats.RestaurantRating,
				Level = data.Level,
			})
		end
	end
	table.sort(rankings, function(a, b)
		return a.Likes > b.Likes
	end)
	return rankings
end

local function onPlayerAdded(player: Player)
	local data = Services.DataService:Load(player)
	if not data then
		player:Kick("Your restaurant data could not be loaded safely. Please rejoin in a moment.")
		return
	end
	local plot = Services.PlotService:Assign(player, data)
	player.RespawnLocation = nil
	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and plot.PrimaryPart then
			character:PivotTo(plot.Entrance.CFrame * CFrame.new(0, 4, 0))
		end
	end)
	Services.RestaurantService:CreateSession(player)
	Services.DataService:Push(player)
end

local function onPlayerRemoving(player: Player)
	Services.RestaurantService:Release(player)
	Services.BuildService:Release(player)
	Services.DataService:Release(player)
	Services.PlotService:Release(player)
	limiter:Remove(player.UserId)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Services.DataService:Start()
game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		Services.DataService:Save(player)
	end
end)
