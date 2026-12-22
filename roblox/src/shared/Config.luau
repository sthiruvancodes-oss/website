--!strict

local Config = {
	GameName = "Cedar Hold",
	MapName = "Cedar House",

	TeamSize = 4,
	RoundSeconds = 180,
	IntermissionSeconds = 12,
	CountdownSeconds = 4,
	EndSeconds = 6,

	DefaultMode = "Bots", -- "PvP" | "Bots"
	DefaultGunId = "Ashwood",

	MaxHealth = 100,
	WalkSpeed = 16,
	AdsWalkSpeed = 11,

	HolderColor = Color3.fromRGB(72, 168, 186),
	BreacherColor = Color3.fromRGB(196, 92, 58),
	TimerColor = Color3.fromRGB(232, 168, 64),

	KillCash = 35,
	WinCash = 50,
	PlayCash = 20,
	StartingCash = 150,

	HeadshotMultiplier = 1.5,
	MaxShotDistance = 420,
}

return Config
