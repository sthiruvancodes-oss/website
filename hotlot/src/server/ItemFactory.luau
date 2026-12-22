--!strict

local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Items = require(ReplicatedStorage.Shared.Items)
local Theme = require(ReplicatedStorage.Shared.Theme)

local ItemFactory = {}

local MESH_ID: { [string]: number } = {
	NexPhone = 80557565277977,
	Mbox = 90593302657774,
	gameStation = 125759314235249,
	gameStationGo = 99027192582041,
	MboxPad = 89799507819981,
	VyxLip = 85442231762576,
	RoodeTint = 136613010267445,
	RoodeBlush = 98882226684834,
	VyxPalette = 106956350803870,
	LumaPerfume = 138226556825059,
	BoomCans = 84737200099535,
	CourtKicks = 117036514489766,
	NightKicks = 109613669900111,
	StrideHigh = 100672189812222,
	KovaRunners = 74001074300234,
	SilkBag = 128632165214356,
	MiniBag = 109183761275992,
	LouveTote = 74461309885886,
	OroBag = 119469316743079,
	GoldWatch = 71420298147633,
	MirrorShades = 90285705742657,
	LeatherJacket = 121845289310821,
	PufferCoat = 119620720810954,
	RidgeShell = 109820333668651,
	LouveTrack = 79178802672291,
	OroScarf = 121463805696336,
	RopeChain = 100741499721983,
	GoldFrames = 137411439446135,
	CrispBag = 103737298930950,
	EnergyCan = 96271068678286,
	FoodTray = 93519388656497,
	NoodleBowl = 84722872919136,
	IceCream = 96292776951633,
	Mannequin = 138407236045122,
	Sofa = 84424893999929,
	DisplayCase = 113337400437085,
}

local MESH_YAW: { [string]: number } = {
	Mbox = 180,
	gameStation = 180,
	VyxPalette = 90,
	KovaRunners = 90,
	CourtKicks = 90,
	NightKicks = 90,
	StrideHigh = 90,
}

local TARGET_SPAN: { [string]: number } = {
	NexPhone = 1.45,
	Mbox = 1.85,
	gameStation = 1.9,
	gameStationGo = 1.2,
	MboxPad = 1.25,
	VyxLip = 1.1,
	RoodeTint = 1.2,
	RoodeBlush = 0.7,
	VyxPalette = 1.15,
	LumaPerfume = 1.15,
	BoomCans = 1.35,
	CourtKicks = 1.45,
	NightKicks = 1.45,
	StrideHigh = 1.5,
	KovaRunners = 1.45,
	SilkBag = 1.35,
	MiniBag = 1.15,
	LouveTote = 1.55,
	OroBag = 1.3,
	GoldWatch = 1.15,
	MirrorShades = 1.05,
	LeatherJacket = 1.7,
	PufferCoat = 1.75,
	RidgeShell = 1.7,
	LouveTrack = 1.7,
	OroScarf = 1.2,
	RopeChain = 1.15,
	GoldFrames = 1.05,
	CrispBag = 1.15,
	EnergyCan = 1.05,
	FoodTray = 1.8,
	NoodleBowl = 1.35,
	IceCream = 1.15,
	Mannequin = 3.4,
	Sofa = 6.2,
	DisplayCase = 3.4,
}

local function meshFolder(): Folder
	local folder = ServerStorage:FindFirstChild("LootMeshes")
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = "LootMeshes"
	created.Parent = ServerStorage
	return created
end

local function unwrap(container: Instance): Model?
	if container:IsA("Model") and container:FindFirstChildWhichIsA("MeshPart", true) then
		return container
	end
	local inner = container:FindFirstChildWhichIsA("Model")
	if inner and inner:FindFirstChildWhichIsA("MeshPart", true) then
		inner.Parent = nil
		container:Destroy()
		return inner
	end
	local mesh = container:FindFirstChildWhichIsA("MeshPart", true)
	if mesh then
		local model = Instance.new("Model")
		mesh.Parent = model
		container:Destroy()
		return model
	end
	container:Destroy()
	return nil
end

local function loadTemplate(itemId: string): Model?
	local folder = meshFolder()
	local existing = folder:FindFirstChild(itemId)
	if existing and existing:IsA("Model") then
		return existing
	end
	local assetId = MESH_ID[itemId]
	if not assetId then
		return nil
	end
	local ok, container = pcall(function()
		return AssetService:LoadAssetAsync(assetId)
	end)
	if not ok or typeof(container) ~= "Instance" then
		return nil
	end
	local model = unwrap(container)
	if not model then
		return nil
	end
	for _, inst in model:GetDescendants() do
		if inst:IsA("LuaSourceContainer") then
			inst:Destroy()
		elseif inst:IsA("BasePart") then
			inst.Anchored = true
			inst.CanCollide = false
			inst.Massless = true
		end
	end
	model.Name = itemId
	model.Parent = folder
	return model
end

function ItemFactory.preload()
	-- Mesh textures fail in this unpublished local place, so loot uses procedural builds.
end

local function attachMesh(model: Model, root: BasePart, itemId: string): boolean
	-- Local unpublished playtests often fail mesh texture loads, which leaves loot as blank white blocks.
	-- Procedural builds stay readable and keep the fake-brand detail.
	return false
end

function ItemFactory.placeDisplay(_itemId: string, _cframe: CFrame, _parent: Instance, _spanMul: number?): boolean
	return false
end

function ItemFactory.placeProp(itemId: string, cframe: CFrame, parent: Instance, spanMul: number?): boolean
	return ItemFactory.placeDisplay(itemId, cframe, parent, spanMul or 1)
end

local buildShape: (Model, BasePart, string, string) -> ()

local WEAR_PART: { [string]: string } = {
	feet = "RightFoot",
	face = "Head",
	head = "Head",
	neck = "UpperTorso",
	wrist = "LeftLowerArm",
	hand = "RightHand",
	back = "UpperTorso",
	torso = "UpperTorso",
}

local WEAR_OFFSET: { [string]: CFrame } = {
	feet = CFrame.new(0, -0.12, -0.08),
	face = CFrame.new(0, 0.08, -0.62),
	head = CFrame.new(0, 0.42, 0),
	neck = CFrame.new(0, 0.18, -0.62),
	wrist = CFrame.new(0, 0, 0),
	hand = CFrame.new(0, -0.15, -0.35),
	back = CFrame.new(0, 0.1, 0.62),
	torso = CFrame.new(0, 0.05, 0),
}

local WEAR_SPAN: { [string]: number } = {
	feet = 0.95,
	face = 0.72,
	head = 1.15,
	neck = 1.35,
	wrist = 0.42,
	hand = 0.7,
	back = 1.15,
	torso = 1.55,
}

function ItemFactory.clearWear(character: Model)
	local folder = character:FindFirstChild("WornLoot")
	if folder then
		folder:Destroy()
	end
end

function ItemFactory.wearOn(character: Model, itemId: string, slot: string): boolean
	local partName = WEAR_PART[slot]
	if not partName then
		return false
	end
	local limb = character:FindFirstChild(partName)
	if not (limb and limb:IsA("BasePart")) then
		return false
	end
	local folder = character:FindFirstChild("WornLoot")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "WornLoot"
		folder.Parent = character
	end
	local existing = folder:FindFirstChild(slot)
	if existing then
		existing:Destroy()
	end
	local visual = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.3, 0.3, 0.3)
	root.Transparency = 1
	root.Anchored = false
	root.CanCollide = false
	root.Massless = true
	root.Parent = visual
	visual.PrimaryPart = root
	buildShape(visual, root, itemId, "Lot")
	visual.Name = slot
	visual.Parent = folder
	local _, size = visual:GetBoundingBox()
	local span = math.max(size.X, size.Y, size.Z, 0.05)
	local target = WEAR_SPAN[slot] or 0.9
	pcall(function()
		visual:ScaleTo(visual:GetScale() * (target / span))
	end)
	visual:PivotTo(limb.CFrame * (WEAR_OFFSET[slot] or CFrame.new()) * CFrame.Angles(0, math.rad(MESH_YAW[itemId] or 0), 0))
	for _, inst in visual:GetDescendants() do
		if inst:IsA("LuaSourceContainer") then
			inst:Destroy()
		elseif inst:IsA("BasePart") then
			inst.Anchored = false
			inst.CanCollide = false
			inst.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = limb
			weld.Part1 = inst
			weld.Parent = limb
		end
	end
	if slot == "feet" then
		local left = character:FindFirstChild("LeftFoot")
		if left and left:IsA("BasePart") then
			local other = visual:Clone()
			other.Name = "feetL"
			other.Parent = folder
			for _, inst in other:GetDescendants() do
				if inst:IsA("WeldConstraint") then
					inst:Destroy()
				end
			end
			other:PivotTo(left.CFrame * WEAR_OFFSET.feet * CFrame.Angles(0, math.rad(MESH_YAW[itemId] or 0), 0))
			for _, inst in other:GetDescendants() do
				if inst:IsA("BasePart") then
					inst.Anchored = false
					inst.CanCollide = false
					inst.Massless = true
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = left
					weld.Part1 = inst
					weld.Parent = left
				end
			end
		end
	end
	return true
end

local function piece(
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	parent: Model,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.CFrame = offset
	p.Parent = parent
	return p
end

local function weldAll(model: Model, root: BasePart)
	for _, inst in model:GetDescendants() do
		if inst:IsA("BasePart") and inst ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = inst
			w.Parent = root
		end
	end
end

local function billboard(root: BasePart, title: string, rarity: string)
	local g = Instance.new("BillboardGui")
	g.Name = "Tag"
	g.Size = UDim2.fromOffset(120, 22)
	g.StudsOffset = Vector3.new(0, 1.9, 0)
	g.MaxDistance = 22
	g.Adornee = root
	g.Parent = root
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.new(0, 0, 1, 0)
	t.BackgroundColor3 = Theme.panel
	t.BackgroundTransparency = 0.2
	t.Font = Theme.bodyFont
	t.TextSize = 13
	t.Text = title
	t.TextColor3 = Theme.rarityColor(rarity)
	t.Parent = g
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 9)
	pad.PaddingRight = UDim.new(0, 9)
	pad.Parent = t
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = t
end

-- The carrier already sees what they hold in the HUD, so only other players get the floating tag.
local function hideTagFrom(root: BasePart, player: Player?)
	local tag = root:FindFirstChild("Tag")
	if tag and tag:IsA("BillboardGui") then
		tag.PlayerToHideFrom = player
	end
end

local function brandFace(adornee: BasePart, text: string, color: Color3)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.15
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

local function shoePair(model: Model, origin: CFrame, upper: Color3, sole: Color3, accent: Color3, high: boolean)
	local shaft = if high then 0.62 else 0.4
	for _, side in { -1, 1 } do
		local x = side * 0.34
		piece("Upper" .. side, Vector3.new(0.5, shaft, 1.05), origin * CFrame.new(x, 0.08, 0.04), upper, model, Enum.Material.Leather)
		piece("Toe" .. side, Vector3.new(0.48, 0.26, 0.38), origin * CFrame.new(x, 0.02, -0.52), upper, model, Enum.Material.Leather)
		piece("Heel" .. side, Vector3.new(0.46, shaft + 0.08, 0.28), origin * CFrame.new(x, 0.12, 0.5), upper, model, Enum.Material.Leather)
		piece("Sole" .. side, Vector3.new(0.56, 0.14, 1.28), origin * CFrame.new(x, -0.22, 0), sole, model, Enum.Material.SmoothPlastic)
		piece("Mid" .. side, Vector3.new(0.54, 0.08, 1.22), origin * CFrame.new(x, -0.12, 0), accent, model, Enum.Material.SmoothPlastic)
		piece("Tongue" .. side, Vector3.new(0.28, 0.08, 0.42), origin * CFrame.new(x, 0.28, -0.12), Color3.fromRGB(230, 230, 234), model)
		piece("Lace" .. side, Vector3.new(0.22, 0.05, 0.36), origin * CFrame.new(x, 0.32, -0.08), Color3.fromRGB(245, 245, 248), model)
		piece("Stripe" .. side, Vector3.new(0.06, 0.1, 0.55), origin * CFrame.new(x + side * 0.24, 0.1, -0.05), accent, model, Enum.Material.SmoothPlastic)
	end
end

local function jacket(model: Model, origin: CFrame, cloth: Color3, mat: Enum.Material, accent: Color3, hood: boolean)
	piece("Torso", Vector3.new(1.2, 1.3, 0.46), origin, cloth, model, mat)
	piece("SleeveL", Vector3.new(0.38, 1.0, 0.38), origin * CFrame.new(-0.76, 0.04, 0), cloth, model, mat)
	piece("SleeveR", Vector3.new(0.38, 1.0, 0.38), origin * CFrame.new(0.76, 0.04, 0), cloth, model, mat)
	piece("CuffL", Vector3.new(0.4, 0.12, 0.4), origin * CFrame.new(-0.76, -0.48, 0), accent, model, mat)
	piece("CuffR", Vector3.new(0.4, 0.12, 0.4), origin * CFrame.new(0.76, -0.48, 0), accent, model, mat)
	piece("Collar", Vector3.new(0.74, 0.18, 0.48), origin * CFrame.new(0, 0.66, 0), cloth, model, mat)
	piece("Zip", Vector3.new(0.08, 1.1, 0.06), origin * CFrame.new(0, 0, -0.24), Color3.fromRGB(210, 210, 215), model, Enum.Material.Metal)
	piece("PocketL", Vector3.new(0.28, 0.22, 0.06), origin * CFrame.new(-0.32, -0.18, -0.24), cloth:Lerp(Color3.new(0, 0, 0), 0.15), model, mat)
	piece("PocketR", Vector3.new(0.28, 0.22, 0.06), origin * CFrame.new(0.32, -0.18, -0.24), cloth:Lerp(Color3.new(0, 0, 0), 0.15), model, mat)
	if hood then
		piece("Hood", Vector3.new(0.7, 0.42, 0.5), origin * CFrame.new(0, 0.92, 0.08), cloth, model, mat)
	end
end

