-- lune run tools/balance [person] [hours] [players]: plays the real rules as many different people and
-- shows when each tier is first owned, where eggs come from and how fast the journey goes.
-- With no person named, everyone plays. Fights, walking and danger are estimates; odds, prices,
-- growth and rewards are the game's own.
local process = require("@lune/process")
local load = require("./load")
local Config, Rules, Journey, Combat = load("Config"), load("Rules"), load("Journey"), load("Combat")

-- skill: share of specials used in time, and how well bosses are survived; walk: seconds between
-- foes; eggs: share of free time spent on egg runs; day: hours played each day; replay: share of time
-- beating bosses again; shop: buys eggs before training; titan: chance of a fair part in one
local People = {
	grinder = { skill = 0.6, walk = 6, eggs = 0, day = 2, titan = 0.6 }, -- only fights
	newcomer = { skill = 0.3, walk = 11, eggs = 0.3, day = 0.5, titan = 0.3 },
	casual = { skill = 0.5, walk = 9, eggs = 0.3, day = 0.75, titan = 0.5 },
	regular = { skill = 0.7, walk = 7, eggs = 0.35, day = 2, titan = 0.6 },
	runner = { skill = 0.5, walk = 8, eggs = 0.9, day = 2, titan = 0.3 }, -- lives for eggs
	hardcore = { skill = 0.95, walk = 5, eggs = 0.3, day = 6, titan = 0.9, quick = true },
	farmer = { skill = 0.8, walk = 6, eggs = 0.1, day = 3, replay = 0.8, titan = 0.9 }, -- the same bosses again and again
	rusher = { skill = 0.7, walk = 7, eggs = 2.2, day = 2, titan = 0.6 }, -- only eggs, always the best nest open
	booster = { skill = 0.95, walk = 5, eggs = 0.3, day = 6, titan = 0.9, boosts = true }, -- never without a boost
	buyer = { skill = 0.5, walk = 8, eggs = 0.1, day = 2, shop = true, titan = 0.5 },
	sleeper = { skill = 0.3, walk = 40, eggs = 0.05, day = 8, shop = true, titan = 0.1 }, -- leaves the game running
}
local ORDER = { "grinder", "newcomer", "casual", "regular", "runner", "hardcore", "farmer", "rusher", "booster", "buyer", "sleeper" }
local TIERS = { "Rare", "Epic", "Legendary", "Mythical", "Demigod", "God" }
-- seconds there, seconds back while carrying, chance of being caught or robbed
local Runs = { Meadow = { 7, 9, 0.03 }, Cave = { 12, 15, 0.15 }, Tower = { 22, 18, 0.3 } }

-- night, and now and then a Blood Moon
local function bonus()
	return (math.random() < 0.36 and 1.5 or 1) * (math.random() < 75 / 900 and 2 or 1)
end

