--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Furniture = require(ReplicatedStorage.Shared.Config.FurnitureCatalog)
local Recipes = require(ReplicatedStorage.Shared.Config.RecipeCatalog)
local Achievements = require(ReplicatedStorage.Shared.Config.AchievementCatalog)
local Progression = require(ReplicatedStorage.Shared.Config.ProgressionConfig)

local UIController = {
	CurrentPanel = nil,
	Buttons = {},
}

local COLORS = {
	Ink = Color3.fromRGB(41, 47, 54),
	Cream = Color3.fromRGB(255, 249, 235),
	Coral = Color3.fromRGB(242, 112, 89),
	Gold = Color3.fromRGB(247, 190, 70),
	Mint = Color3.fromRGB(87, 190, 147),
	Muted = Color3.fromRGB(112, 120, 126),
	Panel = Color3.fromRGB(255, 253, 246),
}

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number)
	local value = Instance.new("UIStroke")
	value.Color = color
	value.Thickness = thickness
	value.Transparency = 0.35
	value.Parent = parent
end

local function label(parent: Instance, text: string, size: UDim2, position: UDim2, fontSize: number, color: Color3)
	local value = Instance.new("TextLabel")
	value.BackgroundTransparency = 1
	value.Size = size
	value.Position = position
	value.Text = text
	value.TextColor3 = color
	value.TextSize = fontSize
	value.Font = Enum.Font.GothamMedium
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.Parent = parent
	return value
end

local function button(parent: Instance, text: string, size: UDim2, position: UDim2, color: Color3)
	local value = Instance.new("TextButton")
	value.AutoButtonColor = false
	value.Size = size
	value.Position = position
	value.BackgroundColor3 = color
	value.Text = text
	value.TextColor3 = Color3.new(1, 1, 1)
	value.TextSize = 15
	value.Font = Enum.Font.GothamBold
	value.Parent = parent
	round(value, 10)
	value.MouseEnter:Connect(function()
		TweenService:Create(value, TweenInfo.new(0.12), { BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.14) }):Play()
	end)
	value.MouseLeave:Connect(function()
		TweenService:Create(value, TweenInfo.new(0.12), { BackgroundColor3 = color }):Play()
	end)
	return value
end

local function formatNumber(value: number): string
	if value >= 1_000_000 then
		return string.format("%.1fM", value / 1_000_000)
	elseif value >= 1_000 then
		return string.format("%.1fK", value / 1_000)
	end
	return tostring(math.floor(value))
end

function UIController:Init(controllers)
	self.Data = controllers.DataController
	self.Build = controllers.BuildController
	self.Camera = controllers.CameraController
	self.Player = Players.LocalPlayer
	self.Gui = Instance.new("ScreenGui")
	self.Gui.Name = "BistroUI"
	self.Gui.IgnoreGuiInset = true
	self.Gui.ResetOnSpawn = false
	self.Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	self.Gui.Parent = self.Player:WaitForChild("PlayerGui")
	self:_createLoading()
	self:_createHUD()
	self:_createPanel()
	self:_createBuildBar()
	self:_bindEvents()
end

function UIController:_createLoading()
	local overlay = Instance.new("Frame")
	overlay.Name = "Loading"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = COLORS.Cream
	overlay.ZIndex = 100
	overlay.Parent = self.Gui
	local title = label(overlay, "BISTRO BOULEVARD", UDim2.fromOffset(500, 70), UDim2.new(0.5, -250, 0.43, -35), 38, COLORS.Ink)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Font = Enum.Font.GothamBlack
	local subtitle = label(overlay, "Preparing your tables...", UDim2.fromOffset(400, 35), UDim2.new(0.5, -200, 0.51, 0), 17, COLORS.Muted)
	subtitle.TextXAlignment = Enum.TextXAlignment.Center
	self.Loading = overlay
end

