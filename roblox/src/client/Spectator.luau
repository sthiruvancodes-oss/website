--!nonstrict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local Spectator = {}

-- Look through the original bedroom window into Cedar House (lobby / dead cam).
local LOBBY_CF = CFrame.lookAt(Vector3.new(-12, 18.4, -28), Vector3.new(-12, 15.2, -4))
local YARD_CF = CFrame.lookAt(Vector3.new(18, 14, -40), Vector3.new(0, 10, 0))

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
