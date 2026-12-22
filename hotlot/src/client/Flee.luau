--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer
local Flee = {}

function Flee.mount()
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
	if not remotes then
		return
	end
	local requestSprint = remotes:WaitForChild("RequestSprint", 10) :: RemoteEvent
	local requestSlide = remotes:WaitForChild("RequestSlide", 10) :: RemoteEvent
	local requestBhop = remotes:WaitForChild("RequestBhop", 10) :: RemoteEvent
	if not (requestSprint and requestSlide and requestBhop) then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "HotLotFlee"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local function touchButton(name: string, text: string, y: number): TextButton
		local button = Instance.new("TextButton")
		button.Name = name
		button.AutoButtonColor = false
		button.AnchorPoint = Vector2.new(0, 1)
		button.Position = UDim2.new(0, 16, 1, y)
		button.Size = UDim2.fromOffset(72, 72)
		button.BackgroundColor3 = Color3.fromRGB(22, 24, 32)
		button.Font = Enum.Font.GothamBold
		button.Text = text
		button.TextSize = 13
		button.TextColor3 = Color3.fromRGB(255, 220, 140)
		button.Visible = false
		button.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 36)
		corner.Parent = button
		return button
	end

	local sprintTap = touchButton("SprintTap", "RUN", -86)
	local slideTap = touchButton("SlideTap", "SLIDE", -168)

	local sprinting = false
	local lastLand = 0
	local jumpQueued = 0
	local slidingUntil = 0

	local function setSprint(held: boolean)
		if sprinting == held then
			return
		end
		sprinting = held
		requestSprint:FireServer(held)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			local carrying = player:GetAttribute("CarryingLoot") == true
			if held then
				hum.WalkSpeed = if carrying then Config.carrySprintSpeed else Config.sprintWalkSpeed
			end
		end
	end

	local function trySlide()
		if not sprinting then
			return
		end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not hum or hum.MoveDirection.Magnitude < 0.2 then
			return
		end
		local now = os.clock()
		if now < slidingUntil then
			return
		end
		slidingUntil = now + 0.55
		requestSlide:FireServer()
		hum.WalkSpeed = Config.slideSpeed
		local oldHip = hum.HipHeight
		hum.HipHeight = math.max(0, oldHip - 1.1)
		task.delay(0.45, function()
			if hum.Parent then
				hum.HipHeight = oldHip
			end
		end)
	end

	local function refreshTouch()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		sprintTap.Visible = touch
		slideTap.Visible = touch
	end
	refreshTouch()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshTouch)

	sprintTap.MouseButton1Down:Connect(function()
		setSprint(true)
	end)
	sprintTap.MouseButton1Up:Connect(function()
		setSprint(false)
	end)
	slideTap.MouseButton1Click:Connect(trySlide)

	UserInputService.JumpRequest:Connect(function()
		jumpQueued = os.clock()
	end)

	local function bindCharacter(char: Model)
		local hum = char:WaitForChild("Humanoid", 8)
		if not (hum and hum:IsA("Humanoid")) then
			return
		end
		hum.StateChanged:Connect(function(_, newState)
			if newState ~= Enum.HumanoidStateType.Landed and newState ~= Enum.HumanoidStateType.Running then
				return
			end
			local now = os.clock()
			if now - lastLand < 0.08 then
				return
			end
			lastLand = now
			if not sprinting or now - jumpQueued > 0.16 then
				return
			end
			local root = char:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local vel = root.AssemblyLinearVelocity
				local flat = Vector3.new(vel.X, 0, vel.Z)
				if flat.Magnitude > 8 then
					local boosted = math.min(flat.Magnitude + 3.2, Config.sprintWalkSpeed + Config.bhopMax)
					root.AssemblyLinearVelocity = flat.Unit * boosted + Vector3.new(0, vel.Y, 0)
				end
			end
			requestBhop:FireServer()
			jumpQueued = 0
		end)
	end

	if player.Character then
		task.spawn(bindCharacter, player.Character)
	end
	player.CharacterAdded:Connect(bindCharacter)

	task.spawn(function()
		local inputs = ReplicatedStorage:WaitForChild("Inputs", 20)
		local context = inputs and inputs:WaitForChild("PlayContext", 10)
		if not context then
			return
		end
		local sprint = context:WaitForChild("Sprint", 10)
		if sprint and sprint:IsA("InputAction") then
			local touch = sprint:FindFirstChild("TouchBinding")
			if touch and touch:IsA("InputBinding") then
				touch.UIButton = sprintTap
			end
			sprint.Pressed:Connect(function()
				setSprint(true)
			end)
			sprint.Released:Connect(function()
				setSprint(false)
			end)
		end
		local slide = context:WaitForChild("Slide", 10)
		if slide and slide:IsA("InputAction") then
			local touch = slide:FindFirstChild("TouchBinding")
			if touch and touch:IsA("InputBinding") then
				touch.UIButton = slideTap
			end
			slide.Pressed:Connect(trySlide)
		end
	end)
end

return Flee
