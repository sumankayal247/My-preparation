-- Game rules with no Roblox services, so they can be tested on their own.
local Combat = require("./Combat")
local Journey = require("./Journey")
local Style = require("./Style")

local Rules = {}

function Rules.activate(state, now, hasPass, config)
	if state and now < state.readyAt then
		return nil
	end
	local activeUntil = now + config.PowerDuration
	return { activeUntil = activeUntil, readyAt = activeUntil + (hasPass and config.PassCooldown or config.Cooldown) }
end

local MOST = 1e300 -- saves can hold numbers up to about 1e308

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
	return {
		coins = 0, earned = 0, house = 1, step = 1, creatures = { [config.Starter] = 1 }, equipped = config.Starter, powerReady = 0,
		level = 1, xp = 0, train = 0, stage = 1, hunts = 0, dry = 0, forms = {}, quests = {},
		boosts = {}, dailyDay = 0, gifts = 0, bountyDay = 0, bounty = 0, talents = {}, gear = {}, seen = 0, visits = 0, comeback = false, style = {}, wins = 0, show = {}, team = {}, weapons = { [Combat.STARTER] = 1 }, weapon = Combat.STARTER, eggDay = 0, found = {},
	}
end

function Rules.addCreature(data, name)
	data.creatures[name] = (data.creatures[name] or 0) + 1
end

-- what the home earns a second, without boosts and talents
function Rules.base(data, config)
	local total = 0
	for name, level in data.creatures do
		total += config.Creatures[name].income * Journey.copies(level) * config.Forms[data.forms[name] or 1].multiplier
	end
	return total * Rules.house(data.house, config).multiplier * Journey.realmIncome(data.stage)
end

function Rules.income(data, config)
	return Rules.base(data, config) * Journey.boost(data, "coins") * Combat.fortune(data)
end

-- coins from work: they count for the ranking even after being spent
function Rules.earn(data, config)
	Rules.gain(data, Rules.income(data, config))
end

function Rules.gain(data, amount)
	data.coins = math.min(data.coins + amount, MOST)
	data.earned = math.min(data.earned + amount, MOST)
end

-- the beast to show off: highest tier, then the one earning most
function Rules.best(data, config)
	local best, rank
	for name, level in data.creatures do
		local info = config.Creatures[name]
		local value = config.Tiers[info.tier].order * 1e9 + info.income * level * config.Forms[data.forms[name] or 1].multiplier + (name == data.equipped and 0.5 or 0)
		if not rank or value > rank or (value == rank and name < best) then
			best, rank = name, value
		end
	end
	return best
end

-- who stands where: the owner's choices first, then the best of the rest
Rules.STANDS = 4
function Rules.showcase(data, config)
	local list, used = {}, {}
	for slot = 1, Rules.STANDS do
		local name = data.show[tostring(slot)]
		if name and data.creatures[name] and not used[name] then
			list[slot], used[name] = name, true
		end
	end
	local rest = {}
	for name in data.creatures do
		if not used[name] then
			table.insert(rest, name)
		end
	end
	table.sort(rest, function(a, b)
		local x, y = config.Creatures[a].income, config.Creatures[b].income
		return x > y or (x == y and a < b)
	end)
	for slot = 1, Rules.STANDS do
		list[slot] = list[slot] or table.remove(rest, 1)
	end
	return list
end

-- how many beasts come along: two for everyone, a third with the pass
function Rules.slots(packs)
	return packs and packs.Trio and 3 or 2
end

-- who runs beside the player: the leader, then the helpers they chose, then the strongest others
function Rules.team(data, slots, config)
	local list, used = { data.equipped }, { [data.equipped] = true }
	local rest = {}
	for name in data.creatures do
		table.insert(rest, name)
	end
	table.sort(rest, function(a, b)
		local x, y = Journey.beastPower(data, a, config), Journey.beastPower(data, b, config)
		return x > y or (x == y and a < b)
	end)
	local picked = {} -- every choice has its place before the rest fill the gaps
	for slot = 2, slots do
		local name = data.team[tostring(slot)]
		if name and data.creatures[name] and not used[name] then
			picked[slot], used[name] = name, true
		end
	end
	for slot = 2, slots do
		local name = picked[slot]
		for _, other in rest do
			if not name and not used[other] then
				name, used[other] = other, true
			end
		end
		list[slot] = name
	end
	return list
end

