--!strict

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))
local Theme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Theme"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer
local Hud = {}

local displayedCash = 0
local targetCash = 0
local state: any = nil
local openPanel: string? = nil
local selectedBay = 1

local function corner(inst: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = inst
end

local function stroke(inst: Instance, color: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function pad(inst: Instance, px: number)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.Parent = inst
end

local function label(parent: Instance, name: string, text: string, font: Enum.Font, size: number, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Text = text
	t.Font = font
	t.TextSize = size
	t.TextColor3 = color
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = parent
	return t
end

local function chunky(parent: Instance, name: string, text: string, color: Color3, size: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AutoButtonColor = false
	b.Size = size
	b.BackgroundColor3 = color
	b.Text = text
	b.Font = Theme.titleFont
	b.TextSize = 22
	b.TextColor3 = Color3.fromRGB(16, 10, 8)
	b.Parent = parent
	corner(b, 14)
	stroke(b, Color3.fromRGB(255, 255, 255), 2)
	b.MouseEnter:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), { Size = size + UDim2.fromOffset(0, 4) }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), { Size = size }):Play()
	end)
	return b
end

function Hud.mount()
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
	if not remotes then
		warn("[Hot Lot] Remotes missing — server scripts did not start. Connect Rojo, then Play.")
		return
	end
	local hudSync = remotes:WaitForChild("HudSync", 10) :: RemoteEvent
	local bannerEv = remotes:WaitForChild("Banner", 10) :: RemoteEvent
	local toggleDoor = remotes:WaitForChild("ToggleDoor", 10) :: RemoteEvent
	local buyLivery = remotes:WaitForChild("BuyLivery", 10) :: RemoteEvent
	local buyBay = remotes:WaitForChild("BuyBay", 10) :: RemoteEvent
	local giftCar = remotes:WaitForChild("GiftCar", 10) :: RemoteEvent
	local requestHud = remotes:WaitForChild("RequestHud", 10) :: RemoteEvent
	local requestSteal = remotes:WaitForChild("RequestSteal", 10) :: RemoteEvent
	if not (hudSync and bannerEv and toggleDoor and buyLivery and buyBay and giftCar and requestHud and requestSteal) then
		warn("[Hot Lot] HUD remotes incomplete")
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "HotLotHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Top brand
	local brand = Instance.new("TextLabel")
	brand.Name = "Brand"
	brand.BackgroundTransparency = 1
	brand.AnchorPoint = Vector2.new(0.5, 0)
	brand.Position = UDim2.new(0.5, 0, 0, 10)
	brand.Size = UDim2.new(0, 280, 0, 42)
	brand.Font = Theme.titleFont
	brand.TextSize = 34
	brand.Text = "HOT LOT"
	brand.TextColor3 = Theme.hot
	brand.TextStrokeTransparency = 0.4
	brand.Parent = gui

	local tag = Instance.new("TextLabel")
	tag.BackgroundTransparency = 1
	tag.AnchorPoint = Vector2.new(0.5, 0)
	tag.Position = UDim2.new(0.5, 0, 0, 46)
	tag.Size = UDim2.new(0, 360, 0, 18)
	tag.Font = Theme.bodyFont
	tag.TextSize = 14
	tag.Text = "WALK INTO A CAR  ·  OR PRESS E"
	tag.TextColor3 = Theme.muted
	tag.Parent = gui

	-- Cash card
	local cashCard = Instance.new("Frame")
	cashCard.Name = "CashCard"
	cashCard.Position = UDim2.fromOffset(18, 18)
	cashCard.Size = UDim2.fromOffset(250, 92)
	cashCard.BackgroundColor3 = Theme.panel
	cashCard.Parent = gui
	corner(cashCard, 18)
	stroke(cashCard, Theme.stroke, 3)
	pad(cashCard, 12)

	local cashTitle = label(cashCard, "CashTitle", "CASH", Theme.bodyFont, 14, Theme.muted)
	cashTitle.Size = UDim2.new(1, 0, 0, 16)

	local cashValue = label(cashCard, "CashValue", "$0", Theme.titleFont, 36, Theme.cash)
	cashValue.Position = UDim2.fromOffset(0, 18)
	cashValue.Size = UDim2.new(1, 0, 0, 40)

	local incomeValue = label(cashCard, "Income", "+$0/s", Theme.monoFont, 16, Theme.ok)
	incomeValue.Position = UDim2.fromOffset(0, 58)
	incomeValue.Size = UDim2.new(1, 0, 0, 20)

	-- Door pill
	local doorBtn = Instance.new("TextButton")
	doorBtn.Name = "Door"
	doorBtn.AutoButtonColor = false
	doorBtn.Position = UDim2.new(1, -210, 0, 18)
	doorBtn.Size = UDim2.fromOffset(192, 56)
	doorBtn.BackgroundColor3 = Theme.ok
	doorBtn.Font = Theme.titleFont
	doorBtn.TextSize = 20
	doorBtn.Text = "DOOR  OPEN"
	doorBtn.TextColor3 = Color3.fromRGB(12, 16, 12)
	doorBtn.Parent = gui
	corner(doorBtn, 16)
	stroke(doorBtn, Color3.fromRGB(255, 255, 255), 2)
	doorBtn.MouseButton1Click:Connect(function()
		toggleDoor:FireServer()
	end)

	local doorHint = Instance.new("TextLabel")
	doorHint.BackgroundTransparency = 1
	doorHint.Position = UDim2.new(1, -210, 0, 76)
	doorHint.Size = UDim2.fromOffset(192, 18)
	doorHint.Font = Theme.bodyFont
	doorHint.TextSize = 12
	doorHint.Text = "lock is always free"
	doorHint.TextColor3 = Theme.muted
	doorHint.TextXAlignment = Enum.TextXAlignment.Right
	doorHint.Parent = gui

	-- Banner
	local banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.38)
	banner.Size = UDim2.fromOffset(520, 120)
	banner.BackgroundColor3 = Theme.panel
	banner.Visible = false
	banner.Parent = gui
	corner(banner, 22)
	stroke(banner, Theme.hot, 4)
	local bKind = label(banner, "Kind", "STEAL", Theme.bodyFont, 16, Theme.hot)
	bKind.Position = UDim2.fromOffset(24, 14)
	bKind.Size = UDim2.new(1, -48, 0, 20)
	bKind.TextXAlignment = Enum.TextXAlignment.Center
	local bTitle = label(banner, "Title", "STASHED", Theme.titleFont, 42, Theme.text)
	bTitle.Position = UDim2.fromOffset(16, 34)
	bTitle.Size = UDim2.new(1, -32, 0, 48)
	bTitle.TextXAlignment = Enum.TextXAlignment.Center
	local bSub = label(banner, "Sub", "", Theme.bodyFont, 18, Theme.muted)
	bSub.Position = UDim2.fromOffset(16, 84)
	bSub.Size = UDim2.new(1, -32, 0, 24)
	bSub.TextXAlignment = Enum.TextXAlignment.Center

	-- Custom steal prompt
	local prompt = Instance.new("Frame")
	prompt.Name = "StealPrompt"
	prompt.AnchorPoint = Vector2.new(0.5, 1)
	prompt.Position = UDim2.new(0.5, 0, 1, -120)
	prompt.Size = UDim2.fromOffset(420, 88)
	prompt.BackgroundColor3 = Theme.panel
	prompt.Visible = false
	prompt.Active = true
	prompt.Parent = gui
	corner(prompt, 20)
	local pStroke = stroke(prompt, Theme.hot, 4)
	local pKey = Instance.new("TextLabel")
	pKey.Name = "Key"
	pKey.BackgroundColor3 = Theme.hot
	pKey.Position = UDim2.fromOffset(16, 18)
	pKey.Size = UDim2.fromOffset(52, 52)
	pKey.Font = Theme.titleFont
	pKey.Text = "E"
	pKey.TextSize = 28
	pKey.TextColor3 = Color3.fromRGB(20, 10, 6)
	pKey.Parent = prompt
	corner(pKey, 12)
	local pAction = label(prompt, "Action", "STEAL", Theme.titleFont, 28, Theme.text)
	pAction.Position = UDim2.fromOffset(84, 12)
	pAction.Size = UDim2.new(1, -100, 0, 36)
	local pObj = label(prompt, "Obj", "Kettle Pint  ·  HOT", Theme.bodyFont, 16, Theme.muted)
	pObj.Position = UDim2.fromOffset(84, 48)
	pObj.Size = UDim2.new(1, -100, 0, 24)

	-- Bottom dock
	local dock = Instance.new("Frame")
	dock.Name = "Dock"
	dock.AnchorPoint = Vector2.new(0.5, 1)
	dock.Position = UDim2.new(0.5, 0, 1, -18)
	dock.Size = UDim2.fromOffset(520, 78)
	dock.BackgroundColor3 = Theme.panel
	dock.Parent = gui
	corner(dock, 20)
	stroke(dock, Theme.stroke, 3)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 10)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = dock

	local function panel(name: string, title: string, w: number): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.Visible = false
		f.AnchorPoint = Vector2.new(0.5, 1)
		f.Position = UDim2.new(0.5, 0, 1, -110)
		f.Size = UDim2.fromOffset(w, 340)
		f.BackgroundColor3 = Theme.panel
		f.Parent = gui
		corner(f, 22)
		stroke(f, Theme.stroke, 3)
		local hd = label(f, "H", title, Theme.titleFont, 26, Theme.text)
		hd.Position = UDim2.fromOffset(20, 14)
		hd.Size = UDim2.new(1, -40, 0, 32)
		return f
	end

	local garagePanel = panel("GaragePanel", "GARAGE", 420)
	local shopPanel = panel("ShopPanel", "SHOP", 420)
	local giftPanel = panel("GiftPanel", "GIFT", 400)

	local garageList = Instance.new("Frame")
	garageList.Name = "List"
	garageList.BackgroundTransparency = 1
	garageList.Position = UDim2.fromOffset(16, 56)
	garageList.Size = UDim2.new(1, -32, 1, -72)
	garageList.Parent = garagePanel
	local gLay = Instance.new("UIListLayout")
	gLay.Padding = UDim.new(0, 8)
	gLay.Parent = garageList

	local shopList = Instance.new("Frame")
	shopList.BackgroundTransparency = 1
	shopList.Position = UDim2.fromOffset(16, 56)
	shopList.Size = UDim2.new(1, -32, 1, -72)
	shopList.Parent = shopPanel
	local sLay = Instance.new("UIListLayout")
	sLay.Padding = UDim.new(0, 8)
	sLay.Parent = shopList

	local giftCopy = label(giftPanel, "Copy", "Copy a stashed car to a friend in this server. You keep yours.", Theme.bodyFont, 16, Theme.muted)
	giftCopy.Position = UDim2.fromOffset(20, 56)
	giftCopy.Size = UDim2.new(1, -40, 0, 48)
	giftCopy.TextWrapped = true
	local giftBtn = chunky(giftPanel, "DoGift", "GIFT BAY 1  ·  $25", Theme.night, UDim2.fromOffset(320, 64))
	giftBtn.Position = UDim2.new(0.5, -160, 1, -90)
	giftBtn.MouseButton1Click:Connect(function()
		giftCar:FireServer(selectedBay)
	end)

	local function setPanel(name: string?)
		if openPanel == name then
			name = nil
		end
		openPanel = name
		garagePanel.Visible = name == "garage"
		shopPanel.Visible = name == "shop"
		giftPanel.Visible = name == "gift"
	end

	local gBtn = chunky(dock, "G", "GARAGE", Theme.hot, UDim2.fromOffset(150, 54))
	local sBtn = chunky(dock, "S", "SHOP", Color3.fromRGB(255, 210, 70), UDim2.fromOffset(150, 54))
	local fBtn = chunky(dock, "F", "GIFT", Theme.night, UDim2.fromOffset(150, 54))
	gBtn.MouseButton1Click:Connect(function()
		setPanel("garage")
	end)
	sBtn.MouseButton1Click:Connect(function()
		setPanel("shop")
	end)
	fBtn.MouseButton1Click:Connect(function()
		setPanel("gift")
	end)

	local function rebuildGarage()
		for _, ch in garageList:GetChildren() do
			if ch:IsA("TextButton") or ch:IsA("TextLabel") then
				ch:Destroy()
			end
		end
		if not state then
			return
		end
		for _, row in state.cars do
			local b = Instance.new("TextButton")
			b.AutoButtonColor = false
			b.Size = UDim2.new(1, 0, 0, 56)
			b.BackgroundColor3 = Theme.panel2
			b.Text = ""
			b.Parent = garageList
			corner(b, 12)
			local rcol = if row.empty then Theme.muted else Theme.rarityColor(row.rarity)
			stroke(b, rcol, 2)
			local t = label(b, "T", if row.empty then "Bay " .. row.index .. "  ·  empty" else row.name, Theme.titleFont, 18, Theme.text)
			t.Position = UDim2.fromOffset(12, 6)
			t.Size = UDim2.new(1, -24, 0, 24)
			local s = label(
				b,
				"S",
				if row.empty then "stash a ride" else string.upper(row.rarity) .. "  " .. Format.income(row.income),
				Theme.bodyFont,
				14,
				rcol
			)
			s.Position = UDim2.fromOffset(12, 30)
			s.Size = UDim2.new(1, -24, 0, 18)
			local idx = row.index
			b.MouseButton1Click:Connect(function()
				selectedBay = idx
				giftBtn.Text = "GIFT BAY " .. tostring(idx) .. "  ·  " .. Format.cash(Config.giftPrice)
			end)
		end
	end

	local function rebuildShop()
		for _, ch in shopList:GetChildren() do
			if ch:IsA("TextButton") or ch:IsA("TextLabel") then
				ch:Destroy()
			end
		end
		if not state then
			return
		end
		local fair = label(shopList, "Fair", "Cosmetics only. Door lock is free. No real brands.", Theme.bodyFont, 14, Theme.muted)
		fair.Size = UDim2.new(1, 0, 0, 28)
		fair.TextWrapped = true
		for _, liv in state.liveries do
			local owned = state.ownedLiveries and state.ownedLiveries[liv.id]
			local b = chunky(
				shopList,
				liv.id,
				liv.name .. "  ·  " .. Format.cash(liv.price) .. (owned and "  ✓" or ""),
				liv.color,
				UDim2.new(1, 0, 0, 52)
			)
			b.TextSize = 18
			local id = liv.id
			b.MouseButton1Click:Connect(function()
				buyLivery:FireServer(id)
			end)
		end
		local bayLabel = if state.bays >= state.maxBays
			then "BAYS MAXED"
			else "EXTRA BAY  ·  " .. Format.cash(state.extraBayPrice)
		local bay = chunky(shopList, "Bay", bayLabel, Theme.ok, UDim2.new(1, 0, 0, 52))
		bay.TextSize = 18
		bay.MouseButton1Click:Connect(function()
			buyBay:FireServer()
		end)
	end

	local function applyState(payload: any)
		if payload.kind == "tick" then
			targetCash = payload.cash
			incomeValue.Text = Format.income(payload.income) .. " from the stash"
			if state then
				state.cash = payload.cash
				state.income = payload.income
			end
			return
		end
		state = payload
		targetCash = payload.cash
		incomeValue.Text = Format.income(payload.income) .. " from the stash"
		local door = payload.door
		doorBtn.Text = "DOOR  " .. string.upper(door)
		if door == "Locked" then
			doorBtn.BackgroundColor3 = Theme.warn
			doorBtn.TextColor3 = Theme.text
		elseif door == "Friends" then
			doorBtn.BackgroundColor3 = Theme.friends
			doorBtn.TextColor3 = Color3.fromRGB(8, 16, 28)
		else
			doorBtn.BackgroundColor3 = Theme.ok
			doorBtn.TextColor3 = Color3.fromRGB(12, 16, 12)
		end
		rebuildGarage()
		rebuildShop()
		giftBtn.Text = "GIFT BAY " .. tostring(selectedBay) .. "  ·  " .. Format.cash(payload.giftPrice)
	end

	hudSync.OnClientEvent:Connect(applyState)
	requestHud:FireServer()

	task.spawn(function()
		while gui.Parent do
			displayedCash += (targetCash - displayedCash) * 0.18
			if math.abs(targetCash - displayedCash) < 0.5 then
				displayedCash = targetCash
			end
			cashValue.Text = Format.cash(displayedCash)
			task.wait(0.05)
		end
	end)

	local bannerSeq = 0
	bannerEv.OnClientEvent:Connect(function(payload)
		bannerSeq += 1
		local seq = bannerSeq
		local rarity = payload.rarity or "Lot"
		local col = Theme.rarityColor(rarity)
		if payload.kind == "warn" then
			col = Theme.warn
		elseif payload.kind == "gift" then
			col = Theme.night
		elseif payload.kind == "stash" then
			col = Theme.ok
		end
		pStroke.Color = col
		local bStroke = banner:FindFirstChildOfClass("UIStroke")
		if bStroke then
			bStroke.Color = col
		end
		bKind.Text = string.upper(payload.kind or "")
		bKind.TextColor3 = col
		bTitle.Text = payload.title or ""
		bTitle.TextColor3 = Theme.text
		bSub.Text = payload.subtitle or ""
		banner.Visible = true
		banner.Size = UDim2.fromOffset(420, 100)
		TweenService:Create(banner, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(540, 124),
		}):Play()
		local cam = workspace.CurrentCamera
		if cam and (payload.kind == "steal" or payload.kind == "stash") then
			local fov0 = cam.FieldOfView
			TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = fov0 + 8 }):Play()
			task.delay(0.12, function()
				TweenService:Create(cam, TweenInfo.new(0.2), { FieldOfView = fov0 }):Play()
			end)
		end
		task.delay(1.85, function()
			if seq == bannerSeq then
				banner.Visible = false
			end
		end)
	end)

	local activePrompt: ProximityPrompt? = nil
	ProximityPromptService.PromptShown:Connect(function(pr)
		activePrompt = pr
		pAction.Text = pr.ActionText
		pObj.Text = pr.ObjectText
		pKey.Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "TAP" else "E"
		prompt.Visible = true
		local col = Theme.hot
		for name, c in Theme.rarity do
			if string.find(string.upper(pr.ObjectText), string.upper(name), 1, true) then
				col = c
			end
		end
		pStroke.Color = col
		pKey.BackgroundColor3 = col
	end)
	ProximityPromptService.PromptHidden:Connect(function(pr)
		if activePrompt == pr then
			pcall(function()
				pr:InputHoldEnd()
			end)
			activePrompt = nil
			prompt.Visible = false
		end
	end)
	local function nearestUid(): string?
		local character = player.Character
		if not character then
			return nil
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if not (root and root:IsA("BasePart")) then
			return nil
		end
		local world = workspace:FindFirstChild("HotLotWorld")
		if not world then
			return nil
		end
		local cars = world:FindFirstChild("Cars")
		if not cars then
			return nil
		end
		local best: string? = nil
		local bestD = 22
		for _, inst in cars:GetChildren() do
			if inst:IsA("Model") and inst.PrimaryPart then
				local d = (inst.PrimaryPart.Position - root.Position).Magnitude
				if d < bestD then
					bestD = d
					local uid = inst:GetAttribute("Uid")
					if typeof(uid) == "string" then
						best = uid
					end
				end
			end
		end
		return best
	end

	local function stealNow()
		if activePrompt then
			activePrompt:InputHoldBegin()
			activePrompt:InputHoldEnd()
		end
		local uid = nearestUid()
		if uid then
			requestSteal:FireServer(uid)
		end
	end

	UserInputService.InputBegan:Connect(function(input, _processed)
		if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
			stealNow()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if not activePrompt then
			return
		end
		if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
			activePrompt:InputHoldEnd()
		end
	end)
	prompt.InputBegan:Connect(function()
		stealNow()
	end)
end

return Hud
