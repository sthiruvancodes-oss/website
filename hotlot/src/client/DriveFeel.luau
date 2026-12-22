--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local restFov = 70

local DriveFeel = {}

function DriveFeel.start()
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if seat and seat:IsA("VehicleSeat") then
			local speed = seat.AssemblyLinearVelocity.Magnitude
			local target = restFov + math.clamp(speed / 8, 0, 18)
			cam.FieldOfView += (target - cam.FieldOfView) * 0.12
		else
			cam.FieldOfView += (restFov - cam.FieldOfView) * 0.08
		end
	end)
end

return DriveFeel
