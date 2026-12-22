--!strict

local Config = require(script.Parent.Config)
local Theme = require(script.Parent.Theme)

export type ItemId =
	"VyxLip"
	| "RoodeTint"
	| "RoodeBlush"
	| "VyxPalette"
	| "LumaPerfume"
	| "VyxMascara"
	| "VyxLiner"
	| "RoodeFoundation"
	| "LumaHighlight"
	| "VyxSpray"
	| "RoodeLipOil"
	| "LumaNails"
	| "VyxBrow"
	| "VyxPrimer"
	| "RoodePowder"
	| "LumaConcealer"
	| "VyxShadow"
	| "RoodeSetting"
	| "LumaMist"
	| "VyxGloss"
	| "RoodeBronzer"
	| "LumaSerum"
	| "VyxPencil"
	| "RoodeStick"
	| "LumaCompact"
	| "Mbox"
	| "MboxPad"
	| "gameStation"
	| "gameStationGo"
	| "NexPhone"
	| "BoomCans"
	| "CourtKicks"
	| "NightKicks"
	| "StrideHigh"
	| "KovaRunners"
	| "SilkBag"
	| "MiniBag"
	| "LouveTote"
	| "OroBag"
	| "GoldWatch"
	| "RopeChain"
	| "MirrorShades"
	| "GoldFrames"
	| "LeatherJacket"
	| "PufferCoat"
	| "RidgeShell"
	| "LouveTrack"
	| "OroScarf"
	| "SilkSlip"
	| "VelvetGown"
	| "LouveMini"
	| "OroMidi"
	| "SatinWrap"
	| "VelvetCocktail"
	| "OroSequin"
	| "SatinHalter"
	| "LouveBlazer"
	| "VelvetColumn"
	| "SilkCami"
	| "VelvetWrapMidi"
	| "OroOffShoulder"
	| "SatinTea"
	| "LouveShirt"
	| "VelvetRuffle"
	| "OroMermaid"
	| "PlushBear"
	| "PlushBunny"
	| "BlockCastle"
	| "ToyRacer"
	| "ActionHero"
	| "PuzzleCube"
	| "MiniRobot"
	| "DollSet"
	| "PlushDino"
	| "PlushCat"
	| "ToyBlocks"
	| "BoardQuest"
	| "MiniDrone"
	| "YoGlow"
	| "PlushUnicorn"
	| "ToySkate"
	| "DollHouse"
	| "SlimeTub"
	| "RobotDog"
	| "PlushFox"
	| "CrispBag"
	| "EnergyCan"

export type ItemDef = {
	id: ItemId,
	name: string,
	brand: string,
	kind: string,
	rarity: string,
	valueMul: number,
	stores: { string },
}

local Items = {}

Items.order = {
	"VyxLip",
	"RoodeTint",
	"RoodeBlush",
	"VyxPalette",
	"LumaPerfume",
	"VyxMascara",
	"VyxLiner",
	"RoodeFoundation",
	"LumaHighlight",
	"VyxSpray",
	"RoodeLipOil",
	"LumaNails",
	"VyxBrow",
	"VyxPrimer",
	"RoodePowder",
	"LumaConcealer",
	"VyxShadow",
	"RoodeSetting",
	"LumaMist",
	"VyxGloss",
	"RoodeBronzer",
	"LumaSerum",
	"VyxPencil",
	"RoodeStick",
	"LumaCompact",
	"Mbox",
	"MboxPad",
	"gameStation",
	"gameStationGo",
	"NexPhone",
	"BoomCans",
	"CourtKicks",
	"NightKicks",
	"StrideHigh",
	"KovaRunners",
	"SilkBag",
	"MiniBag",
	"LouveTote",
	"OroBag",
	"GoldWatch",
	"RopeChain",
	"MirrorShades",
	"GoldFrames",
	"LeatherJacket",
	"PufferCoat",
	"RidgeShell",
	"LouveTrack",
	"OroScarf",
	"SilkSlip",
	"VelvetGown",
	"LouveMini",
	"OroMidi",
	"SatinWrap",
	"VelvetCocktail",
	"OroSequin",
	"SatinHalter",
	"LouveBlazer",
	"VelvetColumn",
	"SilkCami",
	"VelvetWrapMidi",
	"OroOffShoulder",
	"SatinTea",
	"LouveShirt",
	"VelvetRuffle",
	"OroMermaid",
	"PlushBear",
	"PlushBunny",
	"BlockCastle",
	"ToyRacer",
	"ActionHero",
	"PuzzleCube",
	"MiniRobot",
	"DollSet",
	"PlushDino",
	"PlushCat",
	"ToyBlocks",
	"BoardQuest",
	"MiniDrone",
	"YoGlow",
	"PlushUnicorn",
	"ToySkate",
	"DollHouse",
	"SlimeTub",
	"RobotDog",
	"PlushFox",
	"CrispBag",
	"EnergyCan",
} :: { ItemId }