function UIController:_createHUD()
	local top = Instance.new("Frame")
	top.Size = UDim2.new(1, -32, 0, 70)
	top.Position = UDim2.fromOffset(16, 14)
	top.BackgroundTransparency = 1
	top.Parent = self.Gui

	local brand = Instance.new("Frame")
	brand.Size = UDim2.fromOffset(230, 58)
	brand.BackgroundColor3 = COLORS.Panel
	brand.Parent = top
	round(brand, 14)
	stroke(brand, COLORS.Gold, 2)
	local brandText = label(brand, "BISTRO\nBOULEVARD", UDim2.new(1, -66, 1, -10), UDim2.fromOffset(58, 5), 17, COLORS.Ink)
	brandText.Font = Enum.Font.GothamBlack
	local mark = label(brand, "BB", UDim2.fromOffset(44, 44), UDim2.fromOffset(8, 7), 18, Color3.new(1, 1, 1))
	mark.BackgroundTransparency = 0
	mark.BackgroundColor3 = COLORS.Coral
	mark.TextXAlignment = Enum.TextXAlignment.Center
	round(mark, 22)

	local currencies = Instance.new("Frame")
	currencies.AnchorPoint = Vector2.new(1, 0)
	currencies.Position = UDim2.new(1, 0, 0, 0)
	currencies.Size = UDim2.fromOffset(430, 58)
	currencies.BackgroundTransparency = 1
	currencies.Parent = top
	self.CoinLabel = self:_pill(currencies, "COINS", "0", 0, COLORS.Gold)
	self.GemLabel = self:_pill(currencies, "GEMS", "0", 145, COLORS.Mint)
	self.LevelLabel = self:_pill(currencies, "LEVEL", "1", 290, COLORS.Coral)

	local nav = Instance.new("Frame")
	nav.AnchorPoint = Vector2.new(0, 0.5)
	nav.Position = UDim2.new(0, 16, 0.54, 0)
	nav.Size = UDim2.fromOffset(174, 410)
	nav.BackgroundColor3 = COLORS.Panel
	nav.Parent = self.Gui
	round(nav, 16)
	stroke(nav, COLORS.Ink, 1)
	local pages = {
		{ "Build", COLORS.Coral },
		{ "Recipes", COLORS.Gold },
		{ "Staff", COLORS.Mint },
		{ "Statistics", Color3.fromRGB(91, 141, 201) },
		{ "Achievements", Color3.fromRGB(145, 113, 190) },
		{ "Community", Color3.fromRGB(64, 157, 178) },
		{ "Settings", COLORS.Muted },
	}
	for index, info in pages do
		local navButton = button(nav, info[1], UDim2.new(1, -20, 0, 46), UDim2.fromOffset(10, 8 + (index - 1) * 56), info[2])
		navButton.Activated:Connect(function()
			self:OpenPage(info[1])
		end)
	end
end

function UIController:_pill(parent, titleText: string, valueText: string, x: number, color: Color3)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(136, 58)
	frame.Position = UDim2.fromOffset(x, 0)
	frame.BackgroundColor3 = COLORS.Panel
	frame.Parent = parent
	round(frame, 14)
	stroke(frame, color, 2)
	local title = label(frame, titleText, UDim2.new(1, -18, 0, 18), UDim2.fromOffset(14, 7), 10, COLORS.Muted)
	title.Font = Enum.Font.GothamBold
	local value = label(frame, valueText, UDim2.new(1, -18, 0, 27), UDim2.fromOffset(14, 24), 21, COLORS.Ink)
	value.Font = Enum.Font.GothamBlack
	return value
end

function UIController:_createPanel()
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.new(1, -18, 0.52, 0)
	panel.Size = UDim2.fromOffset(430, 570)
	panel.BackgroundColor3 = COLORS.Panel
	panel.Visible = false
	panel.ClipsDescendants = true
	panel.Parent = self.Gui
	round(panel, 18)
	stroke(panel, COLORS.Ink, 1)
	self.Panel = panel
	self.PanelTitle = label(panel, "", UDim2.new(1, -80, 0, 58), UDim2.fromOffset(22, 8), 25, COLORS.Ink)
	self.PanelTitle.Font = Enum.Font.GothamBlack
	local close = button(panel, "×", UDim2.fromOffset(40, 40), UDim2.new(1, -52, 0, 10), COLORS.Coral)
	close.TextSize = 24
	close.Activated:Connect(function()
		self:ClosePanel()
	end)
	local content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.Position = UDim2.fromOffset(14, 66)
	content.Size = UDim2.new(1, -28, 1, -80)
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.ScrollBarThickness = 5
	content.ScrollBarImageColor3 = COLORS.Coral
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.CanvasSize = UDim2.new()
	content.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = content
	self.Content = content
end

function UIController:_createBuildBar()
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -18)
	bar.Size = UDim2.fromOffset(520, 58)
	bar.BackgroundColor3 = COLORS.Ink
	bar.Visible = false
	bar.Parent = self.Gui
	round(bar, 15)
	self.BuildBar = bar
	local help = label(bar, "Click to place/select  •  R rotate  •  Ctrl+click multi-select", UDim2.new(1, -145, 1, 0), UDim2.fromOffset(16, 0), 12, Color3.new(1, 1, 1))
	help.TextYAlignment = Enum.TextYAlignment.Center
	local undo = button(bar, "Undo", UDim2.fromOffset(62, 38), UDim2.new(1, -136, 0, 10), COLORS.Muted)
	undo.Activated:Connect(function()
		self.Build:_perform("Undo", {})
	end)
	local done = button(bar, "Done", UDim2.fromOffset(62, 38), UDim2.new(1, -68, 0, 10), COLORS.Mint)
	done.Activated:Connect(function()
		self.Build:SetActive(false)
		self:ClosePanel()
	end)
