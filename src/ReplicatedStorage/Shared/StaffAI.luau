--!strict

local StaffAI = {}
StaffAI.__index = StaffAI

function StaffAI.new(record, model: Model?)
	return setmetatable({
		Uid = record.Uid,
		Role = record.Role,
		Name = record.Name,
		Level = record.Level,
		Model = model,
		Busy = false,
	}, StaffAI)
end

function StaffAI:GetSpeed(): number
	return 12 + self.Level * 1.5
end

function StaffAI:GetEfficiency(): number
	return math.min(100, 40 + self.Level * 10)
end

function StaffAI:GetCapacity(): number
	return 1 + math.floor(self.Level / 3)
end

return StaffAI
