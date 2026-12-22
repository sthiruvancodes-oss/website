--!nonstrict

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local DoorService = {}

local open = {}

local function hingeCFrame(model: Model, angle: number): CFrame
	local closed = (model:FindFirstChild("ClosedCFrame") :: CFrameValue).Value
	local slab = model.PrimaryPart
	if not slab then
		return closed
	end
	local size = slab.Size
	local offset
	if size.X > size.Z then
		offset = CFrame.new(-size.X / 2, 0, 0)
	else
		offset = CFrame.new(0, 0, -size.Z / 2)
	end
	local hinge = closed * offset
	return hinge * CFrame.Angles(0, math.rad(angle), 0) * offset:Inverse()
end

function DoorService.toggle(model: Model)
	if not model or not model.PrimaryPart then
		return
	end
	local id = model
	local now = open[id] == true
	local goal = if now then 0 else 85
	open[id] = not now
	local prompt = model.PrimaryPart:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.ActionText = if now then "Open" else "Close"
	end
	local tween = TweenService:Create(
		model.PrimaryPart,
		TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = hingeCFrame(model, goal) }
	)
	tween:Play()
end

function DoorService.bind(openRemote: RemoteEvent)
	for _, model in CollectionService:GetTagged("Door") do
		if model:IsA("Model") and model.PrimaryPart then
			local prompt = model.PrimaryPart:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Triggered:Connect(function()
					DoorService.toggle(model)
				end)
			end
		end
	end

	openRemote.OnServerEvent:Connect(function(_player, model)
		if typeof(model) == "Instance" and model:IsA("Model") and CollectionService:HasTag(model, "Door") then
			DoorService.toggle(model)
		end
	end)
end

return DoorService
