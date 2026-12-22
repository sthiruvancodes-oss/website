--!strict

local CarKits = require(script.Parent.CarKits)
local Config = require(script.Parent.Config)
local Theme = require(script.Parent.Theme)

export type Rarity = "Lot" | "Clean" | "Rare" | "Hot" | "Night"
export type CarId = "Apex" | "Blade" | "Sable" | "Rhea" | "Thunder"
export type DoorState = "Open" | "Friends" | "Locked"

export type CarRecord = {
	uid: string,
	carId: string,
	rarity: string,
	livery: string?,
}

local Cars = {}

Cars.order = { "Apex", "Blade", "Sable", "Rhea", "Thunder" } :: { CarId }

function Cars.kit(carId: string)
	return CarKits[carId]
end

function Cars.displayName(carId: string): string
	local kit = CarKits[carId]
	if kit then
		return kit.displayName
	end
	return carId
end

function Cars.house(carId: string): string
	local kit = CarKits[carId]
	if kit then
		return kit.house
	end
	return "?"
end

function Cars.className(carId: string): string
	local kit = CarKits[carId]
	if kit then
		return kit.className
	end
	return "Sport"
end

function Cars.income(carId: string, rarity: string): number
	local base = Config.rarityIncome[rarity] or 2
	local mul = Config.classIncomeMul[Cars.className(carId)] or 1
	return math.floor(base * mul * 10 + 0.5) / 10
end

function Cars.rollRarity(rng: Random): string
	local total = 0
	for _, name in Config.rarities do
		total += Config.rarityWeight[name]
	end
	local pick = rng:NextNumber(0, total)
	local acc = 0
	for _, name in Config.rarities do
		acc += Config.rarityWeight[name]
		if pick <= acc then
			return name
		end
	end
	return "Lot"
end

function Cars.rollCarId(rng: Random): string
	return Cars.order[rng:NextInteger(1, #Cars.order)]
end

Cars.paint = {
	Apex = Color3.fromRGB(18, 71, 158),
	Blade = Color3.fromRGB(199, 26, 20),
	Sable = Color3.fromRGB(148, 153, 163),
	Rhea = Color3.fromRGB(224, 199, 41),
	Thunder = Color3.fromRGB(158, 18, 18),
}

function Cars.bodyColor(carId: string, rarity: string, liveryColor: Color3?): Color3
	if liveryColor then
		return liveryColor
	end
	local base = Cars.paint[carId] or Color3.fromRGB(240, 240, 245)
	if rarity == "Lot" or rarity == "Clean" then
		return base
	end
	return base:Lerp(Theme.rarityColor(rarity), 0.18)
end

return Cars
