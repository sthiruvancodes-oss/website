--!nonstrict

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local StarterPlayer = game:GetService("StarterPlayer")

local Remotes = require(script.Parent:WaitForChild("Remotes"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local DoorService = require(script.Parent:WaitForChild("DoorService"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local RoundService = require(script.Parent:WaitForChild("RoundService"))

StarterPlayer.CameraMaxZoomDistance = 0.5
StarterPlayer.CameraMinZoomDistance = 0.5
StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
StarterPlayer.EnableMouseLockOption = false
StarterPlayer.CharacterWalkSpeed = 16
StarterPlayer.AutoJumpEnabled = false

Players.CharacterAutoLoads = false

if not Lighting:FindFirstChildOfClass("Atmosphere") then
	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.28
	atmo.Offset = 0.1
	atmo.Color = Color3.fromRGB(70, 74, 88)
	atmo.Decay = Color3.fromRGB(28, 24, 32)
	atmo.Glare = 0.15
	atmo.Haze = 1.4
	atmo.Parent = Lighting
end
if not Lighting:FindFirstChildOfClass("BloomEffect") then
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 0.9
	bloom.Parent = Lighting
end
if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.05
	cc.Contrast = 0.08
	cc.TintColor = Color3.fromRGB(255, 244, 230)
	cc.Parent = Lighting
end

Remotes.create()
MapBuilder.build()
DoorService.bind(Remotes.event("OpenDoor"))
CombatService.setHitRemote(Remotes.event("HitConfirm"))
CombatService.bindPlayerFire(Remotes.event("Fire"), Remotes.event("Reload"))
EconomyService.bind(Remotes.event("SetGun"))

Players.PlayerAdded:Connect(function(player)
	EconomyService.playerAdded(player)
	player:SetAttribute("Alive", false)
	player:SetAttribute("Side", "")
end)

Players.PlayerRemoving:Connect(function(player)
	EconomyService.playerRemoving(player)
end)

for _, player in Players:GetPlayers() do
	EconomyService.playerAdded(player)
end

RoundService.start()
