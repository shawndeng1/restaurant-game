--!strict

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.Config.AchievementCatalog)

local AchievementService = {}

function AchievementService:Init(services)
	self.Services = services
end

function AchievementService:Check(player: Player)
	local data = self.Services.DataService:Get(player)
	if not data then
		return
	end
	for id, achievement in Catalog do
		if not data.Achievements[id] then
			local value = if achievement.Stat == "Level" then data.Level else (data.Stats[achievement.Stat] or 0)
			if value >= achievement.Target then
				data.Achievements[id] = true
				data.Coins += achievement.Coins
				self.Services.RemoteService:Get("Notification"):FireClient(
					player,
					"Achievement: " .. achievement.Name .. "  +" .. achievement.Coins .. " coins",
					"Achievement"
				)
				self.Services.DataService:MarkDirty(player)
			end
		end
	end
end

return AchievementService
