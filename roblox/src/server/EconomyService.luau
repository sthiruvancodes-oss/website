--!nonstrict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Guns = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Guns"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local CombatService = require(script.Parent:WaitForChild("CombatService"))

local EconomyService = {}

local cash: { [Player]: number } = {}
local owned: { [Player]: { [string]: boolean } } = {}
local loadout: { [Player]: string } = {}

local function ensure(player: Player)
	if cash[player] == nil then
		cash[player] = Config.StartingCash
	end
	if owned[player] == nil then
		owned[player] = { Kestrel = true, Hearth = true, Ashwood = true }
	end
	if loadout[player] == nil then
		loadout[player] = Config.DefaultGunId
	end
end

function EconomyService.playerAdded(player: Player)
	ensure(player)
	player:SetAttribute("Cash", cash[player])
	player:SetAttribute("GunId", loadout[player])
end

function EconomyService.playerRemoving(player: Player)
	cash[player] = nil
	owned[player] = nil
	loadout[player] = nil
end

function EconomyService.getGun(player: Player): string
	ensure(player)
	return loadout[player]
end

function EconomyService.addCash(player: Player, amount: number)
	ensure(player)
	cash[player] += amount
	player:SetAttribute("Cash", cash[player])
end

function EconomyService.setGun(player: Player, gunId: string)
	ensure(player)
	local def = Guns.get(gunId)
	if not def then
		return false
	end
	if not owned[player][def.id] then
		if cash[player] < def.price then
			return false
		end
		cash[player] -= def.price
		owned[player][def.id] = true
		player:SetAttribute("Cash", cash[player])
	end
	loadout[player] = def.id
	player:SetAttribute("GunId", def.id)
	if player.Character then
		CombatService.equip(player.Character, def.id)
	end
	return true
end

function EconomyService.bind(setGunRemote: RemoteEvent)
	setGunRemote.OnServerEvent:Connect(function(player, gunId)
		if typeof(gunId) ~= "string" then
			return
		end
		EconomyService.setGun(player, gunId)
	end)
end

return EconomyService
