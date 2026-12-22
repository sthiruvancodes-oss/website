--!strict

local Config = {
	maxPlayers = 8,
	startingCash = 0,
	indexBonus = 60,
	incomeTick = 0.5,
	saveInterval = 120,
	shelfRespawn = 8,
	lootLive = 196,
	dropLive = 30,
	promptHold = 0,
	ringRadius = 340,
	carryWalkSpeed = 14,
	defaultWalkSpeed = 16,
	sprintWalkSpeed = 24,
	carrySprintSpeed = 20,
	slideSpeed = 30,
	bhopBonus = 1.6,
	bhopMax = 6,
	speedCoilWalk = 28,
	speedCoilPrice = 140,
	fenceCut = 0.75,
	slapRange = 9,
	slapCooldown = 1.05,
	slapForce = 62,
	maxKeep = 8,
	flexRadius = 12,
	guardCatch = 8.6,
	alarmSeconds = 36,
	heatCarrySlow = 14,
	guardSpeed = 17.4,
	guardPatrol = 11,
	guardSight = 320,
	chaseLoseSight = 3.6,
	chaseLoseDistance = 32,
	chaseMaxEmpty = 18,
	chaseMaxCarry = 26,
	chaseCooldown = 5,
	guardRest = 0.7,
	grabLockout = 2.2,
	padRadius = 6,
	sellRange = 30,
	offerSeconds = 15,
	detectorSlow = 8,
	bumpRange = 3.5,
	bumpSpeed = 20,
}

export type HouseTier = {
	name: string,
	price: number,
	slots: number,
	incomeMul: number,
}

-- Bought in order. Every tier keeps the same footprint, so showcase positions never move.
Config.houseTiers = {
	{ name = "Starter Brick", price = 0, slots = 3, incomeMul = 1 },
	{ name = "Modern Loft", price = 1500, slots = 5, incomeMul = 1.15 },
	{ name = "Glass Villa", price = 12000, slots = 7, incomeMul = 1.35 },
	{ name = "Gold Mansion", price = 75000, slots = 9, incomeMul = 1.6 },
} :: { HouseTier }

Config.rarities = { "Lot", "Clean", "Rare", "Hot", "Night" }

Config.rarityWeight = {
	Lot = 42,
	Clean = 28,
	Rare = 18,
	Hot = 9,
	Night = 3,
}

Config.rarityValue = {
	Lot = 18,
	Clean = 40,
	Rare = 90,
	Hot = 180,
	Night = 360,
}

Config.rarityIncome = {
	Lot = 1.2,
	Clean = 2.8,
	Rare = 6.5,
	Hot = 14,
	Night = 30,
}

function Config.oddsText(): string
	local total = 0
	for _, name in Config.rarities do
		total += Config.rarityWeight[name]
	end
	local bits = {}
	for _, name in Config.rarities do
		local pct = math.floor((Config.rarityWeight[name] / total) * 100 + 0.5)
		table.insert(bits, string.upper(name) .. " " .. tostring(pct) .. "%")
	end
	return table.concat(bits, "   ")
end

return Config
