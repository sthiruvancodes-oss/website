--!nonstrict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local player = Players.LocalPlayer
local Hud = {}

local gui: ScreenGui
local timerLabel: TextLabel
local holderCount: TextLabel
local breacherCount: TextLabel
local roundLabel: TextLabel
local roleWord: TextLabel
local youAre: TextLabel
local objective: TextLabel
local metaLine: TextLabel
local ammoLabel: TextLabel
local reserveLabel: TextLabel
local gunLabel: TextLabel
local healthFill: Frame
local healthText: TextLabel
local banner: TextLabel
local modeLabel: TextLabel
local crosshair: Frame
local hitmark: ImageLabel
local callout: Frame
local missingMap: TextLabel

local function state()
	return ReplicatedStorage:WaitForChild("GameState")
end

local function value(name: string)
	return state():WaitForChild(name)
end

local function mk(className: string, props, parent)
	local inst = Instance.new(className)
	for k, v in props do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function corner(parent, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px or 6)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(0, 0, 0)
	s.Thickness = thickness or 1
	s.Transparency = 0.35
	s.Parent = parent
	return s
end

function Hud.init()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	end)

	gui = mk("ScreenGui", {
		Name = "CedarHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 20,
	}, player:WaitForChild("PlayerGui"))

	-- Top scoreboard
	local bar = mk("Frame", {
		Name = "Scorebar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 18),
		Size = UDim2.fromOffset(460, 46),
		BackgroundColor3 = Color3.fromRGB(12, 14, 18),
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
	}, gui)
	corner(bar, 8)
	stroke(bar, Color3.fromRGB(0, 0, 0), 1)

	local left = mk("Frame", {
		BackgroundColor3 = Config.HolderColor,
		BackgroundTransparency = 0.15,
		Size = UDim2.new(0, 128, 1, 0),
		BorderSizePixel = 0,
	}, bar)
	corner(left, 8)
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -16, 0, 14),
		Font = Enum.Font.GothamBold,
		Text = "HOLDERS",
		TextSize = 11,
		TextColor3 = Color3.fromRGB(230, 246, 250),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, left)
	holderCount = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 16),
		Size = UDim2.new(1, -16, 0, 26),
		Font = Enum.Font.GothamBlack,
		Text = "0",
		TextSize = 24,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, left)

	local right = mk("Frame", {
		BackgroundColor3 = Config.BreacherColor,
		BackgroundTransparency = 0.12,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 128, 1, 0),
		BorderSizePixel = 0,
	}, bar)
	corner(right, 8)
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.new(1, -16, 0, 14),
		Font = Enum.Font.GothamBold,
		Text = "BREACHERS",
		TextSize = 11,
		TextColor3 = Color3.fromRGB(255, 236, 226),
		TextXAlignment = Enum.TextXAlignment.Right,
	}, right)
	breacherCount = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 16),
		Size = UDim2.new(1, -16, 0, 26),
		Font = Enum.Font.GothamBlack,
		Text = "0",
		TextSize = 24,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextXAlignment = Enum.TextXAlignment.Right,
	}, right)

	local mid = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(110, 40),
		BackgroundColor3 = Color3.fromRGB(18, 18, 20),
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
	}, bar)
	corner(mid, 8)
	timerLabel = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.GothamBlack,
		Text = "03:00",
		TextSize = 22,
		TextColor3 = Config.TimerColor,
	}, mid)

	roundLabel = mk("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 66),
		Size = UDim2.fromOffset(220, 16),
		Font = Enum.Font.GothamBold,
		Text = "ROUND 1",
		TextSize = 12,
		TextColor3 = Color3.fromRGB(210, 210, 214),
		TextStrokeTransparency = 0.6,
	}, gui)

	modeLabel = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(18, 16),
		Size = UDim2.fromOffset(240, 18),
		Font = Enum.Font.GothamMedium,
		Text = "CEDAR HOLD  ·  BOTS",
		TextSize = 13,
		TextColor3 = Color3.fromRGB(200, 196, 188),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextStrokeTransparency = 0.5,
	}, gui)

	-- Role callout (center, fades after countdown)
	callout = mk("CanvasGroup", {
		Name = "Callout",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.38, 0),
		Size = UDim2.fromOffset(520, 140),
		BackgroundTransparency = 1,
		GroupTransparency = 0,
	}, gui)
	youAre = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 20),
		Font = Enum.Font.GothamBold,
		Text = "YOU ARE A",
		TextSize = 16,
		TextColor3 = Color3.fromRGB(220, 220, 224),
		TextStrokeTransparency = 0.4,
	}, callout)
	roleWord = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, 0, 0, 64),
		Font = Enum.Font.GothamBlack,
		Text = "HOLDER",
		TextSize = 52,
		TextColor3 = Config.HolderColor,
		TextStrokeTransparency = 0.35,
	}, callout)
	objective = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 82),
		Size = UDim2.new(1, 0, 0, 24),
		Font = Enum.Font.GothamBold,
		Text = "KEEP THE HOUSE",
		TextSize = 18,
		TextColor3 = Color3.fromRGB(236, 236, 238),
		TextStrokeTransparency = 0.4,
	}, callout)
	metaLine = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 108),
		Size = UDim2.new(1, 0, 0, 18),
		Font = Enum.Font.GothamMedium,
		Text = "",
		TextSize = 13,
		TextColor3 = Color3.fromRGB(188, 186, 176),
		TextStrokeTransparency = 0.5,
	}, callout)

	banner = mk("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.22, 0),
		Size = UDim2.fromOffset(640, 40),
		Font = Enum.Font.GothamBlack,
		Text = "",
		TextSize = 28,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = 0.4,
	}, gui)

	-- Health
	local hpWrap = mk("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 28, 1, -28),
		Size = UDim2.fromOffset(180, 28),
		BackgroundColor3 = Color3.fromRGB(10, 12, 14),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
	}, gui)
	corner(hpWrap, 4)
	healthFill = mk("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(210, 210, 210),
		BorderSizePixel = 0,
	}, hpWrap)
	corner(healthFill, 4)
	healthText = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, -18),
		Size = UDim2.new(1, 0, 0, 16),
		Font = Enum.Font.GothamBold,
		Text = "100",
		TextSize = 14,
		TextColor3 = Color3.fromRGB(230, 230, 230),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, hpWrap)

	-- Ammo
	local ammoWrap = mk("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -32, 1, -28),
		Size = UDim2.fromOffset(160, 70),
		BackgroundTransparency = 1,
	}, gui)
	ammoLabel = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(0.62, 0, 0, 48),
		Font = Enum.Font.GothamBlack,
		Text = "24",
		TextSize = 42,
		TextColor3 = Color3.fromRGB(236, 236, 238),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextStrokeTransparency = 0.5,
	}, ammoWrap)
	reserveLabel = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0.64, 0, 0, 22),
		Size = UDim2.new(0.36, 0, 0, 28),
		Font = Enum.Font.GothamBold,
		Text = "72",
		TextSize = 18,
		TextColor3 = Color3.fromRGB(170, 170, 176),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, ammoWrap)
	gunLabel = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.fromScale(1, 0),
		SizeConstraint = Enum.SizeConstraint.RelativeXY,
		Font = Enum.Font.GothamMedium,
		Text = "ASHWOOD",
		TextSize = 13,
		TextColor3 = Color3.fromRGB(180, 180, 184),
		TextXAlignment = Enum.TextXAlignment.Right,
	}, ammoWrap)
	gunLabel.Size = UDim2.new(1, 0, 0, 16)

	-- Crosshair
	crosshair = mk("Frame", {
		Name = "Crosshair",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = Color3.fromRGB(240, 240, 242),
		BorderSizePixel = 0,
		BackgroundTransparency = 0.1,
	}, gui)
	corner(crosshair, 6)
	for _, d in { { 0, -12 }, { 0, 12 }, { -12, 0 }, { 12, 0 } } do
		mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(d[1], d[2]),
			Size = if d[1] == 0 then UDim2.fromOffset(2, 8) else UDim2.fromOffset(8, 2),
			BackgroundColor3 = Color3.fromRGB(240, 240, 242),
			BorderSizePixel = 0,
			BackgroundTransparency = 0.15,
		}, crosshair)
	end

	hitmark = mk("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		Image = "rbxasset://textures/ui/GuiImagePlaceholder.png",
		ImageTransparency = 1,
		ImageColor3 = Color3.fromRGB(255, 255, 255),
	}, gui)
	-- simple hitmark using frames instead of placeholder image
	hitmark.Visible = false
	local hm = mk("Frame", {
		Name = "Hitmark",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	for _, rot in { 45, -45 } do
		mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(14, 2),
			Rotation = rot,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BorderSizePixel = 0,
		}, hm)
	end
	hitmark = hm

	missingMap = mk("TextLabel", {
		Name = "MissingMap",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -90),
		Size = UDim2.fromOffset(720, 56),
		BackgroundColor3 = Color3.fromRGB(20, 12, 12),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		Text = "",
		TextSize = 16,
		TextColor3 = Color3.fromRGB(255, 210, 180),
		TextWrapped = true,
		Visible = false,
	}, gui)
	corner(missingMap, 8)

	Hud.bind()
