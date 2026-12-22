--!strict

local World = require(script.Parent.World)
local GameService = require(script.Parent.GameService)

local _, stalls, garages = World.build()
GameService.start(stalls, garages)
