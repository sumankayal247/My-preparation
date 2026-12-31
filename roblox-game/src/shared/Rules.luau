-- Game rules with no Roblox services, so they can be tested on their own.
local Rules = {}

function Rules.activate(state, now, hasPass, config)
	if state and now < state.readyAt then
		return nil
	end
	local activeUntil = now + config.PowerDuration
	return { activeUntil = activeUntil, readyAt = activeUntil + (hasPass and config.PassCooldown or config.Cooldown) }
end

-- roll is in [0, 1)
function Rules.hatch(odds, roll)
	local names, total = {}, 0
	for name, weight in odds do
		table.insert(names, name)
		total += weight
	end
	table.sort(names)
	local mark = roll * total
	for _, name in names do
		mark -= odds[name]
		if mark < 0 then
			return name
		end
	end
	return names[#names]
end

function Rules.newData(config)
	return { coins = 0, house = 1, step = 1, creatures = { [config.Starter] = 1 }, equipped = config.Starter, powerReady = 0 }
end

function Rules.addCreature(data, name)
	data.creatures[name] = (data.creatures[name] or 0) + 1
end

function Rules.income(data, config)
	local total = 0
	for name, level in data.creatures do
		total += config.Creatures[name].income * level
	end
	return total * config.Houses[data.house].multiplier
end

function Rules.upgradeHouse(data, config)
	local nextHouse = config.Houses[data.house + 1]
	if not nextHouse or data.coins < nextHouse.cost then
		return false
	end
	data.coins -= nextHouse.cost
	data.house += 1
	return true
end

local function whole(value, low, high, default)
	if type(value) ~= "number" or value ~= value then
		return default
	end
	return math.clamp(math.floor(value), low, high)
end

function Rules.sanitize(saved, config)
	local data = Rules.newData(config)
	if type(saved) ~= "table" then
		return data
	end
	data.coins = whole(saved.coins, 0, 1e15, 0)
	data.house = whole(saved.house, 1, #config.Houses, 1)
	data.step = whole(saved.step, 1, 4, 1)
	data.powerReady = whole(saved.powerReady, 0, 1e11, 0)
	if type(saved.creatures) == "table" then
		for name, level in saved.creatures do
			if config.Creatures[name] then
				data.creatures[name] = whole(level, 1, 1e6, 1)
			end
		end
	end
	if saved.equipped and data.creatures[saved.equipped] then
		data.equipped = saved.equipped
	end
	return data
end

-- first-time guide: 1 grab an egg, 2 bring it home, 3 use a power, 4 finished
local STEPS = { grab = { 1, 2 }, lost = { 2, 1 }, hatch = { 2, 3 }, power = { 3, 4 } }

function Rules.tutorial(data, event)
	if data.step == STEPS[event][1] then
		data.step = STEPS[event][2]
	end
end

-- victim and thief are session tables; the wild is the only place eggs can be stolen
function Rules.canSteal(victim, thief, now, victimZ, thiefZ, config, border)
	return victim.carrying ~= nil
		and thief.carrying == nil
		and now >= (victim.immuneUntil or 0)
		and victimZ < border
		and thiefZ < border
		and victim.data.step >= 3 -- players still in the tutorial are left alone
		and thief.data.step >= 3
		and now >= ((victim.robbedBy or {})[thief] or 0)
end

-- false when a carrier covered more ground than their speed allows
function Rules.moveOk(distance, seconds, speed)
	return distance <= speed * seconds * 1.6 + 12
end

return Rules