end

function Hud.setMapMissing(message: string?)
	if not missingMap then
		return
	end
	if message and message ~= "" then
		missingMap.Text = message
		missingMap.Visible = true
	else
		missingMap.Visible = false
	end
end

function Hud.flashHit(headshot: boolean)
	hitmark.Visible = true
	for _, child in hitmark:GetChildren() do
		if child:IsA("Frame") then
			child.BackgroundColor3 = if headshot then Color3.fromRGB(255, 90, 70) else Color3.fromRGB(255, 255, 255)
		end
	end
	task.delay(0.12, function()
		hitmark.Visible = false
	end)
end

function Hud.setAds(on: boolean)
	crosshair.Visible = not on
end

local function refreshRole()
	local side = player:GetAttribute("Side")
	local phase = value("Phase").Value
	if side == "Holder" then
		roleWord.Text = "HOLDER"
		roleWord.TextColor3 = Config.HolderColor
		youAre.Text = "YOU ARE A"
		objective.Text = player:GetAttribute("Objective") or "KEEP THE HOUSE"
	elseif side == "Breacher" then
		roleWord.Text = "BREACHER"
		roleWord.TextColor3 = Config.BreacherColor
		youAre.Text = "YOU ARE A"
		objective.Text = player:GetAttribute("Objective") or "CLEAR THE HOUSE"
	else
		roleWord.Text = "CEDAR HOLD"
		roleWord.TextColor3 = Color3.fromRGB(230, 226, 214)
		youAre.Text = "NEXT ROUND"
		objective.Text = "HOLDERS KEEP THE HOUSE · BREACHERS CLEAR IT"
	end
	local spawnLabel = player:GetAttribute("SpawnLabel")
	local round = value("Round").Value
	metaLine.Text = table.concat({
		if spawnLabel and spawnLabel ~= "" then `POSITION  {spawnLabel}` else "",
		`ROUND {round}`,
	}, "   ·   ")
	callout.Visible = phase == "Countdown" or phase == "Intermission"
	if phase == "Live" then
		-- keep a thin reminder for a moment then fade
		TweenService:Create(callout, TweenInfo.new(1.1), { GroupTransparency = 0 }):Play()
	end
