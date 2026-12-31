-- lune run tools/pace [plain]: simulates a steady player, to balance the journey.
-- plain leaves out specials, talents, gear and elements.
local process = require("@lune/process")
local load = require("./load")
local Config, Rules, Journey, Combat = load("Config"), load("Rules"), load("Journey"), load("Combat")
local plain = process.args[1] == "plain"
local TRAVEL, SKILL = 8, 0.6 -- seconds between fights; share of specials used on time

local function run(seed)
	math.randomseed(seed)
	local d = Rules.newData(Config)
	d.step = 4
	local t, eggAt, lines, spent = 0, 60, {}, 0
	local function dps()
		if plain then return 1 / Config.BiteEvery end
		return (1 / Config.BiteEvery + SKILL * (Combat.specialHits(d.level) + 0.8) / Combat.cooldown(d)) * 1.12 * 1.08
	end
	local function pay(stage, worth)
		local more = plain and 1 or Combat.coins(d)
		local xpMore = plain and 1 or Combat.gearBonus(d, "charm")
		Rules.gain(d, Journey.prize(stage, Rules.base(d, Config)) * worth * more)
		Journey.addXp(d, Journey.xp(stage) * worth * xpMore)
	end
	local function pass(seconds)
		t += seconds
		Rules.gain(d, Rules.income(d, Config) * seconds)
		if t > eggAt then
			eggAt = t + 150
			local kind = d.stage < 5 and "Meadow" or d.stage < 14 and "Cave" or "Tower"
			local name = Rules.hatch(Journey.odds(d, kind, Config), math.random())
			Journey.hatched(d, name, Journey.form(math.random(), 1, Config), Config)
			for n in d.creatures do
				if Journey.beastPower(d, n, Config) > Journey.beastPower(d, d.equipped, Config) then d.equipped = n end
			end
		end
	end
	local function buy()
		while true do
			local best, cost = "train", Journey.trainCost(d.train)
			if not plain then
				for _, id in { "fang", "charm" } do
					local item = d.gear[id]
					if item and item.plus < Combat.plusMost(item.tier) and Combat.forgeCost(item.plus) < cost * 0.4 then best, cost = id, Combat.forgeCost(item.plus) end
				end
			end
			local house = Rules.house(d.house + 1, Config)
			if house and house.cost < cost * 3 then best, cost = "house", house.cost end
			if d.coins < cost then break end
			if best == "train" then Journey.train(d) elseif best == "house" then Rules.upgradeHouse(d, Config) else Combat.forge(d, best) end
		end
		if not plain then
			while Combat.points(d) > 0 do
				local i = d.level % 5
				Combat.learn(d, i < 2 and "might" or i == 2 and "vigor" or i == 3 and "swift" or "fortune")
				if Combat.points(d) > 0 then Combat.learn(d, "might") end
			end
		end
	end
	local function drop(kind, chance)
		if not plain and math.random() < chance then
			Combat.found(d, Combat.GearOrder[math.random(3)], Combat.rollTier(math.random(), Combat.GearOdds[kind]))
		end
	end
	local marks = { [2] = 1, [3] = 1, [5] = 1, [9] = 1, [13] = 1, [17] = 1, [25] = 1, [33] = 1, [45] = 1, [57] = 1, [75] = 1, [100] = 1 }
	while d.stage < 100 and t < 400 * 3600 do
		local _, zone = Journey.place(d.stage)
		local stage = d.stage
		local edge = Journey.edge(Journey.power(d, Config), stage)
		local need = 2.5 -- a boss fight longer than this many minutes isn't worth starting
		local bossTime = Journey.BOSS_HITS / edge / dps() * (plain and 1 or 0.85)
		if d.hunts >= Journey.hunts(stage) and bossTime < need * 60 and edge > 0.55 then
			pass(bossTime + 12)
			pay(stage, 35)
			drop("boss", Combat.GearChance.boss)
			local egg = Rules.hatch(Journey.odds(d, Journey.bossEgg(stage), Config), math.random())
			Journey.hatched(d, egg, Journey.form(math.random(), 1, Config), Config)
			if Journey.beastPower(d, egg, Config) > Journey.beastPower(d, d.equipped, Config) then d.equipped = egg end
			Journey.conquer(d, zone)
			if marks[d.stage] then
				table.insert(lines, string.format("stage %d %.1f min (lv %d, has x%.2f of the advised power)", d.stage, t / 60, d.level, Journey.power(d, Config) / Journey.advised(d.stage)))
			end
		else
			pass(Journey.HITS / edge / dps() + TRAVEL)
			pay(stage, 1.35) -- alphas, quests and chests on top
			Journey.hunted(d, zone)
			drop("wild", Combat.GearChance.wild)
		end
		buy()
	end
	return lines, d
end
for seed = 1, 3 do
	local lines, d = run(seed)
	print(table.concat(lines, "\n"))
	local g = {}
	for id, item in d.gear do table.insert(g, `{id} {Combat.Tiers[item.tier]}+{item.plus}`) end
	print("house", d.house, "train", d.train, table.concat(g, ", "), "\n")
end
