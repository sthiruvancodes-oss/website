--!nonstrict

-- Original map: Cedar House. Two-story suburban home, not a copy of any live title.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local WALL = Color3.fromRGB(214, 201, 178)
local WALL_IN = Color3.fromRGB(228, 216, 196)
local TRIM = Color3.fromRGB(236, 228, 214)
local WOOD = Color3.fromRGB(112, 78, 50)
local WOOD_DARK = Color3.fromRGB(68, 44, 30)
local SIDING = Color3.fromRGB(148, 122, 96)
local ROOF = Color3.fromRGB(58, 52, 48)
local GRASS = Color3.fromRGB(54, 86, 46)
local DIRT = Color3.fromRGB(78, 64, 42)
local CONCRETE = Color3.fromRGB(132, 128, 122)
local GLASS = Color3.fromRGB(164, 196, 210)
local NIGHT = Color3.fromRGB(22, 26, 34)
local LINEN = Color3.fromRGB(232, 226, 214)
local NAVY = Color3.fromRGB(48, 62, 78)
local LAMP = Color3.fromRGB(244, 214, 150)
local WARM = Color3.fromRGB(255, 214, 170)

local MapBuilder = {}

local function part(opts)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = opts.material or Enum.Material.SmoothPlastic
	p.Color = opts.color or WALL
	p.Size = opts.size
	p.CFrame = opts.cf or CFrame.new(opts.pos)
	p.Transparency = opts.transparency or 0
	p.CanCollide = if opts.canCollide == nil then true else opts.canCollide
	p.CanQuery = if opts.canQuery == nil then true else opts.canQuery
	p.CastShadow = opts.castShadow ~= false
	p.Name = opts.name or "Part"
	p.Parent = opts.parent
	if opts.light then
		local light = Instance.new("PointLight")
		light.Brightness = opts.light.brightness or 1.1
		light.Range = opts.light.range or 22
		light.Color = opts.light.color or WARM
		light.Shadows = true
		light.Parent = p
	end
	if opts.tag then
		CollectionService:AddTag(p, opts.tag)
	end
	return p
end

local function marker(parent, name, pos, tag)
	local a = Instance.new("Part")
	a.Name = name
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.Transparency = 1
	a.Size = Vector3.new(1, 1, 1)
	a.CFrame = CFrame.new(pos)
	a.Parent = parent
	if tag then
		CollectionService:AddTag(a, tag)
	end
	return a
end

local function wallX(parent, x, z0, z1, y, h, thickness, color)
	local z = (z0 + z1) / 2
	local depth = math.abs(z1 - z0)
	return part({
		parent = parent,
		name = "Wall",
		size = Vector3.new(thickness or 1, h, depth),
		pos = Vector3.new(x, y + h / 2, z),
		color = color or WALL,
		material = Enum.Material.SmoothPlastic,
	})
end

local function wallZ(parent, z, x0, x1, y, h, thickness, color)
	local x = (x0 + x1) / 2
	local width = math.abs(x1 - x0)
	return part({
		parent = parent,
		name = "Wall",
		size = Vector3.new(width, h, thickness or 1),
		pos = Vector3.new(x, y + h / 2, z),
		color = color or WALL,
		material = Enum.Material.SmoothPlastic,
	})
end

local function windowGlass(parent, cf, size)
	return part({
		parent = parent,
		name = "Window",
		size = size,
		cf = cf,
		color = GLASS,
		material = Enum.Material.Glass,
		transparency = 0.55,
	})
end

local function door(parent, cf, size, name)
	local model = Instance.new("Model")
	model.Name = name or "Door"
	model.Parent = parent

	local slab = part({
		parent = model,
		name = "Slab",
		size = size,
		cf = cf,
		color = WOOD_DARK,
		material = Enum.Material.Wood,
	})
	model.PrimaryPart = slab

	local hinge = Instance.new("NumberValue")
	hinge.Name = "OpenAngle"
	hinge.Value = 0
	hinge.Parent = model

	local closed = Instance.new("CFrameValue")
	closed.Name = "ClosedCFrame"
	closed.Value = cf
	closed.Parent = model

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "Door"
	prompt.HoldDuration = 0.15
	prompt.MaxActivationDistance = 10
	prompt.KeyboardKeyCode = Enum.KeyCode.G
	prompt.Parent = slab

	CollectionService:AddTag(model, "Door")
	return model
