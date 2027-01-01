-- The endless journey: stages, power, levels, quests and rewards. Pure rules, no Roblox services.
-- Eight areas make one realm. Beat all eight bosses and the next realm opens: same island,
-- stronger beasts, richer rewards, better luck. Numbers grow by the same share every stage, so
-- there is always a next step and never a last one.
local Combat = require("./Combat")

local Journey = {}
local rgb = Color3.fromRGB

Journey.Order = { "Meadow", "Blossom", "Marsh", "Frost", "Hollow", "Canyon", "Ember", "Moor" }
local indexOf = {}
for i, zone in Journey.Order do
	indexOf[zone] = i
end

-- who lives there, who rules it, and where the ruler waits
Journey.Zones = {
	Meadow = { wild = { "Nibbin", "Spineback", "Pebblit", "Tuskit" }, boss = "Old Thornback", beast = "Spineback", arena = Vector3.new(70, 0, -165) },
	Blossom = { wild = { "Mothkin", "Venomire", "Hootlet", "Thornmaw" }, boss = "The Bloom Widow", beast = "Venomire", arena = Vector3.new(-470, 0, -330) },
	Marsh = { wild = { "Spineback", "Wraithcoil", "Bubblup", "Clawdle" }, boss = "Mire King", beast = "Wraithcoil", arena = Vector3.new(520, 0, -320) },
	Frost = { wild = { "Sparkit", "Voltfang", "Frosthorn", "Ironhide" }, boss = "Frostmaw", beast = "Voltfang", arena = Vector3.new(-520, 0, -760) },
	Hollow = { wild = { "Shade", "Venomire", "Gloombat", "Grimhorn" }, boss = "Gravetalon", beast = "Razorclaw", arena = Vector3.new(-130, 0, -800) },
	Canyon = { wild = { "Razorclaw", "Mothkin", "Stingrax", "Tempestrix" }, boss = "Prism Brute", beast = "Magmaw", arena = Vector3.new(530, 0, -770) },
	Ember = { wild = { "Magmaw", "Razorclaw", "Emberwing", "Cerbervex" }, boss = "Cinderwing", beast = "Infernyx", arena = Vector3.new(-490, 0, -1190) },
	Moor = { wild = { "Shade", "Wraithcoil", "Krakenox", "Nightmane" }, boss = "The Hollow King", beast = "Dreadlich", arena = Vector3.new(480, 0, -1200) },
}

-- every realm looks different; after the last the list starts again, one number higher
local REALMS = {
	{ "Dawn Realm", rgb(255, 255, 255) },
	{ "Storm Realm", rgb(214, 226, 255) },
	{ "Blood Realm", rgb(255, 214, 208) },
	{ "Jade Realm", rgb(214, 255, 226) },
	{ "Dusk Realm", rgb(255, 226, 196) },
	{ "Void Realm", rgb(226, 206, 255) },
}

-- balanced with tools/balance.luau, which plays the whole game as many kinds of people. Beasts and
-- training must never outgrow this for good, or fights stop mattering and stages rush by
local EASE = { 1, 0.56, 0.66, 0.78 } -- a gentle start
local GROWTH = 1.155 -- how much tougher each stage is, on top of a slow curve
local LATE, FROM = 1.012, 400 -- and a little more on top after this stage, where beasts and levels would outgrow it
local COINS = 1.21 -- how much more it pays
local XP = 1.16
Journey.HITS = 9 -- bites to beat a wild beast with exactly the advised power
Journey.BOSS_HITS = 95
Journey.MOST_EDGE = 2 -- being far too strong only helps this much, so every fight stays a fight

function Journey.place(stage)
	return (stage - 1) // 8 + 1, Journey.Order[(stage - 1) % 8 + 1]
end

Journey.FRIEND_XP = 1.1 -- while a friend is on the same server

