--!nonstrict

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local Remotes = require(script.Parent:WaitForChild("Remotes"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local DoorService = require(script.Parent:WaitForChild("DoorService"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local RoundService = require(script.Parent:WaitForChild("RoundService"))

-- New baseplates often enable streaming. With CharacterAutoLoads = false there is
-- no character to stream around, so the client would see an empty world.
Workspace.StreamingEnabled = false
Workspace.FallenPartsDestroyHeight = -400

StarterPlayer.CameraMaxZoomDistance = 0.5
StarterPlayer.CameraMinZoomDistance = 0.5
StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
StarterPlayer.EnableMouseLockOption = false
StarterPlayer.CharacterWalkSpeed = 16
StarterPlayer.AutoJumpEnabled = false

Players.CharacterAutoLoads = false

Lighting.ClockTime = 18.2
Lighting.Brightness = 2.2
Lighting.Ambient = Color3.fromRGB(107, 102, 97)
Lighting.OutdoorAmbient = Color3.fromRGB(82, 87, 102)
Lighting.FogStart = 120
Lighting.FogEnd = 600

local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
if not atmo then
	atmo = Instance.new("Atmosphere")
	atmo.Parent = Lighting
end
atmo.Density = 0.18
atmo.Offset = 0.1
atmo.Color = Color3.fromRGB(90, 96, 110)
atmo.Decay = Color3.fromRGB(40, 36, 44)
atmo.Glare = 0.1
atmo.Haze = 0.35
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

local built, buildErr = pcall(MapBuilder.build)
if not built then
	warn("[Cedar Hold] MapBuilder failed: ", buildErr)
else
	local world = Workspace:FindFirstChild("World")
	local count = if world then #world:GetDescendants() else 0
	print(`[Cedar Hold] Cedar House built ({count} instances). Explorer: Workspace.World.CedarHouse`)
	if count < 20 then
		warn("[Cedar Hold] Map is suspiciously small. Rojo may not have synced MapBuilder.")
	end
end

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
