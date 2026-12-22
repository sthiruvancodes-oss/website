--!strict

-- Session-locked player saves. One key per player, read once on join, written on a timer and on leave.
-- A profile that failed to load is never written, so a data store outage cannot wipe anyone.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local PlayerData = {}

export type Status = "ok" | "offline" | "failed"

local STORE_NAME = "PlayerData"
local LOCK_EXPIRY = 300
local MAX_TRIES = 6

local sessionId = HttpService:GenerateGUID(false)
local store: any = nil
local offline = false
local busy: { [number]: boolean } = {}
local owned: { [number]: boolean } = {}
local pending = 0

PlayerData.retryDelay = 2

local function getStore(): any
	if store or offline then
		return store
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		offline = true
		warn("[Hot Lot] saving is off (publish the place to turn it on): " .. tostring(result))
	end
	return store
end

-- Lets tests swap in a fake store and pretend to be another server.
function PlayerData.configure(fakeStore: any, id: string?)
	store = fakeStore
	offline = false
	sessionId = id or sessionId
	table.clear(owned)
end

local function keyFor(userId: number): string
	return "User_" .. userId
end

-- Requests for one player run strictly in order, so a slow retry can never overwrite a newer save.
local function inOrder(userId: number, fn: () -> ())
	pending += 1
	while busy[userId] do
		task.wait(0.1)
	end
	busy[userId] = true
	local ok, err = pcall(fn)
	busy[userId] = nil
	pending -= 1
	if not ok then
		warn("[Hot Lot] save error: " .. tostring(err))
	end
end

local function backoff(try: number)
	local base = math.min(16, PlayerData.retryDelay * 2 ^ (try - 1))
	task.wait(base * (0.75 + math.random() * 0.5))
end

function PlayerData.load(userId: number): ({ [string]: any }?, Status)
	local target = getStore()
	if not target then
		return nil, "offline"
	end
	local data: { [string]: any }? = nil
	local status: Status = "failed"
	inOrder(userId, function()
		for try = 1, MAX_TRIES do
			local locked = false
			local ok, result = pcall(function()
				return target:UpdateAsync(keyFor(userId), function(old: any)
					local record = old or {}
					local lock = record.lock
					locked = lock ~= nil and lock.id ~= sessionId and os.time() - lock.at < LOCK_EXPIRY
					if locked then
						return nil
					end
					record.lock = { id = sessionId, at = os.time() }
					return record, { userId }
				end)
			end)
			if ok and not locked and result then
				owned[userId] = true
				data = result.data
				status = "ok"
				return
			end
			if not ok then
				warn("[Hot Lot] load retry " .. try .. ": " .. tostring(result))
			end
			if try < MAX_TRIES then
				backoff(try)
			end
		end
	end)
	return data, status
end

-- Pass data = nil to release the lock without touching what is saved.
function PlayerData.save(userId: number, data: { [string]: any }?, release: boolean): boolean
	local target = getStore()
	if not target or not owned[userId] then
		return false
	end
	local saved = false
	inOrder(userId, function()
		for try = 1, MAX_TRIES do
			local lost = false
			local ok, result = pcall(function()
				return target:UpdateAsync(keyFor(userId), function(old: any)
					local record = old or {}
					lost = record.lock == nil or record.lock.id ~= sessionId
					if lost then
						return nil
					end
					if data then
						record.data = data
					end
					record.lock = if release then nil else { id = sessionId, at = os.time() }
					return record, { userId }
				end)
			end)
			if ok then
				saved = not lost
				if lost or release then
					owned[userId] = nil
				end
				return
			end
			warn("[Hot Lot] save retry " .. try .. ": " .. tostring(result))
			if try < MAX_TRIES then
				backoff(try)
			end
		end
	end)
	return saved
end

function PlayerData.flush(timeout: number)
	local stop = os.clock() + timeout
	while pending > 0 and os.clock() < stop do
		task.wait(0.1)
	end
end

return PlayerData