end

function UIController:_clearContent()
	for _, child in self.Content:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

function UIController:_card(titleText: string, subtitle: string, accent: Color3, actionText: string?)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -8, 0, 82)
	card.BackgroundColor3 = COLORS.Cream
	card.Parent = self.Content
	round(card, 12)
	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.fromOffset(6, 58)
	accentBar.Position = UDim2.fromOffset(8, 12)
	accentBar.BackgroundColor3 = accent
	accentBar.Parent = card
	round(accentBar, 3)
	local title = label(card, titleText, UDim2.new(1, -130, 0, 25), UDim2.fromOffset(26, 13), 16, COLORS.Ink)
	title.Font = Enum.Font.GothamBold
	local detail = label(card, subtitle, UDim2.new(1, -130, 0, 34), UDim2.fromOffset(26, 39), 12, COLORS.Muted)
	detail.TextWrapped = true
	local action
	if actionText then
		action = button(card, actionText, UDim2.fromOffset(92, 38), UDim2.new(1, -104, 0.5, -19), accent)
	end
	return card, action
end

function UIController:OpenPage(page: string)
	self:_clearContent()
	self.PanelTitle.Text = page
	self.Panel.Visible = true
	self.CurrentPanel = page
	if page == "Build" then
		self.Build:SetActive(true)
		for id, definition in Furniture do
			local description = string.format("%s  •  %d coins  •  Beauty %d", definition.Category, definition.Price, definition.Beauty)
			local _, action = self:_card(definition.Name, description, COLORS.Coral, "Place")
			action.Activated:Connect(function()
				self.Build:SelectItem(id)
			end)
		end
	elseif page == "Recipes" then
		for id, recipe in Recipes do
			local unlocked = self.Data.Snapshot and self.Data.Snapshot.Recipes[id]
			local detail = table.concat(recipe.Ingredients, " + ")
				.. string.format("  •  %ds  •  %d coins", recipe.CookTime, recipe.BasePrice)
			local _, action = self:_card(recipe.Name, detail, recipe.Color, if unlocked then "Owned" else "Unlock")
			action.Active = not unlocked
			action.Text = if unlocked then "Owned" else formatNumber(recipe.UnlockPrice)
			if not unlocked then
				action.Activated:Connect(function()
					self:_manage("UnlockRecipe", { RecipeId = id })
				end)
			end
		end
	elseif page == "Staff" then
		for _, role in { "Chef", "Waiter", "Cleaner" } do
			local cost = if role == "Chef" then 700 elseif role == "Waiter" then 500 else 450
			local _, action = self:_card("Hire " .. role, "Adds capacity and improves restaurant efficiency.", COLORS.Mint, formatNumber(cost))
			action.Activated:Connect(function()
				self:_manage("HireStaff", { Role = role })
			end)
		end
		for _, staff in (self.Data.Snapshot and self.Data.Snapshot.Staff or {}) do
			local cost = Progression.StaffUpgradeCost(staff.Level)
			local _, action = self:_card(
				staff.Name .. "  •  " .. staff.Role,
				"Level " .. staff.Level .. "  •  Faster and higher capacity when upgraded",
				COLORS.Gold,
				"↑ " .. formatNumber(cost)
			)
			action.Activated:Connect(function()
				self:_manage("UpgradeStaff", { Uid = staff.Uid })
			end)
		end
	elseif page == "Statistics" then
		local stats = self.Data.Snapshot and self.Data.Snapshot.Stats or {}
		local values = {
			{ "Customers Served", stats.CustomersServed or 0 },
			{ "Revenue", stats.Revenue or 0 },
			{ "Profit", stats.Profit or 0 },
			{ "Orders Completed", stats.OrdersCompleted or 0 },
			{ "Average Satisfaction", string.format("%.0f%%", stats.AverageSatisfaction or 0) },
			{ "Best Day", stats.BestDay or 0 },
			{ "Restaurant Rating", string.format("%.1f / 5", stats.RestaurantRating or 1) },
			{ "Decoration Score", self.Data.Snapshot and self.Data.Snapshot.DecorationScore or 0 },
		}
		for _, stat in values do
			self:_card(stat[1], tostring(stat[2]), COLORS.Gold)
		end
		local _, daily = self:_card("Daily Reward", "Return each day for a growing coin bonus.", COLORS.Mint, "Claim")
		daily.Activated:Connect(function()
			self:_manage("ClaimDailyReward", {})
		end)
		local _, action = self:_card("Expand Restaurant", "Unlock more room for tables, kitchens, and décor.", COLORS.Coral, "Expand")
		action.Activated:Connect(function()
			self:_manage("Expand", {})
		end)
	elseif page == "Achievements" then
		for id, achievement in Achievements do
			local earned = self.Data.Snapshot and self.Data.Snapshot.Achievements[id]
			self:_card(
				(if earned then "✓ " else "") .. achievement.Name,
				string.format("%s: %d  •  Reward: %d coins", achievement.Stat, achievement.Target, achievement.Coins),
				if earned then COLORS.Mint else COLORS.Muted
			)
		end
	elseif page == "Community" then
		for rank, entry in self.Data:GetRankings() do
			local _, action = self:_card(
				string.format("#%d  %s", rank, entry.Name),
				string.format("Level %d  •  %.1f stars  •  %d likes", entry.Level, entry.Rating, entry.Likes),
				Color3.fromRGB(64, 157, 178),
				"Visit"
			)
			action.Activated:Connect(function()
				local result = self.Data:Visit(entry.UserId)
				if result.Success then
					self.Camera:FocusOn(result.Position)
					self:Notify("Visiting " .. result.OwnerName, "Success")
					if entry.UserId ~= self.Player.UserId then
						self:_manage("LikeRestaurant", { TargetUserId = entry.UserId })
					end
				else
					self:Notify(result.Message, "Error")
				end
			end)
		end
	elseif page == "Settings" then
		for _, key in { "Music", "SFX", "Notifications" } do
			local enabled = self.Data.Snapshot and self.Data.Snapshot.Settings[key]
			local _, action = self:_card(key, "Customize your restaurant experience.", COLORS.Muted, if enabled then "On" else "Off")
			action.Activated:Connect(function()
				self:_manage("ToggleSetting", { Key = key })
			end)
		end
	end
