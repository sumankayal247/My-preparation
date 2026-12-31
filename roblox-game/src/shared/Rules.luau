local Rules = {}

function Rules.activate(state, now, hasPass, config)
	if state and now < state.readyAt then
		return nil
	end
	local activeUntil = now + config.PowerDuration
	local cooldown = hasPass and config.PassCooldown or config.Cooldown
	return { activeUntil = activeUntil, readyAt = activeUntil + cooldown }
end

-- roll is in [0, 1); rarest creatures sit at the low end
function Rules.hatch(odds, roll)
	local names = {}
	local total = 0
	for name, weight in odds do
		if weight > 0 then
			table.insert(names, name)
			total += weight
		end
	end
	table.sort(names, function(a, b)
		return odds[a] < odds[b]
	end)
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
	return { coins = 0, creatures = { [config.Starter] = 1 }, equipped = config.Starter, step = 1 }
end

function Rules.addCreature(data, name)
	data.creatures[name] = (data.creatures[name] or 0) + 1
end

function Rules.income(data, config)
	local total = 0
	for name, level in data.creatures do
		total += config.Creatures[name].income * level
	end
	return total
end

function Rules.sanitize(saved, config)
	local data = Rules.newData(config)
	if type(saved) ~= "table" then
		return data
	end
	data.coins = tonumber(saved.coins) or 0
	data.step = tonumber(saved.step) or 1
	for name, level in saved.creatures or {} do
		if config.Creatures[name] then
			data.creatures[name] = level
		end
	end
	if data.creatures[saved.equipped] then
		data.equipped = saved.equipped
	end
	return data
end

local STEPS = { grab = { 1, 2 }, lost = { 2, 1 }, hatch = { 2, 3 }, power = { 3, 4 } }

function Rules.tutorial(data, event)
	local from, to = table.unpack(STEPS[event])
	if data.step == from then
		data.step = to
	end
end

return Rules
