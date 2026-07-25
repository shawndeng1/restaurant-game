--!strict

local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Recipes = require(Shared.Config.RecipeCatalog)
local Progression = require(Shared.Config.ProgressionConfig)
local GameConfig = require(Shared.Config.GameConfig)

local ManagementService = {
	LikeCooldowns = {},
}
local STAFF_COST = { Chef = 700, Waiter = 500, Cleaner = 450 }
local STAFF_NAMES = { "Avery", "Noor", "Sam", "Lina", "Theo", "Maya", "Kai", "Remi" }

function ManagementService:Init(services)
	self.Services = services
end

function ManagementService:Handle(player: Player, action: string, payload)
	local data = self.Services.DataService:Get(player)
	if not data then
		return { Success = false, Message = "Data not loaded" }
	end
	payload = if type(payload) == "table" then payload else {}

	if action == "UnlockRecipe" then
		local recipe = Recipes[payload.RecipeId]
		if not recipe or data.Recipes[recipe.Id] then
			return { Success = false, Message = "Recipe unavailable" }
		end
		if data.Level < recipe.UnlockLevel or data.Coins < recipe.UnlockPrice then
			return { Success = false, Message = "Level or coins requirement not met" }
		end
		data.Coins -= recipe.UnlockPrice
		data.Recipes[recipe.Id] = true
	elseif action == "HireStaff" then
		local role = payload.Role
		local cost = STAFF_COST[role]
		if not cost or #data.Staff >= GameConfig.MaxStaffPerPlot or data.Coins < cost then
			return { Success = false, Message = "Cannot hire that staff member" }
		end
		data.Coins -= cost
		table.insert(data.Staff, {
			Uid = HttpService:GenerateGUID(false),
			Role = role,
			Name = STAFF_NAMES[math.random(#STAFF_NAMES)],
			Level = 1,
		})
		data.Stats.StaffHired += 1
		self.Services.RestaurantService:RefreshStaff(player)
	elseif action == "UpgradeStaff" then
		local staff
		for _, candidate in data.Staff do
			if candidate.Uid == payload.Uid then
				staff = candidate
				break
			end
		end
		if not staff then
			return { Success = false, Message = "Staff member not found" }
		end
		local cost = Progression.StaffUpgradeCost(staff.Level)
		if data.Coins < cost then
			return { Success = false, Message = "Not enough coins" }
		end
		data.Coins -= cost
		staff.Level += 1
		self.Services.RestaurantService:RefreshStaff(player)
	elseif action == "Expand" then
		if data.ExpansionLevel >= GameConfig.MaxExpansionLevel then
			return { Success = false, Message = "Restaurant is fully expanded" }
		end
		local cost = Progression.ExpansionCost(data.ExpansionLevel)
		if data.Coins < cost then
			return { Success = false, Message = "Not enough coins" }
		end
		data.Coins -= cost
		data.ExpansionLevel += 1
		local plot = self.Services.PlotService:Get(player)
		if plot then
			local newSize = plot.Floor.Size + Vector3.new(GameConfig.ExpansionPerLevel.X, 0, GameConfig.ExpansionPerLevel.Y)
			plot.Floor.Size = newSize
			plot.BackWall.Size = Vector3.new(newSize.X, plot.BackWall.Size.Y, plot.BackWall.Size.Z)
			plot.BackWall.CFrame = plot.PrimaryPart.CFrame * CFrame.new(0, 4.75, newSize.Z / 2)
			plot.LeftWall.Size = Vector3.new(plot.LeftWall.Size.X, plot.LeftWall.Size.Y, newSize.Z)
			plot.LeftWall.CFrame = plot.PrimaryPart.CFrame * CFrame.new(-newSize.X / 2, 4.75, 0)
		end
	elseif action == "ToggleSetting" then
		if data.Settings[payload.Key] == nil then
			return { Success = false, Message = "Unknown setting" }
		end
		data.Settings[payload.Key] = not data.Settings[payload.Key]
	elseif action == "ClaimDailyReward" then
		local now = os.time()
		if now - data.LastDailyClaim < 20 * 60 * 60 then
			local remaining = math.ceil((20 * 60 * 60 - (now - data.LastDailyClaim)) / 3600)
			return { Success = false, Message = "Daily reward ready in about " .. remaining .. "h" }
		end
		local reward = 500 + data.Level * 25
		data.LastDailyClaim = now
		data.Coins += reward
		self.Services.RemoteService:Get("Notification"):FireClient(player, "Daily reward: +" .. reward .. " coins", "Achievement")
	elseif action == "LikeRestaurant" then
		local targetUserId = tonumber(payload.TargetUserId)
		if not targetUserId or targetUserId == player.UserId then
			return { Success = false, Message = "Choose another restaurant" }
		end
		local key = tostring(player.UserId) .. ":" .. tostring(targetUserId)
		if self.LikeCooldowns[key] and os.clock() - self.LikeCooldowns[key] < GameConfig.LikeCooldownSeconds then
			return { Success = false, Message = "You liked this restaurant recently" }
		end
		local target
		for candidate in self.Services.DataService.Profiles do
			if candidate.UserId == targetUserId then
				target = candidate
				break
			end
		end
		if not target then
			return { Success = false, Message = "That player is no longer online" }
		end
		local targetData = self.Services.DataService:Get(target)
		targetData.Likes += 1
		self.LikeCooldowns[key] = os.clock()
		self.Services.DataService:MarkDirty(target)
		self.Services.DataService:Push(target)
		self.Services.RemoteService:Get("Notification"):FireClient(target, player.DisplayName .. " liked your restaurant!", "Success")
	else
		return { Success = false, Message = "Unknown management action" }
	end

	self.Services.DataService:MarkDirty(player)
	self.Services.DataService:Push(player)
	self.Services.AchievementService:Check(player)
	return { Success = true }
end

return ManagementService
