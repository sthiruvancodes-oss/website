--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cars = require(ReplicatedStorage.Shared.Cars)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)

local CarFactory = require(script.Parent.CarFactory)
local World = require(script.Parent.World)

type Stall = World.Stall
type Garage = World.Garage
type Bay = World.Bay

export type PlayerState = {
	cash: number,
	baysUnlocked: number,
	door: string,
	garageIndex: number,
	index: { [string]: boolean },
	liveries: { [string]: boolean },
	shownHint: boolean,
}

local GameService = {}

local rng = Random.new()
local stalls: { Stall } = {}
local garages: { Garage } = {}
local states: { [number]: PlayerState } = {}
local remotes: Folder
local hudSync: RemoteEvent
local banner: RemoteEvent
local nextGarage = 1
local stealBusy: { [number]: boolean } = {}

local function remote(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name)
	if r and r:IsA("RemoteEvent") then
		return r
	end
	local ev = Instance.new("RemoteEvent")
	ev.Name = name
	ev.Parent = remotes
	return ev
end

local function snapshot(player: Player): { [string]: any }
	local st = states[player.UserId]
	local g = garages[st.garageIndex]
	local cars = {}
	if g then
		for i = 1, st.baysUnlocked do
			local bay = g.bays[i]
			local rec = { empty = true, index = i }
			if bay.car then
				rec.empty = false
				rec.carId = bay.car:GetAttribute("CarId")
				rec.rarity = bay.car:GetAttribute("Rarity")
				rec.name = Cars.displayName(rec.carId)
				rec.income = Cars.income(rec.carId, rec.rarity)
			end
			table.insert(cars, rec)
		end
	end
	local income = 0
	for _, row in cars do
		if not row.empty then
			income += row.income
		end
	end
	return {
		kind = "full",
		cash = st.cash,
		income = income,
		door = st.door,
		bays = st.baysUnlocked,
		maxBays = Config.maxBays,
		extraBayPrice = Config.extraBayPrice,
		giftPrice = Config.giftPrice,
		garageIndex = st.garageIndex,
		cars = cars,
		liveries = Config.liveries,
		ownedLiveries = st.liveries,
	}
end

local function sync(player: Player)
	if hudSync then
		hudSync:FireClient(player, snapshot(player))
	end
end

local function shout(player: Player, kind: string, title: string, subtitle: string, rarity: string?)
	banner:FireClient(player, {
		kind = kind,
		title = title,
		subtitle = subtitle,
		rarity = rarity or "Lot",
	})
end

local function incomeOf(player: Player): number
	local st = states[player.UserId]
	if not st then
		return 0
	end
	local g = garages[st.garageIndex]
	local sum = 0
	if g then
		for i = 1, st.baysUnlocked do
			local car = g.bays[i].car
			if car then
				sum += Cars.income(car:GetAttribute("CarId") :: string, car:GetAttribute("Rarity") :: string)
			end
		end
	end
	return sum
end

local function firstEmptyBay(garage: Garage, unlocked: number): Bay?
	for i = 1, unlocked do
		if garage.bays[i].car == nil then
			return garage.bays[i]
		end
	end
	return nil
end

local function findBayOf(garage: Garage, model: Model): Bay?
	for _, bay in garage.bays do
		if bay.car == model then
			return bay
		end
	end
	return nil
end

local function ownerOfGarage(model: Model): Player?
	local id = model:GetAttribute("OwnerUserId")
	if typeof(id) == "number" and id > 0 then
		return Players:GetPlayerByUserId(id)
	end
	return nil
end

local function canRaid(thief: Player, garage: Garage): boolean
	if garage.ownerUserId == 0 or garage.ownerUserId == thief.UserId then
		return true
	end
	if garage.doorState == "Open" then
		return true
	end
	if garage.doorState == "Locked" then
		return false
	end
	local owner = Players:GetPlayerByUserId(garage.ownerUserId)
	if not owner then
		return true
	end
	local ok, friends = pcall(function()
		return thief:IsFriendsWith(owner.UserId)
	end)
	return ok and friends == true
end

