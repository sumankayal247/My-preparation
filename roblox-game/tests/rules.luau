local Vector3 = require("@lune/roblox").Vector3
local load = require("../tools/load")
local Rules, Config = load("Rules"), load("Config")

-- power timing
local s = Rules.activate(nil, 100, false, Config)
assert(s.activeUntil == 110 and s.readyAt == 150, "10s active then 40s cooldown")
assert(Rules.activate(s, 149, false, Config) == nil, "blocked during cooldown")
assert(Rules.activate(s, 150, false, Config), "ready again")
assert(Rules.activate(nil, 0, true, Config).readyAt == 35, "pass cooldown 25s")

-- every egg's shown odds add to 100 and match what actually hatches
for kind, egg in Config.Eggs do
	local total, seen = 0, {}
	for name, percent in egg.odds do
		assert(Config.Creatures[name] and Config.Tiers[Config.Creatures[name].tier], `{kind} has unknown creature {name}`)
		total += percent
	end
	assert(math.abs(total - 100) < 1e-6, `{kind} odds add to {total}`)
	for i = 0, 9999 do
		local name = Rules.hatch(egg.odds, i / 10000)
		seen[name] = (seen[name] or 0) + 1
	end
	for name, percent in egg.odds do
		assert(math.abs((seen[name] or 0) - percent * 100) <= 1.01, `{kind} {name}`)
	end
end

-- levels, income, house
local data = Rules.newData(Config)
Rules.addCreature(data, "Sparkit")
Rules.addCreature(data, "Spineback")
assert(data.creatures.Sparkit == 2 and Rules.income(data, Config) == 5)
assert(not Rules.upgradeHouse(data, Config), "cannot afford")
data.coins = 650
assert(Rules.upgradeHouse(data, Config) and data.coins == 50 and data.house == 2)
assert(Rules.income(data, Config) == 7.5)
data.house, data.coins = Rules.MOST_HOUSE, 1e299
assert(not Rules.upgradeHouse(data, Config), "already at the top")

-- damaged saves are repaired
assert(Rules.sanitize(nil, Config).coins == 0)
local fixed = Rules.sanitize({ coins = 0 / 0, house = 99, step = "x", creatures = { Nope = 3, Spineback = "a", Razorclaw = 4 }, equipped = "Nope" }, Config)
assert(fixed.coins == 0 and fixed.house == 99 and fixed.step == 1)
assert(fixed.creatures.Nope == nil and fixed.creatures.Sparkit == 1 and fixed.creatures.Spineback == 1 and fixed.creatures.Razorclaw == 4)
assert(fixed.equipped == "Sparkit")

-- tutorial
local t = Rules.newData(Config)
Rules.tutorial(t, "power")
assert(t.step == 1, "out of order events are ignored")
Rules.tutorial(t, "grab")
Rules.tutorial(t, "lost")
assert(t.step == 1, "losing the egg goes back")
for _, event in { "grab", "hatch", "power" } do
	Rules.tutorial(t, event)
end
assert(t.step == 4 and Rules.sanitize(t, Config).step == 4, "shown once")

-- stealing protections
local function pair()
	return { carrying = "Meadow", data = { step = 4, stage = 3 } }, { data = { step = 4, stage = 3 } }
end
local victim, thief = pair()
local function steal(now, victimZ, thiefZ)
	return Rules.canSteal(victim, thief, now, victimZ or -100, thiefZ or -100, Config, -40)
end
assert(steal(10))
assert(not steal(10, -30), "victim safe in town")
assert(not steal(10, -41, -39), "no reaching across the fence")
victim.immuneUntil = 12
assert(not steal(11) and steal(12))
victim.robbedBy = { [thief] = 50 }
assert(not steal(49) and steal(50))
victim.data.stage = 2
assert(not steal(60), "new players cannot be robbed")
victim, thief = pair()
thief.carrying = "Cave"
assert(not steal(10), "one egg at a time")

-- movement check: honest sprinting passes, teleporting does not
assert(Rules.moveOk(28 * 0.5, 0.5, 28) and Rules.moveOk(25, 0.5, 28))
assert(not Rules.moveOk(150, 0.5, 28))