Items.defs = {
	VyxLip = { id = "VyxLip", name = "Vyx Lip Lacquer", brand = "VYX", kind = "Beauty", rarity = "Lot", valueMul = 0.8, stores = { "GLOW", "VELVET" } },
	RoodeTint = { id = "RoodeTint", name = "Roode Peptide Tint", brand = "ROODE", kind = "Beauty", rarity = "Clean", valueMul = 1.0, stores = { "GLOW", "VELVET" } },
	RoodeBlush = { id = "RoodeBlush", name = "Roode Pocket Blush", brand = "ROODE", kind = "Beauty", rarity = "Rare", valueMul = 1.15, stores = { "GLOW", "VELVET" } },
	VyxPalette = { id = "VyxPalette", name = "Vyx Night Palette", brand = "VYX", kind = "Beauty", rarity = "Hot", valueMul = 1.25, stores = { "GLOW", "VELVET" } },
	LumaPerfume = { id = "LumaPerfume", name = "Luma Glass Perfume", brand = "LUMA", kind = "Beauty", rarity = "Rare", valueMul = 1.2, stores = { "GLOW", "VELVET" } },
	VyxMascara = { id = "VyxMascara", name = "Vyx Lash Ink", brand = "VYX", kind = "Beauty", rarity = "Clean", valueMul = 1.05, stores = { "GLOW", "VELVET" } },
	VyxLiner = { id = "VyxLiner", name = "Vyx Wing Liner", brand = "VYX", kind = "Beauty", rarity = "Lot", valueMul = 0.9, stores = { "GLOW", "VELVET" } },
	RoodeFoundation = { id = "RoodeFoundation", name = "Roode Skin Veil", brand = "ROODE", kind = "Beauty", rarity = "Rare", valueMul = 1.2, stores = { "GLOW", "VELVET" } },
	LumaHighlight = { id = "LumaHighlight", name = "Luma Glow Stick", brand = "LUMA", kind = "Beauty", rarity = "Rare", valueMul = 1.25, stores = { "GLOW", "VELVET" } },
	VyxSpray = { id = "VyxSpray", name = "Vyx Set Mist", brand = "VYX", kind = "Beauty", rarity = "Clean", valueMul = 1.0, stores = { "GLOW", "VELVET" } },
	RoodeLipOil = { id = "RoodeLipOil", name = "Roode Lip Oil", brand = "ROODE", kind = "Beauty", rarity = "Hot", valueMul = 1.3, stores = { "GLOW", "VELVET" } },
	LumaNails = { id = "LumaNails", name = "Luma Nail Lacquer", brand = "LUMA", kind = "Beauty", rarity = "Clean", valueMul = 0.95, stores = { "GLOW", "VELVET" } },
	VyxBrow = { id = "VyxBrow", name = "Vyx Brow Gel", brand = "VYX", kind = "Beauty", rarity = "Lot", valueMul = 0.85, stores = { "GLOW", "VELVET" } },
	VyxPrimer = { id = "VyxPrimer", name = "Vyx Prep Primer", brand = "VYX", kind = "Beauty", rarity = "Clean", valueMul = 1.05, stores = { "GLOW", "VELVET" } },
	RoodePowder = { id = "RoodePowder", name = "Roode Soft Powder", brand = "ROODE", kind = "Beauty", rarity = "Rare", valueMul = 1.15, stores = { "GLOW", "VELVET" } },
	LumaConcealer = { id = "LumaConcealer", name = "Luma Cover Stick", brand = "LUMA", kind = "Beauty", rarity = "Clean", valueMul = 1.0, stores = { "GLOW", "VELVET" } },
	VyxShadow = { id = "VyxShadow", name = "Vyx Shadow Stick", brand = "VYX", kind = "Beauty", rarity = "Hot", valueMul = 1.3, stores = { "GLOW", "VELVET" } },
	RoodeSetting = { id = "RoodeSetting", name = "Roode Set Mist", brand = "ROODE", kind = "Beauty", rarity = "Rare", valueMul = 1.2, stores = { "GLOW", "VELVET" } },
	LumaMist = { id = "LumaMist", name = "Luma Face Mist", brand = "LUMA", kind = "Beauty", rarity = "Lot", valueMul = 0.9, stores = { "GLOW", "VELVET" } },
	VyxGloss = { id = "VyxGloss", name = "Vyx Glass Gloss", brand = "VYX", kind = "Beauty", rarity = "Hot", valueMul = 1.3, stores = { "GLOW", "VELVET" } },
	RoodeBronzer = { id = "RoodeBronzer", name = "Roode Warm Bronzer", brand = "ROODE", kind = "Beauty", rarity = "Rare", valueMul = 1.2, stores = { "GLOW", "VELVET" } },
	LumaSerum = { id = "LumaSerum", name = "Luma Dew Serum", brand = "LUMA", kind = "Beauty", rarity = "Rare", valueMul = 1.25, stores = { "GLOW", "VELVET" } },
	VyxPencil = { id = "VyxPencil", name = "Vyx Brow Pencil", brand = "VYX", kind = "Beauty", rarity = "Clean", valueMul = 1.0, stores = { "GLOW", "VELVET" } },
	RoodeStick = { id = "RoodeStick", name = "Roode Blush Stick", brand = "ROODE", kind = "Beauty", rarity = "Hot", valueMul = 1.3, stores = { "GLOW", "VELVET" } },
	LumaCompact = { id = "LumaCompact", name = "Luma Glow Compact", brand = "LUMA", kind = "Beauty", rarity = "Night", valueMul = 1.55, stores = { "GLOW", "VELVET" } },
	Mbox = { id = "Mbox", name = "Mbox Series", brand = "MBOX", kind = "Tech", rarity = "Hot", valueMul = 1.45, stores = { "CIRCUIT", "ARCADE" } },
	MboxPad = { id = "MboxPad", name = "Mbox Pad", brand = "MBOX", kind = "Tech", rarity = "Clean", valueMul = 0.95, stores = { "CIRCUIT", "ARCADE" } },
	gameStation = { id = "gameStation", name = "gameStation 5", brand = "GAMESTATION", kind = "Tech", rarity = "Night", valueMul = 1.55, stores = { "CIRCUIT", "ARCADE" } },
	gameStationGo = { id = "gameStationGo", name = "gameStation Go", brand = "GAMESTATION", kind = "Tech", rarity = "Hot", valueMul = 1.3, stores = { "CIRCUIT", "ARCADE" } },
	NexPhone = { id = "NexPhone", name = "Nex Pocket Phone", brand = "NEX", kind = "Tech", rarity = "Rare", valueMul = 1.3, stores = { "CIRCUIT", "PULSE" } },
	BoomCans = { id = "BoomCans", name = "Boom Studio Cans", brand = "BOOM", kind = "Tech", rarity = "Clean", valueMul = 1.1, stores = { "SOUND", "CIRCUIT", "PULSE" } },
	CourtKicks = { id = "CourtKicks", name = "Court Kicks", brand = "COURT", kind = "Fashion", rarity = "Clean", valueMul = 1.05, stores = { "KICKS", "COURT" } },
	NightKicks = { id = "NightKicks", name = "Night Court Kicks", brand = "COURT", kind = "Fashion", rarity = "Rare", valueMul = 1.25, stores = { "KICKS", "COURT" } },
	StrideHigh = { id = "StrideHigh", name = "Stride High Tops", brand = "STRIDE", kind = "Fashion", rarity = "Rare", valueMul = 1.3, stores = { "KICKS", "COURT" } },
	KovaRunners = { id = "KovaRunners", name = "Kova Foam Runners", brand = "KOVA", kind = "Fashion", rarity = "Hot", valueMul = 1.45, stores = { "KICKS", "COURT" } },
	SilkBag = { id = "SilkBag", name = "Silk Handbag", brand = "BAGS", kind = "Fashion", rarity = "Rare", valueMul = 1.25, stores = { "BAGS", "VELVET" } },
	MiniBag = { id = "MiniBag", name = "Mini Crossbody", brand = "BAGS", kind = "Fashion", rarity = "Clean", valueMul = 0.95, stores = { "BAGS" } },
	LouveTote = { id = "LouveTote", name = "Louve Monogram Tote", brand = "LOUVE", kind = "Fashion", rarity = "Night", valueMul = 1.6, stores = { "BAGS", "VELVET" } },
	OroBag = { id = "OroBag", name = "Oro Chain Bag", brand = "ORO", kind = "Fashion", rarity = "Hot", valueMul = 1.45, stores = { "BAGS" } },
	GoldWatch = { id = "GoldWatch", name = "Gold Watch", brand = "CASE", kind = "Jewelry", rarity = "Hot", valueMul = 1.4, stores = { "CASE", "PULSE" } },
	RopeChain = { id = "RopeChain", name = "Rope Chain", brand = "CASE", kind = "Jewelry", rarity = "Rare", valueMul = 1.35, stores = { "CASE" } },
	MirrorShades = { id = "MirrorShades", name = "Mirror Shades", brand = "LENS", kind = "Fashion", rarity = "Lot", valueMul = 0.85, stores = { "LENS" } },
	GoldFrames = { id = "GoldFrames", name = "Gold Frames", brand = "LENS", kind = "Fashion", rarity = "Rare", valueMul = 1.15, stores = { "LENS" } },
	LeatherJacket = { id = "LeatherJacket", name = "Leather Jacket", brand = "THREAD", kind = "Fashion", rarity = "Clean", valueMul = 1.1, stores = { "THREAD" } },
	PufferCoat = { id = "PufferCoat", name = "Puffer Coat", brand = "THREAD", kind = "Fashion", rarity = "Rare", valueMul = 1.2, stores = { "THREAD" } },
	RidgeShell = { id = "RidgeShell", name = "Ridge Storm Shell", brand = "RIDGE", kind = "Fashion", rarity = "Rare", valueMul = 1.3, stores = { "THREAD", "PULSE" } },
	LouveTrack = { id = "LouveTrack", name = "Louve Track Jacket", brand = "LOUVE", kind = "Fashion", rarity = "Hot", valueMul = 1.4, stores = { "THREAD" } },
	OroScarf = { id = "OroScarf", name = "Oro Silk Scarf", brand = "ORO", kind = "Fashion", rarity = "Rare", valueMul = 1.2, stores = { "THREAD", "VELVET" } },
	SilkSlip = { id = "SilkSlip", name = "Silk Slip Dress", brand = "VELVET", kind = "Fashion", rarity = "Rare", valueMul = 1.3, stores = { "THREAD", "VELVET" } },
	VelvetGown = { id = "VelvetGown", name = "Velvet Night Gown", brand = "VELVET", kind = "Fashion", rarity = "Night", valueMul = 1.65, stores = { "VELVET", "THREAD" } },
	LouveMini = { id = "LouveMini", name = "Louve Mini Dress", brand = "LOUVE", kind = "Fashion", rarity = "Hot", valueMul = 1.45, stores = { "THREAD", "VELVET" } },
	OroMidi = { id = "OroMidi", name = "Oro Satin Midi", brand = "ORO", kind = "Fashion", rarity = "Rare", valueMul = 1.25, stores = { "THREAD", "VELVET" } },
	SatinWrap = { id = "SatinWrap", name = "Satin Wrap Dress", brand = "THREAD", kind = "Fashion", rarity = "Clean", valueMul = 1.1, stores = { "THREAD", "VELVET" } },
	VelvetCocktail = { id = "VelvetCocktail", name = "Velvet Cocktail Dress", brand = "VELVET", kind = "Fashion", rarity = "Hot", valueMul = 1.5, stores = { "THREAD", "VELVET" } },
	OroSequin = { id = "OroSequin", name = "Oro Sequin Mini", brand = "ORO", kind = "Fashion", rarity = "Night", valueMul = 1.7, stores = { "THREAD", "VELVET" } },
	SatinHalter = { id = "SatinHalter", name = "Satin Halter Dress", brand = "THREAD", kind = "Fashion", rarity = "Rare", valueMul = 1.25, stores = { "THREAD", "VELVET" } },
	LouveBlazer = { id = "LouveBlazer", name = "Louve Blazer Dress", brand = "LOUVE", kind = "Fashion", rarity = "Hot", valueMul = 1.45, stores = { "THREAD" } },
	VelvetColumn = { id = "VelvetColumn", name = "Velvet Column Gown", brand = "VELVET", kind = "Fashion", rarity = "Night", valueMul = 1.65, stores = { "VELVET", "THREAD" } },
	SilkCami = { id = "SilkCami", name = "Silk Cami Dress", brand = "VELVET", kind = "Fashion", rarity = "Clean", valueMul = 1.1, stores = { "THREAD", "VELVET" } },
	VelvetWrapMidi = { id = "VelvetWrapMidi", name = "Velvet Wrap Midi", brand = "VELVET", kind = "Fashion", rarity = "Rare", valueMul = 1.3, stores = { "THREAD", "VELVET" } },
	OroOffShoulder = { id = "OroOffShoulder", name = "Oro Off-Shoulder", brand = "ORO", kind = "Fashion", rarity = "Hot", valueMul = 1.45, stores = { "THREAD", "VELVET" } },
	SatinTea = { id = "SatinTea", name = "Satin Tea Dress", brand = "THREAD", kind = "Fashion", rarity = "Rare", valueMul = 1.25, stores = { "THREAD", "VELVET" } },
	LouveShirt = { id = "LouveShirt", name = "Louve Shirt Dress", brand = "LOUVE", kind = "Fashion", rarity = "Clean", valueMul = 1.15, stores = { "THREAD" } },
	VelvetRuffle = { id = "VelvetRuffle", name = "Velvet Ruffle Mini", brand = "VELVET", kind = "Fashion", rarity = "Hot", valueMul = 1.5, stores = { "THREAD", "VELVET" } },
	OroMermaid = { id = "OroMermaid", name = "Oro Mermaid Gown", brand = "ORO", kind = "Fashion", rarity = "Night", valueMul = 1.7, stores = { "VELVET", "THREAD" } },
	PlushBear = { id = "PlushBear", name = "Honey Plush Bear", brand = "PLAY", kind = "Toy", rarity = "Clean", valueMul = 1.0, stores = { "TOYS", "ARCADE" } },
	PlushBunny = { id = "PlushBunny", name = "Cloud Plush Bunny", brand = "PLAY", kind = "Toy", rarity = "Lot", valueMul = 0.8, stores = { "TOYS" } },
	BlockCastle = { id = "BlockCastle", name = "Block Castle Set", brand = "PLAY", kind = "Toy", rarity = "Rare", valueMul = 1.2, stores = { "TOYS" } },
	ToyRacer = { id = "ToyRacer", name = "Turbo Toy Racer", brand = "PLAY", kind = "Toy", rarity = "Rare", valueMul = 1.25, stores = { "TOYS", "ARCADE" } },
	ActionHero = { id = "ActionHero", name = "Action Hero Figure", brand = "PLAY", kind = "Toy", rarity = "Hot", valueMul = 1.4, stores = { "TOYS" } },
	PuzzleCube = { id = "PuzzleCube", name = "Puzzle Cube", brand = "PLAY", kind = "Toy", rarity = "Clean", valueMul = 0.9, stores = { "TOYS", "ARCADE" } },
	MiniRobot = { id = "MiniRobot", name = "Mini Bot Buddy", brand = "PLAY", kind = "Toy", rarity = "Hot", valueMul = 1.45, stores = { "TOYS", "ARCADE" } },
	DollSet = { id = "DollSet", name = "Dress-Up Doll Set", brand = "PLAY", kind = "Toy", rarity = "Rare", valueMul = 1.3, stores = { "TOYS" } },
	PlushDino = { id = "PlushDino", name = "Moss Plush Dino", brand = "PLAY", kind = "Toy", rarity = "Rare", valueMul = 1.2, stores = { "TOYS" } },
	PlushCat = { id = "PlushCat", name = "Peach Plush Cat", brand = "PLAY", kind = "Toy", rarity = "Clean", valueMul = 1.0, stores = { "TOYS", "ARCADE" } },
	ToyBlocks = { id = "ToyBlocks", name = "Play Block Tub", brand = "PLAY", kind = "Toy", rarity = "Lot", valueMul = 0.85, stores = { "TOYS" } },
	BoardQuest = { id = "BoardQuest", name = "Quest Board Game", brand = "PLAY", kind = "Toy", rarity = "Rare", valueMul = 1.25, stores = { "TOYS", "ARCADE" } },
	MiniDrone = { id = "MiniDrone", name = "Mini Pocket Drone", brand = "PLAY", kind = "Toy", rarity = "Hot", valueMul = 1.45, stores = { "TOYS", "ARCADE" } },
	YoGlow = { id = "YoGlow", name = "Glow Yo-Yo", brand = "PLAY", kind = "Toy", rarity = "Clean", valueMul = 0.95, stores = { "TOYS", "ARCADE" } },
	PlushUnicorn = { id = "PlushUnicorn", name = "Star Plush Unicorn", brand = "PLAY", kind = "Toy", rarity = "Rare", valueMul = 1.25, stores = { "TOYS" } },
	ToySkate = { id = "ToySkate", name = "Turbo Toy Skate", brand = "PLAY", kind = "Toy", rarity = "Clean", valueMul = 1.05, stores = { "TOYS", "ARCADE" } },
	DollHouse = { id = "DollHouse", name = "Play Dollhouse", brand = "PLAY", kind = "Toy", rarity = "Hot", valueMul = 1.45, stores = { "TOYS" } },
	SlimeTub = { id = "SlimeTub", name = "Glow Slime Tub", brand = "PLAY", kind = "Toy", rarity = "Lot", valueMul = 0.85, stores = { "TOYS" } },
	RobotDog = { id = "RobotDog", name = "Mini Bot Pup", brand = "PLAY", kind = "Toy", rarity = "Hot", valueMul = 1.5, stores = { "TOYS", "ARCADE" } },
	PlushFox = { id = "PlushFox", name = "Amber Plush Fox", brand = "PLAY", kind = "Toy", rarity = "Rare", valueMul = 1.2, stores = { "TOYS" } },
	CrispBag = { id = "CrispBag", name = "Crisp Bag", brand = "PANTRY", kind = "Snack", rarity = "Lot", valueMul = 0.7, stores = { "PANTRY", "FOOD" } },
	EnergyCan = { id = "EnergyCan", name = "Volt Energy Can", brand = "VOLT", kind = "Snack", rarity = "Clean", valueMul = 0.85, stores = { "PANTRY", "FOOD" } },
} :: { [string]: ItemDef }

