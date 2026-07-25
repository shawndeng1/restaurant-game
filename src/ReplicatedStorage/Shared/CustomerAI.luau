--!strict

local Signal = require(script.Parent.Util.Signal)

local CustomerAI = {}
CustomerAI.__index = CustomerAI

CustomerAI.States = table.freeze({
	Idle = "Idle",
	Walking = "Walking",
	Waiting = "Waiting",
	Ordering = "Ordering",
	Eating = "Eating",
	Leaving = "Leaving",
})

function CustomerAI.new(model: Model, patience: number)
	return setmetatable({
		Model = model,
		State = CustomerAI.States.Idle,
		Happiness = 100,
		Patience = patience,
		Seat = nil,
		Order = nil,
		StateChanged = Signal.new(),
		_createdAt = os.clock(),
		_waitStarted = os.clock(),
		_destroyed = false,
	}, CustomerAI)
end

function CustomerAI:SetState(nextState: string)
	if self._destroyed or self.State == nextState then
		return
	end
	local previous = self.State
	self.State = nextState
	self._waitStarted = os.clock()
	self.Model:SetAttribute("State", nextState)
	self.StateChanged:Fire(previous, nextState)
end

function CustomerAI:UpdateHappiness(decoration: number, cleanliness: number, staffEfficiency: number)
	local waited = os.clock() - self._waitStarted
	local waitingPenalty = if self.State == CustomerAI.States.Waiting then waited * 0.35 else waited * 0.08
	local environmentBonus = math.min(15, decoration / 20) + cleanliness * 0.08 + staffEfficiency * 0.05
	self.Happiness = math.clamp(100 - waitingPenalty + environmentBonus, 0, 100)
	self.Model:SetAttribute("Happiness", math.floor(self.Happiness))
end

function CustomerAI:IsOutOfPatience(): boolean
	return self.Happiness <= 15 or os.clock() - self._createdAt > self.Patience * 3
end

function CustomerAI:Destroy()
	self._destroyed = true
	self.StateChanged:Destroy()
	if self.Model.Parent then
		self.Model:Destroy()
	end
end

return CustomerAI