-- ranking: spending never lowers a score, old saves start from their coins, best pet is by tier
local r = Rules.newData(Config)
Rules.earn(r, Config)
r.coins = 0
assert(r.earned == 1)
assert(Rules.sanitize({ coins = 70, creatures = {} }, Config).earned == 70)
assert(Rules.sanitize({ coins = 5, earned = 90, creatures = {} }, Config).earned == 90)
r.creatures = { Sparkit = 5000, Shade = 1, Voltfang = 1 }
r.equipped = "Voltfang"
assert(Rules.best(r, Config) == "Voltfang")
r.creatures.Magmaw = 1
assert(Rules.best(r, Config) == "Magmaw")
local order = Rules.ranking({ { score = 1, order = 1 }, { score = 9, order = 3 }, { score = 9, order = 2 } })
assert(order[1].order == 2 and order[2].order == 3 and order[3].score == 1)

-- commons are the smallest, and nothing shrinks on the way up the tiers
for a, x in Config.Creatures do
	for b, y in Config.Creatures do
		if Config.Tiers[x.tier].order < Config.Tiers[y.tier].order then
			assert(x.scale <= y.scale and x.income < y.income, `{a} should be below {b}`)
		end
	end
end

-- every area exists; nests, paths and town are level
local Zones, World = load("Zones"), load("World")
local seen = {}
local Journey_ = load("Journey")
for x = -660, 660, 10 do
	for z = -1320, 180, 10 do
		if z > -50 and math.abs(x) > 185 then continue end
		local zone = Zones.at(x, z)
		seen[zone] = (seen[zone] or 0) + 1
		local height = Zones.height(x, z)
		assert(Zones.List[zone] and Zones.Colors[Zones.surface(x, z)])
		assert(z < -46 or height == 0 or z > 150, `town not level at {x}, {z}`)
		assert(height == height and height > -11 and height < 100)
	end
end
for zone in Zones.List do
	assert((seen[zone] or 0) > (zone == "Town" and 300 or 1200), zone .. " is too small: " .. (seen[zone] or 0))
end
-- everything has its own level ground, in the area it belongs to, clear of water and of each other
local ground = {}
local function claim(name, x, z, r, zone, sea)
	assert(Zones.shore(x, z) < -(sea or r + 8), `{name} is too close to the sea`)
	assert(not zone or table.find(zone, Zones.at(x, z)), `{name} lies in {Zones.at(x, z)}`)
	for _, other in ground do
		local gap = math.sqrt((other.x - x) ^ 2 + (other.z - z) ^ 2) - other.r - r
		assert(gap > 4, `{name} is {gap} from {other.name}`)
	end
	for a = 0, 6, 0.5 do
		for d = 0, r - 2, 4 do
			local h = Zones.height(x + math.cos(a) * d, z + math.sin(a) * d)
			assert(h == 0 or name:match("^water") or name == "Ember sight", `{name} isn't level: {h}`)
		end
	end
	table.insert(ground, { name = name, x = x, z = z, r = r })
end
local HOME = { Meadow = { "Meadow", "Blossom", "Marsh" }, Cave = { "Frost", "Hollow", "Canyon" }, Tower = { "Ember", "Moor" } }
for name, camp in Zones.Camps do
	claim(name .. " camp", camp.x, camp.z, 27, { name })
	assert(Zones.road(camp.x, camp.z) < 1, name .. " camp has no road")
end
for name, zone in Journey_.Zones do
	claim(name .. " arena", zone.arena.X, zone.arena.Z, 19, { name })
	assert(Zones.road(zone.arena.X, zone.arena.Z) < 1, name .. " arena has no road")
