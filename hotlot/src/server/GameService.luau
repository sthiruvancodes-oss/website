--!strict

local HttpService = game:GetService("HttpService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Theme = require(ReplicatedStorage.Shared.Theme)

local ItemFactory = require(script.Parent.ItemFactory)
local Houses = require(script.Parent.Houses)
local PlayerData = require(script.Parent.PlayerData)
local World = require(script.Parent.World)

type Shelf = World.Shelf
type House = Houses.House
type Slot = Houses.Slot

export type PlayerState = {
	cash: number,
	tier: number,
	door: string,
	houseIndex: number,
	index: { [string]: boolean },
	carryingUid: string?,
	shownHint: boolean,
	ready: boolean,
	hasCoil: boolean,
	coilOn: boolean,
	lastSlap: number,
	kept: { { itemId: string, rarity: string, uid: string } },
	worn: { [string]: string },
	stolenValue: number,
	stealCount: number,
	heatUntil: number,
	hunted: boolean,
	leftMallAt: number,
	sprintUntil: number,
	huntStartedAt: number,
	lastSeenAt: number,
	huntCooldownUntil: number,
	sprintHeld: boolean,
	slideUntil: number,
	bhopUntil: number,
	bhopStacks: number,
}

local GameService = {}

local rng = Random.new()
local shelves: { Shelf } = {}
local houses: { House } = {}
local fencePad: BasePart? = nil
local states: { [number]: PlayerState } = {}
local remotes: Folder
local hudSync: RemoteEvent
local banner: RemoteEvent
local offerEv: RemoteEvent
local stealBusy: { [number]: boolean } = {}
local padBusy: { [number]: boolean } = {}
local lastCall: { [number]: { [string]: number } } = {}

type Offer = { sellerId: number, uid: string, price: number, expires: number }
local offers: { [number]: Offer } = {}

local function slotsOf(st: PlayerState): number
	return Config.houseTiers[st.tier].slots
end

-- Every remote goes through here: drops calls from players with no state and calls that come too fast.
local function listen(ev: RemoteEvent, gap: number, fn: (Player, PlayerState, any) -> ())
	ev.OnServerEvent:Connect(function(player: Player, arg: any)
		local st = states[player.UserId]
		local calls = lastCall[player.UserId]
		if not st or not calls then
			return
		end
		local now = os.clock()
		if now - (calls[ev.Name] or 0) < gap then
			return
		end
		calls[ev.Name] = now
		fn(player, st, arg)
	end)
end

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

local function lootFolder(): Folder?
	local world = workspace:FindFirstChild("HotLotWorld")
	if not world then
		return nil
	end
	local loot = world:FindFirstChild("Loot")
	if loot and loot:IsA("Folder") then
		return loot
	end
	return nil
end

local function findByUid(uid: string): Model?
	local loot = lootFolder()
	if not loot then
		return nil
	end
	for _, inst in loot:GetChildren() do
		if inst:IsA("Model") and inst:GetAttribute("Uid") == uid then
			return inst
		end
	end
	return nil
end

local function incomeOf(player: Player): number
	local st = states[player.UserId]
	if not st then
		return 0
	end
	local house = houses[st.houseIndex]
	local sum = 0
	if house then
		for i = 1, slotsOf(st) do
			local item = house.slots[i].item
			if item then
				sum += Items.income(item:GetAttribute("ItemId") :: string, item:GetAttribute("Rarity") :: string)
			end
		end
	end
	return sum * Config.houseTiers[st.tier].incomeMul
end

local function snapshot(player: Player): { [string]: any }
	local st = states[player.UserId]
	local house = houses[st.houseIndex]
	local slots = {}
	if house then
		for i = 1, slotsOf(st) do
			local slot = house.slots[i]
			local rec = { empty = true, index = i }
			if slot.item then
				rec.empty = false
				rec.itemId = slot.item:GetAttribute("ItemId")
				rec.rarity = slot.item:GetAttribute("Rarity")
				rec.name = Items.displayName(rec.itemId)
				rec.income = Items.income(rec.itemId, rec.rarity) * Config.houseTiers[st.tier].incomeMul
				rec.value = Items.sellValue(rec.itemId, rec.rarity)
			end
			table.insert(slots, rec)
		end
	end
	local carrying = nil
	if st.carryingUid then
		local model = findByUid(st.carryingUid)
		if model then
			carrying = {
				itemId = model:GetAttribute("ItemId"),
				rarity = model:GetAttribute("Rarity"),
				name = Items.displayName(model:GetAttribute("ItemId") :: string),
				value = Items.sellValue(model:GetAttribute("ItemId") :: string, model:GetAttribute("Rarity") :: string),
			}
		end
	end
	return {
		kind = "full",
		cash = st.cash,
		income = incomeOf(player),
		door = st.door,
		tier = st.tier,
		homePos = house and house.pad.Position,
		houseIndex = st.houseIndex,
		stash = slots,
		carrying = carrying,
		odds = Config.oddsText(),
		fenceCut = Config.fenceCut,
		hasCoil = st.hasCoil,
		coilPrice = Config.speedCoilPrice,
		kept = st.kept,
		worn = st.worn,
		stolenValue = st.stolenValue,
		stealCount = st.stealCount,
		heat = math.max(0, st.heatUntil - os.clock()),
		hunted = st.hunted,
		maxKeep = Config.maxKeep,
	}
end

local function sync(player: Player)
	local st = states[player.UserId]
	if not st or not hudSync then
		return
	end
	hudSync:FireClient(player, snapshot(player))
	local house = houses[st.houseIndex]
	if house then
		Houses.refresh(house, player.DisplayName, st.kept, incomeOf(player), st.stolenValue)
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

local function firstEmptySlot(house: House, unlocked: number): Slot?
	for i = 1, unlocked do
		if house.slots[i].item == nil then
			return house.slots[i]
		end
	end
	return nil
end

local function findSlotOf(house: House, model: Model): Slot?
	for _, slot in house.slots do
		if slot.item == model then
			return slot
		end
	end
	return nil
end

local function canRaid(thief: Player, house: House): boolean
	if house.ownerUserId == 0 or house.ownerUserId == thief.UserId then
		return true
	end
	if house.doorState == "Open" then
		return true
	end
	if house.doorState == "Locked" then
		return false
	end
	local owner = Players:GetPlayerByUserId(house.ownerUserId)
	if not owner then
		return true
	end
	local ok, friends = pcall(function()
		return thief:IsFriendsWith(owner.UserId)
	end)
	return ok and friends == true
end

local detectorPing: { [number]: number } = {}
local bumpAt: { [number]: number } = {}

local function hrpIsNearDetector(player: Player): boolean
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hrp and hrp:IsA("BasePart")) then
		return false
	end
	return math.abs(hrp.Position.Z - 184) < 3.4 and math.abs(hrp.Position.X) < 9.2
end

local function setWalkSpeed(player: Player, carrying: boolean)
	local st = states[player.UserId]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local now = os.clock()
	local speed = Config.defaultWalkSpeed
	if st and st.coilOn then
		speed = Config.speedCoilWalk
	end
	if st and now < st.sprintUntil then
		speed = math.max(speed, Config.speedCoilWalk)
	end
	if st and st.sprintHeld then
		speed = math.max(speed, if carrying then Config.carrySprintSpeed else Config.sprintWalkSpeed)
	end
	if carrying and not (st and st.sprintHeld) then
		speed = math.min(speed, Config.carryWalkSpeed + (if st and st.coilOn then 8 else 0))
	end
	if st and now < st.slideUntil then
		speed = math.max(speed, Config.slideSpeed)
	end
	if st and now < st.bhopUntil then
		speed += math.min(Config.bhopMax, st.bhopStacks * Config.bhopBonus)
	end
	if carrying and hrpIsNearDetector(player) then
		speed = math.min(speed, Config.detectorSlow)
	end
	hum.WalkSpeed = speed
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, (not carrying) or (st ~= nil and st.hunted))
	player:SetAttribute("CarryingLoot", carrying)
	player:SetAttribute("Hunted", st ~= nil and st.hunted)
