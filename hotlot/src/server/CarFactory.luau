--!strict
-- Hand-built original silhouettes. Saturated colors, headlights, rarity outline.
-- Not kit-zfighting cubes. Not real marques.

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Cars = require(game:GetService("ReplicatedStorage").Shared.Cars)
local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)

local CarFactory = {}

local function weldTo(part: BasePart, chassis: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = chassis
	w.Part1 = part
	w.Parent = part
end

local function add(
	model: Model,
	chassis: BasePart,
	name: string,
	size: Vector3,
	offset: Vector3,
	color: Color3,
	role: string,
	opts: { [string]: any }?
): BasePart
	local shape = if opts then opts.shape else nil
	local part: BasePart
	if shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local p = Instance.new("Part")
		if shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		elseif shape == "Ball" then
			p.Shape = Enum.PartType.Ball
		end
		part = p
	end
	part.Name = name
	part.Size = size
	part.CFrame = chassis.CFrame * CFrame.new(offset) * ((opts and opts.rot) or CFrame.identity)
	part.Color = color
	part.Material = (opts and opts.material) or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = (opts and opts.collide) == true
	part.Massless = role ~= "wheel"
	part.CastShadow = role ~= "wheel"
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Reflectance = (opts and opts.reflect) or (if role == "body" then 0.14 else 0)
	if opts and opts.transparency then
		part.Transparency = opts.transparency
	end
	part:SetAttribute("Role", role)
	part.Parent = model
	weldTo(part, chassis)
	return part
end

local function wheels(model: Model, chassis: BasePart, track: number, wheelbase: number, radius: number, width: number)
	local d = radius * 2
	local y = 0.22
	for i, pos in { Vector3.new(-track, y, -wheelbase), Vector3.new(track, y, -wheelbase), Vector3.new(-track, y, wheelbase), Vector3.new(track, y, wheelbase) } do
		add(model, chassis, "wheel" .. i, Vector3.new(width, d, d), pos, Color3.fromRGB(18, 18, 22), "wheel", {
			shape = "Cylinder",
			collide = true,
		})
		add(model, chassis, "hub" .. i, Vector3.new(width + 0.08, d * 0.45, d * 0.45), pos, Color3.fromRGB(240, 240, 245), "chrome", {
			shape = "Cylinder",
			material = Enum.Material.Metal,
			reflect = 0.25,
		})
	end
end

local function headlight(model: Model, chassis: BasePart, name: string, offset: Vector3, size: Vector3, color: Color3)
	local lamp = add(model, chassis, name, size, offset, color, "light", {
		material = Enum.Material.Neon,
	})
	local light = Instance.new("PointLight")
	light.Brightness = 2.8
	light.Range = 22
	light.Color = Color3.fromRGB(255, 240, 200)
	light.Parent = lamp
	return lamp
end

function CarFactory.applyLivery(model: Model, color: Color3)
	for _, inst in model:GetDescendants() do
		if inst:IsA("BasePart") and inst:GetAttribute("Role") == "body" then
			inst.Color = color
		end
	end
	model:SetAttribute("LiveryColor", color:ToHex())
end

function CarFactory.refreshBillboard(model: Model)
	local gui = model:FindFirstChild("Nameplate")
	if not (gui and gui:IsA("BillboardGui")) then
		return
	end
	local rarity = model:GetAttribute("Rarity") :: string
	local carId = model:GetAttribute("CarId") :: string
	local income = Cars.income(carId, rarity)
	local title = gui:FindFirstChild("Title")
	local sub = gui:FindFirstChild("Sub")
	local pill = gui:FindFirstChild("Pill")
	if title and title:IsA("TextLabel") then
		title.Text = Cars.displayName(carId)
	end
	if sub and sub:IsA("TextLabel") then
		sub.Text = "E  STEAL   " .. Format.income(income)
		sub.TextColor3 = Theme.cash
	end
	if pill and pill:IsA("TextLabel") then
		pill.Text = string.upper(rarity)
		pill.TextColor3 = Theme.rarityColor(rarity)
		pill.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
	end
end

local function nameplate(model: Model, height: number, rarity: string)
	local chassis = model.PrimaryPart :: BasePart
	local att = Instance.new("Attachment")
	att.Name = "PlateAtt"
	att.Position = Vector3.new(0, height, 0)
	att.Parent = chassis

	local gui = Instance.new("BillboardGui")
	gui.Name = "Nameplate"
	gui.Size = UDim2.fromOffset(280, 96)
	gui.StudsOffset = Vector3.new(0, 0.4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 220
	gui.Adornee = att
	gui.LightInfluence = 0
	gui.Parent = model

	local pill = Instance.new("TextLabel")
	pill.Name = "Pill"
	pill.BackgroundTransparency = 0.05
	pill.Size = UDim2.new(1, 0, 0, 26)
	pill.Font = Theme.titleFont
	pill.TextSize = 18
	pill.Text = "LOT"
	pill.Parent = gui
	local c1 = Instance.new("UICorner")
	c1.CornerRadius = UDim.new(0, 10)
	c1.Parent = pill
	local s1 = Instance.new("UIStroke")
	s1.Thickness = 2
	s1.Color = Theme.rarityColor(rarity)
	s1.Parent = pill

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(0, 28)
	title.Size = UDim2.new(1, 0, 0, 36)
	title.Font = Theme.titleFont
	title.TextSize = 26
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.2
	title.Parent = gui

	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromOffset(0, 64)
	sub.Size = UDim2.new(1, 0, 0, 28)
	sub.Font = Theme.monoFont
	sub.TextSize = 18
	sub.TextStrokeTransparency = 0.3
	sub.Parent = gui

	CarFactory.refreshBillboard(model)
end

local function silhouette(model: Model, chassis: BasePart, carId: string, paint: Color3)
	local dark = Color3.fromRGB(20, 22, 26)
	local glass = Color3.fromRGB(140, 210, 230)
	local chrome = Color3.fromRGB(230, 232, 240)
	local lamp = Color3.fromRGB(255, 245, 180)
	local tail = Color3.fromRGB(255, 55, 50)

	if carId == "Pint" then
		-- Tall short hatch. Round kettle lamps.
		add(model, chassis, "body", Vector3.new(5.2, 1.5, 7.6), Vector3.new(0, 0.55, 0.15), paint, "body")
		add(model, chassis, "cabin", Vector3.new(4.8, 1.7, 4.6), Vector3.new(0, 2.05, 0.55), paint, "body")
		add(model, chassis, "roof", Vector3.new(4.4, 0.22, 4.0), Vector3.new(0, 2.95, 0.55), paint, "body")
		add(model, chassis, "glassF", Vector3.new(4.2, 1.35, 0.12), Vector3.new(0, 2.05, -1.75), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.25,
			reflect = 0.2,
		})
		add(model, chassis, "glassS", Vector3.new(0.1, 1.2, 3.6), Vector3.new(-2.42, 2.05, 0.5), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.28,
		})
		add(model, chassis, "glassS2", Vector3.new(0.1, 1.2, 3.6), Vector3.new(2.42, 2.05, 0.5), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.28,
		})
		add(model, chassis, "hatch", Vector3.new(4.2, 1.2, 0.12), Vector3.new(0, 2.0, 2.8), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.28,
		})
		add(model, chassis, "mirrorL", Vector3.new(0.22, 0.28, 0.5), Vector3.new(-2.55, 1.45, -1.7), paint, "body")
		add(model, chassis, "mirrorR", Vector3.new(0.22, 0.28, 0.5), Vector3.new(2.55, 1.45, -1.7), paint, "body")
		add(model, chassis, "bumperF", Vector3.new(5.0, 0.4, 0.4), Vector3.new(0, 0.05, -3.9), chrome, "chrome", { material = Enum.Material.Metal })
		add(model, chassis, "bumperR", Vector3.new(5.0, 0.4, 0.4), Vector3.new(0, 0.05, 4.05), chrome, "chrome", { material = Enum.Material.Metal })
		headlight(model, chassis, "lampL", Vector3.new(-1.45, 0.45, -3.95), Vector3.new(0.9, 0.9, 0.28), lamp)
		headlight(model, chassis, "lampR", Vector3.new(1.45, 0.45, -3.95), Vector3.new(0.9, 0.9, 0.28), lamp)
		add(model, chassis, "tailL", Vector3.new(1.1, 0.4, 0.16), Vector3.new(-1.5, 0.55, 4.1), tail, "light", { material = Enum.Material.Neon })
		add(model, chassis, "tailR", Vector3.new(1.1, 0.4, 0.16), Vector3.new(1.5, 0.55, 4.1), tail, "light", { material = Enum.Material.Neon })
		wheels(model, chassis, 2.15, 2.35, 0.78, 0.48)
	elseif carId == "Thunder" then
		-- Long hood, short deck, wide hips.
		add(model, chassis, "hood", Vector3.new(5.8, 1.15, 6.4), Vector3.new(0, 0.45, -3.1), paint, "body")
		add(model, chassis, "cabin", Vector3.new(5.5, 1.7, 4.4), Vector3.new(0, 1.35, 1.5), paint, "body")
		add(model, chassis, "roof", Vector3.new(5.0, 0.2, 3.4), Vector3.new(0, 2.25, 1.55), paint, "body")
		add(model, chassis, "deck", Vector3.new(5.8, 1.05, 2.8), Vector3.new(0, 0.5, 4.85), paint, "body")
		add(model, chassis, "hipL", Vector3.new(0.7, 1.1, 3.2), Vector3.new(-3.15, 0.4, 4.4), paint, "body")
		add(model, chassis, "hipR", Vector3.new(0.7, 1.1, 3.2), Vector3.new(3.15, 0.4, 4.4), paint, "body")
		add(model, chassis, "scoop", Vector3.new(1.5, 0.22, 2.2), Vector3.new(0, 1.12, -2.4), dark, "trim")
		add(model, chassis, "glassF", Vector3.new(5.0, 1.35, 0.12), Vector3.new(0, 1.4, -0.65), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.22,
			reflect = 0.25,
		})
		add(model, chassis, "glassS", Vector3.new(0.1, 1.15, 3.2), Vector3.new(-2.78, 1.4, 1.5), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.28,
		})
		add(model, chassis, "glassS2", Vector3.new(0.1, 1.15, 3.2), Vector3.new(2.78, 1.4, 1.5), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.28,
		})
		add(model, chassis, "mirrorL", Vector3.new(0.25, 0.3, 0.55), Vector3.new(-2.9, 1.15, -0.5), paint, "body")
		add(model, chassis, "mirrorR", Vector3.new(0.25, 0.3, 0.55), Vector3.new(2.9, 1.15, -0.5), paint, "body")
		add(model, chassis, "bumperF", Vector3.new(6.0, 0.45, 0.45), Vector3.new(0, -0.05, -6.4), chrome, "chrome", { material = Enum.Material.Metal })
		add(model, chassis, "bumperR", Vector3.new(6.4, 0.45, 0.45), Vector3.new(0, -0.05, 6.35), chrome, "chrome", { material = Enum.Material.Metal })
		headlight(model, chassis, "lampL1", Vector3.new(-2.05, 0.45, -6.35), Vector3.new(1.4, 0.32, 0.18), lamp)
		headlight(model, chassis, "lampL2", Vector3.new(-2.05, 0.08, -6.35), Vector3.new(1.4, 0.28, 0.18), lamp)
		headlight(model, chassis, "lampR1", Vector3.new(2.05, 0.45, -6.35), Vector3.new(1.4, 0.32, 0.18), lamp)
		headlight(model, chassis, "lampR2", Vector3.new(2.05, 0.08, -6.35), Vector3.new(1.4, 0.28, 0.18), lamp)
		add(model, chassis, "bar", Vector3.new(2.0, 0.5, 0.12), Vector3.new(0, 0.25, -6.32), Color3.fromRGB(255, 200, 60), "trim", { material = Enum.Material.Neon })
		add(model, chassis, "tailL", Vector3.new(1.7, 0.38, 0.16), Vector3.new(-2.3, 0.55, 6.35), tail, "light", { material = Enum.Material.Neon })
		add(model, chassis, "tailR", Vector3.new(1.7, 0.38, 0.16), Vector3.new(2.3, 0.55, 6.35), tail, "light", { material = Enum.Material.Neon })
		wheels(model, chassis, 2.55, 3.6, 0.88, 0.55)
	elseif carId == "Dart" then
		-- Low wedge, cabin rear, one slash lamp (not kidneys).
		add(model, chassis, "floor", Vector3.new(5.8, 0.45, 12.6), Vector3.new(0, 0.05, 0.4), paint, "body")
		add(model, chassis, "hood", Vector3.new(5.6, 1.15, 6.2), Vector3.new(0, 0.7, -2.5), paint, "body", {
			shape = "Wedge",
			rot = CFrame.Angles(0, math.pi, 0),
		})
		add(model, chassis, "cabin", Vector3.new(5.2, 1.15, 3.6), Vector3.new(0, 1.05, 2.0), paint, "body")
		add(model, chassis, "canopy", Vector3.new(4.4, 0.35, 2.6), Vector3.new(0, 1.75, 1.85), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.2,
			reflect = 0.3,
		})
		add(model, chassis, "glassF", Vector3.new(4.6, 1.0, 0.1), Vector3.new(0, 1.15, 0.15), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.2,
		})
		add(model, chassis, "tail", Vector3.new(5.9, 0.95, 2.4), Vector3.new(0, 0.45, 5.2), paint, "body")
		add(model, chassis, "wing", Vector3.new(5.4, 0.12, 0.7), Vector3.new(0, 1.35, 5.55), Color3.fromRGB(255, 140, 40), "trim", { material = Enum.Material.Neon })
		add(model, chassis, "skirtL", Vector3.new(0.18, 0.18, 10), Vector3.new(-2.95, 0.05, 0.3), Color3.fromRGB(255, 140, 40), "trim", { material = Enum.Material.Neon })
		add(model, chassis, "skirtR", Vector3.new(0.18, 0.18, 10), Vector3.new(2.95, 0.05, 0.3), Color3.fromRGB(255, 140, 40), "trim", { material = Enum.Material.Neon })
		add(model, chassis, "mirrorL", Vector3.new(0.2, 0.22, 0.45), Vector3.new(-2.7, 1.15, 0.4), paint, "body")
		add(model, chassis, "mirrorR", Vector3.new(0.2, 0.22, 0.45), Vector3.new(2.7, 1.15, 0.4), paint, "body")
		headlight(model, chassis, "slash", Vector3.new(0, 0.35, -5.95), Vector3.new(5.2, 0.18, 0.16), Color3.fromRGB(120, 220, 255))
		add(model, chassis, "tailBar", Vector3.new(5.4, 0.2, 0.14), Vector3.new(0, 0.55, 6.45), Color3.fromRGB(255, 70, 140), "light", { material = Enum.Material.Neon })
		wheels(model, chassis, 2.45, 3.4, 0.72, 0.5)
	else
		-- Boxhaul Loaf — one-box van.
		add(model, chassis, "box", Vector3.new(6.4, 3.4, 10.8), Vector3.new(0, 1.55, 0.35), paint, "body")
		add(model, chassis, "roof", Vector3.new(6.2, 0.22, 10.4), Vector3.new(0, 3.35, 0.35), Color3.fromRGB(250, 245, 230), "body")
		add(model, chassis, "snub", Vector3.new(6.2, 1.6, 1.5), Vector3.new(0, 0.65, -5.7), paint, "body")
		add(model, chassis, "glassF", Vector3.new(5.4, 2.1, 0.12), Vector3.new(0, 1.85, -5.1), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.22,
			reflect = 0.2,
		})
		add(model, chassis, "glassL", Vector3.new(0.1, 1.5, 8.2), Vector3.new(-3.22, 1.95, 0.2), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.28,
		})
		add(model, chassis, "glassR", Vector3.new(0.1, 1.5, 8.2), Vector3.new(3.22, 1.95, 0.2), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.28,
		})
		add(model, chassis, "glassB", Vector3.new(5.2, 1.7, 0.12), Vector3.new(0, 1.9, 5.8), glass, "glass", {
			material = Enum.Material.Glass,
			transparency = 0.25,
		})
		add(model, chassis, "rackL", Vector3.new(0.16, 0.16, 7.5), Vector3.new(-1.7, 3.55, 0.3), dark, "trim")
		add(model, chassis, "rackR", Vector3.new(0.16, 0.16, 7.5), Vector3.new(1.7, 3.55, 0.3), dark, "trim")
		add(model, chassis, "mirrorL", Vector3.new(0.28, 0.32, 0.55), Vector3.new(-3.3, 1.7, -4.6), paint, "body")
		add(model, chassis, "mirrorR", Vector3.new(0.28, 0.32, 0.55), Vector3.new(3.3, 1.7, -4.6), paint, "body")
		add(model, chassis, "bumperF", Vector3.new(6.4, 0.5, 0.45), Vector3.new(0, 0.0, -6.5), chrome, "chrome", { material = Enum.Material.Metal })
		add(model, chassis, "bumperR", Vector3.new(6.5, 0.5, 0.45), Vector3.new(0, 0.0, 6.0), chrome, "chrome", { material = Enum.Material.Metal })
		headlight(model, chassis, "lampL", Vector3.new(-2.15, 0.55, -6.4), Vector3.new(1.2, 0.7, 0.22), lamp)
		headlight(model, chassis, "lampR", Vector3.new(2.15, 0.55, -6.4), Vector3.new(1.2, 0.7, 0.22), lamp)
		add(model, chassis, "tailL", Vector3.new(1.4, 0.9, 0.16), Vector3.new(-2.3, 0.7, 6.0), tail, "light", { material = Enum.Material.Neon })
		add(model, chassis, "tailR", Vector3.new(1.4, 0.9, 0.16), Vector3.new(2.3, 0.7, 6.0), tail, "light", { material = Enum.Material.Neon })
		wheels(model, chassis, 2.5, 3.2, 0.82, 0.5)
	end
