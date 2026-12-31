-- Fighting rules: elements, special moves, combos, stagger, talents and gear.
-- No Roblox services, so they can be tested on their own.
local Combat = {}
local rgb = Color3.fromRGB

-- elements ---------------------------------------------------------------
-- each beats the next one in the ring, and the last beats the first

Combat.Ring = { "Fire", "Nature", "Storm", "Spirit", "Shadow" }
Combat.Elements = {
	Fire = { icon = "🔥", color = rgb(255, 110, 40), status = "burn" },
	Nature = { icon = "🌿", color = rgb(120, 230, 80), status = "poison" },
	Storm = { icon = "⚡", color = rgb(255, 230, 90), status = "stun" },
	Spirit = { icon = "🌀", color = rgb(110, 225, 255), status = "slow" },
	Shadow = { icon = "🌑", color = rgb(185, 95, 255), status = "drain" },
}
local place = {}
for i, name in Combat.Ring do
	place[name] = i
end
Combat.STRONG, Combat.WEAK = 1.35, 0.8

function Combat.matchup(mine, theirs)
	local gap = (place[theirs] - place[mine]) % #Combat.Ring
	return gap == 1 and Combat.STRONG or gap == #Combat.Ring - 1 and Combat.WEAK or 1
end

-- special moves: every species has its own ---------------------------------

Combat.Moves = {
	Sparkit = { element = "Storm", name = "Spark Dance", text = "Lightning hops between foes and stuns them" },
	Mothkin = { element = "Spirit", name = "Moon Dust", text = "Glittering dust slows everything near" },
	Nibbin = { element = "Nature", name = "Acorn Rain", text = "Acorns pelt an area and leave poison" },
	Spineback = { element = "Nature", name = "Thorn Burst", text = "Thorns shoot out of the ground" },
	Voltfang = { element = "Storm", name = "Thunder Howl", text = "One huge bolt from the sky" },
	Shade = { element = "Shadow", name = "Shadow Rend", text = "Three dark claws that heal you" },
	Razorclaw = { element = "Fire", name = "Blade Storm", text = "A whirl of burning blades" },
	Venomire = { element = "Nature", name = "Venom Web", text = "A web that poisons all inside" },
	Wraithcoil = { element = "Spirit", name = "Tidal Coil", text = "A spinning wall of cold water" },
	Magmaw = { element = "Fire", name = "Magma Slam", text = "The ground splits and lava spikes rise" },
	Infernyx = { element = "Fire", name = "Inferno Breath", text = "A long breath of dragon fire" },
	Dreadlich = { element = "Shadow", name = "Soul Harvest", text = "A giant scythe that steals life" },
}
Combat.SPECIAL_COOLDOWN = 8
Combat.SPECIAL_REACH = 26 -- how far away its target may be
Combat.SPECIAL_RADIUS = 11 -- everything this close to the target is hit too
Combat.SPECIAL_AT = 0.45 -- seconds until it lands
Combat.DODGE_TIME = 0.45 -- seconds nothing can hurt you
Combat.DODGE_COOLDOWN = 1.8

-- duels: everyone has the same health and strength, so only timing and dodging decide
Combat.Duel = { health = 100, seconds = 60, countdown = 3, bite = 2, every = 0.8, reach = 24, special = 20, radius = 7, delay = 0.7, wait = 6, outside = 8, ask = 20 }

