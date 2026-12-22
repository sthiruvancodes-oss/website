--!nonstrict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Guns = require(Shared:WaitForChild("Guns"))

local CombatService = {}

export type Agent = {
	model: Model,
	side: string,
	isBot: boolean,
	player: Player?,
	gunId: string,
	lastShot: number,
	mag: number,
	reserve: number,
	reloading: boolean,
	alive: boolean,
}

local agents: { [Model]: Agent } = {}
local onKilled: ((Agent, Agent) -> ())? = nil
local hitRemote: RemoteEvent? = nil

local function rayParams(ignore: { Instance }): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true
	return params
end

function CombatService.setHitRemote(remote: RemoteEvent)
	hitRemote = remote
end

function CombatService.onKilled(fn: (Agent, Agent) -> ())
	onKilled = fn
end

function CombatService.register(model: Model, side: string, isBot: boolean, player: Player?, gunId: string)
	local def = Guns.get(gunId)
	agents[model] = {
		model = model,
		side = side,
		isBot = isBot,
		player = player,
		gunId = def.id,
		lastShot = 0,
		mag = def.magSize,
		reserve = def.reserve,
		reloading = false,
		alive = true,
	}
	model:SetAttribute("Side", side)
	model:SetAttribute("GunId", def.id)
	model:SetAttribute("Mag", def.magSize)
	model:SetAttribute("Reserve", def.reserve)
	if player then
		player:SetAttribute("Side", side)
		player:SetAttribute("Alive", true)
		player:SetAttribute("GunId", def.id)
		player:SetAttribute("Mag", def.magSize)
		player:SetAttribute("Reserve", def.reserve)
	end
end

function CombatService.get(model: Model): Agent?
	return agents[model]
end

function CombatService.aliveOn(side: string): number
	local n = 0
	for _, agent in agents do
		if agent.alive and agent.side == side then
			n += 1
		end
	end
	return n
end

function CombatService.each(): { Agent }
	local list = {}
	for _, agent in agents do
		table.insert(list, agent)
	end
	return list
end

function CombatService.clear()
	table.clear(agents)
end

function CombatService.markDead(agent: Agent)
	if not agent.alive then
		return
	end
	agent.alive = false
	if agent.player then
		agent.player:SetAttribute("Alive", false)
	end
	local hum = agent.model:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum.Health = 0
	end
end

function CombatService.equip(model: Model, gunId: string)
	local agent = agents[model]
	if not agent or not agent.alive then
		return
	end
	local def = Guns.get(gunId)
	agent.gunId = def.id
	agent.mag = def.magSize
	agent.reserve = def.reserve
	agent.reloading = false
	model:SetAttribute("GunId", def.id)
	model:SetAttribute("Mag", def.magSize)
	model:SetAttribute("Reserve", def.reserve)
	if agent.player then
		agent.player:SetAttribute("GunId", def.id)
		agent.player:SetAttribute("Mag", def.magSize)
		agent.player:SetAttribute("Reserve", def.reserve)
	end
end

function CombatService.reload(agent: Agent)
	if not agent.alive or agent.reloading then
		return
	end
	local def = Guns.get(agent.gunId)
	if agent.mag >= def.magSize or agent.reserve <= 0 then
		return
	end
	agent.reloading = true
	task.delay(def.reload, function()
		if not agent.alive then
			return
		end
		local need = def.magSize - agent.mag
		local take = math.min(need, agent.reserve)
		agent.mag += take
		agent.reserve -= take
		agent.reloading = false
		agent.model:SetAttribute("Mag", agent.mag)
		agent.model:SetAttribute("Reserve", agent.reserve)
		if agent.player then
			agent.player:SetAttribute("Mag", agent.mag)
			agent.player:SetAttribute("Reserve", agent.reserve)
		end
	end)
end

local function findAgentFromPart(hit: BasePart): (Agent?, BasePart?)
	local current: Instance? = hit
	while current and current ~= workspace do
		if current:IsA("Model") and agents[current] then
			return agents[current], hit
		end
		current = current.Parent
	end
	return nil, nil
end

function CombatService.shoot(agent: Agent, origin: Vector3, direction: Vector3)
	if not agent.alive or agent.reloading then
		return
	end
	local def = Guns.get(agent.gunId)
	local now = os.clock()
	local interval = 60 / def.rpm
	if now - agent.lastShot < interval * 0.85 then
		return
	end
	if agent.mag <= 0 then
		CombatService.reload(agent)
		return
	end
	agent.lastShot = now
	agent.mag -= 1
	agent.model:SetAttribute("Mag", agent.mag)
	if agent.player then
		agent.player:SetAttribute("Mag", agent.mag)
	end

	direction = direction.Unit
	local ignore = { agent.model }
	local params = rayParams(ignore)

	for _ = 1, def.pellets do
		local spread = def.spread
		local dir = (
			direction
			+ Vector3.new(
				(math.random() - 0.5) * 2 * spread,
				(math.random() - 0.5) * 2 * spread,
				(math.random() - 0.5) * 2 * spread
			)
		).Unit
		local result = workspace:Raycast(origin, dir * Config.MaxShotDistance, params)
		if result and result.Instance then
			local victim, hitPart = findAgentFromPart(result.Instance)
			if victim and victim.alive and victim.side ~= agent.side then
				local hum = victim.model:FindFirstChildOfClass("Humanoid")
				if hum then
					local dmg = def.damage
					if hitPart and hitPart.Name == "Head" then
						dmg = math.floor(dmg * Config.HeadshotMultiplier)
					end
					hum:TakeDamage(dmg)
					if agent.player and hitRemote then
						hitRemote:FireClient(agent.player, result.Position, hitPart and hitPart.Name == "Head")
					end
					if hum.Health <= 0 then
						CombatService.markDead(victim)
						if onKilled then
							onKilled(agent, victim)
						end
					end
				end
			end
		end
	end
end

function CombatService.bindPlayerFire(fireRemote: RemoteEvent, reloadRemote: RemoteEvent)
	fireRemote.OnServerEvent:Connect(function(player, origin, direction)
		if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
			return
		end
		local char = player.Character
		if not char then
			return
		end
		local agent = agents[char]
		if not agent then
			return
		end
		local head = char:FindFirstChild("Head") :: BasePart?
		if head then
			local delta = (origin - head.Position).Magnitude
			if delta > 14 then
				origin = head.Position
			end
		end
		CombatService.shoot(agent, origin, direction)
	end)

	reloadRemote.OnServerEvent:Connect(function(player)
		local char = player.Character
		if not char then
			return
		end
		local agent = agents[char]
		if agent then
			CombatService.reload(agent)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		if player.Character and agents[player.Character] then
			agents[player.Character] = nil
		end
	end)
end

return CombatService
