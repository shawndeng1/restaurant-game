--!strict

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CustomerAI = require(Shared.CustomerAI)
local StaffAI = require(Shared.StaffAI)
local Pathfinding = require(Shared.Pathfinding)
local Economy = require(Shared.Economy)
local Recipes = require(Shared.Config.RecipeCatalog)
local FurnitureCatalog = require(Shared.Config.FurnitureCatalog)
local GameConfig = require(Shared.Config.GameConfig)

local RestaurantService = {
	Sessions = {},
	Pool = {},
}

local SKIN_COLORS = {
	Color3.fromRGB(244, 204, 162),
	Color3.fromRGB(198, 134, 85),
	Color3.fromRGB(113, 78, 57),
	Color3.fromRGB(255, 224, 189),
}
local SHIRT_COLORS = {
	Color3.fromRGB(241, 112, 94),
	Color3.fromRGB(72, 164, 181),
	Color3.fromRGB(137, 112, 184),
	Color3.fromRGB(242, 183, 79),
}

local function createActor(name: string, isStaff: boolean): Model
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = false
	root.Parent = model
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2, 2, 1)
	torso.Color = if isStaff then Color3.fromRGB(245, 242, 232) else SHIRT_COLORS[math.random(#SHIRT_COLORS)]
	torso.CanCollide = true
	torso.Parent = model
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.8, 1.8, 1.8)
	head.Shape = Enum.PartType.Ball
	head.Color = SKIN_COLORS[math.random(#SKIN_COLORS)]
	head.CanCollide = false
	head.Parent = model
	local humanoid = Instance.new("Humanoid")
	humanoid.WalkSpeed = 12
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model
	torso.CFrame = root.CFrame
	head.CFrame = root.CFrame * CFrame.new(0, 1.9, 0)
	local rootWeld = Instance.new("WeldConstraint")
	rootWeld.Part0, rootWeld.Part1 = root, torso
	rootWeld.Parent = root
	local headWeld = Instance.new("WeldConstraint")
	headWeld.Part0, headWeld.Part1 = torso, head
	headWeld.Parent = torso
	model.PrimaryPart = root
	return model
end

function RestaurantService:Init(services)
	self.Services = services
end

function RestaurantService:_acquireCustomer(): Model
	local model = table.remove(self.Pool)
	if model then
		model.Parent = nil
		return model
	end
	return createActor("Customer", false)
end

function RestaurantService:_releaseCustomer(model: Model)
	if #self.Pool < 30 then
		model.Parent = nil
		table.insert(self.Pool, model)
	else
		model:Destroy()
	end
end

function RestaurantService:CreateSession(player: Player)
	local data = self.Services.DataService:Get(player)
	local plot = self.Services.PlotService:Get(player)
	if not data or not plot then
		return
	end
	local session = {
		Player = player,
		Plot = plot,
		Customers = {},
		Queue = {},
		ReservedSeats = {},
		OrderQueue = {},
		ActiveWaiters = 0,
		Active = true,
		Cleanliness = 100,
		Staff = {},
		DailyRevenue = 0,
	}
	self.Sessions[player] = session
	self:RefreshStaff(player)
	task.spawn(function()
		self:_spawnLoop(session)
	end)
	task.spawn(function()
		self:_maintenanceLoop(session)
	end)
end

function RestaurantService:_findSeat(session)
	for _, model in session.Plot.Furniture:GetChildren() do
		if model:GetAttribute("Functional") == "Seat" then
			local uid = model:GetAttribute("FurnitureUid")
			if not session.ReservedSeats[uid] and model.PrimaryPart then
				for _, candidate in session.Plot.Furniture:GetChildren() do
					if candidate:GetAttribute("Functional") == "Table"
						and candidate.PrimaryPart
						and (candidate.PrimaryPart.Position - model.PrimaryPart.Position).Magnitude <= 8
					then
						return model
					end
				end
			end
		end
	end
	return nil
end

function RestaurantService:_staffStats(session, role: string): (number, number)
	local capacity, efficiency, count = 0, 0, 0
	for _, staff in session.Staff do
		if staff.Role == role then
			capacity += staff:GetCapacity()
			efficiency += staff:GetEfficiency()
			count += 1
		end
	end
	return capacity, if capacity > 0 then efficiency / math.max(1, count) else 0
end

function RestaurantService:_chooseRecipe(data)
	local available = {}
	for id in data.Recipes do
		if Recipes[id] then
			table.insert(available, Recipes[id])
		end
	end
	return available[math.random(1, #available)]
end

function RestaurantService:_runCustomer(session, customer)
	local data = self.Services.DataService:Get(session.Player)
	if not data then
		return
	end
	customer:SetState(CustomerAI.States.Walking)
	local entrance = session.Plot.Entrance.Position + Vector3.new(0, 2.5, 0)
	Pathfinding.Walk(customer.Model, entrance, 20)
	if not session.Active then
		return
	end

	customer:SetState(CustomerAI.States.Waiting)
	table.insert(session.Queue, customer)
	local seat
	while session.Active and not customer:IsOutOfPatience() do
		seat = self:_findSeat(session)
		if seat and session.Queue[1] == customer then
			table.remove(session.Queue, 1)
			session.ReservedSeats[seat:GetAttribute("FurnitureUid")] = customer
			break
		end
		task.wait(1)
	end
	if not seat then
		for index, queued in session.Queue do
			if queued == customer then
				table.remove(session.Queue, index)
				break
			end
		end
		customer:SetState(CustomerAI.States.Leaving)
		Pathfinding.Walk(customer.Model, session.Plot.CustomerSpawn.Position + Vector3.new(0, 2.5, 0), 15)
		self:_finishCustomer(session, customer)
		return
	end

	customer.Seat = seat
	customer:SetState(CustomerAI.States.Walking)
	Pathfinding.Walk(customer.Model, seat.PrimaryPart.Position + seat.PrimaryPart.CFrame.LookVector * 1.5, 25)
	customer:SetState(CustomerAI.States.Ordering)
	local waiterCapacity, waiterEfficiency = self:_staffStats(session, "Waiter")
	if waiterCapacity == 0 then
		task.wait(12)
	else
		while session.Active and session.ActiveWaiters >= waiterCapacity do
			task.wait(0.25)
		end
		session.ActiveWaiters += 1
		task.wait(math.max(1.5, 6 - waiterEfficiency / 25))
		session.ActiveWaiters -= 1
	end
	local recipe = self:_chooseRecipe(data)
	customer.Order = recipe.Id
	table.insert(session.OrderQueue, customer)
	customer:SetState(CustomerAI.States.Waiting)

	local chefCapacity, chefEfficiency = self:_staffStats(session, "Chef")
	while session.Active do
		local queuePosition = table.find(session.OrderQueue, customer)
		if queuePosition and queuePosition <= math.max(1, chefCapacity) then
			break
		end
		task.wait(0.5)
	end
	if not session.Active then
		return
	end
	if chefCapacity == 0 then
		task.wait(recipe.CookTime * 2)
	else
		task.wait(recipe.CookTime * math.clamp(1.25 - chefEfficiency / 160, 0.45, 1.1))
	end
	local completedIndex = table.find(session.OrderQueue, customer)
	if completedIndex then
		table.remove(session.OrderQueue, completedIndex)
	end

	customer:SetState(CustomerAI.States.Eating)
	task.wait(7 + math.random() * 4)
	local decoration = Economy.CalculateDecoration(data.Furniture, FurnitureCatalog)
	customer:UpdateHappiness(decoration, session.Cleanliness, waiterEfficiency + chefEfficiency)
	local payment, tip = Economy.CalculatePayment(recipe.BasePrice, customer.Happiness, decoration)
	data.Coins += payment + tip
	data.Stats.CustomersServed += 1
	data.Stats.OrdersCompleted += 1
	data.Stats.Revenue += payment + tip
	data.Stats.Profit += payment + tip
	data.Stats.TotalSatisfaction += customer.Happiness
	data.Stats.AverageSatisfaction = data.Stats.TotalSatisfaction / data.Stats.CustomersServed
	session.DailyRevenue += payment + tip
	data.Stats.BestDay = math.max(data.Stats.BestDay, session.DailyRevenue)
	Economy.AddXP(data, GameConfig.XPPerOrder)
	session.Cleanliness = math.max(0, session.Cleanliness - 5)
	seat:SetAttribute("Dirty", true)
	self.Services.DataService:MarkDirty(session.Player)
	self.Services.DataService:Push(session.Player)
	self.Services.AchievementService:Check(session.Player)
	self.Services.RemoteService:Get("RestaurantEvent"):FireClient(session.Player, "Payment", {
		Amount = payment + tip,
		Position = seat.PrimaryPart.Position,
		Happiness = math.floor(customer.Happiness),
	})

	customer:SetState(CustomerAI.States.Leaving)
	session.ReservedSeats[seat:GetAttribute("FurnitureUid")] = nil
	Pathfinding.Walk(customer.Model, session.Plot.CustomerSpawn.Position + Vector3.new(0, 2.5, 0), 20)
	self:_finishCustomer(session, customer)
end

function RestaurantService:_finishCustomer(session, customer)
	for index, candidate in session.Customers do
		if candidate == customer then
			table.remove(session.Customers, index)
			break
		end
	end
	self:_releaseCustomer(customer.Model)
end

function RestaurantService:_spawnLoop(session)
	while session.Active do
		local data = self.Services.DataService:Get(session.Player)
		if not data then
			break
		end
		local seats = 0
		for _, model in session.Plot.Furniture:GetChildren() do
			if model:GetAttribute("Functional") == "Seat" then
				seats += 1
			end
		end
		local decoration = Economy.CalculateDecoration(data.Furniture, FurnitureCatalog)
		local capacity = math.min(GameConfig.MaxCustomersPerPlot, math.max(2, seats * 2))
		if #session.Customers < capacity then
			local model = self:_acquireCustomer()
			model:PivotTo(session.Plot.CustomerSpawn.CFrame * CFrame.new(0, 2.5, 0))
			model.Parent = session.Plot.Actors
			local customer = CustomerAI.new(model, GameConfig.CustomerPatience)
			table.insert(session.Customers, customer)
			task.spawn(function()
				self:_runCustomer(session, customer)
			end)
		end
		local interval = math.clamp(GameConfig.BaseCustomerInterval - decoration / 100, 2.5, GameConfig.BaseCustomerInterval)
		task.wait(interval)
	end
end

function RestaurantService:_maintenanceLoop(session)
	while session.Active do
		local cleanerCapacity, cleanerEfficiency = self:_staffStats(session, "Cleaner")
		if cleanerCapacity > 0 then
			session.Cleanliness = math.min(100, session.Cleanliness + cleanerEfficiency / 25)
			for _, furniture in session.Plot.Furniture:GetChildren() do
				if furniture:GetAttribute("Dirty") then
					furniture:SetAttribute("Dirty", false)
					break
				end
			end
		end
		local data = self.Services.DataService:Get(session.Player)
		if data then
			local decoration = Economy.CalculateDecoration(data.Furniture, FurnitureCatalog)
			local allEfficiency = 0
			for _, staff in session.Staff do
				allEfficiency += staff:GetEfficiency()
			end
			for _, customer in session.Customers do
				customer:UpdateHappiness(decoration, session.Cleanliness, allEfficiency / math.max(1, #session.Staff))
			end
		end
		task.wait(2)
	end
end

function RestaurantService:RefreshStaff(player: Player)
	local session = self.Sessions[player]
	local data = self.Services.DataService:Get(player)
	if not session or not data then
		return
	end
	session.Staff = {}
	for _, actor in session.Plot.Actors:GetChildren() do
		if actor:GetAttribute("IsStaff") then
			actor:Destroy()
		end
	end
	for _, record in data.Staff do
		local model = createActor(record.Name, true)
		model:SetAttribute("IsStaff", true)
		model:SetAttribute("Role", record.Role)
		local offset
		if record.Role == "Chef" then
			offset = Vector3.new(-12 + math.random(-2, 2), 2.5, -8 + math.random(-2, 2))
		elseif record.Role == "Cleaner" then
			offset = Vector3.new(8 + math.random(-4, 4), 2.5, 8 + math.random(-4, 4))
		else
			offset = Vector3.new(math.random(-6, 6), 2.5, math.random(-4, 8))
		end
		model:PivotTo(session.Plot.PrimaryPart.CFrame * CFrame.new(offset))
		model.Parent = session.Plot.Actors
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromOffset(110, 30)
		tag.StudsOffset = Vector3.new(0, 3.2, 0)
		tag.AlwaysOnTop = true
		tag.Parent = model.Head
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundColor3 = Color3.fromRGB(41, 47, 54)
		text.BackgroundTransparency = 0.2
		text.TextColor3 = Color3.new(1, 1, 1)
		text.Text = record.Name .. " • " .. record.Role
		text.TextSize = 12
		text.Font = Enum.Font.GothamBold
		text.Parent = tag
		Instance.new("UICorner", text).CornerRadius = UDim.new(0, 8)
		table.insert(session.Staff, StaffAI.new(record, model))
	end
end

function RestaurantService:Release(player: Player)
	local session = self.Sessions[player]
	if not session then
		return
	end
	session.Active = false
	for _, customer in session.Customers do
		customer:Destroy()
	end
	self.Sessions[player] = nil
end

return RestaurantService
