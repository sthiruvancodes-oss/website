--!strict
-- Assembles original Hot Lot cars from Blender-generated kits.
-- No real marques, kidney grilles, horseshoe grilles, or debadged copies.

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Cars = require(game:GetService("ReplicatedStorage").Shared.Cars)
local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)

local CarFactory = {}

local MATERIALS: { [string]: Enum.Material } = {
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Metal = Enum.Material.Metal,
	Glass = Enum.Material.Glass,
	Neon = Enum.Material.Neon,
	Rubber = Enum.Material.Rubber,
}

local function weldTo(part: BasePart, chassis: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = chassis
	w.Part1 = part
	w.Parent = part
end

function CarFactory.groundPose(at: CFrame, y: number?): CFrame
	local look = at.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	end
	local pos = Vector3.new(at.Position.X, y or 0.05, at.Position.Z)
	return CFrame.lookAt(pos, pos + flat.Unit)
end

local function kitColor(rgb: { number }): Color3
	return Color3.new(rgb[1], rgb[2], rgb[3])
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
	gui.Size = UDim2.fromOffset(260, 88)
	gui.StudsOffset = Vector3.new(0, 0.35, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 180
	gui.Adornee = att
	gui.LightInfluence = 0
	gui.Parent = model

	local pill = Instance.new("TextLabel")
	pill.Name = "Pill"
	pill.BackgroundTransparency = 0.08
	pill.Size = UDim2.new(1, 0, 0, 24)
	pill.Font = Theme.titleFont
	pill.TextSize = 16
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
	title.Position = UDim2.fromOffset(0, 26)
	title.Size = UDim2.new(1, 0, 0, 32)
	title.Font = Theme.titleFont
	title.TextSize = 24
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.25
	title.Parent = gui

	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromOffset(0, 58)
	sub.Size = UDim2.new(1, 0, 0, 24)
	sub.Font = Theme.monoFont
	sub.TextSize = 16
	sub.TextStrokeTransparency = 0.35
	sub.Parent = gui

	CarFactory.refreshBillboard(model)
end

local function makePart(kitPart: any, paint: Color3): BasePart
	local shape = kitPart.shape
	local part: BasePart
	if shape == "Wedge" then
		part = Instance.new("WedgePart")
	elseif shape == "CornerWedge" then
		part = Instance.new("CornerWedgePart")
	else
		local p = Instance.new("Part")
		if shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		elseif shape == "Ball" then
			p.Shape = Enum.PartType.Ball
		end
		part = p
	end
	part.Name = kitPart.name
	part.Size = Vector3.new(kitPart.size[1], kitPart.size[2], kitPart.size[3])
	local color = kitColor(kitPart.color)
	if kitPart.role == "body" then
		color = paint
	end
	part.Color = color
	part.Material = MATERIALS[kitPart.material] or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = kitPart.role == "wheel" or kitPart.role == "chassis"
	part.Massless = kitPart.role ~= "wheel" and kitPart.role ~= "chassis"
	part.CastShadow = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if kitPart.role == "body" then
		part.Reflectance = 0.16
	elseif kitPart.role == "glass" then
		part.Reflectance = 0.4
		part.Transparency = 0.32
	elseif kitPart.role == "chrome" then
		part.Reflectance = 0.28
	end
	part:SetAttribute("Role", kitPart.role)
	return part
end

function CarFactory.build(carId: string, rarity: string, uid: string, at: CFrame): Model
	local kit = Cars.kit(carId)
	assert(kit, "unknown car " .. carId)
	local paint = Cars.bodyColor(carId, rarity, nil)
	local stats = Config.drive[carId]
	assert(stats, "missing drive stats " .. carId)
	local floorY = if at.Position.Y >= 1.2 then 1.08 else 0.72
	local pose = CarFactory.groundPose(at, floorY)

	local model = Instance.new("Model")
	model.Name = kit.displayName
	model:SetAttribute("CarId", carId)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("Uid", uid)
	model:SetAttribute("State", "Lot")
	model:SetAttribute("OwnerUserId", 0)

	local chassis = Instance.new("Part")
	chassis.Name = "chassis"
	chassis.Size = Vector3.new(3.6, 0.3, 8)
	chassis.CFrame = pose * CFrame.new(0, 0.55, 0)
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

	for _, kitPart in kit.parts do
		local part = makePart(kitPart, paint)
		local rot = kitPart.rotation
		part.CFrame = pose
			* CFrame.new(kitPart.offset[1], kitPart.offset[2], kitPart.offset[3])
			* CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
		part.Parent = model
		weldTo(part, chassis)
		if kitPart.role == "light" and kitPart.material == "Neon" then
			local light = Instance.new("PointLight")
			light.Brightness = 1.2
			light.Range = 12
			light.Color = part.Color
			light.Parent = part
		end
	end

	local glow = Instance.new("Part")
	glow.Name = "Underglow"
	glow.Size = Vector3.new(4.2, 0.08, 8.4)
	glow.CFrame = pose * CFrame.new(0, 0.12, 0)
	glow.Color = Theme.rarityGlow[rarity] or Theme.hot
	glow.Material = Enum.Material.Neon
	glow.Transparency = 0.45
	glow.Anchored = true
	glow.CanCollide = false
	glow.Massless = true
	glow:SetAttribute("Role", "glow")
	glow.Parent = model
	weldTo(glow, chassis)

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = Vector3.new(2, 0.4, 2)
	seat.CFrame = pose * CFrame.new(kit.seatOffset[1], kit.seatOffset[2], kit.seatOffset[3])
	seat.MaxSpeed = stats.maxSpeed
	seat.Torque = stats.torque
	seat.TurnSpeed = stats.turn
	seat.HeadsUpDisplay = false
	seat.CanCollide = false
	seat.Massless = false
	seat.Anchored = true
	seat.Transparency = 1
	seat.Disabled = false
	seat.CustomPhysicalProperties = PhysicalProperties.new(1.4, 0.5, 0.2, 1, 1)
	seat.Parent = model
	weldTo(seat, chassis)

	local hit = Instance.new("Part")
	hit.Name = "StealHitbox"
	hit.Size = Vector3.new(10, 8, 16)
	hit.CFrame = pose * CFrame.new(0, 1.6, 0)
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
	prompt.MaxActivationDistance = 18
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Default
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.UIOffset = Vector2.new(0, 80)
	prompt.Parent = chassis

	nameplate(model, kit.promptHeight, rarity)

	local outline = Instance.new("Highlight")
	outline.Name = "RarityOutline"
	outline.FillTransparency = 1
	outline.OutlineTransparency = 0.2
	outline.OutlineColor = Theme.rarityColor(rarity)
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model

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
	local root = model:FindFirstChild("DriveSeat") or model.PrimaryPart
	if root and root:IsA("BasePart") then
		pcall(function()
			root:SetNetworkOwner(player)
		end)
	end
end

return CarFactory