end

function CarFactory.build(carId: string, rarity: string, uid: string, at: CFrame): Model
	local kit = Cars.kit(carId)
	assert(kit, "unknown car " .. carId)
	local paint = Cars.bodyColor(carId, rarity, nil)
	local stats = Config.drive[carId]

	local model = Instance.new("Model")
	model.Name = kit.displayName
	model:SetAttribute("CarId", carId)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("Uid", uid)
	model:SetAttribute("State", "Lot")
	model:SetAttribute("OwnerUserId", 0)

	local chassis = Instance.new("Part")
	chassis.Name = "chassis"
	chassis.Size = Vector3.new(4.2, 0.4, 7.2)
	chassis.CFrame = at * CFrame.new(0, 0.72, 0)
	chassis.Color = Color3.fromRGB(24, 24, 28)
	chassis.Material = Enum.Material.Metal
	chassis.Transparency = 1
	chassis.Anchored = true
	chassis.CanCollide = true
	chassis.Massless = false
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.6, 0.2, 1, 1)
	chassis:SetAttribute("Role", "chassis")
	chassis.Parent = model
	model.PrimaryPart = chassis
	local gyro = Instance.new("BodyGyro")
	gyro.Name = "KeepUpright"
	gyro.MaxTorque = Vector3.new(4e5, 0, 4e5)
	gyro.P = 8000
	gyro.D = 500
	gyro.CFrame = chassis.CFrame
	gyro.Parent = chassis

	silhouette(model, chassis, carId, paint)

	local glow = add(
		model,
		chassis,
		"Underglow",
		Vector3.new(4.6, 0.12, 7.4),
		Vector3.new(0, -0.32, 0),
		Theme.rarityGlow[rarity] or Theme.hot,
		"glow",
		{ material = Enum.Material.Neon }
	)
	glow.Transparency = 0.15

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = Vector3.new(2, 0.4, 2)
	local seatY = if carId == "Loaf" then 2.1 elseif carId == "Dart" then 1.35 else 1.7
	local seatZ = if carId == "Thunder" then 1.4 elseif carId == "Dart" then 1.8 elseif carId == "Loaf" then -2.2 else 0.3
	seat.CFrame = chassis.CFrame * CFrame.new(0, seatY, seatZ)
	seat.MaxSpeed = stats.maxSpeed
	seat.Torque = stats.torque
	seat.TurnSpeed = stats.turn
	seat.HeadsUpDisplay = false
	seat.CanCollide = true
	seat.Massless = false
	seat.Anchored = true
	seat.Transparency = 1
	seat.Disabled = false
	seat.CustomPhysicalProperties = PhysicalProperties.new(1.4, 0.5, 0.2, 1, 1)
	seat.Parent = model
	weldTo(seat, chassis)
	model.PrimaryPart = seat

	local hit = Instance.new("Part")
	hit.Name = "StealHitbox"
	hit.Size = Vector3.new(10, 8, 16)
	hit.CFrame = chassis.CFrame * CFrame.new(0, 1.5, 0)
	hit.Transparency = 1
	hit.CanCollide = false
	hit.Massless = true
	hit.Anchored = true
	hit.CanQuery = true
	hit.CanTouch = true
	hit.Parent = model
	weldTo(hit, chassis)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StealPrompt"
	prompt.ActionText = "STEAL"
	prompt.ObjectText = kit.displayName .. "  ·  " .. string.upper(rarity)
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 22
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Default
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.UIOffset = Vector2.new(0, 80)
	prompt.Parent = chassis

	local heights = { Pint = 4.4, Thunder = 4.0, Dart = 3.4, Loaf = 5.6 }
	nameplate(model, heights[carId] or 4.2, rarity)

	local outline = Instance.new("Highlight")
	outline.Name = "RarityOutline"
	outline.FillColor = paint
	outline.FillTransparency = 0.72
	outline.OutlineTransparency = 0.05
	outline.OutlineColor = Theme.rarityColor(rarity)
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	outline.Parent = model

	model:PivotTo(at * CFrame.new(0, 0.72, 0))
	model.Parent = workspace:WaitForChild("HotLotWorld"):WaitForChild("Cars")
	return model
end

function CarFactory.setAnchored(model: Model, anchored: boolean)
	for _, inst in model:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = anchored
		end
	end
end

function CarFactory.setOwner(model: Model, player: Player)
	local root = model.PrimaryPart or model:FindFirstChild("DriveSeat")
	if root and root:IsA("BasePart") then
		pcall(function()
			root:SetNetworkOwner(player)
		end)
	end
end

return CarFactory