end

function Hud.bind()
	local function tick()
		local phase = value("Phase").Value
		local t = value("TimeLeft").Value
		timerLabel.Text = Util.formatTime(t)
		if t <= 15 and phase == "Live" then
			timerLabel.TextColor3 = Color3.fromRGB(232, 86, 64)
		else
			timerLabel.TextColor3 = Config.TimerColor
		end
		holderCount.Text = tostring(value("HolderAlive").Value)
		breacherCount.Text = tostring(value("BreacherAlive").Value)
		roundLabel.Text = `ROUND  {value("Round").Value}`
		modeLabel.Text = `CEDAR HOLD  ·  {string.upper(tostring(value("Mode").Value))}`
		banner.Text = tostring(value("Message").Value)
		banner.Visible = phase ~= "Live" or banner.Text ~= ""

		local mag = player:GetAttribute("Mag") or 0
		local reserve = player:GetAttribute("Reserve") or 0
		local gun = player:GetAttribute("GunId") or "Ashwood"
		ammoLabel.Text = tostring(mag)
		reserveLabel.Text = tostring(reserve)
		gunLabel.Text = string.upper(tostring(gun))

		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hp = if hum then math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1) else 0
		healthFill.Size = UDim2.fromScale(hp, 1)
		healthText.Text = if hum then tostring(math.floor(hum.Health)) else "—"

		refreshRole()
		if phase == "Live" then
			callout.Visible = t > Config.RoundSeconds - 5
		elseif phase == "Countdown" then
			callout.Visible = true
			callout.GroupTransparency = 0
		end
	end

	for _, name in { "Phase", "TimeLeft", "HolderAlive", "BreacherAlive", "Round", "Mode", "Message" } do
		value(name).Changed:Connect(tick)
	end
	player:GetAttributeChangedSignal("Side"):Connect(tick)
	player:GetAttributeChangedSignal("Mag"):Connect(tick)
	player:GetAttributeChangedSignal("GunId"):Connect(tick)
	player:GetAttributeChangedSignal("SpawnLabel"):Connect(tick)
	tick()
end

return Hud
