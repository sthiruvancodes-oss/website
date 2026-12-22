--!nonstrict

local PathfindingService = game:GetService("PathfindingService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))

local BotService = {}

local folder: Folder? = nil
local running = false
local bots: { Model } = {}

local function colorFor(side: string): Color3
	if side == "Holder" then
		return Config.HolderColor
	end
	return Config.BreacherColor
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function limb(parent, name, size, cf, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = false
	p.CanCollide = name == "Torso" or name == "Head" or name == "HumanoidRootPart"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function BotService.create(name: string, side: string, spawnCf: CFrame, gunId: string): Model
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Bots"
		folder.Parent = Workspace
	end

	local model = Instance.new("Model")
	model.Name = name
	model.Parent = folder

	local color = colorFor(side)
	local skin = Color3.fromRGB(210, 186, 158)

	local root = limb(model, "HumanoidRootPart", Vector3.new(2, 2, 1), spawnCf, color)
	root.Transparency = 1
	root.CanCollide = true
	model.PrimaryPart = root

	local torso = limb(model, "Torso", Vector3.new(2, 2, 1), spawnCf, color)
	local head = limb(model, "Head", Vector3.new(1.15, 1.15, 1.15), spawnCf * CFrame.new(0, 1.55, 0), skin)
	local larm = limb(model, "Left Arm", Vector3.new(1, 2, 1), spawnCf * CFrame.new(-1.5, 0, 0), skin)
	local rarm = limb(model, "Right Arm", Vector3.new(1, 2, 1), spawnCf * CFrame.new(1.5, 0, 0), skin)
	local lleg = limb(model, "Left Leg", Vector3.new(1, 2, 1), spawnCf * CFrame.new(-0.5, -2, 0), Color3.fromRGB(36, 38, 44))
	local rleg = limb(model, "Right Leg", Vector3.new(1, 2, 1), spawnCf * CFrame.new(0.5, -2, 0), Color3.fromRGB(36, 38, 44))

	weld(root, torso)
	weld(root, head)
	weld(root, larm)
	weld(root, rarm)
	weld(root, lleg)
	weld(root, rleg)

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.MaxHealth = Config.MaxHealth
	hum.Health = Config.MaxHealth
	hum.WalkSpeed = 13
	hum.JumpPower = 40
	hum.HipHeight = 2
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = model

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(120, 18)
	tag.StudsOffset = Vector3.new(0, 2.4, 0)
	tag.AlwaysOnTop = false
	tag.Parent = head
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.Text = string.upper(side)
	label.Parent = tag

	CombatService.register(model, side, true, nil, gunId)
	table.insert(bots, model)
	return model
end

local function nearestEnemy(agent)
	local root = agent.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local best, bestDist
	for _, other in CombatService.each() do
		if other.alive and other.side ~= agent.side then
			local otherRoot = other.model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if otherRoot then
				local d = (otherRoot.Position - root.Position).Magnitude
				if not bestDist or d < bestDist then
					best = other
					bestDist = d
				end
			end
		end
	end
	return best, bestDist
end

local function hasLos(from: Vector3, to: Vector3, ignore: Model): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ignore }
	local result = Workspace:Raycast(from, (to - from), params)
	if not result then
		return true
	end
	local model = result.Instance:FindFirstAncestorOfClass("Model")
	return model ~= nil and model ~= ignore
end

local function walkToward(hum: Humanoid, root: BasePart, target: Vector3)
	local path = PathfindingService:CreatePath({
		AgentRadius = 1.6,
		AgentHeight = 5,
		AgentCanJump = true,
		WaypointSpacing = 6,
	})
	local ok = pcall(function()
		path:ComputeAsync(root.Position, target)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		hum:MoveTo(target)
		hum.MoveToFinished:Wait()
		return
	end
	for _, wp in path:GetWaypoints() do
		if not running or not hum.Parent then
			return
		end
		if wp.Action == Enum.PathWaypointAction.Jump then
			hum.Jump = true
		end
		hum:MoveTo(wp.Position)
		hum.MoveToFinished:Wait()
	end
end

local function thinkCombat(agent)
	while running and agent.alive and agent.model.Parent do
		local enemy = nearestEnemy(agent)
		if enemy then
			local head = agent.model:FindFirstChild("Head") :: BasePart?
			local eHead = enemy.model:FindFirstChild("Head") :: BasePart?
			if head and eHead then
				local dist = (eHead.Position - head.Position).Magnitude
				if dist < 140 and hasLos(head.Position, eHead.Position, agent.model) then
					CombatService.shoot(agent, head.Position, (eHead.Position - head.Position))
				end
			end
		end
		task.wait(0.22 + math.random() * 0.15)
	end
end

local function thinkMove(agent, index: number)
	local hum = agent.model:FindFirstChildOfClass("Humanoid")
	local root = agent.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root then
		return
	end

	local holdPoints = MapBuilder.positions("HoldPoint")
	local breachPoints = MapBuilder.positions("BreachPoint")
	local hold = holdPoints[((index - 1) % math.max(#holdPoints, 1)) + 1] or Vector3.new(-12, 15, -4)
	local route = breachPoints
	local step = 1

	while running and agent.alive and agent.model.Parent do
		local enemy, dist = nearestEnemy(agent)
		if enemy and dist and dist < 55 then
			local eRoot = enemy.model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if eRoot then
				hum:MoveTo(eRoot.Position)
				task.wait(0.6)
			end
		elseif agent.side == "Holder" then
			walkToward(hum, root, hold + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2)))
			task.wait(1.4)
		else
			local goal = route[step] or route[#route] or Vector3.new(0, 4, 0)
			walkToward(hum, root, goal)
			step = math.min(step + 1, math.max(#route, 1))
			task.wait(0.4)
		end
		task.wait(0.1)
	end
end

function BotService.start()
	running = true
	for i, model in bots do
		local agent = CombatService.get(model)
		if agent then
			task.spawn(thinkCombat, agent)
			task.spawn(thinkMove, agent, i)
		end
	end
end

function BotService.clear()
	running = false
	for _, model in bots do
		model:Destroy()
	end
	table.clear(bots)
	if folder then
		folder:ClearAllChildren()
	end
end

function BotService.list(): { Model }
	return bots
end

return BotService
