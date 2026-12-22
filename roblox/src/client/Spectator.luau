--!nonstrict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local Spectator = {}

-- Pulled-back 3/4 of the whole house (not a window peek — that looked empty at night).
local LOBBY_CF = CFrame.lookAt(Vector3.new(46, 32, -56), Vector3.new(0, 10, 0))
local YARD_CF = CFrame.lookAt(Vector3.new(-40, 26, 50), Vector3.new(0, 8, 0))

function Spectator.start()
	RunService:BindToRenderStep("CedarSpectator", Enum.RenderPriority.Camera.Value - 1, function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
			if cam.CameraType ~= Enum.CameraType.Custom then
				cam.CameraType = Enum.CameraType.Custom
			end
			return
		end
		cam.CameraType = Enum.CameraType.Scriptable
		local state = ReplicatedStorage:FindFirstChild("GameState")
		local phase = state and state:FindFirstChild("Phase")
		local t = os.clock()
		local base = if phase and phase.Value == "Ended" then YARD_CF else LOBBY_CF
		cam.CFrame = base * CFrame.new(math.sin(t * 0.15) * 1.2, math.sin(t * 0.12) * 0.3, 0)
		cam.FieldOfView = 62
	end)
end

return Spectator
