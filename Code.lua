local RunService = game:GetService("RunService")

local AIManager = {}
AIManager.__index = AIManager

AIManager.AIs = {}
local GRID_SIZE = 25
local grid = {}

AIManager.TargetAssignments = {} -- [player] = {npc1, npc2, ...}

function AIManager:AssignTarget(npc, target)
	self.TargetAssignments[target] = self.TargetAssignments[target] or {}

	local assigned = self.TargetAssignments[target]

	if not table.find(assigned, npc) then
		table.insert(assigned, npc)
	end
end

function AIManager:RemoveTarget(npc, target)
	if self.TargetAssignments[target] then
		for i,v in ipairs(self.TargetAssignments[target]) do
			if v == npc then
				table.remove(self.TargetAssignments[target], i)
				break
			end
		end
		if #self.TargetAssignments[target] == 0 then
			self.TargetAssignments[target] = nil
		end
	end
end

function AIManager:ClearTarget(target)
	if self.TargetAssignments[target] then
		for _, npc in ipairs(self.TargetAssignments[target]) do
			AIManager:RemoveTarget(npc, target)
		end
		self.TargetAssignments[target] = nil
	end
end

function AIManager:GetAssignedCount(target)
	if self.TargetAssignments[target] then
		return #self.TargetAssignments[target]
	end
	return 0
end

local function getGridCoords(position)
	return math.floor(position.X / GRID_SIZE), math.floor(position.Z / GRID_SIZE)
end

local function addToGrid(entity)
	local x, z = getGridCoords(entity.Position)
	grid[x] = grid[x] or {}
	grid[x][z] = grid[x][z] or {entities = {}}
	table.insert(grid[x][z].entities, entity)
end

local function removeFromGrid(entity)
	local x, z = getGridCoords(entity.Position)
	if grid[x] and grid[x][z] then
		for i, v in ipairs(grid[x][z].entities) do
			if v == entity then table.remove(grid[x][z].entities, i) break end
		end
	end
end

function AIManager:UpdateGrid()
	grid = {}
	for _, v in pairs(workspace.AI:GetChildren()) do
		if v:FindFirstChild("HumanoidRootPart") and v:FindFirstChild("Humanoid") then
			addToGrid(v.HumanoidRootPart)
		end
	end
	for _, plr in pairs(game.Players:GetPlayers()) do
		if plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			addToGrid(plr.Character.HumanoidRootPart)
		end
	end
end

function AIManager:GetNearbyEntities(position, radius)
	local nearby = {}
	local minX = math.floor((position.X - radius) / GRID_SIZE)
	local maxX = math.floor((position.X + radius) / GRID_SIZE)
	local minZ = math.floor((position.Z - radius) / GRID_SIZE)
	local maxZ = math.floor((position.Z + radius) / GRID_SIZE)

	for x = minX, maxX do
		for z = minZ, maxZ do
			if grid[x] and grid[x][z] then
				for _, entity in ipairs(grid[x][z].entities) do
					if (entity.Position - position).Magnitude <= radius then
						table.insert(nearby, entity.Parent or entity)
					end
				end
			end
		end
	end
	return nearby
end

function AIManager:CheckNewAIs()
	local AIHandler = game:GetService("ServerScriptService"):WaitForChild("Modules"):WaitForChild("AIHandler")
	for _, v in pairs(workspace.AI:GetChildren()) do
		if v and v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") 
			and v:GetAttribute("Init") == false and v:GetAttribute("AI") ~= nil 
			and AIHandler:FindFirstChild(v:GetAttribute("AI")) then
			v:SetAttribute("Init", true)
			local aiModule = require(AIHandler:FindFirstChild(v:GetAttribute("AI")))
			local AI = aiModule.new(v)
			table.insert(self.AIs, AI)
		end
	end
end

function AIManager:Cleanup()
	for i = #self.AIs, 1, -1 do
		if self.AIs[i].dead then
			table.remove(self.AIs, i)
		end
	end
end

return AIManager
