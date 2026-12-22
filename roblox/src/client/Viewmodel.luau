--!nonstrict

local RunService = game:GetService("RunService")

local Viewmodel = {}

local model: Model? = nil
local gunId = "Ashwood"
local ads = 0
local recoil = 0
local swayX, swayY = 0, 0
local bob = 0
local hidden = false

local function part(parent, name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Parent = parent
	return p
end

local function buildAshwood(parent: Model)
	local gun = Color3.fromRGB(42, 46, 48)
	local olive = Color3.fromRGB(78, 82, 64)
	local copper = Color3.fromRGB(132, 96, 62)
	local glass = Color3.fromRGB(40, 70, 58)

	part(parent, "Receiver", Vector3.new(0.42, 0.42, 1.55), CFrame.new(0, 0, 0), gun, Enum.Material.Metal)
	part(parent, "Barrel", Vector3.new(0.16, 0.16, 2.1), CFrame.new(0, 0.04, -1.55), gun, Enum.Material.Metal)
	part(parent, "Handguard", Vector3.new(0.38, 0.32, 1.2), CFrame.new(0, -0.02, -0.85), olive)
	part(parent, "Stock", Vector3.new(0.28, 0.36, 1.05), CFrame.new(0, -0.08, 1.15), olive)
	part(parent, "StockPad", Vector3.new(0.32, 0.55, 0.18), CFrame.new(0, -0.18, 1.68), Color3.fromRGB(28, 28, 30))
	part(parent, "Mag", Vector3.new(0.28, 0.85, 0.42), CFrame.new(0, -0.55, 0.15), gun, Enum.Material.Metal)
	part(parent, "Grip", Vector3.new(0.24, 0.7, 0.28), CFrame.new(0, -0.5, 0.45) * CFrame.Angles(math.rad(18), 0, 0), olive)
	part(parent, "OpticBase", Vector3.new(0.22, 0.12, 0.7), CFrame.new(0, 0.28, -0.15), copper, Enum.Material.Metal)
	part(parent, "Optic", Vector3.new(0.28, 0.28, 0.85), CFrame.new(0, 0.5, -0.1), Color3.fromRGB(28, 32, 30), Enum.Material.Metal)
	part(parent, "Lens", Vector3.new(0.2, 0.2, 0.08), CFrame.new(0, 0.5, -0.52), glass, Enum.Material.Glass).Transparency = 0.35
	part(parent, "Muzzle", Vector3.new(0.22, 0.22, 0.28), CFrame.new(0, 0.04, -2.65), copper, Enum.Material.Metal)
end

local function buildKestrel(parent: Model)
	local gun = Color3.fromRGB(36, 38, 40)
	part(parent, "Slide", Vector3.new(0.28, 0.28, 0.95), CFrame.new(0, 0.08, -0.15), gun, Enum.Material.Metal)
	part(parent, "Barrel", Vector3.new(0.12, 0.12, 0.7), CFrame.new(0, 0.1, -0.7), gun, Enum.Material.Metal)
	part(parent, "Grip", Vector3.new(0.26, 0.7, 0.28), CFrame.new(0, -0.38, 0.2) * CFrame.Angles(math.rad(12), 0, 0), Color3.fromRGB(62, 48, 38))
	part(parent, "Mag", Vector3.new(0.2, 0.45, 0.22), CFrame.new(0, -0.55, 0.18), gun)
	part(parent, "Muzzle", Vector3.new(0.14, 0.14, 0.12), CFrame.new(0, 0.1, -1.05), Color3.fromRGB(90, 90, 88))
end

local function buildHearth(parent: Model)
	local gun = Color3.fromRGB(48, 42, 36)
	part(parent, "Receiver", Vector3.new(0.4, 0.4, 1.4), CFrame.new(0, 0, 0), gun, Enum.Material.Wood)
	part(parent, "Barrel", Vector3.new(0.22, 0.22, 1.8), CFrame.new(0, 0.06, -1.3), Color3.fromRGB(40, 40, 42), Enum.Material.Metal)
	part(parent, "Pump", Vector3.new(0.32, 0.28, 0.7), CFrame.new(0, -0.08, -0.7), Color3.fromRGB(72, 56, 40))
	part(parent, "Stock", Vector3.new(0.3, 0.4, 1.0), CFrame.new(0, -0.1, 1.1), Color3.fromRGB(72, 56, 40), Enum.Material.Wood)
	part(parent, "Muzzle", Vector3.new(0.28, 0.28, 0.2), CFrame.new(0, 0.06, -2.2), Color3.fromRGB(30, 30, 32))
end

local function rebuild()
	if model then
		model:Destroy()
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	model = Instance.new("Model")
	model.Name = "Viewmodel"
	if gunId == "Kestrel" then
		buildKestrel(model)
	elseif gunId == "Hearth" then
		buildHearth(model)
	else
		buildAshwood(model)
	end
	local primary = model:FindFirstChild("Receiver") or model:FindFirstChild("Slide") or model:FindFirstChildWhichIsA("BasePart")
	if primary then
		model.PrimaryPart = primary
	end
	model.Parent = cam
end

function Viewmodel.setGun(id: string)
	if gunId ~= id then
		gunId = id
		rebuild()
	end
end

function Viewmodel.setAds(alpha: number)
	ads = alpha
end

function Viewmodel.kick(amount: number)
	recoil = math.min(recoil + amount, 8)
end

function Viewmodel.setHidden(on: boolean)
	hidden = on
	if model then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = if on then 1 else 0
			end
		end
	end
end

function Viewmodel.start()
	rebuild()
	RunService:BindToRenderStep("CedarViewmodel", Enum.RenderPriority.Last.Value, function(dt)
		if not model or hidden then
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		if model.Parent ~= cam then
			model.Parent = cam
		end
		recoil = recoil + (0 - recoil) * math.min(dt * 8, 1)
		swayX = swayX + (0 - swayX) * math.min(dt * 6, 1)
		swayY = swayY + (0 - swayY) * math.min(dt * 6, 1)
		bob += dt

		local hip = CFrame.new(0.72, -0.62, -1.85) * CFrame.Angles(0.04, 0.12, -0.08)
		local aim = CFrame.new(0.07, -0.28, -1.35) * CFrame.Angles(0.01, 0, 0)
		local hold = hip:Lerp(aim, ads)
		local kick = CFrame.Angles(math.rad(recoil * 1.4), 0, 0) * CFrame.new(0, recoil * 0.012, recoil * 0.02)
		local walk = CFrame.new(math.sin(bob * 8) * 0.015 * (1 - ads), math.abs(math.sin(bob * 8)) * 0.01 * (1 - ads), 0)
		model:PivotTo(cam.CFrame * hold * kick * walk)
	end)
end

return Viewmodel
