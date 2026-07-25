--!strict

local Progression = require(script.Parent.Config.ProgressionConfig)

local Economy = {}

function Economy.CalculateDecoration(furniture, catalog): number
	local total = 0
	for _, record in furniture do
		local definition = catalog[record.ItemId]
		if definition then
			total += definition.Beauty + definition.Comfort * 0.5 + definition.Luxury * 1.5
		end
	end
	return math.floor(total)
end

function Economy.CalculatePayment(basePrice: number, happiness: number, luxury: number): (number, number)
	local satisfactionMultiplier = 0.65 + math.clamp(happiness, 0, 100) / 200
	local payment = math.max(1, math.floor(basePrice * satisfactionMultiplier * (1 + luxury / 500)))
	local tip = if happiness >= 80 then math.floor(payment * ((happiness - 70) / 100)) else 0
	return payment, tip
end

function Economy.AddXP(data, amount: number): boolean
	data.XP += amount
	local leveled = false
	while data.XP >= Progression.XPForLevel(data.Level) do
		data.XP -= Progression.XPForLevel(data.Level)
		data.Level += 1
		leveled = true
	end
	return leveled
end

return Economy
