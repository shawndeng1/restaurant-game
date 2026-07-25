--!strict

local PathfindingService = game:GetService("PathfindingService")

local Pathfinding = {}

function Pathfinding.Walk(model: Model, destination: Vector3, timeout: number?): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		return false
	end
	local path = PathfindingService:CreatePath({
		AgentRadius = 1.5,
		AgentHeight = 5,
		AgentCanJump = false,
		WaypointSpacing = 5,
		Costs = { Furniture = math.huge },
	})
	local ok = pcall(function()
		path:ComputeAsync(root.Position, destination)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		humanoid:MoveTo(destination)
		return humanoid.MoveToFinished:Wait()
	end
	local started = os.clock()
	for _, waypoint in path:GetWaypoints() do
		if timeout and os.clock() - started > timeout then
			return false
		end
		humanoid:MoveTo(waypoint.Position)
		if not humanoid.MoveToFinished:Wait() then
			return false
		end
	end
	return true
end

return Pathfinding