local function dress(model: Model, origin: CFrame, cloth: Color3, accent: Color3, length: number, sparkle: boolean)
	piece("Bodice", Vector3.new(0.92, 0.72, 0.38), origin * CFrame.new(0, 0.42, 0), cloth, model, Enum.Material.Fabric)
	piece("Bust", Vector3.new(0.78, 0.28, 0.42), origin * CFrame.new(0, 0.52, -0.04), cloth:Lerp(Color3.new(1, 1, 1), 0.06), model, Enum.Material.Fabric)
	piece("Neckline", Vector3.new(0.42, 0.12, 0.4), origin * CFrame.new(0, 0.78, -0.02), accent, model, Enum.Material.Fabric)
	piece("StrapL", Vector3.new(0.08, 0.38, 0.08), origin * CFrame.new(-0.28, 0.86, 0), cloth, model, Enum.Material.Fabric)
	piece("StrapR", Vector3.new(0.08, 0.38, 0.08), origin * CFrame.new(0.28, 0.86, 0), cloth, model, Enum.Material.Fabric)
	piece("Waist", Vector3.new(0.78, 0.12, 0.36), origin * CFrame.new(0, 0.04, 0), accent, model, Enum.Material.Fabric)
	piece("Skirt", Vector3.new(1.18, length, 0.42), origin * CFrame.new(0, 0.04 - length / 2, 0), cloth, model, Enum.Material.Fabric)
	piece("SkirtL", Vector3.new(0.28, length * 0.92, 0.36), origin * CFrame.new(-0.52, 0.02 - length / 2, 0.02) * CFrame.Angles(0, 0, math.rad(8)), cloth, model, Enum.Material.Fabric)
	piece("SkirtR", Vector3.new(0.28, length * 0.92, 0.36), origin * CFrame.new(0.52, 0.02 - length / 2, 0.02) * CFrame.Angles(0, 0, math.rad(-8)), cloth, model, Enum.Material.Fabric)
	piece("Hem", Vector3.new(1.34, 0.08, 0.5), origin * CFrame.new(0, 0.02 - length, 0), accent, model, Enum.Material.Fabric)
	piece("Ruffle", Vector3.new(1.42, 0.12, 0.54), origin * CFrame.new(0, -0.04 - length, 0), cloth:Lerp(accent, 0.35), model, Enum.Material.Fabric)
	piece("FoldL", Vector3.new(0.12, length * 0.86, 0.08), origin * CFrame.new(-0.38, 0.02 - length / 2, -0.2), cloth:Lerp(Color3.new(0, 0, 0), 0.12), model, Enum.Material.Fabric)
	piece("FoldR", Vector3.new(0.12, length * 0.86, 0.08), origin * CFrame.new(0.38, 0.02 - length / 2, -0.2), cloth:Lerp(Color3.new(0, 0, 0), 0.12), model, Enum.Material.Fabric)
	piece("SeamL", Vector3.new(0.05, length * 0.9, 0.06), origin * CFrame.new(-0.58, 0.02 - length / 2, 0.16), cloth:Lerp(Color3.new(0, 0, 0), 0.18), model, Enum.Material.Fabric)
	piece("SeamR", Vector3.new(0.05, length * 0.9, 0.06), origin * CFrame.new(0.58, 0.02 - length / 2, 0.16), cloth:Lerp(Color3.new(0, 0, 0), 0.18), model, Enum.Material.Fabric)
	piece("Buckle", Vector3.new(0.16, 0.1, 0.06), origin * CFrame.new(0, 0.04, -0.2), accent, model, Enum.Material.Metal)
	piece("Hanger", Vector3.new(0.7, 0.05, 0.05), origin * CFrame.new(0, 1.12, 0), Color3.fromRGB(190, 190, 196), model, Enum.Material.Metal)
	piece("Hook", Vector3.new(0.06, 0.22, 0.06), origin * CFrame.new(0, 1.24, 0), Color3.fromRGB(190, 190, 196), model, Enum.Material.Metal)
	piece("HangerNeck", Vector3.new(0.08, 0.16, 0.05), origin * CFrame.new(0, 1.04, 0), Color3.fromRGB(190, 190, 196), model, Enum.Material.Metal)
	if sparkle then
		piece("GemA", Vector3.new(0.1, 0.1, 0.06), origin * CFrame.new(-0.16, 0.5, -0.2), Color3.fromRGB(240, 220, 140), model, Enum.Material.Neon)
		piece("GemB", Vector3.new(0.1, 0.1, 0.06), origin * CFrame.new(0.16, 0.5, -0.2), Color3.fromRGB(240, 220, 140), model, Enum.Material.Neon)
		piece("GemC", Vector3.new(0.08, 0.08, 0.06), origin * CFrame.new(0, 0.28, -0.22), Color3.fromRGB(255, 236, 180), model, Enum.Material.Neon)
		piece("GemD", Vector3.new(0.07, 0.07, 0.05), origin * CFrame.new(-0.28, -0.2, -0.22), Color3.fromRGB(255, 236, 180), model, Enum.Material.Neon)
		piece("GemE", Vector3.new(0.07, 0.07, 0.05), origin * CFrame.new(0.28, -0.45, -0.22), Color3.fromRGB(240, 220, 140), model, Enum.Material.Neon)
	end
end

local function plush(model: Model, origin: CFrame, fur: Color3, belly: Color3, earTall: boolean)
	piece("Body", Vector3.new(0.95, 1.05, 0.72), origin * CFrame.new(0, -0.08, 0), fur, model, Enum.Material.Fabric)
	piece("Belly", Vector3.new(0.58, 0.62, 0.18), origin * CFrame.new(0, -0.12, -0.3), belly, model, Enum.Material.Fabric)
	piece("Head", Vector3.new(0.78, 0.72, 0.7), origin * CFrame.new(0, 0.72, 0), fur, model, Enum.Material.Fabric)
	piece("Snout", Vector3.new(0.34, 0.24, 0.22), origin * CFrame.new(0, 0.6, -0.38), belly, model, Enum.Material.Fabric)
	piece("Nose", Vector3.new(0.12, 0.1, 0.08), origin * CFrame.new(0, 0.64, -0.5), Color3.fromRGB(40, 28, 28), model)
	piece("EyeL", Vector3.new(0.1, 0.12, 0.06), origin * CFrame.new(-0.16, 0.8, -0.34), Color3.fromRGB(24, 20, 20), model)
	piece("EyeR", Vector3.new(0.1, 0.12, 0.06), origin * CFrame.new(0.16, 0.8, -0.34), Color3.fromRGB(24, 20, 20), model)
	piece("ShineL", Vector3.new(0.04, 0.04, 0.03), origin * CFrame.new(-0.14, 0.83, -0.37), Color3.fromRGB(250, 250, 252), model)
	piece("ShineR", Vector3.new(0.04, 0.04, 0.03), origin * CFrame.new(0.18, 0.83, -0.37), Color3.fromRGB(250, 250, 252), model)
	piece("ArmL", Vector3.new(0.28, 0.55, 0.28), origin * CFrame.new(-0.58, 0.05, 0), fur, model, Enum.Material.Fabric)
	piece("ArmR", Vector3.new(0.28, 0.55, 0.28), origin * CFrame.new(0.58, 0.05, 0), fur, model, Enum.Material.Fabric)
	piece("PawL", Vector3.new(0.26, 0.16, 0.26), origin * CFrame.new(-0.58, -0.26, 0.04), belly, model, Enum.Material.Fabric)
	piece("PawR", Vector3.new(0.26, 0.16, 0.26), origin * CFrame.new(0.58, -0.26, 0.04), belly, model, Enum.Material.Fabric)
	piece("LegL", Vector3.new(0.3, 0.32, 0.34), origin * CFrame.new(-0.24, -0.68, 0.04), fur, model, Enum.Material.Fabric)
	piece("LegR", Vector3.new(0.3, 0.32, 0.34), origin * CFrame.new(0.24, -0.68, 0.04), fur, model, Enum.Material.Fabric)
	piece("FootL", Vector3.new(0.28, 0.12, 0.38), origin * CFrame.new(-0.24, -0.86, -0.04), belly, model, Enum.Material.Fabric)
	piece("FootR", Vector3.new(0.28, 0.12, 0.38), origin * CFrame.new(0.24, -0.86, -0.04), belly, model, Enum.Material.Fabric)
	piece("Tag", Vector3.new(0.16, 0.2, 0.04), origin * CFrame.new(0.42, 0.18, -0.28), Color3.fromRGB(240, 220, 90), model, Enum.Material.Fabric)
	piece("Stitch", Vector3.new(0.7, 0.04, 0.04), origin * CFrame.new(0, -0.08, -0.36), fur:Lerp(Color3.new(0, 0, 0), 0.2), model, Enum.Material.Fabric)
	piece("CheekL", Vector3.new(0.1, 0.08, 0.05), origin * CFrame.new(-0.22, 0.62, -0.34), belly:Lerp(Color3.fromRGB(230, 120, 130), 0.35), model, Enum.Material.Fabric)
	piece("CheekR", Vector3.new(0.1, 0.08, 0.05), origin * CFrame.new(0.22, 0.62, -0.34), belly:Lerp(Color3.fromRGB(230, 120, 130), 0.35), model, Enum.Material.Fabric)
	if earTall then
		piece("EarL", Vector3.new(0.18, 0.62, 0.12), origin * CFrame.new(-0.22, 1.22, 0.04), fur, model, Enum.Material.Fabric)
		piece("EarR", Vector3.new(0.18, 0.62, 0.12), origin * CFrame.new(0.22, 1.22, 0.04), fur, model, Enum.Material.Fabric)
		piece("InnerL", Vector3.new(0.1, 0.42, 0.06), origin * CFrame.new(-0.22, 1.2, -0.04), Color3.fromRGB(240, 180, 190), model, Enum.Material.Fabric)
		piece("InnerR", Vector3.new(0.1, 0.42, 0.06), origin * CFrame.new(0.22, 1.2, -0.04), Color3.fromRGB(240, 180, 190), model, Enum.Material.Fabric)
	else
		piece("EarL", Vector3.new(0.28, 0.28, 0.16), origin * CFrame.new(-0.32, 1.08, 0.04), fur, model, Enum.Material.Fabric, Enum.PartType.Ball)
		piece("EarR", Vector3.new(0.28, 0.28, 0.16), origin * CFrame.new(0.32, 1.08, 0.04), fur, model, Enum.Material.Fabric, Enum.PartType.Ball)
	end
end