end

function UIController:_manage(action: string, payload)
	task.spawn(function()
		local result = self.Data:ManagementAction(action, payload)
		self:Notify(result.Message or (if result.Success then "Updated!" else "Could not update"), result.Success and "Success" or "Error")
	end)
end

function UIController:ClosePanel()
	self.Panel.Visible = false
	self.CurrentPanel = nil
end

function UIController:Notify(message: string, kind: string?)
	if self.Data.Snapshot and self.Data.Snapshot.Settings.Notifications == false and kind ~= "Error" then
		return
	end
	local toast = Instance.new("TextLabel")
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, -60)
	toast.Size = UDim2.fromOffset(420, 48)
	toast.BackgroundColor3 = if kind == "Error" then COLORS.Coral elseif kind == "Achievement" then COLORS.Gold else COLORS.Mint
	toast.Text = message
	toast.TextColor3 = Color3.new(1, 1, 1)
	toast.TextSize = 14
	toast.Font = Enum.Font.GothamBold
	toast.ZIndex = 50
	toast.Parent = self.Gui
	round(toast, 12)
	TweenService:Create(toast, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 88) }):Play()
	task.delay(3, function()
		local tween = TweenService:Create(toast, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 0, -60), TextTransparency = 1 })
		tween:Play()
		tween.Completed:Once(function()
			toast:Destroy()
		end)
	end)
end

function UIController:_bindEvents()
	self.Data.Changed:Connect(function(snapshot)
		self.CoinLabel.Text = formatNumber(snapshot.Coins)
		self.GemLabel.Text = formatNumber(snapshot.Gems)
		self.LevelLabel.Text = tostring(snapshot.Level)
		if self.Loading.Visible then
			TweenService:Create(self.Loading, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
			for _, descendant in self.Loading:GetDescendants() do
				if descendant:IsA("TextLabel") then
					TweenService:Create(descendant, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
				end
			end
			task.delay(0.55, function()
				self.Loading.Visible = false
			end)
		end
		if self.CurrentPanel then
			self:OpenPage(self.CurrentPanel)
		end
	end)
	self.Build.Changed:Connect(function()
		self.BuildBar.Visible = self.Build.Active
	end)
	self.Build.Message:Connect(function(message, success)
		self:Notify(message, if success then "Success" else "Error")
	end)
	self.Data.Remotes.Notification.OnClientEvent:Connect(function(message, kind)
		self:Notify(message, kind)
	end)
	self.Data.Remotes.RestaurantEvent.OnClientEvent:Connect(function(event, payload)
		if event == "Payment" then
			self:Notify(string.format("+%d coins  •  %d%% happy", payload.Amount, payload.Happiness), "Success")
		end
	end)
end

function UIController:Start() end

return UIController
