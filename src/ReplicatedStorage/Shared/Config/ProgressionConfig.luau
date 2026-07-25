--!strict

local Progression = {}

function Progression.XPForLevel(level: number): number
	return math.floor(100 * level ^ 1.45)
end

function Progression.StaffUpgradeCost(level: number): number
	return math.floor(250 * 1.8 ^ (level - 1))
end

function Progression.ExpansionCost(level: number): number
	return math.floor(2000 * 2.2 ^ level)
end

return Progression
