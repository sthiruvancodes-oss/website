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