end

local function furnitureBed(parent, origin: CFrame)
	-- Bed along +X, headboard at -X. Original layout, not a copied interior.
	part({
		parent = parent,
		name = "Headboard",
		size = Vector3.new(0.6, 3.2, 5.2),
		cf = origin * CFrame.new(-3.4, 1.7, 0),
		color = WOOD_DARK,
		material = Enum.Material.Wood,
	})
	part({
		parent = parent,
		name = "Mattress",
		size = Vector3.new(6.4, 0.9, 5),
		cf = origin * CFrame.new(0, 1.05, 0),
		color = LINEN,
		material = Enum.Material.Fabric,
	})
	part({
		parent = parent,
		name = "Blanket",
		size = Vector3.new(4.2, 0.18, 5.05),
		cf = origin * CFrame.new(0.8, 1.55, 0),
		color = Color3.fromRGB(210, 204, 190),
		material = Enum.Material.Fabric,
	})
	part({
		parent = parent,
		name = "Pillow",
		size = Vector3.new(1.4, 0.45, 2.1),
		cf = origin * CFrame.new(-2.2, 1.7, -1.1),
		color = Color3.fromRGB(242, 238, 228),
	})
	part({
		parent = parent,
		name = "Pillow",
		size = Vector3.new(1.4, 0.45, 2.1),
		cf = origin * CFrame.new(-2.2, 1.7, 1.1),
		color = Color3.fromRGB(242, 238, 228),
	})
end

local function furnitureNightstand(parent, origin: CFrame)
	part({
		parent = parent,
		name = "Nightstand",
		size = Vector3.new(1.8, 1.6, 1.8),
		cf = origin,
		color = WOOD_DARK,
		material = Enum.Material.Wood,
	})
	part({
		parent = parent,
		name = "LampBase",
		size = Vector3.new(0.35, 1.1, 0.35),
		cf = origin * CFrame.new(0, 1.35, 0),
		color = Color3.fromRGB(90, 90, 88),
	})
	part({
		parent = parent,
		name = "LampShade",
		size = Vector3.new(1.1, 1.0, 1.1),
		cf = origin * CFrame.new(0, 2.2, 0),
		color = LAMP,
		material = Enum.Material.Fabric,
		light = { brightness = 1.4, range = 16, color = WARM },
	})
end

local function furnitureChair(parent, origin: CFrame)
	part({
		parent = parent,
		name = "Seat",
		size = Vector3.new(2.4, 0.45, 2.4),
		cf = origin * CFrame.new(0, 1.1, 0),
		color = NAVY,
		material = Enum.Material.Fabric,
	})
	part({
		parent = parent,
		name = "Back",
		size = Vector3.new(2.4, 2.2, 0.4),
		cf = origin * CFrame.new(0, 2.1, 1.05),
		color = NAVY,
		material = Enum.Material.Fabric,
	})
	part({
		parent = parent,
		name = "Arm",
		size = Vector3.new(0.35, 0.7, 2.2),
		cf = origin * CFrame.new(-1.2, 1.5, 0),
		color = Color3.fromRGB(40, 52, 66),
	})
	part({
		parent = parent,
		name = "Arm",
		size = Vector3.new(0.35, 0.7, 2.2),
		cf = origin * CFrame.new(1.2, 1.5, 0),
		color = Color3.fromRGB(40, 52, 66),
	})
end

local function furnitureSofa(parent, origin: CFrame)
	part({
		parent = parent,
		name = "Sofa",
		size = Vector3.new(8, 1.1, 2.8),
		cf = origin * CFrame.new(0, 0.9, 0),
		color = Color3.fromRGB(92, 78, 64),
		material = Enum.Material.Fabric,
	})
	part({
		parent = parent,
		name = "SofaBack",
		size = Vector3.new(8, 2.0, 0.5),
		cf = origin * CFrame.new(0, 1.9, 1.2),
		color = Color3.fromRGB(84, 70, 56),
		material = Enum.Material.Fabric,
	})
end