function buildShape(model: Model, root: BasePart, itemId: string, rarity: string)
	local glow = Theme.rarityGlow[rarity] or Theme.rarityGlow.Lot
	local origin = root.CFrame
	if itemId == "VyxLip" then
		piece("Tube", Vector3.new(1.2, 0.3, 0.3), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(28, 16, 22), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Cap", Vector3.new(0.46, 0.34, 0.34), origin * CFrame.new(0, 0.66, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(180, 40, 80), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Band", Vector3.new(0.08, 0.36, 0.36), origin * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), glow, model, Enum.Material.Neon, Enum.PartType.Cylinder)
		piece("Bullet", Vector3.new(0.22, 0.18, 0.18), origin * CFrame.new(0, 0.42, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(190, 40, 70), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Base", Vector3.new(0.12, 0.32, 0.32), origin * CFrame.new(0, -0.58, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(20, 12, 16), model, Enum.Material.Metal, Enum.PartType.Cylinder)
	elseif itemId == "RoodeTint" then
		local bottle = piece("Bottle", Vector3.new(0.4, 1.05, 0.4), origin * CFrame.new(0, -0.08, 0), Color3.fromRGB(236, 214, 206), model, Enum.Material.Glass)
		piece("Juice", Vector3.new(0.28, 0.7, 0.28), origin * CFrame.new(0, -0.16, 0), Color3.fromRGB(214, 120, 120), model, Enum.Material.Glass)
		piece("Neck", Vector3.new(0.22, 0.22, 0.22), origin * CFrame.new(0, 0.52, 0), Color3.fromRGB(236, 214, 206), model, Enum.Material.Glass)
		piece("Cap", Vector3.new(0.3, 0.42, 0.3), origin * CFrame.new(0, 0.78, 0), Color3.fromRGB(232, 168, 168), model, Enum.Material.SmoothPlastic)
		piece("Wand", Vector3.new(0.07, 0.72, 0.07), origin * CFrame.new(0, 0.18, 0), Color3.fromRGB(210, 120, 130), model)
		piece("Doe", Vector3.new(0.12, 0.16, 0.12), origin * CFrame.new(0, -0.22, 0), Color3.fromRGB(190, 90, 100), model)
		brandFace(bottle, "ROODE", Color3.fromRGB(120, 60, 70))
	elseif itemId == "RoodeBlush" then
		local compact = piece("Compact", Vector3.new(1.0, 0.2, 1.0), origin, Color3.fromRGB(244, 214, 210), model, Enum.Material.SmoothPlastic)
		piece("Rim", Vector3.new(1.04, 0.08, 1.04), origin * CFrame.new(0, 0.08, 0), Color3.fromRGB(220, 170, 160), model, Enum.Material.Metal)
		piece("Pan", Vector3.new(0.72, 0.08, 0.72), origin * CFrame.new(0, 0.12, 0.06), Color3.fromRGB(232, 120, 130), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Puff", Vector3.new(0.42, 0.1, 0.42), origin * CFrame.new(0.18, 0.2, 0.18), Color3.fromRGB(250, 230, 220), model, Enum.Material.Fabric, Enum.PartType.Cylinder)
		piece("Mirror", Vector3.new(0.78, 0.04, 0.78), origin * CFrame.new(0, 0.34, -0.46) * CFrame.Angles(math.rad(-68), 0, 0), Color3.fromRGB(210, 220, 230), model, Enum.Material.Glass)
		piece("Hinge", Vector3.new(0.7, 0.08, 0.08), origin * CFrame.new(0, 0.12, -0.48), Color3.fromRGB(200, 160, 150), model, Enum.Material.Metal)
		brandFace(compact, "ROODE", Color3.fromRGB(140, 70, 80))
	elseif itemId == "VyxPalette" then
		piece("Case", Vector3.new(1.7, 0.18, 1.2), origin, Color3.fromRGB(24, 18, 28), model)
		piece("Lid", Vector3.new(1.7, 0.08, 1.2), origin * CFrame.new(0, 0.48, -0.52) * CFrame.Angles(math.rad(-72), 0, 0), Color3.fromRGB(36, 24, 40), model)
		piece("Mirror", Vector3.new(1.4, 0.03, 0.9), origin * CFrame.new(0, 0.5, -0.5) * CFrame.Angles(math.rad(-72), 0, 0), Color3.fromRGB(200, 214, 224), model, Enum.Material.Glass)
		local pans = {
			Color3.fromRGB(210, 80, 120),
			Color3.fromRGB(90, 50, 140),
			Color3.fromRGB(240, 190, 90),
			Color3.fromRGB(80, 40, 50),
			Color3.fromRGB(180, 90, 70),
			Color3.fromRGB(40, 40, 48),
			Color3.fromRGB(230, 160, 170),
			Color3.fromRGB(120, 70, 50),
			glow,
			Color3.fromRGB(70, 110, 160),
			Color3.fromRGB(200, 200, 210),
			Color3.fromRGB(160, 40, 70),
		}
		for i, col in pans do
			local x = -0.6 + ((i - 1) % 4) * 0.4
			local z = -0.32 + math.floor((i - 1) / 4) * 0.34
			piece("Pan" .. i, Vector3.new(0.32, 0.08, 0.28), origin * CFrame.new(x, 0.12, z), col, model)
		end
		piece("Brush", Vector3.new(0.08, 0.08, 0.9), origin * CFrame.new(0.7, 0.16, 0.1), Color3.fromRGB(40, 30, 28), model)
		piece("Bristle", Vector3.new(0.12, 0.08, 0.22), origin * CFrame.new(0.7, 0.16, -0.42), Color3.fromRGB(80, 50, 40), model)
	elseif itemId == "LumaPerfume" then
		piece("Bottle", Vector3.new(0.72, 1.15, 0.42), origin * CFrame.new(0, -0.08, 0), Color3.fromRGB(220, 230, 240), model, Enum.Material.Glass)
		piece("Juice", Vector3.new(0.52, 0.7, 0.26), origin * CFrame.new(0, -0.16, 0), Color3.fromRGB(255, 170, 190), model, Enum.Material.Glass)
		piece("Neck", Vector3.new(0.22, 0.22, 0.22), origin * CFrame.new(0, 0.56, 0), Color3.fromRGB(220, 180, 70), model, Enum.Material.Metal)
		piece("Cap", Vector3.new(0.34, 0.4, 0.34), origin * CFrame.new(0, 0.84, 0), Color3.fromRGB(220, 180, 70), model, Enum.Material.Metal)
		piece("Nozzle", Vector3.new(0.1, 0.1, 0.18), origin * CFrame.new(0, 0.7, -0.16), Color3.fromRGB(200, 200, 205), model, Enum.Material.Metal)
		local label = piece("Label", Vector3.new(0.5, 0.32, 0.04), origin * CFrame.new(0, 0.02, -0.22), Color3.fromRGB(250, 246, 240), model)
		brandFace(label, "LUMA", Color3.fromRGB(160, 80, 100))
	elseif itemId == "VyxMascara" then
		piece("Tube", Vector3.new(1.15, 0.28, 0.28), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(22, 16, 28), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Cap", Vector3.new(0.5, 0.32, 0.32), origin * CFrame.new(0, 0.62, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(180, 50, 110), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Wand", Vector3.new(0.08, 0.7, 0.08), origin * CFrame.new(0, 0.18, 0), Color3.fromRGB(30, 24, 28), model)
		piece("Brush", Vector3.new(0.16, 0.28, 0.16), origin * CFrame.new(0, -0.22, 0), Color3.fromRGB(18, 14, 16), model)
		piece("Band", Vector3.new(0.08, 0.32, 0.32), origin * CFrame.new(0, 0.28, 0) * CFrame.Angles(0, 0, math.rad(90)), glow, model, Enum.Material.Neon, Enum.PartType.Cylinder)
	elseif itemId == "VyxLiner" then
		piece("Pen", Vector3.new(1.25, 0.16, 0.16), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(18, 16, 22), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Cap", Vector3.new(0.42, 0.2, 0.2), origin * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 36, 48), model, Enum.Material.Metal, Enum.PartType.Cylinder)
		piece("Tip", Vector3.new(0.18, 0.08, 0.08), origin * CFrame.new(0, -0.68, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(20, 20, 24), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Ring", Vector3.new(0.06, 0.2, 0.2), origin * CFrame.new(0, 0.42, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(220, 180, 80), model, Enum.Material.Metal, Enum.PartType.Cylinder)
	elseif itemId == "RoodeFoundation" then
		local bottle = piece("Bottle", Vector3.new(0.52, 1.15, 0.38), origin * CFrame.new(0, -0.06, 0), Color3.fromRGB(236, 214, 196), model, Enum.Material.Glass)
		piece("Juice", Vector3.new(0.38, 0.72, 0.24), origin * CFrame.new(0, -0.16, 0), Color3.fromRGB(214, 164, 128), model, Enum.Material.Glass)
		piece("Pump", Vector3.new(0.22, 0.28, 0.22), origin * CFrame.new(0, 0.62, 0), Color3.fromRGB(232, 168, 168), model)
		piece("Nozzle", Vector3.new(0.28, 0.08, 0.1), origin * CFrame.new(0.12, 0.74, 0), Color3.fromRGB(220, 150, 150), model)
		piece("Cap", Vector3.new(0.3, 0.22, 0.3), origin * CFrame.new(0, 0.86, 0), Color3.fromRGB(244, 214, 210), model)
		brandFace(bottle, "ROODE", Color3.fromRGB(120, 60, 70))
	elseif itemId == "LumaHighlight" then
		piece("Stick", Vector3.new(0.32, 1.15, 0.32), origin, Color3.fromRGB(240, 220, 170), model, Enum.Material.SmoothPlastic)
		piece("Balm", Vector3.new(0.26, 0.28, 0.26), origin * CFrame.new(0, 0.62, 0), Color3.fromRGB(255, 236, 190), model, Enum.Material.SmoothPlastic)
		piece("Cap", Vector3.new(0.36, 0.42, 0.36), origin * CFrame.new(0, -0.62, 0), Color3.fromRGB(220, 180, 90), model, Enum.Material.Metal)
		piece("Band", Vector3.new(0.34, 0.08, 0.34), origin * CFrame.new(0, 0.28, 0), glow, model, Enum.Material.Neon)
	elseif itemId == "VyxSpray" then
		piece("Can", Vector3.new(1.2, 0.42, 0.42), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(232, 120, 160), model, Enum.Material.Metal, Enum.PartType.Cylinder)
		piece("Cap", Vector3.new(0.28, 0.36, 0.36), origin * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(250, 230, 236), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Nozzle", Vector3.new(0.1, 0.1, 0.16), origin * CFrame.new(0, 0.62, -0.16), Color3.fromRGB(240, 240, 245), model)
		piece("Label", Vector3.new(0.04, 0.55, 0.36), origin * CFrame.new(0, 0.02, -0.22), Color3.fromRGB(250, 246, 240), model)
	elseif itemId == "RoodeLipOil" then
		local bottle = piece("Bottle", Vector3.new(0.34, 0.95, 0.34), origin * CFrame.new(0, -0.1, 0), Color3.fromRGB(255, 210, 214), model, Enum.Material.Glass)
		piece("Oil", Vector3.new(0.22, 0.55, 0.22), origin * CFrame.new(0, -0.18, 0), Color3.fromRGB(232, 110, 130), model, Enum.Material.Glass)
		piece("Cap", Vector3.new(0.28, 0.38, 0.28), origin * CFrame.new(0, 0.52, 0), Color3.fromRGB(220, 90, 120), model)
		piece("Wand", Vector3.new(0.06, 0.55, 0.06), origin * CFrame.new(0, 0.08, 0), Color3.fromRGB(210, 120, 130), model)
		piece("Doe", Vector3.new(0.12, 0.16, 0.1), origin * CFrame.new(0, -0.22, 0), Color3.fromRGB(190, 70, 90), model)
		brandFace(bottle, "ROODE", Color3.fromRGB(140, 50, 70))
	elseif itemId == "LumaNails" then
		piece("Bottle", Vector3.new(0.38, 0.7, 0.38), origin * CFrame.new(0, -0.18, 0), Color3.fromRGB(220, 70, 110), model, Enum.Material.Glass)
		piece("Cap", Vector3.new(0.28, 0.55, 0.28), origin * CFrame.new(0, 0.42, 0), Color3.fromRGB(28, 22, 26), model)
		piece("Brush", Vector3.new(0.08, 0.42, 0.08), origin * CFrame.new(0, 0.02, 0), Color3.fromRGB(40, 30, 34), model)
		piece("Shine", Vector3.new(0.08, 0.4, 0.08), origin * CFrame.new(0.12, -0.18, -0.14), Color3.fromRGB(255, 180, 200), model, Enum.Material.Glass)
	elseif itemId == "VyxBrow" then
		piece("Tube", Vector3.new(0.95, 0.22, 0.22), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(48, 32, 28), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Cap", Vector3.new(0.38, 0.26, 0.26), origin * CFrame.new(0, 0.52, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(90, 60, 48), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Spool", Vector3.new(0.14, 0.28, 0.14), origin * CFrame.new(0, 0.18, 0), Color3.fromRGB(70, 48, 40), model)
		piece("Wand", Vector3.new(0.06, 0.4, 0.06), origin * CFrame.new(0, -0.08, 0), Color3.fromRGB(36, 28, 24), model)
	elseif itemId == "VyxPrimer" then
		local bottle = piece("Bottle", Vector3.new(0.46, 1.2, 0.34), origin * CFrame.new(0, -0.06, 0), Color3.fromRGB(236, 214, 220), model, Enum.Material.Glass)
		piece("Juice", Vector3.new(0.32, 0.7, 0.2), origin * CFrame.new(0, -0.16, 0), Color3.fromRGB(244, 196, 206), model, Enum.Material.Glass)
		piece("Pump", Vector3.new(0.2, 0.26, 0.2), origin * CFrame.new(0, 0.64, 0), Color3.fromRGB(180, 50, 90), model)
		piece("Nozzle", Vector3.new(0.26, 0.08, 0.1), origin * CFrame.new(0.12, 0.76, 0), Color3.fromRGB(210, 80, 110), model)
		piece("Cap", Vector3.new(0.28, 0.22, 0.28), origin * CFrame.new(0, 0.88, 0), Color3.fromRGB(28, 16, 22), model)
		brandFace(bottle, "VYX", Color3.fromRGB(160, 40, 80))
	elseif itemId == "RoodePowder" then
		local compact = piece("Compact", Vector3.new(1.05, 0.22, 1.05), origin, Color3.fromRGB(244, 214, 210), model, Enum.Material.SmoothPlastic)
		piece("Rim", Vector3.new(1.1, 0.08, 1.1), origin * CFrame.new(0, 0.08, 0), Color3.fromRGB(220, 170, 160), model, Enum.Material.Metal)
		piece("Pan", Vector3.new(0.74, 0.08, 0.74), origin * CFrame.new(0, 0.12, 0.04), Color3.fromRGB(236, 206, 176), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Puff", Vector3.new(0.4, 0.1, 0.4), origin * CFrame.new(0.16, 0.2, 0.16), Color3.fromRGB(250, 236, 226), model, Enum.Material.Fabric, Enum.PartType.Cylinder)
		piece("Mirror", Vector3.new(0.8, 0.04, 0.8), origin * CFrame.new(0, 0.36, -0.48) * CFrame.Angles(math.rad(-68), 0, 0), Color3.fromRGB(210, 220, 230), model, Enum.Material.Glass)
		brandFace(compact, "ROODE", Color3.fromRGB(140, 70, 80))
	elseif itemId == "LumaConcealer" then
		piece("Tube", Vector3.new(1.15, 0.26, 0.26), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(236, 206, 176), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Cap", Vector3.new(0.42, 0.3, 0.3), origin * CFrame.new(0, 0.62, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(220, 180, 90), model, Enum.Material.Metal, Enum.PartType.Cylinder)
		piece("Wand", Vector3.new(0.08, 0.55, 0.08), origin * CFrame.new(0, 0.12, 0), Color3.fromRGB(214, 164, 128), model)
		piece("Tip", Vector3.new(0.14, 0.16, 0.1), origin * CFrame.new(0, -0.22, 0), Color3.fromRGB(232, 190, 150), model)
		piece("Band", Vector3.new(0.08, 0.3, 0.3), origin * CFrame.new(0, 0.28, 0) * CFrame.Angles(0, 0, math.rad(90)), glow, model, Enum.Material.Neon, Enum.PartType.Cylinder)
	elseif itemId == "VyxShadow" then
		piece("Stick", Vector3.new(0.28, 1.2, 0.28), origin, Color3.fromRGB(36, 24, 48), model, Enum.Material.SmoothPlastic)
		piece("Pigment", Vector3.new(0.22, 0.28, 0.22), origin * CFrame.new(0, 0.64, 0), Color3.fromRGB(120, 60, 160), model)
		piece("Cap", Vector3.new(0.32, 0.4, 0.32), origin * CFrame.new(0, -0.64, 0), Color3.fromRGB(180, 50, 110), model)
		piece("Band", Vector3.new(0.3, 0.08, 0.3), origin * CFrame.new(0, 0.28, 0), Color3.fromRGB(220, 180, 80), model, Enum.Material.Metal)
	elseif itemId == "RoodeSetting" then
		piece("Can", Vector3.new(1.25, 0.4, 0.4), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(232, 168, 168), model, Enum.Material.Metal, Enum.PartType.Cylinder)
		piece("Cap", Vector3.new(0.26, 0.34, 0.34), origin * CFrame.new(0, 0.72, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(250, 230, 236), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Nozzle", Vector3.new(0.1, 0.1, 0.16), origin * CFrame.new(0, 0.64, -0.16), Color3.fromRGB(240, 240, 245), model)
		local label = piece("Label", Vector3.new(0.04, 0.55, 0.34), origin * CFrame.new(0, 0.02, -0.22), Color3.fromRGB(250, 246, 240), model)
		brandFace(label, "ROODE", Color3.fromRGB(140, 70, 80))
	elseif itemId == "LumaMist" then
		piece("Bottle", Vector3.new(0.5, 1.15, 0.5), origin * CFrame.new(0, -0.08, 0), Color3.fromRGB(220, 236, 240), model, Enum.Material.Glass)
		piece("Juice", Vector3.new(0.34, 0.62, 0.34), origin * CFrame.new(0, -0.18, 0), Color3.fromRGB(180, 220, 230), model, Enum.Material.Glass)
		piece("Neck", Vector3.new(0.2, 0.2, 0.2), origin * CFrame.new(0, 0.56, 0), Color3.fromRGB(220, 180, 70), model, Enum.Material.Metal)
		piece("Sprayer", Vector3.new(0.28, 0.22, 0.28), origin * CFrame.new(0, 0.76, 0), Color3.fromRGB(240, 240, 245), model)
		piece("Nozzle", Vector3.new(0.1, 0.08, 0.18), origin * CFrame.new(0, 0.76, -0.18), Color3.fromRGB(200, 200, 205), model, Enum.Material.Metal)
	elseif itemId == "VyxGloss" then
		local bottle = piece("Bottle", Vector3.new(0.32, 1.05, 0.32), origin * CFrame.new(0, -0.08, 0), Color3.fromRGB(255, 196, 210), model, Enum.Material.Glass)
		piece("Gloss", Vector3.new(0.2, 0.58, 0.2), origin * CFrame.new(0, -0.16, 0), Color3.fromRGB(220, 60, 100), model, Enum.Material.Glass)
		piece("Cap", Vector3.new(0.28, 0.4, 0.28), origin * CFrame.new(0, 0.58, 0), Color3.fromRGB(28, 16, 22), model)
		piece("Wand", Vector3.new(0.06, 0.58, 0.06), origin * CFrame.new(0, 0.1, 0), Color3.fromRGB(210, 90, 120), model)
		piece("Doe", Vector3.new(0.14, 0.18, 0.1), origin * CFrame.new(0, -0.24, 0), Color3.fromRGB(190, 40, 80), model)
		piece("Band", Vector3.new(0.34, 0.07, 0.34), origin * CFrame.new(0, 0.28, 0), glow, model, Enum.Material.Neon)
		brandFace(bottle, "VYX", Color3.fromRGB(160, 40, 80))
	elseif itemId == "RoodeBronzer" then
		local compact = piece("Compact", Vector3.new(1.08, 0.2, 1.08), origin, Color3.fromRGB(214, 164, 120), model, Enum.Material.SmoothPlastic)
		piece("Rim", Vector3.new(1.12, 0.08, 1.12), origin * CFrame.new(0, 0.08, 0), Color3.fromRGB(180, 120, 70), model, Enum.Material.Metal)
		piece("Pan", Vector3.new(0.78, 0.08, 0.78), origin * CFrame.new(0, 0.12, 0.04), Color3.fromRGB(176, 112, 64), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Swirl", Vector3.new(0.42, 0.04, 0.42), origin * CFrame.new(0, 0.16, 0.04), Color3.fromRGB(214, 150, 90), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Mirror", Vector3.new(0.82, 0.04, 0.82), origin * CFrame.new(0, 0.36, -0.5) * CFrame.Angles(math.rad(-68), 0, 0), Color3.fromRGB(210, 220, 230), model, Enum.Material.Glass)
		piece("Brush", Vector3.new(0.1, 0.1, 0.7), origin * CFrame.new(0.42, 0.18, 0.18), Color3.fromRGB(90, 50, 30), model)
		brandFace(compact, "ROODE", Color3.fromRGB(120, 60, 40))
	elseif itemId == "LumaSerum" then
		local bottle = piece("Bottle", Vector3.new(0.42, 1.22, 0.42), origin * CFrame.new(0, -0.06, 0), Color3.fromRGB(230, 240, 236), model, Enum.Material.Glass)
		piece("Serum", Vector3.new(0.28, 0.7, 0.28), origin * CFrame.new(0, -0.16, 0), Color3.fromRGB(180, 220, 190), model, Enum.Material.Glass)
		piece("Dropper", Vector3.new(0.16, 0.42, 0.16), origin * CFrame.new(0, 0.68, 0), Color3.fromRGB(240, 240, 245), model)
		piece("Bulb", Vector3.new(0.22, 0.22, 0.22), origin * CFrame.new(0, 0.96, 0), Color3.fromRGB(220, 180, 90), model, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		piece("Pipette", Vector3.new(0.06, 0.7, 0.06), origin * CFrame.new(0, 0.18, 0), Color3.fromRGB(200, 220, 210), model, Enum.Material.Glass)
		brandFace(bottle, "LUMA", Color3.fromRGB(80, 120, 100))
	elseif itemId == "VyxPencil" then
		piece("Pen", Vector3.new(1.28, 0.14, 0.14), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(48, 28, 32), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Cap", Vector3.new(0.4, 0.18, 0.18), origin * CFrame.new(0, 0.72, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(180, 50, 90), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Tip", Vector3.new(0.16, 0.08, 0.08), origin * CFrame.new(0, -0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 42, 32), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Spool", Vector3.new(0.16, 0.22, 0.16), origin * CFrame.new(0, 0.42, 0), Color3.fromRGB(90, 60, 48), model)
		piece("Ring", Vector3.new(0.06, 0.18, 0.18), origin * CFrame.new(0, 0.28, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(220, 180, 80), model, Enum.Material.Metal, Enum.PartType.Cylinder)
	elseif itemId == "RoodeStick" then
		piece("Stick", Vector3.new(0.3, 1.18, 0.3), origin, Color3.fromRGB(232, 168, 168), model, Enum.Material.SmoothPlastic)
		piece("Balm", Vector3.new(0.24, 0.28, 0.24), origin * CFrame.new(0, 0.64, 0), Color3.fromRGB(220, 90, 120), model)
		piece("Cap", Vector3.new(0.34, 0.4, 0.34), origin * CFrame.new(0, -0.64, 0), Color3.fromRGB(180, 70, 90), model)
		piece("Band", Vector3.new(0.32, 0.08, 0.32), origin * CFrame.new(0, 0.28, 0), Color3.fromRGB(220, 180, 80), model, Enum.Material.Metal)
		piece("Shine", Vector3.new(0.08, 0.7, 0.08), origin * CFrame.new(0.1, 0.05, -0.12), Color3.fromRGB(255, 220, 226), model, Enum.Material.Glass)
	elseif itemId == "LumaCompact" then
		local compact = piece("Compact", Vector3.new(1.12, 0.22, 1.12), origin, Color3.fromRGB(240, 220, 170), model, Enum.Material.Metal)
		piece("Rim", Vector3.new(1.16, 0.08, 1.16), origin * CFrame.new(0, 0.08, 0), Color3.fromRGB(220, 180, 80), model, Enum.Material.Metal)
		piece("Pan", Vector3.new(0.8, 0.08, 0.8), origin * CFrame.new(0, 0.12, 0.04), Color3.fromRGB(255, 230, 170), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("GlowPan", Vector3.new(0.36, 0.05, 0.36), origin * CFrame.new(0, 0.16, 0.04), glow, model, Enum.Material.Neon, Enum.PartType.Cylinder)
		piece("Puff", Vector3.new(0.38, 0.1, 0.38), origin * CFrame.new(0.2, 0.22, 0.18), Color3.fromRGB(250, 236, 220), model, Enum.Material.Fabric, Enum.PartType.Cylinder)
		piece("Mirror", Vector3.new(0.86, 0.04, 0.86), origin * CFrame.new(0, 0.38, -0.52) * CFrame.Angles(math.rad(-68), 0, 0), Color3.fromRGB(210, 220, 230), model, Enum.Material.Glass)
		brandFace(compact, "LUMA", Color3.fromRGB(140, 100, 40))
	elseif itemId == "Mbox" then
		piece("Body", Vector3.new(0.72, 1.7, 1.15), origin, Color3.fromRGB(18, 22, 18), model, Enum.Material.SmoothPlastic)
		piece("Face", Vector3.new(0.74, 1.55, 0.08), origin * CFrame.new(0, 0, -0.58), Color3.fromRGB(24, 28, 24), model)
		piece("VentTop", Vector3.new(0.5, 0.08, 0.9), origin * CFrame.new(0, 0.72, 0.05), Color3.fromRGB(40, 46, 40), model)
		piece("VentBot", Vector3.new(0.5, 0.08, 0.9), origin * CFrame.new(0, -0.72, 0.05), Color3.fromRGB(40, 46, 40), model)
		piece("Disc", Vector3.new(0.42, 0.06, 0.08), origin * CFrame.new(0, 0.18, -0.6), Color3.fromRGB(50, 56, 50), model)
		piece("Power", Vector3.new(0.16, 0.16, 0.06), origin * CFrame.new(0.18, -0.42, -0.6), Color3.fromRGB(70, 180, 70), model, Enum.Material.Neon, Enum.PartType.Cylinder)
		piece("UsbL", Vector3.new(0.12, 0.06, 0.06), origin * CFrame.new(-0.16, -0.42, -0.6), Color3.fromRGB(30, 30, 34), model)
		piece("UsbR", Vector3.new(0.12, 0.06, 0.06), origin * CFrame.new(-0.02, -0.42, -0.6), Color3.fromRGB(30, 30, 34), model)
		piece("Led", Vector3.new(0.08, 1.2, 0.08), origin * CFrame.new(0.34, 0.05, -0.52), Color3.fromRGB(70, 180, 70), model, Enum.Material.Neon)
		piece("Stand", Vector3.new(0.9, 0.1, 1.2), origin * CFrame.new(0, -0.9, 0), Color3.fromRGB(28, 32, 28), model, Enum.Material.Metal)
		local badge = piece("Badge", Vector3.new(0.4, 0.16, 0.04), origin * CFrame.new(0, 0.48, -0.6), Color3.fromRGB(18, 22, 18), model)
		brandFace(badge, "MBOX", Color3.fromRGB(180, 255, 180))
	elseif itemId == "MboxPad" then
		piece("Body", Vector3.new(1.35, 0.28, 0.72), origin, Color3.fromRGB(28, 32, 28), model)
		piece("GripL", Vector3.new(0.34, 0.24, 0.58), origin * CFrame.new(-0.58, -0.1, 0.14), Color3.fromRGB(22, 24, 22), model)
		piece("GripR", Vector3.new(0.34, 0.24, 0.58), origin * CFrame.new(0.58, -0.1, 0.14), Color3.fromRGB(22, 24, 22), model)
		piece("StickL", Vector3.new(0.2, 0.14, 0.2), origin * CFrame.new(-0.3, 0.18, 0.1), Color3.fromRGB(40, 44, 40), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("StickR", Vector3.new(0.2, 0.14, 0.2), origin * CFrame.new(0.18, 0.18, 0.16), Color3.fromRGB(40, 44, 40), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Dpad", Vector3.new(0.28, 0.08, 0.28), origin * CFrame.new(-0.28, 0.16, -0.12), Color3.fromRGB(36, 40, 36), model)
		piece("BtnA", Vector3.new(0.1, 0.08, 0.1), origin * CFrame.new(0.38, 0.16, -0.02), Color3.fromRGB(70, 180, 70), model, Enum.Material.Neon)
		piece("BtnB", Vector3.new(0.1, 0.08, 0.1), origin * CFrame.new(0.5, 0.16, -0.12), Color3.fromRGB(200, 60, 60), model, Enum.Material.Neon)
		piece("BtnX", Vector3.new(0.1, 0.08, 0.1), origin * CFrame.new(0.26, 0.16, -0.12), Color3.fromRGB(60, 120, 220), model, Enum.Material.Neon)
		piece("BtnY", Vector3.new(0.1, 0.08, 0.1), origin * CFrame.new(0.38, 0.16, -0.22), Color3.fromRGB(220, 190, 60), model, Enum.Material.Neon)
		piece("Guide", Vector3.new(0.16, 0.06, 0.16), origin * CFrame.new(0, 0.16, -0.02), Color3.fromRGB(70, 180, 70), model, Enum.Material.Neon, Enum.PartType.Cylinder)
	elseif itemId == "gameStation" then
		piece("Core", Vector3.new(0.42, 1.75, 1.2), origin, Color3.fromRGB(28, 30, 36), model)
		piece("ShellL", Vector3.new(0.16, 1.8, 1.35), origin * CFrame.new(-0.32, 0.02, 0) * CFrame.Angles(0, 0, math.rad(8)), Color3.fromRGB(240, 242, 246), model)
		piece("ShellR", Vector3.new(0.16, 1.8, 1.35), origin * CFrame.new(0.32, 0.02, 0) * CFrame.Angles(0, 0, math.rad(-8)), Color3.fromRGB(240, 242, 246), model)
		piece("Light", Vector3.new(0.08, 1.35, 0.08), origin * CFrame.new(0, 0.08, -0.62), Color3.fromRGB(70, 140, 255), model, Enum.Material.Neon)
		piece("Disc", Vector3.new(0.08, 0.7, 0.08), origin * CFrame.new(0.12, 0.2, -0.58), Color3.fromRGB(40, 42, 48), model)
		piece("Usb", Vector3.new(0.14, 0.06, 0.06), origin * CFrame.new(-0.1, -0.55, -0.58), Color3.fromRGB(20, 20, 24), model)
		piece("Stand", Vector3.new(0.7, 0.1, 0.7), origin * CFrame.new(0, -0.95, 0), Color3.fromRGB(30, 32, 38), model, Enum.Material.Metal)
		local badge = piece("Badge", Vector3.new(0.7, 0.16, 0.04), origin * CFrame.new(0, 0.62, -0.62), Color3.fromRGB(236, 238, 242), model)
		brandFace(badge, "gameStation", Color3.fromRGB(30, 40, 70))
	elseif itemId == "gameStationGo" then
		piece("Body", Vector3.new(1.55, 0.2, 0.72), origin, Color3.fromRGB(240, 242, 246), model)
		piece("Screen", Vector3.new(0.78, 0.05, 0.46), origin * CFrame.new(0, 0.12, 0), Color3.fromRGB(40, 80, 160), model, Enum.Material.Neon)
		piece("Bezel", Vector3.new(0.86, 0.04, 0.54), origin * CFrame.new(0, 0.1, 0), Color3.fromRGB(20, 22, 28), model)
		piece("PadL", Vector3.new(0.3, 0.1, 0.3), origin * CFrame.new(-0.52, 0.12, 0), Color3.fromRGB(30, 32, 38), model)
		piece("PadR", Vector3.new(0.3, 0.1, 0.3), origin * CFrame.new(0.52, 0.12, 0), Color3.fromRGB(30, 32, 38), model)
		piece("StickL", Vector3.new(0.12, 0.1, 0.12), origin * CFrame.new(-0.52, 0.18, 0.08), Color3.fromRGB(50, 52, 58), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("StickR", Vector3.new(0.12, 0.1, 0.12), origin * CFrame.new(0.52, 0.18, 0.08), Color3.fromRGB(50, 52, 58), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Btn", Vector3.new(0.08, 0.06, 0.08), origin * CFrame.new(0.52, 0.16, -0.1), Color3.fromRGB(70, 140, 255), model, Enum.Material.Neon)
	elseif itemId == "NexPhone" then
		piece("Body", Vector3.new(0.62, 1.28, 0.1), origin, Color3.fromRGB(22, 22, 26), model, Enum.Material.Metal)
		piece("Screen", Vector3.new(0.54, 1.16, 0.03), origin * CFrame.new(0, 0.02, -0.06), Color3.fromRGB(30, 70, 140), model, Enum.Material.Glass)
		piece("Glow", Vector3.new(0.5, 1.1, 0.02), origin * CFrame.new(0, 0.02, -0.075), Color3.fromRGB(50, 110, 190), model, Enum.Material.Neon)
		piece("Notch", Vector3.new(0.16, 0.05, 0.02), origin * CFrame.new(0, 0.54, -0.08), Color3.fromRGB(12, 12, 16), model)
		piece("CamIsland", Vector3.new(0.28, 0.28, 0.06), origin * CFrame.new(-0.12, 0.42, 0.07), Color3.fromRGB(30, 30, 34), model)
		piece("LensA", Vector3.new(0.1, 0.1, 0.04), origin * CFrame.new(-0.16, 0.46, 0.1), Color3.fromRGB(20, 40, 70), model, Enum.Material.Glass, Enum.PartType.Cylinder)
		piece("LensB", Vector3.new(0.1, 0.1, 0.04), origin * CFrame.new(-0.08, 0.38, 0.1), Color3.fromRGB(20, 40, 70), model, Enum.Material.Glass, Enum.PartType.Cylinder)
		piece("Flash", Vector3.new(0.06, 0.06, 0.03), origin * CFrame.new(-0.16, 0.36, 0.1), Color3.fromRGB(240, 230, 180), model, Enum.Material.Neon)
		piece("Vol", Vector3.new(0.03, 0.22, 0.04), origin * CFrame.new(-0.32, 0.2, 0), Color3.fromRGB(40, 40, 46), model, Enum.Material.Metal)
		piece("Power", Vector3.new(0.03, 0.16, 0.04), origin * CFrame.new(0.32, 0.18, 0), Color3.fromRGB(40, 40, 46), model, Enum.Material.Metal)
		piece("Port", Vector3.new(0.16, 0.03, 0.04), origin * CFrame.new(0, -0.64, 0), Color3.fromRGB(16, 16, 18), model)
	elseif itemId == "BoomCans" then
		piece("Band", Vector3.new(1.3, 0.14, 0.14), origin * CFrame.new(0, 0.5, 0), Color3.fromRGB(24, 24, 28), model)
		piece("Cushion", Vector3.new(0.7, 0.1, 0.16), origin * CFrame.new(0, 0.42, 0), Color3.fromRGB(40, 40, 46), model)
		piece("CupL", Vector3.new(0.44, 0.6, 0.4), origin * CFrame.new(-0.58, 0, 0), Color3.fromRGB(30, 30, 36), model)
		piece("CupR", Vector3.new(0.44, 0.6, 0.4), origin * CFrame.new(0.58, 0, 0), Color3.fromRGB(30, 30, 36), model)
		piece("PadL", Vector3.new(0.3, 0.44, 0.12), origin * CFrame.new(-0.58, 0, -0.18), Color3.fromRGB(50, 50, 56), model)
		piece("PadR", Vector3.new(0.3, 0.44, 0.12), origin * CFrame.new(0.58, 0, -0.18), Color3.fromRGB(50, 50, 56), model)
		piece("GlowL", Vector3.new(0.16, 0.16, 0.06), origin * CFrame.new(-0.58, 0, -0.24), glow, model, Enum.Material.Neon)
		piece("GlowR", Vector3.new(0.16, 0.16, 0.06), origin * CFrame.new(0.58, 0, -0.24), glow, model, Enum.Material.Neon)
	elseif itemId == "CourtKicks" or itemId == "NightKicks" then
		local upper = if itemId == "NightKicks" then Color3.fromRGB(28, 28, 34) else Color3.fromRGB(240, 240, 245)
		local sole = if itemId == "NightKicks" then glow else Color3.fromRGB(40, 40, 46)
		shoePair(model, origin, upper, sole, Color3.fromRGB(220, 220, 225), false)
	elseif itemId == "StrideHigh" then
		shoePair(model, origin, Color3.fromRGB(245, 245, 248), Color3.fromRGB(30, 30, 34), Color3.fromRGB(220, 50, 50), true)
	elseif itemId == "KovaRunners" then
		shoePair(model, origin, Color3.fromRGB(214, 196, 164), Color3.fromRGB(196, 176, 140), Color3.fromRGB(180, 160, 120), false)
		piece("FoamL", Vector3.new(0.58, 0.22, 1.3), origin * CFrame.new(-0.34, -0.28, 0), Color3.fromRGB(206, 186, 150), model, Enum.Material.SmoothPlastic)
		piece("FoamR", Vector3.new(0.58, 0.22, 1.3), origin * CFrame.new(0.34, -0.28, 0), Color3.fromRGB(206, 186, 150), model, Enum.Material.SmoothPlastic)
	elseif itemId == "SilkBag" or itemId == "MiniBag" then
		local s = if itemId == "MiniBag" then 0.75 else 1
		piece("Body", Vector3.new(1.3 * s, 0.9 * s, 0.5 * s), origin, Color3.fromRGB(160, 40, 70), model, Enum.Material.Fabric)
		piece("Flap", Vector3.new(1.28 * s, 0.4 * s, 0.08), origin * CFrame.new(0, 0.28 * s, -0.26 * s), Color3.fromRGB(140, 30, 60), model, Enum.Material.Fabric)
		piece("Handle", Vector3.new(0.7 * s, 0.1, 0.1), origin * CFrame.new(0, 0.62 * s, 0), Color3.fromRGB(40, 30, 28), model)
		piece("Clasp", Vector3.new(0.2, 0.16, 0.08), origin * CFrame.new(0, 0.08, -0.28 * s), Color3.fromRGB(220, 190, 80), model, Enum.Material.Metal)
		piece("Stitch", Vector3.new(1.2 * s, 0.04, 0.04), origin * CFrame.new(0, -0.3 * s, -0.26 * s), Color3.fromRGB(220, 190, 120), model)
	elseif itemId == "LouveTote" then
		local body = piece("Body", Vector3.new(1.45, 1.15, 0.42), origin, Color3.fromRGB(92, 62, 38), model, Enum.Material.Fabric)
		piece("Trim", Vector3.new(1.5, 0.1, 0.46), origin * CFrame.new(0, 0.55, 0), Color3.fromRGB(70, 46, 28), model, Enum.Material.Leather)
		piece("HandleL", Vector3.new(0.1, 0.55, 0.1), origin * CFrame.new(-0.38, 0.85, 0), Color3.fromRGB(70, 46, 28), model, Enum.Material.Leather)
		piece("HandleR", Vector3.new(0.1, 0.55, 0.1), origin * CFrame.new(0.38, 0.85, 0), Color3.fromRGB(70, 46, 28), model, Enum.Material.Leather)
		piece("HandleTop", Vector3.new(0.86, 0.1, 0.1), origin * CFrame.new(0, 1.1, 0), Color3.fromRGB(70, 46, 28), model, Enum.Material.Leather)
		for row = 0, 2 do
			for col = 0, 3 do
				piece("Mono" .. row .. col, Vector3.new(0.16, 0.16, 0.04), origin * CFrame.new(-0.48 + col * 0.32, 0.28 - row * 0.28, -0.22), Color3.fromRGB(196, 160, 96), model)
			end
		end
		brandFace(body, "LOUVE", Color3.fromRGB(220, 190, 120))
	elseif itemId == "OroBag" then
		piece("Body", Vector3.new(1.25, 0.85, 0.4), origin, Color3.fromRGB(28, 28, 32), model, Enum.Material.Leather)
		piece("StripeA", Vector3.new(1.26, 0.1, 0.42), origin * CFrame.new(0, 0.12, 0), Color3.fromRGB(20, 110, 60), model, Enum.Material.Fabric)
		piece("StripeB", Vector3.new(1.26, 0.1, 0.42), origin * CFrame.new(0, -0.02, 0), Color3.fromRGB(160, 30, 40), model, Enum.Material.Fabric)
		piece("Chain", Vector3.new(0.9, 0.08, 0.08), origin * CFrame.new(0, 0.62, 0), Color3.fromRGB(220, 190, 80), model, Enum.Material.Metal)
		piece("Clasp", Vector3.new(0.22, 0.16, 0.08), origin * CFrame.new(0, 0.08, -0.22), Color3.fromRGB(220, 190, 80), model, Enum.Material.Metal)
		piece("RingL", Vector3.new(0.12, 0.12, 0.08), origin * CFrame.new(-0.5, 0.4, 0), Color3.fromRGB(220, 190, 80), model, Enum.Material.Metal)
		piece("RingR", Vector3.new(0.12, 0.12, 0.08), origin * CFrame.new(0.5, 0.4, 0), Color3.fromRGB(220, 190, 80), model, Enum.Material.Metal)
	elseif itemId == "GoldWatch" then
		piece("Face", Vector3.new(0.18, 0.72, 0.72), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(230, 200, 90), model, Enum.Material.Metal, Enum.PartType.Cylinder)
		piece("Band", Vector3.new(0.28, 1.35, 0.16), origin, Color3.fromRGB(30, 28, 32), model, Enum.Material.Leather)
		piece("Dial", Vector3.new(0.08, 0.42, 0.42), origin * CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(20, 20, 24), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Crown", Vector3.new(0.1, 0.1, 0.1), origin * CFrame.new(0.38, 0.08, 0), Color3.fromRGB(230, 200, 90), model, Enum.Material.Metal)
	elseif itemId == "RopeChain" then
		piece("LinkA", Vector3.new(0.16, 0.95, 0.95), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(230, 200, 80), model, Enum.Material.Metal, Enum.PartType.Cylinder)
		piece("LinkB", Vector3.new(0.12, 0.58, 0.58), origin * CFrame.new(0, -0.18, 0) * CFrame.Angles(0, 0, math.rad(90)), glow, model, Enum.Material.Neon, Enum.PartType.Cylinder)
	elseif itemId == "MirrorShades" or itemId == "GoldFrames" then
		local frame = if itemId == "GoldFrames" then Color3.fromRGB(220, 180, 70) else Color3.fromRGB(20, 20, 24)
		piece("LensL", Vector3.new(0.55, 0.3, 0.08), origin * CFrame.new(-0.32, 0, 0), Color3.fromRGB(20, 20, 24), model, Enum.Material.Glass)
		piece("LensR", Vector3.new(0.55, 0.3, 0.08), origin * CFrame.new(0.32, 0, 0), Color3.fromRGB(20, 20, 24), model, Enum.Material.Glass)
		piece("RimL", Vector3.new(0.6, 0.34, 0.05), origin * CFrame.new(-0.32, 0, 0.02), frame, model, Enum.Material.Metal)
		piece("Bridge", Vector3.new(0.18, 0.08, 0.08), origin, frame, model, Enum.Material.Metal)
		piece("ArmL", Vector3.new(0.08, 0.08, 0.7), origin * CFrame.new(-0.58, 0.04, 0.32), frame, model)
		piece("ArmR", Vector3.new(0.08, 0.08, 0.7), origin * CFrame.new(0.58, 0.04, 0.32), frame, model)
	elseif itemId == "CrispBag" then
		local bag = piece("Bag", Vector3.new(0.85, 1.15, 0.28), origin, Color3.fromRGB(230, 170, 40), model)
		piece("Seal", Vector3.new(0.85, 0.12, 0.3), origin * CFrame.new(0, 0.58, 0), Color3.fromRGB(200, 140, 30), model)
		brandFace(bag, "CRISP", Color3.fromRGB(80, 40, 10))
	elseif itemId == "EnergyCan" then
		piece("Can", Vector3.new(1.05, 0.42, 0.42), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 180, 90), model, Enum.Material.Metal, Enum.PartType.Cylinder)
		piece("Top", Vector3.new(0.08, 0.4, 0.4), origin * CFrame.new(0, 0.54, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(200, 200, 205), model, Enum.Material.Metal, Enum.PartType.Cylinder)
	elseif itemId == "RidgeShell" then
		jacket(model, origin, Color3.fromRGB(36, 78, 92), Enum.Material.Fabric, Color3.fromRGB(20, 40, 48), true)
		piece("ZipAccent", Vector3.new(0.1, 1.1, 0.06), origin * CFrame.new(0.12, 0, -0.24), Color3.fromRGB(220, 180, 60), model)
	elseif itemId == "LouveTrack" then
		jacket(model, origin, Color3.fromRGB(92, 62, 38), Enum.Material.Fabric, Color3.fromRGB(196, 160, 96), false)
		piece("StripeL", Vector3.new(0.08, 1.2, 0.06), origin * CFrame.new(-0.28, 0, -0.24), Color3.fromRGB(196, 160, 96), model)
		piece("StripeR", Vector3.new(0.08, 1.2, 0.06), origin * CFrame.new(0.28, 0, -0.24), Color3.fromRGB(196, 160, 96), model)
	elseif itemId == "OroScarf" then
		piece("Fold", Vector3.new(1.3, 0.18, 0.7), origin, Color3.fromRGB(160, 30, 40), model, Enum.Material.Fabric)
		piece("Stripe", Vector3.new(1.3, 0.06, 0.72), origin * CFrame.new(0, 0.1, 0), Color3.fromRGB(20, 110, 60), model, Enum.Material.Fabric)
		piece("Tail", Vector3.new(0.35, 0.7, 0.12), origin * CFrame.new(0.4, -0.35, 0.1), Color3.fromRGB(160, 30, 40), model, Enum.Material.Fabric)
		piece("Gold", Vector3.new(1.3, 0.04, 0.72), origin * CFrame.new(0, -0.08, 0), Color3.fromRGB(220, 190, 80), model, Enum.Material.Metal)
	elseif itemId == "SilkSlip" then
		dress(model, origin, Color3.fromRGB(232, 214, 206), Color3.fromRGB(196, 160, 150), 1.15, false)
	elseif itemId == "VelvetGown" then
		dress(model, origin, Color3.fromRGB(92, 18, 42), Color3.fromRGB(180, 40, 70), 1.55, true)
		piece("Train", Vector3.new(0.7, 0.12, 0.7), origin * CFrame.new(0, -1.55, 0.28), Color3.fromRGB(72, 12, 32), model, Enum.Material.Fabric)
	elseif itemId == "LouveMini" then
		dress(model, origin, Color3.fromRGB(92, 62, 38), Color3.fromRGB(196, 160, 96), 0.72, false)
		piece("Mono", Vector3.new(0.22, 0.22, 0.04), origin * CFrame.new(0, 0.38, -0.2), Color3.fromRGB(196, 160, 96), model)
	elseif itemId == "OroMidi" then
		dress(model, origin, Color3.fromRGB(28, 28, 32), Color3.fromRGB(20, 110, 60), 1.22, false)
		piece("Stripe", Vector3.new(1.2, 0.1, 0.44), origin * CFrame.new(0, -0.35, 0), Color3.fromRGB(160, 30, 40), model, Enum.Material.Fabric)
	elseif itemId == "SatinWrap" then
		dress(model, origin, Color3.fromRGB(180, 70, 90), Color3.fromRGB(220, 160, 120), 1.05, false)
		piece("Wrap", Vector3.new(0.18, 0.9, 0.08), origin * CFrame.new(0.12, 0.1, -0.22) * CFrame.Angles(0, 0, math.rad(18)), Color3.fromRGB(150, 50, 70), model, Enum.Material.Fabric)
		piece("Tie", Vector3.new(0.28, 0.12, 0.12), origin * CFrame.new(0.38, -0.08, -0.18), Color3.fromRGB(220, 160, 120), model, Enum.Material.Fabric)
	elseif itemId == "VelvetCocktail" then
		dress(model, origin, Color3.fromRGB(92, 18, 42), Color3.fromRGB(180, 40, 70), 0.95, true)
		piece("SleeveL", Vector3.new(0.22, 0.42, 0.22), origin * CFrame.new(-0.52, 0.42, 0), Color3.fromRGB(92, 18, 42), model, Enum.Material.Fabric)
		piece("SleeveR", Vector3.new(0.22, 0.42, 0.22), origin * CFrame.new(0.52, 0.42, 0), Color3.fromRGB(92, 18, 42), model, Enum.Material.Fabric)
	elseif itemId == "OroSequin" then
		dress(model, origin, Color3.fromRGB(28, 28, 32), Color3.fromRGB(220, 180, 80), 0.7, true)
		piece("SequinA", Vector3.new(1.05, 0.08, 0.08), origin * CFrame.new(0, -0.12, -0.22), Color3.fromRGB(220, 180, 80), model, Enum.Material.Metal)
		piece("SequinB", Vector3.new(1.1, 0.08, 0.08), origin * CFrame.new(0, -0.32, -0.22), Color3.fromRGB(20, 110, 60), model, Enum.Material.Fabric)
	elseif itemId == "SatinHalter" then
		dress(model, origin, Color3.fromRGB(180, 70, 90), Color3.fromRGB(220, 160, 120), 1.12, false)
		piece("Halter", Vector3.new(0.12, 0.42, 0.08), origin * CFrame.new(0, 0.98, 0), Color3.fromRGB(180, 70, 90), model, Enum.Material.Fabric)
		piece("NeckTie", Vector3.new(0.28, 0.1, 0.1), origin * CFrame.new(0, 1.16, 0.04), Color3.fromRGB(220, 160, 120), model, Enum.Material.Fabric)
	elseif itemId == "LouveBlazer" then
		dress(model, origin, Color3.fromRGB(92, 62, 38), Color3.fromRGB(196, 160, 96), 1.0, false)
		piece("LapelL", Vector3.new(0.22, 0.55, 0.08), origin * CFrame.new(-0.22, 0.42, -0.2) * CFrame.Angles(0, 0, math.rad(12)), Color3.fromRGB(70, 46, 28), model, Enum.Material.Fabric)
		piece("LapelR", Vector3.new(0.22, 0.55, 0.08), origin * CFrame.new(0.22, 0.42, -0.2) * CFrame.Angles(0, 0, math.rad(-12)), Color3.fromRGB(70, 46, 28), model, Enum.Material.Fabric)
		piece("ButtonA", Vector3.new(0.08, 0.08, 0.05), origin * CFrame.new(0, 0.28, -0.22), Color3.fromRGB(196, 160, 96), model, Enum.Material.Metal)
		piece("ButtonB", Vector3.new(0.08, 0.08, 0.05), origin * CFrame.new(0, 0.08, -0.22), Color3.fromRGB(196, 160, 96), model, Enum.Material.Metal)
	elseif itemId == "VelvetColumn" then
		dress(model, origin, Color3.fromRGB(72, 12, 32), Color3.fromRGB(180, 40, 70), 1.7, true)
		piece("Train", Vector3.new(0.85, 0.12, 0.9), origin * CFrame.new(0, -1.72, 0.32), Color3.fromRGB(52, 8, 24), model, Enum.Material.Fabric)
		piece("Slit", Vector3.new(0.08, 0.7, 0.08), origin * CFrame.new(0.28, -0.9, -0.2), Color3.fromRGB(40, 8, 18), model, Enum.Material.Fabric)
	elseif itemId == "SilkCami" then
		dress(model, origin, Color3.fromRGB(232, 214, 206), Color3.fromRGB(196, 160, 150), 0.88, false)
		piece("Lace", Vector3.new(0.7, 0.1, 0.08), origin * CFrame.new(0, 0.72, -0.2), Color3.fromRGB(250, 240, 236), model, Enum.Material.Fabric)
	elseif itemId == "VelvetWrapMidi" then
		dress(model, origin, Color3.fromRGB(92, 18, 42), Color3.fromRGB(180, 40, 70), 1.28, false)
		piece("Wrap", Vector3.new(0.2, 1.05, 0.08), origin * CFrame.new(0.14, -0.05, -0.22) * CFrame.Angles(0, 0, math.rad(16)), Color3.fromRGB(72, 12, 32), model, Enum.Material.Fabric)
		piece("Tie", Vector3.new(0.32, 0.12, 0.12), origin * CFrame.new(0.42, -0.18, -0.18), Color3.fromRGB(180, 40, 70), model, Enum.Material.Fabric)
		piece("SleeveL", Vector3.new(0.2, 0.48, 0.2), origin * CFrame.new(-0.52, 0.38, 0), Color3.fromRGB(92, 18, 42), model, Enum.Material.Fabric)
		piece("SleeveR", Vector3.new(0.2, 0.48, 0.2), origin * CFrame.new(0.52, 0.38, 0), Color3.fromRGB(92, 18, 42), model, Enum.Material.Fabric)
	elseif itemId == "OroOffShoulder" then
		dress(model, origin, Color3.fromRGB(28, 28, 32), Color3.fromRGB(220, 180, 80), 1.08, true)
		piece("OffL", Vector3.new(0.42, 0.16, 0.28), origin * CFrame.new(-0.48, 0.62, 0), Color3.fromRGB(28, 28, 32), model, Enum.Material.Fabric)
		piece("OffR", Vector3.new(0.42, 0.16, 0.28), origin * CFrame.new(0.48, 0.62, 0), Color3.fromRGB(28, 28, 32), model, Enum.Material.Fabric)
		piece("Band", Vector3.new(1.05, 0.1, 0.4), origin * CFrame.new(0, 0.58, 0), Color3.fromRGB(220, 180, 80), model, Enum.Material.Metal)
	elseif itemId == "SatinTea" then
		dress(model, origin, Color3.fromRGB(180, 70, 90), Color3.fromRGB(220, 160, 120), 1.18, false)
		piece("PuffL", Vector3.new(0.28, 0.28, 0.28), origin * CFrame.new(-0.52, 0.52, 0), Color3.fromRGB(180, 70, 90), model, Enum.Material.Fabric, Enum.PartType.Ball)
		piece("PuffR", Vector3.new(0.28, 0.28, 0.28), origin * CFrame.new(0.52, 0.52, 0), Color3.fromRGB(180, 70, 90), model, Enum.Material.Fabric, Enum.PartType.Ball)
		piece("Sash", Vector3.new(0.9, 0.1, 0.42), origin * CFrame.new(0, 0.02, 0), Color3.fromRGB(220, 160, 120), model, Enum.Material.Fabric)
	elseif itemId == "LouveShirt" then
		dress(model, origin, Color3.fromRGB(92, 62, 38), Color3.fromRGB(196, 160, 96), 1.2, false)
		piece("CollarL", Vector3.new(0.22, 0.16, 0.08), origin * CFrame.new(-0.16, 0.78, -0.18) * CFrame.Angles(0, 0, math.rad(18)), Color3.fromRGB(70, 46, 28), model, Enum.Material.Fabric)
		piece("CollarR", Vector3.new(0.22, 0.16, 0.08), origin * CFrame.new(0.16, 0.78, -0.18) * CFrame.Angles(0, 0, math.rad(-18)), Color3.fromRGB(70, 46, 28), model, Enum.Material.Fabric)
		piece("Placket", Vector3.new(0.08, 0.7, 0.05), origin * CFrame.new(0, 0.28, -0.2), Color3.fromRGB(196, 160, 96), model, Enum.Material.Fabric)
		piece("SleeveL", Vector3.new(0.22, 0.7, 0.22), origin * CFrame.new(-0.56, 0.22, 0), Color3.fromRGB(92, 62, 38), model, Enum.Material.Fabric)
		piece("SleeveR", Vector3.new(0.22, 0.7, 0.22), origin * CFrame.new(0.56, 0.22, 0), Color3.fromRGB(92, 62, 38), model, Enum.Material.Fabric)
	elseif itemId == "VelvetRuffle" then
		dress(model, origin, Color3.fromRGB(92, 18, 42), Color3.fromRGB(180, 40, 70), 0.78, true)
		piece("RuffleA", Vector3.new(1.28, 0.14, 0.5), origin * CFrame.new(0, -0.28, 0), Color3.fromRGB(120, 24, 52), model, Enum.Material.Fabric)
		piece("RuffleB", Vector3.new(1.38, 0.12, 0.54), origin * CFrame.new(0, -0.48, 0), Color3.fromRGB(72, 12, 32), model, Enum.Material.Fabric)
		piece("Bow", Vector3.new(0.28, 0.12, 0.1), origin * CFrame.new(0, 0.7, -0.2), Color3.fromRGB(220, 180, 80), model, Enum.Material.Fabric)
	elseif itemId == "OroMermaid" then
		dress(model, origin, Color3.fromRGB(28, 28, 32), Color3.fromRGB(20, 110, 60), 1.62, true)
		piece("Hip", Vector3.new(0.95, 0.42, 0.4), origin * CFrame.new(0, -0.55, 0), Color3.fromRGB(28, 28, 32), model, Enum.Material.Fabric)
		piece("Flare", Vector3.new(1.55, 0.55, 0.5), origin * CFrame.new(0, -1.35, 0), Color3.fromRGB(20, 22, 28), model, Enum.Material.Fabric)
		piece("Train", Vector3.new(0.9, 0.12, 1.0), origin * CFrame.new(0, -1.7, 0.38), Color3.fromRGB(16, 16, 20), model, Enum.Material.Fabric)
		piece("Stripe", Vector3.new(1.1, 0.08, 0.42), origin * CFrame.new(0, -0.2, 0), Color3.fromRGB(160, 30, 40), model, Enum.Material.Fabric)
	elseif itemId == "PlushBear" then
		plush(model, origin, Color3.fromRGB(168, 112, 64), Color3.fromRGB(214, 176, 120), false)
		piece("Bow", Vector3.new(0.28, 0.12, 0.1), origin * CFrame.new(0, 0.42, -0.34), Color3.fromRGB(180, 40, 60), model, Enum.Material.Fabric)
	elseif itemId == "PlushBunny" then
		plush(model, origin, Color3.fromRGB(236, 232, 228), Color3.fromRGB(250, 220, 224), true)
	elseif itemId == "BlockCastle" then
		piece("Keep", Vector3.new(0.7, 0.9, 0.7), origin * CFrame.new(0, 0.1, 0), Color3.fromRGB(70, 140, 210), model)
		piece("TowerL", Vector3.new(0.38, 1.15, 0.38), origin * CFrame.new(-0.55, 0.22, 0.1), Color3.fromRGB(220, 70, 70), model)
		piece("TowerR", Vector3.new(0.38, 1.15, 0.38), origin * CFrame.new(0.55, 0.22, 0.1), Color3.fromRGB(240, 190, 60), model)
		piece("Roof", Vector3.new(0.82, 0.22, 0.82), origin * CFrame.new(0, 0.66, 0), Color3.fromRGB(40, 90, 160), model)
		piece("Door", Vector3.new(0.22, 0.38, 0.08), origin * CFrame.new(0, -0.12, -0.36), Color3.fromRGB(90, 50, 30), model)
		piece("Flag", Vector3.new(0.08, 0.28, 0.18), origin * CFrame.new(0, 0.92, 0), Color3.fromRGB(220, 50, 60), model)
		piece("Base", Vector3.new(1.55, 0.16, 1.05), origin * CFrame.new(0, -0.48, 0), Color3.fromRGB(80, 180, 90), model)
	elseif itemId == "ToyRacer" then
		piece("Body", Vector3.new(1.45, 0.32, 0.7), origin, Color3.fromRGB(220, 50, 50), model, Enum.Material.SmoothPlastic)
		piece("Cabin", Vector3.new(0.62, 0.28, 0.58), origin * CFrame.new(-0.08, 0.28, 0), Color3.fromRGB(40, 40, 48), model, Enum.Material.Glass)
		piece("Nose", Vector3.new(0.28, 0.18, 0.62), origin * CFrame.new(-0.72, -0.02, 0), Color3.fromRGB(240, 80, 60), model)
		piece("Wing", Vector3.new(0.18, 0.08, 0.78), origin * CFrame.new(0.62, 0.18, 0), Color3.fromRGB(30, 30, 34), model)
		piece("WheelFL", Vector3.new(0.22, 0.28, 0.28), origin * CFrame.new(-0.42, -0.22, -0.38), Color3.fromRGB(24, 24, 28), model, Enum.Material.Rubber, Enum.PartType.Cylinder)
		piece("WheelFR", Vector3.new(0.22, 0.28, 0.28), origin * CFrame.new(-0.42, -0.22, 0.38), Color3.fromRGB(24, 24, 28), model, Enum.Material.Rubber, Enum.PartType.Cylinder)
		piece("WheelRL", Vector3.new(0.22, 0.28, 0.28), origin * CFrame.new(0.42, -0.22, -0.38), Color3.fromRGB(24, 24, 28), model, Enum.Material.Rubber, Enum.PartType.Cylinder)
		piece("WheelRR", Vector3.new(0.22, 0.28, 0.28), origin * CFrame.new(0.42, -0.22, 0.38), Color3.fromRGB(24, 24, 28), model, Enum.Material.Rubber, Enum.PartType.Cylinder)
		piece("Stripe", Vector3.new(1.2, 0.06, 0.12), origin * CFrame.new(0, 0.16, 0), Color3.fromRGB(250, 230, 80), model, Enum.Material.Neon)
	elseif itemId == "ActionHero" then
		piece("Torso", Vector3.new(0.55, 0.7, 0.32), origin * CFrame.new(0, 0.1, 0), Color3.fromRGB(40, 80, 180), model)
		piece("Head", Vector3.new(0.38, 0.38, 0.38), origin * CFrame.new(0, 0.62, 0), Color3.fromRGB(232, 190, 150), model)
		piece("Mask", Vector3.new(0.4, 0.14, 0.12), origin * CFrame.new(0, 0.64, -0.16), Color3.fromRGB(20, 20, 24), model)
		piece("ArmL", Vector3.new(0.18, 0.55, 0.18), origin * CFrame.new(-0.4, 0.12, 0), Color3.fromRGB(40, 80, 180), model)
		piece("ArmR", Vector3.new(0.18, 0.55, 0.18), origin * CFrame.new(0.4, 0.12, 0), Color3.fromRGB(40, 80, 180), model)
		piece("LegL", Vector3.new(0.2, 0.55, 0.22), origin * CFrame.new(-0.14, -0.5, 0), Color3.fromRGB(30, 30, 40), model)
		piece("LegR", Vector3.new(0.2, 0.55, 0.22), origin * CFrame.new(0.14, -0.5, 0), Color3.fromRGB(30, 30, 40), model)
		piece("Cape", Vector3.new(0.62, 0.85, 0.08), origin * CFrame.new(0, 0.05, 0.22), Color3.fromRGB(180, 30, 40), model, Enum.Material.Fabric)
		piece("Belt", Vector3.new(0.58, 0.1, 0.34), origin * CFrame.new(0, -0.22, 0), Color3.fromRGB(220, 180, 60), model, Enum.Material.Metal)
	elseif itemId == "PuzzleCube" then
		local cols = {
			Color3.fromRGB(220, 50, 50),
			Color3.fromRGB(50, 180, 80),
			Color3.fromRGB(50, 90, 210),
			Color3.fromRGB(240, 210, 50),
			Color3.fromRGB(240, 240, 245),
			Color3.fromRGB(240, 140, 40),
		}
		local n = 0
		for x = -1, 1 do
			for y = -1, 1 do
				for z = -1, 1 do
					n += 1
					piece("Cube" .. n, Vector3.new(0.32, 0.32, 0.32), origin * CFrame.new(x * 0.34, y * 0.34, z * 0.34), cols[((n - 1) % #cols) + 1], model)
				end
			end
		end
	elseif itemId == "MiniRobot" then
		piece("Body", Vector3.new(0.7, 0.7, 0.5), origin * CFrame.new(0, -0.05, 0), Color3.fromRGB(180, 190, 200), model, Enum.Material.Metal)
		piece("Head", Vector3.new(0.55, 0.42, 0.42), origin * CFrame.new(0, 0.52, 0), Color3.fromRGB(210, 216, 224), model, Enum.Material.Metal)
		piece("EyeL", Vector3.new(0.12, 0.12, 0.06), origin * CFrame.new(-0.12, 0.54, -0.22), Color3.fromRGB(70, 220, 255), model, Enum.Material.Neon)
		piece("EyeR", Vector3.new(0.12, 0.12, 0.06), origin * CFrame.new(0.12, 0.54, -0.22), Color3.fromRGB(70, 220, 255), model, Enum.Material.Neon)
		piece("Antenna", Vector3.new(0.06, 0.28, 0.06), origin * CFrame.new(0, 0.84, 0), Color3.fromRGB(80, 84, 92), model, Enum.Material.Metal)
		piece("Tip", Vector3.new(0.12, 0.12, 0.12), origin * CFrame.new(0, 1.02, 0), glow, model, Enum.Material.Neon, Enum.PartType.Ball)
		piece("ArmL", Vector3.new(0.16, 0.5, 0.16), origin * CFrame.new(-0.48, -0.02, 0), Color3.fromRGB(150, 158, 168), model, Enum.Material.Metal)
		piece("ArmR", Vector3.new(0.16, 0.5, 0.16), origin * CFrame.new(0.48, -0.02, 0), Color3.fromRGB(150, 158, 168), model, Enum.Material.Metal)
		piece("LegL", Vector3.new(0.18, 0.32, 0.22), origin * CFrame.new(-0.18, -0.52, 0), Color3.fromRGB(90, 96, 108), model, Enum.Material.Metal)
		piece("LegR", Vector3.new(0.18, 0.32, 0.22), origin * CFrame.new(0.18, -0.52, 0), Color3.fromRGB(90, 96, 108), model, Enum.Material.Metal)
		piece("Panel", Vector3.new(0.32, 0.22, 0.06), origin * CFrame.new(0, -0.02, -0.26), Color3.fromRGB(40, 50, 70), model)
	elseif itemId == "DollSet" then
		piece("Box", Vector3.new(1.15, 1.45, 0.38), origin, Color3.fromRGB(240, 170, 190), model)
		piece("Window", Vector3.new(0.85, 1.05, 0.06), origin * CFrame.new(0, 0.05, -0.18), Color3.fromRGB(220, 236, 246), model, Enum.Material.Glass)
		piece("DollHead", Vector3.new(0.28, 0.28, 0.22), origin * CFrame.new(0, 0.38, -0.08), Color3.fromRGB(236, 196, 160), model)
		piece("DollHair", Vector3.new(0.34, 0.22, 0.24), origin * CFrame.new(0, 0.5, -0.04), Color3.fromRGB(90, 50, 30), model, Enum.Material.Fabric)
		piece("DollBody", Vector3.new(0.32, 0.5, 0.18), origin * CFrame.new(0, 0.02, -0.08), Color3.fromRGB(220, 80, 120), model, Enum.Material.Fabric)
		piece("DollLegL", Vector3.new(0.1, 0.32, 0.1), origin * CFrame.new(-0.08, -0.38, -0.08), Color3.fromRGB(236, 196, 160), model)
		piece("DollLegR", Vector3.new(0.1, 0.32, 0.1), origin * CFrame.new(0.08, -0.38, -0.08), Color3.fromRGB(236, 196, 160), model)
		piece("Bow", Vector3.new(0.22, 0.1, 0.08), origin * CFrame.new(0.28, 0.62, -0.16), Color3.fromRGB(180, 40, 80), model)
	elseif itemId == "PlushDino" then
		plush(model, origin, Color3.fromRGB(70, 140, 80), Color3.fromRGB(180, 210, 120), false)
		piece("SpikeA", Vector3.new(0.12, 0.22, 0.12), origin * CFrame.new(0, 1.12, 0.08), Color3.fromRGB(50, 110, 60), model, Enum.Material.Fabric)
		piece("SpikeB", Vector3.new(0.12, 0.2, 0.12), origin * CFrame.new(0, 0.42, 0.32), Color3.fromRGB(50, 110, 60), model, Enum.Material.Fabric)
		piece("Tail", Vector3.new(0.22, 0.22, 0.7), origin * CFrame.new(0, -0.2, 0.55), Color3.fromRGB(70, 140, 80), model, Enum.Material.Fabric)
	elseif itemId == "PlushCat" then
		plush(model, origin, Color3.fromRGB(232, 176, 140), Color3.fromRGB(250, 226, 206), false)
		piece("EarL", Vector3.new(0.18, 0.28, 0.1), origin * CFrame.new(-0.24, 1.18, 0.02), Color3.fromRGB(232, 176, 140), model, Enum.Material.Fabric)
		piece("EarR", Vector3.new(0.18, 0.28, 0.1), origin * CFrame.new(0.24, 1.18, 0.02), Color3.fromRGB(232, 176, 140), model, Enum.Material.Fabric)
		piece("WhiskL", Vector3.new(0.28, 0.03, 0.03), origin * CFrame.new(-0.28, 0.58, -0.4), Color3.fromRGB(40, 28, 28), model)
		piece("WhiskR", Vector3.new(0.28, 0.03, 0.03), origin * CFrame.new(0.28, 0.58, -0.4), Color3.fromRGB(40, 28, 28), model)
		piece("Tail", Vector3.new(0.14, 0.14, 0.7), origin * CFrame.new(0.28, -0.1, 0.5) * CFrame.Angles(math.rad(20), 0, 0), Color3.fromRGB(232, 176, 140), model, Enum.Material.Fabric)
	elseif itemId == "ToyBlocks" then
		piece("Tub", Vector3.new(1.25, 0.7, 0.95), origin * CFrame.new(0, -0.2, 0), Color3.fromRGB(70, 150, 210), model, Enum.Material.SmoothPlastic)
		piece("Lid", Vector3.new(1.28, 0.1, 0.98), origin * CFrame.new(0, 0.2, 0), Color3.fromRGB(50, 120, 180), model)
		piece("BlockA", Vector3.new(0.32, 0.32, 0.32), origin * CFrame.new(-0.28, 0.42, 0.1), Color3.fromRGB(220, 50, 50), model)
		piece("BlockB", Vector3.new(0.32, 0.32, 0.32), origin * CFrame.new(0.08, 0.42, -0.12), Color3.fromRGB(240, 200, 50), model)
		piece("BlockC", Vector3.new(0.32, 0.32, 0.32), origin * CFrame.new(0.32, 0.42, 0.16), Color3.fromRGB(50, 180, 80), model)
		piece("BlockD", Vector3.new(0.28, 0.28, 0.28), origin * CFrame.new(-0.05, 0.7, 0.08), Color3.fromRGB(80, 90, 210), model)
	elseif itemId == "BoardQuest" then
		local box = piece("Box", Vector3.new(1.45, 0.28, 1.15), origin, Color3.fromRGB(40, 70, 120), model)
		piece("LidArt", Vector3.new(1.3, 0.04, 1.0), origin * CFrame.new(0, 0.16, 0), Color3.fromRGB(220, 180, 70), model)
		piece("PawnA", Vector3.new(0.14, 0.28, 0.14), origin * CFrame.new(-0.3, 0.32, 0.1), Color3.fromRGB(220, 50, 50), model)
		piece("PawnB", Vector3.new(0.14, 0.28, 0.14), origin * CFrame.new(0.2, 0.32, -0.15), Color3.fromRGB(50, 90, 210), model)
		piece("Dice", Vector3.new(0.22, 0.22, 0.22), origin * CFrame.new(0.4, 0.28, 0.28), Color3.fromRGB(240, 240, 245), model)
		brandFace(box, "QUEST", Color3.fromRGB(255, 230, 140))
	elseif itemId == "MiniDrone" then
		piece("Body", Vector3.new(0.55, 0.18, 0.55), origin, Color3.fromRGB(40, 44, 52), model, Enum.Material.Metal)
		piece("ArmFL", Vector3.new(0.7, 0.06, 0.08), origin * CFrame.new(-0.28, 0.04, -0.28) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(70, 74, 84), model, Enum.Material.Metal)
		piece("ArmFR", Vector3.new(0.7, 0.06, 0.08), origin * CFrame.new(0.28, 0.04, -0.28) * CFrame.Angles(0, math.rad(-45), 0), Color3.fromRGB(70, 74, 84), model, Enum.Material.Metal)
		piece("ArmBL", Vector3.new(0.7, 0.06, 0.08), origin * CFrame.new(-0.28, 0.04, 0.28) * CFrame.Angles(0, math.rad(-45), 0), Color3.fromRGB(70, 74, 84), model, Enum.Material.Metal)
		piece("ArmBR", Vector3.new(0.7, 0.06, 0.08), origin * CFrame.new(0.28, 0.04, 0.28) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(70, 74, 84), model, Enum.Material.Metal)
		piece("RotorFL", Vector3.new(0.42, 0.03, 0.08), origin * CFrame.new(-0.48, 0.12, -0.48), Color3.fromRGB(200, 200, 210), model)
		piece("RotorFR", Vector3.new(0.42, 0.03, 0.08), origin * CFrame.new(0.48, 0.12, -0.48), Color3.fromRGB(200, 200, 210), model)
		piece("RotorBL", Vector3.new(0.42, 0.03, 0.08), origin * CFrame.new(-0.48, 0.12, 0.48), Color3.fromRGB(200, 200, 210), model)
		piece("RotorBR", Vector3.new(0.42, 0.03, 0.08), origin * CFrame.new(0.48, 0.12, 0.48), Color3.fromRGB(200, 200, 210), model)
		piece("Cam", Vector3.new(0.12, 0.1, 0.12), origin * CFrame.new(0, -0.12, -0.18), Color3.fromRGB(20, 20, 24), model)
		piece("Led", Vector3.new(0.08, 0.06, 0.08), origin * CFrame.new(0, 0.12, 0), glow, model, Enum.Material.Neon)
	elseif itemId == "YoGlow" then
		piece("HalfL", Vector3.new(0.18, 0.7, 0.7), origin * CFrame.new(-0.12, 0, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 180, 220), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("HalfR", Vector3.new(0.18, 0.7, 0.7), origin * CFrame.new(0.12, 0, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 90, 120), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("Axle", Vector3.new(0.28, 0.1, 0.1), origin * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 240, 245), model, Enum.Material.Metal, Enum.PartType.Cylinder)
		piece("String", Vector3.new(0.04, 0.7, 0.04), origin * CFrame.new(0, 0.5, 0), Color3.fromRGB(240, 240, 245), model)
		piece("Glow", Vector3.new(0.08, 0.5, 0.5), origin * CFrame.Angles(0, 0, math.rad(90)), glow, model, Enum.Material.Neon, Enum.PartType.Cylinder)
	elseif itemId == "PlushUnicorn" then
		plush(model, origin, Color3.fromRGB(236, 220, 240), Color3.fromRGB(250, 236, 246), false)
		piece("Horn", Vector3.new(0.1, 0.42, 0.1), origin * CFrame.new(0, 1.28, -0.08), Color3.fromRGB(240, 210, 90), model, Enum.Material.SmoothPlastic)
		piece("Mane", Vector3.new(0.18, 0.55, 0.42), origin * CFrame.new(0, 0.95, 0.28), Color3.fromRGB(180, 90, 200), model, Enum.Material.Fabric)
		piece("Tail", Vector3.new(0.16, 0.16, 0.62), origin * CFrame.new(0, -0.12, 0.52), Color3.fromRGB(180, 90, 200), model, Enum.Material.Fabric)
		piece("Star", Vector3.new(0.16, 0.16, 0.05), origin * CFrame.new(0.28, 0.05, -0.34), Color3.fromRGB(240, 210, 90), model, Enum.Material.Neon)
	elseif itemId == "ToySkate" then
		piece("Deck", Vector3.new(1.45, 0.12, 0.48), origin, Color3.fromRGB(40, 40, 48), model, Enum.Material.SmoothPlastic)
		piece("Grip", Vector3.new(1.38, 0.04, 0.42), origin * CFrame.new(0, 0.08, 0), Color3.fromRGB(220, 50, 50), model, Enum.Material.Fabric)
		piece("Nose", Vector3.new(0.28, 0.1, 0.42), origin * CFrame.new(-0.72, 0.08, 0) * CFrame.Angles(0, 0, math.rad(18)), Color3.fromRGB(40, 40, 48), model)
		piece("Tail", Vector3.new(0.28, 0.1, 0.42), origin * CFrame.new(0.72, 0.08, 0) * CFrame.Angles(0, 0, math.rad(-18)), Color3.fromRGB(40, 40, 48), model)
		piece("TruckF", Vector3.new(0.12, 0.12, 0.5), origin * CFrame.new(-0.38, -0.12, 0), Color3.fromRGB(180, 180, 186), model, Enum.Material.Metal)
		piece("TruckB", Vector3.new(0.12, 0.12, 0.5), origin * CFrame.new(0.38, -0.12, 0), Color3.fromRGB(180, 180, 186), model, Enum.Material.Metal)
		piece("WheelFL", Vector3.new(0.16, 0.22, 0.22), origin * CFrame.new(-0.38, -0.24, -0.28), Color3.fromRGB(240, 210, 70), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("WheelFR", Vector3.new(0.16, 0.22, 0.22), origin * CFrame.new(-0.38, -0.24, 0.28), Color3.fromRGB(240, 210, 70), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("WheelBL", Vector3.new(0.16, 0.22, 0.22), origin * CFrame.new(0.38, -0.24, -0.28), Color3.fromRGB(240, 210, 70), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		piece("WheelBR", Vector3.new(0.16, 0.22, 0.22), origin * CFrame.new(0.38, -0.24, 0.28), Color3.fromRGB(240, 210, 70), model, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	elseif itemId == "DollHouse" then
		piece("Base", Vector3.new(1.55, 0.12, 1.15), origin * CFrame.new(0, -0.55, 0), Color3.fromRGB(180, 120, 70), model, Enum.Material.Wood)
		piece("Wall", Vector3.new(1.45, 1.15, 0.12), origin * CFrame.new(0, 0.05, 0.48), Color3.fromRGB(240, 170, 190), model)
		piece("SideL", Vector3.new(0.12, 1.15, 1.05), origin * CFrame.new(-0.68, 0.05, 0), Color3.fromRGB(230, 150, 175), model)
		piece("SideR", Vector3.new(0.12, 1.15, 1.05), origin * CFrame.new(0.68, 0.05, 0), Color3.fromRGB(230, 150, 175), model)
		piece("Roof", Vector3.new(1.65, 0.18, 1.25), origin * CFrame.new(0, 0.72, 0), Color3.fromRGB(180, 50, 70), model)
		piece("Door", Vector3.new(0.28, 0.48, 0.06), origin * CFrame.new(0, -0.22, -0.52), Color3.fromRGB(120, 70, 40), model)
		piece("WinL", Vector3.new(0.28, 0.28, 0.05), origin * CFrame.new(-0.38, 0.18, -0.52), Color3.fromRGB(180, 220, 240), model, Enum.Material.Glass)
		piece("WinR", Vector3.new(0.28, 0.28, 0.05), origin * CFrame.new(0.38, 0.18, -0.52), Color3.fromRGB(180, 220, 240), model, Enum.Material.Glass)
		piece("Chimney", Vector3.new(0.18, 0.32, 0.18), origin * CFrame.new(0.42, 0.92, 0.2), Color3.fromRGB(90, 50, 40), model)
	elseif itemId == "SlimeTub" then
		piece("Tub", Vector3.new(0.85, 0.7, 0.85), origin * CFrame.new(0, -0.12, 0), Color3.fromRGB(70, 200, 120), model, Enum.Material.Glass)
		piece("Slime", Vector3.new(0.7, 0.42, 0.7), origin * CFrame.new(0, -0.18, 0), Color3.fromRGB(90, 230, 110), model, Enum.Material.Neon)
		piece("Lid", Vector3.new(0.9, 0.12, 0.9), origin * CFrame.new(0, 0.28, 0), Color3.fromRGB(40, 140, 80), model)
		piece("Drip", Vector3.new(0.12, 0.28, 0.12), origin * CFrame.new(0.28, 0.08, -0.28), Color3.fromRGB(90, 230, 110), model, Enum.Material.Neon)
		piece("Label", Vector3.new(0.5, 0.22, 0.04), origin * CFrame.new(0, -0.05, -0.44), Color3.fromRGB(240, 250, 230), model)
	elseif itemId == "RobotDog" then
		piece("Body", Vector3.new(0.85, 0.42, 0.42), origin * CFrame.new(0, 0.05, 0), Color3.fromRGB(180, 190, 200), model, Enum.Material.Metal)
		piece("Head", Vector3.new(0.38, 0.32, 0.36), origin * CFrame.new(-0.52, 0.22, 0), Color3.fromRGB(210, 216, 224), model, Enum.Material.Metal)
		piece("Snout", Vector3.new(0.22, 0.16, 0.2), origin * CFrame.new(-0.74, 0.14, 0), Color3.fromRGB(150, 158, 168), model, Enum.Material.Metal)
		piece("EyeL", Vector3.new(0.08, 0.08, 0.05), origin * CFrame.new(-0.58, 0.28, -0.16), Color3.fromRGB(70, 220, 255), model, Enum.Material.Neon)
		piece("EyeR", Vector3.new(0.08, 0.08, 0.05), origin * CFrame.new(-0.58, 0.28, 0.16), Color3.fromRGB(70, 220, 255), model, Enum.Material.Neon)
		piece("EarL", Vector3.new(0.08, 0.22, 0.1), origin * CFrame.new(-0.48, 0.46, -0.12), Color3.fromRGB(90, 96, 108), model, Enum.Material.Metal)
		piece("EarR", Vector3.new(0.08, 0.22, 0.1), origin * CFrame.new(-0.48, 0.46, 0.12), Color3.fromRGB(90, 96, 108), model, Enum.Material.Metal)
		piece("LegFL", Vector3.new(0.12, 0.38, 0.12), origin * CFrame.new(-0.28, -0.28, -0.14), Color3.fromRGB(90, 96, 108), model, Enum.Material.Metal)
		piece("LegFR", Vector3.new(0.12, 0.38, 0.12), origin * CFrame.new(-0.28, -0.28, 0.14), Color3.fromRGB(90, 96, 108), model, Enum.Material.Metal)
		piece("LegBL", Vector3.new(0.12, 0.38, 0.12), origin * CFrame.new(0.28, -0.28, -0.14), Color3.fromRGB(90, 96, 108), model, Enum.Material.Metal)
		piece("LegBR", Vector3.new(0.12, 0.38, 0.12), origin * CFrame.new(0.28, -0.28, 0.14), Color3.fromRGB(90, 96, 108), model, Enum.Material.Metal)
		piece("Tail", Vector3.new(0.08, 0.08, 0.38), origin * CFrame.new(0.52, 0.18, 0) * CFrame.Angles(math.rad(-25), 0, 0), Color3.fromRGB(150, 158, 168), model, Enum.Material.Metal)
		piece("Panel", Vector3.new(0.28, 0.16, 0.05), origin * CFrame.new(0.05, 0.08, -0.22), glow, model, Enum.Material.Neon)
	elseif itemId == "PlushFox" then
		plush(model, origin, Color3.fromRGB(210, 110, 48), Color3.fromRGB(240, 220, 190), false)
		piece("EarL", Vector3.new(0.16, 0.32, 0.1), origin * CFrame.new(-0.24, 1.22, 0.02), Color3.fromRGB(210, 110, 48), model, Enum.Material.Fabric)
		piece("EarR", Vector3.new(0.16, 0.32, 0.1), origin * CFrame.new(0.24, 1.22, 0.02), Color3.fromRGB(210, 110, 48), model, Enum.Material.Fabric)
		piece("InnerL", Vector3.new(0.08, 0.2, 0.05), origin * CFrame.new(-0.24, 1.2, -0.04), Color3.fromRGB(240, 220, 190), model, Enum.Material.Fabric)
		piece("InnerR", Vector3.new(0.08, 0.2, 0.05), origin * CFrame.new(0.24, 1.2, -0.04), Color3.fromRGB(240, 220, 190), model, Enum.Material.Fabric)
		piece("Tail", Vector3.new(0.22, 0.22, 0.85), origin * CFrame.new(0.18, -0.08, 0.58) * CFrame.Angles(math.rad(18), 0, 0), Color3.fromRGB(210, 110, 48), model, Enum.Material.Fabric)
		piece("TailTip", Vector3.new(0.18, 0.18, 0.22), origin * CFrame.new(0.18, 0.12, 0.98), Color3.fromRGB(240, 220, 190), model, Enum.Material.Fabric)
	elseif itemId == "PufferCoat" then
		jacket(model, origin, Color3.fromRGB(40, 70, 120), Enum.Material.Fabric, Color3.fromRGB(30, 50, 90), true)
		piece("Baffle1", Vector3.new(1.15, 0.08, 0.48), origin * CFrame.new(0, 0.3, 0), Color3.fromRGB(30, 55, 100), model, Enum.Material.Fabric)
		piece("Baffle2", Vector3.new(1.15, 0.08, 0.48), origin * CFrame.new(0, 0, 0), Color3.fromRGB(30, 55, 100), model, Enum.Material.Fabric)
		piece("Baffle3", Vector3.new(1.15, 0.08, 0.48), origin * CFrame.new(0, -0.3, 0), Color3.fromRGB(30, 55, 100), model, Enum.Material.Fabric)
	else
		jacket(model, origin, Color3.fromRGB(48, 32, 28), Enum.Material.Leather, Color3.fromRGB(30, 20, 18), false)
	end
end

function ItemFactory.build(itemId: string, rarity: string, uid: string, cframe: CFrame): Model
	local model = Instance.new("Model")
	model.Name = Items.displayName(itemId)
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.4, 0.4, 0.4)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.Massless = true
	root.CFrame = cframe
	root.Parent = model
	model.PrimaryPart = root
	if not attachMesh(model, root, itemId) then
		buildShape(model, root, itemId, rarity)
		weldAll(model, root)
	end
	if rarity == "Rare" or rarity == "Hot" or rarity == "Night" then
		billboard(root, Items.displayName(itemId), rarity)
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StealPrompt"
	prompt.ActionText = "STEAL"
	prompt.ObjectText = Items.displayName(itemId) .. "  ·  " .. string.upper(rarity)
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Parent = root

	local hit = Instance.new("Part")
	hit.Name = "StealHitbox"
	hit.Size = Vector3.new(3.2, 3.2, 3.2)
	hit.Transparency = 1
	hit.Anchored = true
	hit.CanCollide = false
	hit.Massless = true
	hit.CFrame = cframe
	hit.Parent = model
	local hw = Instance.new("WeldConstraint")
	hw.Part0 = root
	hw.Part1 = hit
	hw.Parent = root

	local highlight = Instance.new("Highlight")
	highlight.Name = "RarityGlow"
	local loud = rarity == "Rare" or rarity == "Hot" or rarity == "Night"
	highlight.FillTransparency = if loud then 0.82 else 1
	highlight.OutlineTransparency = if loud then 0.25 else 1
	highlight.FillColor = Theme.rarityColor(rarity)
	highlight.OutlineColor = Theme.rarityGlow[rarity] or Theme.rarityColor(rarity)
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model

	model:SetAttribute("ItemId", itemId)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("Uid", uid)
	model:SetAttribute("State", "Shelf")
	model.Parent = workspace:FindFirstChild("HotLotWorld") and workspace.HotLotWorld:FindFirstChild("Loot") or workspace
	pcall(function()
		model:ScaleTo(1.38)
	end)
	return model
end

function ItemFactory.placeDisplay(itemId: string, cframe: CFrame, parent: Instance, spanMul: number?): boolean
	if not Items.def(itemId) then
		return false
	end
	local model = Instance.new("Model")
	model.Name = "Display_" .. itemId
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.Massless = true
	root.CFrame = cframe
	root.Parent = model
	model.PrimaryPart = root
	buildShape(model, root, itemId, "Lot")
	weldAll(model, root)
	model.Parent = parent
	pcall(function()
		model:ScaleTo((spanMul or 1) * 1.22)
	end)
	return true
end

function ItemFactory.setAnchored(model: Model, anchored: boolean)
	for _, inst in model:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = anchored
			inst.CanCollide = false
			inst.Massless = true
		end
	end
end

function ItemFactory.clearCarry(model: Model)
	local root = model.PrimaryPart
	if not root then
		return
	end
	for _, inst in root:GetChildren() do
		if inst:IsA("WeldConstraint") and inst.Name == "CarryWeld" then
			inst:Destroy()
		end
	end
end

function ItemFactory.attachTo(model: Model, character: Model)
	local root = model.PrimaryPart
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not (root and hrp and hrp:IsA("BasePart")) then
		return
	end
	ItemFactory.clearCarry(model)
	ItemFactory.setAnchored(model, false)
	root.CFrame = hrp.CFrame * CFrame.new(0, 0.4, -2.1)
	local weld = Instance.new("WeldConstraint")
	weld.Name = "CarryWeld"
	hideTagFrom(root, Players:GetPlayerFromCharacter(character))
	weld.Part0 = hrp
	weld.Part1 = root
	weld.Parent = root
	local prompt = root:FindFirstChild("StealPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = false
	end
end

function ItemFactory.place(model: Model, cframe: CFrame)
	ItemFactory.clearCarry(model)
	ItemFactory.setAnchored(model, true)
	model:PivotTo(cframe)
	if model.PrimaryPart then
		hideTagFrom(model.PrimaryPart, nil)
	end
	local prompt = model:FindFirstChild("StealPrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = true
	end
end

return ItemFactory
