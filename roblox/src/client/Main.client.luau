--!nonstrict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hud = require(script.Parent:WaitForChild("Hud"))
local GunController = require(script.Parent:WaitForChild("GunController"))
local ShopUi = require(script.Parent:WaitForChild("ShopUi"))
local Spectator = require(script.Parent:WaitForChild("Spectator"))

local player = Players.LocalPlayer
player.CameraMaxZoomDistance = 0.5
player.CameraMinZoomDistance = 0.5
player.CameraMode = Enum.CameraMode.LockFirstPerson

ReplicatedStorage:WaitForChild("GameState")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

Spectator.start()
Hud.init()
GunController.init(remotes)
ShopUi.init(remotes)

task.spawn(function()
	local world = workspace:WaitForChild("World", 8)
	local house = world and world:FindFirstChild("CedarHouse")
	if house then
		Hud.setMapMissing(nil)
		return
	end
	Hud.setMapMissing(
		"No Cedar House. Connect Rojo, then press Play (not Run / not edit view). Explorer should show Workspace.World.CedarHouse."
	)
end)