end
for name, sight in Zones.Sights do claim(name .. " sight", sight.x, sight.z, sight.r, { name }, sight.r * 0.8) end
for i, nest in World.Nests do claim(`{nest.kind} nest {i}`, nest.position.X, nest.position.Z, 22, HOME[nest.kind]) end
claim("lair", World.Lair.X, World.Lair.Z, 32, { "Hollow" })
for i, pond in Zones.Ponds do claim(`water {i}`, pond.x, pond.z, pond.r) end
for _, thing in ground do -- roads lead to places, never through a cave, a sight or a lake
	if not thing.name:match("camp") and not thing.name:match("arena") then
		assert(Zones.road(thing.x, thing.z) > thing.r - 6, `a road runs through {thing.name}: {Zones.road(thing.x, thing.z)}`)
	end
end
for _, sign in Zones.Signs do assert(Zones.road(sign.x, sign.z) > 6.5 and Zones.road(sign.x, sign.z) < 20, `sign at {sign.x} {sign.z}: {Zones.road(sign.x, sign.z)}`) end
for _, line in Zones.Paths do
	for _, p in line do assert(Zones.height(p[1], p[2]) == 0, `road not level at {p[1]} {p[2]}`) end
end
-- by road, every camp can be reached from town, and every step gets closer
for name, camp in Zones.Camps do
	local spot, goal, steps = Vector3.new(0, 0, -60), Vector3.new(camp.x, 0, camp.z), 0
	while (spot - goal).Magnitude > 2 do
		spot = Zones.way(spot, goal) * Vector3.new(1, 0, 1)
		steps += 1
		assert(steps < 90, "no way to " .. name)
	end
end
-- nature: the same every time, never on a road or inside a camp
local Nature = load("Nature")
local grown = 0
for cx = -11, 10 do
	for cz = -21, 0 do
		for _, item in Nature.tall(cx, cz) do
			grown += 1
			assert(Zones.road(item.x, item.z) > 7 and not Zones.campAt(item.x, item.z, 27), "a tree stands in the way")
		end
	end
end
assert(grown > 2500, "the wild is bare: " .. grown)
print("trees and rocks", grown)

-- the journey: never ends, never stalls, and saves can't be broken
local Journey = load("Journey")
assert(Journey.short(999) == "999" and Journey.short(1000) == "1.0K" and Journey.short(54321) == "54.3K" and Journey.short(999999) == "1.0M" and Journey.short(2.5e15) == "2.5aa")
local realm, zone = Journey.place(9)
assert(realm == 2 and zone == "Meadow" and Journey.stageIn(12, "Moor") == 16)
for stage = 1, 3499 do
	for _, f in { "advised", "coins", "xp" } do
		local now, after = Journey[f](stage), Journey[f](stage + 1)
		assert(after > now and after < 1e299, `{f} at {stage}`)
	end
