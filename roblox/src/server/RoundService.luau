--!nonstrict

local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local BotService = require(script.Parent:WaitForChild("BotService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))

local RoundService = {}

local mode = Config.DefaultMode
local roundIndex = 0
local started = false

local holderTeam: Team
local breacherTeam: Team

local function val(name: string)
	return Remotes.getState(name)
end

local function set(name: string, value)
	local inst = val(name)
	inst.Value = value
end

local function spawnCFrames(tag: string): { CFrame }
	local list = {}
	for _, pos in MapBuilder.positions(tag) do
		table.insert(list, MapBuilder.lookAtHouse(pos))
	end
	if #list == 0 then
		table.insert(list, CFrame.new(0, 6, 0))
	end
	return list
end

local function ensureTeams()
	if holderTeam and breacherTeam then
		return
	end
	for _, t in Teams:GetTeams() do
		t:Destroy()
	end
	holderTeam = Instance.new("Team")
	holderTeam.Name = "Holders"
	holderTeam.TeamColor = BrickColor.new("Teal")
	holderTeam.AutoAssignable = false
	holderTeam.Parent = Teams

	breacherTeam = Instance.new("Team")
	breacherTeam.Name = "Breachers"
	breacherTeam.TeamColor = BrickColor.new("CGA brown")
	breacherTeam.AutoAssignable = false
	breacherTeam.Parent = Teams
end

local function spawnPlayer(player: Player, side: string, cf: CFrame, gunId: string)
	player.Team = if side == "Holder" then holderTeam else breacherTeam
	player.Neutral = false
	local ok = pcall(function()
		player:LoadCharacter()
	end)
	if not ok then
		return
	end
	local char = player.Character or player.CharacterAdded:Wait()
	local root = char:WaitForChild("HumanoidRootPart", 5) :: BasePart
	if root then
		root.CFrame = cf + Vector3.new(0, 2, 0)
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.MaxHealth = Config.MaxHealth
		hum.Health = Config.MaxHealth
		hum.WalkSpeed = Config.WalkSpeed
		hum.Died:Once(function()
			local agent = CombatService.get(char)
			if agent then
				CombatService.markDead(agent)
			end
		end)
	end
	-- Hide default tools
	local pack = player:FindFirstChild("Backpack")
	if pack then
		pack:ClearAllChildren()
	end
	CombatService.register(char, side, false, player, gunId)

	local spawnName = if side == "Holder" then "UPPER FLOOR" else "BACK LANE"
	if (cf.Position - Vector3.new(-12, 0, -2)).Magnitude < 18 and side == "Holder" then
		spawnName = "UPPER FLOOR"
	elseif side == "Holder" and cf.Position.Y < 10 then
		spawnName = "KITCHEN"
	elseif side == "Breacher" and cf.Position.Z < -20 then
		spawnName = "FRONT WALK"
	elseif side == "Breacher" and cf.Position.X > 20 then
		spawnName = "DRIVEWAY"
	end
	player:SetAttribute("SpawnLabel", spawnName)
	player:SetAttribute("Objective", if side == "Holder" then "KEEP THE HOUSE" else "CLEAR THE HOUSE")
end

local function assignSides(players: { Player }): { [Player]: string }
	local assignment = {}
	local shuffled = table.clone(players)
	for i = #shuffled, 2, -1 do
		local j = math.random(1, i)
		shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
	end
	for i, player in shuffled do
		assignment[player] = if i % 2 == 1 then "Holder" else "Breacher"
	end
	-- Keep teams balanced if odd: extra player on Holders
	return assignment
end

local function fillBots(holdersNeeded: number, breachersNeeded: number)
	local holderSpawns = spawnCFrames("HolderSpawn")
	local breacherSpawns = spawnCFrames("BreacherSpawn")
	local guns = { "Ashwood", "Kestrel", "Hearth" }
	for i = 1, holdersNeeded do
		local cf = holderSpawns[((i - 1) % #holderSpawns) + 1]
		BotService.create(`Watch-{i}`, "Holder", cf, guns[((i - 1) % 3) + 1])
	end
	for i = 1, breachersNeeded do
		local cf = breacherSpawns[((i - 1) % #breacherSpawns) + 1]
		BotService.create(`Entry-{i}`, "Breacher", cf, guns[((i - 1) % 3) + 1])
	end
end

local function freezePlayers(on: boolean)
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = if on then 0 else Config.WalkSpeed
			hum.JumpPower = if on then 0 else 50
		end
	end
end

local function payout(winner: string)
	for _, player in Players:GetPlayers() do
		EconomyService.addCash(player, Config.PlayCash)
		if player:GetAttribute("Side") == winner then
			EconomyService.addCash(player, Config.WinCash)
		end
	end
end

local function beginLive()
	CombatService.clear()
	BotService.clear()
	ensureTeams()

	local players = Players:GetPlayers()
	local assignment = assignSides(players)
	local holderSpawns = spawnCFrames("HolderSpawn")
	local breacherSpawns = spawnCFrames("BreacherSpawn")
	local hIndex, bIndex = 1, 1
	local holders, breachers = 0, 0

	for _, player in players do
		local side = assignment[player] or "Holder"
		local gunId = EconomyService.getGun(player)
		if side == "Holder" then
			spawnPlayer(player, side, holderSpawns[((hIndex - 1) % #holderSpawns) + 1], gunId)
			hIndex += 1
			holders += 1
		else
			spawnPlayer(player, side, breacherSpawns[((bIndex - 1) % #breacherSpawns) + 1], gunId)
			bIndex += 1
			breachers += 1
		end
	end

	if mode == "Bots" then
		fillBots(math.max(Config.TeamSize - holders, 0), math.max(Config.TeamSize - breachers, 0))
	end

	set("HolderAlive", CombatService.aliveOn("Holder"))
	set("BreacherAlive", CombatService.aliveOn("Breacher"))

	Remotes.event("RoundEvent"):FireAllClients({
		kind = "Callout",
		round = roundIndex,
	})

	freezePlayers(true)
	for t = Config.CountdownSeconds, 1, -1 do
		set("TimeLeft", t)
		task.wait(1)
	end
	freezePlayers(false)
	BotService.start()
end

local function winnerOf(): string?
	local h = CombatService.aliveOn("Holder")
	local b = CombatService.aliveOn("Breacher")
	set("HolderAlive", h)
	set("BreacherAlive", b)
	if h <= 0 and b <= 0 then
		return "Draw"
	end
	if h <= 0 then
		return "Breacher"
	end
	if b <= 0 then
		return "Holder"
	end
	return nil
end

function RoundService.setMode(newMode: string)
	if newMode == "PvP" or newMode == "Bots" then
		mode = newMode
		set("Mode", mode)
	end
end

function RoundService.start()
	if started then
		return
	end
	started = true
	Players.CharacterAutoLoads = false
	ensureTeams()
	set("Mode", mode)

	CombatService.onKilled(function(attacker, _victim)
		if attacker.player then
			EconomyService.addCash(attacker.player, Config.KillCash)
		end
		set("HolderAlive", CombatService.aliveOn("Holder"))
		set("BreacherAlive", CombatService.aliveOn("Breacher"))
	end)

	Remotes.event("SetMode").OnServerEvent:Connect(function(_player, newMode)
		if typeof(newMode) == "string" then
			RoundService.setMode(newMode)
		end
	end)

	task.spawn(function()
		while true do
			roundIndex += 1
			set("Round", roundIndex)
			set("Winner", "")
			set("Phase", "Intermission")
			set("Message", "ARMORY · NEXT ROUND")
			for t = Config.IntermissionSeconds, 1, -1 do
				set("TimeLeft", t)
				task.wait(1)
			end

			set("Phase", "Countdown")
			set("Message", "GET READY")
			beginLive()

			set("Phase", "Live")
			set("Message", "")
			local remaining = Config.RoundSeconds
			local winner: string? = nil
			while remaining > 0 do
				set("TimeLeft", remaining)
				winner = winnerOf()
				if winner then
					break
				end
				task.wait(1)
				remaining -= 1
			end
			if not winner then
				winner = "Holder" -- time expired: house held
			end

			set("Phase", "Ended")
			set("Winner", winner)
			set("TimeLeft", 0)
			if winner == "Holder" then
				set("Message", "HOUSE HELD")
			elseif winner == "Breacher" then
				set("Message", "HOUSE CLEARED")
			else
				set("Message", "NO ONE LEFT")
			end
			payout(winner)
			Remotes.event("RoundEvent"):FireAllClients({
				kind = "Ended",
				winner = winner,
				round = roundIndex,
			})
			task.wait(Config.EndSeconds)
			BotService.clear()
			for _, player in Players:GetPlayers() do
				if player.Character then
					player.Character:Destroy()
				end
			end
			CombatService.clear()
		end
	end)
end

-- Fix the typo above - I accidentally left " mar" in the file. Let me not write that.
return RoundService