local function kitchenCounter(parent, origin: CFrame, width)
	part({
		parent = parent,
		name = "Counter",
		size = Vector3.new(width, 3.2, 2.2),
		cf = origin * CFrame.new(0, 1.6, 0),
		color = Color3.fromRGB(96, 92, 86),
		material = Enum.Material.SmoothPlastic,
	})
	part({
		parent = parent,
		name = "CounterTop",
		size = Vector3.new(width + 0.2, 0.2, 2.4),
		cf = origin * CFrame.new(0, 3.25, 0),
		color = Color3.fromRGB(210, 206, 198),
	})
end

local function clearTemplate()
	for _, name in { "Baseplate", "SpawnLocation", "PressPlayToBuildHouse" } do
		local inst = Workspace:FindFirstChild(name)
		if inst then
			inst:Destroy()
		end
	end
	pcall(function()
		Workspace.Terrain:Clear()
	end)
end

function MapBuilder.build()
	clearTemplate()

	local old = Workspace:FindFirstChild("CedarHouse")
	if old then
		old:Destroy()
	end
	local world = Workspace:FindFirstChild("World")
	if world then
		world:Destroy()
	end

	world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = Workspace

	local house = Instance.new("Folder")
	house.Name = "CedarHouse"
	house.Parent = world

	local yard = Instance.new("Folder")
	yard.Name = "Yard"
	yard.Parent = world

	local furn = Instance.new("Folder")
	furn.Name = "Furniture"
	furn.Parent = house

	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = house

	-- Ground
	part({
		parent = yard,
		name = "Grass",
		size = Vector3.new(280, 2, 220),
		pos = Vector3.new(0, -1, 8),
		color = GRASS,
		material = Enum.Material.Grass,
	})
	part({
		parent = yard,
		name = "Driveway",
		size = Vector3.new(18, 0.4, 42),
		pos = Vector3.new(38, 0.15, -8),
		color = CONCRETE,
		material = Enum.Material.Concrete,
	})
	part({
		parent = yard,
		name = "Walk",
		size = Vector3.new(8, 0.35, 22),
		pos = Vector3.new(0, 0.2, -30),
		color = CONCRETE,
		material = Enum.Material.Concrete,
	})
	part({
		parent = yard,
		name = "Street",
		size = Vector3.new(220, 0.3, 18),
		pos = Vector3.new(0, 0.1, -52),
		color = NIGHT,
		material = Enum.Material.Asphalt,
	})
	part({
		parent = yard,
		name = "Garden",
		size = Vector3.new(40, 0.3, 18),
		pos = Vector3.new(0, 0.2, 32),
		color = DIRT,
		material = Enum.Material.Ground,
	})

	-- Fence
	for _, x in { -70, 70 } do
		part({
			parent = yard,
			name = "Fence",
			size = Vector3.new(0.4, 5, 120),
			pos = Vector3.new(x, 2.5, 0),
			color = WOOD,
			material = Enum.Material.Wood,
		})
	end
	part({
		parent = yard,
		name = "FenceBack",
		size = Vector3.new(140, 5, 0.4),
		pos = Vector3.new(0, 2.5, 48),
		color = WOOD,
		material = Enum.Material.Wood,
	})

	local F1 = 0.2
	local H1 = 11.5
	local F2 = F1 + H1
	local H2 = 10.8
	local ROOF_Y = F2 + H2

	local X0, X1 = -24, 24
	local Z0, Z1 = -16, 16

	-- Floors (split so stairs punch a hole)
	part({
		parent = house,
		name = "Floor1",
		size = Vector3.new(48, 0.6, 32),
		pos = Vector3.new(0, F1, 0),
		color = WOOD,
		material = Enum.Material.WoodPlanks,
	})

	-- Second floor with stair gap at x=-18..-11, z=6..14
	part({
		parent = house,
		name = "Floor2A",
		size = Vector3.new(34, 0.6, 32),
		pos = Vector3.new(7, F2, 0),
		color = WOOD,
		material = Enum.Material.WoodPlanks,
	})
	part({
		parent = house,
		name = "Floor2B",
		size = Vector3.new(14, 0.6, 18),
		pos = Vector3.new(-17, F2, -7),
		color = WOOD,
		material = Enum.Material.WoodPlanks,
	})
	part({
		parent = house,
		name = "Floor2C",
		size = Vector3.new(7, 0.6, 14),
		pos = Vector3.new(-20.5, F2, 9),
		color = WOOD,
		material = Enum.Material.WoodPlanks,
	})

	-- Exterior walls F1 (leave door holes)
	-- Front (z=Z0) with door gap x=-2.2..2.2
	wallZ(house, Z0, X0, -2.4, F1, H1, 1, SIDING)
	wallZ(house, Z0, 2.4, X1, F1, H1, 1, SIDING)
	-- Back (z=Z1) with door gap x=8..12
	wallZ(house, Z1, X0, 8, F1, H1, 1, SIDING)
	wallZ(house, Z1, 12.2, X1, F1, H1, 1, SIDING)
	-- Left (x=X0) with side door z=7..11
	wallX(house, X0, Z0, 7, F1, H1, 1, SIDING)
	wallX(house, X0, 11.2, Z1, F1, H1, 1, SIDING)
	-- Right solid
	wallX(house, X1, Z0, Z1, F1, H1, 1, SIDING)

	-- Exterior walls F2
	wallZ(house, Z0, X0, X1, F2, H2, 1, SIDING)
	wallZ(house, Z1, X0, X1, F2, H2, 1, SIDING)
	wallX(house, X0, Z0, Z1, F2, H2, 1, SIDING)
	wallX(house, X1, Z0, Z1, F2, H2, 1, SIDING)

	-- Interior F1: split living/kitchen at x=0, doorway z=-6..-1
	wallX(house, 0, Z0 + 0.5, -6.2, F1, H1, 0.8, WALL_IN)
	wallX(house, 0, -0.8, 2.2, F1, H1, 0.8, WALL_IN)
	-- Cross wall z=3 (front rooms vs back), gaps at x=-14..-9 and x=8..13
	wallZ(house, 3, X0 + 0.5, -14.2, F1, H1, 0.8, WALL_IN)
	wallZ(house, 3, -8.8, 8, F1, H1, 0.8, WALL_IN)
	wallZ(house, 3, 13.2, X1 - 0.5, F1, H1, 0.8, WALL_IN)

	-- Interior F2: master | hall | guest
	wallX(house, 0, Z0 + 0.5, 3.5, F2, H2, 0.8, WALL_IN)
	wallZ(house, 3, X0 + 0.5, -3, F2, H2, 0.8, WALL_IN)
	wallZ(house, 3, 3, X1 - 0.5, F2, H2, 0.8, WALL_IN)
	-- Bath pocket
	wallX(house, 12, 3, Z1 - 0.5, F2, H2, 0.8, WALL_IN)
	wallZ(house, 10, 12, X1 - 0.5, F2, H2, 0.8, WALL_IN)

	-- Roof
	part({
		parent = house,
		name = "Roof",
		size = Vector3.new(52, 1.2, 36),
		pos = Vector3.new(0, ROOF_Y + 0.4, 0),
		color = ROOF,
		material = Enum.Material.Slate,
	})
	part({
		parent = house,
		name = "Soffit",
		size = Vector3.new(50, 0.6, 34),
		pos = Vector3.new(0, ROOF_Y - 0.4, 0),
		color = TRIM,
	})

	-- Windows (glass, solid — no wall-pen)
	local function addWindow(at, size)
		windowGlass(house, CFrame.new(at), size)
		-- trim
		part({
			parent = house,
			name = "Sill",
			size = Vector3.new(size.X + 0.6, 0.25, 0.4),
			pos = at + Vector3.new(0, -size.Y / 2 - 0.1, 0),
			color = TRIM,
		})
	end
	addWindow(Vector3.new(-12, F1 + 6.2, Z0 - 0.2), Vector3.new(5.5, 4.4, 0.3))
	addWindow(Vector3.new(12, F1 + 6.2, Z0 - 0.2), Vector3.new(5.5, 4.4, 0.3))
	addWindow(Vector3.new(-12, F2 + 5.6, Z0 - 0.2), Vector3.new(6.2, 4.6, 0.3)) -- master, the bedroom view
	addWindow(Vector3.new(12, F2 + 5.6, Z0 - 0.2), Vector3.new(5.5, 4.4, 0.3))
	addWindow(Vector3.new(X1 + 0.2, F1 + 6, 8), Vector3.new(0.3, 4.2, 5.2))
	addWindow(Vector3.new(-8, F2 + 5.4, Z1 + 0.2), Vector3.new(5, 4.2, 0.3))

	-- Doors
	door(house, CFrame.new(0, F1 + 4.4, Z0), Vector3.new(4.2, 8.6, 0.4), "FrontDoor")
	door(house, CFrame.new(10.1, F1 + 4.4, Z1), Vector3.new(4.0, 8.6, 0.4), "BackDoor")
	door(house, CFrame.new(X0, F1 + 4.4, 9.1), Vector3.new(0.4, 8.6, 4.0), "SideDoor")
	door(house, CFrame.new(-11.5, F2 + 4.2, 3), Vector3.new(3.4, 8.2, 0.35), "MasterDoor")
	door(house, CFrame.new(8, F2 + 4.2, 3), Vector3.new(3.4, 8.2, 0.35), "GuestDoor")

	-- Stairs: rise from F1 near back-left toward F2 hole
	local stairs = Instance.new("Folder")
	stairs.Name = "Stairs"
	stairs.Parent = house
	for i = 0, 11 do
		local t = i / 11
		part({
			parent = stairs,
			name = "Step",
			size = Vector3.new(5.5, 0.45, 1.35),
			pos = Vector3.new(-16.5, F1 + 0.4 + t * (H1 - 0.4), 5.5 + i * 0.85),
			color = WOOD_DARK,
			material = Enum.Material.Wood,
		})
	end
	part({
		parent = stairs,
		name = "Rail",
		size = Vector3.new(0.25, 3.2, 10),
		pos = Vector3.new(-13.6, F1 + 4.2, 10),
		color = TRIM,
	})

	-- Ceiling lights
	part({
		parent = house,
		name = "LightLiving",
		size = Vector3.new(1.2, 0.2, 1.2),
		pos = Vector3.new(-12, F2 - 0.5, -6),
		color = LAMP,
		light = { brightness = 1.2, range = 24 },
		canCollide = false,
	})
	part({
		parent = house,
		name = "LightKitchen",
		size = Vector3.new(4, 0.15, 0.4),
		pos = Vector3.new(12, F2 - 0.5, -6),
		color = LAMP,
		light = { brightness = 1.15, range = 22 },
		canCollide = false,
	})
	part({
		parent = house,
		name = "LightMaster",
		size = Vector3.new(1, 0.15, 1),
		pos = Vector3.new(-12, ROOF_Y - 0.8, -6),
		color = LAMP,
		light = { brightness = 0.9, range = 20 },
		canCollide = false,
	})
	part({
		parent = house,
		name = "LightHall",
		size = Vector3.new(0.6, 0.15, 0.6),
		pos = Vector3.new(0, ROOF_Y - 0.8, 8),
		color = LAMP,
		light = { brightness = 0.8, range = 18 },
		canCollide = false,
	})

	-- Furniture: master bedroom (upper floor, west) — bed, lamp, chair, window wall
	furnitureBed(furn, CFrame.new(-12, F2, -4))
	furnitureNightstand(furn, CFrame.new(-17.5, F2 + 0.8, -8.5))
	furnitureChair(furn, CFrame.new(-6.2, F2, -10.5) * CFrame.Angles(0, math.rad(20), 0))
	part({
		parent = furn,
		name = "Rug",
		size = Vector3.new(10, 0.12, 8),
		pos = Vector3.new(-11, F2 + 0.36, -3),
		color = Color3.fromRGB(118, 96, 74),
		material = Enum.Material.Carpet,
		canCollide = false,
	})

	-- Guest bedroom
	furnitureBed(furn, CFrame.new(14, F2, -5) * CFrame.Angles(0, math.rad(180), 0))
	furnitureNightstand(furn, CFrame.new(18, F2 + 0.8, -8))

	-- Living
	furnitureSofa(furn, CFrame.new(-12, F1, -10))
	part({
		parent = furn,
		name = "Table",
		size = Vector3.new(4.5, 0.3, 2.4),
		pos = Vector3.new(-12, F1 + 1.3, -6.5),
		color = WOOD,
		material = Enum.Material.Wood,
	})

	-- Kitchen
	kitchenCounter(furn, CFrame.new(18.5, F1, -12), 10)
	part({
		parent = furn,
		name = "Fridge",
		size = Vector3.new(2.6, 6.4, 2.4),
		pos = Vector3.new(20.4, F1 + 3.4, -3),
		color = Color3.fromRGB(226, 226, 222),
	})
	part({
		parent = furn,
		name = "Island",
		size = Vector3.new(6, 3.0, 3.2),
		pos = Vector3.new(10, F1 + 1.7, -6),
		color = Color3.fromRGB(108, 100, 90),
	})

	-- Bath
	part({
		parent = furn,
		name = "Tub",
		size = Vector3.new(6.5, 1.6, 2.8),
		pos = Vector3.new(18, F2 + 1.0, 13),
		color = Color3.fromRGB(228, 226, 220),
	})
	part({
		parent = furn,
		name = "Sink",
		size = Vector3.new(3.2, 2.4, 1.8),
		pos = Vector3.new(14.5, F2 + 1.3, 6.5),
		color = Color3.fromRGB(220, 218, 210),
	})

	-- Porch
	part({
		parent = house,
		name = "Porch",
		size = Vector3.new(12, 0.5, 6),
		pos = Vector3.new(0, 0.35, Z0 - 3.2),
		color = WOOD,
		material = Enum.Material.WoodPlanks,
	})
	part({
		parent = house,
		name = "PorchRoof",
		size = Vector3.new(13, 0.4, 7),
		pos = Vector3.new(0, F1 + 8.8, Z0 - 3),
		color = ROOF,
	})

	-- Spawns & AI points
	marker(markers, "HolderSpawn1", Vector3.new(-12, F2 + 3.2, -2), "HolderSpawn") -- master / upper floor
	marker(markers, "HolderSpawn2", Vector3.new(14, F2 + 3.2, -4), "HolderSpawn")
	marker(markers, "HolderSpawn3", Vector3.new(-12, F1 + 3.2, -4), "HolderSpawn")
	marker(markers, "HolderSpawn4", Vector3.new(12, F1 + 3.2, -6), "HolderSpawn")

	marker(markers, "BreacherSpawn1", Vector3.new(0, 3.2, -36), "BreacherSpawn") -- front walk
	marker(markers, "BreacherSpawn2", Vector3.new(0, 3.2, 36), "BreacherSpawn") -- garden
	marker(markers, "BreacherSpawn3", Vector3.new(40, 3.2, -8), "BreacherSpawn") -- driveway
	marker(markers, "BreacherSpawn4", Vector3.new(-36, 3.2, 10), "BreacherSpawn") -- side alley

	marker(markers, "HoldPoint1", Vector3.new(-12, F2 + 3, -10), "HoldPoint") -- window
	marker(markers, "HoldPoint2", Vector3.new(-2, F2 + 3, 6), "HoldPoint") -- hall
	marker(markers, "HoldPoint3", Vector3.new(-12, F1 + 3, 0), "HoldPoint")
	marker(markers, "HoldPoint4", Vector3.new(10, F1 + 3, -2), "HoldPoint")
	marker(markers, "HoldPoint5", Vector3.new(-16, F2 + 3, 8), "HoldPoint") -- stair top

	marker(markers, "BreachPoint1", Vector3.new(0, 3, Z0 - 4), "BreachPoint")
	marker(markers, "BreachPoint2", Vector3.new(0, F1 + 3, -8), "BreachPoint")
	marker(markers, "BreachPoint3", Vector3.new(-10, F1 + 3, 8), "BreachPoint")
	marker(markers, "BreachPoint4", Vector3.new(-12, F2 + 3, -2), "BreachPoint")
	marker(markers, "BreachPoint5", Vector3.new(12, F2 + 3, -2), "BreachPoint")

	-- Night fill light so interiors read
	local outdoor = part({
		parent = yard,
		name = "MoonFill",
		size = Vector3.new(1, 1, 1),
		pos = Vector3.new(0, 70, -40),
		transparency = 1,
		canCollide = false,
		castShadow = false,
		light = { brightness = 0.35, range = 120, color = Color3.fromRGB(180, 196, 220) },
	})
	outdoor.CanQuery = false

	return {
		house = house,
		world = world,
		markers = markers,
	}
end

function MapBuilder.positions(tag: string): { Vector3 }
	local list = {}
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsA("BasePart") then
			table.insert(list, inst.Position)
		end
	end
	return list
end

function MapBuilder.lookAtHouse(from: Vector3): CFrame
	local target = Vector3.new(0, 8, 0)
	return CFrame.lookAt(from, target)
end

return MapBuilder