-- puts a beast in a slot; if it's in the team already, the two trade places
function Rules.assign(data, slot, name, slots, config)
	if type(name) ~= "string" or not data.creatures[name] or type(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > slots then
		return false
	end
	local list = Rules.team(data, slots, config)
	local from, before = table.find(list, name), list[slot]
	if (from == slot and slot == 1) or (not before and from) then
		return false -- a helper who joined by itself may still be chosen for good
	end
	local function put(at, who)
		if at == 1 then
			data.equipped = who
		else
			data.team[tostring(at)] = who
		end
	end
	if from then
		put(from, before)
	end
	put(slot, name)
	return true
end

-- place is "1" to "4" at home, or "podium". Two stands swap when the beast already stands on another
function Rules.show(data, place, name, config)
	if type(place) ~= "string" or type(name) ~= "string" or not data.creatures[name] then
		return false
	elseif place == "podium" then
		data.show.podium = name
		return true
	end
	local slot = tonumber(place)
	if not slot or slot % 1 ~= 0 or slot < 1 or slot > Rules.STANDS then
		return false
	end
	local list = Rules.showcase(data, config)
	local from = table.find(list, name)
	if from then
		data.show[tostring(from)] = list[slot]
	end
	data.show[tostring(slot)] = name
	return true
end

-- the beast others see on the podium and the ranking
function Rules.star(data, config)
	local chosen = data.show.podium
	return chosen and data.creatures[chosen] and chosen or Rules.best(data, config)
end

-- players in ranking order; ties go to whoever joined first, so places never flicker
function Rules.ranking(list)
	local sorted = table.clone(list)
	table.sort(sorted, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.order < b.order
	end)
	return sorted
end

-- after the last design, a home can still be made richer without end
Rules.MOST_HOUSE = 200
function Rules.house(level, config)
	local last = #config.Houses
	if level <= last then
		return config.Houses[level]
	elseif level > Rules.MOST_HOUSE then
		return nil
	end
	local top = config.Houses[last]
	return { cost = top.cost * 6 ^ (level - last), multiplier = top.multiplier + 1.5 * (level - last) }
end

function Rules.upgradeHouse(data, config)
	local nextHouse = Rules.house(data.house + 1, config)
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
	data.coins = whole(saved.coins, 0, MOST, 0)
	data.earned = whole(saved.earned, 0, MOST, data.coins)
	data.house = whole(saved.house, 1, Rules.MOST_HOUSE, 1)
	data.step = whole(saved.step, 1, 4, 1)
	data.powerReady = whole(saved.powerReady, 0, 1e11, 0)
	if type(saved.creatures) == "table" then
		for name, level in saved.creatures do
			if config.Creatures[name] then
				data.creatures[name] = whole(level, 1, 1e6, 1)
			end
		end
	end
	data.level = whole(saved.level, 1, 4000, 1)
	data.xp = whole(saved.xp, 0, Journey.xpNeed(data.level) - 1, 0)
	data.train = type(saved.train) == "number" and whole(saved.train / Journey.STEP, 0, 7000, 0) * Journey.STEP or 0
	data.stage = whole(saved.stage, 1, 3500, 1)
	data.hunts = whole(saved.hunts, 0, Journey.hunts(data.stage), 0)
	data.dry = whole(saved.dry, 0, 1e6, 0)
	if type(saved.forms) == "table" then
		for name, form in saved.forms do
			if data.creatures[name] and type(form) == "number" and form > 1 then
				data.forms[name] = whole(form, 2, #config.Forms, 2)
			end
		end
	end
	data.visits = whole(saved.visits, 0, 1e6, 0)
	data.comeback = saved.comeback == true
	data.style = Style.clean(saved.style)
	data.wins = whole(saved.wins, 0, 1e6, 0)
	if type(saved.show) == "table" then
		for _, place in { "1", "2", "3", "4", "podium" } do
			local name = saved.show[place]
			data.show[place] = type(name) == "string" and data.creatures[name] and name or nil
		end
	end
	if type(saved.found) == "table" then
		for _, name in Journey.Order do
			for _, id in { name, name .. "Sight" } do
				data.found[id] = saved.found[id] == true or nil
			end
		end
	end
	data.seen = whole(saved.seen, 0, 1e11, 0)
	data.dailyDay = whole(saved.dailyDay, 0, 1e6, 0)
	data.eggDay = whole(saved.eggDay, 0, 1e6, 0)
	data.gifts = whole(saved.gifts, 0, 1e6, 0)
	data.bountyDay = whole(saved.bountyDay, 0, 1e6, 0)
	data.bounty = whole(saved.bounty, 0, Journey.BOUNTY, 0)
	if type(saved.boosts) == "table" then
		for kind, left in saved.boosts do
			if Journey.Boosts[kind] then
				data.boosts[kind] = whole(left, 1, 4 * 3600, nil)
			end
		end
	end
	if type(saved.talents) == "table" then
		for _, id in Combat.TalentOrder do
			local n = math.min(whole(saved.talents[id], 0, Combat.Talents[id].most, 0), Combat.points(data))
			data.talents[id] = n > 0 and n or nil
		end
	end
	if type(saved.gear) == "table" then
		for _, id in Combat.GearOrder do
			local item = saved.gear[id]
			if type(item) == "table" then
				local tier = whole(item.tier, 1, #Combat.Tiers, 1)
				data.gear[id] = { tier = tier, plus = whole(item.plus, 0, Combat.plusMost(tier), 0) }
			end
		end
	end
	if type(saved.weapons) == "table" then
		for id, count in saved.weapons do
			if Combat.Weapons[id] then
				data.weapons[id] = whole(count, 1, 1e6, 1)
			end
		end
	end
	if type(saved.weapon) == "string" and data.weapons[saved.weapon] then
		data.weapon = saved.weapon
	end
	if type(saved.quests) == "table" then
		local seen = {}
		for _, quest in saved.quests do
			local info = type(quest) == "table" and Journey.Quests[quest.kind]
			if info and not seen[quest.kind] and #data.quests < 3 then
				seen[quest.kind] = true
				local need = whole(quest.need, info.low, info.high, info.low)
				table.insert(data.quests, { kind = quest.kind, need = need, have = whole(quest.have, 0, need - 1, 0) })
			end
		end
	end
	if type(saved.team) == "table" then
		for _, slot in { "2", "3" } do
			local name = saved.team[slot]
			data.team[slot] = type(name) == "string" and data.creatures[name] and name or nil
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
		and victim.data.stage >= 3 -- newcomers are left alone, and can't steal either
		and thief.data.stage >= 3
		and now >= ((victim.robbedBy or {})[thief] or 0)
end

-- false when a carrier covered more ground than their speed allows
function Rules.moveOk(distance, seconds, speed)
	return distance <= speed * seconds * 1.6 + 12
end

return Rules