local STORE_FALLBACK = { "CIRCUIT", "GLOW", "KICKS", "BAGS", "CASE" }

function Items.def(itemId: string): ItemDef?
	return Items.defs[itemId]
end

function Items.displayName(itemId: string): string
	local def = Items.defs[itemId]
	if def then
		return def.name
	end
	return itemId
end

function Items.sellValue(itemId: string, rarity: string): number
	local def = Items.defs[itemId]
	local base = Config.rarityValue[rarity] or 18
	local mul = if def then def.valueMul else 1
	return math.floor(base * mul + 0.5)
end

function Items.income(itemId: string, rarity: string): number
	local def = Items.defs[itemId]
	local base = Config.rarityIncome[rarity] or 1
	local mul = if def then def.valueMul else 1
	return math.floor(base * mul * 10 + 0.5) / 10
end

function Items.itemsForStore(store: string): { string }
	local list = {}
	for _, id in Items.order do
		local def = Items.defs[id]
		if def then
			for _, name in def.stores do
				if name == store then
					table.insert(list, id)
					break
				end
			end
		end
	end
	if #list == 0 then
		return Items.itemsForStore(STORE_FALLBACK[1])
	end
	return list
end

function Items.rollItemForStore(rng: Random, store: string): string
	local list = Items.itemsForStore(store)
	if store == "THREAD" or store == "VELVET" then
		local dresses = {}
		for _, id in list do
			local def = Items.defs[id]
			if def and Items.wearSlot[id] == "torso" and def.kind == "Fashion" and id ~= "LeatherJacket" and id ~= "PufferCoat" and id ~= "RidgeShell" and id ~= "LouveTrack" then
				table.insert(dresses, id)
			end
		end
		if #dresses > 0 and rng:NextNumber() < 0.62 then
			return dresses[rng:NextInteger(1, #dresses)]
		end
	end
	return list[rng:NextInteger(1, #list)]
end

function Items.rarityForItem(itemId: string, rng: Random, zone: string): string
	local def = Items.defs[itemId]
	local rarity = if def then def.rarity else "Lot"
	if (zone == "back" or zone == "vault") and rng:NextNumber() < 0.28 then
		local idx = table.find(Config.rarities, rarity)
		if idx and idx < #Config.rarities then
			rarity = Config.rarities[idx + 1]
		end
	end
	return rarity
end

function Items.rollRarity(rng: Random): string
	return Items.rollRarityForZone(rng, "mid")
end

function Items.rollRarityForZone(rng: Random, zone: string): string
	local weights = {
		Lot = Config.rarityWeight.Lot,
		Clean = Config.rarityWeight.Clean,
		Rare = Config.rarityWeight.Rare,
		Hot = Config.rarityWeight.Hot,
		Night = Config.rarityWeight.Night,
	}
	if zone == "front" then
		weights.Lot += 18
		weights.Clean += 8
		weights.Hot = math.max(2, weights.Hot - 4)
		weights.Night = 1
	elseif zone == "back" then
		weights.Rare += 8
		weights.Hot += 6
		weights.Night += 3
		weights.Lot = math.max(12, weights.Lot - 16)
	elseif zone == "vault" then
		weights.Lot = 8
		weights.Clean = 16
		weights.Rare = 28
		weights.Hot = 28
		weights.Night = 20
	end
	local total = 0
	for _, name in Config.rarities do
		total += weights[name]
	end
	local pick = rng:NextNumber(0, total)
	local acc = 0
	for _, name in Config.rarities do
		acc += weights[name]
		if pick <= acc then
			return name
		end
	end
	return "Lot"
end

function Items.rollItemId(rng: Random, _rarity: string): string
	return Items.order[rng:NextInteger(1, #Items.order)]
end

function Items.rarityColor(rarity: string): Color3
	return Theme.rarityColor(rarity)
end

Items.wearSlot = {
	CourtKicks = "feet",
	NightKicks = "feet",
	StrideHigh = "feet",
	KovaRunners = "feet",
	LeatherJacket = "torso",
	PufferCoat = "torso",
	RidgeShell = "torso",
	LouveTrack = "torso",
	SilkSlip = "torso",
	VelvetGown = "torso",
	LouveMini = "torso",
	OroMidi = "torso",
	SatinWrap = "torso",
	VelvetCocktail = "torso",
	OroSequin = "torso",
	SatinHalter = "torso",
	LouveBlazer = "torso",
	VelvetColumn = "torso",
	SilkCami = "torso",
	VelvetWrapMidi = "torso",
	OroOffShoulder = "torso",
	SatinTea = "torso",
	LouveShirt = "torso",
	VelvetRuffle = "torso",
	OroMermaid = "torso",
	OroScarf = "neck",
	SilkBag = "back",
	MiniBag = "back",
	LouveTote = "back",
	OroBag = "back",
	MirrorShades = "face",
	GoldFrames = "face",
	GoldWatch = "wrist",
	RopeChain = "neck",
	BoomCans = "head",
	NexPhone = "hand",
	VyxLip = "hand",
	RoodeTint = "hand",
	RoodeBlush = "hand",
	VyxPalette = "hand",
	LumaPerfume = "hand",
	VyxMascara = "hand",
	VyxLiner = "hand",
	RoodeFoundation = "hand",
	LumaHighlight = "hand",
	VyxSpray = "hand",
	RoodeLipOil = "hand",
	LumaNails = "hand",
	VyxBrow = "hand",
	VyxPrimer = "hand",
	RoodePowder = "hand",
	LumaConcealer = "hand",
	VyxShadow = "hand",
	RoodeSetting = "hand",
	LumaMist = "hand",
	VyxGloss = "hand",
	RoodeBronzer = "hand",
	LumaSerum = "hand",
	VyxPencil = "hand",
	RoodeStick = "hand",
	LumaCompact = "hand",
} :: { [string]: string }

Items.useKind = {
	EnergyCan = "sprint",
	CrispBag = "snack",
	NexPhone = "flex",
	MboxPad = "flex",
	gameStationGo = "flex",
	PlushBear = "flex",
	PlushBunny = "flex",
	BlockCastle = "flex",
	ToyRacer = "flex",
	ActionHero = "flex",
	PuzzleCube = "flex",
	MiniRobot = "flex",
	DollSet = "flex",
	PlushDino = "flex",
	PlushCat = "flex",
	ToyBlocks = "flex",
	BoardQuest = "flex",
	MiniDrone = "flex",
	YoGlow = "flex",
	PlushUnicorn = "flex",
	ToySkate = "flex",
	DollHouse = "flex",
	SlimeTub = "flex",
	RobotDog = "flex",
	PlushFox = "flex",
} :: { [string]: string }

function Items.canWear(itemId: string): boolean
	return Items.wearSlot[itemId] ~= nil
end

function Items.canUse(itemId: string): boolean
	return Items.useKind[itemId] ~= nil
end

return Items