end

local function beginHunt(st: PlayerState)
	local now = os.clock()
	st.hunted = true
	st.leftMallAt = 0
	st.huntStartedAt = now
	st.lastSeenAt = now
	st.huntCooldownUntil = 0
	st.heatUntil = now + 8
end

local function endHunt(player: Player, st: PlayerState, lost: boolean)
	st.hunted = false
	st.heatUntil = 0
	st.leftMallAt = 0
	st.huntCooldownUntil = os.clock() + Config.chaseCooldown
	player:SetAttribute("Hunted", false)
	if lost then
		shout(player, "warn", "LOST YOU", "Security gave up. Get the loot home.", "Lot")
	end
	sync(player)
end

local function liveShelfCount(): number
	local n = 0
	for _, shelf in shelves do
		if shelf.occupied and shelf.occupied.Parent then
			n += 1
		end
	end
	return n
end

local function emptyShelves(): { Shelf }
	local empty = {}
	for _, shelf in shelves do
		if shelf.occupied == nil or shelf.occupied.Parent == nil then
			shelf.occupied = nil
			table.insert(empty, shelf)
		end
	end
	return empty
end

local function pickEmptyShelf(): Shelf?
	local empty = emptyShelves()
	if #empty == 0 then
		return nil
	end
	return empty[rng:NextInteger(1, #empty)]
end

local function makeTool(name: string, color: Color3, size: Vector3): Tool
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = size
	handle.Color = color
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	return tool
end

local function giveSlap(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local char = player.Character
	if backpack and (backpack:FindFirstChild("Swat") or backpack:FindFirstChild("Slap")) then
		return
	end
	if char and (char:FindFirstChild("Swat") or char:FindFirstChild("Slap")) then
		return
	end
	local tool = makeTool("Swat", Color3.fromRGB(255, 170, 90), Vector3.new(0.4, 1.4, 0.8))
	tool.ToolTip = "Swat a carrier so they drop the loot"
	tool.Parent = backpack or player
	tool.Activated:Connect(function()
		GameService.trySlap(player)
	end)
end

local function giveCoil(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local char = player.Character
	if backpack and backpack:FindFirstChild("Speed Coil") then
		return
	end
	if char and char:FindFirstChild("Speed Coil") then
		return
	end
	local tool = makeTool("Speed Coil", Color3.fromRGB(80, 220, 255), Vector3.new(0.5, 1.6, 0.5))
	tool.ToolTip = "Hold to sprint the aisles"
	tool.Parent = backpack or player
	tool.Equipped:Connect(function()
		local st = states[player.UserId]
		if st then
			st.coilOn = true
			setWalkSpeed(player, st.carryingUid ~= nil)
		end
	end)
	tool.Unequipped:Connect(function()
		local st = states[player.UserId]
		if st then
			st.coilOn = false
			setWalkSpeed(player, st.carryingUid ~= nil)
		end
	end)
end

local function dropCarry(player: Player, flung: boolean)
	local st = states[player.UserId]
	if not st or not st.carryingUid then
		return
	end
	local model = findByUid(st.carryingUid)
	st.carryingUid = nil
	setWalkSpeed(player, false)
	if not model or not model.PrimaryPart then
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local dropAt = model.PrimaryPart.CFrame
	if hrp and hrp:IsA("BasePart") then
		dropAt = hrp.CFrame * CFrame.new(0, 0.4, -3.2)
	end
	ItemFactory.place(model, dropAt)
	model:SetAttribute("State", "Dropped")
	local token = os.clock()
	model:SetAttribute("DropToken", token)
	if flung then
		model:SetAttribute("BlockedUserId", player.UserId)
		model:SetAttribute("BlockedUntil", token + Config.grabLockout)
	end
	model:SetAttribute("CarrierUserId", 0)
	model:SetAttribute("ShelfIndex", 0)
	local prompt = model:FindFirstChild("StealPrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ActionText = "GRAB"
		prompt.Enabled = true
	end
	task.delay(Config.dropLive, function()
		if model.Parent and model:GetAttribute("State") == "Dropped" and model:GetAttribute("DropToken") == token then
			model:Destroy()
			local shelf = pickEmptyShelf()
			if shelf and liveShelfCount() < Config.lootLive then
				GameService.spawnOnShelf(shelf)
			end
		end
	end)
	beginHunt(st)
	sync(player)
end

function GameService.spawnOnShelf(shelf: Shelf)
	if shelf.occupied and shelf.occupied.Parent then
		return
	end
	local itemId = Items.rollItemForStore(rng, shelf.store)
	local rarity = Items.rarityForItem(itemId, rng, shelf.zone)
	local uid = HttpService:GenerateGUID(false)
	local model = ItemFactory.build(itemId, rarity, uid, shelf.cframe)
	shelf.occupied = model
	model:SetAttribute("ShelfIndex", shelf.index)
	model:SetAttribute("State", "Shelf")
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
end

local function fillStore()
	local empty = emptyShelves()
	for i = #empty, 2, -1 do
		local j = rng:NextInteger(1, i)
		empty[i], empty[j] = empty[j], empty[i]
	end
	table.sort(empty, function(a, b)
		local function rank(store: string): number
			if store == "GLOW" or store == "VELVET" or store == "THREAD" or store == "TOYS" then
				return 0
			end
			return 1
		end
		return rank(a.store) < rank(b.store)
	end)
	local live = liveShelfCount()
	for _, shelf in empty do
		if live >= Config.lootLive then
			break
		end
		GameService.spawnOnShelf(shelf)
		live += 1
	end
end

local function parkInSlot(model: Model, slot: Slot, house: House, player: Player)
	Houses.seat(model, slot)
	slot.item = model
	model:SetAttribute("State", "Stashed")
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("HouseIndex", house.index)
	model:SetAttribute("SlotIndex", slot.index)
	local prompt = model:FindFirstChild("StealPrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = true
		prompt.ActionText = "STEAL"
		prompt.ObjectText = Items.displayName(model:GetAttribute("ItemId") :: string)
			.. "  ·  "
			.. string.upper(model:GetAttribute("Rarity") :: string)
	end
end

function GameService.trySteal(player: Player, model: Model)
	if stealBusy[player.UserId] then
		return
	end
	local st = states[player.UserId]
	if not st or not st.ready then
		return
	end
	local char = player.Character
	if not char then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp and hrp:IsA("BasePart") and model.PrimaryPart) then
		return
	end
	if (model.PrimaryPart.Position - hrp.Position).Magnitude > 12 then
		return
	end
	if st.carryingUid then
		shout(player, "warn", "HANDS FULL", "Stash or sell what you're holding.", "Lot")
		return
	end
	local state = model:GetAttribute("State")
	if state == "Carried" then
		return
	end
	if state == "Dropped" and model:GetAttribute("BlockedUserId") == player.UserId then
		if os.clock() < (model:GetAttribute("BlockedUntil") :: number) then
			shout(player, "warn", "SHAKEN", "Give it a second before you grab it again.", "Lot")
			return
		end
	end
	if state == "Stashed" then
		local hi = model:GetAttribute("HouseIndex")
		local house = if typeof(hi) == "number" then houses[hi] else nil
		if house and not canRaid(player, house) then
			shout(player, "warn", "LOCKED", "This house is shut.", "Lot")
			return
		end
	end

	stealBusy[player.UserId] = true
	local rarity = model:GetAttribute("Rarity") :: string
	local itemId = model:GetAttribute("ItemId") :: string

	if state == "Stashed" then
		local hi = model:GetAttribute("HouseIndex")
		local house = if typeof(hi) == "number" then houses[hi] else nil
		if house then
			local slot = findSlotOf(house, model)
			if slot then
				slot.item = nil
			end
			local ownerId = house.ownerUserId
			if ownerId > 0 and ownerId ~= player.UserId then
				st.stolenValue += Items.sellValue(itemId, rarity)
				st.stealCount += 1
				local owner = Players:GetPlayerByUserId(ownerId)
				if owner then
					shout(owner, "warn", "STOLEN", player.DisplayName .. " took your " .. Items.displayName(itemId), rarity)
					sync(owner)
				end
			end
		end
	elseif state == "Shelf" then
		local si = model:GetAttribute("ShelfIndex")
		if typeof(si) == "number" and shelves[si] then
			shelves[si].occupied = nil
			task.delay(Config.shelfRespawn, function()
				if liveShelfCount() < Config.lootLive then
					local nextShelf = pickEmptyShelf()
					if nextShelf then
						GameService.spawnOnShelf(nextShelf)
					end
				end
			end)
		end
		st.stolenValue += Items.sellValue(itemId, rarity)
		st.stealCount += 1
		beginHunt(st)
		shout(player, "warn", "ALARM", "Security is coming. Keep moving.", rarity)
	elseif state == "Dropped" then
		beginHunt(st)
		shout(player, "warn", "ALARM", "Security is still on you.", rarity)
	end

	model:SetAttribute("State", "Carried")
	model:SetAttribute("CarrierUserId", player.UserId)
	model:SetAttribute("OwnerUserId", 0)
	ItemFactory.attachTo(model, char)
	st.carryingUid = model:GetAttribute("Uid") :: string
	setWalkSpeed(player, true)
	stealBusy[player.UserId] = nil
	shout(player, "steal", "STEAL", Items.displayName(itemId) .. "  ·  " .. string.upper(rarity), rarity)
	sync(player)
end

function GameService.trySlap(player: Player)
	local st = states[player.UserId]
	if not st or not st.ready then
		return
	end
	local now = os.clock()
	if now - st.lastSlap < Config.slapCooldown then
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hrp and hrp:IsA("BasePart")) then
		return
	end
	st.lastSlap = now
	local best: Player? = nil
	local bestD = Config.slapRange
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local och = other.Character
			local oroot = och and och:FindFirstChild("HumanoidRootPart")
			if oroot and oroot:IsA("BasePart") then
				local d = (oroot.Position - hrp.Position).Magnitude
				if d < bestD then
					bestD = d
					best = other
				end
			end
		end
	end
	if not best then
		return
	end
	local victim = best
	local vchar = victim.Character
	local vroot = vchar and vchar:FindFirstChild("HumanoidRootPart")
	if not (vroot and vroot:IsA("BasePart")) then
		return
	end
	local dir = vroot.Position - hrp.Position
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < 0.1 then
		dir = hrp.CFrame.LookVector
	end
	dir = dir.Unit
	vroot.AssemblyLinearVelocity = dir * Config.slapForce + Vector3.new(0, 22, 0)
	local vst = states[victim.UserId]
	if vst and vst.carryingUid then
		dropCarry(victim, true)
		shout(victim, "warn", "SWATTED", player.DisplayName .. " knocked your loot loose.", "Hot")
		shout(player, "steal", "SWAT", victim.DisplayName .. " dropped the loot.", "Hot")
	else
		shout(player, "warn", "SWAT", "You swatted " .. victim.DisplayName, "Lot")
		shout(victim, "warn", "SWATTED", player.DisplayName .. " swatted you.", "Lot")
	end
end

local function findKept(st: PlayerState, uid: string): (number?, { itemId: string, rarity: string, uid: string }?)
	for i, rec in st.kept do
		if rec.uid == uid then
			return i, rec
		end
	end
	return nil, nil
end

local function applyWorn(player: Player)
	local st = states[player.UserId]
	local char = player.Character
	if not st or not char then
		return
	end
	ItemFactory.clearWear(char)
	for slot, uid in st.worn do
		local _, rec = findKept(st, uid)
		if rec then
			ItemFactory.wearOn(char, rec.itemId, slot)
		end
	end
end

local function tryKeep(player: Player)
	local st = states[player.UserId]
	if not st or not st.carryingUid then
		return
	end
	if #st.kept >= Config.maxKeep then
		shout(player, "warn", "CLOSET FULL", "Wear or sell something from your closet.", "Lot")
		return
	end
	local model = findByUid(st.carryingUid)
	if not model or model:GetAttribute("State") ~= "Carried" then
		st.carryingUid = nil
		return
	end
	local itemId = model:GetAttribute("ItemId") :: string
	local rarity = model:GetAttribute("Rarity") :: string
	local uid = model:GetAttribute("Uid") :: string
	st.carryingUid = nil
	setWalkSpeed(player, false)
	table.insert(st.kept, { itemId = itemId, rarity = rarity, uid = uid })
	model:Destroy()
	st.heatUntil = 0
	st.hunted = false
	st.leftMallAt = 0
	st.huntCooldownUntil = 0
	shout(player, "stash", "KEPT", Items.displayName(itemId) .. " is in your closet.", rarity)
	sync(player)
end

local function tryWear(player: Player, uid: string)
	local st = states[player.UserId]
	if not st then
		return
	end
	local _, rec = findKept(st, uid)
	if not rec then
		return
	end
	local slot = Items.wearSlot[rec.itemId]
	if not slot then
		shout(player, "warn", "CAN'T WEAR", "This piece is for flexing or using, not wearing.", rec.rarity)
		return
	end
	st.worn[slot] = uid
	applyWorn(player)
	shout(player, "index", "FLEX", "Wearing " .. Items.displayName(rec.itemId), rec.rarity)
	sync(player)
end

local function tryUse(player: Player, uid: string?)
	local st = states[player.UserId]
	if not st then
		return
	end
	local itemId: string? = nil
	local rarity = "Lot"
	local fromCarry = false
	if st.carryingUid and (uid == nil or uid == st.carryingUid) then
		local model = findByUid(st.carryingUid)
		if model then
			itemId = model:GetAttribute("ItemId") :: string
			rarity = model:GetAttribute("Rarity") :: string
			fromCarry = true
		end
	elseif uid then
		local _, rec = findKept(st, uid)
		if rec then
			itemId = rec.itemId
			rarity = rec.rarity
		end
	end
	if not itemId then
		return
	end
	local kind = Items.useKind[itemId]
	if not kind then
		shout(player, "warn", "NO USE", "Keep it, wear it, or stash it.", rarity)
		return
	end
	if kind == "sprint" or kind == "snack" then
		st.sprintUntil = os.clock() + (if kind == "sprint" then 10 else 6)
		setWalkSpeed(player, st.carryingUid ~= nil)
		if fromCarry then
			local model = findByUid(st.carryingUid :: string)
			st.carryingUid = nil
			if model then
				model:Destroy()
			end
		elseif uid then
			local idx = findKept(st, uid)
			if idx then
				table.remove(st.kept, idx)
			end
			for slot, wornUid in st.worn do
				if wornUid == uid then
					st.worn[slot] = nil
				end
			end
			applyWorn(player)
		end
		shout(player, "shop", "USED", Items.displayName(itemId) .. "  ·  speed burst", rarity)
	else
		shout(player, "index", "FLEX", player.DisplayName .. " flashed a " .. Items.displayName(itemId), rarity)
		for _, other in Players:GetPlayers() do
			if other ~= player then
				shout(other, "index", "FLEX", player.DisplayName .. " is flexing " .. Items.displayName(itemId), rarity)
			end
		end
	end
	sync(player)
end

local function flexPad(): BasePart?
	local world = workspace:FindFirstChild("HotLotWorld")
	local mall = world and world:FindFirstChild("Mall")
	local zone = mall and mall:FindFirstChild("FlexZone")
	local pad = zone and zone:FindFirstChild("FlexPad")
	if pad and pad:IsA("BasePart") then
		return pad
	end
	return nil
end

local function updateFlexBoard()
	local world = workspace:FindFirstChild("HotLotWorld")
	local mall = world and world:FindFirstChild("Mall")
	local zone = mall and mall:FindFirstChild("FlexZone")
	local board = zone and zone:FindFirstChild("FlexBoard")
	local gui = board and board:FindFirstChild("BoardGui")
	local text = gui and gui:FindFirstChild("BoardText")
	if not (text and text:IsA("TextLabel")) then
		return
	end
	local rows = {}
	for _, player in Players:GetPlayers() do
		local st = states[player.UserId]
		if st then
			table.insert(rows, {
				name = player.DisplayName,
				cash = st.cash,
				stolen = st.stolenValue,
				steals = st.stealCount,
			})
		end
	end
	table.sort(rows, function(a, b)
		return a.stolen > b.stolen
	end)
	local lines = { "TOP FLEX" }
	if #rows == 0 then
		table.insert(lines, "NO CREW YET")
	else
		for i = 1, math.min(3, #rows) do
			local row = rows[i]
			table.insert(lines, row.name)
			table.insert(lines, Format.cash(row.cash) .. "  ·  stolen " .. Format.cash(row.stolen))
			table.insert(lines, tostring(row.steals) .. " steals")
		end
	end
	text.Text = table.concat(lines, "\n")
end

local function tickHeatLook()
	for _, player in Players:GetPlayers() do
		local st = states[player.UserId]
		local char = player.Character
		if not (st and char) then
			continue
		end
		local hot = (st.hunted or st.carryingUid ~= nil) and os.clock() < st.heatUntil
		local hl = char:FindFirstChild("HeatHighlight")
		if hot then
			if not hl then
				local glow = Instance.new("Highlight")
				glow.Name = "HeatHighlight"
				glow.FillColor = Color3.fromRGB(255, 70, 50)
				glow.OutlineColor = Color3.fromRGB(255, 210, 80)
				glow.FillTransparency = 0.72
				glow.OutlineTransparency = 0.1
				glow.Parent = char
			end
		elseif hl then
			hl:Destroy()
		end
	end
end

local function tickDetectors()
	for _, player in Players:GetPlayers() do
		local st = states[player.UserId]
		if st and st.carryingUid and hrpIsNearDetector(player) then
			local now = os.clock()
			if now - (detectorPing[player.UserId] or 0) > 4 then
				detectorPing[player.UserId] = now
				beginHunt(st)
				shout(player, "warn", "DETECTOR", "Metal detector pinged. Security is coming.", "Hot")
				setWalkSpeed(player, true)
			end
		end
	end
end

local function tickBumps()
	for _, carrier in Players:GetPlayers() do
		local st = states[carrier.UserId]
		local char = carrier.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not (st and st.carryingUid and hrp and hrp:IsA("BasePart")) then
			continue
		end
		if os.clock() - (bumpAt[carrier.UserId] or 0) < 1.2 then
			continue
		end
		for _, other in Players:GetPlayers() do
			if other ~= carrier then
				local och = other.Character
				local oroot = och and och:FindFirstChild("HumanoidRootPart")
				if oroot and oroot:IsA("BasePart") then
					local dist = (oroot.Position - hrp.Position).Magnitude
					if dist <= Config.bumpRange and oroot.AssemblyLinearVelocity.Magnitude >= Config.bumpSpeed then
						bumpAt[carrier.UserId] = os.clock()
						dropCarry(carrier, true)
						shout(carrier, "warn", "BUMPED", other.DisplayName .. " knocked the loot loose.", "Hot")
						shout(other, "steal", "BUMP", "You knocked " .. carrier.DisplayName .. " and the loot dropped.", "Lot")
						break
					end
				end
			end
		end
	end
end

-- Other players see this pill over your head. You never see your own.
local function makeFlexTag(player: Player, hrp: BasePart): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "FlexTag"
	gui.Size = UDim2.fromOffset(148, 40)
	gui.StudsOffset = Vector3.new(0, 4.6, 0)
	gui.MaxDistance = 60
	gui.PlayerToHideFrom = player
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Theme.panel
	card.BackgroundTransparency = 0.15
	card.Size = UDim2.fromScale(1, 1)
	card.Parent = gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 12)
	round.Parent = card
	local function row(name: string, y: number, height: number, size: number, font: Enum.Font, color: Color3)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromOffset(0, y)
		t.Size = UDim2.new(1, 0, 0, height)
		t.Font = font
		t.TextSize = size
		t.TextColor3 = color
		t.Text = ""
		t.Parent = card
	end
	row("Main", 4, 18, 16, Theme.titleFont, Color3.fromRGB(255, 214, 120))
	row("Sub", 22, 13, 11, Theme.bodyFont, Theme.muted)
	gui.Parent = hrp
	return gui
end

local function updateFlexTags()
	local pad = flexPad()
	if not pad then
		return
	end
	for _, player in Players:GetPlayers() do
		local st = states[player.UserId]
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not (st and hrp and hrp:IsA("BasePart")) then
			continue
		end
		local inZone = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(pad.Position.X, 0, pad.Position.Z)).Magnitude <= Config.flexRadius
		local tag = hrp:FindFirstChild("FlexTag")
		if inZone then
			if not tag then
				tag = makeFlexTag(player, hrp)
			end
			local main, sub = tag:FindFirstChild("Main", true), tag:FindFirstChild("Sub", true)
			if main and main:IsA("TextLabel") and sub and sub:IsA("TextLabel") then
				main.Text = Format.cash(st.stolenValue) .. " stolen"
				sub.Text = Format.cash(st.cash) .. " cash  ·  " .. st.stealCount .. " steals"
			end
		elseif tag then
			tag:Destroy()
		end
	end
end

local guardPost: { [Instance]: Vector3 } = {}
local guardRest: { [Instance]: number } = {}
local guardChase: { [Instance]: Player } = {}
local chasePing: { [number]: number } = {}
local guardPath: { [Instance]: { PathWaypoint } } = {}
local guardPathAt: { [Instance]: number } = {}
local guardWp: { [Instance]: number } = {}
local guardGoal: { [Instance]: Vector3 } = {}

local function chaseToward(guard: Instance, hum: Humanoid, root: BasePart, dest: Vector3)
	local now = os.clock()
	local lastGoal = guardGoal[guard]
	local stale = (guardPathAt[guard] or 0) + 0.55 < now
	local moved = lastGoal == nil or (lastGoal - dest).Magnitude > 8
	if stale or moved or guardPath[guard] == nil then
		local path = PathfindingService:CreatePath({
			AgentRadius = 2.4,
			AgentHeight = 5.5,
			AgentCanJump = false,
			WaypointSpacing = 6,
		})
		local ok = pcall(function()
			path:ComputeAsync(root.Position, dest)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			guardPath[guard] = path:GetWaypoints()
			guardWp[guard] = 2
		else
			guardPath[guard] = nil
			hum:MoveTo(dest)
		end
		guardPathAt[guard] = now
		guardGoal[guard] = dest
	end
	local waypoints = guardPath[guard]
	if waypoints and #waypoints > 0 then
		local i = guardWp[guard] or 2
		while i < #waypoints and (waypoints[i].Position - root.Position).Magnitude < 4.2 do
			i += 1
		end
		guardWp[guard] = i
		hum:MoveTo(waypoints[math.min(i, #waypoints)].Position)
	end
end

local function tickGuards()
	local world = workspace:FindFirstChild("HotLotWorld")
	local folder = world and world:FindFirstChild("Guards")
	if not folder then
		return
	end
	local now = os.clock()
	local hot: { [Player]: BasePart } = {}
	for _, player in Players:GetPlayers() do
		local st = states[player.UserId]
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if st and st.hunted and now >= st.huntCooldownUntil and hrp and hrp:IsA("BasePart") then
			if math.abs(hrp.Position.X) < 230 and math.abs(hrp.Position.Z) < 200 then
				hot[player] = hrp
			end
		end
	end

	local chasing: { [Instance]: Player } = {}
	local claimed: { [Player]: boolean } = {}
	local guardList = folder:GetChildren()

	-- Keep the cop already on a thief so the rest of security stays on post.
	for _, guard in guardList do
		local player = guardChase[guard]
		if player and hot[player] and guard.Parent then
			chasing[guard] = player
			claimed[player] = true
		else
			guardChase[guard] = nil
		end
	end

	for player, hrp in hot do
		if claimed[player] then
			continue
		end
		local bestGuard: Instance? = nil
		local best = Config.guardSight
		for _, guard in guardList do
			if chasing[guard] then
				continue
			end
			local root = guard:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local d = (hrp.Position - root.Position).Magnitude
				if d < best then
					best = d
					bestGuard = guard
				end
			end
		end
		if bestGuard then
			chasing[bestGuard] = player
			guardChase[bestGuard] = player
			claimed[player] = true
		end
	end

	for _, guard in guardList do
		local hum = guard:FindFirstChildOfClass("Humanoid")
		local root = guard:FindFirstChild("HumanoidRootPart")
		if not (hum and root and root:IsA("BasePart")) then
			continue
		end
		guardPost[guard] = guardPost[guard] or root.Position
		local target = chasing[guard]
		if target and hot[target] then
			if now < (guardRest[guard] or 0) then
				continue
			end
			local hrp = hot[target]
			local dist = (hrp.Position - root.Position).Magnitude
			hum.WalkSpeed = Config.guardSpeed
			if dist < 18 then
				guardPath[guard] = nil
				hum:MoveTo(hrp.Position)
			else
				chaseToward(guard, hum, root, hrp.Position)
			end
			if dist <= Config.guardCatch then
				guardRest[guard] = now + Config.guardRest
				local st = states[target.UserId]
				if st and st.carryingUid then
					dropCarry(target, true)
					shout(target, "warn", "CAUGHT", "Security swatted the loot out of your hands.", "Hot")
				elseif st then
					if not st.hunted then
						beginHunt(st)
					else
						st.lastSeenAt = now
						st.heatUntil = now + 8
					end
					if now - (chasePing[target.UserId] or 0) > 3.5 then
						chasePing[target.UserId] = now
						shout(target, "warn", "CHASE", "Security is still on you. Keep moving.", "Hot")
					end
				end
			end
		elseif (guardPost[guard] - root.Position).Magnitude > 6 then
			hum.WalkSpeed = Config.guardPatrol
			chaseToward(guard, hum, root, guardPost[guard])
		else
			hum.WalkSpeed = Config.guardPatrol
		end
	end
end

local function tryStash(player: Player)
	local st = states[player.UserId]
	if not st or not st.carryingUid then
		return
	end
	local house = houses[st.houseIndex]
	if not house then
		return
	end
	local model = findByUid(st.carryingUid)
	if not model or model:GetAttribute("State") ~= "Carried" then
		st.carryingUid = nil
		return
	end
	local slot = firstEmptySlot(house, slotsOf(st))
	if not slot then
		shout(player, "warn", "HOUSE FULL", "Sell something or upgrade your house.", "Lot")
		return
	end
	st.carryingUid = nil
	setWalkSpeed(player, false)
	parkInSlot(model, slot, house, player)
	local itemId = model:GetAttribute("ItemId") :: string
	local rarity = model:GetAttribute("Rarity") :: string
	local key = itemId .. ":" .. rarity
	if not st.index[key] then
		st.index[key] = true
		st.cash += Config.indexBonus
		shout(player, "index", "INDEX", "First " .. rarity .. " " .. Items.displayName(itemId) .. "  +" .. Format.cash(Config.indexBonus), rarity)
	end
	st.heatUntil = 0
	st.hunted = false
	st.leftMallAt = 0
	st.huntCooldownUntil = 0
	shout(player, "stash", "STASHED", Items.displayName(itemId) .. "  " .. Format.income(Items.income(itemId, rarity)), rarity)
	sync(player)
end

local function rootOf(player: Player): BasePart?
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if hrp and hrp:IsA("BasePart") then hrp else nil
end

local function ownsForSale(player: Player, st: PlayerState, model: Model): boolean
	return st.carryingUid == model:GetAttribute("Uid") or findSlotOf(houses[st.houseIndex], model) ~= nil
end

local function release(player: Player, st: PlayerState, model: Model)
	if st.carryingUid == model:GetAttribute("Uid") then
		st.carryingUid = nil
		setWalkSpeed(player, false)
		return
	end
	local slot = findSlotOf(houses[st.houseIndex], model)
	if slot then
		slot.item = nil
	end
end

local function buyerFor(seller: Player, price: number): Player?
	local at = rootOf(seller)
	if not at then
		return nil
	end
	local best: Player? = nil
	local bestD = Config.sellRange
	for _, other in Players:GetPlayers() do
		local ost = states[other.UserId]
		local root = rootOf(other)
		if other ~= seller and ost and ost.ready and root and ost.cash >= price then
			local open = offers[other.UserId]
			local free = not open or os.clock() > open.expires
			local d = (root.Position - at.Position).Magnitude
			if free and d < bestD and firstEmptySlot(houses[ost.houseIndex], slotsOf(ost)) then
				best = other
				bestD = d
			end
		end
	end
	return best
end

local function canFence(player: Player, st: PlayerState): boolean
	local root = rootOf(player)
	if not root then
		return false
	end
	local home = houses[st.houseIndex].origin.Position
	return (root.Position - home).Magnitude < 34 or (fencePad ~= nil and (fencePad.Position - root.Position).Magnitude < 16)
end

local function sellModel(player: Player, model: Model, atFence: boolean)
	local st = states[player.UserId]
	if not st or not ownsForSale(player, st, model) then
		return
	end
	local itemId = model:GetAttribute("ItemId") :: string
	local rarity = model:GetAttribute("Rarity") :: string
	local uid = model:GetAttribute("Uid") :: string
	local price = Items.sellValue(itemId, rarity)
	local buyer = if atFence then nil else buyerFor(player, price)
	if buyer then
		offers[buyer.UserId] = { sellerId = player.UserId, uid = uid, price = price, expires = os.clock() + Config.offerSeconds }
		offerEv:FireClient(buyer, {
			seller = player.DisplayName,
			name = Items.displayName(itemId),
			rarity = rarity,
			price = price,
			seconds = Config.offerSeconds,
		})
		shout(player, "sell", "OFFER SENT", buyer.DisplayName .. " can buy it for " .. Format.cash(price), rarity)
		return
	end
	if st.carryingUid == uid and not canFence(player, st) then
		shout(player, "warn", "NO BUYERS HERE", "Take it home, or to the purple fence outside.", "Lot")
		return
	end
	local pay = math.floor(price * Config.fenceCut + 0.5)
	release(player, st, model)
	model:Destroy()
	st.cash += pay
	st.heatUntil = 0
	st.hunted = false
	st.leftMallAt = 0
	st.huntCooldownUntil = 0
	shout(player, "sell", "FENCED", Items.displayName(itemId) .. "  +" .. Format.cash(pay), rarity)
	sync(player)
end

local function answerOffer(buyer: Player, bst: PlayerState, accept: boolean)
	local offer = offers[buyer.UserId]
	offers[buyer.UserId] = nil
	if not offer then
		return
	end
	local seller = Players:GetPlayerByUserId(offer.sellerId)
	local sst = states[offer.sellerId]
	if not seller or not sst then
		return
	end
	if not accept then
		shout(seller, "warn", "NO DEAL", buyer.DisplayName .. " passed.", "Lot")
		return
	end
	local model = findByUid(offer.uid)
	local slot = firstEmptySlot(houses[bst.houseIndex], slotsOf(bst))
	-- Re-check everything: the item may have been swatted, sold or stolen since the offer went out.
	if os.clock() > offer.expires or not model or not slot or bst.cash < offer.price or not ownsForSale(seller, sst, model) then
		shout(buyer, "warn", "DEAL OFF", "That offer is gone.", "Lot")
		return
	end
	local rarity = model:GetAttribute("Rarity") :: string
	local name = Items.displayName(model:GetAttribute("ItemId") :: string)
	release(seller, sst, model)
	bst.cash -= offer.price
	sst.cash += offer.price
	parkInSlot(model, slot, houses[bst.houseIndex], buyer)
	shout(seller, "sell", "SOLD", name .. " to " .. buyer.DisplayName .. "  +" .. Format.cash(offer.price), rarity)
	shout(buyer, "buy", "BOUGHT", name .. " is in your showcase.", rarity)
	sync(seller)
	sync(buyer)
end

local function sellKept(player: Player, uid: string)
	local st = states[player.UserId]
	if not st then
		return
	end
	local idx, rec = findKept(st, uid)
	if not idx or not rec then
		return
	end
	local price = Items.sellValue(rec.itemId, rec.rarity)
	local pay = math.floor(price * Config.fenceCut + 0.5)
	table.remove(st.kept, idx)
	for slot, wornUid in st.worn do
		if wornUid == uid then
			st.worn[slot] = nil
		end
	end
	applyWorn(player)
	st.cash += pay
	shout(player, "sell", "SOLD", Items.displayName(rec.itemId) .. "  +" .. Format.cash(pay), rec.rarity)
	sync(player)
end

local function tryFence(player: Player)
	local st = states[player.UserId]
	if not st or not st.carryingUid then
		return
	end
	local model = findByUid(st.carryingUid)
	if model then
		sellModel(player, model, true)
	end
end

local function teleportToStore(player: Player)
	local char = player.Character
	if not char then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.CFrame = CFrame.lookAt(Vector3.new(0, 6, 214), Vector3.new(0, 8, 160))
	end
end

local function assignHouse(player: Player): House?
	for _, house in houses do
		if house.ownerUserId == 0 then
			house.ownerUserId = player.UserId
			return house
		end
	end
	return nil
end

local function serialize(st: PlayerState): { [string]: any }
	local stash = {}
	for _, slot in houses[st.houseIndex].slots do
		if slot.item then
			table.insert(stash, {
				slot = slot.index,
				itemId = slot.item:GetAttribute("ItemId"),
				rarity = slot.item:GetAttribute("Rarity"),
			})
		end
	end
	return {
		version = 1,
		cash = math.floor(st.cash),
		tier = st.tier,
		door = st.door,
		index = table.clone(st.index),
		hasCoil = st.hasCoil,
		kept = table.clone(st.kept),
		worn = table.clone(st.worn),
		stolenValue = st.stolenValue,
		stealCount = st.stealCount,
		stash = stash,
	}
end

local function restore(player: Player, st: PlayerState, data: { [string]: any })
	st.cash = data.cash or st.cash
	st.tier = math.clamp(data.tier or 1, 1, #Config.houseTiers)
	st.door = data.door or st.door
	st.index = data.index or {}
	st.hasCoil = data.hasCoil == true
	st.worn = data.worn or {}
	st.stolenValue = data.stolenValue or 0
	st.stealCount = data.stealCount or 0
	for _, rec in data.kept or {} do
		if Items.defs[rec.itemId] then
			table.insert(st.kept, rec)
		end
	end
	local house = houses[st.houseIndex]
	if st.tier > 1 then
		Houses.applyTier(house, st.tier)
	end
	for _, rec in data.stash or {} do
		local slot = house.slots[rec.slot]
		if slot and rec.slot <= slotsOf(st) and not slot.item and Items.defs[rec.itemId] then
			local model = ItemFactory.build(rec.itemId, rec.rarity, HttpService:GenerateGUID(false), slot.cframe)
			GameService.bindSteal(model)
			parkInSlot(model, slot, house, player)
		end
	end
end

local function vacate(house: House)
	for _, slot in house.slots do
		if slot.item then
			slot.item:Destroy()
			slot.item = nil
		end
	end
	if house.tier > 1 then
		Houses.applyTier(house, 1)
	end
	Houses.setDoor(house, "Open")
	Houses.refresh(house, nil, {}, 0, 0)
	house.ownerUserId = 0
end

local function beginPlay(player: Player)
	local st = states[player.UserId]
	if not st then
		return
	end
	st.ready = true
	teleportToStore(player)
	giveSlap(player)
	if st.hasCoil then
		giveCoil(player)
	end
	st.shownHint = true
	applyWorn(player)
	sync(player)
end

function GameService.onPlayer(player: Player)
	local house = assignHouse(player)
	if not house then
		player:Kick("This lot is full. Hop into another server.")
		return
	end
	local data, status = PlayerData.load(player.UserId)
	if not player.Parent then
		PlayerData.save(player.UserId, nil, true)
		vacate(house)
		return
	end
	local fresh: PlayerState = {
		cash = Config.startingCash,
		tier = 1,
		door = "Open",
		houseIndex = house.index,
		index = {},
		carryingUid = nil,
		shownHint = false,
		ready = false,
		hasCoil = false,
		coilOn = false,
		lastSlap = 0,
		kept = {},
		worn = {},
		stolenValue = 0,
		stealCount = 0,
		heatUntil = 0,
		hunted = false,
		leftMallAt = 0,
		sprintUntil = 0,
		huntStartedAt = 0,
		lastSeenAt = 0,
		huntCooldownUntil = 0,
		sprintHeld = false,
		slideUntil = 0,
		bhopUntil = 0,
		bhopStacks = 0,
	}
	lastCall[player.UserId] = {}
	states[player.UserId] = fresh
	if data then
		restore(player, fresh, data)
	end
	Houses.setDoor(house, fresh.door)
	if status == "failed" then
		shout(player, "warn", "SAVES ARE DOWN", "You can play, but this session won't be saved. Rejoin in a few minutes.", "Hot")
	end
	if status == "ok" then
		task.spawn(function()
			-- Random first delay so live servers do not all write at the same moment.
			task.wait(math.random() * Config.saveInterval)
			while states[player.UserId] == fresh do
				PlayerData.save(player.UserId, serialize(fresh), false)
				task.wait(Config.saveInterval)
			end
		end)
	end
	player.CharacterAdded:Connect(function()
		task.wait(0.15)
		local st = states[player.UserId]
		if st and st.carryingUid then
			dropCarry(player, false)
		end
		if st then
			st.coilOn = false
		end
		if st and st.ready then
			teleportToStore(player)
			setWalkSpeed(player, false)
			giveSlap(player)
			if st.hasCoil then
				giveCoil(player)
			end
			applyWorn(player)
		end
		sync(player)
	end)

	local function whenReady()
		if player.Presence ~= Enum.PlayerPresence.Connected then
			return
		end
		if player.Character then
			beginPlay(player)
		else
			player.CharacterAdded:Wait()
			beginPlay(player)
		end
	end

	if player.Presence == Enum.PlayerPresence.Connected then
		task.spawn(whenReady)
	else
		local conn: RBXScriptConnection
		conn = player:GetPropertyChangedSignal("Presence"):Connect(function()
			if player.Presence == Enum.PlayerPresence.Connected then
				conn:Disconnect()
				whenReady()
			end
		end)
	end
	sync(player)
end

function GameService.onLeave(player: Player)
	local st = states[player.UserId]
	if not st then
		return
	end
	if st.carryingUid then
		local model = findByUid(st.carryingUid)
		if model then
			model:Destroy()
		end
	end
	local data = serialize(st)
	states[player.UserId] = nil
	lastCall[player.UserId] = nil
	offers[player.UserId] = nil
	stealBusy[player.UserId] = nil
	padBusy[player.UserId] = nil
	detectorPing[player.UserId] = nil
	bumpAt[player.UserId] = nil
	vacate(houses[st.houseIndex])
	task.spawn(PlayerData.save, player.UserId, data, true)
end

local function bindAction(context: Instance, name: string, key: Enum.KeyCode, pad: Enum.KeyCode)
	if context:FindFirstChild(name) then
		return
	end
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	action.Parent = context
	local kb = Instance.new("InputBinding")
	kb.Name = "KeyboardBinding"
	kb.KeyCode = key
	kb.Parent = action
	local gp = Instance.new("InputBinding")
	gp.Name = "GamepadBinding"
	gp.KeyCode = pad
	gp.Parent = action
	local touch = Instance.new("InputBinding")
	touch.Name = "TouchBinding"
	touch.Parent = action
end

local function ensureInputs()
	local inputs = ReplicatedStorage:FindFirstChild("Inputs")
	if not inputs then
		inputs = Instance.new("Folder")
		inputs.Name = "Inputs"
		inputs.Parent = ReplicatedStorage
	end
	local context = inputs:FindFirstChild("PlayContext")
	if not context then
		context = Instance.new("InputContext")
		context.Name = "PlayContext"
		context.Priority = 2000
		context.Parent = inputs
	end
	bindAction(context, "Steal", Enum.KeyCode.E, Enum.KeyCode.ButtonX)
	bindAction(context, "Slap", Enum.KeyCode.F, Enum.KeyCode.ButtonB)
	bindAction(context, "Keep", Enum.KeyCode.R, Enum.KeyCode.ButtonY)
	bindAction(context, "Use", Enum.KeyCode.Q, Enum.KeyCode.ButtonL3)
	bindAction(context, "Sprint", Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL2)
	bindAction(context, "Slide", Enum.KeyCode.C, Enum.KeyCode.ButtonL1)
end

local function wanderShoppers()
	local world = workspace:FindFirstChild("HotLotWorld")
	local folder = world and world:FindFirstChild("Shoppers")
	if not folder then
		return
	end
	local spots = {
		Vector3.new(0, 3, 120),
		Vector3.new(0, 3, 40),
		Vector3.new(0, 3, -40),
		Vector3.new(0, 3, -120),
		Vector3.new(80, 3, 0),
		Vector3.new(-80, 3, 0),
		Vector3.new(140, 3, 0),
		Vector3.new(-140, 3, 0),
		Vector3.new(90, 3, 90),
		Vector3.new(-90, 3, 90),
		Vector3.new(90, 3, -90),
		Vector3.new(-90, 3, -90),
		Vector3.new(40, 3, 40),
		Vector3.new(-40, 3, -40),
	}
	for _, model in folder:GetChildren() do
		if model:IsA("Model") then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then
				task.spawn(function()
					while model.Parent and hum.Parent do
						local dest = spots[rng:NextInteger(1, #spots)]
						hum:MoveTo(dest)
						hum.MoveToFinished:Wait()
						task.wait(rng:NextNumber(0.4, 1.6))
					end
				end)
			end
		end
	end
end

function GameService.start(builtShelves: { Shelf }, builtHouses: { House }, builtFence: BasePart)
	shelves = builtShelves
	houses = builtHouses
	fencePad = builtFence

	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
	hudSync = remote("HudSync")
	banner = remote("Banner")
	local toggleDoor = remote("ToggleDoor")
	local upgradeHouse = remote("UpgradeHouse")
	offerEv = remote("Offer")
	local sellSlot = remote("SellSlot")
	remote("RequestHud")
	local requestSteal = remote("RequestSteal")
	local requestSlap = remote("RequestSlap")
	local buyCoil = remote("BuyCoil")
	local requestKeep = remote("RequestKeep")
	local requestWear = remote("RequestWear")
	local requestUse = remote("RequestUse")
	local sellKeptEv = remote("SellKept")
	local requestSprint = remote("RequestSprint")
	local requestSlide = remote("RequestSlide")
	local requestBhop = remote("RequestBhop")
	ensureInputs()

	fillStore()
	wanderShoppers()

	Players.PlayerAdded:Connect(GameService.onPlayer)
	Players.PlayerRemoving:Connect(GameService.onLeave)
	for _, p in Players:GetPlayers() do
		task.spawn(GameService.onPlayer, p)
	end
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			GameService.onLeave(p)
		end
		PlayerData.flush(25)
	end)

	listen(toggleDoor, 0.25, function(player, st)
		st.door = if st.door == "Open" then "Friends" elseif st.door == "Friends" then "Locked" else "Open"
		Houses.setDoor(houses[st.houseIndex], st.door)
		shout(player, "door", string.upper(st.door), "Lock is always free.", if st.door == "Locked" then "Hot" else "Clean")
		sync(player)
	end)

	listen(upgradeHouse, 0.5, function(player, st)
		local tier = Config.houseTiers[st.tier + 1]
		if not st.ready or not tier then
			return
		end
		if st.cash < tier.price then
			shout(player, "warn", "NOT YET", tier.name .. " needs " .. Format.cash(tier.price - st.cash) .. " more.", "Lot")
			return
		end
		st.cash -= tier.price
		st.tier += 1
		Houses.applyTier(houses[st.houseIndex], st.tier)
		shout(player, "shop", string.upper(tier.name), tier.slots .. " showcases, and your stash earns more.", "Night")
		sync(player)
	end)

	listen(buyCoil, 0.5, function(player, st)
		if st.hasCoil then
			return
		end
		if st.cash < Config.speedCoilPrice then
			shout(player, "warn", "NOT YET", "Speed Coil needs " .. Format.cash(Config.speedCoilPrice - st.cash) .. " more.", "Lot")
			return
		end
		st.cash -= Config.speedCoilPrice
		st.hasCoil = true
		giveCoil(player)
		shout(player, "shop", "SPEED COIL", "Equip it to sprint the aisles.", "Rare")
		sync(player)
	end)

	listen(sellSlot, 0.4, function(player, st, slotIndex)
		if not st.ready then
			return
		end
		local model: Model? = nil
		if st.carryingUid then
			model = findByUid(st.carryingUid)
		elseif typeof(slotIndex) == "number" then
			local slot = houses[st.houseIndex].slots[slotIndex]
			model = slot and slot.item
		end
		if model then
			sellModel(player, model, false)
		else
			shout(player, "warn", "NOTHING TO SELL", "Pick a full showcase, or carry some loot.", "Lot")
		end
	end)

	listen(offerEv, 0.3, function(player, st, accept)
		answerOffer(player, st, accept == true)
	end)

	listen(remote("RequestHud"), 0.5, function(player)
		sync(player)
	end)

	listen(requestSteal, 0.1, function(player, _, uid)
		local model = if typeof(uid) == "string" then findByUid(uid) else nil
		if model then
			GameService.trySteal(player, model)
		end
	end)

	requestSprint.OnServerEvent:Connect(function(player: Player, held: any)
		local st = states[player.UserId]
		if not st or typeof(held) ~= "boolean" then
			return
		end
		st.sprintHeld = held
		setWalkSpeed(player, st.carryingUid ~= nil)
	end)

	requestSlide.OnServerEvent:Connect(function(player: Player)
		local st = states[player.UserId]
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not st or not hum or not st.sprintHeld or hum.MoveDirection.Magnitude < 0.2 then
			return
		end
		local now = os.clock()
		if now < st.slideUntil then
			return
		end
		st.slideUntil = now + 0.55
		setWalkSpeed(player, st.carryingUid ~= nil)
	end)

	requestBhop.OnServerEvent:Connect(function(player: Player)
		local st = states[player.UserId]
		if not st or not st.sprintHeld then
			return
		end
		local now = os.clock()
		if now - (st.bhopUntil - 0.35) < 0.12 then
			return
		end
		st.bhopStacks = math.min(4, st.bhopStacks + 1)
		st.bhopUntil = now + 0.4
		setWalkSpeed(player, st.carryingUid ~= nil)
	end)

	listen(requestSlap, 0.2, function(player)
		GameService.trySlap(player)
	end)

	listen(requestKeep, 0.3, function(player, st)
		local root = rootOf(player)
		if not st.ready or not root then
			return
		end
		if (houses[st.houseIndex].keepPad.Position - root.Position).Magnitude <= 14 then
			tryKeep(player)
		else
			shout(player, "warn", "GO HOME", "Keep loot on the blue KEEP pad at your house.", "Lot")
		end
	end)

	listen(requestWear, 0.2, function(player, _, uid)
		if typeof(uid) == "string" then
			tryWear(player, uid)
		end
	end)

	listen(requestUse, 0.5, function(player, _, uid)
		if uid == nil or typeof(uid) == "string" then
			tryUse(player, uid)
		end
	end)

	listen(sellKeptEv, 0.35, function(player, _, uid)
		if typeof(uid) == "string" then
			sellKept(player, uid)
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
						heat = math.max(0, st.heatUntil - os.clock()),
					})
				end
			end
		end

		for _, player in Players:GetPlayers() do
			local st = states[player.UserId]
			if not st or not st.ready or stealBusy[player.UserId] or padBusy[player.UserId] then
				continue
			end
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			if not (hrp and hrp:IsA("BasePart")) then
				continue
			end

			if st.carryingUid then
				local house = houses[st.houseIndex]
				if house and (house.pad.Position - hrp.Position).Magnitude < Config.padRadius then
					padBusy[player.UserId] = true
					tryStash(player)
					task.delay(0.6, function()
						padBusy[player.UserId] = nil
					end)
				elseif house and (house.keepPad.Position - hrp.Position).Magnitude < Config.padRadius then
					padBusy[player.UserId] = true
					tryKeep(player)
					task.delay(0.6, function()
						padBusy[player.UserId] = nil
					end)
				elseif fencePad and (fencePad.Position - hrp.Position).Magnitude < 8 then
					padBusy[player.UserId] = true
					tryFence(player)
					task.delay(0.6, function()
						padBusy[player.UserId] = nil
					end)
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.45)
			updateFlexTags()
			updateFlexBoard()
			tickGuards()
			tickDetectors()
			tickBumps()
			tickHeatLook()
			for _, player in Players:GetPlayers() do
				local st = states[player.UserId]
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if st and st.bhopStacks > 0 and os.clock() > st.bhopUntil then
					st.bhopStacks = 0
				end
				if st and st.hunted then
					local now = os.clock()
					local inMall = hrp and hrp:IsA("BasePart") and math.abs(hrp.Position.X) < 230 and math.abs(hrp.Position.Z) < 200
					if not inMall then
						if st.leftMallAt == 0 then
							st.leftMallAt = now
						elseif now - st.leftMallAt > 4 then
							endHunt(player, st, true)
						end
					elseif hrp and hrp:IsA("BasePart") then
						st.leftMallAt = 0
						local seen = false
						local dist = 999
						for guard, target in guardChase do
							if target == player then
								local root = guard:FindFirstChild("HumanoidRootPart")
								if root and root:IsA("BasePart") then
									dist = math.min(dist, (root.Position - hrp.Position).Magnitude)
									local origin = root.Position + Vector3.new(0, 1.6, 0)
									local goal = hrp.Position + Vector3.new(0, 1.2, 0)
									local params = RaycastParams.new()
									params.FilterType = Enum.RaycastFilterType.Exclude
									local ignore: { Instance } = { guard }
									if player.Character then
										table.insert(ignore, player.Character)
									end
									local world = workspace:FindFirstChild("HotLotWorld")
									if world then
										local loot = world:FindFirstChild("Loot")
										local shoppers = world:FindFirstChild("Shoppers")
										if loot then
											table.insert(ignore, loot)
										end
										if shoppers then
											table.insert(ignore, shoppers)
										end
									end
									params.FilterDescendantsInstances = ignore
									local hit = workspace:Raycast(origin, goal - origin, params)
									if hit == nil or (hit.Position - goal).Magnitude < 3.5 then
										seen = true
									end
								end
							end
						end
						if seen then
							st.lastSeenAt = now
						end
						local carrying = st.carryingUid ~= nil
						local lost = (now - st.lastSeenAt) >= Config.chaseLoseSight and dist >= Config.chaseLoseDistance
						local timedOut = (now - st.huntStartedAt) >= (if carrying then Config.chaseMaxCarry else Config.chaseMaxEmpty)
						if lost or timedOut then
							endHunt(player, st, true)
						else
							st.heatUntil = now + 4
						end
					end
				end
				if st then
					setWalkSpeed(player, st.carryingUid ~= nil)
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.shelfRespawn)
			fillStore()
		end
	end)

	print("[Hot Lot] server live — hunt, swat, stash, keep, flex, sell")
end

return GameService
