--!strict

local RateLimiter = {}
RateLimiter.__index = RateLimiter

function RateLimiter.new(limitPerSecond: number)
	return setmetatable({ _limit = limitPerSecond, _buckets = {} }, RateLimiter)
end

function RateLimiter:Allow(userId: number): boolean
	local now = os.clock()
	local bucket = self._buckets[userId]
	if not bucket or now - bucket.started >= 1 then
		self._buckets[userId] = { started = now, count = 1 }
		return true
	end
	if bucket.count >= self._limit then
		return false
	end
	bucket.count += 1
	return true
end

function RateLimiter:Remove(userId: number)
	self._buckets[userId] = nil
end

return RateLimiter
