--!nonstrict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Guns = require(Shared:WaitForChild("Guns"))
local Viewmodel = require(script.Parent:WaitForChild("Viewmodel"))
local Hud = require(script.Parent:WaitForChild("Hud"))

local player = Players.LocalPlayer
local GunController = {}

local firing = false
local ads = false
local adsAlpha = 0
local lastShot = 0
local fireRemote: RemoteEvent
local reloadRemote: RemoteEvent
local hitRemote: RemoteEvent

local BASE_FOV = 70

local function camera()
	return workspace.CurrentCamera
end

local function hideCharacter(char: Model)
	for _, inst in char:GetDescendants() do
		if inst:IsA("BasePart") or inst:IsA("Decal") then
			inst.LocalTransparencyModifier = 1
		end
	end
end

local function gunDef()
	return Guns.get(player:GetAttribute("GunId") or Config.DefaultGunId)
end

local function tryFire()
	local def = gunDef()
	local now = os.clock()
	if now - lastShot < 60 / def.rpm then
		return
	end
	local mag = player:GetAttribute("Mag") or 0
	if mag <= 0 then
		reloadRemote:FireServer()
		return
	end
	lastShot = now
	local cam = camera()
	if not cam then
		return
	end
	fireRemote:FireServer(cam.CFrame.Position, cam.CFrame.LookVector)
	Viewmodel.kick(if def.kind == "shotgun" then 3.2 else if def.kind == "pistol" then 1.6 else 1.1)
end

function GunController.init(remotes: Folder)
	fireRemote = remotes:WaitForChild("Fire")
	reloadRemote = remotes:WaitForChild("Reload")
	hitRemote = remotes:WaitForChild("HitConfirm")

	Viewmodel.start()
	UserInputService.MouseIconEnabled = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

	player.CharacterAdded:Connect(function(char)
		task.wait()
		hideCharacter(char)
		char.DescendantAdded:Connect(function(inst)
			if inst:IsA("BasePart") or inst:IsA("Decal") then
				inst.LocalTransparencyModifier = 1
			end
		end)
		local hum = char:WaitForChild("Humanoid") :: Humanoid
		hum.CameraOffset = Vector3.new(0, 0.4, 0)
	end)
	if player.Character then
		hideCharacter(player.Character)
	end

	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			firing = true
			tryFire()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
			ads = true
			Hud.setAds(true)
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = Config.AdsWalkSpeed
			end
		elseif input.KeyCode == Enum.KeyCode.R then
			reloadRemote:FireServer()
		elseif input.KeyCode == Enum.KeyCode.One then
			remotes:WaitForChild("SetGun"):FireServer("Kestrel")
		elseif input.KeyCode == Enum.KeyCode.Two then
			remotes:WaitForChild("SetGun"):FireServer("Hearth")
		elseif input.KeyCode == Enum.KeyCode.Three then
			remotes:WaitForChild("SetGun"):FireServer("Ashwood")
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			firing = false
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
			ads = false
			Hud.setAds(false)
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = Config.WalkSpeed
			end
		end
	end)

	hitRemote.OnClientEvent:Connect(function(_pos, headshot)
		Hud.flashHit(headshot == true)
	end)

	player:GetAttributeChangedSignal("GunId"):Connect(function()
		Viewmodel.setGun(player:GetAttribute("GunId") or "Ashwood")
	end)
	Viewmodel.setGun(player:GetAttribute("GunId") or Config.DefaultGunId)

	RunService.RenderStepped:Connect(function(dt)
		local def = gunDef()
		local goal = if ads then 1 else 0
		adsAlpha += (goal - adsAlpha) * math.min(dt * 10, 1)
		Viewmodel.setAds(adsAlpha)
		local cam = camera()
		if cam then
			cam.FieldOfView = BASE_FOV + (def.adsFov - BASE_FOV) * adsAlpha
		end
		if firing and def.auto then
			tryFire()
		end
		local phaseFolder = ReplicatedStorage:FindFirstChild("GameState")
		local phaseVal = phaseFolder and phaseFolder:FindFirstChild("Phase")
		local phaseName = if phaseVal then (phaseVal :: StringValue).Value else "Intermission"
		local inRound = phaseName == "Live" or phaseName == "Countdown"
		Viewmodel.setHidden(not inRound or player.Character == nil)
		if inRound then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		else
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		if player.Character then
			hideCharacter(player.Character)
		end
	end)
end

return GunController
