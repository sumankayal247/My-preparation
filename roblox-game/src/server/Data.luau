-- Saving, with a lock so two servers never overwrite each other's copy.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)

local Data = {}
local LOCK_SECONDS = 300
local SERVER = game.JobId ~= "" and game.JobId or "studio"

local storeOk, store = pcall(DataStoreService.GetDataStore, DataStoreService, "CritterClash_v1")

-- returns data, or nil when it could not be read safely
function Data.load(player)
	if not storeOk then
		return nil
	end
	local key = tostring(player.UserId)
	for attempt = 1, 6 do
		local mine = false
		local ok, saved = pcall(store.UpdateAsync, store, key, function(old)
			old = old or {}
			local lock = old.lock
			-- the last attempt takes over, so a crashed server can't lock anyone out
			mine = not lock or lock.server == SERVER or os.time() - lock.time > LOCK_SECONDS or attempt == 6
			if not mine then
				return nil
			end
			old.lock = { server = SERVER, time = os.time() }
			return old
		end)
		if ok and mine then
			return Rules.sanitize(saved, Config)
		end
		if not player.Parent then
			return nil
		end
		task.wait(4)
	end
	return nil
end

-- `seen` is when they last played, if not now
function Data.save(player, data, release, seen)
	for _ = 1, 3 do
		local ok, err = pcall(store.UpdateAsync, store, tostring(player.UserId), function(old)
			local lock = old and old.lock
			if lock and lock.server ~= SERVER then
				return nil -- another server owns this player now
			end
			local copy = table.clone(data)
			copy.seen = seen or os.time()
			copy.lock = if release then nil else { server = SERVER, time = os.time() }
			return copy
		end)
		if ok then
			return true
		end
		warn("Save failed, retrying: " .. tostring(err))
		task.wait(1)
	end
	return false
end

return Data
