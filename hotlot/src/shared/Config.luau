--!strict

local Config = {
	maxPlayers = 6,
	startingCash = 0,
	startingBays = 3,
	maxBays = 4,
	extraBayPrice = 180,
	giftPrice = 25,
	indexBonus = 75,
	incomeTick = 0.25,
	lotRespawn = 7,
	stallCount = 8,
	promptHold = 0.3,
	ringRadius = 118,
	lotSize = Vector3.new(72, 1, 56),
}

Config.rarities = { "Lot", "Clean", "Rare", "Hot", "Night" }

Config.rarityWeight = {
	Lot = 42,
	Clean = 28,
	Rare = 18,
	Hot = 9,
	Night = 3,
}

Config.rarityIncome = {
	Lot = 2,
	Clean = 5,
	Rare = 12,
	Hot = 28,
	Night = 64,
}

Config.classIncomeMul = {
	Hatch = 1,
	Muscle = 1.15,
	Sport = 1.25,
	Van = 1.1,
}

Config.drive = {
	Pint = { maxSpeed = 52, torque = 14000, turn = 2.6 },
	Thunder = { maxSpeed = 74, torque = 24000, turn = 1.55 },
	Dart = { maxSpeed = 98, torque = 19000, turn = 2.9 },
	Loaf = { maxSpeed = 44, torque = 17000, turn = 1.35 },
}

Config.liveries = {
	{
		id = "Mint",
		name = "Lot Mint",
		price = 40,
		color = Color3.fromRGB(140, 210, 150),
	},
	{
		id = "Cream",
		name = "Clean Cream",
		price = 55,
		color = Color3.fromRGB(240, 228, 200),
	},
	{
		id = "Hot",
		name = "Hot Orange",
		price = 80,
		color = Color3.fromRGB(255, 120, 40),
	},
	{
		id = "Night",
		name = "Night Violet",
		price = 110,
		color = Color3.fromRGB(120, 80, 210),
	},
}

return Config