function Journey.realm(number)
	local item = REALMS[(number - 1) % #REALMS + 1]
	local round = (number - 1) // #REALMS + 1
	return round > 1 and `{item[1]} {round}` or item[1], item[2]
end

-- may this player travel to an area's camp? Once they have been there, or beaten its boss
function Journey.knows(data, zone)
	return zone == "Town" or data.found[zone] == true or (indexOf[zone] ~= nil and data.stage > indexOf[zone])
end

-- what finding a camp or a sight pays, in beasts' worth
Journey.FIND_COINS, Journey.FIND_XP = 12, 8

-- how hard an area is for this player, in the realm they have reached
function Journey.stageIn(stage, zone)
	return (Journey.place(stage) - 1) * 8 + indexOf[zone]
end

function Journey.advised(stage)
	return 10 * GROWTH ^ (stage - 1) * (1 + (stage - 1) / 4.3) ^ 4.6 * (EASE[stage] or 0.88) * LATE ^ math.max(stage - FROM, 0)
end

-- copies of a beast: ten count in full, later ones less and less
function Journey.copies(n)
	return n <= 10 and n or 10 + math.sqrt(n - 10)
end

function Journey.beastPower(data, name, config)
	local info = config.Creatures[name]
	local form = config.Forms[data.forms[name] or 1]
	return config.Tiers[info.tier].attack * (1 + 0.1 * (Journey.copies(data.creatures[name]) - 1)) * form.multiplier
end

function Journey.power(data, config)
	return Journey.beastPower(data, data.equipped, config) * 1.06 ^ (data.level - 1) * 1.1 ^ data.train * Combat.might(data) * Journey.boost(data, "power")
end

-- compared with the advised power; kept in bounds so no fight is instant or hopeless
function Journey.edge(power, stage)
	return math.clamp(power / Journey.advised(stage), 0.05, Journey.MOST_EDGE)
end

function Journey.coins(stage)
	return math.ceil(5 * COINS ^ (stage - 1))
end

function Journey.xp(stage)
	return math.ceil(10 * XP ^ (stage - 1))
end

function Journey.xpNeed(level)
	return math.ceil(90 * 1.17 ^ (level - 1))
end

-- a training is half a step in the save, as steps used to be twice as big
Journey.STEP = 0.5
function Journey.trainCost(train)
	return math.ceil(38 * 1.2 ^ train)
end

function Journey.hunts(stage)
	return math.min(6 + stage, 30)
end

function Journey.realmIncome(stage)
	return 3 ^ (Journey.place(stage) - 1)
end

-- returns how many levels were gained
function Journey.addXp(data, amount)
	local before = data.level
	data.xp += amount
	while data.xp >= Journey.xpNeed(data.level) do
		data.xp -= Journey.xpNeed(data.level)
		data.level += 1
	end
	return data.level - before
end

function Journey.train(data)
	local cost = Journey.trainCost(data.train)
	if data.coins < cost then
		return false
	end
	data.coins -= cost
	data.train += Journey.STEP
	return true
end

-- hunting in the current area counts toward meeting its boss
function Journey.hunted(data, zone)
	local _, current = Journey.place(data.stage)
	if zone == current and data.hunts < Journey.hunts(data.stage) then
		data.hunts += 1
		return true
	end
	return false
end

-- a win is worth at least this many seconds of the home's work, so fighting always pays
function Journey.prize(stage, income)
	return math.max(Journey.coins(stage), math.ceil(income * 3))
end

-- the chance of an egg for each kind of win; read by the server and by tools/balance.luau
Journey.EggChance = { wild = 0.004, boss = 0.03, titan = 0.15 }
Journey.EGG_SHARE = 0.15 -- of the fight, before a boss or titan can leave you one
-- what a win pays, in wild beasts
Journey.Worth = { wild = 1, alpha = 5, boss = 15, titan = 30, firstWin = 20 }
Journey.ALPHA = 0.1 -- how often a stronger one comes back

-- the egg a beaten boss leaves: a boss egg at the end of a realm, a cave egg halfway
function Journey.bossEgg(stage)
	return stage % 8 == 0 and "Boss" or stage % 4 == 0 and "Cave" or stage == 1 and "First" or "Meadow"
end

-- the home keeps working at half speed while its owner is away, for up to four hours
Journey.AWAY_MOST = 4 * 3600
function Journey.away(seconds, income)
	return seconds < 60 and 0 or math.floor(math.min(seconds, Journey.AWAY_MOST) * income * 0.5)
end

-- returns true when beating this boss moved the player on
function Journey.conquer(data, zone)
	local _, current = Journey.place(data.stage)
	if zone ~= current or data.hunts < Journey.hunts(data.stage) then
		return false
	end
	data.stage += 1
	data.hunts = 0
	return true
end

-- boosts, the daily gift and the shop --------------------------------------
-- a boost doubles something for a while; its time only runs while its owner is playing

Journey.Boosts = {
	coins = { icon = "💰", title = "Double Coins" },
	xp = { icon = "⭐", title = "Double XP" },
	power = { icon = "⚔", title = "Double Damage" },
}
local MOST_BOOST = 4 * 3600

function Journey.boost(data, kind)
	return data.boosts[kind] and 2 or 1
end

function Journey.addBoost(data, kind, minutes)
	data.boosts[kind] = math.min((data.boosts[kind] or 0) + minutes * 60, MOST_BOOST)
end

-- returns true when one has just run out
function Journey.tickBoosts(data)
	local ended = false
	for kind, left in data.boosts do
		if left <= 1 then
			data.boosts[kind] = nil
			ended = true
		else
			data.boosts[kind] = left - 1
		end
	end
	return ended
end

-- seven gifts, then around again; missing a day never loses your place
Journey.Daily = {
	{ text = "Double Coins\n30 min", boosts = { coins = 30 } },
	{ text = "Double XP\n30 min", boosts = { xp = 30 } },
	{ text = "Double Damage\n30 min", boosts = { power = 30 } },
	{ text = "Cave egg", egg = "Cave" },
	{ text = "Double Coins\n1 hour", boosts = { coins = 60 } },
	{ text = "Double XP\n1 hour", boosts = { xp = 60 } },
	{ text = "Boss egg + all boosts 1 hour", boosts = { coins = 60, xp = 60, power = 60 }, egg = "Boss" },
}

-- today is a day number; returns the gift, or nil when today's was already taken
function Journey.claimDaily(data, today)
	if today <= data.dailyDay then
		return nil
	end
	data.dailyDay = today
	data.gifts += 1
	local gift = Journey.Daily[(data.gifts - 1) % 7 + 1]
	for kind, minutes in gift.boosts or {} do
		Journey.addBoost(data, kind, minutes)
	end
	return gift
end

-- one gift for coming back a second time. It never depends on liking the game: Roblox can't tell us
-- who did, and likes must not be paid for
Journey.Comeback = { text = "Cave egg + Double Coins 30 min", boosts = { coins = 30 }, egg = "Cave" }
function Journey.comebackReady(data)
	return data.visits >= 2 and not data.comeback
end
function Journey.claimComeback(data)
	if not Journey.comebackReady(data) then
		return nil
	end
	data.comeback = true
	for kind, minutes in Journey.Comeback.boosts do
		Journey.addBoost(data, kind, minutes)
	end
	return Journey.Comeback
end

-- what the trader sells; prices follow the buyer's stage, or what their home earns in `income`
-- seconds when that is more, so buying eggs can never pay for itself at once
Journey.Shop = {
	{ id = "xp30", kind = "xp", minutes = 30, price = 300, income = 1500 },
	{ id = "power30", kind = "power", minutes = 30, price = 300, income = 1500 },
	{ id = "coins30", kind = "coins", minutes = 30, price = 450, income = 2400 },
	{ id = "egg", egg = "Cave", price = 900, income = 1500, title = "Cave egg", note = "Hatches at once" },
	{ id = "bossegg", egg = "Boss", price = 9000, income = 18000, title = "Boss egg", note = "Rare or better, one a day", daily = true },
}

function Journey.price(stage, item, income)
	return math.ceil(math.max(Journey.coins(stage) * item.price, income * item.income))
end

-- returns the item when it was paid for
function Journey.buy(data, id, income, today)
	for _, item in Journey.Shop do
		if item.id == id then
			local price = Journey.price(data.stage, item, income)
			if data.coins < price or (item.kind and (data.boosts[item.kind] or 0) + item.minutes * 60 > MOST_BOOST) then
				return nil
			end
			if item.daily then
				if data.eggDay == today then
					return nil
				end
				data.eggDay = today
			end
			data.coins -= price
			if item.kind then
				Journey.addBoost(data, item.kind, item.minutes)
			end
			return item
		end
	end
	return nil
end

-- the weaponsmith: dear to buy, cheap to sell, and both grow with the player. The best tier is never for sale
local WEAPON_COINS = { 150, 700, 5000, 32000, 200000, 1.2e6, 8e6 }
local WEAPON_HOURS = { 0.4, 2, 14, 90, 560, 3400, 22000 } -- of what the home earns
Journey.SELL = 0.02
function Journey.weaponPrice(stage, tier, income)
	local coins, hours = WEAPON_COINS[tier], WEAPON_HOURS[tier]
	return coins and math.ceil(math.max(Journey.coins(stage) * coins, income * hours * 3600)) or nil
end
function Journey.weaponWorth(stage, tier, income)
	return math.ceil(Journey.weaponPrice(stage, math.min(tier, #WEAPON_COINS), income) * Journey.SELL * (tier > #WEAPON_COINS and 7 or 1))
end
-- one design of every tier each day, the next one tomorrow
function Journey.weaponStock(today)
	local list = {}
	for tier = 1, #WEAPON_COINS do
		list[tier] = Combat.Designs[tier][(today + tier) % #Combat.Designs[tier] + 1]
	end
	return list
end
function Journey.buyWeapon(data, id, income, today)
	local info = type(id) == "string" and Combat.Weapons[id]
	if not info or Journey.weaponStock(today)[info.tier] ~= id then
		return nil
	end
	local price = Journey.weaponPrice(data.stage, info.tier, income)
	if data.coins < price then
		return nil
	end
	data.coins -= price
	return Combat.addWeapon(data, id), price
end
function Journey.sellWeapon(data, id, income)
	if type(id) ~= "string" or not Combat.Weapons[id] or not Combat.takeWeapon(data, id) then
		return nil
	end
	local coins = Journey.weaponWorth(data.stage, Combat.Weapons[id].tier, income)
	data.coins += coins
	return coins
end

-- one big hunt a day from the hunt master, for a boss egg. Unfinished work is kept for the next day
Journey.BOUNTY = 100
function Journey.bountyDone(data, today)
	return data.bounty >= Journey.BOUNTY and data.bountyDay == today
end
function Journey.bounty(data, today)
	if Journey.bountyDone(data, today) then
		return false
	end
	data.bounty = data.bounty >= Journey.BOUNTY and 1 or data.bounty + 1
	data.bountyDay = today
	return data.bounty == Journey.BOUNTY
end

-- the clock everyone shares: a day lasts 14 minutes, about five of them dark
Journey.DAY = 14 * 60
function Journey.isNight(seconds)
	local share = (seconds % Journey.DAY) / Journey.DAY
	return share > 0.58 and share < 0.94
end

-- luck -------------------------------------------------------------------

Journey.PITY = 60 -- eggs without an Epic or better before the next one is an Epic

function Journey.luck(stage)
	return math.min(9 + Journey.place(stage), 30) / 10 -- in tenths, so it prints cleanly
end

function Journey.awake(stage, tier, config)
	return stage >= (config.Tiers[tier].from or 1)
end

-- the next tier to wake up for this player, and the stage it does
function Journey.nextTier(stage, config)
	local best, from
	for tier, info in config.Tiers do
		if info.from and info.from > stage and (not from or info.from < from) then
			best, from = tier, info.from
		end
	end
	return best, from
end

-- the odds this player really has: later realms favour Legendary and up
function Journey.odds(data, kind, config)
	local luck = Journey.luck(data.stage)
	local due = data.dry >= Journey.PITY and Journey.awake(data.stage, "Epic", config)
	local result = {}
	for name, weight in config.Eggs[kind].odds do
		local tier = config.Creatures[name].tier
		local order = config.Tiers[tier].order
		if Journey.awake(data.stage, tier, config) and (not due or order == 4) then
			result[name] = order >= 5 and weight * luck or weight
		end
	end
	return result
end

-- the same as text, in percent, likeliest first: what every sign and shop shows
function Journey.chances(data, kind, config)
	local list, sum = {}, 0
	for name, weight in Journey.odds(data, kind, config) do
		table.insert(list, { name = name, weight = weight })
		sum += weight
	end
	table.sort(list, function(a, b)
		return a.weight > b.weight or (a.weight == b.weight and a.name < b.name)
	end)
	for i, item in list do
		list[i] = string.format("%s %.3g%%", item.name, item.weight / sum * 100)
	end
	return list
end

-- the sign over a nest, for one player
function Journey.sign(data, kind, config)
	local egg = config.Eggs[kind]
	if data.stage < egg.from then
		return `{egg.name}\nOpens at stage {egg.from}`
	end
	return `{egg.name}: your chances\n{table.concat(Journey.chances(data, kind, config), "  ")}`
end

-- roll is in [0, 1); boost multiplies the chance of a special form
function Journey.form(roll, boost, config)
	for i = #config.Forms, 2, -1 do
		roll -= config.Forms[i].chance * boost
		if roll < 0 then
			return i
		end
	end
	return 1
end

-- records a hatched beast; returns true when its form is better than the one owned
function Journey.hatched(data, name, form, config)
	data.creatures[name] = (data.creatures[name] or 0) + 1
	data.dry = config.Tiers[config.Creatures[name].tier].order >= 4 and 0 or data.dry + 1
	if form > (data.forms[name] or 1) then
		data.forms[name] = form
		return true
	end
	return false
end

-- quests -----------------------------------------------------------------
-- always three; each one done is replaced at once

Journey.Quests = {
	hunt = { low = 6, high = 12, worth = 7, text = "Defeat %d wild beasts" },
	boss = { low = 1, high = 1, worth = 14, text = "Defeat %d boss" },
	hatch = { low = 2, high = 3, worth = 9, text = "Hatch %d eggs" },
	chest = { low = 1, high = 3, worth = 8, text = "Find %d hidden chests" },
	event = { low = 1, high = 1, worth = 10, text = "Join %d event" },
	train = { low = 3, high = 6, worth = 5, text = "Train %d times" },
}
local KINDS = { "hunt", "boss", "hatch", "chest", "event", "train" }

-- random(low, high) returns a whole number
function Journey.newQuest(quests, random)
	local taken = {}
	for _, quest in quests do
		taken[quest.kind] = true
	end
	local free = {}
	for _, kind in KINDS do
		if not taken[kind] then
			table.insert(free, kind)
		end
	end
	local kind = free[random(1, #free)]
	local info = Journey.Quests[kind]
	return { kind = kind, need = random(info.low, info.high), have = 0 }
end

function Journey.fillQuests(data, random)
	while #data.quests < 3 do
		table.insert(data.quests, Journey.newQuest(data.quests, random))
	end
end

function Journey.questText(quest)
	local line = Journey.Quests[quest.kind].text:format(quest.need)
	return quest.need == 1 and line:gsub("chests", "chest") or line
end

function Journey.questReward(stage, kind)
	local worth = Journey.Quests[kind].worth
	return Journey.coins(stage) * worth, Journey.xp(stage) * worth
end

-- returns the finished quest, already replaced by a new one
function Journey.progress(data, kind, random)
	for i, quest in data.quests do
		if quest.kind == kind then
			quest.have += 1
			if quest.have >= quest.need then
				table.remove(data.quests, i)
				Journey.fillQuests(data, random)
				return quest
			end
			return nil
		end
	end
	return nil
end

-- 1.2K, 3.4M ... then aa, ab and so on without end
function Journey.short(n)
	if n < 1000 then
		return tostring(math.floor(n))
	end
	local group = math.floor(math.log10(n) / 3 + 1e-9)
	local value = n / 1000 ^ group
	if value >= 999.95 then
		group += 1
		value /= 1000
	end
	local names = { "K", "M", "B", "T" }
	local extra = group - 5
	local unit = names[group] or string.char(97 + extra // 26 % 26, 97 + extra % 26)
	return string.format(value < 100 and "%.1f%s" or "%.0f%s", value, unit)
end

return Journey