end
assert(Journey.trainCost(3500) < 1e299 and Journey.xpNeed(4000) < 1e299)
local j = Rules.newData(Config)
assert(Journey.edge(Journey.power(j, Config), 1) == 1, "the starter matches stage 1")
assert(not Journey.conquer(j, "Meadow"))
for _ = 1, 12 do Journey.hunted(j, "Frost") Journey.hunted(j, "Meadow") end
assert(j.hunts == Journey.hunts(1))
assert(not Journey.conquer(j, "Frost") and Journey.conquer(j, "Meadow") and j.stage == 2 and j.hunts == 0)
assert(Journey.addXp(j, 1000) > 3 and j.xp < Journey.xpNeed(j.level))
local function low(a) return a end
Journey.fillQuests(j, low)
assert(#j.quests == 3)
local first = j.quests[1]
for _ = 1, first.need - 1 do assert(Journey.progress(j, first.kind, low) == nil) end
assert(Journey.progress(j, first.kind, low) == first and #j.quests == 3)
local function tiers(kind)
	local top, low = 0, 9
	for name in Journey.odds(j, kind, Config) do
		local order = Config.Tiers[Config.Creatures[name].tier].order
		top, low = math.max(top, order), math.min(low, order)
	end
	return low, top
end
-- top beasts sleep until their player has come far enough
j.dry = Journey.PITY
for _, pair in { { 1, 3 }, { 4, 3 }, { 5, 4 }, { 9, 5 }, { 17, 6 }, { 25, 7 }, { 33, 8 } } do
	j.stage, j.dry = pair[1], 0
	local _, top = tiers("Boss")
	assert(top == pair[2], `best tier at stage {pair[1]} is {top}`)
	j.dry = Journey.PITY
	local low, high = tiers("Meadow")
	assert(high == (pair[1] < 5 and 3 or 4) and low == (pair[1] < 5 and 1 or 4), "the promised Epic")
end
j.stage, j.dry = 2, 0
assert(Journey.nextTier(2, Config) == "Epic" and Journey.nextTier(33, Config) == nil and Journey.luck(1) == 1 and Journey.luck(9999) == 3)
assert(Journey.sign(j, "Tower", Config):find("stage 7") and Journey.sign(j, "Meadow", Config):find("%%"))
assert(Journey.form(0.5, 1, Config) == 1 and Journey.form(0.00005, 1, Config) == 4 and Journey.form(0.0005, 1, Config) == 3 and Journey.form(0.005, 1, Config) == 2)
assert(Journey.claimDaily(j, 100).boosts.coins == 30 and Journey.claimDaily(j, 100) == nil and Journey.claimDaily(j, 105).boosts.xp == 30)
local plain = Rules.income(Rules.newData(Config), Config)
j = Rules.newData(Config) Journey.addBoost(j, "coins", 30) Journey.addBoost(j, "power", 30)
assert(Rules.income(j, Config) == plain * 2 and Journey.power(j, Config) == 20)
assert(Journey.buy(j, "xp30", 0, 1) == nil)
j.coins = 1e6
assert(Journey.buy(j, "xp30", 0) and j.boosts.xp == 1800 and j.coins == 1e6 - 1500)
for _ = 1, 9 do Journey.buy(j, "xp30", 0) end
assert(j.boosts.xp <= 4 * 3600)
for _ = 1, Journey.BOUNTY - 1 do assert(not Journey.bounty(j, 5)) end
assert(Journey.bounty(j, 5) and not Journey.bounty(j, 5) and not Journey.bounty(j, 6) and j.bounty == 1)
assert(not Journey.bounty(j, 9) and j.bounty == 2, "unfinished work is kept")
assert(Rules.sanitize({ train = 5 }, Config).train == 5 and Rules.sanitize({ train = 5.5 }, Config).train == 5.5 and Rules.sanitize({ train = 5.7 }, Config).train == 5.5 and Rules.sanitize({ train = 0 / 0 }, Config).train == 0)
for stage = 1, 400, 8 do assert(#tostring(Journey.luck(stage)) <= 3) end
local bad = Rules.sanitize({ level = -5, xp = 1e99, train = "x", stage = 0 / 0, hunts = 900, forms = { Shade = 4, Sparkit = 99 }, quests = { 1, { kind = "hack" }, { kind = "hunt", need = -3, have = 50 }, { kind = "hunt" } }, boosts = { xp = 1e9, hack = 5 }, creatures = { Sparkit = 1 } }, Config)
assert(bad.level == 1 and bad.xp < Journey.xpNeed(1) and bad.train == 0 and bad.stage == 1 and bad.hunts == Journey.hunts(1))
assert(bad.forms.Shade == nil and bad.forms.Sparkit == #Config.Forms and #bad.quests == 1 and bad.quests[1].have < bad.quests[1].need and bad.boosts.xp == 4 * 3600 and bad.boosts.hack == nil)
for a, one in Journey.Zones do -- bosses keep their distance from each other
	assert(Zones.at(one.arena.X, one.arena.Z) == a, a .. " boss is outside its area")
	for b_, two in Journey.Zones do assert(a == b_ or (one.arena - two.arena).Magnitude > 45, a .. b_) end
end
-- fighting
local Combat = load("Combat")
for name, info in Config.Creatures do
	assert(Combat.Elements[Combat.Moves[name].element], name)
	if Config.Tiers[info.tier].order < 4 then assert(info.scale < 0.85, name .. " is too big for its tier") end
end
for _, a in Combat.Ring do
	local strong, weak = 0, 0
	for _, b in Combat.Ring do
		local m = Combat.matchup(a, b)
		if m > 1 then strong += 1 assert(Combat.matchup(b, a) < 1) elseif m < 1 then weak += 1 end
	end
	assert(strong == 1 and weak == 1, a)
end
for _, odds in Combat.GearOdds do
	local sum = 0
	for _, p in odds do sum += p end
	assert(math.abs(sum - 100) < 1e-9, `gear odds add to {sum}`)
end
assert(Combat.rollTier(0, Combat.GearOdds.boss) == 2 and Combat.rollTier(0.9999999, Combat.GearOdds.wild) == 8)
j = Rules.newData(Config)
assert(Combat.health(j) == 100 and Combat.might(j) == 1 and Combat.points(j) == 0 and not Combat.learn(j, "might"))
j.level = 40
for _ = 1, 30 do Combat.learn(j, "swift") end
assert(j.talents.swift == 10 and Combat.points(j) == 29 and not Combat.learn(j, "nope") and Combat.cooldown(j) > 4.5)
assert(Combat.found(j, "fang", 3) and not Combat.found(j, "fang", 3) and not Combat.forge(j, "fang"))
j.coins = 1e30
for _ = 1, 50 do Combat.forge(j, "fang") end
assert(j.gear.fang.plus == 30 and Combat.found(j, "fang", 5) and j.gear.fang.plus == 30 and not Combat.forge(j, "shell"))
for level = 1, Rules.MOST_HOUSE - 1 do assert(Rules.house(level + 1, Config).cost > Rules.house(level, Config).cost) end
assert(Rules.house(Rules.MOST_HOUSE + 1, Config) == nil and Rules.house(Rules.MOST_HOUSE, Config).cost < 1e299)
bad = Rules.sanitize({ level = 4, talents = { might = 1e9, vigor = 5, hack = 3 }, gear = { fang = { tier = 99, plus = 1e9 }, shell = "x", hack = { tier = 1 } } }, Config)
assert(bad.talents.might == 3 and not bad.talents.vigor and not bad.talents.hack and bad.gear.fang.tier == 8 and bad.gear.fang.plus == 80 and not bad.gear.shell and not bad.gear.hack)
-- rules added after the first playtests
do
	local d = Rules.newData(Config)
	d.creatures.Spineback, d.coins = 400, 1e30
	assert(Journey.copies(10) == 10 and Journey.copies(110) == 20, "later copies count less")
	-- parked at one stage, buying eggs can't snowball: each costs minutes of what the home earns
	for _, item in Journey.Shop do
		assert(Journey.price(4, item, Rules.base(d, Config)) >= 180 * Rules.base(d, Config))
	end
	assert(Journey.edge(1e30, 1) == 2 and Journey.prize(1, 0) == Journey.coins(1) and Journey.prize(1, 100) == 300)
	assert(Journey.bossEgg(1) == "First" and Journey.bossEgg(2) == "Meadow" and Journey.bossEgg(4) == "Cave" and Journey.bossEgg(8) == "Boss")
	assert(Journey.buy(d, "bossegg", 0, 7) and not Journey.buy(d, "bossegg", 0, 7) and Journey.buy(d, "bossegg", 0, 8), "one boss egg a day")
	assert(Journey.away(30, 10) == 0 and Journey.away(3600, 10) == 18000 and Journey.away(1e9, 10) == 72000 and Journey.away(-50, 10) == 0)
	for stage = 1, 300 do assert(Journey.advised(stage + 1) > Journey.advised(stage), "never easier") end
end
do
	local d = Rules.newData(Config)
	d.visits = 1
	assert(not Journey.claimComeback(d), "not on the first visit")
	d.visits = 2
	assert(Journey.claimComeback(d) and d.boosts.coins == 1800 and not Journey.claimComeback(d), "only once")
	assert(Rules.sanitize(d, Config).comeback and Rules.sanitize({ visits = 0 / 0 }, Config).visits == 0)
end
do -- looks: earned or bought, never both, never strength
	local Style = load("Style")
	local d = Rules.newData(Config)
	assert(not Style.wear(d, {}, "Flower") and not Style.wear(d, {}, "Crown") and not Style.wear(d, {}, "nope") and not Style.wear(d, {}, 5))
	d.level = 5
	local before = Journey.power(d, Config)
	assert(Style.wear(d, {}, "Flower") and Style.worn(d, {}).hat == "Flower" and Journey.power(d, Config) == before)
	assert(Style.wear(d, { Hats = true }, "Crown") and Style.worn(d, { Hats = true }).hat == "Crown")
	assert(Style.worn(d, {}).hat == nil, "a bought look shows only while it is owned")
	assert(Rules.sanitize(d, Config).style.hat == "Crown" and next(Rules.sanitize({ style = { hat = "Frost", trail = 4, hack = "Crown" } }, Config).style) == nil)
	assert(Style.wear(d, { Hats = true }, "Crown") and d.style.hat == nil, "tapping again takes it off")
	for id, item in Style.Items do
		assert((item.pack ~= nil) ~= (item.earned ~= nil) and (not item.pack or Style.Packs[item.pack] and Config.Passes[item.pack]) and (item.pack or item.how), id)
	end
	for name in Config.Creatures do
		assert(Style.Fit[name], name)
	end
	assert(#Style.list("hat", { Hats = 0 }, {}) == 4 and #Style.list("hat", { Hats = 7 }, {}) == 8 and #Style.list("hat", {}, { Hats = true }) == 8)
	-- the laurel is won, never bought; wins survive saving
	d.wins = 4
	assert(not Style.wear(d, { Hats = true }, "Laurel"))
	d.wins = 5
	assert(Style.wear(d, {}, "Laurel") and Rules.sanitize(d, Config).wins == 5 and Rules.sanitize({ wins = "x" }, Config).wins == 0)
end
do -- who is on show
	local d = Rules.newData(Config)
	d.creatures = { Sparkit = 1, Voltfang = 2, Shade = 1, Magmaw = 1, Dreadlich = 1, Nibbin = 1 }
	local function shown() return table.concat(Rules.showcase(d, Config), " ") end
	assert(shown() == "Dreadlich Magmaw Shade Voltfang", shown())
	assert(Rules.show(d, "1", "Nibbin", Config) and shown() == "Nibbin Dreadlich Magmaw Shade", shown())
	assert(Rules.show(d, "3", "Nibbin", Config) and shown() == "Magmaw Dreadlich Nibbin Shade", shown())
	assert(Rules.star(d, Config) == "Dreadlich" and Rules.show(d, "podium", "Sparkit", Config) and Rules.star(d, Config) == "Sparkit")
	for _, bad in { "0", "5", "1.5", "nan", "x", 1 } do assert(not Rules.show(d, bad, "Shade", Config)) end
	assert(not Rules.show(d, "1", "Infernyx", Config) and not Rules.show(d, "podium", nil, Config))
	local back = Rules.sanitize(d, Config)
	assert(back.show.podium == "Sparkit" and back.show["3"] == "Nibbin")
	assert(next(Rules.sanitize({ show = { podium = "Infernyx", ["1"] = 4, x = "Sparkit" } }, Config).show) == nil)
end
-- beast slots
do
	local d = Rules.newData(Config)
	assert(Rules.slots({}) == 2 and Rules.slots({ Trio = true }) == 3 and Rules.slots(nil) == 2)
	assert(#Rules.team(d, 3, Config) == 1, "one beast is a team of one")
	d.creatures = { [Config.Starter] = 1, Shade = 1, Voltfang = 2, Magmaw = 1 }
	local function team(n) return table.concat(Rules.team(d, n, Config), " ") end
	assert(team(2) == Config.Starter .. " Magmaw", team(2)) -- the strongest joins by itself
	assert(Rules.assign(d, 2, "Shade", 2, Config) and team(2) == Config.Starter .. " Shade")
	assert(Rules.assign(d, 1, "Shade", 2, Config) and team(2) == "Shade " .. Config.Starter, "leader and helper trade places")
	assert(not Rules.assign(d, 3, "Magmaw", 2, Config) and not Rules.assign(d, 2, "Dreadlich", 2, Config) and not Rules.assign(d, 1.5, "Shade", 3, Config) and not Rules.assign(d, 1, {}, 3, Config))
	assert(Rules.assign(d, 3, "Voltfang", 3, Config) and team(3) == `Shade {Config.Starter} Voltfang`)
	assert(Rules.assign(d, 2, "Voltfang", 3, Config) and team(3) == `Shade Voltfang {Config.Starter}` and team(2) == "Shade Voltfang")
	for _ = 1, 300 do -- never the same beast twice, whatever is tapped
		local names = { "Shade", "Voltfang", "Magmaw", Config.Starter }
		Rules.assign(d, math.random(3), names[math.random(4)], 3, Config)
		local seen_, list = {}, Rules.team(d, 3, Config)
		assert(#list == 3)
		for _, name in list do assert(not seen_[name]) seen_[name] = true end
	end
	local kept = Rules.sanitize({ creatures = { Shade = 1 }, team = { ["2"] = "Shade", ["3"] = "Dreadlich", ["9"] = "Shade" } }, Config)
	assert(kept.team["2"] == "Shade" and kept.team["3"] == nil and kept.team["9"] == nil)
end

-- weapons
do
	local sum = 0
	for _, percent in Combat.ChestOdds do sum += percent end
	assert(math.abs(sum - 100) < 1e-9 and #Combat.ChestOdds == 8 and #Combat.WeaponOrder == 32, sum)
	for tier = 1, 8 do assert(#Combat.Designs[tier] == 4) end
	local d = Rules.newData(Config)
	assert(d.weapon == Combat.STARTER and not Combat.takeWeapon(d, Combat.STARTER), "the one in the hand stays")
	assert(Combat.addWeapon(d, "FrostSaber") and d.weapon == "FrostSaber" and not Combat.addWeapon(d, "FrostSaber") and not Combat.addWeapon(d, "TideSpear"))
	assert(Combat.spare(d, "FrostSaber") == 1 and not Combat.hold(d, "WorldHammer") and not Combat.hold(d, {}) and Combat.hold(d, "TideSpear"))
	d.coins = 0
	local got = Journey.sellWeapon(d, "FrostSaber", 10)
	assert(got > 0 and d.coins == got and d.weapons.FrostSaber == 1 and Journey.sellWeapon(d, "TideSpear", 10) == nil and Journey.sellWeapon(d, "Nope", 10) == nil)
	for stage = 1, 400, 7 do -- dear, and never worth buying to sell again
		for tier = 1, 7 do
			local price = Journey.weaponPrice(stage, tier, 1e3)
			assert(price > Journey.weaponWorth(stage, tier, 1e3) * 20 and (tier == 1 or price > Journey.weaponPrice(stage, tier - 1, 1e3) * 3))
		end
		assert(Journey.weaponWorth(stage, 8, 1e3) > Journey.weaponWorth(stage, 7, 1e3))
	end
	assert(Journey.weaponPrice(5, 8, 10) == nil, "the best are never sold")
	local stock = Journey.weaponStock(100)
	assert(#stock == 7 and stock[1] ~= Journey.weaponStock(101)[1])
	d.coins = 1e12
	assert(Journey.buyWeapon(d, "WorldHammer", 10, 100) == nil and Journey.buyWeapon(d, {}, 10, 100) == nil and Journey.buyWeapon(d, Journey.weaponStock(101)[4], 10, 100) == nil)
	local held, price = Journey.buyWeapon(d, stock[5], 10, 100)
	assert(held and d.weapon == stock[5] and d.coins == 1e12 - price)
	d.coins = 0
	assert(Journey.buyWeapon(d, stock[1], 10, 100) == nil)
	local back = Rules.sanitize({ weapons = { SunSword = 2, Nope = 4, IronSword = -3 }, weapon = "SunSword" }, Config)
	assert(back.weapon == "SunSword" and back.weapons.SunSword == 2 and back.weapons.Nope == nil and back.weapons.IronSword == 1 and back.weapons.WoodSword == 1)
	assert(Rules.sanitize({ weapon = "SunSword" }, Config).weapon == "WoodSword", "an old save starts with the wooden sword")
end

do -- what bosses strike with: who is hit, and when
	local Attacks = load("Attacks")
	local hit = Attacks.struck
	local circle = { shape = "circle", x = 10, z = 0, radius = 5, delay = 1 }
	assert(not hit(circle, 0.8, 0.9, 10, 0, 3) and hit(circle, 0.95, 1.05, 14, 0, 3) and not hit(circle, 0.95, 1.05, 16, 0, 3), "only inside, only when it lands")
	assert(not hit(circle, 1.05, 1.15, 10, 0, 3) and not hit(circle, 0.95, 1.05, 10, 0, 12), "once, and never high above")
	circle.stay = 2
	assert(hit(circle, 2.5, 2.6, 10, 0, 3) and not hit(circle, 3.1, 3.2, 10, 0, 3), "what stays goes on hurting, then ends")
	local ring = { shape = "donut", x = 0, z = 0, inner = 10, radius = 20, delay = 1 }
	assert(not hit(ring, 0.95, 1.05, 5, 0, 3) and hit(ring, 0.95, 1.05, 0, 15, 3) and not hit(ring, 0.95, 1.05, 25, 0, 3))
	local line = { shape = "line", x = 0, z = 0, angle = math.pi / 2, length = 30, half = 2, delay = 1 }
	assert(hit(line, 0.95, 1.05, 20, 1, 3) and not hit(line, 0.95, 1.05, 20, 4, 3) and not hit(line, 0.95, 1.05, -20, 0, 3))
	local cone = { shape = "cone", x = 0, z = 0, angle = math.pi, spread = 0.6, length = 20, delay = 1 }
	assert(hit(cone, 0.95, 1.05, 2, -15, 3) and hit(cone, 0.95, 1.05, -2, -15, 3) and not hit(cone, 0.95, 1.05, 0, 15, 3) and not hit(cone, 0.95, 1.05, 14, -4, 3))
	-- moving ones touch everyone in their way once, whatever the rhythm, and can be jumped
	for _, shape in { "wave", "pull" } do
		local a = { shape = shape, x = 0, z = 0, radius = 30, speed = 30, delay = 1 }
		for far = 2, 29, 3 do
			local times, jumped = 0, 0
			for i = 0, 29 do
				times += hit(a, i * 0.1, (i + 1) * 0.1, far, 0, 3) and 1 or 0
				jumped += hit(a, i * 0.1, (i + 1) * 0.1, far, 0, 6) and 1 or 0
			end
			assert(times >= 1 and times <= 3 and jumped == 0, `{shape} {far} {times}`)
		end
	end
	local beam = { shape = "beam", x = 0, z = 0, angle = 3, spin = 1, sweep = 2, length = 30, half = 1.5, delay = 1 }
	assert(hit(beam, 1, 1.1, math.sin(3) * 20, math.cos(3) * 20, 3) and hit(beam, 1.95, 2.05, math.sin(4) * 20, math.cos(4) * 20, 3) and not hit(beam, 1, 1.1, math.sin(4) * 20, math.cos(4) * 20, 3))
	assert(not hit(beam, 1, 1.1, math.sin(3) * 20, math.cos(3) * 20, 6), "a beam can be jumped")
	beam.high = true
	assert(hit(beam, 1, 1.1, math.sin(3) * 20, math.cos(3) * 20, 6), "breath can't")
end

do -- swings: smooth, back to rest, and every weapon has its own sort
	local Swings = load("Swings")
	for id, info in Combat.Weapons do
		local style = Swings.style(id, info.kind)
		assert(Swings.Hold[style] and Swings.Second[style], id)
	end
	for style, cuts in Swings.Cuts do
		for n, cut in cuts do
			local last
			for i = 0, 200 do
				local p = Swings.at(cut, i / 200, Swings.Hold[style])
				for field, value in p do
					assert(value == value and (not last or math.abs(value - last[field]) < 9), `{style} {n} jumps in {field} at {i / 200}`)
				end
				last = p
			end
			assert(math.abs(last.up - cut[#cut].pose.up) < 1e-6)
			assert(Swings.cut(style, n) == cut and Swings.cut(style, n + #cuts) == cut)
		end
	end
end
print("rules ok")
