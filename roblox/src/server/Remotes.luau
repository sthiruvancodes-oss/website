--!nonstrict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local REMOTE_NAMES = {
	"Fire",
	"Reload",
	"SetMode",
	"SetGun",
	"HitConfirm",
	"RoundEvent",
	"OpenDoor",
}

local VALUE_NAMES = {
	Phase = "Intermission",
	Mode = "Bots",
	TimeLeft = 0,
	HolderAlive = 0,
	BreacherAlive = 0,
	Round = 0,
	Message = "",
	Winner = "",
}

local Remotes = {}

function Remotes.create()
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage

	for _, name in REMOTE_NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end

	local state = ReplicatedStorage:FindFirstChild("GameState")
	if state then
		state:Destroy()
	end

	state = Instance.new("Folder")
	state.Name = "GameState"
	state.Parent = ReplicatedStorage

	for name, default in VALUE_NAMES do
		local value
		if typeof(default) == "number" then
			value = Instance.new("IntValue")
		else
			value = Instance.new("StringValue")
		end
		value.Name = name
		value.Value = default
		value.Parent = state
	end

	return folder, state
end

function Remotes.folder(): Folder
	return ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

function Remotes.state(): Folder
	return ReplicatedStorage:WaitForChild("GameState") :: Folder
end

function Remotes.event(name: string): RemoteEvent
	return Remotes.folder():WaitForChild(name) :: RemoteEvent
end

function Remotes.getState(name: string): Instance
	return Remotes.state():WaitForChild(name)
end

return Remotes