-- a special counts as this many bites; it ranks up every ten levels
function Combat.rank(level)
	return math.min(1 + level // 10, 6)
end
function Combat.specialHits(level)
	return 2.6 + 0.4 * Combat.rank(level)
end

-- what each element leaves behind: bites is the damage spread over its ticks
Combat.Status = {
	burn = { seconds = 3, bites = 1.1 },
	poison = { seconds = 5, bites = 1.3 },
	stun = { seconds = 1.5 },
	slow = { seconds = 4 },
	drain = { heal = 0.2 }, -- share of the caster's health given back
}

-- hits without a pause build a combo; being hurt halves it
Combat.COMBO_TIME = 4.5
function Combat.comboBonus(count)
	return 1 + math.min(count, 30) * 0.01
end

-- a boss's guard breaks after enough hits; then it's helpless and takes double
Combat.BREAK_SECONDS = 5
Combat.Guard = { bite = 0.012, special = 0.09, storm = 0.15, dodge = 0.12 }

-- talents: one point a level ----------------------------------------------

Combat.TalentOrder = { "might", "vigor", "swift", "fortune" }
Combat.Talents = {
	might = { icon = "⚔", title = "Might", text = "+3% damage", most = 4000 },
	vigor = { icon = "❤", title = "Vigor", text = "+4% health", most = 4000 },
	swift = { icon = "💨", title = "Swift", text = "special 4% sooner", most = 10 },
	fortune = { icon = "🍀", title = "Fortune", text = "+2% coins, at home too", most = 50 },
}

function Combat.points(data)
	local spent = 0
	for _, n in data.talents do
		spent += n
	end
	return data.level - 1 - spent
end

function Combat.learn(data, id)
	local info = Combat.Talents[id]
	if not info or Combat.points(data) < 1 or (data.talents[id] or 0) >= info.most then
		return false
	end
	data.talents[id] = (data.talents[id] or 0) + 1
	return true
end

-- gear: three pieces, found on foes, better in every tier --------------------

Combat.GearOrder = { "fang", "shell", "charm" }
Combat.Gear = {
	fang = { icon = "🗡", title = "Fang", text = "damage", tier = 0.12, plus = 0.03 },
	shell = { icon = "🛡", title = "Shell", text = "health", tier = 0.1, plus = 0.03 },
	charm = { icon = "🔮", title = "Charm", text = "coins and XP", tier = 0.06, plus = 0.02 },
}
Combat.Tiers = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Demigod", "God" }
-- percent, shown to players as they are
Combat.GearOdds = {
	wild = { 60, 27, 10, 2.6, 0.36, 0.036, 0.0035, 0.0005 },
	boss = { 0, 52, 33, 12.5, 2.2, 0.27, 0.027, 0.003 },
}
Combat.GearChance = { wild = 0.04, alpha = 0.25, boss = 0.35, titan = 0.6 }

function Combat.gearBonus(data, id)
	local item, info = data.gear[id], Combat.Gear[id]
	return item and (1 + info.tier * item.tier) * (1 + info.plus * item.plus) or 1
end

function Combat.rollTier(roll, odds)
	local mark = roll * 100
	for tier, percent in odds do
		mark -= percent
		if mark < 0 then
			return tier
		end
	end
	for tier = #odds, 1, -1 do -- only rounding can bring us here
		if odds[tier] >= 1 then
			return tier
		end
	end
	return 1
end

-- true when it was put on; a better piece keeps the strengthening of the old one
function Combat.found(data, id, tier)
	local item = data.gear[id]
	if item and item.tier >= tier then
		return false
	end
	data.gear[id] = { tier = tier, plus = item and item.plus or 0 }
	return true
end

function Combat.plusMost(tier)
	return 10 * tier
end
function Combat.forgeCost(plus)
	return math.ceil(120 * 1.28 ^ plus)
end
function Combat.forge(data, id)
	local item = Combat.Gear[id] and data.gear[id]
	if not item or item.plus >= Combat.plusMost(item.tier) or data.coins < Combat.forgeCost(item.plus) then
		return false
	end
	data.coins -= Combat.forgeCost(item.plus)
	item.plus += 1
	return true
end

-- totals -----------------------------------------------------------------

function Combat.might(data)
	return (1 + 0.03 * (data.talents.might or 0)) * Combat.gearBonus(data, "fang")
end
function Combat.health(data)
	return math.floor(100 * (1 + 0.04 * (data.talents.vigor or 0)) * Combat.gearBonus(data, "shell"))
end
function Combat.cooldown(data)
	return Combat.SPECIAL_COOLDOWN * (1 - 0.04 * (data.talents.swift or 0))
end
function Combat.fortune(data)
	return 1 + 0.02 * (data.talents.fortune or 0)
end
function Combat.coins(data)
	return Combat.fortune(data) * Combat.gearBonus(data, "charm")
end

return Combat
