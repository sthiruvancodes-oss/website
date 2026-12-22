--!strict

-- Player houses: a permanent lot (pads, door, spawn) plus a shell that is rebuilt per tier.
-- House space: -Z faces the mall, floor top is y = 1, interior is x +-18.8 and z +-16.8.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Theme = require(ReplicatedStorage.Shared.Theme)
local ItemFactory = require(script.Parent.ItemFactory)

local Houses = {}

export type Slot = {
	index: number,
	cframe: CFrame,
	item: Model?,
}

type Case = {
	title: TextLabel,
	info: TextLabel,
	glow: BasePart,
	light: SpotLight,
}

export type House = {
	index: number,
	origin: CFrame,
	spawn: CFrame,
	pad: BasePart,
	keepPad: BasePart,
	door: BasePart,
	doorLight: BasePart,
	doorState: string,
	slots: { Slot },
	ownerUserId: number,
	folder: Folder,
	tier: number,
	shell: Folder?,
	cases: { Case },
	signText: TextLabel?,
	screenText: TextLabel?,
	closet: Folder?,
	closetKey: string,
}

type Kept = { itemId: string, rarity: string, uid: string }

type Look = {
	wall: Color3,
	wallMat: Enum.Material,
	inner: Color3,
	floor: Color3,
	floorMat: Enum.Material,
	trim: Color3,
	trimMat: Enum.Material,
	roof: Color3,
	accent: Color3,
	base: Color3,
	baseMat: Enum.Material,
	rug: Color3,
	windowW: number,
	sill: number,
}

local rgb = Color3.fromRGB
local M = Enum.Material

local LOOKS: { Look } = {
	{
		wall = rgb(150, 88, 70), wallMat = M.Brick, inner = rgb(226, 214, 196),
		floor = rgb(150, 108, 74), floorMat = M.WoodPlanks, trim = rgb(236, 228, 214), trimMat = M.Wood,
		roof = rgb(66, 56, 58), accent = rgb(255, 170, 90), base = rgb(112, 76, 50), baseMat = M.Wood,
		rug = rgb(150, 66, 58), windowW = 7, sill = 5,
	},
	{
		wall = rgb(232, 230, 226), wallMat = M.Concrete, inner = rgb(238, 236, 232),
		floor = rgb(190, 156, 116), floorMat = M.WoodPlanks, trim = rgb(34, 36, 40), trimMat = M.Metal,
		roof = rgb(44, 46, 52), accent = rgb(255, 208, 140), base = rgb(48, 50, 56), baseMat = M.SmoothPlastic,
		rug = rgb(84, 96, 112), windowW = 9, sill = 3,
	},
	{
		wall = rgb(58, 62, 72), wallMat = M.Slate, inner = rgb(214, 220, 228),
		floor = rgb(206, 208, 212), floorMat = M.Marble, trim = rgb(206, 212, 220), trimMat = M.Metal,
		roof = rgb(30, 32, 38), accent = rgb(90, 200, 255), base = rgb(34, 38, 48), baseMat = M.Marble,
		rug = rgb(40, 78, 116), windowW = 12, sill = 1.6,
	},
	{
		wall = rgb(240, 234, 222), wallMat = M.Marble, inner = rgb(244, 236, 222),
		floor = rgb(236, 226, 206), floorMat = M.Marble, trim = rgb(222, 176, 72), trimMat = M.Metal,
		roof = rgb(70, 48, 40), accent = rgb(255, 206, 96), base = rgb(92, 30, 40), baseMat = M.Marble,
		rug = rgb(136, 28, 44), windowW = 8, sill = 3,
	},
}

type Opts = { transparency: number?, ghost: boolean?, shape: Enum.PartType?, wedge: boolean? }

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, opts: Opts?): BasePart
	local p: BasePart
	if opts and opts.wedge then
		p = Instance.new("WedgePart")
	else
		local block = Instance.new("Part")
		block.TopSurface = Enum.SurfaceType.Smooth
		block.BottomSurface = Enum.SurfaceType.Smooth
		if opts and opts.shape then
			block.Shape = opts.shape
		end
		p = block
	end
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.Anchored = true
	if opts then
		p.Transparency = opts.transparency or 0
		if opts.ghost then
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.CastShadow = false
		end
	end
	p.Parent = parent
	return p
end

local GHOST: Opts = { ghost = true }

local function pillar(parent: Instance, name: string, cf: CFrame, height: number, diameter: number, color: Color3, material: Enum.Material?)
	return part(parent, name, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color, material, {
		shape = Enum.PartType.Cylinder,
	})
end