local function spawnOnStall(stall: Stall)
	if stall.occupied and stall.occupied.Parent then
		return
	end
	local carId = Cars.rollCarId(rng)
	local rarity = Cars.rollRarity(rng)
	local uid = HttpService:GenerateGUID(false)
	local model = CarFactory.build(carId, rarity, uid, stall.cframe)
	stall.occupied = model
	model:SetAttribute("StallIndex", stall.index)
	model:SetAttribute("State", "Lot")
	CarFactory.setAnchored(model, true)
	GameService.bindSteal(model)
end

function GameService.bindSteal(model: Model)
	if model:GetAttribute("StealBound") then
		return
	end
	model:SetAttribute("StealBound", true)
	local prompt = model:FindFirstChild("StealPrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Triggered:Connect(function(player)
			GameService.trySteal(player, model)
		end)
	end
	local hit = model:FindFirstChild("StealHitbox")
	if hit and hit:IsA("BasePart") then
		hit.Touched:Connect(function(part)
			local character = part.Parent
			if not character then
				return
			end
			local player = Players:GetPlayerFromCharacter(character)
			if player then
				GameService.trySteal(player, model)
			end
		end)
		local existing = hit:FindFirstChildOfClass("ClickDetector")
		local click: ClickDetector
		if existing and existing:IsA("ClickDetector") then
			click = existing
		else
			click = Instance.new("ClickDetector")
			click.MaxActivationDistance = 22
			click.Parent = hit
		end
		click.MouseClick:Connect(function(player)
			GameService.trySteal(player, model)
		end)
	end
end

local function findCarByUid(uid: string): Model?
	local folder = workspace:FindFirstChild("HotLotWorld")
	if not folder then
		return nil
	end
	local cars = folder:FindFirstChild("Cars")
	if not cars then
		return nil
	end
	for _, inst in cars:GetChildren() do
		if inst:IsA("Model") and inst:GetAttribute("Uid") == uid then
			return inst
		end
	end
	return nil
end

local function fillLot()
	for _, stall in stalls do
		if stall.occupied == nil or stall.occupied.Parent == nil then
			stall.occupied = nil
			spawnOnStall(stall)
		end
	end
end

