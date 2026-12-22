--!nonstrict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guns = require(Shared:WaitForChild("Guns"))
local Config = require(Shared:WaitForChild("Config"))

local player = Players.LocalPlayer
local ShopUi = {}

local gui: ScreenGui
local open = false
local setMode: RemoteEvent
local setGun: RemoteEvent

local function mk(className, props, parent)
	local inst = Instance.new(className)
	for k, v in props do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

function ShopUi.init(remotes: Folder)
	setMode = remotes:WaitForChild("SetMode")
	setGun = remotes:WaitForChild("SetGun")

	gui = mk("ScreenGui", {
		Name = "CedarShop",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))

	local dim = mk("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(8, 8, 10),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
	}, gui)

	local panel = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(520, 420),
		BackgroundColor3 = Color3.fromRGB(18, 18, 22),
		BorderSizePixel = 0,
	}, dim)
	mk("UICorner", { CornerRadius = UDim.new(0, 10) }, panel)

	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 16),
		Size = UDim2.new(1, -48, 0, 28),
		Font = Enum.Font.GothamBlack,
		Text = "ARMORY",
		TextSize = 22,
		TextColor3 = Color3.fromRGB(236, 232, 220),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	local cash = mk("TextLabel", {
		Name = "Cash",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 18),
		Size = UDim2.fromOffset(160, 24),
		Font = Enum.Font.GothamBold,
		Text = "$0",
		TextSize = 18,
		TextColor3 = Config.TimerColor,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, panel)
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 48),
		Size = UDim2.new(1, -48, 0, 18),
		Font = Enum.Font.Gotham,
		Text = "Stub shop — switch loadout. M to close. All three guns are unlocked for this skeleton.",
		TextSize = 13,
		TextColor3 = Color3.fromRGB(160, 160, 164),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)

	local y = 84
	for _, id in Guns.Order do
		local def = Guns.get(id)
		local row = mk("TextButton", {
			Name = id,
			Position = UDim2.fromOffset(24, y),
			Size = UDim2.new(1, -48, 0, 58),
			BackgroundColor3 = Color3.fromRGB(32, 32, 36),
			BorderSizePixel = 0,
			AutoButtonColor = true,
			Text = "",
		}, panel)
		mk("UICorner", { CornerRadius = UDim.new(0, 8) }, row)
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(14, 8),
			Size = UDim2.new(0.6, 0, 0, 22),
			Font = Enum.Font.GothamBold,
			Text = def.name,
			TextSize = 18,
			TextColor3 = Color3.fromRGB(240, 240, 242),
			TextXAlignment = Enum.TextXAlignment.Left,
		}, row)
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(14, 30),
			Size = UDim2.new(0.7, 0, 0, 18),
			Font = Enum.Font.Gotham,
			Text = `{def.kind}  ·  {def.damage} dmg  ·  {def.magSize} mag  ·  {def.rpm} rpm`,
			TextSize = 13,
			TextColor3 = Color3.fromRGB(160, 160, 164),
			TextXAlignment = Enum.TextXAlignment.Left,
		}, row)
		mk("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(80, 20),
			Font = Enum.Font.GothamBold,
			Text = if def.price <= 0 then "OWNED" else `$${def.price}`,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(186, 186, 176),
			TextXAlignment = Enum.TextXAlignment.Right,
		}, row)
		row.MouseButton1Click:Connect(function()
			setGun:FireServer(id)
		end)
		y += 66
	end

	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 290),
		Size = UDim2.new(1, -48, 0, 20),
		Font = Enum.Font.GothamBold,
		Text = "MODE",
		TextSize = 14,
		TextColor3 = Color3.fromRGB(200, 196, 188),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)

	local function modeBtn(text, x, value)
		local b = mk("TextButton", {
			Position = UDim2.fromOffset(x, 318),
			Size = UDim2.fromOffset(220, 46),
			BackgroundColor3 = Color3.fromRGB(40, 44, 48),
			BorderSizePixel = 0,
			Font = Enum.Font.GothamBold,
			Text = text,
			TextSize = 16,
			TextColor3 = Color3.fromRGB(236, 236, 238),
			AutoButtonColor = true,
		}, panel)
		mk("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		b.MouseButton1Click:Connect(function()
			setMode:FireServer(value)
		end)
		return b
	end
	modeBtn("PLAYERS  (PvP)", 24, "PvP")
	modeBtn("BOTS  (fill AI)", 268, "Bots")

	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, 376),
		Size = UDim2.new(1, -48, 0, 20),
		Font = Enum.Font.Gotham,
		Text = "Bots fill empty slots on both sides. PvP waits on real players only.",
		TextSize = 12,
		TextColor3 = Color3.fromRGB(140, 140, 144),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)

	local function refreshCash()
		cash.Text = `${player:GetAttribute("Cash") or 0}`
	end
	player:GetAttributeChangedSignal("Cash"):Connect(refreshCash)
	refreshCash()

	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then
			return
		end
		if input.KeyCode == Enum.KeyCode.M then
			open = not open
			gui.Enabled = open
			UserInputService.MouseBehavior = if open then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = open
		end
	end)
end

return ShopUi