local function play(who, hours, seed)
	math.randomseed(seed)
	local d = Rules.newData(Config)
	d.step = 4
	Journey.fillQuests(d, math.random)
	local log = { first = {}, eggs = {}, count = 0, stage = {}, weapon = {}, rate = {}, early = {}, edge = {}, gaps = { {}, {}, {} } }
	local t, day, nextTitan, nextChest = 0, 1, 525 + math.random(0, 899), 90
	local mostOf = {}
	local function pay(coins, xp)
		Rules.gain(d, coins * Combat.coins(d) * Journey.boost(d, "coins"))
		Journey.addXp(d, math.ceil(xp * Combat.gearBonus(d, "charm") * Journey.boost(d, "xp")))
	end
	local quest
	local function hatch(kind, from)
		local name = Rules.hatch(Journey.odds(d, kind, Config), math.random())
		Journey.hatched(d, name, Journey.form(math.random(), 1, Config), Config)
		log.count += 1
		log.eggs[from] = (log.eggs[from] or 0) + 1
		if t < 900 then log.early[from] = (log.early[from] or 0) + 1 end
		local tier = Config.Creatures[name].tier
		log.first[tier] = log.first[tier] or t / 3600
		mostOf[tier] = (mostOf[tier] or 0) + 1
		if Journey.beastPower(d, name, Config) > Journey.beastPower(d, d.equipped, Config) then d.equipped = name end
		quest("hatch")
	end
	function quest(kind)
		local done = Journey.progress(d, kind, math.random)
		if done then pay(Journey.questReward(d.stage, done.kind)) end
	end
	local function newDay()
		local gift = Journey.claimDaily(d, day)
		if gift and gift.egg then hatch(gift.egg, "daily gift") end
		d.visits = day
		local back = Journey.claimComeback(d)
		if back then hatch(back.egg, "comeback") end
	end
	local function pass(seconds)
		t += seconds
		Rules.gain(d, Rules.income(d, Config) * seconds)
		for kind, left in d.boosts do d.boosts[kind] = left > seconds and left - seconds or nil end
		if t > nextChest then
			nextChest = t + 240 + math.random() * 200
			pay(Journey.coins(d.stage) * 10, Journey.xp(d.stage) * 6)
			quest("chest")
			local tier = Combat.rollTier(math.random(), Combat.ChestOdds)
			local id = Combat.Designs[tier][math.random(#Combat.Designs[tier])]
			log.weapon[tier] = log.weapon[tier] or t / 3600
			if not Combat.addWeapon(d, id) then Journey.sellWeapon(d, id, Rules.base(d, Config)) end
		end
		if t > nextTitan then
			nextTitan += 900
			quest("event")
			if math.random() < who.titan then
				t += 60
				pay(Journey.prize(d.stage, Rules.base(d, Config)) * Journey.Worth.titan, Journey.xp(d.stage) * Journey.Worth.titan)
				quest("boss")
				if math.random() < Journey.EggChance.titan then hatch("Boss", "titan") end
			end
		end
		if t > day * who.day * 3600 then
			day += 1
			Rules.gain(d, Journey.away((24 - math.min(who.day, 20)) * 3600, Rules.base(d, Config)))
			newDay()
		end
	end
	local function drop(kind, chance)
		if math.random() < chance then
			local stage, id, tier = d.stage, Combat.GearOrder[math.random(3)], Combat.rollTier(math.random(), Combat.GearOdds[kind])
			if not Combat.found(d, id, tier) then Rules.gain(d, Journey.coins(stage) * 4 * tier) end
		end
	end
	local function buy()
		if who.boosts and d.stage >= 3 then
			for _, item in Journey.Shop do
				if item.kind and not d.boosts[item.kind] and Journey.buy(d, item.id, Rules.base(d, Config), day) then t += 25 end
			end
		end
		for _ = 1, 40 do
			if who.shop and Journey.buy(d, "bossegg", Rules.base(d, Config), day) then hatch("Boss", "shop") continue end
			local best, cost = "train", Journey.trainCost(d.train)
			for _, id in { "fang", "charm", "shell" } do
				local item = d.gear[id]
				if item and item.plus < Combat.plusMost(item.tier) and Combat.forgeCost(item.plus) < cost * 0.4 then best, cost = id, Combat.forgeCost(item.plus) end
			end
			local house = Rules.house(d.house + 1, Config)
			if house and house.cost < cost * 3 then best, cost = "house", house.cost end
			if d.coins < cost or (who.shop and d.train > 5 and best == "train" and cost * 4 > d.coins) then break end
			if best == "train" then Journey.train(d) quest("train") elseif best == "house" then Rules.upgradeHouse(d, Config) else Combat.forge(d, best) end
		end
		while Combat.points(d) > 0 do
			local id = ({ "might", "might", "vigor", "swift", "fortune" })[d.level % 5 + 1]
			if not Combat.learn(d, id) then Combat.learn(d, "might") end
		end
	end
	local function fightSeconds(hits, stage)
		local dps = (1 / Config.BiteEvery + who.skill * (Combat.specialHits(d.level) + 0.8) / Combat.cooldown(d)) * 1.12 * 1.08
		local team = Rules.team(d, who.trio and 3 or 2, Config)
		for i, share in Config.Helpers do -- the second and third beast bite along
			if team[i + 1] then dps += share / Config.BiteEvery * Journey.beastPower(d, team[i + 1], Config) / Journey.beastPower(d, d.equipped, Config) end
		end
		dps += Combat.swing(d.weapon) / Combat.Kinds[Combat.Weapons[d.weapon].kind].every * (0.35 + 0.5 * who.skill) -- their own blade, some of the time
		return hits / Journey.edge(Journey.power(d, Config), stage) / dps
	end
	local function foe()
		local _, zone = Journey.place(d.stage)
		local alpha = math.random() < Journey.ALPHA
		pass(fightSeconds(Journey.HITS * (alpha and 3 or 1), d.stage) + who.walk)
		local worth = Journey.Worth[alpha and "alpha" or "wild"] * bonus()
		pay(Journey.prize(d.stage, Rules.base(d, Config)) * worth, Journey.xp(d.stage) * worth)
		drop(alpha and "boss" or "wild", Combat.GearChance[alpha and "alpha" or "wild"])
		quest("hunt")
		if Journey.bounty(d, day) then hatch("Boss", "bounty") end
		Journey.hunted(d, zone)
		if math.random() < Journey.EggChance.wild then hatch(d.stage % 8 == 7 and "Tower" or d.stage % 8 == 0 and "Tower" or d.stage % 8 > 3 and "Cave" or "Meadow", "monster") end
	end
	local function boss(stage, again)
		local edge = Journey.edge(Journey.power(d, Config), stage)
		local seconds = fightSeconds(Journey.BOSS_HITS, stage) * 0.85
		local wins = math.random() < math.clamp(edge * (0.6 + who.skill * 0.7) - seconds / 600, 0.05, 0.98)
		pass(wins and seconds + 14 or seconds * 0.6 + 20)
		if not wins then return end
		local worth = Journey.Worth.boss * bonus()
		pay(Journey.prize(stage, Rules.base(d, Config)) * worth, Journey.xp(stage) * worth)
		drop("boss", Combat.GearChance.boss)
		quest("boss")
		local _, zone = Journey.place(d.stage)
		if not again and Journey.conquer(d, zone) then
			pay(Journey.coins(stage) * Journey.Worth.firstWin, Journey.xp(stage) * 10)
			log.stage[d.stage] = t / 3600
			local an = (d.earned - (log.lastEarned or 0)) / math.max(t - (log.lastStage or 0), 1) * 3600 -- coins an hour lately
			log.lastEarned, log.lastStage = d.earned, t
			local base = Rules.base(d, Config)
			log.rate[d.stage] = { Journey.weaponPrice(d.stage, 2, base) / an, Journey.weaponPrice(d.stage, 3, base) / an, Journey.weaponPrice(d.stage, 4, base) / an }
			log.edge[d.stage] = Journey.power(d, Config) / Journey.advised(d.stage)
			hatch(Journey.bossEgg(stage), "new stage")
		elseif math.random() < Journey.EggChance.boss then
			hatch("Boss", "boss again")
		end
	end
	newDay()
	while t < hours * 3600 do
		local edge = Journey.edge(Journey.power(d, Config), d.stage)
		if math.random() < who.eggs * 0.4 then
			local kind = d.stage < Config.Eggs.Cave.from and "Meadow" or d.stage < Config.Eggs.Tower.from and "Cave" or "Tower"
			local run = Runs[kind]
			pass(run[1] + run[2] + 8)
			if math.random() > run[3] * (1.5 - who.skill) then hatch(kind, kind .. " nest") end
		elseif who.replay and d.stage > 1 and math.random() < who.replay then
			-- the easiest boss, once its minute is over
			local before = t
			boss(Journey.stageIn(d.stage, "Meadow"), true)
			pass(math.max(10, Config.BossRespawn - (t - before) * 0.5))
		elseif d.hunts >= Journey.hunts(d.stage) and edge > 0.6 then
			boss(d.stage)
		else
			foe()
		end
		buy()
		local mark = d.level + d.train + d.stage
		if mark ~= log.mark then
			local part = t < 36000 and 1 or t < 180000 and 2 or 3
			table.insert(log.gaps[part], t - (log.last or 0))
			log.mark, log.last = mark, t
		end
	end
	log.data, log.many = d, mostOf
	return log
end

local function show(hours)
	return not hours and "never" or hours < 1 and string.format("%.0fm", hours * 60) or string.format("%.1fh", hours)
end
local who, hours, players = process.args[1], tonumber(process.args[2]) or 30, tonumber(process.args[3]) or 60
for _, name in ORDER do
	if who and who ~= "all" and who ~= name then continue end
	local logs = {}
	for i = 1, players do table.insert(logs, play(People[name], hours, i * 7919)) end
	print(`\n== {name}: {players} players, {hours} hours of play each`)
	for _, tier in TIERS do
		local times = {}
		for _, log in logs do table.insert(times, log.first[tier] or math.huge) end
		table.sort(times)
		local function at(p) local v = times[math.max(1, math.ceil(p * players))] return show(v < math.huge and v or nil) end
		local function by(h) local n = 0 for _, v in times do n += v <= h and 1 or 0 end return math.round(n / players * 100) .. "%" end
		print(string.format("  first %-9s luckiest %-6s 10%% by %-6s half by %-6s 90%% by %-6s | in 15m %-4s 1h %-4s 5h %s", tier, at(0), at(0.1), at(0.5), at(0.9), by(0.25), by(1), by(5)))
	end
	local function average(key)
		local sum, list = {}, {}
		for _, log in logs do for from, n in log[key] do sum[from] = (sum[from] or 0) + n / players end end
		for from, n in sum do table.insert(list, string.format("%s %.1f", from, n)) end
		table.sort(list)
		return table.concat(list, ", ")
	end
	local arms = {}
	for tier = 2, 8 do
		local times = {}
		for _, log in logs do table.insert(times, log.weapon[tier] or math.huge) end
		table.sort(times)
		local mid = times[math.ceil(players / 2)]
		table.insert(arms, `{Combat.Tiers[tier]} {show(mid < math.huge and mid or nil)}`)
	end
	print("  weapons from chests, half have one by: " .. table.concat(arms, "  "))
	local rates = {}
	for _, log in logs do
		for stage, rate in log.rate do rates[stage] = rates[stage] or {} table.insert(rates[stage], rate) end
	end
	local worth = {}
	for _, stage in { 2, 5, 9, 17, 33, 65, 100 } do
		if rates[stage] and #rates[stage] * 2 >= players then table.sort(rates[stage], function(a, b) return a[1] < b[1] end) local r = rates[stage][math.ceil(#rates[stage] / 2)]
			table.insert(worth, string.format("%d: %s/%s/%s", stage, show(r[1]), show(r[2]), show(r[3]))) end
	end
	print("  hours of all coins for an Uncommon/Rare/Epic weapon at stage " .. table.concat(worth, "  "))
	print("  eggs in 15 min: " .. average("early"))
	print("  eggs in all:    " .. average("eggs"))
	print("  beasts in all:  " .. average("many"))
	local line = {}
	for _, stage in { 2, 3, 5, 9, 17, 25, 33, 49, 65, 100, 150, 200, 300, 500, 1000 } do
		local times = {}
		for _, log in logs do if log.stage[stage] then table.insert(times, log.stage[stage]) end end
		table.sort(times)
		if #times * 2 >= players then table.insert(line, `{stage}: {show(times[math.ceil(players / 2)])}`) end
	end
	print("  stage reached (half by): " .. table.concat(line, "  "))
	for part, title in { "first 10h", "10 to 50h", "after 50h" } do
		local all = {}
		for _, log in logs do for _, gap in log.gaps[part] do table.insert(all, gap) end end
		table.sort(all)
		if #all > 0 then
			print(string.format("  wait for the next level, training or stage, %s: usually %.1fm, 90%% within %.0fm, longest %.0fm", title, all[math.ceil(#all / 2)] / 60, all[math.ceil(#all * 0.9)] / 60, all[#all] / 60))
		end
	end
	local edges = {}
	for _, stage in { 2, 5, 9, 17, 33, 65, 100, 150, 200, 300, 500 } do
		local v = logs[1].edge[stage]
		if v then table.insert(edges, string.format("%d: %.2f", stage, v)) end
	end
	print("  power against advised, one player: " .. table.concat(edges, "  "))
	local d = logs[1].data
	print(`  at the end: level {d.level}, stage {d.stage}, training {d.train / Journey.STEP}, home {d.house}`)
end