local function pointLight(parent: Instance, color: Color3, brightness: number, range: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Parent = parent
end

local function board(adornee: BasePart, canvas: Vector2, distance: number): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = canvas
	g.LightInfluence = 0.1
	g.MaxDistance = distance
	g.Parent = adornee
	return g
end

local function line(parent: Instance, text: string, font: Enum.Font, size: number, color: Color3, y: number, height: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.new(0, 12, 0, y)
	t.Size = UDim2.new(1, -24, 0, height)
	t.Font = font
	t.TextSize = size
	t.TextColor3 = color
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Text = text
	t.Parent = parent
	return t
end

-- Back row first, then pairs down the side walls, so every tier's layout is symmetric.
local CASE_CF: { CFrame } = {
	CFrame.new(-7, 1, 14.6),
	CFrame.new(0, 1, 14.6),
	CFrame.new(7, 1, 14.6),
	CFrame.new(-14, 1, 14.6),
	CFrame.new(14, 1, 14.6),
	CFrame.new(-16.7, 1, 7) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(16.7, 1, 7) * CFrame.Angles(0, math.rad(90), 0),
	CFrame.new(-16.7, 1, 1) * CFrame.Angles(0, math.rad(-90), 0),
	CFrame.new(16.7, 1, 1) * CFrame.Angles(0, math.rad(90), 0),
}
local CUSHION_TOP = 2.96

local function buildCase(parent: Instance, cf: CFrame, look: Look): Case
	part(parent, "CasePlinth", Vector3.new(4.4, 0.4, 3.8), cf * CFrame.new(0, 0.2, 0), look.trim, look.trimMat)
	part(parent, "CaseBase", Vector3.new(4, 2.2, 3.4), cf * CFrame.new(0, 1.5, 0), look.base, look.baseMat)
	part(parent, "CaseDeck", Vector3.new(4.2, 0.2, 3.6), cf * CFrame.new(0, 2.7, 0), look.trim, look.trimMat)
	part(parent, "CaseCushion", Vector3.new(3.2, 0.16, 2.6), cf * CFrame.new(0, 2.88, 0), rgb(28, 24, 34), M.Fabric, GHOST)
	-- SmoothPlastic rather than Glass: Glass hides the rarity outline of the item behind it.
	local pane: Opts = { transparency = 0.88 }
	local tint = rgb(214, 236, 248)
	part(parent, "CaseGlassF", Vector3.new(4, 3.6, 0.08), cf * CFrame.new(0, 4.6, -1.66), tint, nil, pane)
	part(parent, "CaseGlassB", Vector3.new(4, 3.6, 0.08), cf * CFrame.new(0, 4.6, 1.66), tint, nil, pane)
	part(parent, "CaseGlassL", Vector3.new(0.08, 3.6, 3.3), cf * CFrame.new(-1.96, 4.6, 0), tint, nil, pane)
	part(parent, "CaseGlassR", Vector3.new(0.08, 3.6, 3.3), cf * CFrame.new(1.96, 4.6, 0), tint, nil, pane)
	for _, x in { -1.96, 1.96 } do
		for _, z in { -1.66, 1.66 } do
			part(parent, "CasePost", Vector3.new(0.14, 3.6, 0.14), cf * CFrame.new(x, 4.6, z), look.trim, look.trimMat, GHOST)
		end
	end
	part(parent, "CaseLid", Vector3.new(4.2, 0.3, 3.6), cf * CFrame.new(0, 6.55, 0), look.trim, look.trimMat)
	local lamp = part(parent, "CaseLamp", Vector3.new(3, 0.06, 0.5), cf * CFrame.new(0, 6.37, 0), rgb(255, 246, 228), M.Neon, GHOST)
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 80
	spot.Range = 7
	spot.Brightness = 1.6
	spot.Color = rgb(255, 242, 220)
	spot.Parent = lamp
	local glow = part(parent, "CaseGlow", Vector3.new(3.7, 0.08, 0.06), cf * CFrame.new(0, 2.44, -1.73), look.accent, M.Neon, GHOST)

	local plate = part(parent, "CasePlate", Vector3.new(3, 1, 0.08), cf * CFrame.new(0, 1.5, -1.74), rgb(16, 14, 20), nil, GHOST)
	local gui = board(plate, Vector2.new(360, 120), 34)
	return {
		title = line(gui, "EMPTY", Theme.titleFont, 42, Theme.muted, 14, 48),
		info = line(gui, "Stash loot to fill it", Theme.bodyFont, 24, Theme.muted, 68, 32),
		glow = glow,
		light = spot,
	}
end

local function buildWalls(shell: Folder, o: CFrame, look: Look)
	part(shell, "Slab", Vector3.new(40, 1, 36), o * CFrame.new(0, 0.5, 0), look.floor, look.floorMat)
	part(shell, "WallBack", Vector3.new(40, 14, 1.2), o * CFrame.new(0, 7.5, 17.4), look.wall, look.wallMat)
	part(shell, "LiningBack", Vector3.new(37.6, 13.2, 0.1), o * CFrame.new(0, 7.6, 16.76), look.inner, nil, GHOST)
	for _, s in { -1, 1 } do
		part(shell, "WallSide", Vector3.new(1.2, 14, 33.6), o * CFrame.new(s * 19.4, 7.5, 0), look.wall, look.wallMat)
		part(shell, "LiningSide", Vector3.new(0.1, 13.2, 33.4), o * CFrame.new(s * 18.76, 7.6, 0), look.inner, nil, GHOST)
		part(shell, "SkirtSide", Vector3.new(0.2, 0.6, 33.4), o * CFrame.new(s * 18.65, 1.3, 0), look.trim, look.trimMat, GHOST)
		part(shell, "CrownSide", Vector3.new(0.3, 0.4, 33.4), o * CFrame.new(s * 18.6, 13.9, 0), look.trim, look.trimMat, GHOST)

		-- Front panel spans x 6..20 with a real opening for the window.
		local w, sill, top = look.windowW, look.sill, 11
		local cx, mid = s * 13, (sill + top) / 2
		local jamb = (14 - w) / 2
		part(shell, "FrontLow", Vector3.new(14, sill - 0.5, 1.2), o * CFrame.new(cx, (sill + 0.5) / 2, -17.4), look.wall, look.wallMat)
		part(shell, "FrontHigh", Vector3.new(14, 14.5 - top, 1.2), o * CFrame.new(cx, (14.5 + top) / 2, -17.4), look.wall, look.wallMat)
		for _, j in { -1, 1 } do
			part(shell, "FrontJamb", Vector3.new(jamb, top - sill, 1.2), o * CFrame.new(cx + j * (w + jamb) / 2, mid, -17.4), look.wall, look.wallMat)
			part(shell, "WindowSide", Vector3.new(0.3, top - sill, 1.5), o * CFrame.new(cx + j * w / 2, mid, -17.4), look.trim, look.trimMat, GHOST)
		end
		part(shell, "WindowSill", Vector3.new(w + 0.8, 0.3, 1.9), o * CFrame.new(cx, sill, -17.4), look.trim, look.trimMat, GHOST)
		part(shell, "WindowHead", Vector3.new(w + 0.8, 0.3, 1.6), o * CFrame.new(cx, top, -17.4), look.trim, look.trimMat, GHOST)
		part(shell, "WindowBar", Vector3.new(0.18, top - sill, 0.3), o * CFrame.new(cx, mid, -17.4), look.trim, look.trimMat, GHOST)
		part(shell, "WindowGlass", Vector3.new(w, top - sill, 0.12), o * CFrame.new(cx, mid, -17.4), rgb(186, 220, 236), M.Glass, { transparency = 0.6 })
		part(shell, "DoorJamb", Vector3.new(0.4, 10, 1.6), o * CFrame.new(s * 6, 6, -17.4), look.trim, look.trimMat, GHOST)
	end
	part(shell, "FrontTop", Vector3.new(12, 3.5, 1.2), o * CFrame.new(0, 12.75, -17.4), look.wall, look.wallMat)
	part(shell, "Ceiling", Vector3.new(38, 0.2, 34), o * CFrame.new(0, 14.2, 0), look.inner, nil, GHOST)
	part(shell, "Roof", Vector3.new(42.5, 1.2, 38.5), o * CFrame.new(0, 15.1, 0), look.roof, M.Slate)
	part(shell, "RoofEdge", Vector3.new(43, 0.4, 39), o * CFrame.new(0, 14.7, 0), look.trim, look.trimMat, GHOST)

	for _, z in { -8, 6 } do
		local lamp = part(shell, "Downlight", Vector3.new(6, 0.12, 0.6), o * CFrame.new(0, 14.02, z), rgb(255, 244, 224), M.Neon, GHOST)
		-- The light hangs below the fixture so it does not burn out the ceiling.
		local anchor = Instance.new("Attachment")
		anchor.Position = Vector3.new(0, -5, 0)
		anchor.Parent = lamp
		pointLight(anchor, rgb(255, 238, 214), 0.8, 26)
	end
end

local function furnish(shell: Folder, o: CFrame, look: Look, tier: number)
	part(shell, "Rug", Vector3.new(17, 0.08, 11), o * CFrame.new(0, 1.05, 4), look.rug, M.Fabric, GHOST)
	part(shell, "RugEdge", Vector3.new(18, 0.05, 12), o * CFrame.new(0, 1.03, 4), look.trim, M.Fabric, GHOST)
	ItemFactory.placeProp("Sofa", o * CFrame.new(0, 2.3, 1), shell, 1)
	part(shell, "CoffeeTop", Vector3.new(4.6, 0.2, 2.2), o * CFrame.new(0, 2.1, 6), look.trim, look.trimMat)
	part(shell, "CoffeeBase", Vector3.new(3.6, 1, 1.4), o * CFrame.new(0, 1.5, 6), look.base, look.baseMat)

	-- Kitchen along the left wall, beside STASH.
	part(shell, "Counter", Vector3.new(2.6, 3, 8), o * CFrame.new(-17.3, 2.5, -9), look.base, look.baseMat)
	part(shell, "CounterTop", Vector3.new(2.9, 0.2, 8.2), o * CFrame.new(-17.2, 4.1, -9), rgb(232, 228, 220), M.Marble)
	part(shell, "Uppers", Vector3.new(1.6, 2.4, 8), o * CFrame.new(-17.9, 8.4, -9), look.base, look.baseMat)
	part(shell, "UpperLight", Vector3.new(0.2, 0.08, 7.4), o * CFrame.new(-17.5, 7.16, -9), look.accent, M.Neon, GHOST)
	part(shell, "Hob", Vector3.new(1.9, 0.06, 2.4), o * CFrame.new(-17.2, 4.23, -7), rgb(22, 22, 26), M.Glass, GHOST)
	part(shell, "Sink", Vector3.new(1.5, 0.06, 2.2), o * CFrame.new(-17.2, 4.23, -10.8), rgb(150, 158, 166), M.Metal, GHOST)
	part(shell, "Tap", Vector3.new(0.14, 0.9, 0.14), o * CFrame.new(-18.1, 4.6, -10.8), rgb(206, 210, 216), M.Metal, GHOST)
	part(shell, "Fridge", Vector3.new(2.6, 7, 2.8), o * CFrame.new(-17.3, 4.5, -14.8), rgb(206, 210, 216), M.Metal)
	part(shell, "FridgeSeam", Vector3.new(0.04, 0.1, 2.7), o * CFrame.new(-15.98, 5.4, -14.8), rgb(60, 62, 68), nil, GHOST)
	part(shell, "FridgeHandle", Vector3.new(0.14, 2, 0.14), o * CFrame.new(-15.9, 4, -13.8), rgb(60, 62, 68), M.Metal, GHOST)

	-- Wardrobe along the right wall, beside KEEP. Its eight cubbies show the owner's kept loot.
	part(shell, "WardrobeBack", Vector3.new(0.3, 7, 9.6), o * CFrame.new(18.5, 4.5, -9.6), look.base, look.baseMat)
	for i = 0, 4 do
		part(shell, "WardrobeRib", Vector3.new(2.4, 7, 0.2), o * CFrame.new(17.4, 4.5, -14.3 + i * 2.35), look.base, look.baseMat)
	end
	for _, y in { 1.15, 4.5, 7.9 } do
		part(shell, "WardrobeShelf", Vector3.new(2.4, 0.24, 9.6), o * CFrame.new(17.4, y, -9.6), look.trim, look.trimMat)
	end
	for _, y in { 4.34, 7.74 } do
		part(shell, "WardrobeLight", Vector3.new(0.12, 0.08, 9), o * CFrame.new(16.4, y, -9.6), look.accent, M.Neon, GHOST)
	end

	for _, x in { -17.4, 17.4 } do
		part(shell, "PlantPot", Vector3.new(1.6, 1.6, 1.6), o * CFrame.new(x, 1.8, -3.6), look.trim, look.trimMat)
		part(shell, "Plant", Vector3.new(2.6, 2.6, 2.6), o * CFrame.new(x, 3.6, -3.6), rgb(58, 128, 66), M.Grass, { ghost = true, shape = Enum.PartType.Ball })
	end

	if tier == 4 then
		part(shell, "ChandelierRod", Vector3.new(0.16, 2.6, 0.16), o * CFrame.new(0, 12.8, 0), look.trim, look.trimMat, GHOST)
		part(shell, "ChandelierHub", Vector3.new(1.2, 0.8, 1.2), o * CFrame.new(0, 11.4, 0), look.trim, look.trimMat, GHOST)
		for i = 1, 8 do
			local arm = o * CFrame.new(0, 11.2, 0) * CFrame.Angles(0, i * math.pi / 4, 0)
			part(shell, "ChandelierArm", Vector3.new(0.12, 0.12, 2.4), arm * CFrame.new(0, 0, -1.4), look.trim, look.trimMat, GHOST)
			part(shell, "ChandelierBulb", Vector3.new(0.3, 0.7, 0.3), arm * CFrame.new(0, 0.4, -2.5), rgb(255, 232, 180), M.Neon, GHOST)
		end
	end
end

local function hedge(shell: Folder, cf: CFrame, length: number)
	part(shell, "HedgeBox", Vector3.new(length, 0.8, 2.2), cf * CFrame.new(0, 0.4, 0), rgb(92, 78, 66), M.Wood)
	part(shell, "Hedge", Vector3.new(length - 0.3, 1.8, 1.9), cf * CFrame.new(0, 1.7, 0), rgb(52, 116, 58), M.Grass)
end

local function upperFloor(shell: Folder, o: CFrame, look: Look, size: Vector3, z: number, glass: number)
	local y = 15.7 + size.Y / 2
	part(shell, "UpperBack", Vector3.new(size.X, size.Y, 1), o * CFrame.new(0, y, z + size.Z / 2), look.wall, look.wallMat)
	part(shell, "UpperRoof", Vector3.new(size.X + 3, 1, size.Z + 3), o * CFrame.new(0, 16.2 + size.Y, z), look.roof, M.Slate)
	part(shell, "UpperEdge", Vector3.new(size.X + 3.4, 0.4, size.Z + 3.4), o * CFrame.new(0, 15.8 + size.Y, z), look.trim, look.trimMat, GHOST)
	for _, s in { -1, 1 } do
		part(shell, "UpperSide", Vector3.new(1, size.Y, size.Z), o * CFrame.new(s * size.X / 2, y, z), look.wall, look.wallMat)
	end
	local count = 3
	local bay = size.X / count
	for i = 1, count do
		local x = -size.X / 2 + (i - 0.5) * bay
		part(shell, "UpperGlass", Vector3.new(bay - 0.6, size.Y, 0.2), o * CFrame.new(x, y, z - size.Z / 2), rgb(255, 226, 176), M.Glass, { transparency = glass })
	end
	for i = 0, count do
		part(shell, "UpperRib", Vector3.new(0.6, size.Y, 0.8), o * CFrame.new(-size.X / 2 + i * bay, y, z - size.Z / 2), look.trim, look.trimMat)
	end
	local lamp = part(shell, "UpperLamp", Vector3.new(4, 0.2, 4), o * CFrame.new(0, 15.4 + size.Y, z), rgb(255, 232, 190), M.Neon, GHOST)
	pointLight(lamp, rgb(255, 224, 176), 0.8, 18)
end

local function pool(shell: Folder, cf: CFrame, look: Look)
	part(shell, "PoolDeck", Vector3.new(24, 0.6, 32), cf * CFrame.new(0, 0.3, 0), rgb(214, 206, 192), M.Limestone)
	part(shell, "PoolWater", Vector3.new(15, 0.16, 23), cf * CFrame.new(0, 0.66, 0), rgb(64, 186, 220), M.Glass, { transparency = 0.15, ghost = true })
	for _, s in { -1, 1 } do
		part(shell, "PoolRimX", Vector3.new(0.5, 0.3, 24), cf * CFrame.new(s * 7.7, 0.72, 0), look.accent, M.Neon, GHOST)
		part(shell, "PoolRimZ", Vector3.new(15.9, 0.3, 0.5), cf * CFrame.new(0, 0.72, s * 11.8), look.accent, M.Neon, GHOST)
		part(shell, "Lounger", Vector3.new(2.6, 0.5, 6), cf * CFrame.new(-10, 1.1, s * 5), rgb(244, 240, 232), M.Fabric)
		part(shell, "LoungerHead", Vector3.new(2.6, 0.4, 2.4), cf * CFrame.new(-10, 1.8, s * 5 + 3.2) * CFrame.Angles(math.rad(-40), 0, 0), rgb(244, 240, 232), M.Fabric)
	end
end

local function buildExterior(shell: Folder, o: CFrame, look: Look, tier: number)
	part(shell, "Porch", Vector3.new(18, 0.6, 7), o * CFrame.new(0, 0.7, -21.4), look.trim, if tier == 1 then M.WoodPlanks else look.trimMat)
	if tier == 1 then
		for _, s in { -1, 1 } do
			part(shell, "PorchPost", Vector3.new(0.7, 9.6, 0.7), o * CFrame.new(s * 8, 5.8, -24), look.trim, look.trimMat)
		end
		part(shell, "PorchRoof", Vector3.new(19, 0.5, 8), o * CFrame.new(0, 10.9, -21.6), look.roof, M.Slate)
		part(shell, "MailPost", Vector3.new(0.3, 2.6, 0.3), o * CFrame.new(12, 1.7, -23), look.base, look.baseMat)
		part(shell, "Mailbox", Vector3.new(1, 1, 1.7), o * CFrame.new(12, 3.4, -23), rgb(196, 62, 52), M.Metal)
		return
	end

	hedge(shell, o * CFrame.new(-14, 0.4, -20), 9)
	hedge(shell, o * CFrame.new(14, 0.4, -20), 9)
	if tier == 2 then
		part(shell, "Canopy", Vector3.new(16, 0.5, 8), o * CFrame.new(0, 11.3, -21.6), look.trim, look.trimMat)
		part(shell, "CanopyLight", Vector3.new(15, 0.12, 0.2), o * CFrame.new(0, 11, -25.4), look.accent, M.Neon, GHOST)
		for i = 0, 5 do
			for _, s in { -1, 1 } do
				part(shell, "Slat", Vector3.new(0.35, 14, 0.5), o * CFrame.new(s * (6.8 + i * 0.36 * 2) + (if s > 0 then 9 else -9), 7.5, -18.2), rgb(150, 104, 66), M.Wood, GHOST)
			end
		end
	elseif tier == 3 then
		upperFloor(shell, o, look, Vector3.new(26, 10, 20), 5, 0.35)
		part(shell, "Canopy", Vector3.new(18, 0.4, 9), o * CFrame.new(0, 11.3, -22), look.wall, look.wallMat)
		part(shell, "CanopyLight", Vector3.new(17, 0.12, 0.2), o * CFrame.new(0, 11.05, -26.4), look.accent, M.Neon, GHOST)
		part(shell, "DeckRail", Vector3.new(42, 2.6, 0.2), o * CFrame.new(0, 17, -18.6), rgb(180, 216, 232), M.Glass, { transparency = 0.5 })
		part(shell, "DeckRailTop", Vector3.new(42.4, 0.2, 0.4), o * CFrame.new(0, 18.4, -18.6), look.trim, look.trimMat, GHOST)
		pool(shell, o * CFrame.new(36, 0.4, 4), look)
	else
		upperFloor(shell, o, look, Vector3.new(32, 11, 26), 2, 0.3)
		for _, x in { -12, -7.4, 7.4, 12 } do
			pillar(shell, "Column", o * CFrame.new(x, 7.6, -24), 13.2, 1.8, look.wall, look.wallMat)
			part(shell, "ColumnFoot", Vector3.new(2.6, 0.7, 2.6), o * CFrame.new(x, 1.35, -24), look.trim, look.trimMat)
			part(shell, "ColumnCap", Vector3.new(2.6, 0.7, 2.6), o * CFrame.new(x, 14.2, -24), look.trim, look.trimMat)
		end
		part(shell, "Portico", Vector3.new(28, 1, 9), o * CFrame.new(0, 15.1, -22.2), look.wall, look.wallMat)
		part(shell, "PorticoEdge", Vector3.new(28.4, 0.4, 9.4), o * CFrame.new(0, 14.7, -22.2), look.trim, look.trimMat, GHOST)
		-- A wedge is tall at its +Z end, so both halves rise toward the middle.
		for _, s in { -1, 1 } do
			part(shell, "Pediment", Vector3.new(8, 5, 14), o * CFrame.new(s * 7, 18.1, -22.2) * CFrame.Angles(0, math.rad(-90 * s), 0), look.wall, look.wallMat, { wedge = true })
			pillar(shell, "GoldOrb", o * CFrame.new(s * 16, 1.6, -26), 2.4, 1.8, look.wall, look.wallMat)
			part(shell, "GoldOrbTop", Vector3.new(2.4, 2.4, 2.4), o * CFrame.new(s * 16, 4, -26), look.trim, look.trimMat, { shape = Enum.PartType.Ball })
		end
		part(shell, "RedCarpet", Vector3.new(6, 0.08, 16), o * CFrame.new(0, 1.06, -17), rgb(160, 26, 42), M.Fabric, GHOST)
		pool(shell, o * CFrame.new(36, 0.4, 4), look)
		pillar(shell, "FountainBowl", o * CFrame.new(-34, 1.2, 0), 1.6, 14, look.wall, look.wallMat)
		pillar(shell, "FountainWater", o * CFrame.new(-34, 2.06, 0), 0.12, 12.4, rgb(84, 190, 224), M.Glass)
		pillar(shell, "FountainStem", o * CFrame.new(-34, 3.6, 0), 4, 1.6, look.trim, look.trimMat)
		pillar(shell, "FountainTop", o * CFrame.new(-34, 5.6, 0), 0.6, 5, look.trim, look.trimMat)
	end
end

function Houses.applyTier(house: House, tier: number)
	local look = LOOKS[tier]
	local info = Config.houseTiers[tier]
	house.tier = tier
	if house.shell then
		house.shell:Destroy()
	end
	house.closet = nil
	house.closetKey = ""

	local shell = Instance.new("Folder")
	shell.Name = "Shell"
	local o = house.origin
	buildWalls(shell, o, look)
	furnish(shell, o, look, tier)
	buildExterior(shell, o, look, tier)

	local sign = part(shell, "Sign", Vector3.new(12, 2.4, 0.3), o * CFrame.new(0, 12.75, -18.3), rgb(18, 16, 22), nil, GHOST)
	local signGui = board(sign, Vector2.new(720, 144), 160)
	house.signText = line(signGui, "VACANT", Theme.titleFont, 64, Theme.text, 14, 70)
	line(signGui, string.upper(info.name), Theme.bodyFont, 32, look.accent, 88, 40)

	local screen = part(shell, "Screen", Vector3.new(11, 4.4, 0.2), o * CFrame.new(0, 11, 16.6), rgb(12, 12, 18), nil, GHOST)
	part(shell, "ScreenFrame", Vector3.new(11.5, 4.9, 0.14), o * CFrame.new(0, 11, 16.68), look.trim, look.trimMat, GHOST)
	local screenGui = board(screen, Vector2.new(660, 264), 70)
	line(screenGui, string.upper(info.name), Theme.bodyFont, 30, look.accent, 24, 36)
	local stats = line(screenGui, "", Theme.titleFont, 50, Theme.text, 66, 176)
	stats.TextWrapped = true
	house.screenText = stats

	house.cases = {}
	for i = 1, info.slots do
		house.cases[i] = buildCase(shell, o * CASE_CF[i], look)
	end
	shell.Parent = house.folder
	house.shell = shell
end

function Houses.setDoor(house: House, state: string)
	house.doorState = state
	local door = house.door
	door.CanCollide = state == "Locked"
	if state == "Locked" then
		door.Transparency = 0.25
		door.Color = Theme.warn
	elseif state == "Friends" then
		door.Transparency = 0.8
		door.Color = Theme.friends
	else
		door.Transparency = 1
		door.Color = Theme.ok
	end
	house.doorLight.Color = door.Color
end

-- Sits an item on its showcase cushion, whatever its mesh height.
function Houses.seat(model: Model, slot: Slot)
	ItemFactory.place(model, slot.cframe)
	local visual = model:FindFirstChild("MeshVisual")
	if visual and visual:IsA("Model") then
		local cf, size = visual:GetBoundingBox()
		local up = cf:VectorToObjectSpace(Vector3.yAxis)
		local half = (math.abs(up.X) * size.X + math.abs(up.Y) * size.Y + math.abs(up.Z) * size.Z) / 2
		local cushion = slot.cframe.Position.Y - 1.4
		model:PivotTo(slot.cframe + Vector3.new(0, cushion - (cf.Position.Y - half), 0))
	end
end

local function refreshCloset(house: House, kept: { Kept })
	local shell = house.shell
	if not shell then
		return
	end
	local ids = {}
	for _, rec in kept do
		table.insert(ids, rec.itemId)
	end
	local key = table.concat(ids, ",")
	if key == house.closetKey then
		return
	end
	house.closetKey = key
	if house.closet then
		house.closet:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Closet"
	for i, itemId in ids do
		local col, row = (i - 1) % 4, (i - 1) // 4
		local cf = house.origin * CFrame.new(17.3, 6.1 - row * 3.35, -13.12 + col * 2.35) * CFrame.Angles(0, math.rad(90), 0)
		ItemFactory.placeProp(itemId, cf, folder, 1)
	end
	folder.Parent = shell
	house.closet = folder
end

-- Repaints everything in the house that depends on what its owner has.
function Houses.refresh(house: House, ownerName: string?, kept: { Kept }, income: number, stolen: number)
	if house.signText then
		house.signText.Text = if ownerName then ownerName .. "'s place" else "VACANT"
	end
	local filled = 0
	local mul = Config.houseTiers[house.tier].incomeMul
	for i, case in house.cases do
		local item = house.slots[i].item
		if item then
			filled += 1
			local itemId = item:GetAttribute("ItemId") :: string
			local rarity = item:GetAttribute("Rarity") :: string
			local color = Theme.rarityColor(rarity)
			case.title.Text = Items.displayName(itemId)
			case.title.TextColor3 = Theme.text
			case.info.Text = string.upper(rarity) .. "  ·  " .. Format.income(Items.income(itemId, rarity) * mul)
			case.info.TextColor3 = color
			case.glow.Color = color
			case.light.Enabled = true
		else
			case.title.Text = "EMPTY"
			case.title.TextColor3 = Theme.muted
			case.info.Text = "Stash loot to fill it"
			case.info.TextColor3 = Theme.muted
			case.glow.Color = LOOKS[house.tier].accent
			case.light.Enabled = false
		end
	end
	if house.screenText then
		house.screenText.Text = if ownerName
			then Format.income(income) .. "\n" .. Format.cash(stolen) .. " stolen\n" .. filled .. "/" .. #house.cases .. " showcases"
			else "Up for grabs"
	end
	refreshCloset(house, kept)
end

local function buildPad(folder: Folder, name: string, text: string, cf: CFrame, color: Color3, index: number): BasePart
	local pad = part(folder, name, Vector3.new(6.6, 0.24, 6.6), cf, rgb(30, 28, 36), nil)
	pad:SetAttribute("HouseIndex", index)
	for _, s in { -1, 1 } do
		part(folder, name .. "Edge", Vector3.new(6.6, 0.28, 0.24), cf * CFrame.new(0, 0.02, s * 3.2), color, M.Neon, GHOST)
		part(folder, name .. "Edge", Vector3.new(0.24, 0.28, 6.2), cf * CFrame.new(s * 3.2, 0.02, 0), color, M.Neon, GHOST)
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PadLabel"
	gui.Size = UDim2.fromOffset(84, 26)
	gui.StudsOffset = Vector3.new(0, 1.6, 0)
	gui.MaxDistance = 40
	gui.Parent = pad
	local t = Instance.new("TextLabel")
	t.BackgroundColor3 = Theme.panel
	t.BackgroundTransparency = 0.15
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Theme.titleFont
	t.TextSize = 16
	t.TextColor3 = color
	t.Text = text
	t.Parent = gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = t
	return pad
end

function Houses.build(root: Instance): { House }
	local houses: { House } = {}
	for i = 1, Config.maxPlayers do
		local a = ((i - 1) / Config.maxPlayers) * math.pi * 2
		local r = Config.ringRadius + 28
		local pos = Vector3.new(math.sin(a) * r, 0, math.cos(a) * r)
		local o = CFrame.lookAt(pos, Vector3.zero)
		local folder = Instance.new("Folder")
		folder.Name = "House" .. i

		part(folder, "Yard", Vector3.new(100, 0.4, 64), o * CFrame.new(0, 0.2, 8), rgb(74, 128, 66), M.Grass)
		part(folder, "Walk", Vector3.new(8, 0.3, 14), o * CFrame.new(0, 0.5, -31), rgb(196, 188, 174), M.Concrete)

		local door = part(folder, "Door", Vector3.new(12, 10, 0.4), o * CFrame.new(0, 6, -17.4), Theme.ok, nil, { transparency = 1 })
		door.CastShadow = false
		door:SetAttribute("HouseIndex", i)
		local doorLight = part(folder, "DoorLight", Vector3.new(11.6, 0.2, 0.3), o * CFrame.new(0, 10.9, -18.1), Theme.ok, M.Neon, GHOST)

		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Size = Vector3.new(6, 1, 6)
		spawn.CFrame = o * CFrame.new(0, 1.6, -28)
		spawn.Neutral = false
		spawn.Duration = 0
		spawn.Transparency = 1
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.Parent = folder

		local slots: { Slot } = {}
		for s, cf in CASE_CF do
			slots[s] = { index = s, cframe = o * cf * CFrame.new(0, CUSHION_TOP + 1.4, 0), item = nil }
		end

		local house: House = {
			index = i,
			origin = o,
			spawn = o * CFrame.new(0, 5, -28),
			pad = buildPad(folder, "Pad", "STASH", o * CFrame.new(-8, 1.12, -9.5), Theme.hot, i),
			keepPad = buildPad(folder, "KeepPad", "KEEP", o * CFrame.new(8, 1.12, -9.5), Theme.friends, i),
			door = door,
			doorLight = doorLight,
			doorState = "Open",
			slots = slots,
			ownerUserId = 0,
			folder = folder,
			tier = 1,
			shell = nil,
			cases = {},
			signText = nil,
			screenText = nil,
			closet = nil,
			closetKey = "",
		}
		Houses.applyTier(house, 1)
		Houses.setDoor(house, "Open")
		Houses.refresh(house, nil, {}, 0, 0)
		folder.Parent = root
		houses[i] = house
	end
	return houses
end

return Houses
