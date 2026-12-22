--!strict

local Theme = {}

Theme.bg = Color3.fromRGB(12, 10, 18)
Theme.panel = Color3.fromRGB(18, 16, 28)
Theme.panel2 = Color3.fromRGB(28, 24, 42)
Theme.stroke = Color3.fromRGB(255, 130, 48)
Theme.text = Color3.fromRGB(250, 246, 240)
Theme.muted = Color3.fromRGB(170, 160, 180)
Theme.cash = Color3.fromRGB(90, 255, 140)
Theme.hot = Color3.fromRGB(255, 120, 40)
Theme.night = Color3.fromRGB(160, 90, 255)
Theme.ok = Color3.fromRGB(70, 220, 130)
Theme.warn = Color3.fromRGB(255, 80, 90)
Theme.friends = Color3.fromRGB(80, 180, 255)

Theme.rarity = {
	Lot = Color3.fromRGB(210, 214, 220),
	Clean = Color3.fromRGB(80, 230, 140),
	Rare = Color3.fromRGB(70, 150, 255),
	Hot = Color3.fromRGB(255, 110, 40),
	Night = Color3.fromRGB(170, 90, 255),
}

Theme.rarityGlow = {
	Lot = Color3.fromRGB(180, 185, 190),
	Clean = Color3.fromRGB(60, 255, 140),
	Rare = Color3.fromRGB(80, 180, 255),
	Hot = Color3.fromRGB(255, 70, 20),
	Night = Color3.fromRGB(190, 80, 255),
}

Theme.titleFont = Enum.Font.FredokaOne
Theme.bodyFont = Enum.Font.GothamBold
Theme.monoFont = Enum.Font.GothamBlack

function Theme.rarityColor(name: string): Color3
	return Theme.rarity[name] or Theme.rarity.Lot
end

return Theme
