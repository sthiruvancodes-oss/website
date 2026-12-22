--!strict

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local ItemFactory = require(script.Parent.ItemFactory)
local Houses = require(script.Parent.Houses)

local World = {}

export type Shelf = {
	index: number,
	cframe: CFrame,
	occupied: Model?,
	zone: string,
	store: string,
}

export type House = Houses.House

local function part(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	parent: Instance,
	material: Enum.Material?,
	opts: { [string]: any }?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	if opts then
		if opts.transparency then
			p.Transparency = opts.transparency
		end
		if opts.canCollide == false then
			p.CanCollide = false
		end
		if opts.neon then
			p.Material = Enum.Material.Neon
		end
		if opts.shape then
			p.Shape = opts.shape
		end
	end
	p.Parent = parent
	return p
end

local function column(parent: Instance, name: string, pos: Vector3, height: number, diameter: number, color: Color3)
	return part(
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		parent,
		Enum.Material.Concrete,
		{ shape = Enum.PartType.Cylinder }
	)
end

local function ball(parent: Instance, name: string, pos: Vector3, diameter: number, color: Color3, material: Enum.Material?)
	return part(name, Vector3.new(diameter, diameter, diameter), CFrame.new(pos), color, parent, material or Enum.Material.Grass, {
		shape = Enum.PartType.Ball,
		canCollide = false,
	})
end

local function fascia(adornee: BasePart, text: string, color: Color3, face: Enum.NormalId?)
	local g = Instance.new("SurfaceGui")
	g.Face = face or Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 18
	g.LightInfluence = 0.2
	g.MaxDistance = 90
	g.Parent = adornee
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Theme.titleFont
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.Parent = g
end

local PRODUCT_COLORS = {
	Color3.fromRGB(210, 70, 80),
	Color3.fromRGB(70, 140, 210),
	Color3.fromRGB(80, 180, 110),
	Color3.fromRGB(230, 190, 70),
	Color3.fromRGB(180, 90, 200),
	Color3.fromRGB(240, 240, 245),
	Color3.fromRGB(40, 40, 48),
}

local KICK_COLORS = {
	Color3.fromRGB(240, 240, 245),
	Color3.fromRGB(28, 28, 34),
	Color3.fromRGB(220, 60, 50),
	Color3.fromRGB(40, 90, 180),
	Color3.fromRGB(230, 190, 50),
}

local BAG_COLORS = {
	Color3.fromRGB(160, 40, 70),
	Color3.fromRGB(40, 32, 36),
	Color3.fromRGB(210, 170, 120),
	Color3.fromRGB(80, 40, 90),
}

local function labelFace(adornee: BasePart, text: string, color: Color3)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 36
	g.LightInfluence = 0.2
	g.MaxDistance = 28
	g.Parent = adornee
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Theme.titleFont
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.Parent = g
end

local STORE_DISPLAY: { [string]: { string } } = {
	CIRCUIT = { "NexPhone", "Mbox", "gameStation", "MboxPad", "gameStationGo", "BoomCans" },
	ARCADE = { "Mbox", "gameStation", "MboxPad", "gameStationGo", "NexPhone", "ToyRacer", "MiniRobot", "PuzzleCube", "PlushCat", "BoardQuest", "MiniDrone", "YoGlow", "ToySkate", "RobotDog" },
	GLOW = { "VyxLip", "RoodeTint", "RoodeBlush", "VyxPalette", "LumaPerfume", "VyxMascara", "VyxLiner", "RoodeFoundation", "LumaHighlight", "VyxSpray", "RoodeLipOil", "LumaNails", "VyxBrow", "VyxPrimer", "RoodePowder", "LumaConcealer", "VyxShadow", "RoodeSetting", "LumaMist", "VyxGloss", "RoodeBronzer", "LumaSerum", "VyxPencil", "RoodeStick", "LumaCompact" },
	VELVET = { "VyxLip", "RoodeTint", "RoodeBlush", "VyxPalette", "LumaPerfume", "RoodeLipOil", "LumaNails", "VyxPrimer", "RoodePowder", "LumaMist", "VyxGloss", "RoodeBronzer", "LumaSerum", "RoodeStick", "LumaCompact", "SilkSlip", "VelvetGown", "LouveMini", "OroMidi", "SatinWrap", "VelvetCocktail", "OroSequin", "SatinHalter", "SilkCami", "VelvetWrapMidi", "OroOffShoulder", "SatinTea", "VelvetRuffle", "OroMermaid", "OroScarf" },
	KICKS = { "CourtKicks", "NightKicks", "StrideHigh", "KovaRunners" },
	COURT = { "CourtKicks", "NightKicks", "StrideHigh", "KovaRunners" },
	SOUND = { "BoomCans" },
	PULSE = { "NexPhone", "BoomCans", "GoldWatch", "RidgeShell" },
	BAGS = { "SilkBag", "MiniBag", "LouveTote", "OroBag" },
	CASE = { "GoldWatch", "RopeChain" },
	LENS = { "MirrorShades", "GoldFrames" },
	THREAD = { "LeatherJacket", "PufferCoat", "RidgeShell", "LouveTrack", "OroScarf", "SilkSlip", "VelvetGown", "LouveMini", "OroMidi", "SatinWrap", "VelvetCocktail", "OroSequin", "SatinHalter", "LouveBlazer", "VelvetColumn", "SilkCami", "VelvetWrapMidi", "OroOffShoulder", "SatinTea", "LouveShirt", "VelvetRuffle", "OroMermaid" },
	TOYS = { "PlushBear", "PlushBunny", "BlockCastle", "ToyRacer", "ActionHero", "PuzzleCube", "MiniRobot", "DollSet", "PlushDino", "PlushCat", "ToyBlocks", "BoardQuest", "MiniDrone", "YoGlow", "PlushUnicorn", "ToySkate", "DollHouse", "SlimeTub", "RobotDog", "PlushFox" },
	PANTRY = { "CrispBag", "EnergyCan" },
}

local function stockPiece(parent: Instance, origin: CFrame, store: string, seed: number)
	local display = STORE_DISPLAY[store]
	if display then
		local itemId = display[(seed % #display) + 1]
		if ItemFactory.placeDisplay(itemId, origin, parent, 0.92) then
			return
		end
	end
	local kind = seed % 8
	if store == "CIRCUIT" or store == "ARCADE" then
		if kind == 0 then
			local box = part("Box", Vector3.new(1.45, 1.65, 0.42), origin, Color3.fromRGB(18, 22, 18), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Stripe", Vector3.new(1.45, 0.18, 0.44), origin * CFrame.new(0, 0.48, 0), Color3.fromRGB(70, 180, 70), parent, Enum.Material.Neon, { canCollide = false })
			labelFace(box, "MBOX", Color3.fromRGB(180, 255, 180))
		elseif kind == 1 then
			local box = part("Box", Vector3.new(1.35, 1.7, 0.42), origin, Color3.fromRGB(236, 238, 242), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Light", Vector3.new(0.12, 1.05, 0.1), origin * CFrame.new(0, 0, -0.24), Color3.fromRGB(70, 140, 255), parent, Enum.Material.Neon, { canCollide = false })
			labelFace(box, "gameStation", Color3.fromRGB(30, 40, 70))
		elseif kind == 2 then
			part("Pad", Vector3.new(1.35, 0.32, 0.72), origin, Color3.fromRGB(28, 32, 28), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("GripL", Vector3.new(0.28, 0.2, 0.42), origin * CFrame.new(-0.48, -0.08, 0.1), Color3.fromRGB(22, 24, 22), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("GripR", Vector3.new(0.28, 0.2, 0.42), origin * CFrame.new(0.48, -0.08, 0.1), Color3.fromRGB(22, 24, 22), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("StickL", Vector3.new(0.16, 0.1, 0.16), origin * CFrame.new(-0.28, 0.18, 0.08), Color3.fromRGB(40, 44, 40), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("StickR", Vector3.new(0.16, 0.1, 0.16), origin * CFrame.new(0.22, 0.18, 0.12), Color3.fromRGB(40, 44, 40), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Btn", Vector3.new(0.12, 0.08, 0.12), origin * CFrame.new(0.28, 0.16, -0.08), Color3.fromRGB(70, 180, 70), parent, Enum.Material.Neon, { canCollide = false })
		else
			part("Phone", Vector3.new(0.48, 1.05, 0.1), origin, Color3.fromRGB(18, 18, 22), parent, Enum.Material.Metal, { canCollide = false })
			part("Screen", Vector3.new(0.4, 0.88, 0.04), origin * CFrame.new(0, 0.02, -0.06), Color3.fromRGB(40, 90, 160), parent, Enum.Material.Glass, { canCollide = false })
			part("Cam", Vector3.new(0.16, 0.16, 0.05), origin * CFrame.new(-0.1, 0.36, 0.07), Color3.fromRGB(30, 30, 34), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Notch", Vector3.new(0.12, 0.04, 0.02), origin * CFrame.new(0, 0.42, -0.07), Color3.fromRGB(10, 10, 12), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		end
	elseif store == "GLOW" or store == "VELVET" then
		if kind == 0 then
			part("Palette", Vector3.new(1.55, 0.18, 1.1), origin, Color3.fromRGB(24, 18, 28), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Lid", Vector3.new(1.55, 0.08, 1.1), origin * CFrame.new(0, 0.48, -0.48) * CFrame.Angles(math.rad(-70), 0, 0), Color3.fromRGB(36, 24, 40), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Mirror", Vector3.new(1.25, 0.03, 0.82), origin * CFrame.new(0, 0.5, -0.46) * CFrame.Angles(math.rad(-70), 0, 0), Color3.fromRGB(200, 214, 224), parent, Enum.Material.Glass, { canCollide = false })
			local pans = {
				Color3.fromRGB(210, 80, 120),
				Color3.fromRGB(90, 50, 140),
				Color3.fromRGB(240, 190, 90),
				Color3.fromRGB(180, 90, 70),
				Color3.fromRGB(70, 110, 160),
				Color3.fromRGB(160, 40, 70),
			}
			for i, col in pans do
				local x = -0.4 + ((i - 1) % 3) * 0.4
				local z = -0.16 + math.floor((i - 1) / 3) * 0.34
				part("Pan" .. i, Vector3.new(0.3, 0.07, 0.26), origin * CFrame.new(x, 0.1, z), col, parent, Enum.Material.SmoothPlastic, { canCollide = false })
			end
		elseif kind == 1 then
			local bottle = part("Bottle", Vector3.new(0.52, 1.45, 0.52), origin, Color3.fromRGB(236, 214, 206), parent, Enum.Material.Glass, { canCollide = false })
			part("Juice", Vector3.new(0.34, 0.82, 0.34), origin * CFrame.new(0, -0.12, 0), Color3.fromRGB(214, 120, 120), parent, Enum.Material.Glass, { canCollide = false })
			part("Cap", Vector3.new(0.36, 0.34, 0.36), origin * CFrame.new(0, 0.86, 0), Color3.fromRGB(232, 168, 168), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Wand", Vector3.new(0.07, 0.58, 0.07), origin * CFrame.new(0, 0.22, 0), Color3.fromRGB(210, 120, 130), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			labelFace(bottle, "ROODE", Color3.fromRGB(120, 60, 70))
		elseif kind == 2 then
			local compact = part("Compact", Vector3.new(0.72, 0.16, 0.72), origin, Color3.fromRGB(244, 214, 210), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Pan", Vector3.new(0.5, 0.06, 0.5), origin * CFrame.new(0, 0.1, 0.04), Color3.fromRGB(232, 120, 130), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Mirror", Vector3.new(0.58, 0.03, 0.58), origin * CFrame.new(0, 0.28, -0.32) * CFrame.Angles(math.rad(-68), 0, 0), Color3.fromRGB(210, 220, 230), parent, Enum.Material.Glass, { canCollide = false })
			labelFace(compact, "ROODE", Color3.fromRGB(140, 70, 80))
		elseif kind == 3 then
			part("Lip", Vector3.new(0.34, 1.15, 0.34), origin, Color3.fromRGB(28, 16, 22), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Cap", Vector3.new(0.36, 0.38, 0.36), origin * CFrame.new(0, 0.7, 0), Color3.fromRGB(180, 40, 80), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Bullet", Vector3.new(0.2, 0.22, 0.2), origin * CFrame.new(0, 0.34, 0), Color3.fromRGB(190, 40, 70), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Band", Vector3.new(0.36, 0.07, 0.36), origin * CFrame.new(0, 0.22, 0), Color3.fromRGB(220, 180, 80), parent, Enum.Material.Metal, { canCollide = false })
		elseif kind == 4 then
			part("Mascara", Vector3.new(0.3, 1.25, 0.3), origin, Color3.fromRGB(22, 16, 28), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("MascaraCap", Vector3.new(0.34, 0.44, 0.34), origin * CFrame.new(0, 0.74, 0), Color3.fromRGB(180, 50, 110), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Wand", Vector3.new(0.1, 0.5, 0.1), origin * CFrame.new(0, 0.2, 0), Color3.fromRGB(30, 24, 28), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		elseif kind == 5 then
			part("Found", Vector3.new(0.42, 1.05, 0.32), origin, Color3.fromRGB(236, 214, 196), parent, Enum.Material.Glass, { canCollide = false })
			part("Pump", Vector3.new(0.18, 0.28, 0.18), origin * CFrame.new(0, 0.62, 0), Color3.fromRGB(232, 168, 168), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Juice", Vector3.new(0.28, 0.55, 0.18), origin * CFrame.new(0, -0.12, 0), Color3.fromRGB(214, 164, 128), parent, Enum.Material.Glass, { canCollide = false })
		elseif kind == 6 then
			part("Nail", Vector3.new(0.32, 0.62, 0.32), origin * CFrame.new(0, -0.12, 0), Color3.fromRGB(220, 70, 110), parent, Enum.Material.Glass, { canCollide = false })
			part("NailCap", Vector3.new(0.24, 0.48, 0.24), origin * CFrame.new(0, 0.4, 0), Color3.fromRGB(28, 22, 26), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		else
			part("Spray", Vector3.new(0.95, 0.34, 0.34), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(232, 120, 160), parent, Enum.Material.Metal, { canCollide = false, shape = Enum.PartType.Cylinder })
			part("SprayCap", Vector3.new(0.22, 0.3, 0.3), origin * CFrame.new(0, 0.58, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(250, 230, 236), parent, Enum.Material.SmoothPlastic, { canCollide = false, shape = Enum.PartType.Cylinder })
		end
	elseif store == "KICKS" or store == "COURT" then
		local upper = KICK_COLORS[(seed % #KICK_COLORS) + 1]
		part("Shoe", Vector3.new(0.58, 0.5, 1.35), origin, upper, parent, Enum.Material.Leather, { canCollide = false })
		part("Toe", Vector3.new(0.56, 0.28, 0.38), origin * CFrame.new(0, -0.02, -0.56), upper, parent, Enum.Material.Leather, { canCollide = false })
		part("Heel", Vector3.new(0.52, 0.55, 0.28), origin * CFrame.new(0, 0.04, 0.5), upper, parent, Enum.Material.Leather, { canCollide = false })
		part("Sole", Vector3.new(0.62, 0.16, 1.42), origin * CFrame.new(0, -0.28, 0), Color3.fromRGB(40, 40, 46), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		part("Lace", Vector3.new(0.22, 0.06, 0.36), origin * CFrame.new(0, 0.28, -0.1), Color3.fromRGB(240, 240, 245), parent, Enum.Material.SmoothPlastic, { canCollide = false })
	elseif store == "SOUND" or store == "PULSE" then
		part("CupL", Vector3.new(0.34, 0.5, 0.3), origin * CFrame.new(-0.34, 0, 0), Color3.fromRGB(30, 30, 36), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		part("CupR", Vector3.new(0.34, 0.5, 0.3), origin * CFrame.new(0.34, 0, 0), Color3.fromRGB(30, 30, 36), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		part("Band", Vector3.new(0.86, 0.12, 0.12), origin * CFrame.new(0, 0.34, 0), Color3.fromRGB(24, 24, 28), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		part("Glow", Vector3.new(0.14, 0.14, 0.06), origin * CFrame.new(-0.34, 0, -0.16), Color3.fromRGB(70, 180, 220), parent, Enum.Material.Neon, { canCollide = false })
	elseif store == "BAGS" then
		if seed % 3 == 0 then
			part("Tote", Vector3.new(1.05, 0.9, 0.38), origin, Color3.fromRGB(92, 62, 38), parent, Enum.Material.Fabric, { canCollide = false })
			part("Handle", Vector3.new(0.55, 0.1, 0.1), origin * CFrame.new(0, 0.58, 0), Color3.fromRGB(70, 46, 28), parent, Enum.Material.Leather, { canCollide = false })
			part("Mono", Vector3.new(0.18, 0.18, 0.04), origin * CFrame.new(0, 0.05, -0.2), Color3.fromRGB(196, 160, 96), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		elseif seed % 3 == 1 then
			part("Bag", Vector3.new(0.95, 0.7, 0.36), origin, Color3.fromRGB(28, 28, 32), parent, Enum.Material.Leather, { canCollide = false })
			part("Stripe", Vector3.new(0.96, 0.1, 0.38), origin, Color3.fromRGB(20, 110, 60), parent, Enum.Material.Fabric, { canCollide = false })
			part("Chain", Vector3.new(0.6, 0.08, 0.08), origin * CFrame.new(0, 0.46, 0), Color3.fromRGB(220, 190, 80), parent, Enum.Material.Metal, { canCollide = false })
		else
			local col = BAG_COLORS[(seed % #BAG_COLORS) + 1]
			part("Bag", Vector3.new(0.95, 0.72, 0.4), origin, col, parent, Enum.Material.Fabric, { canCollide = false })
			part("Flap", Vector3.new(0.92, 0.28, 0.08), origin * CFrame.new(0, 0.22, -0.2), col:Lerp(Color3.new(0, 0, 0), 0.2), parent, Enum.Material.Fabric, { canCollide = false })
			part("Handle", Vector3.new(0.48, 0.1, 0.1), origin * CFrame.new(0, 0.46, 0), Color3.fromRGB(40, 30, 28), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		end
	elseif store == "CASE" then
		part("Watch", Vector3.new(0.14, 0.58, 0.58), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(230, 200, 90), parent, Enum.Material.Metal, { canCollide = false, shape = Enum.PartType.Cylinder })
		part("Band", Vector3.new(0.22, 1.05, 0.14), origin, Color3.fromRGB(30, 28, 32), parent, Enum.Material.Leather, { canCollide = false })
	elseif store == "LENS" then
		part("LensL", Vector3.new(0.46, 0.24, 0.07), origin * CFrame.new(-0.26, 0, 0), Color3.fromRGB(20, 20, 24), parent, Enum.Material.Glass, { canCollide = false })
		part("LensR", Vector3.new(0.46, 0.24, 0.07), origin * CFrame.new(0.26, 0, 0), Color3.fromRGB(20, 20, 24), parent, Enum.Material.Glass, { canCollide = false })
		part("Bridge", Vector3.new(0.16, 0.07, 0.07), origin, Color3.fromRGB(200, 180, 80), parent, Enum.Material.Metal, { canCollide = false })
	elseif store == "THREAD" then
		if seed % 2 == 0 then
			local cloth = if seed % 3 == 0
				then Color3.fromRGB(92, 62, 38)
				elseif seed % 3 == 1 then Color3.fromRGB(36, 78, 92)
				else Color3.fromRGB(48, 32, 28)
			part("Shirt", Vector3.new(0.9, 1.1, 0.22), origin, cloth, parent, Enum.Material.Fabric, { canCollide = false })
			part("SleeveL", Vector3.new(0.24, 0.74, 0.2), origin * CFrame.new(-0.52, 0.08, 0), cloth, parent, Enum.Material.Fabric, { canCollide = false })
			part("SleeveR", Vector3.new(0.24, 0.74, 0.2), origin * CFrame.new(0.52, 0.08, 0), cloth, parent, Enum.Material.Fabric, { canCollide = false })
			part("Zip", Vector3.new(0.06, 0.9, 0.04), origin * CFrame.new(0, 0, -0.12), Color3.fromRGB(210, 210, 215), parent, Enum.Material.Metal, { canCollide = false })
		else
			local cloth = if seed % 4 == 1 then Color3.fromRGB(232, 214, 206) elseif seed % 4 == 3 then Color3.fromRGB(92, 18, 42) else Color3.fromRGB(180, 70, 90)
			part("Bodice", Vector3.new(0.7, 0.5, 0.22), origin * CFrame.new(0, 0.38, 0), cloth, parent, Enum.Material.Fabric, { canCollide = false })
			part("Skirt", Vector3.new(0.95, 0.95, 0.24), origin * CFrame.new(0, -0.28, 0), cloth, parent, Enum.Material.Fabric, { canCollide = false })
			part("StrapL", Vector3.new(0.08, 0.28, 0.08), origin * CFrame.new(-0.2, 0.7, 0), cloth, parent, Enum.Material.Fabric, { canCollide = false })
			part("StrapR", Vector3.new(0.08, 0.28, 0.08), origin * CFrame.new(0.2, 0.7, 0), cloth, parent, Enum.Material.Fabric, { canCollide = false })
			part("Hem", Vector3.new(1.0, 0.08, 0.26), origin * CFrame.new(0, -0.76, 0), cloth:Lerp(Color3.new(1, 1, 1), 0.15), parent, Enum.Material.Fabric, { canCollide = false })
		end
	elseif store == "TOYS" then
		if kind == 0 then
			part("Bear", Vector3.new(0.82, 0.92, 0.58), origin * CFrame.new(0, -0.05, 0), Color3.fromRGB(168, 112, 64), parent, Enum.Material.Fabric, { canCollide = false })
			part("BearHead", Vector3.new(0.64, 0.58, 0.55), origin * CFrame.new(0, 0.58, 0), Color3.fromRGB(168, 112, 64), parent, Enum.Material.Fabric, { canCollide = false })
			part("EarL", Vector3.new(0.24, 0.24, 0.14), origin * CFrame.new(-0.26, 0.9, 0), Color3.fromRGB(168, 112, 64), parent, Enum.Material.Fabric, { canCollide = false, shape = Enum.PartType.Ball })
			part("EarR", Vector3.new(0.24, 0.24, 0.14), origin * CFrame.new(0.26, 0.9, 0), Color3.fromRGB(168, 112, 64), parent, Enum.Material.Fabric, { canCollide = false, shape = Enum.PartType.Ball })
			part("Snout", Vector3.new(0.28, 0.18, 0.16), origin * CFrame.new(0, 0.48, -0.28), Color3.fromRGB(214, 176, 120), parent, Enum.Material.Fabric, { canCollide = false })
		elseif kind == 1 then
			part("Bunny", Vector3.new(0.72, 0.86, 0.52), origin * CFrame.new(0, -0.08, 0), Color3.fromRGB(236, 232, 228), parent, Enum.Material.Fabric, { canCollide = false })
			part("BunnyHead", Vector3.new(0.58, 0.52, 0.5), origin * CFrame.new(0, 0.54, 0), Color3.fromRGB(236, 232, 228), parent, Enum.Material.Fabric, { canCollide = false })
			part("EarL", Vector3.new(0.14, 0.58, 0.12), origin * CFrame.new(-0.16, 1.02, 0), Color3.fromRGB(236, 232, 228), parent, Enum.Material.Fabric, { canCollide = false })
			part("EarR", Vector3.new(0.14, 0.58, 0.12), origin * CFrame.new(0.16, 1.02, 0), Color3.fromRGB(236, 232, 228), parent, Enum.Material.Fabric, { canCollide = false })
		elseif kind == 2 then
			part("Racer", Vector3.new(1.28, 0.32, 0.62), origin, Color3.fromRGB(220, 50, 50), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Cabin", Vector3.new(0.48, 0.24, 0.48), origin * CFrame.new(-0.05, 0.24, 0), Color3.fromRGB(40, 40, 48), parent, Enum.Material.Glass, { canCollide = false })
			part("WheelL", Vector3.new(0.2, 0.26, 0.26), origin * CFrame.new(-0.36, -0.2, -0.32), Color3.fromRGB(24, 24, 28), parent, Enum.Material.Rubber, { canCollide = false, shape = Enum.PartType.Cylinder })
			part("WheelR", Vector3.new(0.2, 0.26, 0.26), origin * CFrame.new(-0.36, -0.2, 0.32), Color3.fromRGB(24, 24, 28), parent, Enum.Material.Rubber, { canCollide = false, shape = Enum.PartType.Cylinder })
			part("WheelRL", Vector3.new(0.2, 0.26, 0.26), origin * CFrame.new(0.36, -0.2, -0.32), Color3.fromRGB(24, 24, 28), parent, Enum.Material.Rubber, { canCollide = false, shape = Enum.PartType.Cylinder })
			part("WheelRR", Vector3.new(0.2, 0.26, 0.26), origin * CFrame.new(0.36, -0.2, 0.32), Color3.fromRGB(24, 24, 28), parent, Enum.Material.Rubber, { canCollide = false, shape = Enum.PartType.Cylinder })
		elseif kind == 3 then
			part("Bot", Vector3.new(0.62, 0.62, 0.46), origin, Color3.fromRGB(180, 190, 200), parent, Enum.Material.Metal, { canCollide = false })
			part("BotHead", Vector3.new(0.48, 0.36, 0.36), origin * CFrame.new(0, 0.48, 0), Color3.fromRGB(210, 216, 224), parent, Enum.Material.Metal, { canCollide = false })
			part("EyeL", Vector3.new(0.1, 0.1, 0.06), origin * CFrame.new(-0.12, 0.5, -0.18), Color3.fromRGB(70, 220, 255), parent, Enum.Material.Neon, { canCollide = false })
			part("EyeR", Vector3.new(0.1, 0.1, 0.06), origin * CFrame.new(0.12, 0.5, -0.18), Color3.fromRGB(70, 220, 255), parent, Enum.Material.Neon, { canCollide = false })
		elseif kind == 4 then
			part("Dino", Vector3.new(0.7, 0.7, 0.5), origin * CFrame.new(0, -0.04, 0), Color3.fromRGB(70, 140, 80), parent, Enum.Material.Fabric, { canCollide = false })
			part("DinoHead", Vector3.new(0.42, 0.36, 0.5), origin * CFrame.new(0, 0.42, -0.28), Color3.fromRGB(70, 140, 80), parent, Enum.Material.Fabric, { canCollide = false })
			part("Tail", Vector3.new(0.18, 0.18, 0.55), origin * CFrame.new(0, -0.08, 0.42), Color3.fromRGB(70, 140, 80), parent, Enum.Material.Fabric, { canCollide = false })
		elseif kind == 5 then
			part("Cat", Vector3.new(0.68, 0.7, 0.5), origin * CFrame.new(0, -0.06, 0), Color3.fromRGB(232, 176, 140), parent, Enum.Material.Fabric, { canCollide = false })
			part("CatHead", Vector3.new(0.52, 0.46, 0.46), origin * CFrame.new(0, 0.5, 0), Color3.fromRGB(232, 176, 140), parent, Enum.Material.Fabric, { canCollide = false })
			part("EarL", Vector3.new(0.16, 0.24, 0.1), origin * CFrame.new(-0.18, 0.82, 0), Color3.fromRGB(232, 176, 140), parent, Enum.Material.Fabric, { canCollide = false })
			part("EarR", Vector3.new(0.16, 0.24, 0.1), origin * CFrame.new(0.18, 0.82, 0), Color3.fromRGB(232, 176, 140), parent, Enum.Material.Fabric, { canCollide = false })
		elseif kind == 6 then
			part("Tub", Vector3.new(1.15, 0.55, 0.85), origin * CFrame.new(0, -0.12, 0), Color3.fromRGB(70, 150, 210), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("BlockA", Vector3.new(0.28, 0.28, 0.28), origin * CFrame.new(-0.22, 0.28, 0.08), Color3.fromRGB(220, 50, 50), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("BlockB", Vector3.new(0.28, 0.28, 0.28), origin * CFrame.new(0.18, 0.28, -0.08), Color3.fromRGB(240, 200, 50), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		else
			part("Board", Vector3.new(1.2, 0.22, 0.95), origin, Color3.fromRGB(40, 70, 120), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			part("Art", Vector3.new(1.05, 0.04, 0.8), origin * CFrame.new(0, 0.14, 0), Color3.fromRGB(220, 180, 70), parent, Enum.Material.SmoothPlastic, { canCollide = false })
		end
	elseif store == "PANTRY" or store == "FOOD" then
		if kind % 2 == 0 then
			local bag = part("Bag", Vector3.new(0.7, 1.0, 0.24), origin, Color3.fromRGB(230, 170, 40), parent, Enum.Material.SmoothPlastic, { canCollide = false })
			labelFace(bag, "CRISP", Color3.fromRGB(80, 40, 10))
		else
			part("Can", Vector3.new(0.9, 0.34, 0.34), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 180, 90), parent, Enum.Material.Metal, { canCollide = false, shape = Enum.PartType.Cylinder })
			part("Top", Vector3.new(0.08, 0.32, 0.32), origin * CFrame.new(0, 0.46, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(200, 200, 205), parent, Enum.Material.Metal, { canCollide = false, shape = Enum.PartType.Cylinder })
		end
	else
		local col = PRODUCT_COLORS[(seed % #PRODUCT_COLORS) + 1]
		part("Stock", Vector3.new(0.7, 0.9, 0.45), origin, col, parent, Enum.Material.SmoothPlastic, { canCollide = false })
	end
end

local function dressShelf(parent: Instance, origin: CFrame, seed: number, store: string)
	for level = 0, 2 do
		for slot = 0, 3 do
			stockPiece(parent, origin * CFrame.new(-2.55 + slot * 1.7, 1.32 + level * 2.15, 0), store, seed + level * 4 + slot)
		end
	end
end

local function gondolaColors(store: string): (Color3, Color3, Color3)
	if store == "CIRCUIT" or store == "ARCADE" then
		return Color3.fromRGB(52, 58, 72), Color3.fromRGB(78, 86, 104), Color3.fromRGB(70, 150, 255)
	elseif store == "GLOW" or store == "VELVET" then
		return Color3.fromRGB(168, 128, 128), Color3.fromRGB(196, 160, 158), Color3.fromRGB(220, 140, 150)
	elseif store == "KICKS" or store == "COURT" then
		return Color3.fromRGB(92, 78, 62), Color3.fromRGB(168, 150, 124), Color3.fromRGB(255, 120, 40)
	elseif store == "CASE" then
		return Color3.fromRGB(72, 58, 46), Color3.fromRGB(108, 88, 68), Color3.fromRGB(220, 180, 80)
	elseif store == "BAGS" then
		return Color3.fromRGB(78, 58, 64), Color3.fromRGB(112, 84, 92), Color3.fromRGB(180, 70, 90)
	elseif store == "PANTRY" then
		return Color3.fromRGB(214, 206, 186), Color3.fromRGB(232, 226, 210), Color3.fromRGB(80, 180, 110)
	elseif store == "THREAD" then
		return Color3.fromRGB(120, 92, 72), Color3.fromRGB(196, 168, 140), Color3.fromRGB(200, 120, 70)
	elseif store == "TOYS" then
		return Color3.fromRGB(70, 120, 180), Color3.fromRGB(240, 210, 90), Color3.fromRGB(255, 90, 120)
	end
	return Color3.fromRGB(86, 88, 96), Color3.fromRGB(210, 210, 216), Color3.fromRGB(180, 180, 186)
end

local function gondola(parent: Instance, name: string, cf: CFrame, seed: number, store: string)
	local frame, deck, accent = gondolaColors(store)
	part(name .. "Base", Vector3.new(8.0, 0.42, 2.8), cf * CFrame.new(0, 0.21, 0), frame, parent, Enum.Material.Metal)
	part(name .. "Back", Vector3.new(8.0, 7.4, 0.2), cf * CFrame.new(0, 3.9, 0), frame, parent, Enum.Material.Metal)
	part(name .. "Lip", Vector3.new(8.0, 0.1, 0.1), cf * CFrame.new(0, 7.55, 0), accent, parent, Enum.Material.Neon, { canCollide = false })
	for level = 0, 2 do
		part(
			name .. "Deck" .. level,
			Vector3.new(8.0, 0.16, 2.7),
			cf * CFrame.new(0, 1.0 + level * 2.15, 0.12),
			deck,
			parent,
			Enum.Material.SmoothPlastic
		)
		part(name .. "Rail" .. level, Vector3.new(8.0, 0.08, 0.08), cf * CFrame.new(0, 1.12 + level * 2.15, 1.28), accent, parent, Enum.Material.Neon, { canCollide = false })
	end
	dressShelf(parent, cf * CFrame.new(0, 0, 0.62), seed, store)
	dressShelf(parent, cf * CFrame.new(0, 0, -0.62) * CFrame.Angles(0, math.pi, 0), seed + 11, store)
end

local function lightAt(parent: Instance, name: string, pos: Vector3, range: number)
	part(name .. "Mount", Vector3.new(12.6, 0.28, 2.9), CFrame.new(pos + Vector3.new(0, 0.28, 0)), Color3.fromRGB(54, 52, 58), parent, Enum.Material.Metal, { canCollide = false })
	local light = part(name, Vector3.new(12, 0.22, 2.4), CFrame.new(pos), Color3.fromRGB(255, 236, 210), parent, Enum.Material.SmoothPlastic, { canCollide = false })
	local pl = Instance.new("PointLight")
	pl.Brightness = 1.12
	pl.Range = range
	pl.Color = Color3.fromRGB(255, 236, 214)
	pl.Shadows = true
	pl.Parent = light
	local sl = Instance.new("SurfaceLight")
	sl.Face = Enum.NormalId.Bottom
	sl.Brightness = 0.8
	sl.Range = math.min(range, 32)
	sl.Angle = 120
	sl.Color = Color3.fromRGB(255, 234, 210)
	sl.Parent = light
end

local function shopLight(parent: Instance, name: string, pos: Vector3, range: number, brightness: number?)
	part(name .. "Mount", Vector3.new(8.4, 0.22, 2.2), CFrame.new(pos + Vector3.new(0, 0.24, 0)), Color3.fromRGB(54, 52, 58), parent, Enum.Material.Metal, { canCollide = false })
	local light = part(name, Vector3.new(8, 0.18, 1.8), CFrame.new(pos), Color3.fromRGB(255, 232, 206), parent, Enum.Material.SmoothPlastic, { canCollide = false })
	local boost = brightness or 1
	local pl = Instance.new("PointLight")
	pl.Brightness = 0.74 * boost
	pl.Range = range
	pl.Color = Color3.fromRGB(255, 234, 214)
	pl.Shadows = true
	pl.Parent = light
	local sl = Instance.new("SurfaceLight")
	sl.Face = Enum.NormalId.Bottom
	sl.Brightness = 0.5 * boost
	sl.Range = math.min(range, 26)
	sl.Angle = 110
	sl.Color = Color3.fromRGB(255, 232, 210)
	sl.Parent = light
end

function World.build(): (Folder, { Shelf }, { House }, BasePart)
	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 15.4
	lighting.Brightness = 1.14
	lighting.Ambient = Color3.fromRGB(86, 82, 76)
	lighting.OutdoorAmbient = Color3.fromRGB(122, 116, 108)
	lighting.FogColor = Color3.fromRGB(168, 162, 154)
	lighting.FogStart = 280
	lighting.FogEnd = 980
	lighting.GlobalShadows = true
	lighting.EnvironmentDiffuseScale = 0.42
	lighting.EnvironmentSpecularScale = 0.34
	lighting.ExposureCompensation = -0.04

	local oldAtm = lighting:FindFirstChildOfClass("Atmosphere")
	if oldAtm then
		oldAtm:Destroy()
	end
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.08
	atm.Offset = 0.12
	atm.Color = Color3.fromRGB(214, 210, 202)
	atm.Decay = Color3.fromRGB(176, 170, 160)
	atm.Glare = 0.04
	atm.Haze = 0.22
	atm.Parent = lighting
	local oldBloom = lighting:FindFirstChild("HotBloom")
	if oldBloom then
		oldBloom:Destroy()
	end
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "HotBloom"
	bloom.Intensity = 0.04
	bloom.Threshold = 2
	bloom.Size = 10
	bloom.Parent = lighting
	local oldCC = lighting:FindFirstChild("HotCC")
	if oldCC then
		oldCC:Destroy()
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "HotCC"
	cc.Saturation = 0.14
	cc.Contrast = 0.08
	cc.Brightness = -0.02
	cc.TintColor = Color3.fromRGB(255, 246, 236)
	cc.Parent = lighting

	local root = Instance.new("Folder")
	root.Name = "HotLotWorld"
	root.Parent = workspace

	local loot = Instance.new("Folder")
	loot.Name = "Loot"
	loot.Parent = root

	local terrain = workspace.Terrain
	terrain:Clear()
	terrain:FillBlock(CFrame.new(0, -10, 0), Vector3.new(1400, 16, 1400), Enum.Material.Grass)
	terrain:FillBlock(CFrame.new(0, -1.2, 0), Vector3.new(520, 2.2, 440), Enum.Material.Concrete)

	local ground = part("Ground", Vector3.new(1400, 1, 1400), CFrame.new(0, -1.6, 0), Color3.fromRGB(62, 110, 58), root, Enum.Material.Grass)
	ground.Locked = true
	ground.Transparency = 1
	ground.CanCollide = false

	for i = 0, 71 do
		local a = (i / 72) * math.pi * 2
		local r = Config.ringRadius
		local pos = Vector3.new(math.sin(a) * r, 0.18, math.cos(a) * r)
		local look = Vector3.new(math.sin(a + 0.16) * r, 0.18, math.cos(a + 0.16) * r)
		part("Asphalt" .. i, Vector3.new(38, 0.45, 22), CFrame.new(pos, look), Color3.fromRGB(48, 50, 54), root, Enum.Material.Asphalt)
		if i % 3 == 0 then
			local nearHouse = false
			for h = 1, Config.maxPlayers do
				local ha = ((h - 1) / Config.maxPlayers) * math.pi * 2
				local delta = math.abs(a - ha)
				delta = math.min(delta, math.pi * 2 - delta)
				if delta < 0.2 then
					nearHouse = true
					break
				end
			end
			if not nearHouse then
				local side = Vector3.new(math.sin(a) * (r + 18), 0.2, math.cos(a) * (r + 18))
				column(root, "TreeTrunk" .. i, side + Vector3.new(0, 5, 0), 10, 1.4, Color3.fromRGB(92, 64, 40))
				ball(root, "TreeTop" .. i, side + Vector3.new(0, 12, 0), 10, Color3.fromRGB(46, 112, 52), Enum.Material.Grass)
			end
		end
	end

	-- Parking lot, islands, lamps, and a plaza leading into the mall.
	part("Parking", Vector3.new(340, 0.4, 130), CFrame.new(0, 0.22, 248), Color3.fromRGB(52, 54, 58), root, Enum.Material.Asphalt)
	part("DriveLane", Vector3.new(36, 0.42, 70), CFrame.new(0, 0.24, 200), Color3.fromRGB(52, 54, 58), root, Enum.Material.Asphalt)
	part("Plaza", Vector3.new(90, 0.35, 36), CFrame.new(0, 0.28, 198), Color3.fromRGB(186, 178, 164), root, Enum.Material.Concrete)
	for row = 0, 1 do
		for i = 0, 13 do
			local x = -156 + i * 24
			local z = 222 + row * 48
			part("Stall" .. row .. "_" .. i, Vector3.new(0.28, 0.06, 18), CFrame.new(x, 0.46, z), Color3.fromRGB(230, 226, 210), root, Enum.Material.SmoothPlastic, { canCollide = false })
		end
	end
	for i = 0, 4 do
		local x = -120 + i * 60
		part("Island" .. i, Vector3.new(10, 1.2, 28), CFrame.new(x, 0.8, 246), Color3.fromRGB(70, 78, 62), root, Enum.Material.Grass)
		column(root, "LotLamp" .. i, Vector3.new(x, 9, 246), 16, 0.7, Color3.fromRGB(40, 42, 48))
		local lamp = part("LotLampHead" .. i, Vector3.new(2.4, 0.5, 2.4), CFrame.new(x, 17.2, 246), Color3.fromRGB(255, 236, 190), root, Enum.Material.Neon, { canCollide = false })
		local pl = Instance.new("PointLight")
		pl.Brightness = 1.6
		pl.Range = 28
		pl.Color = Color3.fromRGB(255, 230, 190)
		pl.Parent = lamp
		ball(root, "LotBush" .. i, Vector3.new(x, 2.2, 246), 4.5, Color3.fromRGB(48, 118, 54), Enum.Material.Grass)
	end
	for i = 1, 8 do
		local x = if i <= 4 then -190 else 190
		local z = 210 + ((i - 1) % 4) * 22
		column(root, "LotTreeTrunk" .. i, Vector3.new(x, 5.5, z), 11, 1.5, Color3.fromRGB(92, 64, 40))
		ball(root, "LotTreeTop" .. i, Vector3.new(x, 13, z), 11, Color3.fromRGB(42, 108, 50), Enum.Material.Grass)
	end

	local mall = Instance.new("Folder")
	mall.Name = "Mall"
	mall.Parent = root

	local stone = Color3.fromRGB(168, 156, 140)
	local stoneDark = Color3.fromRGB(92, 84, 76)
	local glass = Color3.fromRGB(150, 196, 220)
	local cream = Color3.fromRGB(226, 218, 204)
	local trim = Color3.fromRGB(48, 46, 52)

	-- Two-story mall massing: podium, curtain wall, parapet, corner towers, entrance pavilion.
	part("MallFloor", Vector3.new(460, 1, 380), CFrame.new(0, 0.5, 0), Color3.fromRGB(186, 176, 162), mall, Enum.Material.Marble)
	part("PodiumBack", Vector3.new(468, 7, 8), CFrame.new(0, 3.5, -194), stone, mall, Enum.Material.Limestone)
	part("PodiumLeft", Vector3.new(8, 7, 388), CFrame.new(-234, 3.5, 0), stone, mall, Enum.Material.Limestone)
	part("PodiumRight", Vector3.new(8, 7, 388), CFrame.new(234, 3.5, 0), stone, mall, Enum.Material.Limestone)
	part("PodiumFrontL", Vector3.new(200, 7, 8), CFrame.new(-134, 3.5, 194), stone, mall, Enum.Material.Limestone)
	part("PodiumFrontR", Vector3.new(200, 7, 8), CFrame.new(134, 3.5, 194), stone, mall, Enum.Material.Limestone)
	-- Curtain-wall shell: stone base and header, glass in between so the outside reads as a mall.
	part("BaseBack", Vector3.new(460, 8, 2.6), CFrame.new(0, 4, -190), stoneDark, mall, Enum.Material.Concrete)
	part("BaseLeft", Vector3.new(2.6, 8, 380), CFrame.new(-230, 4, 0), stoneDark, mall, Enum.Material.Concrete)
	part("BaseRight", Vector3.new(2.6, 8, 380), CFrame.new(230, 4, 0), stoneDark, mall, Enum.Material.Concrete)
	part("BaseFrontL", Vector3.new(196, 8, 2.6), CFrame.new(-132, 4, 190), stoneDark, mall, Enum.Material.Concrete)
	part("BaseFrontR", Vector3.new(196, 8, 2.6), CFrame.new(132, 4, 190), stoneDark, mall, Enum.Material.Concrete)
	part("HeadBack", Vector3.new(460, 7, 2.6), CFrame.new(0, 31.5, -190), stone, mall, Enum.Material.Limestone)
	part("HeadLeft", Vector3.new(2.6, 7, 380), CFrame.new(-230, 31.5, 0), stone, mall, Enum.Material.Limestone)
	part("HeadRight", Vector3.new(2.6, 7, 380), CFrame.new(230, 31.5, 0), stone, mall, Enum.Material.Limestone)
	part("HeadFrontL", Vector3.new(196, 7, 2.6), CFrame.new(-132, 31.5, 190), stone, mall, Enum.Material.Limestone)
	part("HeadFrontR", Vector3.new(196, 7, 2.6), CFrame.new(132, 31.5, 190), stone, mall, Enum.Material.Limestone)
	part("GlassBack", Vector3.new(456, 20, 0.45), CFrame.new(0, 18, -191.2), glass, mall, Enum.Material.Glass, { transparency = 0.38 })
	part("GlassLeft", Vector3.new(0.45, 20, 376), CFrame.new(-231.2, 18, 0), glass, mall, Enum.Material.Glass, { transparency = 0.38 })
	part("GlassRight", Vector3.new(0.45, 20, 376), CFrame.new(231.2, 18, 0), glass, mall, Enum.Material.Glass, { transparency = 0.38 })
	part("GlassFrontL", Vector3.new(192, 20, 0.45), CFrame.new(-132, 18, 191.2), glass, mall, Enum.Material.Glass, { transparency = 0.32 })
	part("GlassFrontR", Vector3.new(192, 20, 0.45), CFrame.new(132, 18, 191.2), glass, mall, Enum.Material.Glass, { transparency = 0.32 })

	for i = -8, 8 do
		if math.abs(i) > 1 then
			part("MullionF" .. i, Vector3.new(0.5, 20, 0.8), CFrame.new(i * 22, 18, 191.5), trim, mall, Enum.Material.Metal)
		end
		part("MullionB" .. i, Vector3.new(0.5, 20, 0.8), CFrame.new(i * 22, 18, -191.5), trim, mall, Enum.Material.Metal)
	end
	for i = -7, 7 do
		part("MullionL" .. i, Vector3.new(0.8, 20, 0.5), CFrame.new(-231.5, 18, i * 22), trim, mall, Enum.Material.Metal)
		part("MullionR" .. i, Vector3.new(0.8, 20, 0.5), CFrame.new(231.5, 18, i * 22), trim, mall, Enum.Material.Metal)
	end

	part("MallRoof", Vector3.new(468, 1.6, 388), CFrame.new(0, 36.2, 0), Color3.fromRGB(78, 80, 86), mall, Enum.Material.Metal)
	part("ParapetN", Vector3.new(468, 3.2, 1.4), CFrame.new(0, 38.4, -193.4), stone, mall, Enum.Material.Limestone)
	part("ParapetS", Vector3.new(468, 3.2, 1.4), CFrame.new(0, 38.4, 193.4), stone, mall, Enum.Material.Limestone)
	part("ParapetW", Vector3.new(1.4, 3.2, 388), CFrame.new(-233.4, 38.4, 0), stone, mall, Enum.Material.Limestone)
	part("ParapetE", Vector3.new(1.4, 3.2, 388), CFrame.new(233.4, 38.4, 0), stone, mall, Enum.Material.Limestone)
	part("SkyL", Vector3.new(86, 0.35, 86), CFrame.new(0, 36.5, 0), Color3.fromRGB(170, 214, 236), mall, Enum.Material.Glass, { transparency = 0.28, canCollide = false })
	for i = 1, 4 do
		local x = if i <= 2 then -150 else 150
		local z = if i % 2 == 1 then -120 else 120
		part("HVAC" .. i, Vector3.new(18, 5, 12), CFrame.new(x, 39.4, z), Color3.fromRGB(120, 124, 130), mall, Enum.Material.Metal)
	end

	for _, corner in { Vector3.new(-230, 0, -190), Vector3.new(230, 0, -190), Vector3.new(-230, 0, 190), Vector3.new(230, 0, 190) } do
		part("Tower", Vector3.new(28, 46, 28), CFrame.new(corner + Vector3.new(0, 23, 0)), stone, mall, Enum.Material.Limestone)
		part("TowerCap", Vector3.new(32, 2, 32), CFrame.new(corner + Vector3.new(0, 47, 0)), trim, mall, Enum.Material.Metal)
		part("TowerGlass", Vector3.new(18, 22, 0.4), CFrame.new(corner + Vector3.new(0, 24, if corner.Z > 0 then 14.2 else -14.2)), glass, mall, Enum.Material.Glass, { transparency = 0.35 })
	end

	-- Entrance pavilion and canopy.
	part("PavilionL", Vector3.new(22, 42, 28), CFrame.new(-28, 21, 204), stone, mall, Enum.Material.Limestone)
	part("PavilionR", Vector3.new(22, 42, 28), CFrame.new(28, 21, 204), stone, mall, Enum.Material.Limestone)
	part("PavilionTop", Vector3.new(78, 16, 28), CFrame.new(0, 34, 204), stone, mall, Enum.Material.Limestone)
	part("PavilionBackL", Vector3.new(18, 20, 2.4), CFrame.new(-24, 11, 190), glass, mall, Enum.Material.Glass, { transparency = 0.35 })
	part("PavilionBackR", Vector3.new(18, 20, 2.4), CFrame.new(24, 11, 190), glass, mall, Enum.Material.Glass, { transparency = 0.35 })
	part("Canopy", Vector3.new(86, 1.2, 26), CFrame.new(0, 24.6, 214), trim, mall, Enum.Material.Metal)
	part("CanopySoffit", Vector3.new(82, 0.3, 22), CFrame.new(0, 23.9, 214), Color3.fromRGB(232, 228, 220), mall, Enum.Material.SmoothPlastic, { canCollide = false })
	part("CanopyLip", Vector3.new(88, 0.5, 1.2), CFrame.new(0, 24.1, 226.6), Theme.hot, mall, Enum.Material.Neon, { canCollide = false })
	column(mall, "CanopyColL", Vector3.new(-32, 12, 222), 24, 2.4, stone)
	column(mall, "CanopyColR", Vector3.new(32, 12, 222), 24, 2.4, stone)
	part("Step1", Vector3.new(40, 0.5, 6), CFrame.new(0, 0.45, 196), cream, mall, Enum.Material.Marble)
	part("Step2", Vector3.new(44, 0.5, 6), CFrame.new(0, 0.25, 201), cream, mall, Enum.Material.Marble)
	for i, pos in {
		Vector3.new(-14, 20.4, 214),
		Vector3.new(14, 20.4, 214),
		Vector3.new(0, 18.6, 200),
		Vector3.new(0, 12.4, 186),
		Vector3.new(-18, 10.2, 176),
		Vector3.new(18, 10.2, 176),
	} do
		local lamp = part("EntryLamp" .. i, Vector3.new(3.4, 0.22, 1.4), CFrame.new(pos), Color3.fromRGB(255, 236, 200), mall, Enum.Material.Neon, { canCollide = false })
		local pl = Instance.new("PointLight")
		pl.Brightness = 0.55
		pl.Range = 24
		pl.Color = Color3.fromRGB(255, 226, 186)
		pl.Parent = lamp
	end
	part("SecurityDesk", Vector3.new(12, 3.2, 3.4), CFrame.new(-18, 2.6, 176), Color3.fromRGB(36, 40, 52), mall, Enum.Material.SmoothPlastic)
	part("SecurityTop", Vector3.new(12.4, 0.18, 3.7), CFrame.new(-18, 4.28, 176), Color3.fromRGB(220, 180, 70), mall, Enum.Material.Metal)
	local deskSign = part("SecuritySign", Vector3.new(8, 1.4, 0.16), CFrame.new(-18, 5.4, 174.2), Color3.fromRGB(16, 16, 22), mall, Enum.Material.SmoothPlastic, { canCollide = false })
	fascia(deskSign, "SECURITY", Color3.fromRGB(255, 210, 80), Enum.NormalId.Back)
	part("DetectL", Vector3.new(0.7, 8.4, 0.7), CFrame.new(-8, 5.2, 184), Color3.fromRGB(50, 54, 62), mall, Enum.Material.Metal)
	part("DetectR", Vector3.new(0.7, 8.4, 0.7), CFrame.new(8, 5.2, 184), Color3.fromRGB(50, 54, 62), mall, Enum.Material.Metal)
	local detectBeam = part("DetectBeam", Vector3.new(15.2, 0.18, 0.18), CFrame.new(0, 8.8, 184), Color3.fromRGB(80, 220, 255), mall, Enum.Material.Neon, { canCollide = false })
	detectBeam:SetAttribute("Detector", true)
	local detectSign = part("DetectSign", Vector3.new(10, 1.2, 0.16), CFrame.new(0, 10.2, 184), Color3.fromRGB(16, 16, 22), mall, Enum.Material.SmoothPlastic, { canCollide = false })
	fascia(detectSign, "METAL DETECTOR", Color3.fromRGB(120, 220, 255), Enum.NormalId.Back)

	local mallSign = part("MallSign", Vector3.new(62, 8, 1.4), CFrame.new(0, 30.5, 218.4), Color3.fromRGB(18, 18, 24), mall)
	fascia(mallSign, "HOT LOT MALL", Theme.hot, Enum.NormalId.Back)
	part("SignBladeL", Vector3.new(1.2, 18, 8), CFrame.new(-40, 24, 204), Theme.hot, mall, Enum.Material.SmoothPlastic)
	part("SignBladeR", Vector3.new(1.2, 18, 8), CFrame.new(40, 24, 204), Theme.hot, mall, Enum.Material.SmoothPlastic)

	-- Interior: tile halls, atrium, columns, dropped ceiling, upper balcony.
	part("HallNS", Vector3.new(48, 0.14, 340), CFrame.new(0, 1.08, 0), Color3.fromRGB(236, 230, 218), mall, Enum.Material.Marble, { canCollide = false })
	part("HallEW", Vector3.new(420, 0.14, 48), CFrame.new(0, 1.08, 0), Color3.fromRGB(236, 230, 218), mall, Enum.Material.Marble, { canCollide = false })
	part("Atrium", Vector3.new(92, 0.18, 92), CFrame.new(0, 1.1, 0), Color3.fromRGB(214, 206, 192), mall, Enum.Material.Marble, { canCollide = false })
	part("DropCeiling", Vector3.new(440, 0.6, 360), CFrame.new(0, 23.6, 0), Color3.fromRGB(198, 194, 186), mall, Enum.Material.SmoothPlastic, { canCollide = false })
	part("AtriumWell", Vector3.new(88, 0.7, 88), CFrame.new(0, 23.7, 0), Color3.fromRGB(170, 214, 236), mall, Enum.Material.Glass, { transparency = 0.55, canCollide = false })

	for x = -180, 180, 36 do
		part("BeamX" .. x, Vector3.new(1.2, 1.1, 350), CFrame.new(x, 22.8, 0), Color3.fromRGB(70, 68, 74), mall, Enum.Material.Metal, { canCollide = false })
	end
	for z = -150, 150, 36 do
		part("BeamZ" .. z, Vector3.new(430, 1.1, 1.2), CFrame.new(0, 22.8, z), Color3.fromRGB(70, 68, 74), mall, Enum.Material.Metal, { canCollide = false })
	end

	for _, pos in {
		Vector3.new(-28, 17, -28),
		Vector3.new(28, 17, -28),
		Vector3.new(-28, 17, 28),
		Vector3.new(28, 17, 28),
		Vector3.new(-28, 17, 90),
		Vector3.new(28, 17, 90),
		Vector3.new(-28, 17, -90),
		Vector3.new(28, 17, -90),
		Vector3.new(-90, 17, -28),
		Vector3.new(-90, 17, 28),
		Vector3.new(90, 17, -28),
		Vector3.new(90, 17, 28),
		Vector3.new(-150, 17, -28),
		Vector3.new(-150, 17, 28),
		Vector3.new(150, 17, -28),
		Vector3.new(150, 17, 28),
		Vector3.new(-28, 17, 150),
		Vector3.new(28, 17, 150),
	} do
		column(mall, "HallCol", Vector3.new(pos.X, 12.4, pos.Z), 22.8, 3.2, stone)
		part("ColCap", Vector3.new(4.2, 0.8, 4.2), CFrame.new(pos.X, 24.0, pos.Z), trim, mall, Enum.Material.Metal, { canCollide = false })
	end

	-- Upper gallery around the atrium.
	part("GalleryN", Vector3.new(110, 1.2, 16), CFrame.new(0, 17.2, -52), cream, mall, Enum.Material.Marble)
	part("GalleryS", Vector3.new(110, 1.2, 16), CFrame.new(0, 17.2, 52), cream, mall, Enum.Material.Marble)
	part("GalleryW", Vector3.new(16, 1.2, 88), CFrame.new(-52, 17.2, 0), cream, mall, Enum.Material.Marble)
	part("GalleryE", Vector3.new(16, 1.2, 88), CFrame.new(52, 17.2, 0), cream, mall, Enum.Material.Marble)
	part("RailN", Vector3.new(110, 3.2, 0.3), CFrame.new(0, 19.4, -44.2), glass, mall, Enum.Material.Glass, { transparency = 0.4 })
	part("RailS", Vector3.new(110, 3.2, 0.3), CFrame.new(0, 19.4, 44.2), glass, mall, Enum.Material.Glass, { transparency = 0.4 })
	part("RailW", Vector3.new(0.3, 3.2, 88), CFrame.new(-44.2, 19.4, 0), glass, mall, Enum.Material.Glass, { transparency = 0.4 })
	part("RailE", Vector3.new(0.3, 3.2, 88), CFrame.new(44.2, 19.4, 0), glass, mall, Enum.Material.Glass, { transparency = 0.4 })
	for i = 0, 15 do
		part("Stair", Vector3.new(12, 1, 1.6), CFrame.new(-62, 1.6 + i * 1.0, 36 - i * 1.5), cream, mall, Enum.Material.Marble)
	end

	-- Fountain, planters, benches, kiosk.
	column(mall, "FountainBase", Vector3.new(0, 1.7, 0), 1.6, 20, Color3.fromRGB(176, 170, 160))
	column(mall, "FountainWater", Vector3.new(0, 2.5, 0), 0.5, 16, Color3.fromRGB(70, 150, 200))
	column(mall, "FountainMid", Vector3.new(0, 4.2, 0), 3.2, 6, Color3.fromRGB(176, 170, 160))
	column(mall, "FountainJet", Vector3.new(0, 7.2, 0), 3.4, 1.4, Color3.fromRGB(150, 210, 235))
	local spray = part("FountainSpray", Vector3.new(1.2, 0.3, 1.2), CFrame.new(0, 9.1, 0), Color3.fromRGB(170, 220, 245), mall, Enum.Material.Glass, { transparency = 0.4, canCollide = false })
	local mist = Instance.new("ParticleEmitter")
	mist.Rate = 36
	mist.Lifetime = NumberRange.new(0.7, 1.2)
	mist.Speed = NumberRange.new(5, 9)
	mist.SpreadAngle = Vector2.new(16, 16)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Color = ColorSequence.new(Color3.fromRGB(180, 224, 245))
	mist.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.28),
		NumberSequenceKeypoint.new(1, 0.04),
	})
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.LightEmission = 0.35
	mist.Parent = spray
	local fountainLight = Instance.new("PointLight")
	fountainLight.Brightness = 1.4
	fountainLight.Range = 22
	fountainLight.Color = Color3.fromRGB(150, 210, 255)
	fountainLight.Parent = spray
	for i = 2, 8 do
		local a = ((i - 1) / 8) * math.pi * 2
		local px = math.sin(a) * 30
		local pz = math.cos(a) * 30
		column(mall, "Planter" .. i, Vector3.new(px, 1.7, pz), 1.8, 5.2, Color3.fromRGB(120, 96, 72))
		ball(mall, "Bush" .. i, Vector3.new(px, 3.6, pz), 4.4, Color3.fromRGB(52, 124, 58), Enum.Material.Grass)
	end
	for i = 1, 6 do
		local z = -120 + i * 36
		part("Bench", Vector3.new(8, 0.4, 2.2), CFrame.new(-18, 2.1, z), Color3.fromRGB(110, 78, 52), mall, Enum.Material.Wood)
		part("BenchLeg", Vector3.new(7.4, 1.1, 1.6), CFrame.new(-18, 1.45, z), Color3.fromRGB(50, 50, 54), mall, Enum.Material.Metal)
		part("Bench2", Vector3.new(8, 0.4, 2.2), CFrame.new(18, 2.1, z), Color3.fromRGB(110, 78, 52), mall, Enum.Material.Wood)
		part("BenchLeg2", Vector3.new(7.4, 1.1, 1.6), CFrame.new(18, 1.45, z), Color3.fromRGB(50, 50, 54), mall, Enum.Material.Metal)
	end
	part("Kiosk", Vector3.new(8, 7, 8), CFrame.new(22, 4.5, 70), Color3.fromRGB(36, 38, 46), mall, Enum.Material.SmoothPlastic)
	part("KioskTop", Vector3.new(9, 0.4, 9), CFrame.new(22, 8.2, 70), Theme.hot, mall, Enum.Material.SmoothPlastic)
	part("KioskScreen", Vector3.new(5.5, 3.2, 0.12), CFrame.new(22, 5.2, 65.9), Color3.fromRGB(40, 90, 160), mall, Enum.Material.Neon, { canCollide = false })

	-- Directory, info desk, ATM, trash, and hanging hall banners.
	part("InfoDesk", Vector3.new(10, 3.2, 3.2), CFrame.new(-22, 2.6, 78), Color3.fromRGB(70, 54, 42), mall, Enum.Material.Wood)
	part("InfoTop", Vector3.new(10.4, 0.2, 3.5), CFrame.new(-22, 4.3, 78), Color3.fromRGB(226, 218, 204), mall, Enum.Material.Marble)
	local directory = part("Directory", Vector3.new(8, 10, 0.4), CFrame.new(-22, 10.2, 80.2), Color3.fromRGB(24, 24, 28), mall)
	fascia(directory, "CIRCUIT  GLOW  TOYS  LOUVE  ORO", Color3.fromRGB(240, 220, 160))
	part("ATM", Vector3.new(2.4, 5.2, 1.6), CFrame.new(34, 3.6, 78), Color3.fromRGB(40, 44, 52), mall, Enum.Material.Metal)
	part("ATMScreen", Vector3.new(1.6, 1.2, 0.08), CFrame.new(34, 4.6, 77.15), Color3.fromRGB(50, 140, 90), mall, Enum.Material.Neon, { canCollide = false })
	for i = 1, 6 do
		local z = -90 + i * 32
		part("Trash" .. i, Vector3.new(1.6, 2.4, 1.6), CFrame.new(-24, 2.2, z), Color3.fromRGB(50, 54, 58), mall, Enum.Material.Metal)
		part("TrashLid" .. i, Vector3.new(1.8, 0.16, 1.8), CFrame.new(-24, 3.45, z), Color3.fromRGB(30, 32, 36), mall, Enum.Material.Metal)
	end
	for i = 1, 4 do
		local z = -80 + i * 40
		local banner = part("Banner" .. i, Vector3.new(10, 3.2, 0.2), CFrame.new(0, 17.4, z), Color3.fromRGB(18, 16, 20), mall, Enum.Material.SmoothPlastic, { canCollide = false })
		fascia(banner, if i % 2 == 0 then "HOT LOT MALL" else "STEAL  STASH  SELL", Theme.hot)
	end
	for i = 1, 4 do
		local x = if i <= 2 then -70 else 70
		local z = if i % 2 == 1 then -70 else 70
		column(mall, "HallPlanter" .. i, Vector3.new(x, 1.7, z), 1.6, 4.4, Color3.fromRGB(120, 96, 72))
		ball(mall, "HallBush" .. i, Vector3.new(x, 3.4, z), 3.8, Color3.fromRGB(52, 124, 58), Enum.Material.Grass)
	end

	-- Restrooms, fountain, cameras, charging bench, and a second directory.
	part("RestroomWall", Vector3.new(18, 12, 1.2), CFrame.new(-196, 7, 70), Color3.fromRGB(70, 74, 82), mall, Enum.Material.Concrete)
	local restSign = part("RestroomSign", Vector3.new(10, 1.6, 0.2), CFrame.new(-196, 12.4, 69.2), Color3.fromRGB(18, 18, 24), mall, Enum.Material.SmoothPlastic, { canCollide = false })
	fascia(restSign, "RESTROOMS", Color3.fromRGB(220, 230, 240))
	part("RestDoorL", Vector3.new(3.2, 7.2, 0.3), CFrame.new(-200, 4.6, 69.3), Color3.fromRGB(40, 44, 52), mall, Enum.Material.Metal)
	part("RestDoorR", Vector3.new(3.2, 7.2, 0.3), CFrame.new(-192, 4.6, 69.3), Color3.fromRGB(40, 44, 52), mall, Enum.Material.Metal)
	column(mall, "DrinkBase", Vector3.new(196, 1.6, 70), 1.4, 2.2, Color3.fromRGB(180, 186, 192))
	column(mall, "DrinkBowl", Vector3.new(196, 2.5, 70), 0.4, 2.6, Color3.fromRGB(160, 200, 220))
	part("ChargeBench", Vector3.new(8, 0.4, 2.2), CFrame.new(0, 2.1, 110), Color3.fromRGB(110, 78, 52), mall, Enum.Material.Wood)
	part("ChargeLeg", Vector3.new(7.4, 1.1, 1.6), CFrame.new(0, 1.45, 110), Color3.fromRGB(50, 50, 54), mall, Enum.Material.Metal)
	part("ChargePost", Vector3.new(0.4, 2.4, 0.4), CFrame.new(3.6, 3.3, 110), Color3.fromRGB(40, 44, 52), mall, Enum.Material.Metal)
	part("ChargePort", Vector3.new(0.5, 0.3, 0.2), CFrame.new(3.6, 4.4, 109.8), Color3.fromRGB(70, 180, 220), mall, Enum.Material.Neon, { canCollide = false })
	local directory2 = part("Directory2", Vector3.new(8, 10, 0.4), CFrame.new(22, 10.2, -80), Color3.fromRGB(24, 24, 28), mall)
	fascia(directory2, "COURT  ARCADE  THREAD  TOYS  FOOD", Color3.fromRGB(240, 220, 160), Enum.NormalId.Back)
	for i, pos in {
		Vector3.new(-40, 30, 40),
		Vector3.new(40, 30, 40),
		Vector3.new(-40, 30, -40),
		Vector3.new(40, 30, -40),
		Vector3.new(0, 30, 120),
		Vector3.new(120, 30, 0),
	} do
		local cam = Vector3.new(pos.X, 21.6, pos.Z)
		part("CamArm" .. i, Vector3.new(0.2, 0.2, 1.4), CFrame.new(cam), Color3.fromRGB(30, 30, 34), mall, Enum.Material.Metal, { canCollide = false })
		part("CamBody" .. i, Vector3.new(0.7, 0.45, 1.1), CFrame.new(cam + Vector3.new(0, -0.3, 0.6)), Color3.fromRGB(24, 24, 28), mall, Enum.Material.SmoothPlastic, { canCollide = false })
		part("CamLens" .. i, Vector3.new(0.28, 0.28, 0.12), CFrame.new(cam + Vector3.new(0, -0.3, 1.15)), Color3.fromRGB(20, 40, 70), mall, Enum.Material.Glass, { canCollide = false })
	end
	for i = 1, 8 do
		local z = -140 + i * 32
		part("FloorInlay" .. i, Vector3.new(6, 0.04, 6), CFrame.new(0, 1.16, z), Color3.fromRGB(196, 168, 120), mall, Enum.Material.Marble, { canCollide = false })
	end
	part("Escalator", Vector3.new(8, 1.2, 22), CFrame.new(62, 8.4, 36) * CFrame.Angles(math.rad(-28), 0, 0), Color3.fromRGB(70, 72, 78), mall, Enum.Material.Metal)
	part("EscalatorRailL", Vector3.new(0.3, 2.4, 22), CFrame.new(58.2, 9.6, 36) * CFrame.Angles(math.rad(-28), 0, 0), Color3.fromRGB(40, 40, 46), mall, Enum.Material.Metal)
	part("EscalatorRailR", Vector3.new(0.3, 2.4, 22), CFrame.new(65.8, 9.6, 36) * CFrame.Angles(math.rad(-28), 0, 0), Color3.fromRGB(40, 40, 46), mall, Enum.Material.Metal)

	-- Extra concourse life: seating islands, planters, floor tiles, and a photo wall.
	for i = 0, 7 do
		local x = -168 + i * 48
		if math.abs(x) > 36 then
			part("EwBench" .. i, Vector3.new(7.2, 0.4, 2.1), CFrame.new(x, 2.1, -16), Color3.fromRGB(110, 78, 52), mall, Enum.Material.Wood)
			part("EwBenchLeg" .. i, Vector3.new(6.6, 1.1, 1.5), CFrame.new(x, 1.45, -16), Color3.fromRGB(50, 50, 54), mall, Enum.Material.Metal)
			column(mall, "EwPlanter" .. i, Vector3.new(x, 1.7, 16), 1.6, 4.2, Color3.fromRGB(120, 96, 72))
			ball(mall, "EwBush" .. i, Vector3.new(x, 3.4, 16), 3.6, Color3.fromRGB(52, 124, 58), Enum.Material.Grass)
		end
	end
	for x = -180, 180, 20 do
		for z = -160, 160, 20 do
			if math.abs(x) > 28 or math.abs(z) > 28 then
				part("Tile", Vector3.new(18.6, 0.03, 18.6), CFrame.new(x, 1.12, z), Color3.fromRGB(228, 222, 210), mall, Enum.Material.Marble, { canCollide = false })
			end
		end
	end
	for i, pos in {
		Vector3.new(-42, 0, 118),
		Vector3.new(42, 0, 118),
		Vector3.new(-42, 0, -72),
		Vector3.new(42, 0, -72),
		Vector3.new(-150, 0, 70),
		Vector3.new(150, 0, 70),
		Vector3.new(-150, 0, -70),
		Vector3.new(150, 0, -70),
	} do
		part("HallIsle" .. i, Vector3.new(16, 0.2, 10), CFrame.new(pos + Vector3.new(0, 1.18, 0)), Color3.fromRGB(214, 196, 168), mall, Enum.Material.Wood, { canCollide = false })
		part("HallIsleBench" .. i, Vector3.new(8, 0.4, 2.2), CFrame.new(pos + Vector3.new(0, 2.1, 0)), Color3.fromRGB(110, 78, 52), mall, Enum.Material.Wood)
		column(mall, "HallIslePlant" .. i, pos + Vector3.new(5.4, 1.7, 2.6), 1.5, 3.4, Color3.fromRGB(120, 96, 72))
		ball(mall, "HallIsleBush" .. i, pos + Vector3.new(5.4, 3.3, 2.6), 3.2, Color3.fromRGB(52, 124, 58), Enum.Material.Grass)
	end
	part("PhotoWall", Vector3.new(16, 8, 0.4), CFrame.new(-48, 8, 118), Color3.fromRGB(28, 24, 32), mall, Enum.Material.SmoothPlastic)
	local photoSign = part("PhotoSign", Vector3.new(14, 1.4, 0.2), CFrame.new(-48, 12.6, 117.7), Color3.fromRGB(18, 16, 20), mall, Enum.Material.SmoothPlastic, { canCollide = false })
	fascia(photoSign, "HOT LOT MALL", Theme.hot)
	part("VendingA", Vector3.new(2.4, 6.2, 2.2), CFrame.new(48, 4.1, 118), Color3.fromRGB(40, 90, 160), mall, Enum.Material.SmoothPlastic)
	part("VendingB", Vector3.new(2.4, 6.2, 2.2), CFrame.new(51.2, 4.1, 118), Color3.fromRGB(180, 50, 60), mall, Enum.Material.SmoothPlastic)
	part("VendingGlassA", Vector3.new(1.8, 3.4, 0.08), CFrame.new(48, 4.4, 116.85), Color3.fromRGB(180, 220, 240), mall, Enum.Material.Glass, { transparency = 0.35, canCollide = false })
	part("VendingGlassB", Vector3.new(1.8, 3.4, 0.08), CFrame.new(51.2, 4.4, 116.85), Color3.fromRGB(180, 220, 240), mall, Enum.Material.Glass, { transparency = 0.35, canCollide = false })
	for i = 1, 5 do
		local z = -100 + i * 36
		part("HangRod" .. i, Vector3.new(0.12, 3.4, 0.12), CFrame.new(0, 21.8, z), Color3.fromRGB(48, 46, 52), mall, Enum.Material.Metal, { canCollide = false })
		local hang = part("HangLight" .. i, Vector3.new(3.2, 0.18, 3.2), CFrame.new(0, 20.0, z), Color3.fromRGB(255, 232, 200), mall, Enum.Material.SmoothPlastic, { canCollide = false })
		local hangLight = Instance.new("PointLight")
		hangLight.Brightness = 0.7
		hangLight.Range = 18
		hangLight.Color = Color3.fromRGB(255, 228, 196)
		hangLight.Parent = hang
	end

	local lightN = 0
	for z = -150, 150, 24 do
		lightN += 1
		lightAt(mall, "HallLightNS" .. lightN, Vector3.new(0, 22.9, z), 36)
		lightN += 1
		lightAt(mall, "HallLightNSL" .. lightN, Vector3.new(-56, 22.9, z), 32)
		lightN += 1
		lightAt(mall, "HallLightNSR" .. lightN, Vector3.new(56, 22.9, z), 32)
	end
	for x = -180, 180, 24 do
		if math.abs(x) > 20 then
			lightN += 1
			lightAt(mall, "HallLightEW" .. lightN, Vector3.new(x, 22.9, 0), 36)
			lightN += 1
			lightAt(mall, "HallLightEWN" .. lightN, Vector3.new(x, 22.9, -56), 32)
			lightN += 1
			lightAt(mall, "HallLightEWS" .. lightN, Vector3.new(x, 22.9, 56), 32)
		end
	end
	for _, pos in {
		Vector3.new(-168, 22.9, -150),
		Vector3.new(168, 22.9, -150),
		Vector3.new(-168, 22.9, 150),
		Vector3.new(168, 22.9, 150),
		Vector3.new(-168, 22.9, -90),
		Vector3.new(168, 22.9, -90),
		Vector3.new(-168, 22.9, 90),
		Vector3.new(168, 22.9, 90),
		Vector3.new(-112, 22.9, -150),
		Vector3.new(112, 22.9, 150),
		Vector3.new(-112, 22.9, 150),
		Vector3.new(112, 22.9, -150),
		Vector3.new(-200, 22.9, 0),
		Vector3.new(200, 22.9, 0),
		Vector3.new(0, 22.9, -175),
		Vector3.new(0, 22.9, 175),
		Vector3.new(-200, 22.9, -160),
		Vector3.new(200, 22.9, -160),
		Vector3.new(-200, 22.9, 160),
		Vector3.new(200, 22.9, 160),
		Vector3.new(-112, 22.9, -112),
		Vector3.new(112, 22.9, -112),
		Vector3.new(-112, 22.9, 112),
		Vector3.new(112, 22.9, 112),
		Vector3.new(-200, 22.9, -90),
		Vector3.new(200, 22.9, 90),
		Vector3.new(-200, 22.9, 90),
		Vector3.new(200, 22.9, -90),
		Vector3.new(-56, 22.9, -175),
		Vector3.new(56, 22.9, -175),
		Vector3.new(-56, 22.9, 175),
		Vector3.new(56, 22.9, 175),
	} do
		lightN += 1
		lightAt(mall, "HallLightOuter" .. lightN, pos, 42)
	end
	for i, pos in {
		Vector3.new(-200, 13.5, -170),
		Vector3.new(200, 13.5, -170),
		Vector3.new(-200, 13.5, 170),
		Vector3.new(200, 13.5, 170),
		Vector3.new(-210, 13.5, -90),
		Vector3.new(210, 13.5, -90),
		Vector3.new(-210, 13.5, 90),
		Vector3.new(210, 13.5, 90),
		Vector3.new(-90, 13.5, -175),
		Vector3.new(90, 13.5, -175),
		Vector3.new(-90, 13.5, 175),
		Vector3.new(90, 13.5, 175),
	} do
		local fill = part("CornerFill" .. i, Vector3.new(1.2, 0.3, 1.2), CFrame.new(pos), Color3.fromRGB(255, 232, 206), mall, Enum.Material.SmoothPlastic, { canCollide = false })
		local pl = Instance.new("PointLight")
		pl.Brightness = 1.15
		pl.Range = 30
		pl.Color = Color3.fromRGB(255, 230, 200)
		pl.Parent = fill
	end
	for i, pos in {
		Vector3.new(-188, 0, -168),
		Vector3.new(188, 0, 168),
		Vector3.new(-188, 0, 168),
		Vector3.new(188, 0, -40),
		Vector3.new(-40, 0, -168),
		Vector3.new(40, 0, 168),
	} do
		part("CornerIsle" .. i, Vector3.new(14, 0.2, 10), CFrame.new(pos + Vector3.new(0, 1.18, 0)), Color3.fromRGB(214, 196, 168), mall, Enum.Material.Wood, { canCollide = false })
		part("CornerBench" .. i, Vector3.new(8, 0.4, 2.2), CFrame.new(pos + Vector3.new(0, 2.1, 0)), Color3.fromRGB(110, 78, 52), mall, Enum.Material.Wood)
		column(mall, "CornerPlant" .. i, pos + Vector3.new(5.2, 1.7, 2.4), 1.5, 3.2, Color3.fromRGB(120, 96, 72))
		ball(mall, "CornerBush" .. i, pos + Vector3.new(5.2, 3.3, 2.4), 3.0, Color3.fromRGB(52, 124, 58), Enum.Material.Grass)
	end

	local shelves: { Shelf } = {}
	local n = 0
	local function addLootSpot(cf: CFrame, zone: string, store: string)
		n += 1
		table.insert(shelves, {
			index = n,
			cframe = cf,
			occupied = nil,
			zone = zone,
			store = store,
		})
	end

	local function shopLook(name: string): (Color3, Color3, Enum.Material, Color3)
		if name == "CIRCUIT" or name == "ARCADE" then
			return Color3.fromRGB(132, 140, 156), Color3.fromRGB(168, 176, 190), Enum.Material.SmoothPlastic, Color3.fromRGB(70, 150, 255)
		elseif name == "GLOW" or name == "VELVET" then
			return Color3.fromRGB(156, 112, 116), Color3.fromRGB(168, 118, 122), Enum.Material.Marble, Color3.fromRGB(220, 140, 150)
		elseif name == "KICKS" or name == "COURT" then
			return Color3.fromRGB(196, 176, 146), Color3.fromRGB(214, 206, 192), Enum.Material.WoodPlanks, Color3.fromRGB(255, 120, 40)
		elseif name == "CASE" then
			return Color3.fromRGB(128, 112, 92), Color3.fromRGB(164, 142, 116), Enum.Material.Marble, Color3.fromRGB(220, 180, 80)
		elseif name == "BAGS" then
			return Color3.fromRGB(142, 112, 120), Color3.fromRGB(176, 142, 150), Enum.Material.Marble, Color3.fromRGB(180, 70, 90)
		elseif name == "PANTRY" then
			return Color3.fromRGB(214, 206, 186), Color3.fromRGB(232, 224, 206), Enum.Material.SmoothPlastic, Color3.fromRGB(80, 180, 110)
		elseif name == "THREAD" then
			return Color3.fromRGB(142, 112, 86), Color3.fromRGB(156, 124, 102), Enum.Material.WoodPlanks, Color3.fromRGB(200, 120, 70)
		elseif name == "LENS" then
			return Color3.fromRGB(150, 156, 164), Color3.fromRGB(176, 182, 190), Enum.Material.Marble, Color3.fromRGB(40, 40, 48)
		elseif name == "SOUND" or name == "PULSE" then
			return Color3.fromRGB(124, 134, 150), Color3.fromRGB(160, 170, 186), Enum.Material.SmoothPlastic, Color3.fromRGB(70, 180, 220)
		elseif name == "TOYS" then
			return Color3.fromRGB(62, 118, 164), Color3.fromRGB(176, 148, 64), Enum.Material.SmoothPlastic, Color3.fromRGB(255, 90, 120)
		end
		return Color3.fromRGB(214, 208, 198), Color3.fromRGB(236, 230, 222), Enum.Material.Marble, Color3.fromRGB(180, 180, 186)
	end

	local function dressShop(folder: Folder, name: string, cf: CFrame, width: number, depth: number, accent: Color3)
		local floorCol, wallCol = shopLook(name)
		part(name .. "FloorTint", Vector3.new(width - 1, 0.08, depth - 1), cf * CFrame.new(0, 0.22, 0), floorCol, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "WallWash", Vector3.new(width - 1.2, 14, 0.2), cf * CFrame.new(0, 8, depth / 2 - 0.55), wallCol, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "WallL", Vector3.new(0.18, 14, depth - 2), cf * CFrame.new(-width / 2 + 0.62, 8, 0), wallCol, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "WallR", Vector3.new(0.18, 14, depth - 2), cf * CFrame.new(width / 2 - 0.62, 8, 0), wallCol, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "BaseL", Vector3.new(0.28, 0.7, depth - 2), cf * CFrame.new(-width / 2 + 0.7, 0.55, 0), accent, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "BaseR", Vector3.new(0.28, 0.7, depth - 2), cf * CFrame.new(width / 2 - 0.7, 0.55, 0), accent, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "Soffit", Vector3.new(width - 1.4, 0.22, depth - 1.4), cf * CFrame.new(0, 15.3, 0), Color3.fromRGB(168, 160, 150), folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "Led", Vector3.new(width - 2, 0.14, 0.14), cf * CFrame.new(0, 14.6, -depth / 2 + 0.4), accent, folder, Enum.Material.Neon, { canCollide = false })
		part(name .. "CoveL", Vector3.new(0.12, 0.12, depth - 3), cf * CFrame.new(-width / 2 + 1.1, 14.4, 0), accent, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "CoveR", Vector3.new(0.12, 0.12, depth - 3), cf * CFrame.new(width / 2 - 1.1, 14.4, 0), accent, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "Register", Vector3.new(1.6, 0.8, 1.2), cf * CFrame.new(width * 0.28, 3.6, depth / 2 - 4), Color3.fromRGB(24, 24, 28), folder, Enum.Material.SmoothPlastic)
		part(name .. "Screen", Vector3.new(1.2, 0.75, 0.08), cf * CFrame.new(width * 0.28, 4.3, depth / 2 - 4.55), accent, folder, Enum.Material.Neon, { canCollide = false })
		part(name .. "BagStand", Vector3.new(1.1, 2.2, 1.1), cf * CFrame.new(width * 0.28 + 2.4, 2.2, depth / 2 - 4), Color3.fromRGB(40, 40, 46), folder, Enum.Material.SmoothPlastic)
		local darkShop = name == "CIRCUIT" or name == "ARCADE" or name == "SOUND" or name == "CASE" or name == "BAGS" or name == "PULSE"
		local boost = if darkShop then 1.04 elseif name == "GLOW" or name == "VELVET" then 0.78 else 0.9
		if width > 70 then
			shopLight(folder, name .. "LightL", (cf * CFrame.new(-width * 0.28, 14.4, 0)).Position, 34, boost)
			shopLight(folder, name .. "LightR", (cf * CFrame.new(width * 0.28, 14.4, 0)).Position, 34, boost)
			shopLight(folder, name .. "LightFront", (cf * CFrame.new(0, 14.2, -depth * 0.22)).Position, 30, boost)
		else
			shopLight(folder, name .. "LightBack", (cf * CFrame.new(0, 14.4, depth * 0.18)).Position, 30, boost)
			shopLight(folder, name .. "LightFront", (cf * CFrame.new(0, 14.2, -depth * 0.2)).Position, 28, boost)
		end
		shopLight(folder, name .. "Fill", (cf * CFrame.new(0, 9.2, 0)).Position, 26, if darkShop then 0.96 else 0.88)
		local doorLamp = part(name .. "DoorLamp", Vector3.new(6.4, 0.18, 1.2), cf * CFrame.new(0, 12.6, -depth / 2 - 1.4), Color3.fromRGB(255, 232, 206), folder, Enum.Material.SmoothPlastic, { canCollide = false })
		local doorLight = Instance.new("PointLight")
		doorLight.Brightness = 0.72
		doorLight.Range = 20
		doorLight.Color = Color3.fromRGB(255, 230, 200)
		doorLight.Parent = doorLamp
		local doorWash = Instance.new("SurfaceLight")
		doorWash.Face = Enum.NormalId.Bottom
		doorWash.Brightness = 0.52
		doorWash.Range = 18
		doorWash.Angle = 110
		doorWash.Color = Color3.fromRGB(255, 228, 198)
		doorWash.Parent = doorLamp

		-- Window displays so the storefront reads from the mall hall.
		part(name .. "WinShelfL", Vector3.new(math.max(6, width * 0.22), 0.18, 1.6), cf * CFrame.new(-width * 0.28, 2.4, -depth / 2 + 1.4), wallCol, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		part(name .. "WinShelfR", Vector3.new(math.max(6, width * 0.22), 0.18, 1.6), cf * CFrame.new(width * 0.28, 2.4, -depth / 2 + 1.4), wallCol, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		for i = 0, 2 do
			stockPiece(folder, cf * CFrame.new(-width * 0.28 - 1.6 + i * 1.6, 3.15, -depth / 2 + 1.4), name, i + 3)
			stockPiece(folder, cf * CFrame.new(width * 0.28 - 1.6 + i * 1.6, 3.15, -depth / 2 + 1.4), name, i + 8)
		end

		if name == "CIRCUIT" or name == "ARCADE" then
			local tvCount = if width > 70 then 5 else 3
			local span = if tvCount == 5 then 8 else 7
			for i = 0, tvCount - 1 do
				local x = -((tvCount - 1) * span) / 2 + i * span
				part(name .. "TV" .. i, Vector3.new(7.4, 4.4, 0.28), cf * CFrame.new(x, 7.2, depth / 2 - 0.7), Color3.fromRGB(12, 12, 16), folder, Enum.Material.SmoothPlastic)
				local screen = part(name .. "TVScreen" .. i, Vector3.new(6.9, 3.95, 0.08), cf * CFrame.new(x, 7.2, depth / 2 - 0.86), Color3.fromRGB(18, 28, 48), folder, Enum.Material.SmoothPlastic, { canCollide = false })
				local sg = Instance.new("SurfaceGui")
				sg.Face = Enum.NormalId.Front
				sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				sg.PixelsPerStud = 20
				sg.LightInfluence = 0
				sg.Parent = screen
				local bg = Instance.new("Frame")
				bg.Size = UDim2.fromScale(1, 1)
				bg.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(18, 42, 88) else Color3.fromRGB(48, 18, 72)
				bg.BorderSizePixel = 0
				bg.Parent = sg
				local title = Instance.new("TextLabel")
				title.BackgroundTransparency = 1
				title.Size = UDim2.new(1, 0, 0.28, 0)
				title.Position = UDim2.fromScale(0, 0.08)
				title.Font = Enum.Font.FredokaOne
				title.TextScaled = true
				title.TextColor3 = Color3.fromRGB(240, 244, 255)
				title.Text = if i % 2 == 0 then "MBOX ARENA" else "gameStation LIVE"
				title.Parent = bg
				local bar = Instance.new("Frame")
				bar.Size = UDim2.new(0.72, 0, 0.08, 0)
				bar.Position = UDim2.fromScale(0.14, 0.72)
				bar.BackgroundColor3 = Color3.fromRGB(80, 220, 140)
				bar.BorderSizePixel = 0
				bar.Parent = bg
			end
			part(name .. "Demo", Vector3.new(12, 2.2, 4.4), cf * CFrame.new(-width * 0.28, 2.15, depth / 2 - 7), Color3.fromRGB(24, 28, 36), folder, Enum.Material.Metal)
			part(name .. "DemoTop", Vector3.new(12.2, 0.16, 4.6), cf * CFrame.new(-width * 0.28, 3.3, depth / 2 - 7), Color3.fromRGB(40, 46, 58), folder, Enum.Material.SmoothPlastic)
			if not ItemFactory.placeDisplay("Mbox", cf * CFrame.new(-width * 0.28 - 2.4, 4.2, depth / 2 - 7), folder, 0.95) then
				part(name .. "DemoMbox", Vector3.new(1.1, 1.4, 0.7), cf * CFrame.new(-width * 0.28 - 2.4, 4.1, depth / 2 - 7), Color3.fromRGB(22, 26, 22), folder, Enum.Material.SmoothPlastic, { canCollide = false })
			end
			if not ItemFactory.placeDisplay("gameStation", cf * CFrame.new(-width * 0.28 + 2.2, 4.3, depth / 2 - 7), folder, 0.95) then
				part(name .. "DemoGS", Vector3.new(0.7, 1.7, 1.5), cf * CFrame.new(-width * 0.28 + 2.2, 4.25, depth / 2 - 7), Color3.fromRGB(236, 238, 242), folder, Enum.Material.SmoothPlastic, { canCollide = false })
			end
			ItemFactory.placeDisplay("NexPhone", cf * CFrame.new(-width * 0.28, 4.15, depth / 2 - 7), folder, 0.85)
			part(name .. "PadWall", Vector3.new(width * 0.42, 5.5, 0.3), cf * CFrame.new(width * 0.22, 6.2, depth / 2 - 0.85), Color3.fromRGB(22, 26, 34), folder, Enum.Material.SmoothPlastic, { canCollide = false })
			for i = 0, 5 do
				local padCf = cf * CFrame.new(width * 0.08 + (i % 3) * 2.2, 5.2 + math.floor(i / 3) * 2.1, depth / 2 - 1.15)
				if not ItemFactory.placeDisplay("MboxPad", padCf, folder, 0.7) then
					part(name .. "HangPad" .. i, Vector3.new(1.15, 0.28, 0.55), padCf, Color3.fromRGB(28, 32, 28), folder, Enum.Material.SmoothPlastic, { canCollide = false })
				end
			end
			local sign = part(name .. "BrandSign", Vector3.new(10, 1.6, 0.2), cf * CFrame.new(0, 12.4, depth / 2 - 0.9), Color3.fromRGB(16, 18, 24), folder, Enum.Material.SmoothPlastic, { canCollide = false })
			fascia(sign, "MBOX  ·  gameStation", Color3.fromRGB(180, 220, 255))
		elseif name == "GLOW" or name == "VELVET" then
			part(name .. "Vanity", Vector3.new(9, 2.6, 2.6), cf * CFrame.new(-width * 0.26, 2.3, -depth / 2 + 7), Color3.fromRGB(186, 150, 148), folder, Enum.Material.SmoothPlastic)
			part(name .. "Mirror", Vector3.new(7.2, 5.2, 0.12), cf * CFrame.new(-width * 0.26, 6.5, -depth / 2 + 5.9), Color3.fromRGB(200, 214, 224), folder, Enum.Material.Glass, { transparency = 0.22 })
			part(name .. "Vanity2", Vector3.new(7, 2.6, 2.4), cf * CFrame.new(width * 0.26, 2.3, depth / 2 - 6), Color3.fromRGB(186, 150, 148), folder, Enum.Material.SmoothPlastic)
			part(name .. "Mirror2", Vector3.new(5.6, 4.4, 0.12), cf * CFrame.new(width * 0.26, 6.2, depth / 2 - 4.9), Color3.fromRGB(200, 214, 224), folder, Enum.Material.Glass, { transparency = 0.22 })
			local testerIds = { "VyxLip", "RoodeTint", "RoodeBlush", "VyxPalette", "LumaPerfume", "VyxMascara", "RoodeLipOil", "LumaNails", "VyxSpray", "VyxGloss", "RoodeBronzer", "LumaSerum" }
			for i = 1, 12 do
				local testerCf = cf * CFrame.new(-width * 0.26 - 4.4 + i * 0.78, 3.95, -depth / 2 + 7)
				if not ItemFactory.placeDisplay(testerIds[i], testerCf, folder, 0.78) then
					stockPiece(folder, testerCf, name, i + 4)
				end
			end
			part(name .. "Island", Vector3.new(8.4, 2.2, 3.2), cf * CFrame.new(0, 2.15, -depth / 2 + 12.4), Color3.fromRGB(186, 150, 148), folder, Enum.Material.SmoothPlastic)
			local islandIds = { "VyxPencil", "RoodeStick", "LumaCompact", "VyxShadow", "RoodeSetting", "LumaMist" }
			for i = 1, 6 do
				local islandCf = cf * CFrame.new(-3.2 + (i - 1) * 1.25, 3.55, -depth / 2 + 12.4)
				if not ItemFactory.placeDisplay(islandIds[i], islandCf, folder, 0.82) then
					stockPiece(folder, islandCf, name, i + 9)
				end
			end
			if name == "VELVET" then
				local dressIds = { "SilkSlip", "VelvetGown", "LouveMini", "OroMidi", "VelvetCocktail", "OroSequin", "SatinHalter", "VelvetWrapMidi" }
				part(name .. "DressRail", Vector3.new(14.4, 0.1, 0.1), cf * CFrame.new(width * 0.18, 6.5, depth / 2 - 3.4), Color3.fromRGB(180, 180, 186), folder, Enum.Material.Metal)
				for i = 1, 8 do
					local hangCf = cf * CFrame.new(width * 0.18 - 6.2 + (i - 1) * 1.7, 5.15, depth / 2 - 3.4)
					if not ItemFactory.placeDisplay(dressIds[i], hangCf, folder, 1.02) then
						stockPiece(folder, hangCf, "THREAD", i + 1)
					end
				end
				local sideIds = { "OroOffShoulder", "SatinTea", "VelvetRuffle", "OroMermaid", "SilkCami", "SatinWrap" }
				part(name .. "DressRailL", Vector3.new(0.1, 0.1, 12.4), cf * CFrame.new(-width / 2 + 3.2, 6.5, 2), Color3.fromRGB(180, 180, 186), folder, Enum.Material.Metal)
				part(name .. "DressRailR", Vector3.new(0.1, 0.1, 12.4), cf * CFrame.new(width / 2 - 3.2, 6.5, 2), Color3.fromRGB(180, 180, 186), folder, Enum.Material.Metal)
				for i = 1, 6 do
					local z = -4.5 + (i - 1) * 2.1
					ItemFactory.placeDisplay(sideIds[i], cf * CFrame.new(-width / 2 + 3.2, 5.15, z) * CFrame.Angles(0, math.rad(90), 0), folder, 1.0)
					ItemFactory.placeDisplay(sideIds[((i + 2) % 6) + 1], cf * CFrame.new(width / 2 - 3.2, 5.15, z) * CFrame.Angles(0, math.rad(-90), 0), folder, 1.0)
				end
				part(name .. "MannA", Vector3.new(1.3, 4.0, 0.8), cf * CFrame.new(-width * 0.28, 3.4, 8), Color3.fromRGB(220, 200, 186), folder, Enum.Material.SmoothPlastic)
				part(name .. "MannB", Vector3.new(1.3, 4.0, 0.8), cf * CFrame.new(width * 0.28, 3.4, 8), Color3.fromRGB(220, 200, 186), folder, Enum.Material.SmoothPlastic)
				ItemFactory.placeDisplay("VelvetGown", cf * CFrame.new(-width * 0.28, 4.3, 8), folder, 1.08)
				ItemFactory.placeDisplay("OroMermaid", cf * CFrame.new(width * 0.28, 4.3, 8), folder, 1.08)
			end
			for row = 0, 2 do
				for col = 0, 5 do
					stockPiece(folder, cf * CFrame.new(-width * 0.18 + col * 1.35, 3.4 + row * 2.0, depth / 2 - 1.15), name, row * 6 + col)
				end
			end
			part(name .. "LipTower", Vector3.new(1.4, 4.6, 1.4), cf * CFrame.new(width * 0.34, 3.3, -depth / 2 + 6.4), Color3.fromRGB(92, 48, 58), folder, Enum.Material.SmoothPlastic)
			for i = 0, 5 do
				stockPiece(folder, cf * CFrame.new(width * 0.34, 2.2 + i * 0.7, -depth / 2 + 6.4), name, i + 3)
			end
			part(name .. "Stool", Vector3.new(1.6, 1.4, 1.6), cf * CFrame.new(-width * 0.26, 1.7, -depth / 2 + 9.2), Color3.fromRGB(92, 48, 58), folder, Enum.Material.Fabric)
			local sign = part(name .. "BrandSign", Vector3.new(9, 1.5, 0.18), cf * CFrame.new(0, 12.3, depth / 2 - 0.85), Color3.fromRGB(92, 48, 58), folder, Enum.Material.SmoothPlastic, { canCollide = false })
			fascia(sign, "ROODE  ·  VYX  ·  LUMA", Color3.fromRGB(240, 190, 200))
		elseif name == "KICKS" or name == "COURT" then
			local cols = if width > 60 then 8 else 5
			for row = 0, 3 do
				for col = 0, cols - 1 do
					local x = -width / 2 + 3.2 + col * ((width - 6) / math.max(1, cols - 1))
					part(name .. "Cubby" .. row .. col, Vector3.new(2.3, 1.7, 1.5), cf * CFrame.new(x, 2.3 + row * 2.05, depth / 2 - 1.35), Color3.fromRGB(78, 64, 52), folder, Enum.Material.Wood)
					local shoeIds = { "CourtKicks", "NightKicks", "StrideHigh", "KovaRunners" }
					local shoeId = shoeIds[((row + col) % #shoeIds) + 1]
					if not ItemFactory.placeDisplay(shoeId, cf * CFrame.new(x, 2.55 + row * 2.05, depth / 2 - 1.55), folder, 0.62) then
						local upper = KICK_COLORS[((row + col) % #KICK_COLORS) + 1]
						part(name .. "Pair" .. row .. col, Vector3.new(0.72, 0.36, 1.15), cf * CFrame.new(x, 2.5 + row * 2.05, depth / 2 - 1.55), upper, folder, Enum.Material.SmoothPlastic, { canCollide = false })
					end
				end
			end
			part(name .. "Bench", Vector3.new(8, 1.1, 2.2), cf * CFrame.new(-width * 0.22, 1.65, -depth / 2 + 8), Color3.fromRGB(70, 54, 42), folder, Enum.Material.Wood)
			part(name .. "Table", Vector3.new(6, 2.1, 3), cf * CFrame.new(width * 0.18, 2.15, -depth / 2 + 8), Color3.fromRGB(92, 78, 64), folder, Enum.Material.Wood)
			stockPiece(folder, cf * CFrame.new(width * 0.18 - 1.2, 3.5, -depth / 2 + 8), name, 2)
			stockPiece(folder, cf * CFrame.new(width * 0.18 + 1.2, 3.5, -depth / 2 + 8), name, 5)
		elseif name == "CASE" then
			part(name .. "JewelCase", Vector3.new(11, 2.8, 2.8), cf * CFrame.new(0, 2.4, -depth / 2 + 7), Color3.fromRGB(28, 22, 18), folder, Enum.Material.Metal)
			part(name .. "JewelGlass", Vector3.new(10.6, 0.12, 2.5), cf * CFrame.new(0, 3.85, -depth / 2 + 7), Color3.fromRGB(200, 220, 230), folder, Enum.Material.Glass, { transparency = 0.32 })
			part(name .. "JewelLight", Vector3.new(10, 0.08, 0.08), cf * CFrame.new(0, 3.7, -depth / 2 + 7), Color3.fromRGB(255, 220, 140), folder, Enum.Material.Neon, { canCollide = false })
			for i = -2, 2 do
				part(name .. "Jewel" .. i, Vector3.new(0.5, 0.18, 0.5), cf * CFrame.new(i * 1.6, 3.55, -depth / 2 + 7), Color3.fromRGB(230, 200, 90), folder, Enum.Material.Metal, { canCollide = false })
			end
			part(name .. "WallCase", Vector3.new(width - 8, 6, 1.2), cf * CFrame.new(0, 6.4, depth / 2 - 1.3), Color3.fromRGB(36, 28, 22), folder, Enum.Material.Wood)
			for i = 0, 4 do
				stockPiece(folder, cf * CFrame.new(-4 + i * 2, 6.4, depth / 2 - 1.9), name, i)
			end
		elseif name == "BAGS" then
			for i = -1, 1 do
				part(name .. "Pedestal" .. i, Vector3.new(2.4, 2.5, 2.4), cf * CFrame.new(i * 5.2, 2.25, -depth / 2 + 6.5), Color3.fromRGB(40, 32, 36), folder, Enum.Material.Marble)
				local bagId = if i == 0 then "LouveTote" elseif i == 1 then "OroBag" else "SilkBag"
				if not ItemFactory.placeDisplay(bagId, cf * CFrame.new(i * 5.2, 4.15, -depth / 2 + 6.5), folder, 0.9) then
					local bagCol = if i == 0 then Color3.fromRGB(92, 62, 38) elseif i == 1 then Color3.fromRGB(28, 28, 32) else Color3.fromRGB(160, 40, 70)
					part(name .. "ShowBag" .. i, Vector3.new(1.3, 1.0, 0.55), cf * CFrame.new(i * 5.2, 3.95, -depth / 2 + 6.5), bagCol, folder, Enum.Material.Fabric, { canCollide = false })
				end
			end
			for i = 0, 4 do
				stockPiece(folder, cf * CFrame.new(-4 + i * 2, 5.6, depth / 2 - 1.4), name, i)
			end
		elseif name == "THREAD" then
			local hangIds = { "LouveTrack", "RidgeShell", "LeatherJacket", "PufferCoat", "SilkSlip", "VelvetGown", "LouveShirt", "SatinTea" }
			part(name .. "Rack", Vector3.new(12.4, 0.12, 0.12), cf * CFrame.new(-width * 0.12, 6.4, depth / 2 - 3.2), Color3.fromRGB(180, 180, 186), folder, Enum.Material.Metal)
			for i = 1, 8 do
				local hangCf = cf * CFrame.new(-width * 0.12 - 5.4 + (i - 1) * 1.5, 5.2, depth / 2 - 3.2)
				if not ItemFactory.placeDisplay(hangIds[i], hangCf, folder, 0.92) then
					stockPiece(folder, hangCf, "THREAD", i + 1)
				end
			end
			part(name .. "DressRail", Vector3.new(12.6, 0.1, 0.1), cf * CFrame.new(width * 0.08, 6.4, -depth / 2 + 8.4), Color3.fromRGB(180, 180, 186), folder, Enum.Material.Metal)
			local dressIds = { "LouveMini", "OroMidi", "SatinWrap", "SilkSlip", "VelvetCocktail", "SilkCami", "VelvetWrapMidi", "VelvetRuffle" }
			for i = 1, 8 do
				local hangCf = cf * CFrame.new(width * 0.08 - 6.0 + (i - 1) * 1.65, 5.15, -depth / 2 + 8.4)
				if not ItemFactory.placeDisplay(dressIds[i], hangCf, folder, 1.0) then
					stockPiece(folder, hangCf, "THREAD", i + 3)
				end
			end
			part(name .. "DressRailSide", Vector3.new(0.1, 0.1, 10.2), cf * CFrame.new(-width / 2 + 3.1, 6.4, 1.2), Color3.fromRGB(180, 180, 186), folder, Enum.Material.Metal)
			local sideDress = { "OroOffShoulder", "OroMermaid", "LouveBlazer", "VelvetColumn" }
			for i = 1, 4 do
				ItemFactory.placeDisplay(sideDress[i], cf * CFrame.new(-width / 2 + 3.1, 5.15, -3.2 + (i - 1) * 2.2) * CFrame.Angles(0, math.rad(90), 0), folder, 0.98)
			end
			part(name .. "FoldTable", Vector3.new(6.4, 2.1, 2.4), cf * CFrame.new(-width * 0.08, 2.15, -depth / 2 + 8.2), Color3.fromRGB(92, 70, 52), folder, Enum.Material.Wood)
			for i = 0, 3 do
				part(name .. "Fold" .. i, Vector3.new(1.2, 0.22, 0.9), cf * CFrame.new(-width * 0.08 - 2.1 + i * 1.4, 3.35, -depth / 2 + 8.2), Color3.fromRGB(180 - i * 20, 70 + i * 10, 90), folder, Enum.Material.Fabric, { canCollide = false })
			end
			part(name .. "Mannequin", Vector3.new(1.4, 4.2, 0.8), cf * CFrame.new(width * 0.22, 3.4, -depth / 2 + 6), Color3.fromRGB(220, 200, 186), folder, Enum.Material.SmoothPlastic)
			if not ItemFactory.placeDisplay("VelvetGown", cf * CFrame.new(width * 0.22, 4.3, -depth / 2 + 6), folder, 1.05) then
				stockPiece(folder, cf * CFrame.new(width * 0.22, 4.3, -depth / 2 + 6), "THREAD", 5)
			end
			local sign = part(name .. "BrandSign", Vector3.new(12, 1.5, 0.18), cf * CFrame.new(0, 12.3, depth / 2 - 0.85), Color3.fromRGB(28, 22, 18), folder, Enum.Material.SmoothPlastic, { canCollide = false })
			fascia(sign, "LOUVE  ·  DRESSES  ·  ORO", Color3.fromRGB(220, 190, 120))
			if not ItemFactory.placeProp("Mannequin", cf * CFrame.new(-width * 0.28, 3.5, -depth / 2 + 6.2), folder, 1.05) then
				part(name .. "MannL", Vector3.new(1.3, 4.0, 0.8), cf * CFrame.new(-width * 0.28, 3.4, -depth / 2 + 6.2), Color3.fromRGB(220, 200, 186), folder, Enum.Material.SmoothPlastic)
				stockPiece(folder, cf * CFrame.new(-width * 0.28, 4.2, -depth / 2 + 6.2), "THREAD", 4)
			end
			if not ItemFactory.placeProp("Mannequin", cf * CFrame.new(width * 0.28, 3.5, depth / 2 - 6.4), folder, 1.05) then
				part(name .. "MannR", Vector3.new(1.3, 4.0, 0.8), cf * CFrame.new(width * 0.28, 3.4, depth / 2 - 6.4), Color3.fromRGB(220, 200, 186), folder, Enum.Material.SmoothPlastic)
				stockPiece(folder, cf * CFrame.new(width * 0.28, 4.2, depth / 2 - 6.4), "THREAD", 7)
			end
		elseif name == "SOUND" then
			part(name .. "Booth", Vector3.new(7, 7.2, 6.4), cf * CFrame.new(-width * 0.26, 4.6, depth / 2 - 5.2), Color3.fromRGB(28, 30, 38), folder, Enum.Material.SmoothPlastic)
			part(name .. "BoothGlass", Vector3.new(6.2, 4.2, 0.12), cf * CFrame.new(-width * 0.26, 5.1, depth / 2 - 8.4), Color3.fromRGB(160, 190, 210), folder, Enum.Material.Glass, { transparency = 0.38 })
			for i = 0, 3 do
				stockPiece(folder, cf * CFrame.new(width * 0.12 + (i % 2) * 2.2, 4.2 + math.floor(i / 2) * 2.2, depth / 2 - 1.3), name, i)
			end
		elseif name == "LENS" then
			part(name .. "MirrorWall", Vector3.new(width - 4, 8.2, 0.12), cf * CFrame.new(0, 7, depth / 2 - 0.7), Color3.fromRGB(190, 206, 216), folder, Enum.Material.Glass, { transparency = 0.18 })
			for i = 0, 5 do
				stockPiece(folder, cf * CFrame.new(-4.5 + i * 1.8, 4.6, depth / 2 - 1.2), name, i)
			end
		elseif name == "PANTRY" then
			part(name .. "Fridge", Vector3.new(9, 8.2, 3.2), cf * CFrame.new(-width * 0.28, 5.1, depth / 2 - 3.2), Color3.fromRGB(220, 226, 230), folder, Enum.Material.Metal)
			part(name .. "FridgeGlass", Vector3.new(8.2, 6.6, 0.12), cf * CFrame.new(-width * 0.28, 5.1, depth / 2 - 4.8), Color3.fromRGB(180, 210, 220), folder, Enum.Material.Glass, { transparency = 0.38 })
			for row = 0, 2 do
				for col = 0, 3 do
					stockPiece(folder, cf * CFrame.new(-width * 0.28 - 2.4 + col * 1.5, 3.2 + row * 2.0, depth / 2 - 4.4), name, row * 4 + col)
				end
			end
		elseif name == "PULSE" then
			part(name .. "Bench", Vector3.new(7, 1.2, 2.2), cf * CFrame.new(-width * 0.22, 1.7, depth / 2 - 5.2), Color3.fromRGB(30, 30, 34), folder, Enum.Material.SmoothPlastic)
			part(name .. "Rack", Vector3.new(5, 4.4, 1.3), cf * CFrame.new(width * 0.08, 3.2, depth / 2 - 2.1), Color3.fromRGB(40, 42, 48), folder, Enum.Material.Metal)
			for i = 0, 3 do
				stockPiece(folder, cf * CFrame.new(width * 0.08 - 1.5 + (i % 2) * 2.2, 3.4 + math.floor(i / 2) * 1.8, depth / 2 - 2.6), name, i)
			end
		elseif name == "TOYS" then
			part(name .. "BinA", Vector3.new(6.4, 2.2, 3.2), cf * CFrame.new(-width * 0.26, 2.1, -depth / 2 + 7), Color3.fromRGB(255, 90, 120), folder, Enum.Material.SmoothPlastic)
			part(name .. "BinB", Vector3.new(6.4, 2.2, 3.2), cf * CFrame.new(width * 0.26, 2.1, -depth / 2 + 7), Color3.fromRGB(70, 160, 220), folder, Enum.Material.SmoothPlastic)
			for i = 0, 3 do
				stockPiece(folder, cf * CFrame.new(-width * 0.26 - 1.8 + i * 1.2, 3.5, -depth / 2 + 7), name, i)
				stockPiece(folder, cf * CFrame.new(width * 0.26 - 1.8 + i * 1.2, 3.5, -depth / 2 + 7), name, i + 4)
			end
			part(name .. "Claw", Vector3.new(5.2, 7.4, 4.4), cf * CFrame.new(0, 4.7, depth / 2 - 5.4), Color3.fromRGB(40, 44, 70), folder, Enum.Material.SmoothPlastic)
			part(name .. "ClawGlass", Vector3.new(4.6, 4.4, 0.12), cf * CFrame.new(0, 5.2, depth / 2 - 7.55), Color3.fromRGB(180, 220, 240), folder, Enum.Material.Glass, { transparency = 0.35 })
			part(name .. "ClawArm", Vector3.new(0.18, 1.6, 0.18), cf * CFrame.new(0, 6.4, depth / 2 - 5.4), Color3.fromRGB(220, 220, 226), folder, Enum.Material.Metal, { canCollide = false })
			stockPiece(folder, cf * CFrame.new(-0.8, 3.4, depth / 2 - 5.4), name, 1)
			stockPiece(folder, cf * CFrame.new(0.8, 3.4, depth / 2 - 5.4), name, 2)
			part(name .. "PlayTable", Vector3.new(7.2, 1.8, 3.4), cf * CFrame.new(0, 1.95, -depth / 2 + 12), Color3.fromRGB(70, 120, 180), folder, Enum.Material.SmoothPlastic)
			for i = 0, 4 do
				stockPiece(folder, cf * CFrame.new(-2.4 + i * 1.2, 3.15, -depth / 2 + 12), name, i + 2)
			end
			part(name .. "HangRail", Vector3.new(10.4, 0.1, 0.1), cf * CFrame.new(-width * 0.18, 7.2, depth / 2 - 3.2), Color3.fromRGB(180, 180, 186), folder, Enum.Material.Metal)
			local hangToys = { "PlushBear", "PlushBunny", "PlushDino", "PlushCat", "PlushUnicorn", "PlushFox" }
			for i = 1, 6 do
				local hangCf = cf * CFrame.new(-width * 0.18 - 3.6 + (i - 1) * 1.45, 6.05, depth / 2 - 3.2)
				if not ItemFactory.placeDisplay(hangToys[i], hangCf, folder, 0.88) then
					stockPiece(folder, hangCf, name, i)
				end
			end
			part(name .. "ToyTableB", Vector3.new(6.4, 1.8, 3.0), cf * CFrame.new(width * 0.22, 1.95, 4), Color3.fromRGB(255, 90, 120), folder, Enum.Material.SmoothPlastic)
			local tableToys = { "DollHouse", "RobotDog", "ToySkate", "SlimeTub" }
			for i = 1, 4 do
				ItemFactory.placeDisplay(tableToys[i], cf * CFrame.new(width * 0.22 - 2.2 + (i - 1) * 1.45, 3.2, 4), folder, 0.86)
			end
			local sign = part(name .. "BrandSign", Vector3.new(10, 1.5, 0.18), cf * CFrame.new(0, 12.3, depth / 2 - 0.85), Color3.fromRGB(28, 22, 48), folder, Enum.Material.SmoothPlastic, { canCollide = false })
			fascia(sign, "PLAY  ·  PLUSH  ·  BOTS", Color3.fromRGB(255, 220, 90))
		end
	end

	local seed = 1
	local function buildShop(name: string, cf: CFrame, width: number, depth: number, accent: Color3, zone: string, gondolaCount: number)
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = mall
		local h = 16
		local darkShop = name == "CIRCUIT" or name == "ARCADE" or name == "SOUND" or name == "CASE" or name == "BAGS" or name == "PULSE"
		local floorCol, wallCol, floorMat = shopLook(name)
		part(name .. "Floor", Vector3.new(width, 0.2, depth), cf * CFrame.new(0, 0.1, 0), floorCol, folder, floorMat, { canCollide = false })
		part(name .. "Back", Vector3.new(width, h, 1), cf * CFrame.new(0, h / 2, depth / 2), wallCol:Lerp(accent, 0.18), folder, Enum.Material.SmoothPlastic)
		part(name .. "Left", Vector3.new(1, h, depth), cf * CFrame.new(-width / 2, h / 2, 0), wallCol:Lerp(Color3.fromRGB(40, 40, 46), 0.25), folder, Enum.Material.SmoothPlastic)
		part(name .. "Right", Vector3.new(1, h, depth), cf * CFrame.new(width / 2, h / 2, 0), wallCol:Lerp(Color3.fromRGB(40, 40, 46), 0.25), folder, Enum.Material.SmoothPlastic)
		local ceilCol = if darkShop then Color3.fromRGB(72, 76, 88) elseif name == "GLOW" or name == "VELVET" then Color3.fromRGB(132, 96, 100) elseif name == "KICKS" or name == "COURT" then Color3.fromRGB(128, 108, 86) elseif name == "TOYS" then Color3.fromRGB(132, 112, 58) elseif name == "THREAD" then Color3.fromRGB(118, 92, 74) else Color3.fromRGB(148, 142, 134)
		part(name .. "Ceil", Vector3.new(width, 0.4, depth), cf * CFrame.new(0, h, 0), ceilCol, folder, Enum.Material.SmoothPlastic, { canCollide = false })
		local doorW = 12
		local sideW = (width - doorW) / 2
		part(name .. "FrontL", Vector3.new(sideW, h - 2.4, 0.35), cf * CFrame.new(-(doorW / 2 + sideW / 2), (h - 2.4) / 2 + 1.2, -depth / 2), Color3.fromRGB(170, 200, 220), folder, Enum.Material.Glass, { transparency = 0.42 })
		part(name .. "FrontR", Vector3.new(sideW, h - 2.4, 0.35), cf * CFrame.new(doorW / 2 + sideW / 2, (h - 2.4) / 2 + 1.2, -depth / 2), Color3.fromRGB(170, 200, 220), folder, Enum.Material.Glass, { transparency = 0.42 })
		part(name .. "KickL", Vector3.new(sideW, 1.2, 0.5), cf * CFrame.new(-(doorW / 2 + sideW / 2), 0.6, -depth / 2), Color3.fromRGB(48, 46, 52), folder, Enum.Material.Metal)
		part(name .. "KickR", Vector3.new(sideW, 1.2, 0.5), cf * CFrame.new(doorW / 2 + sideW / 2, 0.6, -depth / 2), Color3.fromRGB(48, 46, 52), folder, Enum.Material.Metal)
		part(name .. "Bulkhead", Vector3.new(width, 2.6, 1.1), cf * CFrame.new(0, h - 0.4, -depth / 2), accent, folder, Enum.Material.SmoothPlastic)
		part(name .. "DoorPostL", Vector3.new(0.45, h - 2.4, 0.45), cf * CFrame.new(-doorW / 2, (h - 2.4) / 2 + 1.2, -depth / 2), Color3.fromRGB(36, 36, 40), folder, Enum.Material.Metal)
		part(name .. "DoorPostR", Vector3.new(0.45, h - 2.4, 0.45), cf * CFrame.new(doorW / 2, (h - 2.4) / 2 + 1.2, -depth / 2), Color3.fromRGB(36, 36, 40), folder, Enum.Material.Metal)
		part(name .. "Counter", Vector3.new(math.min(10, width * 0.28), 3.1, 2.2), cf * CFrame.new(width * 0.28, 1.7, depth / 2 - 4), Color3.fromRGB(70, 54, 42), folder, Enum.Material.Wood)
		part(name .. "CounterTop", Vector3.new(math.min(10.4, width * 0.3), 0.18, 2.4), cf * CFrame.new(width * 0.28, 3.3, depth / 2 - 4), Color3.fromRGB(230, 220, 200), folder, Enum.Material.Marble)
		local fasciaPart = part(name .. "Fascia", Vector3.new(width - 1, 2.4, 0.4), cf * CFrame.new(0, h - 0.4, -depth / 2 - 0.6), Color3.fromRGB(18, 16, 20), folder)
		fascia(fasciaPart, name, accent)
		shopLight(folder, name .. "Light", (cf * CFrame.new(0, 14.5, 0)).Position, 34, if darkShop then 1.02 else 0.86)
		dressShop(folder, name, cf, width, depth, accent)

		local cols = math.max(1, gondolaCount)
		local gap = if cols >= 6 then 9.2 elseif width > 70 then 12 else 11
		for i = 1, cols do
			local x = -((cols - 1) * gap) / 2 + (i - 1) * gap
			local gcf = cf * CFrame.new(x, 1.0, 2)
			gondola(folder, name .. "G" .. i, gcf, seed, name)
			local level = seed % 3
			local side = if seed % 2 == 0 then 1 else -1
			addLootSpot(gcf * CFrame.new(-1.7, 1.35 + level * 2.15, side * 1.25), zone, name)
			addLootSpot(gcf * CFrame.new(1.7, 1.35 + ((level + 1) % 3) * 2.15, -side * 1.25), zone, name)
			addLootSpot(gcf * CFrame.new(0, 1.35 + ((level + 2) % 3) * 2.15, side * 1.25), zone, name)
			seed += 1
		end
		addLootSpot(cf * CFrame.new(-width * 0.22, 3.4, depth / 2 - 3), zone, name)
		addLootSpot(cf * CFrame.new(width * 0.22, 3.4, depth / 2 - 3), zone, name)
		if gondolaCount >= 3 then
			addLootSpot(cf * CFrame.new(0, 5.5, depth / 2 - 3), zone, name)
		end
		if name == "GLOW" or name == "VELVET" or name == "THREAD" or name == "TOYS" then
			addLootSpot(cf * CFrame.new(-width * 0.32, 3.5, -depth / 2 + 7.2), zone, name)
			addLootSpot(cf * CFrame.new(width * 0.32, 3.5, -depth / 2 + 7.2), zone, name)
			addLootSpot(cf * CFrame.new(-width * 0.18, 5.4, depth / 2 - 3.2), zone, name)
			addLootSpot(cf * CFrame.new(width * 0.18, 5.4, depth / 2 - 3.2), zone, name)
			addLootSpot(cf * CFrame.new(0, 3.6, -depth / 2 + 12.2), zone, name)
			addLootSpot(cf * CFrame.new(-width * 0.28, 5.2, 4), zone, name)
			addLootSpot(cf * CFrame.new(width * 0.28, 5.2, 4), zone, name)
		end
	end

	-- Anchor stores at the ends of the cross. Side anchors sit far enough out
	-- that their glass fronts stay clear of BAGS, CASE, THREAD, and PULSE.
	buildShop("CIRCUIT", CFrame.lookAt(Vector3.new(0, 1, -128), Vector3.new(0, 1, -80)), 110, 56, Color3.fromRGB(70, 150, 255), "back", 5)
	buildShop("COURT", CFrame.lookAt(Vector3.new(182, 1, 0), Vector3.new(120, 1, 0)), 60, 68, Color3.fromRGB(255, 120, 40), "back", 5)
	buildShop("VELVET", CFrame.lookAt(Vector3.new(-182, 1, 0), Vector3.new(-120, 1, 0)), 60, 68, Color3.fromRGB(220, 80, 140), "mid", 5)
	buildShop("PANTRY", CFrame.lookAt(Vector3.new(-148, 1, 128), Vector3.new(-80, 1, 88)), 72, 52, Color3.fromRGB(80, 180, 110), "front", 4)
	buildShop("KICKS", CFrame.lookAt(Vector3.new(148, 1, 128), Vector3.new(80, 1, 88)), 72, 52, Color3.fromRGB(255, 120, 40), "front", 4)

	-- Inline shops along the halls. Look vectors face the concourse.
	buildShop("GLOW", CFrame.lookAt(Vector3.new(-66, 1, -62), Vector3.new(-34, 1, -30)), 40, 36, Color3.fromRGB(230, 200, 80), "vault", 3)
	buildShop("ARCADE", CFrame.lookAt(Vector3.new(66, 1, -62), Vector3.new(34, 1, -30)), 40, 36, Color3.fromRGB(160, 90, 255), "back", 3)
	buildShop("LENS", CFrame.lookAt(Vector3.new(-66, 1, 80), Vector3.new(-34, 1, 42)), 40, 36, Color3.fromRGB(40, 40, 48), "front", 2)
	buildShop("SOUND", CFrame.lookAt(Vector3.new(66, 1, 80), Vector3.new(34, 1, 42)), 40, 36, Color3.fromRGB(70, 140, 210), "mid", 2)
	buildShop("BAGS", CFrame.lookAt(Vector3.new(-118, 1, -28), Vector3.new(-70, 1, -8)), 36, 32, Color3.fromRGB(180, 70, 90), "mid", 2)
	buildShop("CASE", CFrame.lookAt(Vector3.new(118, 1, -28), Vector3.new(70, 1, -8)), 36, 32, Color3.fromRGB(90, 90, 110), "mid", 2)
	buildShop("THREAD", CFrame.lookAt(Vector3.new(-118, 1, 28), Vector3.new(-70, 1, 8)), 36, 32, Color3.fromRGB(200, 120, 70), "front", 3)
	buildShop("PULSE", CFrame.lookAt(Vector3.new(118, 1, 28), Vector3.new(70, 1, 8)), 36, 32, Color3.fromRGB(80, 200, 170), "mid", 2)
	buildShop("TOYS", CFrame.lookAt(Vector3.new(-148, 1, -128), Vector3.new(-80, 1, -88)), 72, 52, Color3.fromRGB(255, 90, 120), "mid", 5)

	-- Ceiling tiles, extra seating, and a flex stage in the atrium.
	for x = -200, 200, 16 do
		for z = -160, 160, 16 do
			if math.abs(x) > 48 or math.abs(z) > 48 then
				part("CeilTile", Vector3.new(14.6, 0.12, 14.6), CFrame.new(x, 23.25, z), Color3.fromRGB(164, 156, 146), mall, Enum.Material.SmoothPlastic, { canCollide = false })
			end
		end
	end
	for i = 2, 10 do
		local a = ((i - 1) / 10) * math.pi * 2
		local px = math.sin(a) * 46
		local pz = math.cos(a) * 46
		column(mall, "AtriumPlanter" .. i, Vector3.new(px, 1.7, pz), 1.5, 3.6, Color3.fromRGB(92, 72, 54))
		ball(mall, "AtriumBush" .. i, Vector3.new(px, 3.3, pz), 3.2, Color3.fromRGB(46, 118, 54), Enum.Material.Grass)
	end
	local flex = Instance.new("Folder")
	flex.Name = "FlexZone"
	flex.Parent = mall
	local flexPad = part("FlexPad", Vector3.new(14, 0.28, 14), CFrame.new(0, 1.26, 36), Color3.fromRGB(48, 36, 28), flex, Enum.Material.Marble, { canCollide = false })
	flexPad.Shape = Enum.PartType.Cylinder
	flexPad.Size = Vector3.new(0.28, 14, 14)
	flexPad.CFrame = CFrame.new(0, 1.26, 36) * CFrame.Angles(0, 0, math.rad(90))
	for i = 1, 28 do
		local a = ((i - 1) / 28) * math.pi * 2
		local px = math.sin(a) * 7.3
		local pz = 36 + math.cos(a) * 7.3
		part("FlexSeg" .. i, Vector3.new(1.35, 0.16, 0.28), CFrame.new(px, 1.44, pz) * CFrame.Angles(0, -a, 0), Color3.fromRGB(255, 196, 84), flex, Enum.Material.Neon, { canCollide = false })
	end
	local flexSign = part("FlexSign", Vector3.new(10, 2.2, 0.24), CFrame.new(12.4, 7.2, 36), Color3.fromRGB(18, 16, 22), flex)
	fascia(flexSign, "FLEX ZONE", Theme.hot, Enum.NormalId.Left)
	local board = part("FlexBoard", Vector3.new(0.28, 7.2, 10), CFrame.new(14.2, 10.4, 36), Color3.fromRGB(16, 14, 20), flex)
	local boardGui = Instance.new("SurfaceGui")
	boardGui.Name = "BoardGui"
	boardGui.Face = Enum.NormalId.Left
	boardGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	boardGui.PixelsPerStud = 20
	boardGui.LightInfluence = 0.15
	boardGui.Parent = board
	local boardText = Instance.new("TextLabel")
	boardText.Name = "BoardText"
	boardText.BackgroundTransparency = 1
	boardText.Size = UDim2.fromScale(1, 1)
	boardText.Font = Theme.titleFont
	boardText.Text = "TOP FLEX\nCASH  ·  STEALS"
	boardText.TextColor3 = Color3.fromRGB(255, 220, 140)
	boardText.TextScaled = true
	boardText.Parent = boardGui
	local flexLight = Instance.new("PointLight")
	flexLight.Brightness = 1.1
	flexLight.Range = 20
	flexLight.Color = Color3.fromRGB(255, 196, 110)
	flexLight.Parent = flexPad
	for i = 1, 6 do
		local a = ((i - 1) / 6) * math.pi * 2
		part("FlexRod" .. i, Vector3.new(0.1, 4.6, 0.1), CFrame.new(math.sin(a) * 6.2, 10.6, 36 + math.cos(a) * 6.2), Color3.fromRGB(48, 46, 52), flex, Enum.Material.Metal, { canCollide = false })
		local spot = part("FlexSpot" .. i, Vector3.new(0.55, 0.22, 0.55), CFrame.new(math.sin(a) * 6.2, 8.2, 36 + math.cos(a) * 6.2), Color3.fromRGB(255, 220, 140), flex, Enum.Material.Neon, { canCollide = false })
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Bottom
		sl.Brightness = 1.6
		sl.Range = 16
		sl.Angle = 40
		sl.Color = Color3.fromRGB(255, 214, 140)
		sl.Parent = spot
	end

	-- Food court in the northeast wing, clear of the anchor stores.
	local food = Instance.new("Folder")
	food.Name = "FoodCourt"
	food.Parent = mall
	part("FoodPad", Vector3.new(78, 0.16, 58), CFrame.new(158, 1.08, -128), Color3.fromRGB(198, 176, 148), food, Enum.Material.WoodPlanks, { canCollide = false })
	part("FoodWall", Vector3.new(78, 14, 1.2), CFrame.new(158, 8, -156), Color3.fromRGB(92, 70, 54), food, Enum.Material.Wood)
	for i = 1, 3 do
		local x = 132 + (i - 1) * 22
		part("Counter" .. i, Vector3.new(16, 3.2, 4), CFrame.new(x, 2.6, -150), Color3.fromRGB(90, 70, 58), food, Enum.Material.Wood)
		part("CounterTop" .. i, Vector3.new(16.4, 0.3, 4.4), CFrame.new(x, 4.3, -150), Color3.fromRGB(220, 210, 190), food)
		local menu = part("Menu" .. i, Vector3.new(14, 3.2, 0.3), CFrame.new(x, 8.4, -155.2), Color3.fromRGB(28, 24, 22), food)
		fascia(menu, if i == 1 then "NOODLE BAR" elseif i == 2 then "BURGER LAB" else "SUGAR RUSH", Color3.fromRGB(255, 210, 120))
		part("StallBack" .. i, Vector3.new(16, 8, 1.2), CFrame.new(x, 6.4, -154.4), Color3.fromRGB(70, 48, 38), food, Enum.Material.Wood)
		part("HeatLamp" .. i, Vector3.new(8, 0.2, 1.2), CFrame.new(x, 6.6, -149.2), Color3.fromRGB(255, 140, 60), food, Enum.Material.Neon, { canCollide = false })
		if i == 1 then
			if not ItemFactory.placeProp("NoodleBowl", CFrame.new(x - 3, 4.85, -150), food, 0.9) then
				part("BowlA", Vector3.new(1.1, 0.35, 1.1), CFrame.new(x - 3, 4.7, -150), Color3.fromRGB(236, 232, 220), food, Enum.Material.SmoothPlastic, { canCollide = false })
				part("SoupA", Vector3.new(0.85, 0.12, 0.85), CFrame.new(x - 3, 4.9, -150), Color3.fromRGB(210, 140, 60), food, Enum.Material.SmoothPlastic, { canCollide = false })
			end
			if not ItemFactory.placeProp("NoodleBowl", CFrame.new(x + 3, 4.85, -150), food, 0.9) then
				part("BowlB", Vector3.new(1.1, 0.35, 1.1), CFrame.new(x + 3, 4.7, -150), Color3.fromRGB(236, 232, 220), food, Enum.Material.SmoothPlastic, { canCollide = false })
				part("SoupB", Vector3.new(0.85, 0.12, 0.85), CFrame.new(x + 3, 4.9, -150), Color3.fromRGB(210, 140, 60), food, Enum.Material.SmoothPlastic, { canCollide = false })
			end
		elseif i == 2 then
			if not ItemFactory.placeProp("FoodTray", CFrame.new(x - 2.4, 4.9, -150), food, 0.95) then
				part("TrayA", Vector3.new(1.6, 0.12, 1.1), CFrame.new(x - 2.4, 4.7, -150), Color3.fromRGB(180, 50, 50), food, Enum.Material.SmoothPlastic, { canCollide = false })
				part("BurgerA", Vector3.new(0.7, 0.35, 0.7), CFrame.new(x - 2.4, 4.95, -150), Color3.fromRGB(196, 140, 70), food, Enum.Material.SmoothPlastic, { canCollide = false })
			end
			if not ItemFactory.placeProp("FoodTray", CFrame.new(x + 2.4, 4.9, -150), food, 0.95) then
				part("TrayB", Vector3.new(1.6, 0.12, 1.1), CFrame.new(x + 2.4, 4.7, -150), Color3.fromRGB(180, 50, 50), food, Enum.Material.SmoothPlastic, { canCollide = false })
				part("BurgerB", Vector3.new(0.7, 0.35, 0.7), CFrame.new(x + 2.4, 4.95, -150), Color3.fromRGB(196, 140, 70), food, Enum.Material.SmoothPlastic, { canCollide = false })
			end
		else
			if not ItemFactory.placeProp("IceCream", CFrame.new(x - 2, 5.05, -150), food, 0.95) then
				part("ConeA", Vector3.new(0.28, 0.7, 0.28), CFrame.new(x - 2, 4.85, -150), Color3.fromRGB(214, 170, 90), food, Enum.Material.SmoothPlastic, { canCollide = false })
				part("ScoopA", Vector3.new(0.5, 0.5, 0.5), CFrame.new(x - 2, 5.3, -150), Color3.fromRGB(250, 220, 230), food, Enum.Material.SmoothPlastic, { canCollide = false, shape = Enum.PartType.Ball })
			end
			if not ItemFactory.placeProp("IceCream", CFrame.new(x + 2, 5.05, -150), food, 0.95) then
				part("ConeB", Vector3.new(0.28, 0.7, 0.28), CFrame.new(x + 2, 4.85, -150), Color3.fromRGB(214, 170, 90), food, Enum.Material.SmoothPlastic, { canCollide = false })
				part("ScoopB", Vector3.new(0.5, 0.5, 0.5), CFrame.new(x + 2, 5.3, -150), Color3.fromRGB(180, 220, 250), food, Enum.Material.SmoothPlastic, { canCollide = false, shape = Enum.PartType.Ball })
			end
		end
		addLootSpot(CFrame.new(x, 5.1, -150), "mid", "FOOD")
	end
	part("Condiment", Vector3.new(4.2, 3.2, 2.2), CFrame.new(176, 2.6, -138), Color3.fromRGB(80, 60, 48), food, Enum.Material.Wood)
	part("TrayStack", Vector3.new(2.2, 1.4, 2.2), CFrame.new(128, 4.9, -146), Color3.fromRGB(210, 80, 60), food, Enum.Material.SmoothPlastic)
	part("SodaFountain", Vector3.new(5.4, 4.4, 2.2), CFrame.new(186, 3.3, -148), Color3.fromRGB(40, 44, 52), food, Enum.Material.Metal)
	part("SodaScreen", Vector3.new(4.4, 1.6, 0.1), CFrame.new(186, 5.2, -146.85), Color3.fromRGB(40, 140, 220), food, Enum.Material.Neon, { canCollide = false })
	for row = 0, 2 do
		for col = 0, 3 do
			local x = 136 + col * 14
			local z = -136 + row * 12
			part("Table", Vector3.new(5, 0.3, 5), CFrame.new(x, 2.4, z), Color3.fromRGB(120, 90, 70), food, Enum.Material.Wood)
			part("TableLeg", Vector3.new(0.5, 1.4, 0.5), CFrame.new(x, 1.6, z), Color3.fromRGB(70, 54, 42), food)
			column(food, "Chair", Vector3.new(x + 3.4, 1.7, z), 1.4, 1.6, Color3.fromRGB(70, 54, 42))
			column(food, "ChairB", Vector3.new(x - 3.4, 1.7, z), 1.4, 1.6, Color3.fromRGB(70, 54, 42))
			if (row + col) % 2 == 0 then
				if not ItemFactory.placeProp("FoodTray", CFrame.new(x, 2.85, z), food, 0.7) then
					part("TableTray", Vector3.new(1.3, 0.1, 0.9), CFrame.new(x, 2.65, z), Color3.fromRGB(180, 50, 50), food, Enum.Material.SmoothPlastic, { canCollide = false })
					part("TableFood", Vector3.new(0.55, 0.28, 0.55), CFrame.new(x, 2.85, z), Color3.fromRGB(196, 140, 70), food, Enum.Material.SmoothPlastic, { canCollide = false })
				end
			end
		end
	end
	lightAt(food, "FoodLight", Vector3.new(158, 22.9, -128), 38)
	lightAt(food, "FoodLightB", Vector3.new(140, 18, -140), 30)
	lightAt(food, "FoodLightC", Vector3.new(176, 18, -140), 30)
	lightAt(food, "FoodLightD", Vector3.new(158, 18, -118), 28)

	-- Shoppers on the concourse.
	local shoppers = Instance.new("Folder")
	shoppers.Name = "Shoppers"
	shoppers.Parent = root
	local skins = {
		Color3.fromRGB(234, 184, 146),
		Color3.fromRGB(204, 142, 105),
		Color3.fromRGB(160, 95, 64),
		Color3.fromRGB(255, 204, 153),
		Color3.fromRGB(86, 56, 36),
	}
	local shirts = { 144076358, 607785314, 398633584, 144076436, 382538059, 398634295, 382538295 }
	local pants = { 144076760, 398633812, 382537569, 398635338, 382537806, 398634487 }
	local hairs = { "376524487", "32278814", "63690008", "451220849", "7193454569", "9244021842", "2956239660" }
	local heads = { 10638267973, 10725826963, 10687288296, 10725626210, 11308945948, 10723855306, 15938951781 }
	local idleAnim = Instance.new("Animation")
	idleAnim.AnimationId = "rbxassetid://507766388"
	local walkAnim = Instance.new("Animation")
	walkAnim.AnimationId = "rbxassetid://507777826"

	local function animateShopper(model: Model, hum: Humanoid)
		local animator = hum:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = hum
		end
		local idleTrack = animator:LoadAnimation(idleAnim)
		local walkTrack = animator:LoadAnimation(walkAnim)
		idleTrack.Looped = true
		walkTrack.Looped = true
		idleTrack.Priority = Enum.AnimationPriority.Idle
		walkTrack.Priority = Enum.AnimationPriority.Movement
		idleTrack:Play()
		hum.Running:Connect(function(speed)
			if speed > 0.6 then
				if idleTrack.IsPlaying then
					idleTrack:Stop(0.15)
				end
				if not walkTrack.IsPlaying then
					walkTrack:Play(0.15)
				end
			else
				if walkTrack.IsPlaying then
					walkTrack:Stop(0.15)
				end
				if not idleTrack.IsPlaying then
					idleTrack:Play(0.15)
				end
			end
		end)
		local animate = model:FindFirstChild("Animate")
		if animate then
			animate:Destroy()
		end
	end

	local function makeShopper(i: number, spawnAt: CFrame): Model?
		local skin = skins[((i - 1) % #skins) + 1]
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = skin
		desc.LeftArmColor = skin
		desc.RightArmColor = skin
		desc.TorsoColor = skin
		desc.LeftLegColor = skin
		desc.RightLegColor = skin
		desc.Head = heads[((i - 1) % #heads) + 1]
		desc.Shirt = shirts[((i - 1) % #shirts) + 1]
		desc.Pants = pants[((i - 1) % #pants) + 1]
		desc.HairAccessory = hairs[((i - 1) % #hairs) + 1]
		desc.StaticFacialAnimation = true
		if i % 5 == 0 then
			desc.FaceAccessory = "11748356"
		end
		desc.BodyTypeScale = 0.15 + ((i * 17) % 40) / 100
		desc.ProportionScale = 0.2 + ((i * 11) % 35) / 100
		desc.HeightScale = 0.95 + ((i * 7) % 12) / 100
		desc.WidthScale = 0.9 + ((i * 5) % 16) / 100

		local ok, created = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok or typeof(created) ~= "Instance" then
			desc.HairAccessory = ""
			desc.FaceAccessory = ""
			desc.Head = 0
			ok, created = pcall(function()
				return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
			end)
		end
		if not ok or typeof(created) ~= "Instance" then
			return nil
		end

		local model = created :: Model
		model.Name = "Shopper" .. i
		local hum = model:FindFirstChildOfClass("Humanoid")
		local hrp = model:FindFirstChild("HumanoidRootPart")
		if not hum or not hrp or not hrp:IsA("BasePart") then
			model:Destroy()
			return nil
		end
		hum.WalkSpeed = 8
		hum.JumpPower = 0
		hum.JumpHeight = 0
		hum.AutoJumpEnabled = false
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		model.PrimaryPart = hrp
		model:PivotTo(spawnAt)
		model.Parent = shoppers
		if hrp:CanSetNetworkOwnership() then
			hrp:SetNetworkOwner(nil)
		end
		animateShopper(model, hum)
		return model
	end

	local waypoints = {
		Vector3.new(0, 3, 120),
		Vector3.new(0, 3, 40),
		Vector3.new(0, 3, -40),
		Vector3.new(0, 3, -110),
		Vector3.new(-70, 3, 0),
		Vector3.new(70, 3, 0),
		Vector3.new(-120, 3, 20),
		Vector3.new(120, 3, -20),
		Vector3.new(-40, 3, 70),
		Vector3.new(40, 3, -70),
		Vector3.new(140, 3, -110),
		Vector3.new(-140, 3, 110),
		Vector3.new(140, 3, 110),
		Vector3.new(0, 3, -128),
		Vector3.new(-148, 3, 8),
		Vector3.new(148, 3, -8),
		Vector3.new(-78, 3, -70),
		Vector3.new(78, 3, -70),
		Vector3.new(-110, 3, 28),
		Vector3.new(110, 3, 28),
		Vector3.new(148, 3, 118),
		Vector3.new(-148, 3, 118),
		Vector3.new(-140, 3, -118),
		Vector3.new(-170, 3, -150),
		Vector3.new(170, 3, 150),
		Vector3.new(-170, 3, 150),
	}

	local function wander(model: Model, hum: Humanoid, seed: number)
		task.spawn(function()
			local rng = Random.new(seed * 97)
			while model.Parent and hum.Parent and hum.Health > 0 do
				local dest = waypoints[rng:NextInteger(1, #waypoints)]
				hum:MoveTo(dest)
				local finished = false
				local conn = hum.MoveToFinished:Connect(function()
					finished = true
				end)
				local t0 = os.clock()
				while not finished and os.clock() - t0 < 14 and model.Parent do
					task.wait(0.2)
				end
				conn:Disconnect()
				task.wait(0.8 + rng:NextNumber() * 2.2)
			end
		end)
	end

	local remaining = 22
	for i = 1, 22 do
		task.spawn(function()
			local spawnAt = CFrame.new(-60 + (i % 6) * 24, 4, 90 - math.floor((i - 1) / 6) * 42)
			local shopper = makeShopper(i, spawnAt)
			if shopper then
				local hum = shopper:FindFirstChildOfClass("Humanoid")
				if hum then
					wander(shopper, hum, i)
				end
			end
			remaining -= 1
		end)
	end
	while remaining > 0 do
		task.wait()
	end

	if not PhysicsService:IsCollisionGroupRegistered("Guards") then
		PhysicsService:RegisterCollisionGroup("Guards")
	end
	PhysicsService:CollisionGroupSetCollidable("Guards", "Guards", false)

	local guards = Instance.new("Folder")
	guards.Name = "Guards"
	guards.Parent = root
	local guardSpawns = {
		Vector3.new(0, 4, 80),
		Vector3.new(0, 4, -88),
		Vector3.new(88, 4, 0),
		Vector3.new(-88, 4, 0),
		Vector3.new(132, 4, 78),
		Vector3.new(-132, 4, -78),
		Vector3.new(132, 4, -78),
		Vector3.new(-132, 4, 78),
	}
	local copSkins = {
		Color3.fromRGB(232, 190, 156),
		Color3.fromRGB(204, 142, 105),
		Color3.fromRGB(141, 92, 64),
		Color3.fromRGB(92, 62, 46),
		Color3.fromRGB(224, 172, 132),
		Color3.fromRGB(168, 112, 78),
		Color3.fromRGB(120, 78, 54),
		Color3.fromRGB(214, 160, 122),
	}
	local function copPart(model: Model, name: string, size: Vector3, color: Color3, host: BasePart, offset: CFrame, material: Enum.Material?)
		local piece = Instance.new("Part")
		piece.Name = name
		piece.Size = size
		piece.Color = color
		piece.Material = material or Enum.Material.SmoothPlastic
		piece.CanCollide = false
		piece.Massless = true
		piece.Anchored = false
		piece.CFrame = host.CFrame * offset
		piece.CollisionGroup = "Guards"
		piece.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = host
		weld.Part1 = piece
		weld.Parent = piece
		return piece
	end
	local function dressMallCop(model: Model, skin: Color3)
		local navy = Color3.fromRGB(28, 42, 74)
		local shirt = Color3.fromRGB(46, 78, 128)
		local pants = Color3.fromRGB(22, 28, 42)
		for _, child in model:GetChildren() do
			if child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") or child:IsA("Accessory") then
				child:Destroy()
			end
		end
		local colors = model:FindFirstChildOfClass("BodyColors")
		if colors then
			colors.HeadColor3 = skin
			colors.LeftArmColor3 = shirt
			colors.RightArmColor3 = shirt
			colors.TorsoColor3 = shirt
			colors.LeftLegColor3 = pants
			colors.RightLegColor3 = pants
		end
		for _, limb in model:GetChildren() do
			if limb:IsA("BasePart") and limb.Name ~= "HumanoidRootPart" then
				if limb.Name == "Head" or string.find(limb.Name, "Hand") then
					limb.Color = skin
				elseif string.find(limb.Name, "Leg") or string.find(limb.Name, "Foot") then
					limb.Color = pants
				else
					limb.Color = shirt
				end
			end
		end
		local head = model:FindFirstChild("Head")
		local torso = model:FindFirstChild("UpperTorso")
		local waist = model:FindFirstChild("LowerTorso")
		if not (head and head:IsA("BasePart") and torso and torso:IsA("BasePart") and waist and waist:IsA("BasePart")) then
			return
		end
		copPart(model, "Cap", Vector3.new(1.15, 0.38, 1.15), navy, head, CFrame.new(0, 0.62, 0.02))
		copPart(model, "CapBrim", Vector3.new(1.05, 0.08, 0.55), navy, head, CFrame.new(0, 0.42, -0.62))
		copPart(model, "CapBadge", Vector3.new(0.28, 0.28, 0.06), Color3.fromRGB(232, 196, 72), head, CFrame.new(0, 0.62, -0.58), Enum.Material.Metal)
		copPart(model, "Vest", Vector3.new(1.85, 1.35, 1.05), navy, torso, CFrame.new(0, 0.05, 0))
		copPart(model, "Badge", Vector3.new(0.32, 0.38, 0.08), Color3.fromRGB(232, 196, 72), torso, CFrame.new(-0.42, 0.28, -0.56), Enum.Material.Metal)
		copPart(model, "Radio", Vector3.new(0.22, 0.42, 0.16), Color3.fromRGB(24, 24, 28), torso, CFrame.new(0.72, 0.42, -0.42))
		copPart(model, "Belt", Vector3.new(1.7, 0.22, 1.05), Color3.fromRGB(18, 18, 22), waist, CFrame.new(0, 0.28, 0))
		copPart(model, "Buckle", Vector3.new(0.28, 0.2, 0.08), Color3.fromRGB(210, 176, 64), waist, CFrame.new(0, 0.28, -0.54), Enum.Material.Metal)
		local chest = torso:FindFirstChild("CopLabel")
		if not chest then
			local gui = Instance.new("SurfaceGui")
			gui.Name = "CopLabel"
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.Parent = torso
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 0.28)
			label.Position = UDim2.fromScale(0, 0.62)
			label.Font = Enum.Font.GothamBold
			label.Text = "SECURITY"
			label.TextColor3 = Color3.fromRGB(236, 220, 140)
			label.TextScaled = true
			label.Parent = gui
		end
	end
	for gi, pos in guardSpawns do
		local desc = Instance.new("HumanoidDescription")
		local skin = copSkins[gi]
		desc.HeadColor = skin
		desc.LeftArmColor = skin
		desc.RightArmColor = skin
		desc.TorsoColor = skin
		desc.LeftLegColor = skin
		desc.RightLegColor = skin
		local ok, created = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
		end)
		if ok and typeof(created) == "Instance" then
			local model = created :: Model
			model.Name = "Guard" .. gi
			local hum = model:FindFirstChildOfClass("Humanoid")
			local hrp = model:FindFirstChild("HumanoidRootPart")
			if hum and hrp and hrp:IsA("BasePart") then
				hum.WalkSpeed = Config.guardPatrol
				hum.JumpPower = 0
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				model.PrimaryPart = hrp
				model:PivotTo(CFrame.new(pos))
				model.Parent = guards
				dressMallCop(model, skin)
				for _, inst in model:GetDescendants() do
					if inst:IsA("BasePart") then
						inst.CollisionGroup = "Guards"
					end
				end
				if hrp:CanSetNetworkOwnership() then
					hrp:SetNetworkOwner(nil)
				end
				hum.AutoRotate = true
				local tag = Instance.new("BillboardGui")
				tag.Size = UDim2.fromOffset(84, 18)
				tag.MaxDistance = 45
				tag.StudsOffset = Vector3.new(0, 3.4, 0)
				tag.AlwaysOnTop = false
				tag.Parent = hrp
				local tl = Instance.new("TextLabel")
				tl.BackgroundTransparency = 1
				tl.Size = UDim2.fromScale(1, 1)
				tl.Font = Enum.Font.FredokaOne
				tl.Text = "SECURITY"
				tl.TextColor3 = Color3.fromRGB(255, 210, 80)
				tl.TextScaled = true
				tl.Parent = tag
			else
				model:Destroy()
			end
		end
	end

	part("FencePad", Vector3.new(14, 0.4, 12), CFrame.new(92, 0.3, 214), Theme.night, root, Enum.Material.Neon)
	part("FenceBooth", Vector3.new(12, 8, 10), CFrame.new(92, 4.2, 200), Color3.fromRGB(36, 28, 44), root)
	local fencePad = root:FindFirstChild("FencePad") :: BasePart

	local houses = Houses.build(root)

	local storeSpawn = Instance.new("SpawnLocation")
	storeSpawn.Name = "StoreSpawn"
	storeSpawn.Size = Vector3.new(12, 1, 12)
	storeSpawn.CFrame = CFrame.new(0, 1.5, 214)
	storeSpawn.Neutral = true
	storeSpawn.Duration = 0
	storeSpawn.Transparency = 1
	storeSpawn.Anchored = true
	storeSpawn.CanCollide = false
	storeSpawn.Parent = root

	return root, shelves, houses, fencePad
end

return World
