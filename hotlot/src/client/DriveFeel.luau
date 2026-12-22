--!strict
-- Client actually moves the car. VehicleSeat torque alone is easy to lose
-- when the assembly is welded parts.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local restFov = 70

local DriveFeel = {}

local function throttleAndSteer(seat: VehicleSeat): (number, number)
	local t = seat.ThrottleFloat
	local s = seat.SteerFloat
	if math.abs(t) > 0.05 or math.abs(s) > 0.05 then
		return t, s
	end
	t, s = 0, 0
	if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
		t += 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
		t -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		s -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		s += 1
	end
	return t, s
end

function DriveFeel.start()
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if seat and seat:IsA("VehicleSeat") then
			local t, s = throttleAndSteer(seat)
			local look = Vector3.new(seat.CFrame.LookVector.X, 0, seat.CFrame.LookVector.Z)
			if look.Magnitude > 0.05 then
				look = look.Unit
			else
				look = Vector3.new(0, 0, -1)
			end
			local maxSpeed = math.max(seat.MaxSpeed, 60)
			local vel = seat.AssemblyLinearVelocity
			local desired = look * (t * maxSpeed)
			local blend = math.clamp(dt * 8, 0.08, 0.35)
			seat.AssemblyLinearVelocity = Vector3.new(
				vel.X + (desired.X - vel.X) * blend,
				vel.Y,
				vel.Z + (desired.Z - vel.Z) * blend
			)
			if math.abs(s) > 0.05 then
				seat.AssemblyAngularVelocity = Vector3.new(0, -s * math.max(seat.TurnSpeed, 2) * 2.2, 0)
			else
				local av = seat.AssemblyAngularVelocity
				seat.AssemblyAngularVelocity = Vector3.new(av.X * 0.6, av.Y * 0.7, av.Z * 0.6)
			end
			if cam then
				local speed = seat.AssemblyLinearVelocity.Magnitude
				local target = restFov + math.clamp(speed / 8, 0, 18)
				cam.FieldOfView += (target - cam.FieldOfView) * 0.12
			end
		elseif cam then
			cam.FieldOfView += (restFov - cam.FieldOfView) * 0.08
		end
	end)
end

return DriveFeel
