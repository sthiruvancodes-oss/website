--!strict

export type GunDef = {
	id: string,
	name: string,
	kind: "pistol" | "shotgun" | "rifle",
	damage: number,
	pellets: number,
	spread: number,
	rpm: number,
	magSize: number,
	reserve: number,
	reload: number,
	adsFov: number,
	price: number,
	auto: boolean,
}

local Guns: { [string]: GunDef } = {
	Kestrel = {
		id = "Kestrel",
		name = "Kestrel",
		kind = "pistol",
		damage = 28,
		pellets = 1,
		spread = 0.012,
		rpm = 280,
		magSize = 9,
		reserve = 36,
		reload = 1.7,
		adsFov = 58,
		price = 0,
		auto = false,
	},
	Hearth = {
		id = "Hearth",
		name = "Hearth",
		kind = "shotgun",
		damage = 16,
		pellets = 6,
		spread = 0.055,
		rpm = 72,
		magSize = 5,
		reserve = 20,
		reload = 2.4,
		adsFov = 62,
		price = 250,
		auto = false,
	},
	Ashwood = {
		id = "Ashwood",
		name = "Ashwood",
		kind = "rifle",
		damage = 32,
		pellets = 1,
		spread = 0.008,
		rpm = 520,
		magSize = 24,
		reserve = 72,
		reload = 2.2,
		adsFov = 48,
		price = 400,
		auto = true,
	},
}

local order = { "Kestrel", "Hearth", "Ashwood" }

local function get(id: string): GunDef
	return Guns[id] or Guns.Ashwood
end

return {
	All = Guns,
	Order = order,
	get = get,
}
