--!strict

local CarKits = require(script.Parent.CarKits)
local Config = require(script.Parent.Config)
local Theme = require(script.Parent.Theme)

export type Rarity = "Lot" | "Clean" | "Rare" | "Hot" | "Night"
export type CarId = "Pint" | "Thunder" | "Dart" | "Loaf"
export type DoorState = "Open" | "Friends" | "Locked"

export type CarRecord = {
	uid: string,
	carId: string,
	rarity: string,
	livery: string?,
}

local Cars = {}

Cars.order = { "Pint", "Thunder", "Dart", "Loaf" } :: { CarId }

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
	return "Hatch"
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

function Cars.bodyColor(carId: string, rarity: string, liveryColor: Color3?): Color3
	if liveryColor then
		return liveryColor
	end
	local kit = CarKits[carId]
	local base = Color3.fromRGB(180, 180, 180)
	if kit then
		for _, part in kit.parts do
			if part.role == "body" then
				base = Color3.new(part.color[1], part.color[2], part.color[3])
				break
			end
		end
	end
	if rarity == "Lot" then
		return base
	end
	local tint = Theme.rarityColor(rarity)
	return base:Lerp(tint, 0.55)
end

return Cars
