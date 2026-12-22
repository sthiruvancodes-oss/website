--!strict

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Cars = require(game:GetService("ReplicatedStorage").Shared.Cars)
local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)

local CarFactory = {}

local MATERIALS: { [string]: Enum.Material } = {
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Metal = Enum.Material.Metal,
	Glass = Enum.Material.Glass,
	Rubber = Enum.Material.SmoothPlastic,
	Neon = Enum.Material.Neon,
}

local function rads(rot: { number }): CFrame
	return CFrame.Angles(math.rad(rot[1] or 0), math.rad(rot[2] or 0), math.rad(rot[3] or 0))
end

local function makeBase(shape: string): BasePart
	if shape == "Wedge" then
		return Instance.new("WedgePart")
	end
	local p = Instance.new("Part")
	if shape == "Cylinder" then
		p.Shape = Enum.PartType.Cylinder
	elseif shape == "Ball" then
		p.Shape = Enum.PartType.Ball
	else
		p.Shape = Enum.PartType.Block
	end
	return p
end

local function weldTo(part: BasePart, chassis: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = chassis
	w.Part1 = part
	w.Parent = part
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
		sub.Text = Format.income(income)
		sub.TextColor3 = Theme.cash
	end
	if pill and pill:IsA("TextLabel") then
		pill.Text = string.upper(rarity)
		pill.TextColor3 = Theme.rarityColor(rarity)
		pill.BackgroundColor3 = Color3.fromRGB(10, 8, 16)
	end
end

local function nameplate(model: Model, height: number)
	local att = Instance.new("Attachment")
	att.Name = "PlateAtt"
	att.Position = Vector3.new(0, height + 0.6, 0)
	local chassis = model.PrimaryPart
	if chassis then
		att.Parent = chassis
	else
		att.Parent = model
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Nameplate"
	gui.Size = UDim2.fromOffset(220, 78)
	gui.StudsOffset = Vector3.new(0, 0.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 90
	gui.Adornee = att
	gui.Parent = model

	local pill = Instance.new("TextLabel")
	pill.Name = "Pill"
	pill.BackgroundTransparency = 0.15
	pill.Size = UDim2.new(1, 0, 0, 22)
	pill.Position = UDim2.fromOffset(0, 0)
	pill.Font = Theme.titleFont
	pill.TextSize = 16
	pill.Text = "LOT"
	pill.Parent = gui
	local c1 = Instance.new("UICorner")
	c1.CornerRadius = UDim.new(0, 8)
	c1.Parent = pill
	local s1 = Instance.new("UIStroke")
	s1.Thickness = 2
	s1.Color = Theme.stroke
	s1.Parent = pill

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(0, 22)
	title.Size = UDim2.new(1, 0, 0, 32)
	title.Font = Theme.titleFont
	title.TextSize = 22
	title.TextColor3 = Theme.text
	title.TextStrokeTransparency = 0.4
	title.Parent = gui

	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromOffset(0, 50)
	sub.Size = UDim2.new(1, 0, 0, 24)
	sub.Font = Theme.monoFont
	sub.TextSize = 16
	sub.Parent = gui

	CarFactory.refreshBillboard(model)
end

function CarFactory.build(carId: string, rarity: string, uid: string, at: CFrame): Model
	local kit = Cars.kit(carId)
	assert(kit, "unknown car " .. carId)

	local model = Instance.new("Model")
	model.Name = kit.displayName
	model:SetAttribute("CarId", carId)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("Uid", uid)
	model:SetAttribute("State", "Lot")
	model:SetAttribute("OwnerUserId", 0)

	local chassis: BasePart? = nil
	local bodyColor = Cars.bodyColor(carId, rarity, nil)

	for _, spec in kit.parts do
		local part = makeBase(spec.shape)
		part.Name = spec.name
		part.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
		part.Anchored = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CastShadow = spec.role ~= "wheel"
		part:SetAttribute("Role", spec.role)
		part:SetAttribute("KitColor", Color3.new(spec.color[1], spec.color[2], spec.color[3]):ToHex())

		if spec.role == "body" then
			part.Color = bodyColor
			part.Material = Enum.Material.SmoothPlastic
		elseif spec.role == "glass" then
			part.Color = Color3.new(spec.color[1], spec.color[2], spec.color[3])
			part.Material = Enum.Material.Glass
			part.Transparency = 0.35
			part.Reflectance = 0.15
		elseif spec.role == "light" then
			part.Color = Color3.new(spec.color[1], spec.color[2], spec.color[3])
			part.Material = Enum.Material.Neon
		elseif spec.role == "wheel" then
			part.Color = Color3.fromRGB(22, 22, 24)
			part.Material = Enum.Material.SmoothPlastic
		else
			part.Color = Color3.new(spec.color[1], spec.color[2], spec.color[3])
			part.Material = MATERIALS[spec.material] or Enum.Material.SmoothPlastic
		end

		local offset = Vector3.new(spec.offset[1], spec.offset[2], spec.offset[3])
		local rot = rads(spec.rotation)
		-- Roblox Cylinder axis is +X. Blender kit rotations are not 1:1.
		if spec.shape == "Cylinder" then
			if spec.role == "light" then
				part.Size = Vector3.new(spec.size[3], spec.size[1], spec.size[2])
				rot = CFrame.Angles(0, math.rad(90), 0)
			else
				rot = CFrame.identity
			end
		end
		part.CFrame = at * CFrame.new(offset) * rot
		part.CanCollide = spec.role == "chassis"
		part.Massless = spec.role ~= "chassis"
		part.Parent = model

		if spec.role == "chassis" then
			chassis = part
			model.PrimaryPart = part
		end
	end

	assert(chassis, "kit missing chassis")

	local glow = Instance.new("Part")
	glow.Name = "Underglow"
	glow.Size = Vector3.new(chassis.Size.X * 0.9, 0.12, chassis.Size.Z * 0.9)
	glow.CFrame = chassis.CFrame * CFrame.new(0, -0.28, 0)
	glow.Color = Theme.rarityGlow[rarity] or Theme.hot
	glow.Material = Enum.Material.Neon
	glow.CanCollide = false
	glow.Massless = true
	glow.Anchored = true
	glow:SetAttribute("Role", "glow")
	glow.Parent = model

	local stats = Config.drive[carId]
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = Vector3.new(2, 0.5, 2)
	seat.CFrame = at * CFrame.new(kit.seatOffset[1], kit.seatOffset[2], kit.seatOffset[3])
	seat.MaxSpeed = stats.maxSpeed
	seat.Torque = stats.torque
	seat.TurnSpeed = stats.turn
	seat.HeadsUpDisplay = false
	seat.CanCollide = false
	seat.Massless = true
	seat.Anchored = true
	seat.Transparency = 1
	seat.Parent = model

	for _, inst in model:GetChildren() do
		if inst:IsA("BasePart") and inst ~= chassis then
			weldTo(inst, chassis)
		end
	end

	chassis.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.4, 0.2, 1, 1)

	local promptPart = Instance.new("Part")
	promptPart.Name = "PromptAnchor"
	promptPart.Size = Vector3.new(1, 1, 1)
	promptPart.Transparency = 1
	promptPart.CanCollide = false
	promptPart.Massless = true
	promptPart.Anchored = true
	promptPart.CFrame = chassis.CFrame * CFrame.new(0, kit.promptHeight, 0)
	promptPart.Parent = model
	weldTo(promptPart, chassis)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StealPrompt"
	prompt.ActionText = "STEAL"
	prompt.ObjectText = kit.displayName .. "  ·  " .. string.upper(rarity)
	prompt.HoldDuration = Config.promptHold
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = promptPart

	nameplate(model, kit.promptHeight)

	model:PivotTo(at)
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

return CarFactory