local function parkInBay(model: Model, bay: Bay, garage: Garage, player: Player)
	local seat = model:FindFirstChild("DriveSeat")
	if seat and seat:IsA("VehicleSeat") and seat.Occupant then
		seat.Occupant.Sit = false
	end
	CarFactory.setAnchored(model, true)
	model:PivotTo(bay.cframe * CFrame.new(0, 0.8, 0))
	bay.car = model
	model:SetAttribute("State", "Stashed")
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("GarageIndex", garage.index)
	local prompt = model:FindFirstChild("StealPrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = true
		prompt.ObjectText = Cars.displayName(model:GetAttribute("CarId") :: string)
			.. "  ·  "
			.. string.upper(model:GetAttribute("Rarity") :: string)
	end
	CarFactory.refreshBillboard(model)
end

function GameService.trySteal(player: Player, model: Model)
	if stealBusy[player.UserId] then
		return
	end
	local char = player.Character
	if not char then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local seat = model:FindFirstChild("DriveSeat")
	if not (hum and seat and seat:IsA("VehicleSeat")) then
		return
	end
	if seat.Occupant == hum then
		return
	end
	if seat.Occupant ~= nil then
		return
	end

	local state = model:GetAttribute("State")
	if state == "Driven" then
		return
	end
	if state == "Stashed" then
		local gi = model:GetAttribute("GarageIndex")
		local g = if typeof(gi) == "number" then garages[gi] else nil
		if g and not canRaid(player, g) then
			shout(player, "warn", "LOCKED", "This garage is shut.", "Lot")
			return
		end
	end

	stealBusy[player.UserId] = true
	local rarity = model:GetAttribute("Rarity") :: string

	task.spawn(function()
		if hum.Sit then
			hum.Sit = false
			task.wait(0.08)
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			hrp.CFrame = seat.CFrame * CFrame.new(0, 3, 0)
		end
		seat.Disabled = false
		CarFactory.setAnchored(model, true)
		pcall(function()
			seat:Sit(hum)
		end)
		task.wait(0.1)
		if seat.Occupant ~= hum then
			pcall(function()
				seat:Sit(hum)
			end)
			task.wait(0.1)
		end
		if seat.Occupant ~= hum then
			stealBusy[player.UserId] = nil
			return
		end

		if state == "Stashed" then
			local gi = model:GetAttribute("GarageIndex")
			local g = if typeof(gi) == "number" then garages[gi] else nil
			if g then
				local bay = findBayOf(g, model)
				if bay then
					bay.car = nil
				end
				local owner = ownerOfGarage(model)
				if owner and owner ~= player then
					shout(owner, "warn", "STOLEN", player.DisplayName .. " took your " .. Cars.displayName(model:GetAttribute("CarId") :: string), model:GetAttribute("Rarity") :: string)
					sync(owner)
				end
			end
		elseif state == "Lot" then
			local si = model:GetAttribute("StallIndex")
			if typeof(si) == "number" and stalls[si] then
				stalls[si].occupied = nil
				task.delay(Config.lotRespawn, function()
					if stalls[si] and (stalls[si].occupied == nil or stalls[si].occupied.Parent == nil) then
						spawnOnStall(stalls[si])
					end
				end)
			end
		end

		model:SetAttribute("State", "Driven")
		model:SetAttribute("DriverUserId", player.UserId)
		local prompt = model:FindFirstChild("StealPrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Enabled = false
		end
		CarFactory.setAnchored(model, false)
		CarFactory.setOwner(model, player)
		stealBusy[player.UserId] = nil
		shout(
			player,
			"steal",
			"STEAL",
			Cars.displayName(model:GetAttribute("CarId") :: string) .. "  ·  " .. string.upper(rarity),
			rarity
		)
		task.wait(0.5)
		if player.Parent then
			shout(player, "drive", "DRIVE!", "WASD / stick. Stash on your neon pad.", rarity)
		end
	end)
end

local function tryStash(player: Player, model: Model)
	local st = states[player.UserId]
	if not st then
		return
	end
	local garage = garages[st.garageIndex]
	if not garage then
		return
	end
	if model:GetAttribute("State") ~= "Driven" then
		return
	end
	if model:GetAttribute("DriverUserId") ~= player.UserId then
		return
	end
	local bay = firstEmptyBay(garage, st.baysUnlocked)
	if not bay then
		shout(player, "warn", "GARAGE FULL", "Buy an extra bay in the shop", "Lot")
		return
	end
	parkInBay(model, bay, garage, player)
	local carId = model:GetAttribute("CarId") :: string
	local rarity = model:GetAttribute("Rarity") :: string
	local key = carId .. ":" .. rarity
	if not st.index[key] then
		st.index[key] = true
		st.cash += Config.indexBonus
		shout(player, "index", "INDEX", "First " .. rarity .. " " .. Cars.displayName(carId) .. "  +" .. Format.cash(Config.indexBonus), rarity)
	end
	shout(player, "stash", "STASHED", Cars.displayName(carId) .. "  " .. Format.income(Cars.income(carId, rarity)), rarity)
	sync(player)
end

local function hookPad(garage: Garage)
	garage.pad.Touched:Connect(function(hit)
		local model = hit:FindFirstAncestorOfClass("Model")
		if not model or not model:GetAttribute("CarId") then
			return
		end
		local seat = model:FindFirstChild("DriveSeat")
		if not (seat and seat:IsA("VehicleSeat") and seat.Occupant) then
			return
		end
		local occupant = seat.Occupant
		local player = Players:GetPlayerFromCharacter(occupant.Parent)
		if not player then
			return
		end
		local st = states[player.UserId]
		if not st or st.garageIndex ~= garage.index then
			return
		end
		tryStash(player, model)
	end)
end

local function assignGarage(player: Player): Garage
	local g = garages[nextGarage]
	nextGarage = (nextGarage % #garages) + 1
	g.ownerUserId = player.UserId
	World.setDoor(g, "Open")
	return g
end

local function teleportToLot(player: Player)
	local char = player.Character
	if not char then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		-- On the lot, looking at the cars. Garage is for stash, not spawn.
		hrp.CFrame = CFrame.lookAt(Vector3.new(0, 6, 22), Vector3.new(0, 3, 0))
	end
end

function GameService.onPlayer(player: Player)
	local garage = assignGarage(player)
	states[player.UserId] = {
		cash = Config.startingCash,
		baysUnlocked = Config.startingBays,
		door = "Open",
		garageIndex = garage.index,
		index = {},
		liveries = {},
		shownHint = false,
	}
	World.setDoor(garage, "Open")
	player.CharacterAdded:Connect(function()
		task.wait(0.15)
		teleportToLot(player)
		if not states[player.UserId].shownHint then
			states[player.UserId].shownHint = true
			shout(player, "intro", "HOT LOT", "Walk into a car. Drive it to your glowing pad.", "Hot")
		end
		sync(player)
	end)
	if player.Character then
		teleportToLot(player)
	end
	sync(player)
end

function GameService.onLeave(player: Player)
	local st = states[player.UserId]
	if st then
		local g = garages[st.garageIndex]
		if g and g.ownerUserId == player.UserId then
			for _, bay in g.bays do
				if bay.car then
					bay.car:Destroy()
					bay.car = nil
				end
			end
			g.ownerUserId = 0
			World.setDoor(g, "Open")
		end
	end
	states[player.UserId] = nil
end

function GameService.start(builtStalls: { Stall }, builtGarages: { Garage })
	stalls = builtStalls
	garages = builtGarages

	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
	hudSync = remote("HudSync")
	banner = remote("Banner")
	local toggleDoor = remote("ToggleDoor")
	local buyLivery = remote("BuyLivery")
	local buyBay = remote("BuyBay")
	local giftCar = remote("GiftCar")
	remote("RequestHud")
	local requestSteal = remote("RequestSteal")

	for _, g in garages do
		hookPad(g)
	end
	fillLot()

	Players.PlayerAdded:Connect(GameService.onPlayer)
	Players.PlayerRemoving:Connect(GameService.onLeave)
	for _, p in Players:GetPlayers() do
		GameService.onPlayer(p)
	end

	toggleDoor.OnServerEvent:Connect(function(player)
		local st = states[player.UserId]
		if not st then
			return
		end
		if st.door == "Open" then
			st.door = "Friends"
		elseif st.door == "Friends" then
			st.door = "Locked"
		else
			st.door = "Open"
		end
		local g = garages[st.garageIndex]
		if g then
			World.setDoor(g, st.door)
		end
		shout(player, "door", string.upper(st.door), "Lock is always free.", st.door == "Locked" and "Hot" or "Clean")
		sync(player)
	end)

	buyLivery.OnServerEvent:Connect(function(player, liveryId)
		if typeof(liveryId) ~= "string" then
			return
		end
		local st = states[player.UserId]
		if not st then
			return
		end
		local spec
		for _, l in Config.liveries do
			if l.id == liveryId then
				spec = l
				break
			end
		end
		if not spec then
			return
		end
		if st.cash < spec.price then
			shout(player, "warn", "BROKE", "Need " .. Format.cash(spec.price), "Lot")
			return
		end
		st.cash -= spec.price
		st.liveries[spec.id] = true
		local g = garages[st.garageIndex]
		local painted = false
		if g then
			for i = 1, st.baysUnlocked do
				local car = g.bays[i].car
				if car then
					CarFactory.applyLivery(car, spec.color)
					painted = true
				end
			end
		end
		shout(player, "shop", spec.name, if painted then "Paint slapped on the stash" else "Unlocked — steal something to wear it", "Hot")
		sync(player)
	end)

	buyBay.OnServerEvent:Connect(function(player)
		local st = states[player.UserId]
		if not st then
			return
		end
		if st.baysUnlocked >= Config.maxBays then
			shout(player, "warn", "MAX BAYS", "That's the whole garage", "Lot")
			return
		end
		if st.cash < Config.extraBayPrice then
			shout(player, "warn", "BROKE", "Need " .. Format.cash(Config.extraBayPrice), "Lot")
			return
		end
		st.cash -= Config.extraBayPrice
		st.baysUnlocked += 1
		shout(player, "shop", "EXTRA BAY", "Bay " .. tostring(st.baysUnlocked) .. " is yours", "Clean")
		sync(player)
	end)

	giftCar.OnServerEvent:Connect(function(player, bayIndex)
		local st = states[player.UserId]
		if not st then
			return
		end
		if typeof(bayIndex) ~= "number" then
			bayIndex = 1
		end
		if st.cash < Config.giftPrice then
			shout(player, "warn", "BROKE", "Gifting costs " .. Format.cash(Config.giftPrice), "Lot")
			return
		end
		local g = garages[st.garageIndex]
		local bay = g and g.bays[bayIndex]
		if not bay or not bay.car then
			shout(player, "warn", "NOTHING TO GIFT", "Stash a car first", "Lot")
			return
		end
		local target: Player? = nil
		for _, other in Players:GetPlayers() do
			if other ~= player then
				target = other
				break
			end
		end
		if not target then
			shout(player, "warn", "NO FRIENDS HERE", "Gift copies a car to someone else in the server", "Lot")
			return
		end
		local tst = states[target.UserId]
		local tg = tst and garages[tst.garageIndex]
		if not tst or not tg then
			return
		end
		local dest = firstEmptyBay(tg, tst.baysUnlocked)
		if not dest then
			shout(player, "warn", target.DisplayName .. " IS FULL", "They need a bay", "Lot")
			return
		end
		st.cash -= Config.giftPrice
		local src = bay.car
		local copy = CarFactory.build(
			src:GetAttribute("CarId") :: string,
			src:GetAttribute("Rarity") :: string,
			HttpService:GenerateGUID(false),
			dest.cframe
		)
		parkInBay(copy, dest, tg, target)
		local hex = src:GetAttribute("LiveryColor")
		if typeof(hex) == "string" then
			local ok, col = pcall(function()
				return Color3.fromHex(hex)
			end)
			if ok and typeof(col) == "Color3" then
				CarFactory.applyLivery(copy, col)
			end
		end
		GameService.bindSteal(copy)
		shout(player, "gift", "GIFTED", "Copied " .. Cars.displayName(src:GetAttribute("CarId") :: string) .. " to " .. target.DisplayName, src:GetAttribute("Rarity") :: string)
		shout(target, "gift", "GIFT", player.DisplayName .. " sent you a " .. Cars.displayName(src:GetAttribute("CarId") :: string), src:GetAttribute("Rarity") :: string)
		sync(player)
		sync(target)
	end)

	remote("RequestHud").OnServerEvent:Connect(function(player)
		if states[player.UserId] then
			sync(player)
		end
	end)

	requestSteal.OnServerEvent:Connect(function(player, uid)
		if typeof(uid) ~= "string" then
			return
		end
		local model = findCarByUid(uid)
		if model then
			GameService.trySteal(player, model)
		end
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= Config.incomeTick then
			local step = acc
			acc = 0
			for _, player in Players:GetPlayers() do
				local st = states[player.UserId]
				if st then
					st.cash += incomeOf(player) * step
					hudSync:FireClient(player, {
						kind = "tick",
						cash = st.cash,
						income = incomeOf(player),
					})
				end
			end
		end

		-- Server-side steal: walking up to a lot car is enough.
		local world = workspace:FindFirstChild("HotLotWorld")
		local carsFolder = if world then world:FindFirstChild("Cars") else nil
		if carsFolder then
			for _, player in Players:GetPlayers() do
				if stealBusy[player.UserId] then
					continue
				end
				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				local hum = character and character:FindFirstChildOfClass("Humanoid")
				if not (hrp and hrp:IsA("BasePart") and hum and not hum.Sit) then
					continue
				end
				for _, inst in carsFolder:GetChildren() do
					if inst:IsA("Model") and inst.PrimaryPart then
						local carState = inst:GetAttribute("State")
						if carState == "Lot" then
							local dist = (inst.PrimaryPart.Position - hrp.Position).Magnitude
							if dist < 8 then
								GameService.trySteal(player, inst)
								break
							end
						end
					end
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.lotRespawn)
			fillLot()
		end
	end)

	print("[Hot Lot] server live — steal, stash, gift")
end

return GameService
