--!strict

local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local World = {}

export type Stall = {
	index: number,
	cframe: CFrame,
	occupied: Model?,
}

export type Bay = {
	index: number,
	cframe: CFrame,
	car: Model?,
}

export type Garage = {
	index: number,
	origin: CFrame,
	spawn: CFrame,
	pad: BasePart,
	door: BasePart,
	doorState: string,
	sign: BasePart,
	bays: { Bay },
	ownerUserId: number,
	folder: Folder,
}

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
	end
	p.Parent = parent
	return p
end

local function guiLabel(adornee: BasePart, text: string, color: Color3, size: Vector2, offset: Vector3)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(size.X, size.Y)
	g.StudsOffset = offset
	g.AlwaysOnTop = true
	g.MaxDistance = 220
	g.Adornee = adornee
	g.Parent = adornee
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Theme.titleFont
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.TextStrokeTransparency = 0.3
	t.Parent = g
end

function World.build(): (Folder, { Stall }, { Garage })
	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 14.2
	lighting.Brightness = 4
	lighting.Ambient = Color3.fromRGB(180, 176, 190)
	lighting.OutdoorAmbient = Color3.fromRGB(210, 205, 215)
	lighting.FogColor = Color3.fromRGB(210, 205, 215)
	lighting.FogStart = 600
	lighting.FogEnd = 3000
	lighting.GlobalShadows = false
	lighting.EnvironmentDiffuseScale = 1
	lighting.EnvironmentSpecularScale = 0.5
	lighting.ExposureCompensation = 0.35

	local oldAtm = lighting:FindFirstChildOfClass("Atmosphere")
	if oldAtm then
		oldAtm:Destroy()
	end
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.04
	atm.Offset = 0
	atm.Color = Color3.fromRGB(200, 185, 210)
	atm.Decay = Color3.fromRGB(160, 140, 170)
	atm.Glare = 0.05
	atm.Haze = 0
	atm.Parent = lighting
	if not lighting:FindFirstChild("HotBloom") then
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "HotBloom"
		bloom.Intensity = 0.4
		bloom.Threshold = 1.1
		bloom.Size = 18
		bloom.Parent = lighting
	end
	local oldCC = lighting:FindFirstChild("HotCC")
	if oldCC then
		oldCC:Destroy()
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "HotCC"
	cc.Saturation = 0.35
	cc.Contrast = 0.12
	cc.Brightness = 0.08
	cc.TintColor = Color3.fromRGB(255, 250, 255)
	cc.Parent = lighting

	local root = Instance.new("Folder")
	root.Name = "HotLotWorld"
	root.Parent = workspace

	local carsFolder = Instance.new("Folder")
	carsFolder.Name = "Cars"
	carsFolder.Parent = root

	local ground = part(
		"Ground",
		Vector3.new(420, 2, 420),
		CFrame.new(0, -1, 0),
		Color3.fromRGB(62, 62, 70),
		root,
		Enum.Material.Asphalt
	)
	ground.Locked = true

	-- Ring road
	for i = 0, 47 do
		local a = (i / 48) * math.pi * 2
		local r = Config.ringRadius
		local pos = Vector3.new(math.sin(a) * r, 0.15, math.cos(a) * r)
		local look = Vector3.new(math.sin(a + 0.2) * r, 0.15, math.cos(a + 0.2) * r)
		part(
			"Asphalt" .. i,
			Vector3.new(28, 0.4, 18),
			CFrame.new(pos, look),
			Color3.fromRGB(72, 72, 80),
			root,
			Enum.Material.Asphalt
		)
		if i % 2 == 0 then
			part(
				"Neon" .. i,
				Vector3.new(1.2, 0.18, 8),
				CFrame.new(pos + Vector3.new(0, 0.28, 0), look),
				if i % 4 == 0 then Theme.hot else Theme.night,
				root,
				Enum.Material.Neon
			)
		end
	end

	-- Center lot
	part(
		"LotSlab",
		Config.lotSize,
		CFrame.new(0, 0.2, 0),
		Color3.fromRGB(88, 88, 98),
		root,
		Enum.Material.Concrete
	)
	part(
		"LotGlow",
		Vector3.new(74, 0.12, 58),
		CFrame.new(0, 0.48, 0),
		Color3.fromRGB(255, 140, 50),
		root,
		Enum.Material.Neon,
		{ canCollide = false }
	)

	local sign = part(
		"LotSign",
		Vector3.new(28, 6, 1.2),
		CFrame.new(0, 9, -32),
		Color3.fromRGB(16, 12, 22),
		root,
		Enum.Material.SmoothPlastic
	)
	part("LotSignNeon", Vector3.new(28.4, 0.4, 1.4), CFrame.new(0, 12.2, -32), Theme.hot, root, Enum.Material.Neon)
	guiLabel(sign, "HOT LOT", Theme.hot, Vector2.new(420, 90), Vector3.new(0, 0, 0))
	local sub = part("Tagline", Vector3.new(22, 2.2, 0.6), CFrame.new(0, 5.6, -31.4), Color3.fromRGB(18, 14, 24), root)
	guiLabel(sub, "STEAL  ·  STASH  ·  GIFT", Theme.text, Vector2.new(460, 48), Vector3.new(0, 0, 0))

	-- Parking lines + stalls
	local stalls: { Stall } = {}
	local cols, rows = 4, 2
	local gapX, gapZ = 14, 18
	local originX = -((cols - 1) * gapX) / 2
	local originZ = -((rows - 1) * gapZ) / 2
	local n = 0
	for row = 0, rows - 1 do
		for col = 0, cols - 1 do
			n += 1
			local x = originX + col * gapX
			local z = originZ + row * gapZ
			local cf = CFrame.new(x, 0.7, z)
			part(
				"Stall" .. n,
				Vector3.new(8.5, 0.08, 14),
				cf,
				Color3.fromRGB(110, 110, 122),
				root,
				Enum.Material.Concrete
			)
			part(
				"StallLine" .. n,
				Vector3.new(8.7, 0.1, 0.18),
				cf * CFrame.new(0, 0.06, -6.8),
				Color3.fromRGB(240, 240, 250),
				root,
				Enum.Material.SmoothPlastic,
				{ canCollide = false }
			)
			table.insert(stalls, { index = n, cframe = cf * CFrame.new(0, 0.2, 0), occupied = nil })
		end
	end

	-- Lamp posts around the lot
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		local pos = Vector3.new(math.sin(a) * 42, 0, math.cos(a) * 36)
		local pole = part("Lamp" .. i, Vector3.new(0.5, 14, 0.5), CFrame.new(pos + Vector3.new(0, 7, 0)), Color3.fromRGB(24, 24, 28), root, Enum.Material.Metal)
		local head = part("LampHead" .. i, Vector3.new(2.4, 0.6, 2.4), CFrame.new(pos + Vector3.new(0, 14.2, 0)), if i % 2 == 0 then Theme.hot else Theme.night, root, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Brightness = 6
		light.Range = 55
		light.Color = Color3.fromRGB(255, 230, 190)
		light.Parent = head
		pole.CanCollide = true
	end

	local garages: { Garage } = {}
	local garageCount = 6
	for i = 1, garageCount do
		local a = ((i - 1) / garageCount) * math.pi * 2
		local r = Config.ringRadius + 22
		local pos = Vector3.new(math.sin(a) * r, 0, math.cos(a) * r)
		local look = Vector3.new(0, 0, 0)
		local origin = CFrame.new(pos, look)
		local folder = Instance.new("Folder")
		folder.Name = "Garage" .. i
		folder.Parent = root

		local palette = if i % 2 == 0 then Theme.night else Theme.hot

		part("Slab", Vector3.new(28, 1, 32), origin * CFrame.new(0, 0.5, 0), Color3.fromRGB(78, 76, 88), folder, Enum.Material.Concrete)
		part("Back", Vector3.new(28, 12, 1.2), origin * CFrame.new(0, 6.5, 15.4), Color3.fromRGB(70, 68, 82), folder)
		part("Left", Vector3.new(1.2, 12, 32), origin * CFrame.new(-13.4, 6.5, 0), Color3.fromRGB(74, 72, 86), folder)
		part("Right", Vector3.new(1.2, 12, 32), origin * CFrame.new(13.4, 6.5, 0), Color3.fromRGB(74, 72, 86), folder)
		part("Roof", Vector3.new(29, 0.8, 33), origin * CFrame.new(0, 12.6, 0), Color3.fromRGB(58, 56, 70), folder)
		local gLight = part("InteriorLight", Vector3.new(2, 0.4, 2), origin * CFrame.new(0, 11.8, 0), Color3.fromRGB(255, 230, 180), folder, Enum.Material.Neon, { canCollide = false })
		local pl = Instance.new("PointLight")
		pl.Brightness = 4
		pl.Range = 28
		pl.Color = Color3.fromRGB(255, 235, 200)
		pl.Parent = gLight
		part("RoofNeon", Vector3.new(26, 0.2, 0.4), origin * CFrame.new(0, 12.9, -8), palette, folder, Enum.Material.Neon, { canCollide = false })

		local pad = part("Pad", Vector3.new(16, 0.4, 10), origin * CFrame.new(0, 1.05, -6), palette, folder, Enum.Material.Neon)
		pad:SetAttribute("GarageIndex", i)
		guiLabel(pad, "STASH", Color3.fromRGB(20, 12, 8), Vector2.new(180, 48), Vector3.new(0, 1.2, 0))

		local door = part("Door", Vector3.new(16, 10, 0.6), origin * CFrame.new(0, 6, -16.2), Theme.ok, folder, Enum.Material.Glass, { transparency = 0.72 })
		door:SetAttribute("GarageIndex", i)

		local signP = part("Sign", Vector3.new(10, 2.4, 0.4), origin * CFrame.new(0, 11.2, -16.4), Color3.fromRGB(16, 12, 20), folder)
		guiLabel(signP, "GARAGE " .. i, palette, Vector2.new(240, 56), Vector3.new(0, 0, 0))

		-- Outside the garage, facing the lot — not buried in a dark box.
		local spawnCf = origin * CFrame.new(0, 5, -24)
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Size = Vector3.new(6, 1, 6)
		spawn.CFrame = origin * CFrame.new(0, 1.6, -24)
		spawn.Neutral = false
		spawn.Duration = 0
		spawn.Transparency = 0.4
		spawn.BrickColor = BrickColor.new("Bright orange")
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.Parent = folder

		local bays: { Bay } = {}
		for b = 1, Config.maxBays do
			local bx = -9 + (b - 1) * 6
			local bayCf = origin * CFrame.new(bx, 1.4, 10) * CFrame.Angles(0, math.pi, 0)
			part("BayMark" .. b, Vector3.new(5.2, 0.1, 9), origin * CFrame.new(bx, 1.02, 10), Color3.fromRGB(58, 56, 70), folder, Enum.Material.Concrete, { canCollide = false })
			table.insert(bays, { index = b, cframe = bayCf, car = nil })
		end

		table.insert(garages, {
			index = i,
			origin = origin,
			spawn = spawnCf,
			pad = pad,
			door = door,
			doorState = "Open",
			sign = signP,
			bays = bays,
			ownerUserId = 0,
			folder = folder,
		})
	end

	local lotSpawn = Instance.new("SpawnLocation")
	lotSpawn.Name = "LotSpawn"
	lotSpawn.Size = Vector3.new(10, 1, 10)
	lotSpawn.CFrame = CFrame.new(0, 1.5, 22)
	lotSpawn.Neutral = true
	lotSpawn.Duration = 0
	lotSpawn.Transparency = 0.25
	lotSpawn.BrickColor = BrickColor.new("Bright orange")
	lotSpawn.Anchored = true
	lotSpawn.CanCollide = false
	lotSpawn.Parent = root
	guiLabel(lotSpawn, "WALK INTO A CAR", Theme.hot, Vector2.new(420, 64), Vector3.new(0, 3, 0))

	-- Center light
	local moon = Instance.new("Part")
	moon.Name = "LotMoon"
	moon.Shape = Enum.PartType.Ball
	moon.Size = Vector3.new(8, 8, 8)
	moon.CFrame = CFrame.new(0, 48, -20)
	moon.Anchored = true
	moon.CanCollide = false
	moon.Material = Enum.Material.Neon
	moon.Color = Color3.fromRGB(255, 210, 160)
	moon.Parent = root
	local ml = Instance.new("PointLight")
	ml.Brightness = 3
	ml.Range = 140
	ml.Color = Color3.fromRGB(255, 230, 190)
	ml.Parent = moon

	return root, stalls, garages
end

function World.setDoor(garage: Garage, state: string)
	garage.doorState = state
	if state == "Locked" then
		garage.door.CanCollide = true
		garage.door.Transparency = 0.15
		garage.door.Color = Theme.warn
		garage.door.Material = Enum.Material.SmoothPlastic
	elseif state == "Friends" then
		garage.door.CanCollide = false
		garage.door.Transparency = 0.45
		garage.door.Color = Theme.friends
		garage.door.Material = Enum.Material.Glass
	else
		garage.door.CanCollide = false
		garage.door.Transparency = 0.72
		garage.door.Color = Theme.ok
		garage.door.Material = Enum.Material.Glass
	end
end

return World
