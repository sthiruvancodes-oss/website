--!strict

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))
local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local Theme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Theme"))

local player = Players.LocalPlayer
local Hud = {}

local displayedCash = 0
local targetCash = 0
local state: any = nil
local openPanel: string? = nil
local selectedSlot = 1

local function corner(inst: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = inst
end

local function stroke(inst: Instance, color: Color3, t: number, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.Transparency = transparency or 0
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

local function pill(parent: Instance, name: string, text: string, accent: Color3, size: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AutoButtonColor = false
	b.Size = size
	b.BackgroundColor3 = Theme.panel2
	b.Text = text
	b.Font = Theme.bodyFont
	b.TextSize = 15
	b.TextColor3 = accent
	b.Parent = parent
	corner(b, 12)
	stroke(b, accent, 1, 0.55)
	return b
end

local function promptKeyText(): string
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		return "TAP"
	elseif preferred == Enum.PreferredInput.Gamepad then
		return "X"
	end
	return "E"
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
	local upgradeHouse = remotes:WaitForChild("UpgradeHouse", 10) :: RemoteEvent
	local sellSlot = remotes:WaitForChild("SellSlot", 10) :: RemoteEvent
	local requestHud = remotes:WaitForChild("RequestHud", 10) :: RemoteEvent
	local requestSteal = remotes:WaitForChild("RequestSteal", 10) :: RemoteEvent
	local requestSlap = remotes:WaitForChild("RequestSlap", 10) :: RemoteEvent
	local buyCoil = remotes:WaitForChild("BuyCoil", 10) :: RemoteEvent
	local requestKeep = remotes:WaitForChild("RequestKeep", 10) :: RemoteEvent
	local requestWear = remotes:WaitForChild("RequestWear", 10) :: RemoteEvent
	local requestUse = remotes:WaitForChild("RequestUse", 10) :: RemoteEvent
	local sellKept = remotes:WaitForChild("SellKept", 10) :: RemoteEvent
	local offerEv = remotes:WaitForChild("Offer", 10) :: RemoteEvent
	if not (hudSync and bannerEv and toggleDoor and upgradeHouse and sellSlot and requestHud and requestSteal and requestSlap and buyCoil and requestKeep and requestWear and requestUse and sellKept and offerEv) then
		warn("[Hot Lot] HUD remotes incomplete")
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "HotLotHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	local cashCard = Instance.new("Frame")
	cashCard.Name = "CashCard"
	cashCard.AnchorPoint = Vector2.new(1, 0)
	cashCard.Position = UDim2.new(1, -16, 0, 16)
	cashCard.Size = UDim2.fromOffset(168, 64)
	cashCard.BackgroundColor3 = Theme.panel
	cashCard.BackgroundTransparency = 0.12
	cashCard.Parent = gui
	corner(cashCard, 14)
	stroke(cashCard, Color3.fromRGB(255, 255, 255), 1, 0.88)
	pad(cashCard, 10)

	local cashTitle = label(cashCard, "CashTitle", "CASH", Theme.bodyFont, 11, Theme.muted)
	cashTitle.Size = UDim2.new(1, 0, 0, 12)

	local cashValue = label(cashCard, "CashValue", "$0", Theme.titleFont, 24, Theme.cash)
	cashValue.Position = UDim2.fromOffset(0, 12)
	cashValue.Size = UDim2.new(1, 0, 0, 26)

	local incomeValue = label(cashCard, "Income", "+$0/s", Theme.bodyFont, 12, Theme.ok)
	incomeValue.Position = UDim2.fromOffset(0, 38)
	incomeValue.Size = UDim2.new(1, 0, 0, 14)

	local doorBtn = Instance.new("TextButton")
	doorBtn.Name = "Door"
	doorBtn.AutoButtonColor = false
	doorBtn.AnchorPoint = Vector2.new(1, 0)
	doorBtn.Position = UDim2.new(1, -16, 0, 88)
	doorBtn.Size = UDim2.fromOffset(168, 32)
	doorBtn.BackgroundColor3 = Theme.panel
	doorBtn.BackgroundTransparency = 0.12
	doorBtn.Font = Theme.bodyFont
	doorBtn.TextSize = 13
	doorBtn.Text = "DOOR  OPEN"
	doorBtn.TextColor3 = Theme.ok
	doorBtn.Parent = gui
	corner(doorBtn, 12)
	stroke(doorBtn, Color3.fromRGB(255, 255, 255), 1, 0.88)
	doorBtn.MouseButton1Click:Connect(function()
		toggleDoor:FireServer()
	end)

	local carryCard = Instance.new("Frame")
	carryCard.Name = "Carry"
	carryCard.AnchorPoint = Vector2.new(0.5, 0)
	carryCard.Position = UDim2.new(0.5, 0, 0, 14)
	carryCard.Size = UDim2.fromOffset(260, 30)
	carryCard.BackgroundColor3 = Theme.panel
	carryCard.BackgroundTransparency = 0.12
	carryCard.Visible = false
	carryCard.Parent = gui
	corner(carryCard, 12)
	stroke(carryCard, Color3.fromRGB(255, 255, 255), 1, 0.88)
	local carryText = label(carryCard, "T", "", Theme.bodyFont, 14, Theme.text)
	carryText.Size = UDim2.fromScale(1, 1)
	carryText.TextXAlignment = Enum.TextXAlignment.Center

	local banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.36)
	banner.Size = UDim2.fromOffset(340, 92)
	banner.BackgroundColor3 = Theme.panel
	banner.BackgroundTransparency = 0.08
	banner.Visible = false
	banner.Parent = gui
	corner(banner, 16)
	local bStroke = stroke(banner, Theme.hot, 1, 0.35)
	local bKind = label(banner, "Kind", "STEAL", Theme.bodyFont, 12, Theme.hot)
	bKind.Position = UDim2.fromOffset(16, 10)
	bKind.Size = UDim2.new(1, -32, 0, 16)
	bKind.TextXAlignment = Enum.TextXAlignment.Center
	local bTitle = label(banner, "Title", "STASHED", Theme.titleFont, 24, Theme.text)
	bTitle.Position = UDim2.fromOffset(16, 28)
	bTitle.Size = UDim2.new(1, -32, 0, 30)
	bTitle.TextXAlignment = Enum.TextXAlignment.Center
	local bSub = label(banner, "Sub", "", Theme.bodyFont, 14, Theme.muted)
	bSub.Position = UDim2.fromOffset(16, 60)
	bSub.Size = UDim2.new(1, -32, 0, 22)
	bSub.TextXAlignment = Enum.TextXAlignment.Center
	bSub.TextWrapped = true

	local prompt = Instance.new("Frame")
	prompt.Name = "StealPrompt"
	prompt.AnchorPoint = Vector2.new(0.5, 1)
	prompt.Position = UDim2.new(0.5, 0, 1, -86)
	prompt.Size = UDim2.fromOffset(280, 58)
	prompt.BackgroundColor3 = Theme.panel
	prompt.BackgroundTransparency = 0.08
	prompt.Visible = false
	prompt.Active = true
	prompt.Parent = gui
	corner(prompt, 14)
	local pStroke = stroke(prompt, Theme.hot, 1, 0.35)
	local pKey = Instance.new("TextLabel")
	pKey.Name = "Key"
	pKey.BackgroundColor3 = Theme.hot
	pKey.Position = UDim2.fromOffset(10, 11)
	pKey.Size = UDim2.fromOffset(36, 36)
	pKey.Font = Theme.titleFont
	pKey.Text = "E"
	pKey.TextSize = 18
	pKey.TextColor3 = Color3.fromRGB(20, 10, 6)
	pKey.Parent = prompt
	corner(pKey, 10)
	local pAction = label(prompt, "Action", "STEAL", Theme.titleFont, 20, Theme.text)
	pAction.Position = UDim2.fromOffset(56, 8)
	pAction.Size = UDim2.new(1, -68, 0, 24)
	local pObj = label(prompt, "Obj", "", Theme.bodyFont, 13, Theme.muted)
	pObj.Position = UDim2.fromOffset(56, 32)
	pObj.Size = UDim2.new(1, -68, 0, 18)

	local stealTap = Instance.new("TextButton")
	stealTap.Name = "StealTap"
	stealTap.AutoButtonColor = false
	stealTap.AnchorPoint = Vector2.new(1, 1)
	stealTap.Position = UDim2.new(1, -16, 1, -86)
	stealTap.Size = UDim2.fromOffset(72, 72)
	stealTap.BackgroundColor3 = Theme.panel2
	stealTap.Font = Theme.bodyFont
	stealTap.Text = "STEAL"
	stealTap.TextSize = 13
	stealTap.TextColor3 = Theme.hot
	stealTap.Visible = false
	stealTap.Parent = gui
	corner(stealTap, 36)
	stroke(stealTap, Theme.hot, 1, 0.4)

	local slapTap = Instance.new("TextButton")
	slapTap.Name = "SlapTap"
	slapTap.AutoButtonColor = false
	slapTap.AnchorPoint = Vector2.new(1, 1)
	slapTap.Position = UDim2.new(1, -16, 1, -168)
	slapTap.Size = UDim2.fromOffset(72, 72)
	slapTap.BackgroundColor3 = Theme.panel2
	slapTap.Font = Theme.bodyFont
	slapTap.Text = "SWAT"
	slapTap.TextSize = 13
	slapTap.TextColor3 = Color3.fromRGB(255, 170, 90)
	slapTap.Visible = false
	slapTap.Parent = gui
	corner(slapTap, 36)
	stroke(slapTap, Color3.fromRGB(255, 170, 90), 1, 0.4)
	slapTap.MouseButton1Click:Connect(function()
		requestSlap:FireServer()
	end)

	local dock = Instance.new("Frame")
	dock.Name = "Dock"
	dock.AnchorPoint = Vector2.new(0.5, 1)
	dock.Position = UDim2.new(0.5, 0, 1, -16)
	dock.Size = UDim2.fromOffset(460, 52)
	dock.BackgroundColor3 = Theme.panel
	dock.BackgroundTransparency = 0.12
	dock.Parent = gui
	corner(dock, 16)
	stroke(dock, Color3.fromRGB(255, 255, 255), 1, 0.88)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = dock

	local function panel(name: string, title: string, w: number, h: number): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.Visible = false
		f.AnchorPoint = Vector2.new(0.5, 1)
		f.Position = UDim2.new(0.5, 0, 1, -80)
		f.Size = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = Theme.panel
		f.BackgroundTransparency = 0.06
		f.Parent = gui
		corner(f, 16)
		stroke(f, Color3.fromRGB(255, 255, 255), 1, 0.88)
		local hd = label(f, "H", title, Theme.titleFont, 20, Theme.text)
		hd.Position = UDim2.fromOffset(16, 12)
		hd.Size = UDim2.new(1, -32, 0, 26)
		return f
	end

	local housePanel = panel("HousePanel", "HOUSE", 380, 340)
	local shopPanel = panel("ShopPanel", "SHOP", 380, 360)
	local sellPanel = panel("SellPanel", "SELL", 360, 360)
	local closetPanel = panel("ClosetPanel", "CLOSET", 400, 360)

	local function scroller(parent: Frame): ScrollingFrame
		local list = Instance.new("ScrollingFrame")
		list.Name = "List"
		list.BackgroundTransparency = 1
		list.Position = UDim2.fromOffset(14, 48)
		list.Size = UDim2.new(1, -28, 1, -62)
		list.CanvasSize = UDim2.fromOffset(0, 0)
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.ScrollBarThickness = 4
		list.ScrollBarImageColor3 = Theme.muted
		list.Parent = parent
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 8)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.Parent = list
		return list
	end

	local houseList = scroller(housePanel)
	local shopList = scroller(shopPanel)
	local closetList = scroller(closetPanel)

	local heatCard = Instance.new("TextLabel")
	heatCard.Name = "Heat"
	heatCard.AnchorPoint = Vector2.new(0.5, 0)
	heatCard.Position = UDim2.new(0.5, 0, 0, 50)
	heatCard.Size = UDim2.fromOffset(220, 24)
	heatCard.BackgroundColor3 = Theme.panel
	heatCard.BackgroundTransparency = 0.12
	heatCard.Font = Theme.bodyFont
	heatCard.TextSize = 13
	heatCard.Text = "ALARM  ·  SECURITY INBOUND"
	heatCard.TextColor3 = Theme.warn
	heatCard.Visible = false
	heatCard.Parent = gui
	corner(heatCard, 10)
	stroke(heatCard, Theme.warn, 1, 0.45)

	local sellCopy = label(sellPanel, "Copy", "Sell what you're holding, a showcase piece, or something from your closet.", Theme.bodyFont, 14, Theme.muted)
	sellCopy.Position = UDim2.fromOffset(16, 44)
	sellCopy.Size = UDim2.new(1, -32, 0, 36)
	sellCopy.TextWrapped = true
	local sellList = scroller(sellPanel)
	sellList.Position = UDim2.fromOffset(14, 84)
	sellList.Size = UDim2.new(1, -28, 1, -148)
	local sellBtn = pill(sellPanel, "DoSell", "SELL SLOT 1", Theme.night, UDim2.fromOffset(280, 44))
	sellBtn.AnchorPoint = Vector2.new(0.5, 1)
	sellBtn.Position = UDim2.new(0.5, 0, 1, -18)
	sellBtn.TextSize = 16
	sellBtn.MouseButton1Click:Connect(function()
		sellSlot:FireServer(selectedSlot)
	end)

	local offerCard = Instance.new("Frame")
	offerCard.Name = "Offer"
	offerCard.AnchorPoint = Vector2.new(0.5, 0)
	offerCard.Position = UDim2.new(0.5, 0, 0, 84)
	offerCard.Size = UDim2.fromOffset(300, 108)
	offerCard.BackgroundColor3 = Theme.panel
	offerCard.BackgroundTransparency = 0.06
	offerCard.Visible = false
	offerCard.Parent = gui
	corner(offerCard, 14)
	stroke(offerCard, Theme.night, 1, 0.35)
	local offerTitle = label(offerCard, "Title", "", Theme.titleFont, 16, Theme.text)
	offerTitle.Position = UDim2.fromOffset(14, 10)
	offerTitle.Size = UDim2.new(1, -28, 0, 22)
	local offerSub = label(offerCard, "Sub", "", Theme.bodyFont, 13, Theme.muted)
	offerSub.Position = UDim2.fromOffset(14, 34)
	offerSub.Size = UDim2.new(1, -28, 0, 18)
	local buyBtn = pill(offerCard, "Buy", "BUY", Theme.ok, UDim2.fromOffset(128, 34))
	buyBtn.Position = UDim2.fromOffset(14, 62)
	local passBtn = pill(offerCard, "Pass", "PASS", Theme.muted, UDim2.fromOffset(128, 34))
	passBtn.Position = UDim2.fromOffset(158, 62)
	local offerSeq = 0
	buyBtn.MouseButton1Click:Connect(function()
		offerCard.Visible = false
		offerEv:FireServer(true)
	end)
	passBtn.MouseButton1Click:Connect(function()
		offerCard.Visible = false
		offerEv:FireServer(false)
	end)
	offerEv.OnClientEvent:Connect(function(payload)
		offerSeq += 1
		local seq = offerSeq
		offerTitle.Text = payload.seller .. "  ·  " .. payload.name
		offerSub.Text = string.upper(payload.rarity or "Lot") .. "  ·  " .. Format.cash(payload.price or 0)
		offerCard.Visible = true
		task.delay(payload.seconds or Config.offerSeconds, function()
			if seq == offerSeq then
				offerCard.Visible = false
			end
		end)
	end)

	local function setPanel(name: string?)
		if openPanel == name then
			name = nil
		end
		openPanel = name
		housePanel.Visible = name == "house"
		shopPanel.Visible = name == "shop"
		sellPanel.Visible = name == "sell"
		closetPanel.Visible = name == "closet"
	end

	local hBtn = pill(dock, "House", "HOUSE", Theme.hot, UDim2.fromOffset(104, 36))
	hBtn.LayoutOrder = 1
	local sBtn = pill(dock, "Shop", "SHOP", Color3.fromRGB(255, 210, 70), UDim2.fromOffset(104, 36))
	sBtn.LayoutOrder = 2
	local cBtn = pill(dock, "Closet", "CLOSET", Color3.fromRGB(80, 180, 255), UDim2.fromOffset(104, 36))
	cBtn.LayoutOrder = 3
	local fBtn = pill(dock, "Sell", "SELL", Theme.night, UDim2.fromOffset(104, 36))
	fBtn.LayoutOrder = 4
	hBtn.MouseButton1Click:Connect(function()
		setPanel("house")
	end)
	sBtn.MouseButton1Click:Connect(function()
		setPanel("shop")
	end)
	fBtn.MouseButton1Click:Connect(function()
		setPanel("sell")
	end)
	cBtn.MouseButton1Click:Connect(function()
		setPanel("closet")
	end)

	local function clearList(list: Instance)
		for _, ch in list:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
	end

	local function rebuildHouse()
		clearList(houseList)
		if not state then
			return
		end
		local tier = Config.houseTiers[state.tier or 1]
		local head = label(houseList, "Tier", string.upper(tier.name) .. "  ·  " .. tostring(#state.stash) .. " SHOWCASES", Theme.bodyFont, 13, Theme.muted)
		head.Size = UDim2.new(1, 0, 0, 18)
		head.LayoutOrder = 0
		for _, row in state.stash do
			local b = Instance.new("TextButton")
			b.AutoButtonColor = false
			b.Size = UDim2.new(1, 0, 0, 52)
			b.BackgroundColor3 = Theme.panel2
			b.Text = ""
			b.LayoutOrder = row.index
			b.Parent = houseList
			corner(b, 12)
			local rcol = if row.empty then Theme.muted else Theme.rarityColor(row.rarity)
			stroke(b, rcol, 1, 0.45)
			local t = label(b, "T", if row.empty then "Showcase " .. row.index else row.name, Theme.bodyFont, 15, Theme.text)
			t.Position = UDim2.fromOffset(12, 6)
			t.Size = UDim2.new(1, -24, 0, 20)
			local s = label(
				b,
				"S",
				if row.empty then "stash loot here" else string.upper(row.rarity) .. "  " .. Format.income(row.income) .. "  ·  " .. Format.cash(row.value),
				Theme.bodyFont,
				12,
				rcol
			)
			s.Position = UDim2.fromOffset(12, 28)
			s.Size = UDim2.new(1, -24, 0, 16)
			local idx = row.index
			b.MouseButton1Click:Connect(function()
				selectedSlot = idx
				sellBtn.Text = "SELL SLOT " .. tostring(idx)
			end)
		end
	end

	local function rebuildShop()
		clearList(shopList)
		if not state then
			return
		end
		local hint = label(shopList, "Hint", "Steal, stash for cash, or keep to wear. Upgrade the house when you can afford it.", Theme.bodyFont, 13, Theme.muted)
		hint.Size = UDim2.new(1, 0, 0, 36)
		hint.TextWrapped = true
		hint.LayoutOrder = 0
		local cash = state.cash or 0
		local current = state.tier or 1
		for i, tier in Config.houseTiers do
			local owned = i <= current
			local nextUp = i == current + 1
			local canBuy = nextUp and cash >= tier.price
			local text = if owned
				then string.upper(tier.name) .. "  ·  OWNED"
				elseif nextUp then string.upper(tier.name) .. "  ·  " .. Format.cash(tier.price)
				else string.upper(tier.name) .. "  ·  LOCKED"
			local accent = if owned then Theme.ok elseif canBuy then Color3.fromRGB(255, 210, 70) else Theme.muted
			local b = pill(shopList, "Tier" .. i, text, accent, UDim2.new(1, 0, 0, 42))
			b.LayoutOrder = i
			b.TextSize = 14
			if nextUp then
				b.MouseButton1Click:Connect(function()
					upgradeHouse:FireServer()
				end)
			end
		end
		local coilOwned = state.hasCoil == true
		local coilText = if coilOwned then "SPEED COIL  ·  OWNED" else "SPEED COIL  ·  " .. Format.cash(state.coilPrice or Config.speedCoilPrice)
		local coilBtn = pill(shopList, "Coil", coilText, if coilOwned then Theme.ok else Color3.fromRGB(80, 220, 255), UDim2.new(1, 0, 0, 42))
		coilBtn.LayoutOrder = 10
		coilBtn.TextSize = 14
		if not coilOwned then
			coilBtn.MouseButton1Click:Connect(function()
				buyCoil:FireServer()
			end)
		end
	end

	local function rebuildCloset()
		clearList(closetList)
		if not state then
			return
		end
		local hint = label(closetList, "Hint", "Keep loot on the blue pad. Tap to wear, flex, or use. Sell pays the fence price.", Theme.bodyFont, 13, Theme.muted)
		hint.Size = UDim2.new(1, 0, 0, 36)
		hint.TextWrapped = true
		hint.LayoutOrder = 0
		local keepBtn = pill(closetList, "KeepNow", if state.carrying then "KEEP WHAT YOU'RE HOLDING" else "CARRY LOOT HOME TO KEEP", Color3.fromRGB(80, 180, 255), UDim2.new(1, 0, 0, 40))
		keepBtn.LayoutOrder = 1
		keepBtn.MouseButton1Click:Connect(function()
			requestKeep:FireServer()
		end)
		local useBtn = pill(closetList, "UseNow", "USE HELD ITEM", Color3.fromRGB(255, 210, 70), UDim2.new(1, 0, 0, 40))
		useBtn.LayoutOrder = 2
		useBtn.MouseButton1Click:Connect(function()
			requestUse:FireServer()
		end)
		local stats = label(
			closetList,
			"Stats",
			"STOLEN  " .. Format.cash(state.stolenValue or 0) .. "   ·   " .. tostring(state.stealCount or 0) .. " STEALS",
			Theme.bodyFont,
			13,
			Theme.cash
		)
		stats.Size = UDim2.new(1, 0, 0, 20)
		stats.LayoutOrder = 3
		for i, rec in state.kept or {} do
			local b = Instance.new("TextButton")
			b.AutoButtonColor = false
			b.Size = UDim2.new(1, 0, 0, 52)
			b.BackgroundColor3 = Theme.panel2
			b.Text = ""
			b.LayoutOrder = 10 + i
			b.Parent = closetList
			corner(b, 12)
			stroke(b, Theme.rarityColor(rec.rarity), 1, 0.45)
			local worn = false
			for _, uid in state.worn or {} do
				if uid == rec.uid then
					worn = true
				end
			end
			local t = label(b, "T", Items.displayName(rec.itemId), Theme.bodyFont, 15, Theme.text)
			t.Position = UDim2.fromOffset(12, 6)
			t.Size = UDim2.new(1, -88, 0, 20)
			local action = if Items.canWear(rec.itemId)
				then (if worn then "WEARING" else "TAP TO WEAR")
				elseif Items.canUse(rec.itemId) then "TAP TO USE"
				else "KEPT"
			local s = label(b, "S", string.upper(rec.rarity) .. "  ·  " .. action, Theme.bodyFont, 12, Theme.rarityColor(rec.rarity))
			s.Position = UDim2.fromOffset(12, 28)
			s.Size = UDim2.new(1, -88, 0, 16)
			local uid = rec.uid
			local sellOne = pill(b, "Sell", "SELL", Theme.night, UDim2.fromOffset(64, 32))
			sellOne.AnchorPoint = Vector2.new(1, 0.5)
			sellOne.Position = UDim2.new(1, -8, 0.5, 0)
			sellOne.TextSize = 12
			sellOne.MouseButton1Click:Connect(function()
				sellKept:FireServer(uid)
			end)
			b.MouseButton1Click:Connect(function()
				if Items.canWear(rec.itemId) then
					requestWear:FireServer(uid)
				elseif Items.canUse(rec.itemId) then
					requestUse:FireServer(uid)
				end
			end)
		end
	end

	local function rebuildSell()
		clearList(sellList)
		if not state then
			return
		end
		if state.carrying then
			local row = label(sellList, "Carry", "HOLDING  " .. state.carrying.name .. "  ·  " .. Format.cash(state.carrying.value or 0), Theme.bodyFont, 14, Theme.text)
			row.Size = UDim2.new(1, 0, 0, 22)
			row.LayoutOrder = 0
		end
		for _, rec in state.kept or {} do
			local b = pill(sellList, "Kept" .. rec.uid, "SELL  " .. Items.displayName(rec.itemId), Theme.night, UDim2.new(1, 0, 0, 40))
			b.LayoutOrder = 20
			local uid = rec.uid
			b.MouseButton1Click:Connect(function()
				sellKept:FireServer(uid)
			end)
		end
	end

	local function applyState(payload: any)
		if payload.kind == "tick" then
			targetCash = payload.cash
			incomeValue.Text = Format.income(payload.income) .. " from the stash"
			if state then
				state.cash = payload.cash
				state.income = payload.income
			end
			heatCard.Visible = (payload.heat or 0) > 0.2
			return
		end
		heatCard.Visible = (payload.heat or 0) > 0.2
		state = payload
		targetCash = payload.cash
		incomeValue.Text = Format.income(payload.income) .. " from the stash"
		local door = payload.door
		doorBtn.Text = "DOOR  " .. string.upper(door)
		if door == "Locked" then
			doorBtn.TextColor3 = Theme.warn
		elseif door == "Friends" then
			doorBtn.TextColor3 = Theme.friends
		else
			doorBtn.TextColor3 = Theme.ok
		end
		if payload.carrying then
			carryCard.Visible = true
			carryText.Text = payload.carrying.name .. "  ·  " .. string.upper(payload.carrying.rarity)
			carryText.TextColor3 = Theme.rarityColor(payload.carrying.rarity)
		else
			carryCard.Visible = false
		end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, payload.carrying == nil or payload.hunted == true)
		end
		rebuildHouse()
		rebuildShop()
		rebuildCloset()
		rebuildSell()
		sellBtn.Text = if payload.carrying then "SELL WHAT YOU'RE HOLDING" else "SELL SLOT " .. tostring(selectedSlot)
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
		elseif payload.kind == "sell" or payload.kind == "buy" then
			col = Theme.night
		elseif payload.kind == "stash" then
			col = Theme.ok
		end
		pStroke.Color = col
		bStroke.Color = col
		bKind.Text = string.upper(payload.kind or "")
		bKind.TextColor3 = col
		bTitle.Text = payload.title or ""
		bTitle.TextColor3 = Theme.text
		bSub.Text = payload.subtitle or ""
		banner.Visible = true
		banner.Size = UDim2.fromOffset(280, 78)
		TweenService:Create(banner, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(340, 92),
		}):Play()
		task.delay(1.85, function()
			if seq == bannerSeq then
				banner.Visible = false
			end
		end)
	end)

	local function refreshPromptChrome()
		pKey.Text = promptKeyText()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		stealTap.Visible = touch
		slapTap.Visible = touch
	end
	refreshPromptChrome()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshPromptChrome)

	local activePrompt: ProximityPrompt? = nil
	ProximityPromptService.PromptShown:Connect(function(pr)
		activePrompt = pr
		pAction.Text = pr.ActionText
		pObj.Text = pr.ObjectText
		pKey.Text = promptKeyText()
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
		local loot = world:FindFirstChild("Loot")
		if not loot then
			return nil
		end
		local best: string? = nil
		local bestD = 14
		local bestDropped: string? = nil
		local bestDroppedD = 14
		for _, inst in loot:GetChildren() do
			if inst:IsA("Model") and inst.PrimaryPart then
				local itemState = inst:GetAttribute("State")
				if itemState == "Shelf" or itemState == "Stashed" or itemState == "Dropped" then
					local d = (inst.PrimaryPart.Position - root.Position).Magnitude
					local uid = inst:GetAttribute("Uid")
					if typeof(uid) == "string" then
						if itemState == "Dropped" and d < bestDroppedD then
							bestDroppedD = d
							bestDropped = uid
						end
						if d < bestD then
							bestD = d
							best = uid
						end
					end
				end
			end
		end
		return bestDropped or best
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

	prompt.InputBegan:Connect(function()
		stealNow()
	end)
	stealTap.MouseButton1Click:Connect(stealNow)

	task.spawn(function()
		local inputs = ReplicatedStorage:WaitForChild("Inputs", 20)
		if not inputs then
			return
		end
		local context = inputs:WaitForChild("PlayContext", 10)
		if not context then
			return
		end
		local steal = context:WaitForChild("Steal", 10)
		if not (steal and steal:IsA("InputAction")) then
			return
		end
		local touch = steal:FindFirstChild("TouchBinding")
		if touch and touch:IsA("InputBinding") then
			touch.UIButton = stealTap
		end
		steal.Pressed:Connect(function()
			stealNow()
		end)
		local slap = context:WaitForChild("Slap", 10)
		if slap and slap:IsA("InputAction") then
			local slapTouch = slap:FindFirstChild("TouchBinding")
			if slapTouch and slapTouch:IsA("InputBinding") then
				slapTouch.UIButton = slapTap
			end
			slap.Pressed:Connect(function()
				requestSlap:FireServer()
			end)
		end
		local keep = context:WaitForChild("Keep", 10)
		if keep and keep:IsA("InputAction") then
			keep.Pressed:Connect(function()
				requestKeep:FireServer()
			end)
		end
		local use = context:WaitForChild("Use", 10)
		if use and use:IsA("InputAction") then
			use.Pressed:Connect(function()
				requestUse:FireServer()
			end)
		end
	end)
end

return Hud
