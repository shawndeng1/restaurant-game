--!strict

local Controllers = {}
for _, module in script.Parent.Controllers:GetChildren() do
	if module:IsA("ModuleScript") then
		Controllers[module.Name] = require(module)
	end
end

local order = { "DataController", "CameraController", "BuildController", "UIController" }
for _, name in order do
	Controllers[name]:Init(Controllers)
end
for _, name in order do
	Controllers[name]:Start()
end
