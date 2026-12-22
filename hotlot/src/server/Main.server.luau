--!strict

local World = require(script.Parent.World)
local GameService = require(script.Parent.GameService)
local ItemFactory = require(script.Parent.ItemFactory)

ItemFactory.preload()
local _, shelves, houses, fencePad = World.build()
GameService.start(shelves, houses, fencePad)
